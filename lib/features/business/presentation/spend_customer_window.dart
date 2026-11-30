import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/avatar.dart';
import '../application/panel_providers.dart';
import '../domain/panel_models.dart';
import 'till_strings.dart';

/// The customer's window at the till. One NFC card per venue: the customer
/// taps it, this window opens, and the cashier does everything here —
/// stamps for any campaign, coins, ready gifts, catalog items for coins.
Future<void> showSpendCustomerWindow(
  BuildContext context,
  SpendSession session,
) {
  final bool wide = MediaQuery.sizeOf(context).width >= 720;
  final Widget body = _CustomerWindow(session: session);
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (_) => wide
        ? Dialog(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680, maxHeight: 860),
              child: body,
            ),
          )
        : Dialog.fullscreen(child: SafeArea(child: body)),
  );
}

class _CustomerWindow extends ConsumerStatefulWidget {
  const _CustomerWindow({required this.session});

  final SpendSession session;

  @override
  ConsumerState<_CustomerWindow> createState() => _CustomerWindowState();
}

class _CustomerWindowState extends ConsumerState<_CustomerWindow> {
  static const List<int> _coinPresets = <int>[50, 100, 200, 500];

  late SpendSession _session = widget.session;
  String? _busy;
  bool _closing = false;
  String? _error;
  final TextEditingController _amount = TextEditingController();

  /// Re-reads the open sessions so the window follows what happens elsewhere
  /// (another till served the customer, or the window timed out).
  Timer? _poll;
  bool _polling = false;
  bool _gone = false;
  bool _popped = false;

