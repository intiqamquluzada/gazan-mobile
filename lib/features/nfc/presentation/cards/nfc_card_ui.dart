import 'package:flutter/material.dart';

import '../../../../core/i18n/strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/nfc_admin_repository.dart';
import 'nfc_card_strings.dart';

/// The only two jobs a card can have, plus "not decided yet".
enum NfcPurpose { earn, spend, unset }

extension NfcCardPurpose on NfcCard {
  NfcPurpose get purpose => switch (kind) {
        'STAMP' || 'POINTS' => NfcPurpose.earn,
        'SPEND' => NfcPurpose.spend,
        _ => NfcPurpose.unset,
      };

  /// What a customer gets from this card, in one sentence.
  String whatItDoes(S s) => switch (kind) {
        'POINTS' => s.cDoesCoins(pointsValue),
        'STAMP' => s.cDoesStamps(stampsValue, programTitle ?? s.cStamps),
        'SPEND' => s.cDoesSpend,
        _ => s.cUnsetBody,
      };

  String title(S s) {
    final String? l = label?.trim();
    return l == null || l.isEmpty ? s.cNoName : l;
  }
}

/// "5 dəq sonra", "1 saat sonra", "dərhal".
String nfcWaitLabel(S s, int seconds) {
  if (seconds <= 0) return s.cNoWait;
  if (seconds >= 3600 && seconds % 3600 == 0) return s.cAfterHour(seconds ~/ 3600);
  return s.cAfterMin((seconds / 60).ceil());
}

/// "indicə", "12 dəq əvvəl", "3 saat əvvəl", "2 gün əvvəl".
String nfcAgo(S s, DateTime at) {
  final Duration d = DateTime.now().difference(at);
  if (d.inMinutes < 1) return s.cJustNow;
  if (d.inMinutes < 60) return s.cMinAgo(d.inMinutes);
  if (d.inHours < 24) return s.cHourAgo(d.inHours);
  return s.cDayAgo(d.inDays);
}

/// Accent per purpose: orange for earning, gold for gifts, grey for unset.
({Color bg, Color fg, IconData icon}) nfcPurposeStyle(
    BuildContext context, NfcPurpose p) {
  final AppPalette pal = context.palette;
  return switch (p) {
    NfcPurpose.earn => (
        bg: AppColors.caramelSoft,
        fg: AppColors.action,
        icon: Icons.add_card_rounded,
      ),
    NfcPurpose.spend => (
        bg: AppColors.rewardSoft,
        fg: AppColors.onReward,
        icon: Icons.redeem_rounded,
      ),
    NfcPurpose.unset => (
        bg: pal.surfaceMuted,
        fg: pal.textSecondary,
        icon: Icons.help_outline_rounded,
      ),
  };
}

/// Per-card activity worked out from the tap log.
class NfcCardActivity {
  const NfcCardActivity({this.last, this.today = 0});

  final DateTime? last;
  final int today;

  static Map<String, NfcCardActivity> fromTaps(List<NfcTapLog> taps) {
    final Map<String, NfcCardActivity> out = <String, NfcCardActivity>{};
    final DateTime now = DateTime.now();
    for (final NfcTapLog t in taps) {
      final String? id = t.tagId;
      final DateTime? at = t.createdAt;
      if (id == null || at == null || !t.accepted) continue;
      final NfcCardActivity prev = out[id] ?? const NfcCardActivity();
      final bool isToday =
          at.year == now.year && at.month == now.month && at.day == now.day;
      out[id] = NfcCardActivity(
        last: prev.last == null || at.isAfter(prev.last!) ? at : prev.last,
        today: prev.today + (isToday ? 1 : 0),
      );
    }
    return out;
  }
}

/// "Kartlar necə işləyir" — three short lines, collapsible.
class NfcHowItWorks extends StatelessWidget {
  const NfcHowItWorks({super.key, required this.s, this.initiallyExpanded = true});

  final S s;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    Widget line(NfcPurpose purpose, String text, {IconData? icon}) {
      final ({Color bg, Color fg, IconData icon}) st =
          nfcPurposeStyle(context, purpose);
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(color: st.bg, shape: BoxShape.circle),
              child: Icon(icon ?? st.icon, size: 17, color: st.fg),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(text, style: AppTextStyles.bodySm),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: p.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          childrenPadding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
          leading: Icon(Icons.lightbulb_outline_rounded, color: AppColors.action),
          title: Text(s.cHowTitle,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
          children: <Widget>[
            line(NfcPurpose.earn, s.cHowEarn),
            line(NfcPurpose.spend, s.cHowSpend),
            line(NfcPurpose.unset, s.cHowPlace, icon: Icons.place_outlined),
          ],
        ),
      ),
    );
  }
}

