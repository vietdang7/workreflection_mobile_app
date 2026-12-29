// Hiểu mình — Meaning Surface (WXS §8.5), bố cục theo mockup v47
// `screenUnderstand`.
//
// Thứ tự khối, đúng mockup:
//   hero `understand` "Những điều đang lặp lại"
//   → thẻ đầu trang: "Trong N lần nhìn lại gần đây, điều quay lại với bạn
//     nhiều nhất là …" + "Điều này có đúng với bạn không?"
//   → "Những vòng lặp quen thuộc": mỗi tình huống một dòng, chạm mở ra từng lần
//   → thẻ Self-Check → "Xem theo nhóm trải nghiệm" (thu gọn, mở ra mới thấy
//     Career Snapshot) → thẻ navy Premium "Diễn giải sâu & xu hướng".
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
import '../../../core/logic/wr_entitlement.dart';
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
import '../../../core/widgets/wr_link_row.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../../../core/widgets/wr_tile.dart';
import 'wr_sca_deep_dive_screen.dart' show openScaDeepDive;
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
// Career Snapshot — MỘT khối, mỗi trụ đúng một dòng, hai nguồn đặt cạnh nhau
// ---------------------------------------------------------------------------
//
// Thay hẳn hai khối cũ: "Trải nghiệm hiện tại" (`_ScaCard`) và "Career Health
// Check" (`_CareerHealthCard`). Nguồn: `Changelog_CareerSnapshot.docx` §3,
// hàm tham chiếu `careerSnapshotCard()` trong mockup v18.
//
// VÌ SAO PHẢI GỘP. Sau khi Career Health Check mở khoá, CÙNG ba trụ xuất hiện
// hai lần trong một màn hình, cách nhau vài dòng, với kết luận ngược nhau:
//
//     Sự rõ ràng      Ổn, còn dư địa   |   Đang hỗ trợ tốt
//     Mối quan hệ     Ổn, còn dư địa   |   Đang cản trở
//     Cách làm việc   Ổn, còn dư địa   |   Ổn, còn dư địa
//
// Người dùng đọc đây là lỗi hệ thống, không phải hai góc nhìn bổ sung nhau. §1
// chỉ đúng dấu hiệu: khi giao diện cần một đoạn văn để giải thích vì sao hai
// bảng giống hệt nhau lại nói ngược nhau, thì thiết kế đang sai, không phải
// người dùng chưa hiểu. Bản trước có đúng đoạn văn đó.
//
// Nguyên nhân kỹ thuật (§1.1): hai khối dùng chung MỘT thang từ vựng đánh giá.
// Dùng chung thang đo thì người đọc mặc định chúng đang đo cùng một đối tượng.
//
// HAI NGUỒN ĐO HAI THỨ KHÁC NHAU (§2):
//
//                  Self-Check                  Pattern Reflection
//   Hỏi            "Môi trường của tôi có       "Chuyện thiếu rõ ràng có hay
//                   rõ ràng không?"              xảy đến với tôi không?"
//   Đo             CHẤT LƯỢNG điều kiện        TẦN SUẤT trải nghiệm
//   Nguồn          tự chấm, 15 câu             hành vi thật, tích luỹ
//   Tính chất      ảnh chụp một thời điểm      dòng chảy liên tục
//   Từ vựng        thang đánh giá              thang tần suất — SỐ LẦN, hết
//
// Nên cột phải KHÔNG có nhãn đánh giá nào. Xem khối chú thích ở
// `wr_career_health.dart` chỗ đã bỏ `behaviourPillarLabel`.
//
// BA TRẠNG THÁI (§4). Hai nguồn độc lập, mỗi nguồn tự mở phần của mình. Không
// bắt buộc phải có cả hai mới hiện khối. Lý do: Reflection là thói quen hàng
// ngày nằm ngay Home, còn Self-Check phải chủ động tìm vào tab Hiểu. Đa số
// người dùng tích luỹ Reflection trước, và nhiều người sẽ không bao giờ làm
// Self-Check. Khoá cả khối cho đến khi đủ hai nguồn là vừa lãng phí dữ liệu họ
// đã tạo ra, vừa biến một việc vốn tuỳ chọn thành cửa ải bắt buộc.
//
// Ô TRỐNG LÀ LỜI MỜI, KHÔNG PHẢI Ổ KHOÁ. Không dùng hiệu ứng mờ cho các ô
// trống này — mờ đang dành riêng cho nội dung Premium. Nhầm hai tín hiệu là để
// người dùng tưởng phải trả tiền mới xem được, trong khi chỉ cần làm thêm một
// việc miễn phí.
// ---------------------------------------------------------------------------

