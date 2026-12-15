// Màn "Diễn giải sâu & xu hướng" — Premium.
//
// Nguồn: WorkReflection_Changelog_20260824.docx §7, mockup v16 `screenScaDeepDive`.
//
// §7 mở đầu bằng đúng lỗi cần chữa: "Trước đây nút Mở khoá ở tính năng này chỉ
// dẫn tới màn Paywall chung, không có màn đích thực sự". Nên màn này tồn tại
// trước hết để cái nút đó có chỗ để đến.
//
// Ba lớp cho mỗi trụ nằm hết ở `wr_sca_deep_dive.dart` — ở đây chỉ dựng.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_deep_interpretation.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_polish_guard.dart';
import '../../../core/logic/wr_repeated_situations.dart';
import '../../../core/logic/wr_sca_deep_dive.dart';
import '../../../core/logic/vn_date.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_app_background.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_pill_back.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../wr_providers.dart';
import '../../../core/logic/wr_self_check_questions.dart';
import 'wr_discover_screen.dart'
    show WrPatternRow, scaStatusColor, scriptPillarColor;

/// Đường vào màn này từ bất kỳ nút "Mở khoá" nào của tính năng Self-Check sâu.
///
/// §7: "nút Mở khoá ở màn Understand và màn Kết quả Self-Check giờ trỏ thẳng
/// vào màn này nếu người dùng đã Premium; nếu chưa, vẫn qua Paywall như cũ, và
/// sau khi mua với trigger sca_deep sẽ vào thẳng màn này."
///
/// Lấy `router` TRƯỚC khi đi, giống `_openPayment` ở paywall: mua xong thì quyền
/// đổi, mà quyền đổi thì chính cái nút gọi hàm này bị gỡ khỏi cây.
Future<void> openScaDeepDive(BuildContext context, WidgetRef ref) async {
  final router = GoRouter.of(context);
  final container = ProviderScope.containerOf(context, listen: false);

  Future<bool> hasAccess() async {
    try {
      final e = await container.read(wrEntitlementProvider.future);
      return e.canUseFeature(WrPremiumFeature.selfCheckDeepDive);
    } catch (_) {
      // Không đọc được quyền thì coi như chưa có: đưa nhầm người chưa mua vào
      // màn Premium tệ hơn là mời họ xem trang giới thiệu một lần nữa.
      return false;
    }
  }

  if (await hasAccess()) {
    router.push('/wr/sca-deep-dive');
    return;
  }

  await router.push('/wr/paywall?trigger=sca_deep');
  if (await hasAccess()) router.push('/wr/sca-deep-dive');
}

class WrScaDeepDiveScreen extends ConsumerWidget {
  const WrScaDeepDiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final unlocked = entitlement.canUseFeature(
      WrPremiumFeature.selfCheckDeepDive,
    );
    final topPad = MediaQuery.paddingOf(context).top;

