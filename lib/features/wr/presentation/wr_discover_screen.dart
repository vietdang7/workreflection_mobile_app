// Hiểu mình — Meaning Surface (WXS §8.5), bố cục theo mockup v47
// `screenUnderstand`.
//
// Thứ tự khối, đúng mockup:
//   hero `understand` "Những điều đang lặp lại"
//   → thẻ đầu trang: "Trong N lần nhìn lại gần đây, điều quay lại với bạn
//     nhiều nhất là …" + "Điều này có đúng với bạn không?"
//   → "Những vòng lặp quen thuộc": mỗi tình huống một dòng, chạm mở ra từng lần
//   → thẻ Self-Check → ba ô điều hướng (Điểm lặp lại / Điều nhận ra /
//     Góc nhìn tổng thể).
//
// Khối "Điều bạn đang tìm kiếm" (đọc vị nhu cầu, Premium) đã rời màn này: thẻ
// đầu trang v47 thay đúng chỗ của nó.
//
// Nhãn cố tình không kèm chữ "SCA" (v1.6 §XII.5: thuật ngữ nội bộ không phơi
// ra người dùng), dù bên dưới vẫn là ba trụ SCA.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_career_health.dart';
import '../../../core/logic/wr_repeated_situations.dart';
import '../../../core/logic/wr_sca_deep_dive.dart'
    show ScaPillarStatus, scaPillarStatus;
import '../../../core/logic/wr_self_check_questions.dart';
import '../../../core/models/wr_content.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/progress_track.dart';
import '../../../core/widgets/tab_back_link.dart';
import '../../../core/widgets/wr_app_background.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../../../core/widgets/wr_tile.dart';
import '../insight_providers.dart';
import '../label_providers.dart';
import '../wr_providers.dart';

/// Số lần lặp tối thiểu để hệ thống dám đọc ra nguyên nhân sâu.
/// Yêu cầu khách: "người dùng lặp lại một vấn đề 5 lần".
const int kInsightThreshold = 5;

/// Dưới ngưỡng này thanh so sánh mờ đi — vừa chớm thành nếp thì chưa tô đậm.
///
/// Buộc vào [kRepeatedSituationsMinCount]: bậc thấp nhất còn được hiện là bậc
/// mờ. Để nguyên số 2 như trước thì mọi dòng lọt qua ngưỡng đều đậm và trạng
/// thái mờ thành nhánh chết.
const int kPatternFaintThreshold = kRepeatedSituationsMinCount + 1;

// ---------------------------------------------------------------------------
// Trạng thái một trụ SCA, suy từ điểm tự đánh giá gần nhất (thang 1–5).
// Ngưỡng giữ đúng như màn Tự đánh giá để hai nơi không nói khác nhau.
// ---------------------------------------------------------------------------

/// null = chưa từng tự đánh giá trụ này.
///
/// Ngưỡng và bộ chữ đều UỶ LẠI `scaPillarStatus` / `ScaPillarStatus.label`, chứ
/// không chép lại. Bản trước chép — và A7 lộ ra đúng cái giá của việc chép: đổi
/// bộ nhãn phải nhớ đổi ở hai chỗ, quên một chỗ thì hai màn cùng nói về một
/// điểm số bằng hai giọng, đúng lỗi §7.2 changelog đang bắt sửa.
String pillarStatusLabel(double? score) {
  if (score == null || score <= 0) return tr('Chưa đánh giá', 'Not rated yet');
  return scaPillarStatus(score).label;
}

/// Điểm một trụ trong một lần tự đánh giá.
double? scaScoreFor(ScaSelfCheckResponse? r, SelfCheckPillar pillar) =>
    switch (pillar) {
      SelfCheckPillar.s => r?.structureScore,
      SelfCheckPillar.c => r?.cultureScore,
      SelfCheckPillar.a => r?.activityScore,
    };

