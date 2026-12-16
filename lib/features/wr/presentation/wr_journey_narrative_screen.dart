// Diễn biến theo thời gian — màn riêng, mở từ tab Hành trình.
//
// Đây là DIỄN GIẢI (hệ thống đọc ra điều gì đang đổi), nên thuộc Premium
// theo Hai Lớp v1.2 §III. Bản miễn phí chỉ thấy phần ghi nhận ở tab Hành trình.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_timeline_stages.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_ai_consent_sheet.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_expandable_text.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_premium_lock.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_small_button.dart';
import '../ai_consent_providers.dart';
import '../wr_providers.dart';

class WrJourneyNarrativeScreen extends ConsumerWidget {
  const WrJourneyNarrativeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Align(
      alignment: Alignment.bottomCenter,
      child: WrJourneyNarrativeSheetContent(),
    );
  }
}

/// Nội dung tấm trượt Diễn biến đầy đủ theo từng giai đoạn.
class WrJourneyNarrativeSheetContent extends ConsumerWidget {
  const WrJourneyNarrativeSheetContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final all =
        ref.watch(wrPatternNarrativesProvider).valueOrNull ??
        const <PatternNarrative>[];
    // Lọc theo ngôn ngữ đang bật, cùng lý do với thẻ ở tab Hành trình: đây là
    // màn ĐỌC, một trang tiếng Anh xen mấy khối tiếng Việt còn khó chịu hơn là
    // chờ. Bản đang được viết lại sẽ hiện ở lần mở sau.
    final inLocale = all.where((n) => n.matchesCurrentLocale).toList();
    // Mỗi quãng một bản, không chồng nhau, cũ trước — xem [timelineStages].
    // Bản không ghi ngày (dữ liệu rất cũ) thì vẫn hiện bản mới nhất, còn hơn
    // để màn trống.
    final staged = timelineStages(inLocale);
    final narratives = staged.isNotEmpty
        ? staged
        : inLocale.take(1).toList();
    final rewriting = narratives.isEmpty && all.isNotEmpty;
    final canRead = entitlement.canUseFeature(WrPremiumFeature.patternAdvanced);
    final aiAllowed = ref.watch(wrAiConsentGrantedProvider);

    // Vào thẳng màn này (từ thông báo, hoặc mở lại app ở đúng route) mà không đi
    // qua tab Hành trình thì không có ai đánh thức `wr-narrative`. Watch ở cả
    // hai nơi — provider chỉ chạy một lần cho cả hai, Riverpod lo phần đó.
    final refresh = ref.watch(wrNarrativeRefreshProvider).valueOrNull;

    return WrSheetFrame(
      avoidKeyboard: true,
      label: tr('NHÌN LẠI DÒNG THỜI GIAN', 'LOOK BACK ALONG THE TIMELINE'),
      closeLabel: tr('Đóng', 'Close'),
      onClose: () => context.pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(
              tr('Điều gì đang đổi trong bạn', 'What is changing in you'),
            ),
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),
          if (!canRead)
            WrPremiumLock(
              key: const Key('wr_journey_narrative_lock'),
              description: tr(
                'Mở khóa bản đầy đủ để nhìn lại toàn bộ bức tranh thay đổi của '
                    'bạn qua từng giai đoạn.',
                'Unlock the full version to see the whole picture of how you '
                    'have changed, stage by stage.',
              ),
              ctaLabel: tr(
                'Mở phần nhìn lại dòng thời gian',
                'Open the timeline look-back',
              ),
              paywallTrigger: 'pattern_advanced',
            )
          // Chưa cho phép gửi dữ liệu sang AI thì mục này không chạy được — phần
          // kể lại do model viết. Đặt lời mời ở ĐÂY vì luồng đó tự động, không có
          // nút nào để cổng chặn bám vào (xem `wrNarrativeRefreshProvider`).
          //
          // Đứng SAU cổng Premium: người chưa mua gói thì mời họ bật AI là mời
          // một thứ họ vẫn chưa dùng được.
          else if (!aiAllowed)
            const _AiConsentInvite()
          else if (narratives.isEmpty)
            WrEmptyCard(
              key: const Key('wr_journey_narrative_empty'),
              body: _emptyLine(refresh, rewriting: rewriting),
            )
          else
            ...narratives.map((n) => _NarrativeBlock(narrative: n)),
        ],
      ),
    );
  }
}

