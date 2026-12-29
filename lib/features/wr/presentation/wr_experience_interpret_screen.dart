// Góc nhìn tổng thể: màn tầng trong của tab Hiểu mình (`uSca`, mockup v586).
//
// Theo "Logic đọc hiểu mình.docx" (15/10/2026) và mockup v77:
// `screenExpInterpret` (nay là trang `uSca`), `screenExpByReflect`, `screenExpPillarReflect`,
// `screenExpBySurvey`, `screenExpPillarSurvey`, `screenExpSynthesis`. Mỗi màn
// con là một lượt mở route riêng (`/wr/experience-interpret?tab=1|2|3`, bên
// trong một nhóm thêm `&pillar=s|c|a`), nên nút quay lại đưa về đúng màn trước.
//
// Hai nguồn đọc, hai chủ ngữ: phần từ những lần nhìn lại lấy NGƯỜI DÙNG làm
// chủ ngữ; phần từ khảo sát lấy MÔI TRƯỜNG làm chủ ngữ. Hai phần đó là dữ liệu
// của người dùng nên luôn miễn phí; Tổng quan và chặng là việc hệ thống đọc
// ra nên là Premium.
//
// Khối "Bạn đang khó ở chỗ nào" do AI viết (Edge Function `wr-experience-read`,
// xem [wrExperienceAiReadingProvider]). Chưa đủ ngưỡng, chưa cho phép AI, hay
// câu trượt phép thử thì khối im lặng và màn hình chỉ hiện số đếm.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_career_health.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_experience_reading.dart';
import '../../../core/data/wr_reading_feedback_repository.dart';
import '../../../core/logic/wr_gap_matrix.dart';
import '../../../core/logic/wr_insight_rules.dart' show WrConditionBand;
import '../../../core/logic/wr_overview_reading.dart';
import '../../../core/logic/wr_thresholds.dart';
import '../../../core/logic/wr_ui_copy.dart';
import '../../../core/logic/wr_sca_deep_dive.dart';
import '../../../core/logic/wr_self_check_questions.dart';
import '../../../core/models/wr_content.dart';
import '../../../core/models/wr_episode.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_ai_consent_sheet.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../ai_consent_providers.dart';
import '../label_providers.dart';
import '../wr_providers.dart';
import 'widgets/wr_fix_reading.dart';
import 'wr_discover_screen.dart' show scriptPillarColor;

/// Có kết quả khảo sát đủ câu chưa: 20 câu, hoặc 15 câu nếu làm bộ cũ.
bool _hasSurvey(ScaSelfCheckResponse? latest) =>
    latest != null && surveyIsComplete(latest.answers);

Color get kCondUpColor => WrTokens.accentAquaText;
Color get kCondMidColor => WrTokens.amber;
Color get kCondDownColor => WrTokens.accentCoral;

Color condColor(CondLevel? level) => switch (level) {
  CondLevel.up => kCondUpColor,
  CondLevel.mid => kCondMidColor,
  CondLevel.down => kCondDownColor,
  null => WrTokens.textMuted,
};

String _surveyPath([SelfCheckPillar? p]) =>
    '/wr/experience-interpret?tab=2${p == null ? '' : '&pillar=${p.name}'}';

class WrExperienceInterpretScreen extends ConsumerWidget {
  const WrExperienceInterpretScreen({
    super.key,
    this.initialTab = 0,
    this.pillar,
  });

  /// 0 = Góc nhìn tổng thể, 1 = từ những lần nhìn lại, 2 = từ điều kiện quanh bạn,
  /// 3 = tổng quan.
  final int initialTab;

  /// Với [initialTab] 2: mở thẳng các điều kiện của một nhóm.
  final SelfCheckPillar? pillar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodes =
        ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final selfChecks =
        ref.watch(wrSelfCheckHistoryProvider).valueOrNull ?? const [];
    final latestCheck = selfChecks.isEmpty ? null : selfChecks.first;
    final hasSurvey = _hasSurvey(latestCheck);
    // Tài liệu §2: phạm vi đọc là toàn bộ lịch sử, không phải cửa sổ 30 ngày.
    final tally = pillarTally(episodes, situations);
    final reflectionTotal = episodes.length;
    final premium =
        ref
            .watch(wrEntitlementProvider)
            .valueOrNull
            ?.canUseFeature(WrPremiumFeature.selfCheckDeepDive) ??
        false;
    final readingTitle = tr('Góc nhìn tổng thể', 'Overall picture');

    switch (initialTab) {
      case 1:
        final p = pillar;
        if (p != null && reflectionTotal > 0) {
          final n = tally.appearance[p] ?? 0;
          return WrDetailScaffold(
            art: WrHeroArt.understand,
            backLabel: tr('Từ những lần bạn nhìn lại', 'From your look-backs'),
            eyebrow: p.displayName,
            title: tr(
              '$n trong $reflectionTotal lần nhìn lại',
              '$n of $reflectionTotal look-backs',
            ),
            children: [
              _ExpPillarReflectView(
                pillar: p,
                total: reflectionTotal,
                stories: recurringStories(episodes, situations, p),
              ),
            ],
          );
        }
        return WrDetailScaffold(
          art: WrHeroArt.understand,
          backLabel: readingTitle,
          eyebrow: readingTitle,
          title: tr('Từ những lần bạn nhìn lại', 'From your look-backs'),
          children: [
            _ExpByReflectView(
              total: reflectionTotal,
              tally: tally,
              episodes: episodes,
              situations: situations,
            ),
          ],
        );
      case 2:
        final p = pillar;
        if (p != null && hasSurvey && latestCheck != null) {
          return WrDetailScaffold(
            art: WrHeroArt.understand,
            backLabel: tr(
              'Từ điều kiện quanh bạn',
              'From the conditions around you',
            ),
            eyebrow: p.displayName,
            title: pillarCondLabel(latestCheck.answers, p).text,
            children: [
              _ExpPillarBothSidesView(
                pillar: p,
                latest: latestCheck,
                side1: pillarStories(episodes, situations, p),
                recurring: recurringStories(episodes, situations, p),
              ),
            ],
          );
        }
        return WrDetailScaffold(
          art: WrHeroArt.understand,
          backLabel: readingTitle,
          eyebrow: readingTitle,
          title: tr('Từ điều kiện quanh bạn', 'From the conditions around you'),
          children: [
            _ExpBySurveyView(latestCheck: latestCheck, hasSurvey: hasSurvey),
          ],
        );
      case 3:
        return WrDetailScaffold(
          art: WrHeroArt.understand,
          backLabel: readingTitle,
          eyebrow: readingTitle,
          title: tr('Tổng quan', 'Overview'),
          children: [
            _ExpSynthesisView(
              premium: premium,
              episodes: episodes,
              latestCheck: latestCheck,
              hasSurvey: hasSurvey,
            ),
          ],
        );
    }

    // Bộ 15 câu cũ vẫn là kết quả của người dùng, nhưng "Đọc cả hai phía" chỉ
    // đọc được bộ 20 câu.
    final legacy = latestCheck != null && isLegacySurvey(latestCheck.answers);
    final full = hasSurvey && !legacy;
    final bothSides = _BothSidesCard(
      full: full,
      answered: latestCheck == null || legacy ? 0 : latestCheck.answers.length,
      premium: premium,
      episodes: episodes,
      latestCheck: latestCheck,
    );

    return WrDetailScaffold(
      art: WrHeroArt.understand,
      backLabel: tr('Hiểu mình', 'Understand'),
      eyebrow: tr('Hiểu mình', 'Understand'),
      title: readingTitle,
      trailing: const WrProfileAvatar(),
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Từ phía bạn, hay từ cách công việc được tổ chức?',
              'From your side, or from how work is organised?',
            ),
          ),
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        // Đủ khảo sát thì phần đọc đứng đầu, chưa đủ thì đứng cuối (`uSca` v586).
        if (full) ...[bothSides, const SizedBox(height: 14)],
        _LookBacksCard(tally: tally, hasSurvey: hasSurvey),
        const SizedBox(height: 14),
        _ConditionsCard(latest: latestCheck, hasSurvey: hasSurvey),
        if (!full) ...[const SizedBox(height: 14), bothSides],
      ],
    );
  }
}