/// Cột "Bạn đánh giá" của Career Snapshot có gì để hiện chưa.
///
/// Đòi CẢ BA trụ có điểm chứ không chỉ đòi `latest != null`: có bản ghi thiếu
/// câu thật trong DB (di chứng lỗi nuốt câu đã vá ở `wr_self_check_screen`), và
/// một cột hiện hai dòng rồi bỏ trống dòng thứ ba đọc như lỗi tải dở.
bool snapshotHasSelfCheck(ScaSelfCheckResponse? latest) =>
    latest != null &&
    SelfCheckPillar.values.every((p) => (scaScoreFor(latest, p) ?? 0) > 0);

/// Người dùng đang tự chấm trụ này là ỔN.
///
/// Chỉ mức cao nhất mới tính, đúng luật `ScaPillarStatus.isReassuring` của màn
/// Diễn giải sâu: "Ổn, còn dư địa" nằm giữa thang 1–5 và người tự chấm như vậy
/// KHÔNG nói rằng mình ổn — gộp nó vào đây thì câu "bạn tự đánh giá phần này
/// ổn, nhưng…" sẽ bịa lại lời của họ.
///
/// So với chính `ScaPillarStatus.developing.label` chứ không viết thẳng chuỗi:
/// đợt sau đổi chữ lần nữa thì hàm này đi theo, không âm thầm trả về false cho
/// mọi trụ.
bool pillarStatusIsReassuring(String label) =>
    label == ScaPillarStatus.developing.label;

Color pillarStatusColor(double? score) {
  if (score == null || score <= 0) return WrTokens.textMuted;
  return scaStatusColor(scaPillarStatus(score));
}

Color scaStatusColor(ScaPillarStatus status) => switch (status) {
  ScaPillarStatus.developing => WrTokens.accentAquaText,
  ScaPillarStatus.needsAttention => WrTokens.amber,
  ScaPillarStatus.priority => WrTokens.accentCoral,
};

Color scriptPillarColor(SelfCheckPillar pillar) => switch (pillar) {
  SelfCheckPillar.s => WrTokens.accentNavy,
  SelfCheckPillar.c => WrTokens.accentCoralMotif,
  SelfCheckPillar.a => WrTokens.accentAqua,
};

Color pillarColor(SelfCheckPillar pillar) => switch (pillar) {
  SelfCheckPillar.s => WrTokens.accentNavy,
  SelfCheckPillar.c => WrTokens.accentAqua,
  SelfCheckPillar.a => WrTokens.accentCoralMotif,
};

class WrDiscoverScreen extends ConsumerWidget {
  const WrDiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodes = ref.watch(wrValidNeedEpisodesProvider);
    final selfChecks =
        ref.watch(wrSelfCheckHistoryProvider).valueOrNull ?? const [];
    final latestCheck = selfChecks.isEmpty ? null : selfChecks.first;
    final repeated = repeatedInWindow(episodes, now: DateTime.now());
    final pendingInsightsCount = ref.watch(wrPendingInsightsCountProvider);
    final topPad = MediaQuery.paddingOf(context).top;