class WrCareerSnapshotCard extends ConsumerWidget {
  const WrCareerSnapshotCard({
    super.key,
    required this.latest,
    required this.counts,
    required this.reflectionTotal,
    required this.classifiedTotal,
    required this.dominant,
    required this.onStartSelfCheck,
  });

  /// Lần tự đánh giá gần nhất. Null = chưa từng làm.
  final ScaSelfCheckResponse? latest;

  /// Số lần mỗi trụ bị chạm, đếm trên toàn bộ lịch sử nhìn lại.
  final Map<SelfCheckPillar, int> counts;

  /// Tổng số lần nhìn lại. Nuôi ngưỡng mở khoá và câu dẫn đầu thẻ.
  ///
  /// KHÔNG phải mẫu số của cột "Xuất hiện" nữa — xem [classifiedTotal]. Vẫn
  /// phải là con số này ở hai chỗ kia, vì đó đúng là con số người dùng nhìn
  /// thấy ở "Hành trình đã đi" và ở thanh tiến độ 15 lần.
  final int reflectionTotal;

  /// Mẫu số của cột "Xuất hiện" — số lượt gắn được vào một trụ.
  ///
  /// Nhỏ hơn [reflectionTotal] đúng bằng số lượt tự viết không có mã tình
  /// huống. §2.3 của `DienGiaiSau v2` đoán hai con số sẽ bằng nhau sau khi gán
  /// trụ cho nhóm P; thực tế còn chênh, vì nhánh "Điều khác" của luồng Reflect
  /// không ghi `situation_code` nào.
  final int classifiedTotal;

  /// Trụ nổi trội, hoặc null khi phân bố tương đối đều.
  ///
  /// TRUYỀN VÀO, không tự tính. Cột "Xuất hiện" của thẻ này đọc [counts] và
  /// [classifiedTotal] — hai con số gồm cả tình huống tích cực — còn trụ nổi
  /// trội thì §2.2 tính trên riêng lượt thách thức. Tự tính lại từ [counts] là
  /// ra một câu trả lời khác với màn cha (khách báo 12/09/2026: hai chỗ tự
  /// tính bằng hai mẫu số thì mất lối vào Diễn giải sâu).
  final SelfCheckPillar? dominant;

  final VoidCallback onStartSelfCheck;

  double? _scoreOf(SelfCheckPillar pillar) => scaScoreFor(latest, pillar);