/// "Từ những lần bạn nhìn lại" (`uSca` v586): nhóm nổi nhất và thanh từng nhóm.
class _LookBacksCard extends StatelessWidget {
  const _LookBacksCard({required this.tally, required this.hasSurvey});

  final PillarTally tally;
  final bool hasSurvey;

  @override
  Widget build(BuildContext context) {
    final counts = tally.appearance;
    final total = tally.classified;
    final dom = _dominant(tally);
    final rank = [...SelfCheckPillar.values]
      ..sort((a, b) {
        final byCount = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
        return byCount != 0 ? byCount : a.index.compareTo(b.index);
      });
    final shown = rank.where((p) => (counts[p] ?? 0) > 0).toList();
    final missing = rank.where((p) => (counts[p] ?? 0) == 0).toList();

    return WrCard(
      key: const Key('wr_overall_look_backs'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WrEyebrow(tr('Từ những lần bạn nhìn lại', 'From your look-backs')),
          const SizedBox(height: 10),
          WrParagraph(
            dom == null
                ? tr(
                    'Chưa có lần nhìn lại nào để đọc.',
                    'No look-backs to read yet.',
                  )
                : tr(
                    '${dom.displayName} xuất hiện nhiều nhất: ${counts[dom]} '
                        'trên $total lần nhìn lại.',
                    '${dom.displayName} comes up most: ${counts[dom]} of '
                        '$total look-backs.',
                  ),
            textAlign: TextAlign.start,
            style: _lead,
          ),
          for (final (i, p) in shown.indexed) ...[
            const SizedBox(height: 6),
            InkWell(
              key: Key('wr_overall_row_${p.name}'),
              // Có khảo sát thì mở cả hai phía của nhóm; chưa có thì mở phía
              // những lần nhìn lại.
              onTap: () => context.push(
                hasSurvey
                    ? _surveyPath(p)
                    : '/wr/experience-interpret?tab=1&pillar=${p.name}',
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            wrKeepCompounds(p.displayName),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: WrTokens.textTitle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${counts[p]} / $total ›',
                          style: TextStyle(
                            fontSize: 14,
                            color: WrTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (counts[p] ?? 0) / total,
                        minHeight: 7,
                        backgroundColor: WrTokens.bgSubtle,
                        color: i == 0
                            ? WrTokens.accentNavy
                            : WrTokens.accentNavy.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(
                tr(
                  'Chưa có câu chuyện nào ở '
                      '${missing.map((p) => p.displayName).join(', ')}.',
                  'No stories yet in '
                      '${missing.map((p) => p.displayName).join(', ')}.',
                ),
              ),
              style: _tiny,
            ),
          ],
        ],
      ),
    );
  }
}

/// "Từ điều kiện quanh bạn" (`uSca` v586): tình trạng khảo sát và nút làm.
class _ConditionsCard extends StatelessWidget {
  const _ConditionsCard({required this.latest, required this.hasSurvey});

  final ScaSelfCheckResponse? latest;
  final bool hasSurvey;

  @override
  Widget build(BuildContext context) {
    final l = latest;
    final total = kSelfCheckQuestions.length;
    final legacy = l != null && isLegacySurvey(l.answers);
    final full = hasSurvey && !legacy;
    final answered = l == null || legacy ? 0 : l.answers.length;
    void open() => context.push('/wr/self-check');

    return WrCard(
      key: const Key('wr_overall_conditions'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WrEyebrow(
            tr('Từ điều kiện quanh bạn', 'From the conditions around you'),
          ),
          const SizedBox(height: 6),
          if (l != null && hasSurvey) ...[
            // Kết quả đã làm luôn mở đọc lại được, kể cả bộ 15 câu cũ.
            InkWell(
              key: const Key('wr_overall_conditions_open'),
              onTap: () => context.push(_surveyPath()),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      wrKeepCompounds(
                        tr(
                          'Bạn đã trả lời đủ '
                              '${surveyQuestionsOf(l.answers).length} câu, '
                              '${selfCheckDateLabel(l.takenAt)}.',
                          'You answered all '
                              '${surveyQuestionsOf(l.answers).length} '
                              'questions, ${selfCheckDateLabel(l.takenAt)}.',
                        ),
                      ),
                      style: _para,
                    ),
                  ),
                  Text(' ›', style: _para),
                ],
              ),
            ),
            if (legacy) ...[
              const SizedBox(height: 6),
              Text(wrKeepCompounds(kSurveySetChangedNote), style: _para),
            ],
          ] else
            Text(
              wrKeepCompounds(
                answered > 0
                    ? tr(
                        'Bạn đã trả lời $answered/$total câu.',
                        'You have answered $answered/$total questions.',
                      )
                    : tr(
                        '$total câu hỏi nhanh, khoảng 4 phút.',
                        '$total quick questions, about 4 minutes.',
                      ),
              ),
              style: _para,
            ),
          if (!full && answered > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (answered / total).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: WrTokens.bgSubtle,
                color: WrTokens.ctaBg,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (full)
            _ghostButton(
              const Key('wr_overall_survey'),
              tr('Cập nhật khảo sát', 'Update the survey'),
              open,
            )
          else
            _primaryButton(
              const Key('wr_overall_survey'),
              hasSurvey
                  ? kSurveyTakeNewSet
                  : answered > 0
                  ? tr(
                      'Làm tiếp ($answered/$total)',
                      'Continue ($answered/$total)',
                    )
                  : tr('Bắt đầu ngay', 'Start now'),
              open,
            ),
          if (full &&
              l != null &&
              surveyIsStale(l.takenAt, DateTime.now())) ...[
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(kSurveyStaleNote),
              key: const Key('wr_overall_survey_stale'),
              style: _tiny,
            ),
          ],
        ],
      ),
    );
  }
}

/// "Đọc cả hai phía" (`uSca` v586), phần Premium của trang.
class _BothSidesCard extends StatelessWidget {
  const _BothSidesCard({
    required this.full,
    required this.answered,
    required this.premium,
    required this.episodes,
    required this.latestCheck,
  });

  final bool full;
  final int answered;
  final bool premium;
  final List<ReflectionEpisode> episodes;
  final ScaSelfCheckResponse? latestCheck;

