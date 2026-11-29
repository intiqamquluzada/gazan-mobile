import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/i18n/strings_panel2.dart';
import '../../../core/platform/app_variant.dart';
import '../../../core/nfc/nfc_payload.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/nfc/nfc_reader.dart';
import '../../nfc/data/nfc_admin_repository.dart';
import '../../nfc/presentation/cards/nfc_card_setup_sheet.dart';
import '../../nfc/presentation/cards/nfc_card_strings.dart';
import '../../nfc/presentation/cards/nfc_card_ui.dart';
import '../application/admin_providers.dart';
import '../domain/admin_models.dart';

/// Admin → NFC: the card inventory. Issue a card for a venue, write it onto
/// a blank tag, rotate its secret, block it, and watch the tap log for abuse.
class AdminNfcScreen extends ConsumerWidget {
  const AdminNfcScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = ref.watch(sProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.nfcCards),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.go('/admin'),
          ),
          actions: <Widget>[
            if (PlatformCaps.hasNfc)
              IconButton(
                tooltip: s.cScanCard,
                icon: const Icon(Icons.contactless_rounded),
                onPressed: () => _scan(context, ref),
              ),
          ],
          bottom: TabBar(tabs: <Widget>[
            Tab(text: s.nfcCards),
            Tab(text: s.nfcTapLog),
          ]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _newCard(context, ref),
          icon: const Icon(Icons.add_rounded),
          label: Text(s.cNewCard),
        ),
        body: const TabBarView(children: <Widget>[_Inventory(), _Taps()]),
      ),
    );
  }

  Future<void> _newCard(BuildContext context, WidgetRef ref) async {
    final (NfcCard, bool)? created =
        await showModalBottomSheet<(NfcCard, bool)>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _NewCardSheet(),
    );
    if (created == null || !context.mounted) return;
    final ProviderContainer container =
        ProviderScope.containerOf(context, listen: false);
    container.invalidate(adminNfcCardsProvider);
    container.read(_adminScannedProvider.notifier).state = created.$1.id;
    await _writeFlow(context, created.$1);
    // An earning card: pick coins / stamps right away.
    if (created.$2 && context.mounted) {
      await showNfcCardSetup(context, created.$1, asAdmin: true);
    }
  }

  /// Read any card with the phone: find it in the list and open it.
  Future<void> _scan(BuildContext context, WidgetRef ref) async {
    final S s = ref.read(sProvider);
    final ProviderContainer container =
        ProviderScope.containerOf(context, listen: false);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text(s.cScanHint)));
    try {
      final NfcRead? read = await readOneNfcTag(alertMessage: s.cScanHint);
      messenger.hideCurrentSnackBar();
      if (read == null) return;
      final String? token = read.token;
      if (token == null) {
        messenger.showSnackBar(SnackBar(content: Text(s.nfcNotOurCard)));
        return;
      }
      final NfcCard card = await container
          .read(nfcAdminRepositoryProvider)
          .identify(token: token, asAdmin: true);
      container.read(_adminScannedProvider.notifier).state = card.id;
      if (context.mounted) {
        await showNfcCardSetup(context, card, asAdmin: true);
      }
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text(errorText(s, e, fallback: s.failed))));
    }
  }
}

/// The card the admin scanned or created last, outlined in the list.
final StateProvider<String?> _adminScannedProvider =
    StateProvider<String?>((Ref ref) => null);

/// Writes the card's token onto a blank tag (Android only). Elsewhere the
/// token is shown so it can be written with another device.
Future<void> _writeFlow(BuildContext context, NfcCard card) async {
  if (card.token == null) return;
  if (!PlatformCaps.canWriteNfc) {
    await showDialog<void>(
      context: context,
      builder: (_) => _TokenDialog(token: card.token!),
    );
    return;
  }
  final ProviderContainer container =
      ProviderScope.containerOf(context, listen: false);
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WriteDialog(card: card),
  );
  container.invalidate(adminNfcCardsProvider);
}