  bool get _hasSelfCheck => snapshotHasSelfCheck(latest);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasReflection = careerHealthUnlocked(reflectionTotal);
    final takenAt = latest?.takenAt;

    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WrEyebrow('CAREER SNAPSHOT'),
          const SizedBox(height: 6),
          // Hai câu dẫn, chọn theo việc cột "Xuất hiện" đã mở hay chưa.
          //
          // Câu khi ĐÃ MỞ là nguyên văn khách duyệt (file "Các nội dung cần
          // điều chỉnh" 09/09). Nó nói "Bức tranh tổng quan sau N lần nhìn
          // lại" — một lời tổng kết, chỉ đúng khi thật sự đã có bức tranh.
          //
          // Chưa đủ ngưỡng thì KHÔNG dùng câu ấy: "Bức tranh tổng quan sau 0
          // lần nhìn lại" vừa vô nghĩa vừa hứa một thứ màn hình chưa có. Lúc
          // đó câu dẫn phải làm việc khác — giải thích thẻ này đọc từ HAI
          // nguồn nào — vì ngay dưới nó là hai lời mời bổ sung từng nguồn.
          WrParagraph(
            hasReflection
                ? tr(
                    'Bức tranh tổng quan sau $reflectionTotal lần nhìn lại. Dựa '
                        'trên những ghi nhận của bạn, hệ thống đã đúc kết ra trạng '
                        'thái trải nghiệm của bạn trong thời gian qua.',
                    'An overview after $reflectionTotal look-backs. From what you '
                        'have recorded, the app has drawn out how your experience '
                        'has been lately.',
                  )
                : tr(
                    'Cùng ba trụ, nhìn từ hai phía: điều bạn tự đánh giá, và điều đang '
                        'thực sự lặp lại trong các lần nhìn lại.',
                    'The same three pillars, seen from two sides: what you rate yourself, '
                        'and what actually keeps coming back in your look-backs.',
                  ),
            style: TextStyle(
              fontSize: 14.5,
              color: WrTokens.textSecondary,
              height: 1.6,
            ),
          ),

