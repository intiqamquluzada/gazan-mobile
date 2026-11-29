import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/i18n/strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../loyalty/application/loyalty_providers.dart';
import '../../../loyalty/domain/loyalty_program.dart';
import '../../data/nfc_admin_repository.dart';
import 'nfc_card_strings.dart';
import 'nfc_card_ui.dart';

/// One screen to decide everything about a card, top to bottom:
/// what it does → what it gives → where it is → (more settings).
/// The owner uses it for their cards; an admin for any venue's card.
Future<void> showNfcCardSetup(
  BuildContext context,
  NfcCard card, {
  bool asAdmin = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _SetupSheet(card: card, asAdmin: asAdmin),
  );
}

class _SetupSheet extends ConsumerStatefulWidget {
  const _SetupSheet({required this.card, required this.asAdmin});

  final NfcCard card;
  final bool asAdmin;

  @override
  ConsumerState<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends ConsumerState<_SetupSheet> {
  static const List<int> _coinPresets = <int>[50, 100, 200, 500];
  static const List<int> _waitPresets = <int>[0, 60, 300, 900, 3600];
  static const List<int> _capPresets = <int>[1, 3, 5, 10];

  late NfcPurpose? _purpose = widget.card.purpose == NfcPurpose.unset
      ? null
      : widget.card.purpose;
  late bool _stamps = widget.card.kind == 'STAMP';
  late String? _programId = widget.card.programId;
  late int _coins =
      widget.card.pointsValue > 0 ? widget.card.pointsValue : 100;
  late int _stampsPerTap =
      widget.card.stampsValue > 0 ? widget.card.stampsValue : 1;
  late int _wait = widget.card.cooldownSec;
  late int _cap =
      widget.card.dailyCapPerUser > 0 ? widget.card.dailyCapPerUser : 3;
  late final TextEditingController _place =
      TextEditingController(text: widget.card.label ?? '');
  late final TextEditingController _customCoins = TextEditingController(
      text: _coinPresets.contains(_coins) ? '' : '$_coins');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _place.dispose();
    _customCoins.dispose();
    super.dispose();
  }

  String get _kind => switch (_purpose) {
        NfcPurpose.spend => 'SPEND',
        NfcPurpose.earn => _stamps ? 'STAMP' : 'POINTS',
        _ => 'UNASSIGNED',
      };