/// Shows a freshly issued card token on devices that cannot write NFC.
class _TokenDialog extends ConsumerWidget {
  const _TokenDialog({required this.token});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = ref.watch(sProvider);
    return AlertDialog(
      title: Text(s.pNfcTokenTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(s.pNfcTokenBody, style: AppTextStyles.bodySm),
          const SizedBox(height: AppSpacing.md),
          SelectableText(token,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
      actions: <Widget>[
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: token));
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(s.pCopied)));
            }
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(s.pCopy),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.close),
        ),
      ],
    );
  }
}

class _WriteDialog extends ConsumerStatefulWidget {
  const _WriteDialog({required this.card});

  final NfcCard card;

  @override
  ConsumerState<_WriteDialog> createState() => _WriteDialogState();
}

class _WriteDialogState extends ConsumerState<_WriteDialog> {
  String? _error;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    unawaited(NfcManager.instance.stopSession().catchError((_) {}));
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final S s = ref.read(sProvider);
      final NfcAdminRepository repo = ref.read(nfcAdminRepositoryProvider);
      await NfcManager.instance.startSession(
        pollingOptions: <NfcPollingOption>{NfcPollingOption.iso14443},
        onDiscovered: (NfcTag tag) async {
          try {
            final NdefAndroid? ndef = NdefAndroid.from(tag);
            if (ndef == null || !ndef.isWritable) {
              if (mounted) setState(() => _error = s.nfcNotWritable);
              return;
            }
            await ndef.writeNdefMessage(
                NfcPayload.messageFor(widget.card.token!));
            await repo.markWritten(widget.card.id);
            await NfcManager.instance.stopSession();
            if (mounted) setState(() => _done = true);
          } catch (e) {
            if (mounted) setState(() => _error = errorText(s, e, fallback: s.failed));
          }
        },
      );
    } catch (e) {
      if (mounted) setState(() => _error = errorText(ref.read(sProvider), e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final S s = ref.watch(sProvider);
    return AlertDialog(
      title: Text(_done ? s.nfcWritten : s.nfcWriteCard),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            _done ? Icons.check_circle_rounded : Icons.nfc_rounded,
            size: 56,
            color: _done ? AppColors.success : AppColors.caramel,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            _error ?? (_done ? s.nfcWrittenBody : s.nfcWriteHold),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySm.copyWith(
                color: _error != null ? AppColors.dangerText : null),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_done ? s.close : s.cancel),
        ),
      ],
    );
  }
}

