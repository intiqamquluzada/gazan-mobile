import '../../../core/i18n/plural.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/i18n/strings_panel2.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/nfc/nfc_reader.dart';
import '../../../core/platform/app_variant.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../nfc/data/nfc_admin_repository.dart';
import '../../nfc/presentation/cards/nfc_card_setup_sheet.dart';
import '../../nfc/presentation/cards/nfc_card_strings.dart';
import '../../nfc/presentation/cards/nfc_card_ui.dart';

/// The card the owner scanned last, outlined in the list.
final StateProvider<String?> _scannedCardProvider =
    StateProvider<String?>((Ref ref) => null);

/// Business → "NFC kartlar". Every card is one of two things — it *earns*
/// (stamp / coins) or it *spends* (opens the customer's gifts on the till) —
/// and has a place ("Kassa 1"). The list is grouped that way; scanning a
/// card shows which one it is and opens its settings.
class BusinessNfcScreen extends ConsumerWidget {
  const BusinessNfcScreen({super.key});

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
          .identify(token: token, tagUid: read.uid.isEmpty ? null : read.uid);
      container.read(_scannedCardProvider.notifier).state = card.id;
      container.invalidate(myNfcCardsProvider);
      if (context.mounted) await showNfcCardSetup(context, card);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.errorTryAgain)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = ref.watch(sProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.nfcCards),
          bottom: TabBar(
            tabs: <Widget>[
              Tab(text: s.nfcCards),
              Tab(text: s.nfcTapLog),
            ],
          ),
        ),
        floatingActionButton: PlatformCaps.hasNfc
            ? FloatingActionButton.extended(
                onPressed: () => _scan(context, ref),
                icon: const Icon(Icons.contactless_rounded),
                label: Text(s.cScanCard),
              )
            : null,
        body: const TabBarView(
          children: <Widget>[_CardsTab(), _TapsTab()],
        ),
      ),
    );
  }
}

class _CardsTab extends ConsumerWidget {
  const _CardsTab();

  Future<void> _toggle(BuildContext context, WidgetRef ref, NfcCard card) async {
    final S s = ref.read(sProvider);
    final ProviderContainer container =
        ProviderScope.containerOf(context, listen: false);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (card.isActive) {
      final bool ok = await showConfirmSheet(
        context,
        title: s.cBlockTitle,
        body: s.cBlockBody,
        confirmLabel: s.nfcBlock,
        cancelLabel: s.cancel,
        icon: Icons.block_rounded,
      );
      if (!ok) return;
    }
    try {
      await container.read(nfcAdminRepositoryProvider).setStatus(
            card.id,
            card.isActive ? 'LOST' : 'ACTIVE',
            asAdmin: false,
          );
      container.invalidate(myNfcCardsProvider);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text(errorText(s, e, fallback: s.failed))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = ref.watch(sProvider);
    final AsyncValue<List<NfcCard>> cards = ref.watch(myNfcCardsProvider);
    final Map<String, NfcCardActivity> activity = NfcCardActivity.fromTaps(
        ref.watch(myNfcTapsProvider).valueOrNull ?? const <NfcTapLog>[]);
    final String? scanned = ref.watch(_scannedCardProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(myNfcCardsProvider)
          ..invalidate(myNfcTapsProvider);
      },
      child: cards.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, _) => ListView(children: <Widget>[
          ErrorState(
              error: e, onRetry: () => ref.invalidate(myNfcCardsProvider)),
        ]),
        data: (List<NfcCard> list) {
          final List<NfcCard> unset = list
              .where((NfcCard c) => c.purpose == NfcPurpose.unset)
              .toList();
          final List<NfcCard> earn =
              list.where((NfcCard c) => c.purpose == NfcPurpose.earn).toList();
          final List<NfcCard> spend = list
              .where((NfcCard c) => c.purpose == NfcPurpose.spend)
              .toList();

          Widget tile(NfcCard c) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: NfcCardTile(
                  card: c,
                  s: s,
                  activity: activity[c.id],
                  highlight: c.id == scanned,
                  onSetUp: () => showNfcCardSetup(context, c),
                  // Only the platform can lift a revoke.
                  onToggle: c.status == 'REVOKED'
                      ? null
                      : () => _toggle(context, ref, c),
                  footer: c.status == 'REVOKED'
                      ? Text(s.pNfcRevokedContactAdmin,
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.dangerText))
                      : null,
                ),
              );

