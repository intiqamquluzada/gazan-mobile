import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/i18n/strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/error_state.dart';
import '../../data/nfc_admin_repository.dart';
import 'nfc_card_strings.dart';
import 'nfc_card_ui.dart';

/// One NFC card per venue: every card opens the customer's window on the
/// till, so the only thing to set is where the card is.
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
  late final TextEditingController _place =
      TextEditingController(text: widget.card.label ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final S s = ref.read(sProvider);
    setState(() {
      _saving = true;
      _error = null;
    });
    final ProviderContainer container =
        ProviderScope.containerOf(context, listen: false);
    try {
      await container.read(nfcAdminRepositoryProvider).assign(
            widget.card.id,
            kind: 'SPEND',
            label: _place.text.trim(),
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
    final ({Color bg, Color fg, IconData icon}) st =
        nfcPurposeStyle(context, NfcPurpose.spend);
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
                  style: AppTextStyles.bodySm.copyWith(color: p.textSecondary)),
            const SizedBox(height: AppSpacing.lg),
            Container(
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
                    child: Text('${s.cHowEarn}\n${s.cHowSpend}',
                        style: AppTextStyles.bodySm),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(s.cStepWhere,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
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
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: s.cWhereHint,
                prefixIcon: const Icon(Icons.place_outlined),
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(_error!,
                  style: AppTextStyles.bodySm.copyWith(color: AppColors.dangerText)),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _saving ? null : _save,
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