  void _dismiss() {
    if (_popped || !mounted) return;
    _popped = true;
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_polling || _closing || _gone || _busy != null) return;
    _polling = true;
    try {
      final List<SpendSession> open =
          await ref.read(panelRepositoryProvider).openSpendSessions();
      if (!mounted || _closing || _gone || _busy != null) return;
      final SpendSession? fresh =
          open.where((SpendSession x) => x.id == _session.id).firstOrNull;
      if (fresh != null) {
        setState(() => _session = fresh);
        return;
      }
      _poll?.cancel();
      setState(() => _gone = true);
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      _dismiss();
    } catch (_) {
      // A missed poll is harmless; the next tick tries again.
    } finally {
      _polling = false;
    }
  }

  /// Runs one cashier action; [key] marks which button shows the spinner.
  Future<void> _act(String key, Future<SpendSession> Function() call) async {
    if (_busy != null || _gone) return;
    setState(() {
      _busy = key;
      _error = null;
    });
    try {
      final SpendSession updated = await call();
      if (mounted) setState(() => _session = updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = ref.read(sProvider).errorTryAgain);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _close() async {
    if (_closing) return;
    _poll?.cancel();
    if (_gone) {
      _dismiss();
      return;
    }
    setState(() => _closing = true);
    try {
      await ref.read(panelRepositoryProvider).closeSession(_session.id);
    } catch (_) {
      // An expired window has nothing left to close; a network failure
      // must not trap the cashier in the window either.
    }
    _dismiss();
  }

  @override
  Widget build(BuildContext context) {
    final S s = ref.watch(sProvider);
    final AppPalette p = context.palette;
    final SpendSession c = _session;
    final repo = ref.read(panelRepositoryProvider);
    final int minutesLeft = c.expiresAt == null
        ? 0
        : c.expiresAt!.difference(DateTime.now()).inMinutes.clamp(0, 99);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) _close();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ── Who ──
          Container(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl, AppSpacing.lg, AppSpacing.lg, AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.actionGradient),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            margin: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: <Widget>[
                Avatar(name: c.customerName, imageUrl: c.avatarUrl, size: 52),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(s.tTitle,
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.onDark)),
                      Text(c.customerName,
                          style: AppTextStyles.h2
                              .copyWith(color: AppColors.onDark)),
                      if (c.customerPhone != null)
                        Text(c.customerPhone!,
                            style: AppTextStyles.bodySm
                                .copyWith(color: AppColors.onDark)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text('${c.coinBalance}',
                        style: AppTextStyles.h1
                            .copyWith(color: AppColors.onDark, height: 1)),
                    Text(s.coinLabel,
                        style: AppTextStyles.caption
                            .copyWith(color: AppColors.onDark)),
                    const SizedBox(height: 4),
                    Text(s.tTimeLeft(minutesLeft),
                        style: AppTextStyles.caption
                            .copyWith(color: AppColors.onDark)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              children: <Widget>[
                // ── Stamps ──
                _Section(icon: Icons.approval_rounded, title: s.tStamps),
                if (c.programs.isEmpty) _Hint(s.tNoPrograms),
                for (final SpendProgram pr in c.programs)
                  _Box(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(pr.title,
                                  style: AppTextStyles.body
                                      .copyWith(fontWeight: FontWeight.w700)),
                            ),
                            Text('${pr.stamps}/${pr.stampsRequired}',
                                style: AppTextStyles.h3
                                    .copyWith(color: AppColors.action)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: pr.stampsRequired == 0
                                ? 0
                                : pr.stamps / pr.stampsRequired,
                            backgroundColor: p.surfaceMuted,
                            color: AppColors.action,
                          ),
                        ),
                        if (pr.rewardsAvailable > 0) ...<Widget>[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                              s.tGiftReady(pr.rewardTitle ?? pr.title),
                              style: AppTextStyles.bodySm.copyWith(
                                  color: AppColors.successText,
                                  fontWeight: FontWeight.w700)),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: <Widget>[
                            for (final int n in const <int>[1, 2, 3]) ...<Widget>[
                              Expanded(
                                child: _ActionButton(
                                  label: '+$n',
                                  busy: _busy == 'st-${pr.id}-$n',
                                  primary: n == 1,
                                  onPressed: () => _act('st-${pr.id}-$n',
                                      () => repo.stamp(c.id,
                                          programId: pr.id, count: n)),
                                ),
                              ),
                              if (n < 3) const SizedBox(width: AppSpacing.sm),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                // ── Coins ──
                _Section(icon: Icons.toll_rounded, title: s.tCoins),
                _Box(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          for (final int n in _coinPresets)
                            SizedBox(
                              width: 92,
                              child: _ActionButton(
                                label: '+$n',
                                busy: _busy == 'co-$n',
                                onPressed: () => _act(
                                    'co-$n', () => repo.addCoins(c.id, n)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: _amount,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: s.tCoinsHint,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _ActionButton(
                            label: s.tAdd,
                            primary: true,
                            busy: _busy == 'co-x',
                            onPressed: () {
                              final int? n = int.tryParse(_amount.text.trim());
                              if (n == null || n <= 0) return;
                              _act('co-x', () async {
                                final SpendSession r =
                                    await repo.addCoins(c.id, n);
                                _amount.clear();
                                return r;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Ready gifts ──
                _Section(icon: Icons.redeem_rounded, title: s.tGifts),
                if (c.rewards.isEmpty) _Hint(s.tNoGifts),
                for (final SpendReward r in c.rewards)
                  _Box(
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.card_giftcard_rounded,
                            color: AppColors.action),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(r.title,
                              style: AppTextStyles.body
                                  .copyWith(fontWeight: FontWeight.w600)),
                        ),
                        _ActionButton(
                          label: s.tHandOver,
                          primary: true,
                          busy: _busy == 'use-${r.id}',
                          onPressed: () => _act('use-${r.id}',
                              () => repo.useReward(c.id,
                                  kind: r.kind, rewardId: r.id)),
                        ),
                      ],
                    ),
                  ),

                // ── Catalog for coins ──
                _Section(icon: Icons.storefront_rounded, title: s.tCatalog),
                if (c.catalog.isEmpty) _Hint(s.tNoCatalog),
                for (final SpendCatalogItem item in c.catalog)
                  _Box(
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(item.title,
                                  style: AppTextStyles.body
                                      .copyWith(fontWeight: FontWeight.w600)),
                              Text(
                                item.coinCost <= c.coinBalance
                                    ? s.tCost(item.coinCost)
                                    : '${s.tCost(item.coinCost)} · ${s.tNeedMore(item.coinCost - c.coinBalance)}',
                                style: AppTextStyles.caption.copyWith(
                                    color: item.coinCost <= c.coinBalance
                                        ? p.textSecondary
                                        : AppColors.dangerText),
                              ),
                            ],
                          ),
                        ),
                        _ActionButton(
                          label: s.tTake,
                          busy: _busy == 'buy-${item.id}',
                          onPressed: item.coinCost <= c.coinBalance
                              ? () => _act('buy-${item.id}',
                                  () => repo.buyForCoins(c.id, item.id))
                              : null,
                        ),
                      ],
                    ),
                  ),

                // ── This visit ──
                _Section(icon: Icons.receipt_long_rounded, title: s.tVisit),
                if (c.events.isEmpty) _Hint(s.tNothingYet),
                for (final SpendEvent e in c.events)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.check_circle_rounded,
                            size: 18, color: AppColors.success),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(tillEventText(s, e),
                              style: AppTextStyles.bodySm),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
          if (_gone || _error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                _gone ? s.tGone : _error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySm.copyWith(
                    color: _gone ? p.textPrimary : AppColors.dangerText,
                    fontWeight: FontWeight.w600),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: FilledButton.icon(
              onPressed: _closing ? null : _close,
              icon: const Icon(Icons.check_rounded),
              label: Text(s.tDone),
            ),
          ),
        ],
      ),
    );
  }
}

/// One line of the visit log, for the till and the customer's phone.
String tillEventText(S s, SpendEvent e) => switch (e.kind) {
      'STAMP' => s.tEvStamp(e.amount, e.title),
      'COINS' => s.tEvCoins(e.amount),
      'USE' => s.tEvUse(e.title),
      'BUY' => s.tEvBuy(e.title, e.amount),
      _ => e.title,
    };

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: AppColors.action),
            const SizedBox(width: AppSpacing.sm),
            Text(title, style: AppTextStyles.h3),
          ],
        ),
      );
}

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: p.border),
      ),
      child: child,
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(text,
            style: AppTextStyles.bodySm
                .copyWith(color: context.palette.textSecondary)),
      );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final Widget child = busy
        ? const SizedBox(
            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : Text(label, style: const TextStyle(fontWeight: FontWeight.w700));
    final ButtonStyle size = ButtonStyle(
      minimumSize: WidgetStateProperty.all(const Size(64, 46)),
    );
    return primary
        ? FilledButton(
            style: size, onPressed: busy ? null : onPressed, child: child)
        : OutlinedButton(
            style: size, onPressed: busy ? null : onPressed, child: child);
  }
}