    return WrAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            Stack(
              children: [
                WrHeroHeader(
                  key: const Key('wr_discover_hero'),
                  asset: WrHeroArt.understand.asset,
                  title: tr('Hiểu mình', 'Understand'),
                  subtitle: tr(
                    'Đọc lại trải nghiệm để nhận ra điều đang lặp lại.',
                    'Read back your experiences to spot what keeps repeating.',
                  ),
                ),
                Positioned(
                  top: topPad + 8,
                  left: 20,
                  right: 20,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [WrProfileAvatar()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: WrHeroHeader.kContentGap),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const WrTabBackLink(currentTab: WrTab.discover),
                  _SelfCheckInviteCard(
                    latestAnswers: latestCheck?.answers ?? const {},
                    takenAt: latestCheck?.takenAt,
                    onStart: () => context.push('/wr/self-check'),
                  ),
                  const SizedBox(height: 16),
                  WrTileGrid(
                    tiles: [
                      WrTile(
                        icon: Icons.repeat_rounded,
                        title: tr('1 · Điểm lặp lại', '1 · Patterns'),
                        description: tr(
                          'Những tình huống lặp lại',
                          'Situations that keep returning',
                        ),
                        badgeCount: repeated.length,
                        onTap: () => context.push('/wr/patterns'),
                      ),
                      WrTile(
                        icon: Icons.auto_awesome_outlined,
                        title: tr('2 · Điều nhận ra', '2 · Insights'),
                        description: tr(
                          'Giả thuyết chờ bạn xác nhận',
                          'Hypotheses waiting for you',
                        ),
                        badgeCount: pendingInsightsCount,
                        badgeAlert: pendingInsightsCount > 0,
                        onTap: () => context.push('/wr/insights'),
                      ),
                      WrTile(
                        icon: Icons.bar_chart_rounded,
                        title: tr(
                          '3 · Góc nhìn tổng thể',
                          '3 · Overall picture',
                        ),
                        description: tr(
                          'Từ trải nghiệm của bạn và từ môi trường',
                          'From your experience and your environment',
                        ),
                        wide: true,
                        onTap: () => context.push('/wr/experience-interpret'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Một dòng tình huống lặp lại — số lần + thanh so sánh, không diễn giải.
// ---------------------------------------------------------------------------

class WrPatternRow extends StatelessWidget {
  const WrPatternRow({
    super.key,
    required this.label,
    required this.count,
    required this.ratio,
    required this.onTap,
  });

  final String label;
  final int count;
  final double ratio;
  final VoidCallback onTap;

  bool get _isStrong => count >= kInsightThreshold;
  bool get _isFaint => count < kPatternFaintThreshold;

  @override
  Widget build(BuildContext context) {
    final barColor = _isStrong
        ? WrTokens.accentCoralMotif
        : WrTokens.accentNavy.withValues(alpha: _isFaint ? 0.4 : 1);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: WrParagraph(
                    label,
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  wrKeepCompounds(tr('$count lần', '$count times')),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: _isStrong ? FontWeight.w700 : FontWeight.w600,
                    color: _isStrong
                        ? WrTokens.accentCoral
                        : (_isFaint ? WrTokens.textMuted : WrTokens.textTitle),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 11,
                  color: WrTokens.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 8),
            WrProgressTrack(value: ratio, color: barColor),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lời mời làm Self-Check — mô tả, tiến độ lần gần nhất, nút bắt đầu.
//
// Thẻ "Trải nghiệm hiện tại" ở trên đã bấm được để mở bộ câu hỏi, nhưng nó nói
// KẾT QUẢ chứ không nói bộ câu hỏi là gì và mất bao lâu. Người chưa từng làm
// không có lý do nào để bấm vào một thẻ ghi "Chưa đánh giá" ba lần.
//
// Đây cũng là cửa của Hướng 2 (khách chốt 2026-07-31): ai không muốn đợi đủ 15
// lần check-in thì làm bộ khảo sát này là có chủ đề thực hành ngay.
// ---------------------------------------------------------------------------

class _SelfCheckInviteCard extends StatelessWidget {
  const _SelfCheckInviteCard({
    required this.latestAnswers,
    required this.takenAt,
    required this.onStart,
  });

  /// Câu trả lời của lần gần nhất; rỗng khi chưa làm lần nào.
  final Map<String, dynamic> latestAnswers;
  final DateTime? takenAt;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    // Kết quả 15 câu cũ làm đủ thì vẫn là kết quả của người dùng. Bản cũ còn dở
    // thì không làm tiếp được nữa, nên coi như chưa bắt đầu bộ 20 câu.
    final isComplete =
        latestAnswers.isNotEmpty && surveyIsComplete(latestAnswers);
    final legacy = isLegacySurvey(latestAnswers);
    final answered = legacy && !isComplete ? 0 : latestAnswers.length;
    final total = isComplete
        ? surveyQuestionsOf(latestAnswers).length
        : kSelfCheckQuestions.length;
    // Khách chốt 15/12/2026: giữ kết quả 15 câu cũ. Điều nhận ra và Tổng quan
    // chỉ đọc được bộ 20 câu, nên phải mời làm bộ mới ngay tại đây.
    final inviteNewSet = legacy && isComplete;
    final dateText = takenAt == null ? null : selfCheckDateLabel(takenAt!);
    final progressValue = total == 0 ? 0.0 : (answered / total).clamp(0.0, 1.0);

    return WrCard(
      key: const Key('wr_discover_self_check_invite'),
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          const WrMotif(kind: WrMotifKind.arcs, small: true),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WrEyebrow(tr('Bắt đầu từ đây', 'Start here')),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 56),
                  child: Text(
                    wrKeepCompounds(
                      tr(
                        'Khảo sát điều kiện làm việc',
                        'Workplace Conditions Survey',
                      ),
                    ),
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                if (isComplete)
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Đã trả lời đủ $total câu${dateText != null ? ', $dateText' : ''}.',
                        'Answered all $total questions${dateText != null ? ', $dateText' : ''}.',
                      ),
                    ),
                    key: const Key('wr_discover_self_check_progress'),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: WrTokens.textSecondary,
                    ),
                  )
                else if (answered > 0) ...[
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Bạn đã trả lời $answered/$total câu.',
                        'You have answered $answered/$total questions.',
                      ),
                    ),
                    key: const Key('wr_discover_self_check_progress'),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progressValue,
                      minHeight: 7,
                      backgroundColor: WrTokens.bgSubtle,
                      color: WrTokens.ctaBg,
                    ),
                  ),
                ] else
                  Text(
                    wrKeepCompounds(
                      tr(
                        '$total câu hỏi nhanh (khoảng 4 phút) để nhìn rõ môi '
                            'trường bạn đang làm việc.',
                        '$total quick questions (about 4 minutes) to clearly '
                            'see the environment you work in.',
                      ),
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                const SizedBox(height: 14),
                if (inviteNewSet) ...[
                  Text(
                    wrKeepCompounds(kSurveySetChangedNote),
                    key: const Key('wr_discover_self_check_new_set'),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  WrPillButton(
                    key: const Key('wr_discover_self_check_start'),
                    variant: WrPillVariant.coral,
                    label: kSurveyTakeNewSet,
                    onPressed: onStart,
                  ),
                ] else if (isComplete)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      key: const Key('wr_discover_self_check_start'),
                      onPressed: onStart,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: WrTokens.bgSubtle,
                        foregroundColor: WrTokens.textPrimary,
                        minimumSize: const Size(double.infinity, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        side: BorderSide(color: WrTokens.borderControl),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        wrKeepCompounds(
                          tr('Cập nhật khảo sát', 'Update survey'),
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                else
                  WrPillButton(
                    key: const Key('wr_discover_self_check_start'),
                    variant: WrPillVariant.coral,
                    label: answered > 0
                        ? tr(
                            'Làm tiếp ($answered/$total)',
                            'Continue ($answered/$total)',
                          )
                        : tr('Bắt đầu ngay', 'Start now'),
                    onPressed: onStart,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tiện ích dùng chung cho màn chi tiết.
// ---------------------------------------------------------------------------

/// Tên hiển thị của một tình huống theo mã.
///
/// Không bao giờ trả về chính cái mã. `C2-sit-01` là thuật ngữ nội bộ (v1.6
/// §XII.5) — hiện nó ra là phơi bộ khung SCA cho người dùng, mà đúng lúc tệ
/// nhất: khi thư viện tình huống chưa tải xong hoặc mất mạng.
String situationLabel(List<WrSituation> situations, String? code) {
  if (code == null) return tr('Tình huống', 'Situation');
  for (final s in situations) {
    if (s.code == code) return s.text;
  }
  return tr('Tình huống', 'Situation');
}

/// Bản dùng map — cùng luật với [situationLabel].
String situationLabelFor(Map<String, String> labels, String? code) {
  if (code == null) return tr('Tình huống', 'Situation');
  return labels[code] ?? tr('Tình huống', 'Situation');
}

/// Số lần đã gặp một tình huống.
int occurrenceOf(List<PatternCount> patterns, String code) {
  for (final p in patterns) {
    if (p.situationCode == code) return p.occurrenceCount;
  }
  return 0;
}
