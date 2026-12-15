// Nhìn lại dòng thời gian — script `screenTimelineRead`.
//
// Bản miễn phí ĐỌC ĐƯỢC phần mở đầu + bốn đoạn; chỉ thẻ "DIỄN BIẾN ĐẦY ĐỦ" là
// lối vào Premium (nút mở paywall `ai_insight`). Bản trước khoá cả màn và, khi
// chưa có bản kể nào, hiện một đoạn văn mẫu viết cứng như thể là của người
// dùng — giờ chưa có bản kể thật thì nói thẳng là chưa có.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_text.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_expandable_text.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_small_button.dart';
import '../wr_providers.dart';

/// Ảnh đầu màn — `CARD_TIMELINE` của script.
const String kTimelineReadImage = 'assets/images/card_timeline.webp';

/// Số đoạn thân bài hiện dưới phần mở đầu (script `TIMELINE_READ.paras`).
const int kTimelineReadParagraphs = 4;

/// Tách một bản kể thành phần mở đầu + các đoạn.
///
/// Model viết đoạn cách nhau bằng dòng trống; bản cũ có khi chỉ xuống một
/// dòng. Trả về danh sách rỗng khi không có chữ nào.
List<String> splitTimelineNarrative(String? narrative) {
  final text = narrative?.trim() ?? '';
  if (text.isEmpty) return const [];
  var parts = text.split(RegExp(r'\n\s*\n'));
  if (parts.length == 1) parts = text.split('\n');
  return [
    for (final p in parts)
      if (p.trim().isNotEmpty) p.trim(),
  ];
}

String _ddmm(DateTime d) {
  final l = d.toLocal();
  return '${l.day.toString().padLeft(2, '0')}/'
      '${l.month.toString().padLeft(2, '0')}';
}

class WrTimelineReadScreen extends ConsumerWidget {
  const WrTimelineReadScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Align(
      alignment: Alignment.bottomCenter,
      child: WrTimelineReadSheetContent(),
    );
  }
}

/// Nội dung tấm trượt Nhìn lại dòng thời gian (ảnh 33).
class WrTimelineReadSheetContent extends ConsumerWidget {
  const WrTimelineReadSheetContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final pro = entitlement.isPremium;

    // Bản Premium đã cho phép xử lý bằng AI thì xin máy chủ kể lại khi tới kỳ.
    // Provider tự dừng nếu chưa có quyền hoặc chưa được phép — không có dữ
    // liệu nào rời máy ở đây với bản miễn phí.
    if (pro) ref.watch(wrNarrativeRefreshProvider);

    final all =
        ref.watch(wrPatternNarrativesProvider).valueOrNull ??
        const <PatternNarrative>[];
    final latest = currentLocaleNarrative(all);
    final parts = splitTimelineNarrative(latest?.narrative);
    final lead = parts.isEmpty ? null : parts.first;
    final paras = parts.skip(1).take(kTimelineReadParagraphs).toList();

    // Câu mở đầu thẻ bản miễn phí: script ghi "Bài trên đọc bốn tháng gần
    // đây", nhưng `wr-narrative` đọc 30 lần nhìn lại gần nhất chứ không theo
    // tháng — nói đúng quãng thật của bài thay vì một con số cố định.
    final start = latest?.periodStart;
    final end = latest?.periodEnd;
    final scope = (start != null && end != null)
        ? tr(
            'Bài trên đọc quãng từ ${_ddmm(start)} đến ${_ddmm(end)}.',
            'The piece above reads ${_ddmm(start)} to ${_ddmm(end)}.',
          )
        : tr(
            'Bài trên đọc những lần nhìn lại gần đây.',
            'The piece above reads your recent look-backs.',
          );