          if (_hasSelfCheck && takenAt != null) ...[
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(
                tr(
                  'Khảo sát gần nhất: ${selfCheckDateLabel(takenAt)}',
                  'Last survey: ${selfCheckDateLabel(takenAt)}',
                ),
              ),
              key: const Key('wr_snapshot_self_check_date'),
              style: TextStyle(fontSize: 13.5, color: WrTokens.textSecondary),
            ),
            if (selfCheckIsStale(takenAt, DateTime.now())) ...[
              const SizedBox(height: 6),
              WrParagraph(
                tr(
                  'Đã hơn ${kSelfCheckStaleDays ~/ 30} tháng kể từ lần đó. Công '
                      'việc có thể đã khác đi, bạn thử cập nhật lại để bức tranh sát '
                      'với hiện tại hơn nhé.',
                  'That was over ${kSelfCheckStaleDays ~/ 30} months ago. Work may have '
                      'changed since, so it is worth updating to keep the picture '
                      'close to now.',
                ),
                key: const Key('wr_snapshot_self_check_stale'),
                style: TextStyle(
                  fontSize: 13.5,
                  color: WrTokens.textSecondary,
                  height: 1.55,
                ),
              ),
            ],
          ],

          const SizedBox(height: 8),
          for (final pillar in SelfCheckPillar.values)
            _SnapshotRow(
              key: Key('wr_snapshot_pillar_${pillar.name}'),
              pillar: pillar,
              // Nhãn của cột trái vẫn là thang đánh giá đã có (§3: "giữ nguyên
              // thang đánh giá đã có, lấy từ pillarLevelText").
              rating: _hasSelfCheck
                  ? pillarStatusLabel(_scoreOf(pillar))
                  : null,
              ratingColor: pillarStatusColor(_scoreOf(pillar)),
              count: hasReflection ? counts[pillar] ?? 0 : null,
              total: classifiedTotal,
              last: pillar == SelfCheckPillar.values.last,
            ),

          // ── Lời mời cho nguồn còn trống ───────────────────────────────
          //
          // HAI `if` độc lập, không phải if/else. Mockup v18 dùng else-if nên
          // người mới — chưa Self-Check, mới nhìn lại vài lần — chỉ thấy lời
          // mời làm Self-Check và không bao giờ biết cột bên kia còn thiếu bao
          // nhiêu. §4 nói rõ hai nguồn độc lập, mỗi nguồn tự mở phần của mình;
          // vậy thì mỗi nguồn cũng tự nói phần của mình còn thiếu gì.
          if (!_hasSelfCheck)
            _SnapshotInvite(
              key: const Key('wr_snapshot_invite_self_check'),
              text: tr(
                'Cột “Bạn đánh giá” sẽ hiện sau khi bạn trả lời bộ '
                    'khảo sát ${kSelfCheckQuestions.length} câu, để so với '
                    'những gì đang thực sự lặp lại.',
                'The “You rate” column appears once you answer the '
                    '${kSelfCheckQuestions.length}-question survey, so it can '
                    'sit next to what actually keeps repeating.',
              ),
              action: _SnapshotButton(
                label: tr('Làm khảo sát', 'Take the survey'),
                onTap: onStartSelfCheck,
              ),
            ),
          if (!hasReflection)
            _SnapshotInvite(
              key: const Key('wr_snapshot_invite_reflection'),
              text: tr(
                'Cột “Xuất hiện” sẽ mở sau '
                    '${kCareerHealthThreshold - reflectionTotal} lần nhìn lại '
                    'nữa, khi đã đủ dữ liệu để thấy điều gì đang trở đi trở lại. '
                    'Một lần được tính khi bạn đã chọn một tình huống; chạm ô cảm '
                    'xúc rồi rời đi thì lần đó chưa vào đây.',
                'The “Shows up” column opens after '
                    '${kCareerHealthThreshold - reflectionTotal} more look-backs, '
                    'once there is enough to see what keeps returning. One counts '
                    'when you have picked a situation; tapping a feeling and '
                    'leaving does not count yet.',
              ),
              action: WrProgressTrack(
                value: reflectionTotal / kCareerHealthThreshold,
                color: WrTokens.ctaBg,
              ),
            ),

          // KHÔNG có lối sang danh sách tình huống lặp lại ở đây.
          //
          // Thẻ này từng mang một `WrLinkRow` "Xem các vấn đề thường lặp lại",
          // trong khi mục "Tình huống lặp lại" ngay phía trên cũng có một lối
          // đi cùng chỗ. Người có nhiều hơn ba tình huống lặp lại thấy hai
          // đường giống hệt nhau cách nhau một màn hình — khách yêu cầu bỏ cái
          // trùng (11/09).
          //
          // Từ v47 tab không còn lối sang danh sách đầy đủ: mục "Những vòng
          // lặp quen thuộc" phía trên bày MỌI điều lặp lại và mở được từng lần
          // ngay tại chỗ.
          //
          // Nói cách khác, lỗi khách báo 24/08 ("đủ 15 lần rồi mà không có nút
          // để click vào xem bức tranh") không tái phát ở đây — lần đó cả THẺ
          // bị ẩn nên nội dung mất thật, còn giờ nội dung nằm ngay trên màn.

          // ── Dòng diễn giải khoảng lệch — chỉ khi có ĐỦ CẢ HAI nguồn ────
          if (_hasSelfCheck && hasReflection)
            _SnapshotGapLine(
              dominant: dominant,
              counts: counts,
              classifiedTotal: classifiedTotal,
              ratingOf: (p) => pillarStatusLabel(_scoreOf(p)),
            ),
        ],
      ),
    );
  }
}

/// Một trụ: tên ở trên, hai nguồn đặt cạnh nhau bên dưới.
///
/// Hai cột không còn "cãi nhau" vì hiển nhiên là hai loại thông tin khác nhau —
/// một bên là chữ đánh giá, một bên là phân số.
class _SnapshotRow extends StatelessWidget {
  const _SnapshotRow({
    super.key,
    required this.pillar,
    required this.rating,
    required this.ratingColor,
    required this.count,
    required this.total,
    required this.last,
  });

  final SelfCheckPillar pillar;

  /// Nhãn cột "Bạn đánh giá". Null = chưa làm Self-Check.
  final String? rating;
  final Color ratingColor;