/// Section title with a count bubble.
class NfcSectionHeader extends StatelessWidget {
  const NfcSectionHeader({
    super.key,
    required this.title,
    required this.count,
    required this.purpose,
  });

  final String title;
  final int count;
  final NfcPurpose purpose;

  @override
  Widget build(BuildContext context) {
    final ({Color bg, Color fg, IconData icon}) st =
        nfcPurposeStyle(context, purpose);
    return Padding(
      padding: const EdgeInsets.only(
          top: AppSpacing.lg, bottom: AppSpacing.sm, left: 4),
      child: Row(
        children: <Widget>[
          Icon(st.icon, size: 18, color: st.fg),
          const SizedBox(width: AppSpacing.sm),
          Text(title, style: AppTextStyles.h3),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: st.bg,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: Text('$count',
                style: AppTextStyles.caption
                    .copyWith(color: st.fg, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// One physical card: where it is, what it does, how it's been used, and
/// the two actions an owner needs (change it, block it).
class NfcCardTile extends StatelessWidget {
  const NfcCardTile({
    super.key,
    required this.card,
    required this.s,
    required this.onSetUp,
    this.onToggle,
    this.activity,
    this.highlight = false,
    this.footer,
  });

  final NfcCard card;
  final S s;
  final VoidCallback onSetUp;

  /// Block / unblock. Null hides the button (e.g. revoked for an owner).
  final VoidCallback? onToggle;
  final NfcCardActivity? activity;

  /// Just scanned — draw attention to it.
  final bool highlight;

  /// Extra line under the actions (admin: venue, UID, rotate).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final NfcPurpose purpose = card.purpose;
    final ({Color bg, Color fg, IconData icon}) st =
        nfcPurposeStyle(context, purpose);
    final bool active = card.isActive;
    final NfcCardActivity act = activity ?? const NfcCardActivity();

    final List<String> facts = <String>[
      if (purpose == NfcPurpose.earn)
        s.cLimits(nfcWaitLabel(s, card.cooldownSec), card.dailyCapPerUser),
      if (act.last != null) s.cLastTap(nfcAgo(s, act.last!)) else s.cNeverTapped,
      if (act.today > 0) s.cToday(act.today),
    ];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          width: highlight ? 2 : 1,
          color: highlight
              ? AppColors.action
              : active
                  ? p.border
                  : AppColors.danger.withValues(alpha: 0.4),
        ),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: st.bg,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(st.icon, color: st.fg),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.place_outlined,
                            size: 15, color: p.textTertiary),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(card.title(s),
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.h3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      card.whatItDoes(s),
                      style: AppTextStyles.body.copyWith(
                        color: purpose == NfcPurpose.unset
                            ? AppColors.dangerText
                            : p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!active)
                _Badge(
                    text: nfcStatusLabel(s, card.status),
                    color: AppColors.dangerText,
                    bg: p.dangerSoft)
              else if (!card.isWritten)
                _Badge(
                    text: s.nfcNotWritten,
                    color: AppColors.dangerText,
                    bg: p.dangerSoft),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            facts.join('  ·  '),
            style: AppTextStyles.caption.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: purpose == NfcPurpose.unset
                    ? FilledButton.icon(
                        onPressed: onSetUp,
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: Text(s.cSetUp),
                      )
                    : OutlinedButton.icon(
                        onPressed: onSetUp,
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: Text(s.cChange),
                      ),
              ),
              if (onToggle != null) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                TextButton.icon(
                  onPressed: onToggle,
                  icon: Icon(
                    active ? Icons.block_rounded : Icons.lock_open_rounded,
                    size: 18,
                    color: active ? AppColors.dangerText : AppColors.successText,
                  ),
                  label: Text(
                    active ? s.nfcBlock : s.nfcUnblock,
                    style: TextStyle(
                        color: active
                            ? AppColors.dangerText
                            : AppColors.successText),
                  ),
                ),
              ],
            ],
          ),
          if (footer != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            footer!,
          ],
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color, required this.bg});

  final String text;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Text(text,
            style: AppTextStyles.caption
                .copyWith(color: color, fontWeight: FontWeight.w600)),
      );
}