    return WrSheetFrame(
      avoidKeyboard: true,
      label: tr('Nhìn lại dòng thời gian', 'Looking back along the timeline'),
      closeLabel: tr('Đóng', 'Close'),
      onClose: () => context.pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          const _TimelineGeoBand(),
          const SizedBox(height: 18),
          if (lead == null)
            WrEmptyCard(
              key: const Key('wr_timeline_read_empty'),
              body: tr(
                'Chưa có bản đọc nào về dòng thời gian của bạn. Khi '
                    'đủ những lần nhìn lại có chọn tình huống, bản đọc '
                    'sẽ xuất hiện ở đây.',
                'There is no reading of your timeline yet. Once there '
                    'are enough look-backs with a chosen situation, it '
                    'will appear here.',
              ),
            )
          else
            _TimelineBody(
              period: (start != null && end != null)
                  ? '${_ddmm(start)} → ${_ddmm(end)}'
                  : null,
              lead: lead,
              paras: paras,
            ),
          const SizedBox(height: 22),
          WrCard(
            key: const Key('wr_timeline_read_full_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        wrKeepCompounds(
                          tr('DIỄN BIẾN ĐẦY ĐỦ', 'THE FULL STORY'),
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: pro
                              ? WrTokens.accentAquaText
                              : WrTokens.textSecondary,
                        ),
                      ),
                    ),
                    if (!pro)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: WrTokens.bgSubtle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Premium',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: WrTokens.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                WrParagraph(
                  pro
                      ? tr(
                          'Bản đọc theo từng chặng, từ ghi nhận đầu tiên '
                              'đến hôm nay.',
                          'A reading chapter by chapter, from your first '
                              'entry to today.',
                        )
                      : '$scope ${tr('Bản đầy đủ đi từ ghi nhận đầu tiên, theo từng chặng.', 'The full version goes from your first entry, chapter by chapter.')}',
                  style: TextStyle(
                    fontSize: 15,
                    color: WrTokens.textSecondary,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 14),
                WrSmallButton(
                  key: const Key('wr_timeline_read_full_cta'),
                  kind: pro
                      ? WrSmallButtonKind.primary
                      : WrSmallButtonKind.ghost,
                  label: tr(
                    'Đọc toàn bộ diễn biến →',
                    'Read the full story →',
                  ),
                  onTap: () => context.push(
                    pro
                        ? '/wr/journey/narrative/full'
                        : '/wr/paywall?trigger=ai_insight',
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

/// Thân bài: mốc thời gian nổi bật + phần mở đầu xem trước vài dòng, bấm
/// "Xem thêm" mới hiện trọn bài (họp khách 14/10: "nhiều chữ quá").
class _TimelineBody extends StatefulWidget {
  const _TimelineBody({
    required this.period,
    required this.lead,
    required this.paras,
  });

  final String? period;
  final String lead;
  final List<String> paras;

  @override
  State<_TimelineBody> createState() => _TimelineBodyState();
}

class _TimelineBodyState extends State<_TimelineBody> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final leadStyle = WrText.serifQuote(
      fontSize: 17,
      color: WrTokens.textTitle,
      height: 1.6,
    );
    final paras = widget.paras;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.period != null) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: WrDateBadge(
              widget.period!,
              key: const Key('wr_timeline_read_period'),
            ),
          ),
          const SizedBox(height: 12),
        ],
        // `.rd-lead`. Bài chỉ có một đoạn: chính đoạn đó thu gọn. Bài nhiều
        // đoạn: phần mở đầu hiện trọn, các đoạn sau chờ "Xem thêm".
        if (paras.isEmpty)
          WrExpandableText(
            widget.lead,
            key: const Key('wr_timeline_read_lead'),
            style: leadStyle,
          )
        else ...[
          Text(
            wrKeepCompounds(widget.lead),
            key: const Key('wr_timeline_read_lead'),
            style: leadStyle,
          ),
          const SizedBox(height: 16),
          // `.rd-p`
          if (_expanded)
            for (var i = 0; i < paras.length; i++) ...[
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: WrTokens.divider, width: 2.5),
                  ),
                ),
                padding: const EdgeInsets.only(left: 14),
                child: WrParagraph(
                  paras[i],
                  key: Key('wr_timeline_read_p_$i'),
                  style: TextStyle(
                    fontSize: 15,
                    color: WrTokens.textSecondary,
                    height: 1.65,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
          GestureDetector(
            key: const Key('wr_timeline_read_more'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                _expanded
                    ? tr('Thu gọn', 'Show less')
                    : tr('Xem thêm', 'Read more'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.accentNavy,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Dải hình học mở đầu tấm trượt Nhìn lại dòng thời gian (`.geoband` ảnh 33).
class _TimelineGeoBand extends StatelessWidget {
  const _TimelineGeoBand();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      key: const Key('wr_timeline_read_hero'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: WrTokens.bgSubtle,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WrTokens.borderControl),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _GeoBandPainter(
                  gridColor: WrTokens.divider,
                  coralColor: WrTokens.accentCoralMotif,
                  slateColor: WrTokens.benchBar,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 48, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        wrKeepCompounds(tr('DIỄN BIẾN', 'TIMELINE')),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: WrTokens.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: WrTokens.accentCoralMotif,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Những điều bạn chú ý\nđang dịch chuyển',
                        'What you notice\nis shifting',
                      ),
                    ),
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.35,
                    ),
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

class _GeoBandPainter extends CustomPainter {
  const _GeoBandPainter({
    required this.gridColor,
    required this.coralColor,
    required this.slateColor,
  });

  final Color gridColor;
  final Color coralColor;
  final Color slateColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Lưới kiến trúc mờ
    for (final fy in [0.33, 0.66]) {
      final y = size.height * fy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (final fx in [0.25, 0.5, 0.75]) {
      final x = size.width * fx;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    // Cung tròn đồng tâm ở góc trên phải
    final center = Offset(size.width * 0.85, size.height * 0.16);
    canvas.drawCircle(center, 58, gridPaint);
    canvas.drawCircle(
      center,
      40,
      Paint()
        ..color = coralColor.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(center, 22, gridPaint);

    // Góc phần tư coral ở góc trên trái
    final topLeft = Path()
      ..moveTo(0, 0)
      ..lineTo(40, 0)
      ..arcToPoint(
        const Offset(0, 40),
        radius: const Radius.circular(40),
        clockwise: true,
      )
      ..close();
    canvas.drawPath(
      topLeft,
      Paint()..color = coralColor.withValues(alpha: 0.55),
    );

    // Góc phần tư xanh xám ở góc dưới phải
    final bottomRight = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(size.width - 46, size.height)
      ..arcToPoint(
        Offset(size.width, size.height - 46),
        radius: const Radius.circular(46),
        clockwise: true,
      )
      ..close();
    canvas.drawPath(
      bottomRight,
      Paint()..color = slateColor.withValues(alpha: 0.38),
    );
  }

  @override
  bool shouldRepaint(_GeoBandPainter old) =>
      old.gridColor != gridColor ||
      old.coralColor != coralColor ||
      old.slateColor != slateColor;
}