  /// Số lần cột "Xuất hiện". Null = chưa đủ số lần nhìn lại.
  final int? count;
  final int total;

  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: last
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: WrTokens.divider)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: pillarColor(pillar),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  wrKeepCompounds(pillar.displayName),
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _SnapshotCell(
                    caption: tr('Bạn đánh giá', 'You rate'),
                    value: rating ?? tr('Chưa có', 'Nothing yet'),
                    color: rating == null ? WrTokens.textMuted : ratingColor,
                    strong: rating != null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SnapshotCell(
                    caption: tr('Xuất hiện', 'Shows up'),
                    value: count == null
                        ? tr('Chưa đủ dữ liệu', 'Not enough data')
                        : tr('$count / $total lần', '$count / $total times'),
                    color: count == null
                        ? WrTokens.textMuted
                        : WrTokens.textTitle,
                    strong: count != null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SnapshotCell extends StatelessWidget {
  const _SnapshotCell({
    required this.caption,
    required this.value,
    required this.color,
    required this.strong,
  });

  final String caption;
  final String value;
  final Color color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wrKeepCompounds(caption),
          style: TextStyle(fontSize: 13, color: WrTokens.textSecondary),
        ),
        const SizedBox(height: 3),
        // `Text` chứ KHÔNG phải `WrParagraph`: đây là một GIÁ TRỊ ngắn trong ô
        // hẹp nửa bề ngang, không phải đoạn đọc.
        //
        // `WrParagraph` căn đều hai bên. Căn đều thì dòng nào chưa phải dòng
        // chót đều bị giãn khoảng trắng cho chạm mép phải — với "Fine, room to
        // grow" trong một cột hẹp, kết quả là "Fine,⎵⎵⎵⎵⎵room / to grow", một
        // khoảng trống giữa câu đọc như lỗi hiển thị (ảnh khách 11/09).
        //
        // Bản tiếng Việt "Ổn, còn dư địa" ngắn hơn nên vừa một dòng và không
        // bao giờ lộ.
        Text(
          wrKeepCompounds(value),
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
            color: color,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Lời mời cho nguồn còn trống. Không mờ, không ổ khoá (§4).
class _SnapshotInvite extends StatelessWidget {
  const _SnapshotInvite({super.key, required this.text, required this.action});

  final String text;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrParagraph(
            text,
            style: TextStyle(
              fontSize: 14,
              color: WrTokens.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          action,
        ],
      ),
    );
  }
}

class _SnapshotButton extends StatelessWidget {
  const _SnapshotButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WrPillButton(
      variant: WrPillVariant.coral,
      label: label,
      onPressed: onTap,
    );
  }
}

// ---------------------------------------------------------------------------
// Dòng khoảng lệch — ranh giới miễn phí / Premium (§6)
// ---------------------------------------------------------------------------
//
// Cách đối chiếu Self-Check với Pattern Reflection CHÍNH LÀ lớp 3 của tính năng
// Premium "Diễn giải sâu". Nếu bản miễn phí đã làm đúng việc đó thì người dùng
// không còn lý do trả tiền.
//
// Nhưng cũng không giấu sạch: khi đã đủ hai nguồn mà chưa Premium, khối vẫn nói
// rằng "hai cột trên đang cho thấy một khoảng lệch", kèm nút mở khoá. Người
// dùng thấy giá trị CỤ THỂ đang bị khoá, thay vì một lời quảng cáo chung chung.
// ---------------------------------------------------------------------------

class _SnapshotGapLine extends ConsumerWidget {
  const _SnapshotGapLine({
    required this.dominant,
    required this.counts,
    required this.classifiedTotal,
    required this.ratingOf,
  });

  /// Trụ nổi trội, hoặc null khi phân bố tương đối đều.
  final SelfCheckPillar? dominant;
  final Map<SelfCheckPillar, int> counts;