    return WrAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            Stack(
              children: [
                WrHeroHeader.compact(
                  art: WrHeroArt.understand,
                  title: tr('Góc nhìn tổng thể', 'Overall picture'),
                  subtitle: tr(
                    'Từ phía bạn, hay từ cách công việc được tổ chức?',
                    'From your side, or from how work is organised?',
                  ),
                ),
                Positioned(
                  top: topPad + 8,
                  left: 20,
                  right: 20,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: WrPillBack(
                          label: tr('Hiểu mình', 'Understand'),
                          onTap: () {
                            final router = GoRouter.maybeOf(context);
                            if (router != null && router.canPop()) {
                              router.pop();
                            } else if (router != null) {
                              router.go('/wr/discover');
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      const WrProfileAvatar(),
                    ],
                  ),
                ),
              ],
            ),
            Expanded(
              child: unlocked ? const _Body() : const _Locked(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vào thẳng route mà chưa mua — deep link, hoặc quyền hết hạn giữa chừng.
class _Locked extends StatelessWidget {
  const _Locked();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('wr_sca_deep_dive_locked'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        WrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const WrEyebrow('PREMIUM'),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: WrTokens.accentNavySoft,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      'Premium',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: WrTokens.accentNavy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              WrParagraph(
                tr(
                  'Phần này đọc kỹ từng mặt theo khoảng điểm của bạn, so với '
                      'những lần tự soi trước, và đối chiếu với những tình huống '
                      'bạn hay gặp khi nhìn lại.',
                  'This reads each side closely against your score band, sets '
                      'it beside your earlier surveys, and compares it with '
                      'the situations you meet most when looking back.',
                ),
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.6,
                  color: WrTokens.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              WrPillButton(
                variant: WrPillVariant.coral,
                label: tr('Mở diễn giải sâu', 'Open the deep reading'),
                onPressed: () => context.push('/wr/paywall?trigger=sca_deep'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Thân màn — MỘT insight dẫn dắt, rồi những vòng lặp, rồi xu hướng
// ---------------------------------------------------------------------------
//
// `DienGiaiSau v1 §8` nói thẳng vì sao phải đảo lại: "Bản Diễn giải sâu hiện
// tại đang hiển thị 3 trụ nhân 3 lớp thông tin, thành 9 khối văn bản. Đó là một
// bản báo cáo, và người dùng sẽ đọc lướt rồi bỏ qua."
//
// Thứ tự của `DienGiaiSau v2 §7`:
//   1 · Khối chính — đúng một nội dung từ thang ưu tiên năm bậc.
//   2 · Những vòng lặp quen thuộc — danh sách tình huống kèm số lần.
//   3 · Xu hướng — chỉ hiện khi đã đủ dữ liệu.
//   4 · Xem chi tiết theo nhóm — đóng mặc định.
//   5 · Một dòng duy nhất cho những tầng còn đang chờ.
//
// BA ĐIỀU §7 ĐỔI SO VỚI BẢN TRƯỚC, và vì sao.
//
//   · Thêm khối "những vòng lặp quen thuộc". Nó là chính lớp dữ liệu mà cả năm
//     bậc đang đọc, nên bày ra để người dùng kiểm chứng được câu ở khối chính
//     thay vì phải tin.
//
//   · Khối "Từng trụ một" đổi tên thành "Xem chi tiết theo nhóm", đóng mặc
//     định, và ĐỔI HẲN NỘI DUNG. §1.3: khối cũ hiện nhãn mức đánh giá và số lần
//     xuất hiện — cả hai đã có nguyên ở Career Snapshot bản miễn phí — cộng một
//     câu gần như giống hệt nhau ba lần. Nay mỗi trụ liệt kê tình huống cụ thể
//     của chính nó, là thứ Career Snapshot không có.
//
//   · Hai đoạn chờ dài rút thành một dòng ở cuối. §6: "hai đoạn giải thích dài
//     về việc chờ thêm đang chiếm nhiều diện tích hơn cả phần nội dung thật,
//     khiến màn hình trông như toàn lời hẹn."
//
// "Một insight được đọc kỹ có giá trị hơn chín insight bị lướt qua."

class _Body extends ConsumerStatefulWidget {
  const _Body();

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  final Set<String> _open = {};

  /// Lớp 3 — câu AI viết lại, nếu có; không thì chính câu gốc (§7).
  ///
  /// [allowed] false là câu chỉ dẫn của mục 6: §7.3 cấm nhờ AI viết lại chúng.
  ///
  /// KHÔNG chờ, KHÔNG hiện vòng xoay. §7.2 rào chắn 3 nói rõ người dùng không
  /// bao giờ được thấy màn hình trống ở đây; nên lượt dựng đầu tiên hiện câu
  /// gốc, và nếu bản viết lại về kịp thì Riverpod dựng lại với câu mới. Người
  /// dùng thấy chữ ngay từ khung đầu tiên trong mọi trường hợp.
  ///
  /// Cờ tắt (mặc định) thì provider trả null ngay, không đi mạng.
  String _polished(String original, {required bool allowed}) {
    if (!allowed || !kPolishEnabled) return original;
    final polished = ref.watch(wrPolishedTextProvider(original)).valueOrNull;
    return polishedOrOriginal(original: original, polished: polished);
  }

  @override
  Widget build(BuildContext context) {
    final history =
        ref.watch(wrSelfCheckHistoryProvider).valueOrNull ?? const [];
    final episodes =
        ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final now = nowVn();

    final pillars = buildScaDeepDive(
      history: history,
      episodes: episodes,
      situations: situations,
      now: now,
    );

    final content = buildDeepInterpretation(
      history: history,
      episodes: episodes,
      situations: situations,
      now: now,
    );

    // Ba nguồn, không nguồn nào có gì để nói: chưa Self-Check lần nào, chưa đủ
    // 15 lần nhìn lại, và tầng 2 cũng chưa mở. Chỉ lúc đó mới là màn mời gọi.
    //
    // Vế `leadUnlocked` là vế MỚI. Bốn trong năm bậc của thang ưu tiên đọc từ
    // tình huống chứ không đọc từ điểm Self-Check (v2 §4), nên người đã nhìn lại
    // đủ nhiều mà chưa tự đánh giá lần nào vẫn có một khối chính đầy đủ để đọc.
    final f = content.facts;
    if (pillars.isEmpty && !f.leadUnlocked && !f.tier2Unlocked) {
      return const _Empty();
    }

    final scored = scoredSelfChecks(history);
    final previous = scored.length > 1 ? scored[1] : null;
    final hasSelfCheck = scored.isNotEmpty;
    final waitingLine = hasSelfCheck ? content.waitingLine : null;

    final loops = f.situations
        .where((s) => s.count >= kRepeatedSituationsMinCount)
        .toList();
    final maxLoop = loops.fold<int>(1, (m, s) => s.count > m ? s.count : m);

    // Phần của script đứng đầu, chỉ khi đã có ít nhất một lần Self-Check: ba
    // thẻ của nó đọc mức của lần gần nhất.
    final showScript = pillars.isNotEmpty;
    final patternCounts = pillarPatternCounts(episodes, situations, now: now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
      children: [
        // ── 0 · "Xu hướng theo thời gian" — đúng `screenScaDeepDive` ────
        //
        // Quyết định 13/10/2026: script Sprint 2 là nguồn chuẩn cho màn này,
        // nên phần của script đứng ĐẦU. Nội dung Diễn giải sâu v2 phong phú
        // hơn (khối chính theo thang ưu tiên, vòng lặp, xu hướng nhìn lại, chi
        // tiết theo nhóm) KHÔNG bị xoá, mà nằm phía dưới, sau một dòng ngăn.
        if (showScript) ...[
          _ScriptTrendHeader(),
          const SizedBox(height: 16),
          for (final p in pillars) ...[
            _ScriptPillarCard(
              data: p,
              patternText: scaScriptPatternText(
                pillar: p.pillar,
                status: p.status,
                counts: patternCounts,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            wrKeepCompounds(scaDeepDiveFootnote(previous)),
            key: const Key('wr_sca_deep_dive_footnote'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.55,
              color: WrTokens.textMuted,
            ),
          ),
          const SizedBox(height: 28),
          WrEyebrow(tr('DIỄN GIẢI SÂU', 'DEEP READING')),
          const SizedBox(height: 12),
        ],

        // ── 1 · Khối chính ──────────────────────────────────────────────
        _LeadCard(
          text: _polished(
            content.leadText,
            allowed:
                content.rung != null && !deepTextIsGuidance(content.leadText),
          ),
          highlight: content.branch == DeepGapBranch.outOfSync,
        ),

        // Self-Check đã cũ thì mời cập nhật ngay dưới đoạn dẫn dắt — chính đoạn
        // đó vừa dùng con số cũ để kết luận, nên cảnh báo phải đứng cạnh nó.
        if (content.staleSelfCheckText case final String stale) ...[
          const SizedBox(height: 12),
          WrParagraph(
            stale,
            key: const Key('wr_deep_stale_self_check'),
            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: WrTokens.textMuted,
            ),
          ),
        ],

        // ── 2 · Những vòng lặp quen thuộc ───────────────────────────────
        //
        // §7 khối phụ: "dạng danh sách tình huống kèm số lần. Có thể tái dùng
        // component đã có ở tab Hiểu mình." Dùng đúng `WrPatternRow` của màn
        // kia, nên hai màn không thể vẽ ra hai kiểu hàng khác nhau.
        //
        // Cửa sổ ở đây là $kScaPatternWindowDays NGÀY, còn tab Hiểu mình đếm
        // trên 30 MỤC gần nhất. Hai đơn vị khác nhau nên hai màn có thể ra hai
        // con số cho cùng một tình huống — dòng chú thích cuối màn nói rõ cửa sổ
        // của màn này, và đó là lý do nó phải ở lại.
        if (loops.isNotEmpty) ...[
          const SizedBox(height: 26),
          WrEyebrow(tr('NHỮNG VÒNG LẶP QUEN THUỘC', 'FAMILIAR LOOPS')),
          const SizedBox(height: 12),
          for (final s in loops) ...[
            WrPatternRow(
              key: Key('wr_deep_loop_${s.code}'),
              label: s.label,
              count: s.count,
              ratio: s.count / maxLoop,
              onTap: () => context.push('/wr/pattern/${s.code}'),
            ),
            if (s != loops.last) const SizedBox(height: 16),
          ],
        ],

        // ── 3 · Xu hướng ────────────────────────────────────────────────
        //
        // Cả khối vắng mặt khi chưa đủ dữ liệu — §6 điều chỉnh 2. Lời hẹn dồn
        // xuống một dòng ở cuối màn.
        if (content.hasTrendBlock) ...[
          const SizedBox(height: 26),
          WrEyebrow(tr('XU HƯỚNG', 'TRENDS')),
          const SizedBox(height: 12),
          if (content.realTrendText case final String t)
            WrParagraph(
              _polished(t, allowed: true),
              key: const Key('wr_deep_trend'),
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 15,
                height: 1.7,
                color: WrTokens.textSecondary,
              ),
            ),
          if (content.realSelfCheckTrendText case final String t) ...[
            if (content.realTrendText != null) const SizedBox(height: 14),
            WrParagraph(
              _polished(t, allowed: true),
              key: const Key('wr_deep_self_check_trend'),
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 15,
                height: 1.7,
                color: WrTokens.textSecondary,
              ),
            ),
          ],
        ],

        // ── 4 · Xem chi tiết theo nhóm, đóng mặc định ───────────────────
        if (pillars.isNotEmpty) ...[
          const SizedBox(height: 26),
          WrEyebrow(tr('XEM CHI TIẾT THEO NHÓM', 'DETAIL BY GROUP')),
          const SizedBox(height: 12),
          for (final p in pillars) ...[
            _PillarCard(
              data: p,
              situations: f.situationsOf(p.pillar),
              expanded: _open.contains(p.pillar.name),
              onToggle: () => setState(() {
                if (!_open.remove(p.pillar.name)) _open.add(p.pillar.name);
              }),
            ),
            const SizedBox(height: 10),
          ],
        ] else ...[
          // Chưa Self-Check thì không có mức nào để bày. Lời mời ở đây NGẮN và
          // đứng cuối, khác hẳn bản trước: khối chính phía trên đã đầy đủ rồi,
          // nên Self-Check không còn là cửa vào mà là thứ mở thêm bậc R3.
          const SizedBox(height: 22),
          WrParagraph(
            tr(
              'Làm khảo sát điều kiện làm việc để so điều bạn tự đánh giá với điều '
                  'đang lặp lại.',
              'Take the conditions survey to compare your view with what keeps '
                  'repeating.',
            ),
            key: const Key('wr_deep_no_self_check_yet'),
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: WrTokens.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          WrPillButton(
            key: const Key('wr_sca_deep_dive_start_self_check'),
            variant: WrPillVariant.coral,
            label: tr('Làm khảo sát', 'Take the survey'),
            onPressed: () => context.push('/wr/self-check'),
          ),
        ],

        if (waitingLine case final String line) ...[
          const SizedBox(height: 22),
          WrParagraph(
            line,
            key: const Key('wr_deep_waiting_line'),
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: WrTokens.textMuted,
            ),
          ),
        ],

        if (!showScript) ...[
          const SizedBox(height: 12),
          Text(
            wrKeepCompounds(scaDeepDiveFootnote(previous)),
            key: const Key('wr_sca_deep_dive_footnote'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: WrTokens.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

/// Đầu phần script: nhãn Premium, tiêu đề, câu dẫn.
class _ScriptTrendHeader extends StatelessWidget {
  const _ScriptTrendHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('wr_sca_trend_header'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: WrTokens.accentCoralSoft,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            'Premium',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: WrTokens.accentCoral,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          wrKeepCompounds(tr('Xu hướng theo thời gian', 'Trends over time')),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 6),
        WrParagraph(
          tr(
            'Đối chiếu kết quả khảo sát điều kiện làm việc giữa các lần, và với '
                'những điều đang lặp lại trong các lần nhìn lại của bạn.',
            'Comparing your workplace conditions survey across attempts, and '
                'against what keeps repeating in your look-backs.',
          ),
          textAlign: TextAlign.start,
          style: TextStyle(
            fontSize: 15,
            height: 1.65,
            color: WrTokens.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Một thẻ trụ của script: huy hiệu, tên đầy đủ, mức; câu xu hướng; câu đối
/// chiếu với những lần nhìn lại.
class _ScriptPillarCard extends StatelessWidget {
  const _ScriptPillarCard({required this.data, required this.patternText});

  final ScaDeepDivePillar data;
  final String patternText;

  @override
  Widget build(BuildContext context) {
    final p = data.pillar;
    final trend = data.trendText;
    return WrCard(
      key: Key('wr_sca_trend_card_${p.name}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Chấm màu theo nhóm. Không hiện chữ S/C/A: đặc tả cấm đưa mã
              // nhóm ra màn hình.
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: scriptPillarColor(p),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wrKeepCompounds(scaPillarFullName(p)),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textTitle,
                        height: 1.35,
                      ),
                    ),
                    Text(
                      wrKeepCompounds(data.status.label),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: scaStatusColor(data.status),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Script trả chuỗi rỗng khi chưa có lần trước: không có dòng nào.
          if (trend != null) ...[
            const SizedBox(height: 10),
            WrParagraph(
              trend,
              key: Key('wr_sca_trend_line_${p.name}'),
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: WrTokens.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: WrTokens.divider)),
            ),
            child: WrParagraph(
              patternText,
              key: Key('wr_sca_pattern_line_${p.name}'),
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: WrTokens.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Đoạn dẫn dắt — thứ duy nhất trên màn được viết thành một đoạn hoàn chỉnh.
class _LeadCard extends StatelessWidget {
  const _LeadCard({required this.text, required this.highlight});

  final String text;

  /// Nhánh lệch pha — §3.1 gọi đây là "nhánh có giá trị cao nhất của cả tính
  /// năng", nên nó được một nhãn riêng thay vì trôi lẫn vào các đoạn khác.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      key: const Key('wr_deep_lead'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (highlight) ...[
            Text(
              wrKeepCompounds(
                tr('Khoảng lệch đáng chú ý', 'A gap worth noticing'),
              ),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: WrTokens.accentAquaText,
              ),
            ),
            const SizedBox(height: 8),
          ],
          WrParagraph(
            text,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 16,
              height: 1.75,
              color: WrTokens.textTitle,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chưa từng làm đủ 15 câu — cả ba lớp đều không có gì để nói.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('wr_sca_deep_dive_empty'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        WrEmptyCard(
          eyebrow: tr('Từ điều kiện quanh bạn', 'From the conditions around you'),
          body: tr(
            'Phần này đọc từ kết quả khảo sát điều kiện làm việc của bạn, mà '
                'bạn thì chưa làm lần nào. Trả lời ${kSelfCheckQuestions.length} '
                'câu một lượt, rồi quay lại đây.',
            'This reads from your conditions survey results, and you have not '
                'taken it yet. Answer the ${kSelfCheckQuestions.length} '
                'questions in one go, then come back here.',
          ),
          subtle: false,
        ),
        // Một nút duy nhất (trước đây thẻ có nút riêng nên hiện hai lần).
        const SizedBox(height: 12),
        WrPillButton(
          key: const Key('wr_sca_deep_dive_start_self_check'),
          variant: WrPillVariant.coral,
          label: tr('Làm khảo sát', 'Take the survey'),
          onPressed: () => context.push('/wr/self-check'),
        ),
      ],
    );
  }
}

/// Một trụ ở dạng rút gọn, đóng mặc định (§7).
///
/// HAI THỨ ĐÃ BỎ KHỎI THẺ NÀY, cả hai vì §1.3 và điều kiện nghiệm thu §9 việc 5
/// ("không có dòng thông tin nào xuất hiện giống hệt ở cả hai màn"):
///
///   · Huy hiệu mức đánh giá. Đúng bằng cột "Bạn đánh giá" của Career Snapshot.
///   · Câu đối chiếu pattern theo trụ. Nó nói lại điều khối chính vừa nói, và
///     nói ba lần với ba trụ — §1.3: "Nói với người dùng ba lần rằng không có
///     gì nổi trội thì đúng về logic nhưng vô nghĩa về trải nghiệm."
///
/// Thay vào đó là danh sách tình huống cụ thể của chính trụ ấy. Câu xu hướng
/// điểm số ở lại: nó so với LẦN SELF-CHECK TRƯỚC, và Career Snapshot không có
/// phép so đó.
class _PillarCard extends StatelessWidget {
  const _PillarCard({
    required this.data,
    required this.situations,
    required this.expanded,
    required this.onToggle,
  });

  final ScaDeepDivePillar data;

  /// Tình huống thuộc trụ này trong cửa sổ, nhiều lần nhất đứng đầu.
  final List<DeepSituation> situations;

  final bool expanded;
  final VoidCallback onToggle;

  // Cùng bảng màu với ba thanh điểm ở màn Kết quả Self-Check.
  Color get _accent => switch (data.pillar.name) {
    's' => WrTokens.accentNavy,
    'c' => WrTokens.accentAqua,
    _ => WrTokens.accentCoralMotif,
  };

  @override
  Widget build(BuildContext context) {
    return WrCard(
      key: Key('wr_sca_deep_dive_pillar_${data.pillar.name}'),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hàng luôn hiện — chạm vào đâu trên hàng cũng mở được, không phải
          // nhắm đúng một mũi tên nhỏ.
          GestureDetector(
            key: Key('wr_deep_pillar_toggle_${data.pillar.name}'),
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _accent,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: WrParagraph(
                      data.pillarName,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textTitle,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    wrKeepCompounds(situations.isEmpty
                        ? tr('chưa có', 'none yet')
                        : tr(
                            '${situations.length} tình huống',
                            '${situations.length} situations',
                          )),
                    key: Key('wr_deep_pillar_count_${data.pillar.name}'),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: WrTokens.textMuted,
                  ),
                ],
              ),
            ),
          ),

          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // So với LẦN SELF-CHECK TRƯỚC — phép so duy nhất ở thẻ này
                  // mà Career Snapshot không có.
                  WrParagraph(
                    data.trendText ?? kScaNoTrendText,
                    key: Key('wr_sca_deep_dive_trend_${data.pillar.name}'),
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.6,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Divider(height: 1, color: WrTokens.divider),
                  const SizedBox(height: 10),

                  // Tình huống cụ thể của trụ này (§7 lưu ý cho dev: "phải thêm
                  // thông tin mới, ví dụ liệt kê các tình huống cụ thể thuộc
                  // trụ đó, chứ không lặp lại con số tổng").
                  if (situations.isEmpty)
                    WrParagraph(
                      tr(
                        'Chưa lần nhìn lại nào trong cửa sổ này rơi vào nhóm '
                            'đó.',
                        'No look-back in this window falls into that group.',
                      ),
                      key: Key('wr_deep_pillar_empty_${data.pillar.name}'),
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.6,
                        color: WrTokens.textSecondary,
                      ),
                    )
                  else
                    for (final s in situations)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: WrParagraph(
                                s.label,
                                key: Key('wr_deep_pillar_sit_${s.code}'),
                                textAlign: TextAlign.start,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.5,
                                  color: WrTokens.textTitle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              wrKeepCompounds(tr('${s.count} lần', '${s.count}×')),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: WrTokens.textSecondary,
                              ),
                            ),
                          ],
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