  Future<void> _save(List<LoyaltyProgram> programs) async {
    final S s = ref.read(sProvider);
    if (_purpose == null) {
      setState(() => _error = s.cPickPurpose);
      return;
    }
    if (_kind == 'STAMP' &&
        !programs.any((LoyaltyProgram p) => p.id == _programId)) {
      setState(() => _error = s.cStampCampaign);
      return;
    }
    if (_kind == 'POINTS' && (_coins < 1 || _coins > 100000)) {
      setState(() => _error = s.manualBadAmount);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ProviderContainer container =
        ProviderScope.containerOf(context, listen: false);
    try {
      final bool earn = _purpose == NfcPurpose.earn;
      await container.read(nfcAdminRepositoryProvider).assign(
            widget.card.id,
            kind: _kind,
            programId: _kind == 'STAMP' ? _programId : null,
            pointsValue: _kind == 'POINTS' ? _coins : null,
            stampsValue: _kind == 'STAMP' ? _stampsPerTap : null,
            label: _place.text.trim(),
            cooldownSec: earn ? _wait : null,
            dailyCapPerUser: earn ? _cap : null,
            asAdmin: widget.asAdmin,
          );
      container
        ..invalidate(myNfcCardsProvider)
        ..invalidate(adminNfcCardsProvider);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(s, e, fallback: s.failed));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final S s = ref.watch(sProvider);
    final AppPalette p = context.palette;
    final List<LoyaltyProgram> programs = widget.card.companyId.isEmpty
        ? const <LoyaltyProgram>[]
        : (ref.watch(programsForCompanyProvider(widget.card.companyId))
                    .valueOrNull ??
                const <LoyaltyProgram>[])
            .where((LoyaltyProgram x) => x.isOpen)
            .toList();
    final LoyaltyProgram? program = programs
        .where((LoyaltyProgram x) => x.id == _programId)
        .firstOrNull;

    final String? preview = switch (_kind) {
      'POINTS' => s.cPreviewCoins(_coins),
      'STAMP' => program == null
          ? null
          : s.cPreviewStamps(_stampsPerTap, program.title),
      'SPEND' => s.cPreviewSpend,
      _ => null,
    };

    int step = 0;
    String stepTitle(String t) => '${++step}.  $t';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(s.cSetupTitle, style: AppTextStyles.h2),
            if (widget.asAdmin && widget.card.companyName.isNotEmpty)
              Text(widget.card.companyName,
                  style:
                      AppTextStyles.bodySm.copyWith(color: p.textSecondary)),
            const SizedBox(height: AppSpacing.lg),

            // 1. What does it do?
            _StepTitle(stepTitle(s.cStepWhat)),
            Row(
              children: <Widget>[
                Expanded(
                  child: _PurposeChoice(
                    purpose: NfcPurpose.earn,
                    title: s.cEarnShort,
                    body: s.cEarnChoiceBody,
                    selected: _purpose == NfcPurpose.earn,
                    onTap: () => setState(() {
                      _purpose = NfcPurpose.earn;
                      _error = null;
                    }),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _PurposeChoice(
                    purpose: NfcPurpose.spend,
                    title: s.cSpendShort,
                    body: s.cSpendChoiceBody,
                    selected: _purpose == NfcPurpose.spend,
                    onTap: () => setState(() {
                      _purpose = NfcPurpose.spend;
                      _error = null;
                    }),
                  ),
                ),
              ],
            ),

            // 2. What does it give? (earning cards only)
            if (_purpose == NfcPurpose.earn) ...<Widget>[
              const SizedBox(height: AppSpacing.xl),
              _StepTitle(stepTitle(s.cStepReward)),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                      value: false,
                      icon: const Icon(Icons.toll_rounded, size: 18),
                      label: Text(s.cCoins)),
                  ButtonSegment<bool>(
                      value: true,
                      icon: const Icon(Icons.approval_rounded, size: 18),
                      label: Text(s.cStamps)),
                ],
                selected: <bool>{_stamps},
                onSelectionChanged: (Set<bool> v) =>
                    setState(() => _stamps = v.first),
              ),
              const SizedBox(height: AppSpacing.md),
              if (!_stamps) ...<Widget>[
                Text(s.cCoinAmount, style: AppTextStyles.bodySm),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    for (final int n in _coinPresets)
                      ChoiceChip(
                        label: Text('+$n'),
                        selected: _coins == n && _customCoins.text.isEmpty,
                        onSelected: (_) => setState(() {
                          _coins = n;
                          _customCoins.clear();
                        }),
                      ),
                    SizedBox(
                      width: 110,
                      child: TextField(
                        controller: _customCoins,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: s.hintNumber,
                        ),
                        onChanged: (String v) => setState(() {
                          final int? n = int.tryParse(v.trim());
                          if (n != null) _coins = n;
                        }),
                      ),
                    ),
                  ],
                ),
              ] else ...<Widget>[
                if (programs.isEmpty)
                  _Note(
                    text: s.cNoCampaign,
                    action: widget.asAdmin
                        ? null
                        : TextButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                              GoRouter.of(context).push('/business/programs');
                            },
                            child: Text(s.cOpenCampaigns),
                          ),
                  )
                else ...<Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: program?.id,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.cStampCampaign),
                    items: <DropdownMenuItem<String>>[
                      for (final LoyaltyProgram x in programs)
                        DropdownMenuItem<String>(
                            value: x.id,
                            child: Text(x.title,
                                overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (String? v) => setState(() => _programId = v),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(s.cStampsPerTap, style: AppTextStyles.bodySm),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: <Widget>[
                      for (final int n in const <int>[1, 2, 3])
                        ChoiceChip(
                          label: Text('+$n'),
                          selected: _stampsPerTap == n,
                          onSelected: (_) =>
                              setState(() => _stampsPerTap = n),
                        ),
                    ],
                  ),
                ],
              ],
            ],

            // Where is it?
            if (_purpose != null) ...<Widget>[
              const SizedBox(height: AppSpacing.xl),
              _StepTitle(stepTitle(s.cStepWhere)),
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
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: s.cWhereHint,
                  prefixIcon: const Icon(Icons.place_outlined),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],

            // More settings (earning cards only).
            if (_purpose == NfcPurpose.earn) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: Text(s.cAdvanced,
                      style: AppTextStyles.body
                          .copyWith(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    s.cLimits(nfcWaitLabel(s, _wait), _cap),
                    style:
                        AppTextStyles.caption.copyWith(color: p.textSecondary),
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(s.cRepeat, style: AppTextStyles.bodySm),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        for (final int w in _waitPresets)
                          ChoiceChip(
                            label: Text(nfcWaitLabel(s, w)),
                            selected: _wait == w,
                            onSelected: (_) => setState(() => _wait = w),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(s.cDailyCap, style: AppTextStyles.bodySm),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: <Widget>[
                        for (final int c in _capPresets)
                          ChoiceChip(
                            label: Text(s.cTimes(c)),
                            selected: _cap == c,
                            onSelected: (_) => setState(() => _cap = c),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            ],

            if (preview != null) ...<Widget>[
              const SizedBox(height: AppSpacing.lg),
              _Preview(title: s.cPreviewTitle, body: preview, purpose: _purpose!),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(_error!,
                  style: AppTextStyles.bodySm
                      .copyWith(color: AppColors.dangerText)),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _saving ? null : () => _save(programs),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(s.cSave),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(text,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
      );
}

class _PurposeChoice extends StatelessWidget {
  const _PurposeChoice({
    required this.purpose,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final NfcPurpose purpose;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ({Color bg, Color fg, IconData icon}) st =
        nfcPurposeStyle(context, purpose);
    return Material(
      color: selected ? st.bg : p.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              width: selected ? 2 : 1,
              color: selected ? st.fg : p.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(st.icon, color: st.fg),
                  const Spacer(),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 20,
                    color: selected ? st.fg : p.textTertiary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(title,
                  style:
                      AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(body,
                  style:
                      AppTextStyles.caption.copyWith(color: p.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.title, required this.body, required this.purpose});

  final String title;
  final String body;
  final NfcPurpose purpose;

  @override
  Widget build(BuildContext context) {
    final ({Color bg, Color fg, IconData icon}) st =
        nfcPurposeStyle(context, purpose);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: st.bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.contactless_rounded, color: st.fg),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text.rich(
              TextSpan(children: <InlineSpan>[
                TextSpan(
                    text: '$title: ',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: body),
              ]),
              style: AppTextStyles.bodySm,
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(text, style: AppTextStyles.bodySm),
          if (action != null) action!,
        ],
      ),
    );
  }
}