/// Lời mời bật xử lý bằng AI, cho mục Diễn biến.
///
/// Không tự bật hộ và cũng không tự mở màn xin phép lúc vào màn: mở một hộp
/// thoại xin phép vào mặt người vừa chạm một mục để ĐỌC là ép buộc. Ở đây chỉ
/// nói vì sao mục này trống và để họ chủ động bấm.
class _AiConsentInvite extends ConsumerWidget {
  const _AiConsentInvite();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return WrCard(
      key: const Key('wr_journey_narrative_ai_invite'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrParagraph(
            tr(
              'Phần này do AI viết từ những tình huống bạn đã ghi lại, nên cần '
                  'bạn cho phép gửi dữ liệu đó đi thì mới chạy được.',
              'AI writes this part from the situations you have logged, so it '
                  'only works once you allow that data to be sent.',
            ),
            style: TextStyle(
              fontSize: 15,
              color: WrTokens.textPrimary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 12),
          WrSmallButton(
            key: const Key('wr_journey_narrative_ai_cta'),
            kind: WrSmallButtonKind.ghost,
            label: tr('Xem app gửi những gì', 'See what the app sends'),
            onTap: () => ensureAiConsent(context, ref),
          ),
        ],
      ),
    );
  }
}

/// Câu khi chưa có bản kể nào — nói ĐÚNG còn thiếu bao nhiêu.
///
/// Cùng lý do với `_waitingLine` ở tab Hành trình: câu cũ không đếm ngược được
/// nên nó giống hệt nhau ở lần nhìn lại thứ hai và thứ ba mươi. Chữ ở đây dài
/// hơn một chút vì đây là màn đọc, không phải một thẻ tóm tắt.
String _emptyLine(WrNarrativeRefresh? refresh, {bool rewriting = false}) {
  if (rewriting) {
    return tr(
      'Đang viết lại diễn biến của bạn bằng ngôn ngữ vừa chọn. Bản kể '
          'cần vài chục giây để hoàn thành, bạn mở lại màn này sau một lát '
          'nhé.',
      'Your story is being rewritten in the language you just picked. It '
          'takes up to a minute, open this screen again in a moment.',
    );
  }
  final needed = refresh?.needed;
  return switch (refresh?.status) {
    // "có chọn tình huống": cùng lý do với `_waitingLine` ở tab Hành trình —
    // hàm chỉ đếm Episode có `situation_code`, còn thẻ Career Health đếm tất.
    WrNarrativeStatus.notEnoughData when needed != null && needed > 0 => tr(
      'Còn $needed lần nhìn lại có chọn tình huống nữa là đủ để kể. Diễn biến '
          'so các tình huống ở hai giai đoạn với nhau, nên những lần bạn tự mô '
          'tả không có tình huống nào để đối chiếu.',
      '$needed more look-backs with a situation picked and there is enough to '
          'tell. The story compares situations across two stretches, so the '
          'times you wrote your own have nothing to compare against.',
    ),
    WrNarrativeStatus.upToDate => tr(
      'Diễn biến của bạn đang được đọc lại. Quay lại màn này sau một lát nhé.',
      'Your story is being read. Come back to this screen in a moment.',
    ),
    _ => tr(
      'Chưa đủ dữ liệu để kể lại diễn biến. Ghi thêm vài lần nữa, '
          'WorkReflection sẽ chỉ ra điều gì đang đổi và điều gì vẫn ở nguyên đó.',
      'Not enough yet to tell the story. Record a few more and '
          'WorkReflection will point out what is changing and what has stayed '
          'put.',
    ),
  };
}

class _NarrativeBlock extends StatelessWidget {
  const _NarrativeBlock({required this.narrative});

  final PatternNarrative narrative;

  @override
  Widget build(BuildContext context) {
    final period = _period(narrative);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (period != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: WrDateBadge(period),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: WrTokens.divider, width: 2.5),
              ),
            ),
            padding: const EdgeInsets.only(left: 14),
            child: WrExpandableText(
              narrative.narrative,
              style: TextStyle(
                fontSize: 15.5,
                color: WrTokens.textPrimary,
                height: 1.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String? _period(PatternNarrative n) {
  final start = n.periodStart;
  final end = n.periodEnd;
  if (start == null && end == null) return null;
  String f(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  if (start != null && end != null) return '${f(start)} → ${f(end)}';
  return f((start ?? end)!);
}