/// Every card, grouped by venue. Inside a venue the same groups as the
/// owner sees: not set up → earning → gifts.
class _Inventory extends ConsumerWidget {
  const _Inventory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = ref.watch(sProvider);
    final AsyncValue<List<NfcCard>> cards = ref.watch(adminNfcCardsProvider);
    final String? scanned = ref.watch(_adminScannedProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(adminNfcCardsProvider),
      child: cards.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, _) => ListView(children: <Widget>[
          ErrorState(
              error: e, onRetry: () => ref.invalidate(adminNfcCardsProvider)),
        ]),
        data: (List<NfcCard> list) {
          final Map<String, List<NfcCard>> byVenue = <String, List<NfcCard>>{};
          for (final NfcCard c in list) {
            byVenue.putIfAbsent(c.companyName, () => <NfcCard>[]).add(c);
          }
          final List<String> venues = byVenue.keys.toList()..sort();
          int rank(NfcCard c) => switch (c.purpose) {
                NfcPurpose.unset => 0,
                NfcPurpose.earn => 1,
                NfcPurpose.spend => 2,
              };
          return ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 100),
            children: <Widget>[
              NfcHowItWorks(s: s, initiallyExpanded: list.isEmpty),
              if (list.isEmpty)
                EmptyState(title: s.nfcCards, icon: Icons.contactless_rounded),
              for (final String venue in venues)
                _VenueGroup(
                  venue: venue,
                  cards: byVenue[venue]!
                    ..sort((NfcCard a, NfcCard b) => rank(a).compareTo(rank(b))),
                  scanned: scanned,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _VenueGroup extends ConsumerWidget {
  const _VenueGroup({
    required this.venue,
    required this.cards,
    required this.scanned,
  });

  final String venue;
  final List<NfcCard> cards;
  final String? scanned;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = ref.watch(sProvider);
    final AppPalette p = context.palette;
    final int earn =
        cards.where((NfcCard c) => c.purpose == NfcPurpose.earn).length;
    final int spend =
        cards.where((NfcCard c) => c.purpose == NfcPurpose.spend).length;
    final int unset =
        cards.where((NfcCard c) => c.purpose == NfcPurpose.unset).length;
    final bool open = cards.any((NfcCard c) => c.id == scanned);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Container(
        decoration: BoxDecoration(
          color: p.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: PageStorageKey<String>('venue-$venue-$open'),
            initiallyExpanded: open || unset > 0,
            tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            childrenPadding: const EdgeInsets.fromLTRB(
                AppSpacing.md, 0, AppSpacing.md, AppSpacing.xs),
            leading: const Icon(Icons.storefront_rounded),
            title: Text(venue.isEmpty ? '—' : venue, style: AppTextStyles.h3),
            subtitle: Text(
              <String>[
                if (earn > 0) '${s.cEarnShort}: $earn',
                if (spend > 0) '${s.cSpendShort}: $spend',
                if (unset > 0) '${s.cUnsetTitle}: $unset',
              ].join('  ·  '),
              style: AppTextStyles.caption.copyWith(
                  color: unset > 0 ? AppColors.dangerText : p.textSecondary),
            ),
            children: <Widget>[
              for (final NfcCard c in cards)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _AdminCardTile(card: c, highlight: c.id == scanned),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminCardTile extends ConsumerWidget {
  const _AdminCardTile({required this.card, this.highlight = false});

  final NfcCard card;
  final bool highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = ref.watch(sProvider);
    final AppPalette p = context.palette;
    return NfcCardTile(
      card: card,
      s: s,
      highlight: highlight,
      onSetUp: () => showNfcCardSetup(context, card, asAdmin: true),
      onToggle: () => _toggleStatus(context, s),
      footer: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              card.tagUid == null ? '' : 'UID ${card.tagUid}',
              style: AppTextStyles.caption.copyWith(color: p.textTertiary),
            ),
          ),
          TextButton.icon(
            // A rotated token only works once written to the card, so
            // this needs a phone that can write.
            onPressed:
                !PlatformCaps.canWriteNfc ? null : () => _rotate(context, s),
            icon: const Icon(Icons.autorenew_rounded, size: 18),
            label: Text(s.nfcRotate),
          ),
        ],
      ),
    );
  }

  Future<void> _rotate(BuildContext context, S s) async {
    final bool ok = await showConfirmSheet(
      context,
      title: s.nfcRotate,
      body: s.pNfcRotateWarn,
      confirmLabel: s.nfcRotate,
      cancelLabel: s.cancel,
      icon: Icons.autorenew_rounded,
    );
    if (!ok || !context.mounted) return;
    final ProviderContainer container =
        ProviderScope.containerOf(context, listen: false);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final NfcCard fresh =
          await container.read(nfcAdminRepositoryProvider).rotate(card.id);
      container.invalidate(adminNfcCardsProvider);
      if (context.mounted) await _writeFlow(context, fresh);
    } catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(errorText(s, e, fallback: s.failed)),
          backgroundColor: AppColors.danger));
    }
  }

  Future<void> _toggleStatus(BuildContext context, S s) async {
    if (card.isActive) {
      final bool ok = await showConfirmSheet(
        context,
        title: s.cBlockTitle,
        body: s.cBlockBody,
        confirmLabel: s.nfcBlock,
        cancelLabel: s.cancel,
        icon: Icons.block_rounded,
      );
      if (!ok || !context.mounted) return;
    }
    final ProviderContainer container =
        ProviderScope.containerOf(context, listen: false);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await container
          .read(nfcAdminRepositoryProvider)
          .setStatus(card.id, card.isActive ? 'REVOKED' : 'ACTIVE');
    } catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(errorText(s, e, fallback: s.failed)),
          backgroundColor: AppColors.danger));
    } finally {
      container.invalidate(adminNfcCardsProvider);
    }
  }
}