  @override
  Widget build(BuildContext context) {
    final total = kSelfCheckQuestions.length;
    final head = Row(
      children: [
        Expanded(child: WrEyebrow(tr('Đọc cả hai phía', 'Reading both sides'))),
        const SizedBox(width: 10),
        _Pill(
          text: 'Premium',
          fg: WrTokens.accentCoral,
          bg: WrTokens.accentCoralSoft,
        ),
      ],
    );

    if (full && premium) {
      return Column(
        key: const Key('wr_overall_both_sides'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          const SizedBox(height: 10),
          _ExpSynthesisView(
            premium: premium,
            episodes: episodes,
            latestCheck: latestCheck,
            hasSurvey: true,
            // Thẻ "Từ điều kiện quanh bạn" ngay bên dưới đã nói.
            showStale: false,
          ),
        ],
      );
    }

    return WrCard(
      key: const Key('wr_overall_both_sides'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          const SizedBox(height: 10),
          WrParagraph(
            full
                ? tr(
                    'Đặt trải nghiệm của bạn cạnh điều kiện công việc và chỉ ra '
                        'chỗ đáng bắt đầu trước.',
                    'Sets your experience beside your working conditions and '
                        'points to where it is worth starting.',
                  )
                : tr(
                    'Cần trả lời đủ $total câu hỏi mới đọc được. Bạn đã làm '
                        '$answered/$total câu.',
                    'This needs all $total questions answered. You have done '
                        '$answered/$total.',
                  ),
            textAlign: TextAlign.start,
            style: _para,
          ),
          if (full) ...[
            const SizedBox(height: 14),
            _primaryButton(
              const Key('wr_overall_unlock'),
              tr('Mở phần đọc', 'Open the reading'),
              () => context.push('/wr/paywall?trigger=sca_deep'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Viên nhãn nhỏ.
class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.fg, required this.bg});

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        wrKeepCompounds(text),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

TextStyle get _lead => TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w600,
  color: WrTokens.textTitle,
  height: 1.55,
);
TextStyle get _para =>
    TextStyle(fontSize: 14.5, color: WrTokens.textSecondary, height: 1.65);

/// Một hàng trụ: chấm màu + tên ngắn + phần bên phải.
Widget _pillarRow(SelfCheckPillar p, Widget trailing) => Row(
  children: [
    Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: scriptPillarColor(p),
        shape: BoxShape.circle,
      ),
    ),
    const SizedBox(width: 8),
    Expanded(
      child: Text(
        wrKeepCompounds(p.displayName),
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: WrTokens.textTitle,
        ),
      ),
    ),
    const SizedBox(width: 10),
    trailing,
  ],
);

/// Trụ được quay lại nhiều nhất theo luật script (`sort` giảm dần, lấy đầu;
/// hoà thì theo thứ tự S · C · A). Null khi cả ba đều 0.
SelfCheckPillar? _dominant(PillarTally tally) =>
    scriptDominantPillar(tally.appearance);

TextStyle get _tiny =>
    TextStyle(fontSize: 12.5, color: WrTokens.textMuted, height: 1.55);

Widget _eyebrow(String text, Color color) => Text(
  wrKeepCompounds(text),
  style: TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    color: color,
  ),
);

Widget _ghostButton(Key key, String label, VoidCallback onPressed) =>
    OutlinedButton(
      key: key,
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: WrTokens.bgSubtle,
        foregroundColor: WrTokens.textPrimary,
        minimumSize: const Size.fromHeight(44),
        side: BorderSide(color: WrTokens.borderControl),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(
        wrKeepCompounds(label),
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );

Widget _primaryButton(Key key, String label, VoidCallback onPressed) =>
    ElevatedButton(
      key: key,
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: WrTokens.ctaBg,
        foregroundColor: WrTokens.ctaFg,
        elevation: 0,
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: WrTokens.accentCoralMotif),
        ),
      ),
      child: Text(
        wrKeepCompounds(label),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );

// ---------------------------------------------------------------------------
// Màn con 1 — Từ những lần bạn nhìn lại (`screenExpByReflect`)
// ---------------------------------------------------------------------------
//
// Chủ ngữ là NGƯỜI DÙNG. Không có câu rút lại kiểu "Điều này chưa nói nhóm đó
// đang tốt hay đang khó" (tài liệu §8 luật 5, và chính là ví dụ "Không đạt").

class _ExpByReflectView extends StatelessWidget {
  const _ExpByReflectView({
    required this.total,
    required this.tally,
    required this.episodes,
    required this.situations,
  });

  final int total;
  final PillarTally tally;
  final List<ReflectionEpisode> episodes;
  final List<WrSituation> situations;