  /// Mẫu số của cột "Xuất hiện" — số lượt gắn được vào một trụ.
  ///
  /// CỐ Ý không nhận tổng số lần nhìn lại. Câu trong [_gapText] dựng từ chính
  /// hai con số đang hiện ở hai cột ngay phía trên nó, nên nó phải chia cho
  /// đúng mẫu số của cột ấy. Bản 11/09 đổi cột sang mẫu số này mà để câu văn ở
  /// lại mẫu số cũ: cột hiện "9 / 31 lần" còn câu ngay dưới nói "9 trong 36
  /// lần" — cùng một tử số, hai mẫu số, cách nhau ba dòng.
  ///
  /// Không truyền `reflectionTotal` vào đây nữa để con số sai không còn với
  /// tới được từ widget này.
  final int classifiedTotal;

  final String Function(SelfCheckPillar) ratingOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pillar = dominant;
    // Chưa trụ nào vượt 40% thì KHÔNG có khoảng lệch nào để nói. Bày một dòng
    // "Khoảng lệch đáng chú ý" lên trên ba con số gần bằng nhau là khẳng định
    // một xu hướng không có thật, và bán một thứ không tồn tại.
    if (pillar == null) return const SizedBox.shrink();

    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final premium = entitlement.canUseFeature(
      WrPremiumFeature.selfCheckDeepDive,
    );

    return Container(
      key: const Key('wr_snapshot_gap'),
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: WrTokens.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(
              premium
                  ? tr('Khoảng lệch đáng chú ý', 'A gap worth noticing')
                  : 'Premium',
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: premium ? WrTokens.accentAquaText : WrTokens.accentCoral,
            ),
          ),
          const SizedBox(height: 6),
          WrParagraph(
            premium
                ? _gapText(pillar)
                : tr(
                    'Hai cột trên đang cho thấy một khoảng lệch. Mở khoá để đọc '
                        'ý nghĩa của khoảng lệch đó, và theo dõi nó thay đổi ra sao '
                        'theo thời gian.',
                    'The two columns above show a gap. Unlock to read what that gap '
                        'means, and to follow how it shifts over time.',
                  ),
            key: const Key('wr_snapshot_gap_text'),
            style: TextStyle(
              fontSize: 14.5,
              color: WrTokens.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          if (premium)
            WrLinkRow(
              key: const Key('wr_snapshot_gap_open'),
              label: tr(
                'Xem diễn giải sâu & xu hướng',
                'See the deep reading & trends',
              ),
              onTap: () => openScaDeepDive(context, ref),
            )
          else
            WrPillButton(
              key: const Key('wr_snapshot_gap_unlock'),
              variant: WrPillVariant.coral,
              label: tr('Mở khoá diễn giải', 'Unlock the reading'),
              onPressed: () => openScaDeepDive(context, ref),
            ),
        ],
      ),
    );
  }

  /// Hai nhánh của §6, dựng từ chính hai con số đang hiện ở hai cột.
  String _gapText(SelfCheckPillar pillar) {
    final rating = ratingOf(pillar).toLowerCase();
    final count = counts[pillar] ?? 0;
    final name = pillar.displayName.toLowerCase();

    // Tự chấm là ổn nhất, mà lại là trụ quay lại nhiều nhất — đây là nhánh có
    // giá trị cao nhất của cả tính năng.
    if (pillarStatusIsReassuring(ratingOf(pillar))) {
      return tr(
        'Bạn tự đánh giá $name ở mức “$rating”, nhưng đây lại là trụ xuất '
            'hiện nhiều nhất trong các lần nhìn lại gần đây ($count trong '
            '$classifiedTotal lần).',
        'You rate $name as “$rating”, yet this is the pillar that shows up '
            'most in your recent look-backs ($count out of '
            '$classifiedTotal).',
      );
    }
    return tr(
      '${pillar.displayName} là trụ bạn quay lại nhiều nhất ($count trong '
          '$classifiedTotal lần), và cũng là trụ bạn tự đánh giá ở mức “$rating”. '
          'Hai nguồn đang xác nhận lẫn nhau.',
      '${pillar.displayName} is the pillar you return to most ($count out of '
          '$classifiedTotal), and also the one you rate as “$rating”. '
          'Both sources are pointing the same way.',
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