          return ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 100),
            children: <Widget>[
              NfcHowItWorks(
                s: s,
                initiallyExpanded: list.isEmpty || unset.isNotEmpty,
              ),
              if (list.isEmpty)
                EmptyState(
                  title: s.cEmptyTitle,
                  subtitle: s.cEmptyBody,
                  icon: Icons.contactless_rounded,
                ),
              if (unset.isNotEmpty) ...<Widget>[
                NfcSectionHeader(
                    title: s.cUnsetTitle,
                    count: unset.length,
                    purpose: NfcPurpose.unset),
                for (final NfcCard c in unset) tile(c),
              ],
              if (earn.isNotEmpty) ...<Widget>[
                NfcSectionHeader(
                    title: s.cEarnTitle,
                    count: earn.length,
                    purpose: NfcPurpose.earn),
                for (final NfcCard c in earn) tile(c),
              ],
              if (spend.isNotEmpty) ...<Widget>[
                NfcSectionHeader(
                    title: s.cSpendTitle,
                    count: spend.length,
                    purpose: NfcPurpose.spend),
                for (final NfcCard c in spend) tile(c),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TapsTab extends ConsumerWidget {
  const _TapsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final S s = ref.watch(sProvider);
    final AsyncValue<List<NfcTapLog>> taps = ref.watch(myNfcTapsProvider);
    final Map<String, NfcCard> byId = <String, NfcCard>{
      for (final NfcCard c
          in ref.watch(myNfcCardsProvider).valueOrNull ?? const <NfcCard>[])
        c.id: c,
    };
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(myNfcTapsProvider),
      child: taps.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, _) => ListView(children: <Widget>[
          ErrorState(error: e, onRetry: () => ref.invalidate(myNfcTapsProvider)),
        ]),
        data: (List<NfcTapLog> list) {
          if (list.isEmpty) {
            return ListView(children: <Widget>[
              EmptyState(title: s.nfcTapLog, icon: Icons.contactless_rounded),
            ]);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.xl),
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: AppSpacing.lg),
            itemBuilder: (_, int i) =>
                NfcTapRow(tap: list[i], card: byId[list[i].tagId], s: s),
          );
        },
      ),
    );
  }
}

/// One tap: what happened, on which card, when.
class NfcTapRow extends StatelessWidget {
  const NfcTapRow({super.key, required this.tap, required this.s, this.card});

  final NfcTapLog tap;
  final NfcCard? card;
  final S s;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final DateTime? at = tap.createdAt;
    final String when = at == null
        ? ''
        : '${at.hour.toString().padLeft(2, '0')}:'
            '${at.minute.toString().padLeft(2, '0')} · ${at.day}.${at.month}';
    final String place = card?.title(s) ?? '';
    final String what = !tap.accepted
        ? nfcResultLabel(s, tap.result)
        : tap.stampsDelta > 0
            ? '+${s.stampCount(tap.stampsDelta)}'
            : tap.pointsDelta > 0
                ? '+${tap.pointsDelta} ${s.coinLabel}'
                : s.cTapSpend;
    return Row(
      children: <Widget>[
        Icon(
          tap.accepted ? Icons.check_circle_rounded : Icons.block_rounded,
          size: 20,
          color: tap.accepted ? AppColors.success : AppColors.dangerText,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(what,
                  style: AppTextStyles.body
                      .copyWith(fontWeight: FontWeight.w600)),
              Text(
                <String>[if (place.isNotEmpty) place, when].join(' · '),
                style: AppTextStyles.caption.copyWith(color: p.textTertiary),
              ),
            ],
          ),
        ),
        if (tap.suspicious)
          Icon(Icons.warning_amber_rounded,
              size: 18, color: AppColors.catCoffee),
      ],
    );
  }
}