  @override
  Widget build(BuildContext context) {
    final counts = tally.appearance;
    final dom = _dominant(tally);

    final String lead;
    if (total < kExperienceMinReflections) {
      final left = kExperienceMinReflections - total;
      lead = tr(
        'Phần này đọc từ những lần bạn nhìn lại, và cần ít nhất '
            '$kExperienceMinReflections lần. Bạn đã có $total lần, còn $left '
            'lần nữa.',
        'This part reads from your look-backs and needs at least '
            '$kExperienceMinReflections. You have $total, $left to go.',
      );
    } else if (dom == null) {
      lead = tr(
        'Trong $total lần nhìn lại, chưa lần nào gắn được với một nhóm trải '
            'nghiệm.',
        'None of your $total look-backs is tied to a group of experience yet.',
      );
    } else {
      final top = counts[dom] ?? 0;
      final tied = [
        for (final p in SelfCheckPillar.values)
          if ((counts[p] ?? 0) == top) p.displayName,
      ];
      lead = tied.length == 1
          ? tr(
              'Trong $total lần nhìn lại, bạn dừng lại ở ${dom.displayName} '
                  'nhiều hơn hai nhóm còn lại: $top lần.',
              'Across $total look-backs, you stopped at ${dom.displayName} '
                  'more than the other two groups: $top times.',
            )
          : tr(
              'Trong $total lần nhìn lại, bạn dừng lại ở '
                  '${tied.join(' và ')} nhiều nhất, mỗi nhóm $top lần.',
              'Across $total look-backs, you stopped at '
                  '${tied.join(' and ')} most, $top times each.',
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WrParagraph(
          lead,
          key: const Key('wr_exp_reflect_lead'),
          textAlign: TextAlign.start,
          style: _lead,
        ),
        const SizedBox(height: 6),
        Text(
          wrKeepCompounds(
            tr(
              'Phần đọc này lấy từ chính những gì bạn viết ra, nên nó nói về '
                  'cách bạn cảm nhận công việc.',
              'This reading comes from what you write yourself, so it is about '
                  'how you experience your work.',
            ),
          ),
          style: _tiny,
        ),
        if (total >= kExperienceMinReflections && dom != null)
          _DifficultyBlock(
            pillar: dom,
            stories: recurringStories(episodes, situations, dom),
          ),
        if (total > 0) ...[
          const SizedBox(height: 22),
          _eyebrow(
            tr('BA NHÓM TRẢI NGHIỆM', 'THREE GROUPS'),
            WrTokens.textMuted,
          ),
          const SizedBox(height: 10),
          WrCardMinimal(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Column(
              children: [
                for (final p in SelfCheckPillar.values) ...[
                  if (p != SelfCheckPillar.s)
                    Divider(height: 1, color: WrTokens.divider),
                  InkWell(
                    key: Key('wr_exp_reflect_row_${p.name}'),
                    onTap: () => context.push(
                      '/wr/experience-interpret?tab=1&pillar=${p.name}',
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _pillarRow(
                            p,
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  wrKeepCompounds('${counts[p] ?? 0} / $total'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: WrTokens.textTitle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  '›',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: WrTokens.textMuted,
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (counts[p] ?? 0) / total,
                              minHeight: 6,
                              backgroundColor: WrTokens.bgSubtle,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                WrTokens.accentNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 9),
          Text(
            wrKeepCompounds(
              tr(
                'Bấm vào một nhóm để đọc những chuyện đang quay lại trong nhóm '
                    'đó.',
                'Tap a group to read the situations that keep coming back in '
                    'it.',
              ),
            ),
            style: _tiny,
          ),
        ],
      ],
    );
  }
}

/// Khối "Bạn đang khó ở chỗ nào" ở màn ngoài: hai câu AI viết cho nhóm dom,
/// rồi tối đa hai trích dẫn lấy từ CÙNG tập chuyện đã sinh ra câu.
class _DifficultyBlock extends ConsumerWidget {
  const _DifficultyBlock({required this.pillar, required this.stories});

  final SelfCheckPillar pillar;
  final List<RecurringStory> stories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Dưới ngưỡng §2 chỉ hiện số đếm, không viết câu nào.
    if (!difficultyReadable(stories)) return const SizedBox.shrink();
    final reading = ref
        .watch(wrExperienceAiReadingProvider)
        .valueOrNull
        ?.of(pillar);
    if (reading == null) return const _AiInviteIfUnasked(topGap: 22);
    return Column(
      key: const Key('wr_exp_reflect_difficulty'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 22),
        _eyebrow(
          tr('BẠN ĐANG KHÓ Ở CHỖ NÀO', 'WHERE IT IS HARD FOR YOU'),
          WrTokens.accentAquaText,
        ),
        const SizedBox(height: 8),
        WrParagraph(reading.shape, textAlign: TextAlign.start, style: _para),
        const SizedBox(height: 8),
        WrParagraph(reading.detail, textAlign: TextAlign.start, style: _para),
        for (final q in difficultyQuotes(stories)) _Quote(line: q),
      ],
    );
  }
}

/// Một dòng người dùng tự viết: nguyên văn, kèm ngày.
class _Quote extends StatelessWidget {
  const _Quote({required this.line, this.accent});

  final WrittenLine line;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(left: 12, top: 2, bottom: 2),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: accent ?? WrTokens.accentAqua, width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nguyên văn, không qua WrParagraph: chữ của người dùng không được
          // căn đều hay chèn dấu nối.
          Text(
            '“${line.text}”',
            style: TextStyle(
              fontSize: 13.5,
              fontStyle: FontStyle.italic,
              color: WrTokens.textTitle,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(line.dateLabel, style: _tiny),
        ],
      ),
    );
  }
}

/// Chưa trả lời câu xin phép AI thì nói vì sao khối trống và để người dùng chủ
/// động bấm. Đã từ chối thì im lặng: hỏi tới hỏi lui là ép buộc.
class _AiInviteIfUnasked extends ConsumerWidget {
  const _AiInviteIfUnasked({this.topGap = 0});

  final double topGap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(wrAiConsentProvider).valueOrNull;
    if (consent == null || consent.isGranted || consent.hasAnswered) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(top: topGap),
      child: WrCardMinimal(
        key: const Key('wr_exp_reflect_ai_invite'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WrParagraph(
              tr(
                'Phần “Bạn đang khó ở chỗ nào” do AI viết từ những dòng bạn đã '
                    'ghi lại, nên cần bạn cho phép gửi dữ liệu đó đi thì mới '
                    'chạy được.',
                'AI writes “Where it is hard for you” from the lines you have '
                    'written, so it only works once you allow that data to be '
                    'sent.',
              ),
              textAlign: TextAlign.start,
              style: _para,
            ),
            const SizedBox(height: 12),
            _ghostButton(
              const Key('wr_exp_reflect_ai_cta'),
              tr('Xem app gửi những gì', 'See what the app sends'),
              () => ensureAiConsent(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Màn con 1b — bên trong một nhóm (`screenExpPillarReflect`)
// ---------------------------------------------------------------------------
//
// Câu hình dạng và câu phân biệt của chính nhóm đó, rồi từng chuyện đang quay
// lại với số lần và TOÀN BỘ dòng người dùng đã viết. Màn ngoài chỉ giữ hai
// trích dẫn; phần còn lại nằm ở đây.

class _ExpPillarReflectView extends ConsumerWidget {
  const _ExpPillarReflectView({
    required this.pillar,
    required this.total,
    required this.stories,
  });

  final SelfCheckPillar pillar;
  final int total;
  final List<RecurringStory> stories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = ref
        .watch(wrExperienceAiReadingProvider)
        .valueOrNull
        ?.of(pillar);
    final readable = difficultyReadable(stories);
    final color = scriptPillarColor(pillar);

    final List<Widget> head;
    if (reading != null) {
      head = [
        WrParagraph(
          reading.shape,
          key: const Key('wr_exp_pillar_reflect_shape'),
          textAlign: TextAlign.start,
          style: _lead,
        ),
        const SizedBox(height: 10),
        WrParagraph(reading.detail, textAlign: TextAlign.start, style: _para),
      ];
    } else if (total < kExperienceMinReflections) {
      head = [
        WrParagraph(
          tr(
            'Phần đọc hình dạng cần ít nhất $kExperienceMinReflections lần nhìn '
                'lại. Bạn đã có $total lần, còn '
                '${kExperienceMinReflections - total} lần nữa.',
            'Reading a shape needs at least $kExperienceMinReflections '
                'look-backs. You have $total, '
                '${kExperienceMinReflections - total} to go.',
          ),
          key: const Key('wr_exp_pillar_reflect_progress'),
          textAlign: TextAlign.start,
          style: _lead,
        ),
      ];
    } else if (!readable) {
      head = [
        WrParagraph(
          tr(
            'Nhóm này chưa có chuyện nào quay lại đủ nhiều để đọc thành một '
                'hình dạng.',
            'Nothing in this group has come back often enough to read a shape '
                'yet.',
          ),
          key: const Key('wr_exp_pillar_reflect_thin'),
          textAlign: TextAlign.start,
          style: _lead,
        ),
      ];
    } else {
      head = const [_AiInviteIfUnasked()];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...head,
        if (stories.isNotEmpty) ...[
          const SizedBox(height: 24),
          _eyebrow(
            tr('NHỮNG CHUYỆN ĐANG QUAY LẠI', 'WHAT KEEPS COMING BACK'),
            WrTokens.textMuted,
          ),
          for (final st in stories)
            Padding(
              padding: const EdgeInsets.only(top: 11),
              child: WrCardMinimal(
                key: Key('wr_exp_pillar_story_${st.code}'),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            wrKeepCompounds(st.title),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: WrTokens.textTitle,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          tr('${st.count} lần', '${st.count} times'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                    if (st.lines.isEmpty) ...[
                      const SizedBox(height: 9),
                      Text(
                        wrKeepCompounds(
                          tr(
                            'Những lần này bạn chỉ đánh dấu, chưa viết thêm '
                                'dòng nào.',
                            'Each time you only marked it, without writing a '
                                'line.',
                          ),
                        ),
                        style: _tiny,
                      ),
                    ] else ...[
                      for (final l in st.lines)
                        _Quote(line: l, accent: WrTokens.divider),
                      if (st.markOnly > 0) ...[
                        const SizedBox(height: 9),
                        Text(
                          wrKeepCompounds(
                            tr(
                              'Và ${st.markOnly} lần bạn chỉ đánh dấu.',
                              'And ${st.markOnly} times you only marked it.',
                            ),
                          ),
                          style: _tiny,
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: 18),
        WrCardMinimal(
          key: const Key('wr_exp_pillar_reflect_next'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _eyebrow(
                tr('BƯỚC TIẾP THEO', 'NEXT STEP'),
                WrTokens.accentAquaText,
              ),
              const SizedBox(height: 7),
              WrParagraph(
                tr(
                  'Nếu bạn muốn làm việc với nhóm này, phần Phát triển có bốn '
                      'bước làm quen cho đúng chủ đề đang quay lại nhiều nhất.',
                  'If you want to work on this group, Grow has four getting-'
                      'started steps for the theme that comes back most.',
                ),
                textAlign: TextAlign.start,
                style: _para,
              ),
              const SizedBox(height: 12),
              _ghostButton(
                const Key('wr_exp_pillar_reflect_grow'),
                tr('Mở phần Phát triển', 'Open Grow'),
                () => context.go('/wr/growth'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Màn con 2 — Từ điều kiện quanh bạn (`screenExpBySurvey`)
// ---------------------------------------------------------------------------
//
// Chủ ngữ là MÔI TRƯỜNG. Đọc từng câu, không lấy điểm bình quân: điểm bình
// quân là thứ sinh ra nhãn kiểu "Ổn, còn dư địa" mà người đọc không biết ứng
// với điều gì.

/// Dòng ghi nguồn + dòng nhắc khi khảo sát đã cũ. Khảo sát cũng xuất phát từ
/// cách một người nhìn, nên không được trình bày như dữ kiện khách quan.
List<Widget> _surveySource(
  ScaSelfCheckResponse latest, {
  bool withScope = true,
}) {
  final date = selfCheckDateLabel(latest.takenAt.toLocal());
  final total = surveyQuestionsOf(latest.answers).length;
  return [
    Text(
      wrKeepCompounds(
        tr(
          '${withScope ? 'Phần đọc này nói về cách công việc quanh bạn được tổ '
                        'chức, không phải cảm nhận của bạn về nó. ' : ''}Nguồn là $total '
              'câu bạn đã trả lời, lần gần nhất ngày $date.',
          '${withScope ? 'This reading is about how the work around you is '
                        'organised, not how you feel about it. ' : ''}It comes from '
              'the $total questions you answered, most recently on $date.',
        ),
      ),
      key: const Key('wr_exp_survey_date'),
      style: _tiny,
    ),
    if (surveyIsStale(latest.takenAt, DateTime.now())) ...[
      const SizedBox(height: 6),
      Text(
        wrKeepCompounds(kSurveyStaleNote),
        key: const Key('wr_exp_survey_stale'),
        style: _tiny.copyWith(color: kCondMidColor),
      ),
    ],
  ];
}

class _SurveyMissing extends StatelessWidget {
  const _SurveyMissing();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrParagraph(
          tr(
            'Phần này đọc về cách công việc quanh bạn đang được tổ chức, không '
                'phải cảm nhận của bạn về nó.',
            'This part reads how the work around you is organised, not how you '
                'feel about it.',
          ),
          textAlign: TextAlign.start,
          style: _lead,
        ),
        const SizedBox(height: 10),
        WrParagraph(
          tr(
            '${kSelfCheckQuestions.length} câu ngắn, khoảng 4 phút. Sau đó phần này sẽ gọi tên từng '
                'điều đang nâng đỡ và từng điều đang cản trở bạn.',
            '${kSelfCheckQuestions.length} short questions, about 4 minutes. After that this part '
                'names each thing that supports you and each thing that holds '
                'you back.',
          ),
          textAlign: TextAlign.start,
          style: _para,
        ),
        const SizedBox(height: 16),
        _primaryButton(
          const Key('wr_exp_survey_start'),
          tr('Bắt đầu khảo sát', 'Start the survey'),
          () => context.push('/wr/self-check'),
        ),
      ],
    );
  }
}

class _ExpBySurveyView extends StatelessWidget {
  const _ExpBySurveyView({required this.latestCheck, required this.hasSurvey});

  final ScaSelfCheckResponse? latestCheck;
  final bool hasSurvey;

  @override
  Widget build(BuildContext context) {
    final latest = latestCheck;
    if (!hasSurvey || latest == null) return const _SurveyMissing();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrParagraph(
          surveyLead(latest.answers),
          key: const Key('wr_exp_survey_lead'),
          textAlign: TextAlign.start,
          style: _lead,
        ),
        const SizedBox(height: 6),
        ..._surveySource(latest),
        const SizedBox(height: 16),
        WrCardMinimal(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Column(
            children: [
              for (final p in SelfCheckPillar.values) ...[
                if (p != SelfCheckPillar.s)
                  Divider(height: 1, color: WrTokens.divider),
                _SurveyPillarRow(pillar: p, answers: latest.answers),
              ],
            ],
          ),
        ),
        const SizedBox(height: 9),
        Text(
          wrKeepCompounds(
            tr(
              'Bấm vào một nhóm để đọc đủ các điều kiện trong nhóm đó.',
              'Tap a group to read all the conditions in it.',
            ),
          ),
          style: _tiny,
        ),
        const SizedBox(height: 16),
        _ghostButton(
          const Key('wr_exp_survey_update'),
          tr('Cập nhật khảo sát', 'Update the survey'),
          () => context.push('/wr/self-check'),
        ),
        const SizedBox(height: 9),
        Text(
          wrKeepCompounds(
            tr(
              'Điều kiện làm việc đổi theo giai đoạn. Phần này đáng cập nhật lại '
                  'mỗi khi công việc có thay đổi rõ rệt.',
              'Working conditions change with the period. This part is worth '
                  'updating whenever your work changes in a clear way.',
            ),
          ),
          style: _tiny,
        ),
      ],
    );
  }
}

/// Một nhóm: tên + nhãn (xuống dòng riêng vì "3 điều đang cản trở" dài) +
/// dòng phụ gọi tên tối đa hai điều.
class _SurveyPillarRow extends StatelessWidget {
  const _SurveyPillarRow({required this.pillar, required this.answers});

  final SelfCheckPillar pillar;
  final Map<String, dynamic> answers;

  @override
  Widget build(BuildContext context) {
    final label = pillarCondLabel(answers, pillar);
    final split = condSplit(answers, pillar);
    return InkWell(
      key: Key('wr_exp_survey_row_${pillar.name}'),
      onTap: () => context.push(_surveyPath(pillar)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _pillarRow(
              pillar,
              Text(
                '›',
                style: TextStyle(fontSize: 15, color: WrTokens.textMuted),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              wrKeepCompounds(label.text),
              key: Key('wr_exp_survey_label_${pillar.name}'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: condColor(label.tone),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              wrKeepCompounds(pillarCondSubline(split)),
              key: Key('wr_exp_survey_sub_${pillar.name}'),
              style: _tiny,
            ),
            // Câu mở màn có đếm phần nâng đỡ thì mỗi nhóm cũng phải nói ra (L-09).
            if (label.blocked && split.up.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                wrKeepCompounds(
                  tr(
                    '${countWord(split.up.length)} điều đang nâng đỡ',
                    '${split.up.length} supporting you',
                  ),
                ),
                key: Key('wr_exp_survey_up_${pillar.name}'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: condColor(CondLevel.up),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Màn con 2b — hai phía của một nhóm (mockup v574 `openPillar`)
// ---------------------------------------------------------------------------
//
// CT-1 của bản chỉnh sửa 18/12/2026: vào một nhóm phải thấy cả lời người dùng đã
// ghi trong chính nhóm đó (Phía 1) lẫn kết quả khảo sát (Phía 2).

/// Số trích dẫn tối đa ở Phía 1 (mockup `st.slice(0,4)`).
const int kPillarQuoteMax = 4;

class _ExpPillarBothSidesView extends ConsumerWidget {
  const _ExpPillarBothSidesView({
    required this.pillar,
    required this.latest,
    required this.side1,
    required this.recurring,
  });

  final SelfCheckPillar pillar;
  final ScaSelfCheckResponse latest;
  final ({int count, List<({String episodeId, WrittenLine line})> quotes})
  side1;
  final List<RecurringStory> recurring;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = condSplit(latest.answers, pillar);
    final condShape = wrCondShapeForPillar(pillar, s);
    final ruleDifficulty = wrPillarDifficultyFor(pillar, side1.count);
    final reading = ref
        .watch(wrExperienceAiReadingProvider)
        .valueOrNull
        ?.of(pillar);
    final top = recurring.firstOrNull;
    final episodes = ref.watch(wrValidNeedEpisodesProvider);
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final matrix = readGapMatrix(
      episodes: episodes,
      situations: situations,
      surveyAnswers: latest.answers,
      now: DateTime.now(),
      rejectedIds: ref.watch(wrLabelStateProvider).rejectedIds,
    );
    final combined = buildPillarCombinedReading(
      pillarKey: pillar.name,
      matrix: matrix,
      storyCount: side1.count,
      hasDownCondition: s.down.isNotEmpty,
    );

    Widget group(String label, CondLevel level) {
      final items = s.phrasesOf(level);
      if (items.isEmpty) return const SizedBox.shrink();
      final lead = wrGrpLeadFor(label);
      return Padding(
        key: Key('wr_exp_pillar_group_${level.name}'),
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Divider(height: 1, color: WrTokens.divider),
            const SizedBox(height: 12),
            _eyebrow(label, condColor(level)),
            if (lead != null && lead.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(wrKeepCompounds(lead), style: _tiny),
            ],
            for (final t in items)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  wrKeepCompounds(t),
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: WrTokens.textTitle,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrCardMinimal(
          key: const Key('wr_exp_pillar_side1'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WrEyebrow(
                tr(
                  'Phía 1 · Từ những lần bạn nhìn lại',
                  'Side 1 · From your look-backs',
                ),
              ),
              const SizedBox(height: 10),
              if (side1.count == 0)
                Text(
                  wrKeepCompounds(
                    tr(
                      'Bạn chưa kể câu chuyện nào thuộc nhóm này. Điều đó không có nghĩa là ổn hay không ổn, chỉ là chưa đủ dữ liệu để đọc cùng bạn.',
                      'You have not told a story in this group yet. That does not mean it is fine or not fine, only that there is not enough yet to read with you.',
                    ),
                  ),
                  key: const Key('wr_exp_pillar_side1_empty'),
                  style: _para,
                )
              else ...[
                if (reading != null) ...[
                  WrParagraph(
                    reading.shape,
                    key: const Key('wr_exp_pillar_side1_shape'),
                    textAlign: TextAlign.start,
                    style: _lead,
                  ),
                  const SizedBox(height: 6),
                  WrParagraph(
                    reading.detail,
                    textAlign: TextAlign.start,
                    style: _para,
                  ),
                  const SizedBox(height: 10),
                ] else if (ruleDifficulty != null) ...[
                  WrParagraph(
                    ruleDifficulty.shape,
                    key: const Key('wr_exp_pillar_side1_shape'),
                    textAlign: TextAlign.start,
                    style: _lead,
                  ),
                  const SizedBox(height: 6),
                  WrParagraph(
                    ruleDifficulty.detail,
                    textAlign: TextAlign.start,
                    style: _para,
                  ),
                  const SizedBox(height: 10),
                ] else if (top != null) ...[
                  // Chưa có câu đọc của AI: nói đúng điều đếm được, không suy
                  // diễn hình dạng.
                  WrParagraph(
                    tr(
                      'Chuyện quay lại nhiều nhất ở nhóm này: “${top.title}”, ${top.count} lần.',
                      'What comes back most in this group: “${top.title}”, ${top.count} times.',
                    ),
                    key: const Key('wr_exp_pillar_side1_shape'),
                    textAlign: TextAlign.start,
                    style: _lead,
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  wrKeepCompounds(
                    tr(
                      '${side1.count} câu chuyện bạn đã ghi có liên quan tới nhóm này.',
                      '${side1.count} stories you wrote relate to this group.',
                    ),
                  ),
                  key: const Key('wr_exp_pillar_side1_count'),
                  style: _para,
                ),
                for (final q in side1.quotes.take(kPillarQuoteMax))
                  InkWell(
                    key: Key('wr_exp_pillar_quote_${q.episodeId}'),
                    onTap: () => context.push('/wr/episode/${q.episodeId}'),
                    child: _Quote(line: q.line),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        WrCardMinimal(
          key: const Key('wr_exp_pillar_side2'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WrEyebrow(
                tr(
                  'Phía 2 · Từ khảo sát điều kiện làm việc',
                  'Side 2 · From the conditions survey',
                ),
              ),
              if (condShape != null) ...[
                const SizedBox(height: 10),
                WrParagraph(
                  condShape,
                  key: const Key('wr_exp_pillar_lead'),
                  textAlign: TextAlign.start,
                  style: _para,
                ),
              ],
              group(tr('Đang nâng đỡ', 'Supporting you'), CondLevel.up),
              group(tr('Thất thường', 'Uneven'), CondLevel.mid),
              group(tr('Đang cản trở', 'Holding you back'), CondLevel.down),
            ],
          ),
        ),
        if (combined != null) ...[
          const SizedBox(height: 14),
          WrCardMinimal(
            key: const Key('wr_exp_pillar_combined'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WrEyebrow(PillarCombinedReading.eyebrow),
                const SizedBox(height: 8),
                WrParagraph(
                  combined.focusLine,
                  textAlign: TextAlign.start,
                  style: _lead,
                ),
                const SizedBox(height: 6),
                WrParagraph(
                  combined.body,
                  textAlign: TextAlign.start,
                  style: _para,
                ),
                const SizedBox(height: 12),
                if (combined.suggestsPractice)
                  _primaryButton(
                    const Key('wr_exp_pillar_combined_practice'),
                    tr('Xem đề xuất thực hành', 'See practice suggestions'),
                    () => context.go('/wr/growth'),
                  )
                else
                  _ghostButton(
                    const Key('wr_exp_pillar_combined_patterns'),
                    tr('Xem điều đang quay lại', 'See what keeps returning'),
                    () => context.push('/wr/patterns'),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        ..._surveySource(latest, withScope: false),
        const SizedBox(height: 6),
        Text(
          wrKeepCompounds(
            tr(
              'Mỗi dòng ở Phía 2 là một câu trong bộ khảo sát. Phần “thất '
                  'thường” là những điều có lúc có, có lúc không, nên chưa '
                  'thành chỗ dựa.',
              'Each line on side 2 is one question in the survey. “Uneven” '
                  'means it is there some of the time and not at others, so it '
                  'is not yet something to lean on.',
            ),
          ),
          key: const Key('wr_exp_pillar_source'),
          style: _tiny,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Màn con 3 — Tổng quan (`screenExpSynthesis`)
// ---------------------------------------------------------------------------
//
// Lỗi D4 của gói đặc tả 13/12: câu mở ở mức 3 trụ ("hai phía cùng chỉ về
// một chỗ") đặt ngay trên phần đọc ở mức 10 tiểu cấu phần nên hai câu có thể đá
// nhau. Bỏ hẳn câu mở mức trụ; Tổng quan đọc thẳng ma trận ở mức tiểu cấu
// phần. Hai nút "Khớp với tôi" / "Chưa đúng lắm" giờ xác nhận chính bản đọc đó:
// sau "Chưa đúng lắm" giữ nguyên bản cũ cho tới khi có thêm
// [kWrRereadAfterDisagree] lần nhìn lại.

class _ExpSynthesisView extends ConsumerStatefulWidget {
  const _ExpSynthesisView({
    required this.premium,
    required this.episodes,
    required this.latestCheck,
    required this.hasSurvey,
    this.showStale = true,
  });

  final bool premium;
  final List<ReflectionEpisode> episodes;
  final ScaSelfCheckResponse? latestCheck;
  final bool hasSurvey;
  final bool showStale;

  @override
  ConsumerState<_ExpSynthesisView> createState() => _ExpSynthesisViewState();
}

class _ExpSynthesisViewState extends ConsumerState<_ExpSynthesisView> {
  /// Phản hồi vừa bấm trong lượt mở màn này, cùng bản đọc đã được phản hồi.
  bool? _verdict;
  OverviewReading? _verdictReading;

  Future<void> _answer(OverviewReading reading, bool match) async {
    setState(() {
      _verdict = match;
      _verdictReading = reading;
    });
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    try {
      await ref
          .read(wrReadingFeedbackRepositoryProvider)
          .insert(
            userId: userId,
            kind: kReadingKindOverview,
            readingKey: reading.key!,
            reading: reading.toJson(),
            match: match,
          );
      ref.invalidate(wrOverviewFeedbackProvider);
    } catch (_) {
      // Ghi không được thì lần mở sau hỏi lại; lượt này vẫn giữ câu trả lời.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.premium) return const _SynthesisLocked();

    // Điều kiện mở (`rules/ai-layers.json` → Tổng quan, 16/12/2026): khảo sát
    // đủ 20 câu VÀ ít nhất 1 tiểu cấu phần đạt ngưỡng nhu cầu. Vế sau đếm trong
    // 30 ngày, nên KHÔNG dùng làm cổng: người nghỉ ghi một tháng sẽ thấy màn
    // này tự khoá lại. Thiếu vế sau thì thẻ "Chỗ đáng bắt đầu trước" tự nói
    // chưa đủ dữ liệu, như bản mẫu v568.
    final latest = widget.latestCheck;
    final legacy = latest != null && isLegacySurvey(latest.answers);
    if (!widget.hasSurvey || latest == null || legacy) {
      return _SynthesisMissing(legacy: widget.hasSurvey && legacy);
    }

    // Bản nào đang hiện, và phản hồi nào đi kèm.
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final rejectedIds = ref.watch(wrLabelStateProvider).rejectedIds;
    final matrix = readGapMatrix(
      episodes: widget.episodes,
      situations: situations,
      surveyAnswers: latest.answers,
      now: DateTime.now(),
      rejectedIds: rejectedIds,
    );
    final conclusion = buildOverviewConclusion(matrix);
    final current = OverviewReading.of(matrix, latest.answers);
    var reading = current;
    bool? verdict;
    var waitLeft = kWrRereadAfterDisagree;
    if (_verdict != null && _verdictReading != null) {
      reading = _verdictReading!;
      verdict = _verdict;
    } else {
      final fb = ref.watch(wrOverviewFeedbackProvider).valueOrNull;
      if (fb != null) {
        final since = widget.episodes
            .where((e) => e.openedAt?.isAfter(fb.createdAt) ?? false)
            .length;
        final held = OverviewReading.fromJson(fb.reading);
        if (!fb.match && since < kWrRereadAfterDisagree && held != null) {
          reading = held;
          verdict = false;
          waitLeft = kWrRereadAfterDisagree - since;
        } else if (fb.match && fb.readingKey == current.key) {
          verdict = true;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showStale &&
            surveyIsStale(latest.takenAt, DateTime.now())) ...[
          Text(
            wrKeepCompounds(kSurveyStaleNote),
            key: const Key('wr_exp_survey_stale'),
            style: _tiny.copyWith(color: kCondMidColor),
          ),
          const SizedBox(height: 12),
        ],
        _StartHereCard(reading: reading, conclusion: conclusion),
        const SizedBox(height: 20),
        // Chưa đọc ra chỗ nào thì không có gì để xác nhận.
        if (reading.key != null) ...[
          if (verdict == null)
            _FeedbackAsk(
              onOff: () => _answer(reading, false),
              onMatch: () => _answer(reading, true),
            )
          else
            _FeedbackDone(match: verdict, waitLeft: waitLeft),
          const SizedBox(height: 14),
        ],
        WrCardMinimal(
          key: const Key('wr_exp_synthesis_over_time'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _eyebrow(
                tr('ĐÃ ĐỔI RA SAO', 'HOW IT HAS CHANGED'),
                WrTokens.accentAquaText,
              ),
              const SizedBox(height: 7),
              WrParagraph(
                tr(
                  'So kết quả giữa các lần khảo sát, để thấy điều kiện quanh bạn '
                      'đã đổi ra sao và khoảng lệch giữa hai phía đang rộng ra '
                      'hay hẹp lại.',
                  'Compare results across surveys, to see how the conditions '
                      'around you have changed and whether the gap between the '
                      'two sides is widening or narrowing.',
                ),
                textAlign: TextAlign.start,
                style: _para,
              ),
              const SizedBox(height: 12),
              _ghostButton(
                const Key('wr_exp_synthesis_trend'),
                tr('Xem xu hướng', 'See the trend'),
                () => context.push('/wr/sca-deep-dive'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Thẻ "Chỗ đáng bắt đầu trước" (bản mẫu v568): tiểu cấu phần đứng đầu ma
/// trận 4 ô (`rules/matrix.json`), kèm vài chỗ còn lại. Đọc trực tiếp ma trận
/// ở mức 10 tiểu cấu phần, không suy từ nhóm ba trụ (lỗi D4 của gói đặc tả).
class _StartHereCard extends StatelessWidget {
  const _StartHereCard({required this.reading, this.conclusion});

  /// Bản đang hiện: mới đọc, hoặc bản cũ đang giữ sau "Chưa đúng lắm".
  final OverviewReading reading;

  /// Kết luận ở mức 10 tiểu cấu phần (`buildOverviewConclusion`).
  final OverviewConclusion? conclusion;

  static String _band(double v) {
    final band = WrConditionBand.fromScore(v) ?? WrConditionBand.canTro;
    return switch (band) {
      WrConditionBand.nangDo => tr('đang hỗ trợ khá tốt', 'supporting well'),
      WrConditionBand.nangDoChuaDeu => tr(
        'chưa hỗ trợ nhất quán',
        'not supporting consistently',
      ),
      WrConditionBand.thatThuong => tr('còn thất thường', 'still uneven'),
      WrConditionBand.canTro => tr('đang gây trở ngại', 'holding you back'),
    };
  }

  static SelfCheckPillar _pillarOf(GapReading g) =>
      SelfCheckPillar.values.byName(g.dimension.dbValue[0].toLowerCase());

  @override
  Widget build(BuildContext context) {
    final gaps = reading.gaps;
    final answers = reading.answers;
    final top = gaps.firstOrNull;
    final children = <Widget>[];
    if (conclusion != null) {
      children.addAll([
        WrParagraph(
          conclusion!.headline,
          key: const Key('wr_exp_overview_conclusion_headline'),
          textAlign: TextAlign.start,
          style: _lead,
        ),
        const SizedBox(height: 6),
        WrParagraph(
          conclusion!.narrative,
          key: const Key('wr_exp_overview_conclusion_body'),
          textAlign: TextAlign.start,
          style: _para,
        ),
        const SizedBox(height: 12),
      ]);
    }
    if (top == null) {
      children.addAll([
        _eyebrow(
          tr('CHỖ ĐÁNG BẮT ĐẦU TRƯỚC', 'WHERE TO START'),
          WrTokens.accentAquaText,
        ),
        const SizedBox(height: 6),
        WrParagraph(
          tr(
            'Chưa đủ dữ liệu từ những lần bạn nhìn lại để chỉ ra một chỗ cụ '
                'thể. Ghi thêm vài lần nữa rồi đọc lại.',
            'Not enough look-backs yet to point to one place. Write a few '
                'more, then read again.',
          ),
          key: const Key('wr_exp_overview_start_empty'),
          textAlign: TextAlign.start,
          style: _para,
        ),
      ]);
    } else {
      final down = [
        for (final q in kSelfCheckQuestions)
          if (q.dim == top.dimension &&
              (condScoreOf(answers, q.id) ?? 5) <= 2 &&
              kCondPhrases[q.id] != null)
            kCondPhrases[q.id]!.down,
      ];
      final detail = down.isEmpty
          ? ''
          : tr(
              ' Một điều cụ thể: ${down.first}.',
              ' One specific thing: ${down.first}.',
            );
      children.addAll([
        _eyebrow(
          '${tr('CHỖ ĐÁNG BẮT ĐẦU TRƯỚC', 'WHERE TO START')} · '
          '${top.cell!.label.toUpperCase()}',
          WrTokens.accentAquaText,
        ),
        const SizedBox(height: 7),
        Text(
          wrKeepCompounds(kWrDimNoun[top.dimension.dbValue] ?? ''),
          key: const Key('wr_exp_overview_start_pillar'),
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: WrTokens.textTitle,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 6),
        WrParagraph(
          '${top.cell!.blurb} ${tr('Bạn đã nhìn lại ${top.need} lần quanh điều '
              'này, và điều kiện ở đây ${_band(top.condition!)}.', 'You have '
              'looked back ${top.need} times around this, and the conditions '
              'here are ${_band(top.condition!)}.')}$detail',
          key: const Key('wr_exp_overview_start_reason'),
          textAlign: TextAlign.start,
          style: _para,
        ),
        const SizedBox(height: 12),
        _ghostButton(
          const Key('wr_exp_overview_start_open'),
          tr('Xem đề xuất thực hành', 'See practice suggestions'),
          () => context.go('/wr/growth'),
        ),
      ]);
    }
    final rest = gaps.skip(1).take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('wr_exp_overview_start'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: WrTokens.accentAquaSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: WrTokens.accentAqua),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 14),
          _eyebrow(
            tr('NHỮNG CHỖ CÒN LẠI', 'OTHER PLACES'),
            WrTokens.textSecondary,
          ),
          for (final g in rest)
            InkWell(
              key: Key('wr_exp_overview_rest_${g.dimension.name}'),
              onTap: () => context.push(_surveyPath(_pillarOf(g))),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        wrKeepCompounds(kWrDimNoun[g.dimension.dbValue] ?? ''),
                        style: _para,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(wrKeepCompounds('${g.cell!.label} ›'), style: _tiny),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _FeedbackAsk extends StatelessWidget {
  const _FeedbackAsk({required this.onOff, required this.onMatch});

  final VoidCallback onOff;
  final VoidCallback onMatch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: WrTokens.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            wrKeepCompounds(
              tr(
                'Đây là một quan sát từ hệ thống. Bạn xem lại với những gì mình '
                    'đang trải nghiệm rồi cho biết nó có khớp không.',
                'This is an observation from the system. Check it against what '
                    'you are going through, then say whether it fits.',
              ),
            ),
            style: _tiny,
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _ghostButton(
                  const Key('wr_exp_overview_off'),
                  tr('Chưa đúng lắm', 'Not quite'),
                  onOff,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _primaryButton(
                  const Key('wr_exp_overview_match'),
                  tr('Khớp với tôi', 'That fits me'),
                  onMatch,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedbackDone extends StatelessWidget {
  const _FeedbackDone({required this.match, required this.waitLeft});

  final bool match;

  /// Còn bao nhiêu lần nhìn lại nữa thì đọc lại (chỉ dùng khi chưa khớp).
  final int waitLeft;

  @override
  Widget build(BuildContext context) {
    return WrCardMinimal(
      key: Key(match ? 'wr_exp_overview_matched' : 'wr_exp_overview_held'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _eyebrow(
            tr('ĐÃ GHI NHẬN', 'NOTED'),
            match ? WrTokens.accentAquaText : WrTokens.accentCoral,
          ),
          const SizedBox(height: 6),
          WrParagraph(
            match
                ? tr(
                    'Bạn thấy phần đọc này khớp. Ghi nhận đó đã được lưu lại.',
                    'You found this reading fits. That has been saved.',
                  )
                : tr(
                    'Phần đọc này chưa khớp. Hệ thống giữ lại ghi nhận đó và '
                        'đọc lại sau $waitLeft lần bạn nhìn lại nữa, vì một bản '
                        'đọc lệch thường là dấu hiệu dữ liệu còn mỏng ở một '
                        'phía.',
                    'This reading does not fit yet. The system keeps that note '
                        'and reads again after $waitLeft more look-backs, '
                        'because a reading that is off usually means the data '
                        'is still thin on one side.',
                  ),
            textAlign: TextAlign.start,
            style: _para,
          ),
          if (!match) ...[
            const SizedBox(height: 12),
            _primaryButton(
              const Key('wr_exp_overview_fix'),
              tr('Nói rõ chỗ chưa đúng', 'Say what felt off'),
              () => showWrFixReadingSheet(context, kind: kReadingKindOverview),
            ),
            const SizedBox(height: 8),
            _ghostButton(
              const Key('wr_exp_overview_review'),
              tr(
                'Xem phần từ những lần nhìn lại',
                'See the part from your look-backs',
              ),
              () => context.push('/wr/experience-interpret?tab=1'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Chưa có khảo sát 20 câu: nói rõ cần gì, không đưa ra bản đọc thiếu phía.
class _SynthesisMissing extends StatelessWidget {
  const _SynthesisMissing({required this.legacy});

  /// Đã làm bộ 15 câu cũ. Bộ đó không chia theo tiểu cấu phần nên không đọc
  /// được ma trận.
  final bool legacy;

  @override
  Widget build(BuildContext context) {
    final n = kSelfCheckQuestions.length;
    final detail = legacy
        ? tr(
            'Bộ khảo sát điều kiện đã đổi sang $n câu. Kết quả bộ cũ của bạn vẫn '
                'xem được ở phần “Từ điều kiện quanh bạn”, nhưng phần tổng quan '
                'cần bộ $n câu mới đọc được.',
            'The conditions survey now has $n questions. Your earlier results '
                'are still in “From the conditions around you”, but the '
                'overview needs the $n-question set.',
          )
        : tr(
            'Còn thiếu $n câu khảo sát điều kiện làm việc. Khi có, hệ thống đặt '
                'chúng cạnh những gì bạn ghi lại để nói chỗ nào đáng bắt đầu '
                'trước.',
            'The $n workplace conditions questions are still missing. Once '
                'they are in, the system sets them beside what you have written '
                'to say where it is worth starting.',
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrParagraph(
          tr(
            'Phần tổng quan cần kết quả khảo sát mới đọc được.',
            'The overview needs your survey results to read.',
          ),
          textAlign: TextAlign.start,
          style: _lead,
        ),
        const SizedBox(height: 10),
        WrParagraph(
          detail,
          key: const Key('wr_exp_synthesis_need_survey'),
          textAlign: TextAlign.start,
          style: _para,
        ),
        const SizedBox(height: 16),
        _primaryButton(
          const Key('wr_exp_synthesis_take_survey'),
          legacy ? kSurveyTakeNewSet : tr('Làm khảo sát', 'Take the survey'),
          () => context.push('/wr/self-check'),
        ),
      ],
    );
  }
}

/// Bản chưa Premium của Tổng quan. Ranh giới: dữ liệu của người dùng luôn
/// miễn phí, phần hệ thống đọc ra mới tính phí.
class _SynthesisLocked extends StatelessWidget {
  const _SynthesisLocked();

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('wr_exp_synthesis_locked'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrParagraph(
          tr(
            'Hai phần trước là dữ liệu của bạn. Phần này là việc hệ thống đặt '
                'chúng cạnh nhau.',
            'The two parts before are your data. This part is the system '
                'setting them side by side.',
          ),
          textAlign: TextAlign.start,
          style: _lead,
        ),
        const SizedBox(height: 10),
        WrParagraph(
          tr(
            'Nó trả lời ba câu: chỗ bạn để tâm nhiều nhất có trùng với chỗ điều '
                'kiện đang cản trở không, nếu không trùng thì hai chỗ đó liên hệ '
                'với nhau ra sao, và chỗ nào đáng bắt đầu trước.',
            'It answers three questions: does where your attention goes most '
                'match where the conditions hold you back, if not how the two '
                'are linked, and where it is worth starting.',
          ),
          textAlign: TextAlign.start,
          style: _para,
        ),
        const SizedBox(height: 16),
        WrCardNavy(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: WrTokens.accentCoralMotif,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: WrTokens.ctaBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Premium',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: WrTokens.ctaFg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                wrKeepCompounds(
                  tr('Mở khoá phần tổng quan', 'Unlock the overview'),
                ),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: WrTokens.onDark,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                wrKeepCompounds(
                  tr(
                    'Hai phần trước luôn miễn phí, vì đó là dữ liệu của bạn. '
                        'Phần này là phần hệ thống đọc và theo dõi thay đổi theo '
                        'thời gian.',
                    'The two parts before are always free, because they are '
                        'your data. This part is what the system reads, and '
                        'tracking how it changes over time.',
                  ),
                ),
                style: TextStyle(
                  fontSize: 13.5,
                  color: WrTokens.onDark.withValues(alpha: 0.78),
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 13),
              SizedBox(
                width: double.infinity,
                child: _primaryButton(
                  const Key('wr_exp_synthesis_unlock'),
                  tr('Mở khoá', 'Unlock'),
                  () => context.push('/wr/paywall?trigger=sca_deep'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