/// What a new card is for, chosen before it is written.
enum _NewPurpose { earn, spend, owner }

/// Issue a card: venue → what it does → where it is → write it.
class _NewCardSheet extends ConsumerStatefulWidget {
  const _NewCardSheet();

  @override
  ConsumerState<_NewCardSheet> createState() => _NewCardSheetState();
}

class _NewCardSheetState extends ConsumerState<_NewCardSheet> {
  AdminCompany? _company;
  _NewPurpose _purpose = _NewPurpose.earn;
  final TextEditingController _place = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final S s = ref.read(sProvider);
    if (_company == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.cWhichVenue)));
      return;
    }
    setState(() => _saving = true);
    try {
      final NfcCard card = await ref.read(nfcAdminRepositoryProvider).create(
            companyId: _company!.id,
            // Earning cards start at +100 coins; stamps / amount are set in
            // the card's settings right after writing.
            kind: switch (_purpose) {
              _NewPurpose.earn => 'POINTS',
              _NewPurpose.spend => 'SPEND',
              _NewPurpose.owner => 'UNASSIGNED',
            },
            label: _place.text.trim().isEmpty ? null : _place.text.trim(),
            pointsValue: 100,
          );
      if (mounted) {
        Navigator.of(context).pop((card, _purpose == _NewPurpose.earn));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorText(s, e, fallback: s.failed))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final S s = ref.watch(sProvider);
    final AppPalette p = context.palette;
    // Admin list: includes pending venues, which still need their cards.
    final List<AdminCompany> companies =
        ref.watch(adminCompanyOptionsProvider).valueOrNull ??
            const <AdminCompany>[];

    Widget option(_NewPurpose v, IconData icon, String title, String body) {
      final bool on = _purpose == v;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Material(
          color: on ? AppColors.caramelSoft : p.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: () => setState(() => _purpose = v),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                    width: on ? 2 : 1,
                    color: on ? AppColors.action : p.border),
              ),
              child: Row(
                children: <Widget>[
                  Icon(icon, color: on ? AppColors.action : p.textSecondary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(title,
                            style: AppTextStyles.body
                                .copyWith(fontWeight: FontWeight.w700)),
                        Text(body,
                            style: AppTextStyles.caption
                                .copyWith(color: p.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final TextStyle stepStyle =
        AppTextStyles.body.copyWith(fontWeight: FontWeight.w700);

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      padding: MediaQuery.viewInsetsOf(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(s.cNewCard, style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.lg),
            Text('1.  ${s.cWhichVenue}', style: stepStyle),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _company?.id,
              isExpanded: true,
              decoration: InputDecoration(labelText: s.cVenue),
              items: companies
                  .map((AdminCompany c) => DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(c.name, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (String? id) => setState(() {
                _company = companies
                    .where((AdminCompany c) => c.id == id)
                    .firstOrNull;
              }),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('2.  ${s.cStepWhat}', style: stepStyle),
            const SizedBox(height: AppSpacing.sm),
            option(_NewPurpose.earn, Icons.add_card_rounded, s.cEarnShort,
                s.cEarnChoiceBody),
            option(_NewPurpose.spend, Icons.redeem_rounded, s.cSpendShort,
                s.cSpendChoiceBody),
            option(_NewPurpose.owner, Icons.help_outline_rounded,
                s.cLetOwnerChoose, s.cUnsetBody),
            const SizedBox(height: AppSpacing.md),
            Text('3.  ${s.cStepWhere}', style: stepStyle),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (final String place in s.cQuickPlaces)
                  ChoiceChip(
                    label: Text(place),
                    selected: _place.text.trim() == place,
                    onSelected: (_) => setState(() => _place.text = place),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _place,
              decoration: InputDecoration(
                hintText: s.cWhereHint,
                prefixIcon: const Icon(Icons.place_outlined),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.contactless_rounded),
              label: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(s.cCreateAndWrite),
            ),
          ],
        ),
      ),
    );
  }
}

class _Taps extends ConsumerStatefulWidget {
  const _Taps();

  @override
  ConsumerState<_Taps> createState() => _TapsState();
}

class _TapsState extends ConsumerState<_Taps> {
  bool _suspiciousOnly = false;
  late Future<List<NfcTapLog>> _future = _load();

  Future<List<NfcTapLog>> _load() => ref
      .read(nfcAdminRepositoryProvider)
      .adminTaps(suspiciousOnly: _suspiciousOnly);

  @override
  Widget build(BuildContext context) {
    final S s = ref.watch(sProvider);
    final AppPalette p = context.palette;
    final Map<String?, NfcCard> cardsById = <String?, NfcCard>{
      for (final NfcCard c
          in ref.watch(adminNfcCardsProvider).valueOrNull ?? const <NfcCard>[])
        c.id: c,
    };
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl, vertical: AppSpacing.sm),
          child: Row(
            children: <Widget>[
              FilterChip(
                label: Text(s.nfcSuspiciousOnly),
                selected: _suspiciousOnly,
                onSelected: (bool v) => setState(() {
                  _suspiciousOnly = v;
                  _future = _load();
                }),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<NfcTapLog>>(
            future: _future,
            builder: (_, AsyncSnapshot<List<NfcTapLog>> snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return ListView(children: <Widget>[
                  ErrorState(error: snap.error!),
                ]);
              }
              final List<NfcTapLog> list = snap.data ?? const <NfcTapLog>[];
              if (list.isEmpty) {
                return ListView(children: <Widget>[
                  EmptyState(title: s.nfcTapLog, icon: Icons.nfc_rounded),
                ]);
              }
              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.xl),
                itemCount: list.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: AppSpacing.lg),
                itemBuilder: (_, int i) {
                  final NfcTapLog t = list[i];
                  final NfcCard? card = cardsById[t.tagId];
                  return Row(
                    children: <Widget>[
                      Icon(
                        t.accepted
                            ? Icons.check_circle_rounded
                            : Icons.block_rounded,
                        size: 20,
                        color: t.accepted
                            ? AppColors.success
                            : AppColors.dangerText,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                                !t.accepted
                                    ? nfcResultLabel(s, t.result)
                                    : t.stampsDelta > 0
                                        ? '+${t.stampsDelta} ${s.stampWord}'
                                        : t.pointsDelta > 0
                                            ? '+${t.pointsDelta} ${s.coinLabel}'
                                            : s.cTapSpend,
                                style: AppTextStyles.body
                                    .copyWith(fontWeight: FontWeight.w600)),
                            Text(
                              <String>[
                                if (card != null)
                                  '${card.companyName} · ${card.title(s)}',
                                if (t.distanceM != null) '${t.distanceM} m',
                                if (t.note != null) t.note!,
                                if (t.createdAt != null) _stamp(t.createdAt!),
                              ].join(' · '),
                              style: AppTextStyles.caption
                                  .copyWith(color: p.textTertiary),
                            ),
                          ],
                        ),
                      ),
                      if (t.suspicious)
                        Icon(Icons.warning_amber_rounded,
                            size: 18, color: AppColors.catCoffee),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

String _stamp(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
}
