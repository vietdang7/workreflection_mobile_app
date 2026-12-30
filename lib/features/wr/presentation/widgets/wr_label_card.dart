// Thẻ xác nhận nhãn tình huống của Tầng 1 (`mockup-v588.html > drawLabel /
// labelRow`, `docs/spec-13-12-2026/rules/ai-layers.json`).
//
// Ba nhánh theo ngưỡng trong `wr_thresholds.dart`:
//   - autoSuggest (>= 0.85): hỏi "Có phải chuyện này không?" với
//     "Đúng rồi" / "Không phải". Bấm "Không phải" mở 2 lựa chọn gần nhất
//     + "Không phải điều nào ở trên" (lưu không nhãn, đánh dấu từ chối).
//   - pendingQueue (0.60 .. < 0.85): hiện dòng thật lòng "Chưa đủ chắc để gọi
//     tên chuyện này. Ghi nhận đã được giữ, app sẽ hỏi lại khi có thêm dữ liệu."
//   - unlabeled (< 0.60): không làm phiền người dùng (SizedBox.shrink).

import 'package:flutter/material.dart';

import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/wr_label_guess.dart';
import '../../../../core/models/wr_content.dart';
import '../../../../core/theme/wr_text.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/wr_card.dart';
import '../../../../core/widgets/wr_option_row.dart';
import '../../../../core/widgets/wr_paragraph.dart';

class WrLabelCard extends StatefulWidget {
  const WrLabelCard({
    super.key,
    required this.candidates,
    required this.situationsByCode,
    required this.onConfirm,
    required this.onRejectAll,
    this.initialShowAlternatives = false,
    this.busy = false,
    this.overrideTier,
  });

  /// Danh sách ứng viên gần nhất từ [WrLabelIndex.guess] (tối đa 3).
  final List<WrLabelCandidate> candidates;

  /// Bảng tra mã → [WrSituation] để hiển thị tên tiếng Việt/Anh.
  final Map<String, WrSituation> situationsByCode;

  /// Người dùng chọn một tình huống (đứng đầu hoặc 1 trong 2 ứng viên gần).
  final ValueChanged<WrSituation> onConfirm;

  /// Người dùng bấm "Không phải điều nào ở trên" — lưu không nhãn và loại
  /// khỏi nhu cầu / Điểm lặp lại / hàng chờ.
  final VoidCallback onRejectAll;

  /// True khi mở từ luồng "Sửa nhãn" (`drawFix > label`): vào thẳng danh sách
  /// ứng viên thay thế.
  final bool initialShowAlternatives;

  final bool busy;

  /// Cho phép caller ép nhánh (ví dụ luồng sửa nhãn từ sheet "Chưa đúng lắm").
  final WrLabelConfidenceTier? overrideTier;

  @override
  State<WrLabelCard> createState() => _WrLabelCardState();
}

class _WrLabelCardState extends State<WrLabelCard> {
  late bool _showAlternatives = widget.initialShowAlternatives;

  WrLabelConfidenceTier get _tier {
    if (widget.overrideTier != null) return widget.overrideTier!;
    final top = widget.candidates.firstOrNull;
    if (top == null) return WrLabelConfidenceTier.unlabeled;
    return top.tier;
  }

  @override
  Widget build(BuildContext context) {
    final resolved = [
      for (final c in widget.candidates)
        if (widget.situationsByCode[c.situationId] case final s?) s,
    ];

    if (_showAlternatives) {
      final alternatives = widget.initialShowAlternatives
          ? resolved.take(3).toList()
          : resolved.skip(1).take(2).toList();
      return WrCard(
        key: const Key('wr_label_card_alternatives'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              wrKeepCompounds(
                tr(
                  'Vậy gần với điều nào hơn?',
                  'Which of these is closer?',
                ),
              ),
              style: TextStyle(
                fontFamily: WrText.serifFamily,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            for (final s in alternatives) ...[
              WrOptionRow(
                key: Key('wr_label_alt_${s.code}'),
                title: s.text,
                onTap: widget.busy ? null : () => widget.onConfirm(s),
              ),
              const SizedBox(height: 8),
            ],
            Center(
              child: TextButton(
                key: const Key('wr_label_none'),
                onPressed: widget.busy ? null : widget.onRejectAll,
                child: Text(
                  wrKeepCompounds(
                    tr(
                      'Không phải điều nào ở trên',
                      'None of the above',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentNavy,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            WrParagraph(
              tr(
                'Ghi nhận của bạn được giữ nguyên dù có gọi tên hay không. Gọi '
                    'tên chỉ để app nối nó với những lần khác.',
                'Your note is kept either way. Naming it only lets the app '
                    'connect it with other moments.',
              ),
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 12.5,
                color: WrTokens.textMuted,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }

    switch (_tier) {
      case WrLabelConfidenceTier.unlabeled:
        return const SizedBox.shrink();
      case WrLabelConfidenceTier.pendingQueue:
        return WrCard(
          key: const Key('wr_label_card_pending'),
          color: WrTokens.bgSubtle,
          child: WrParagraph(
            tr(
              'Chưa đủ chắc để gọi tên chuyện này. Ghi nhận đã được giữ, app '
                  'sẽ hỏi lại khi có thêm dữ liệu.',
              'Not sure enough to name this yet. Your note is saved, and the '
                  'app will ask again when there is more context.',
            ),
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 14,
              color: WrTokens.textSecondary,
              height: 1.55,
            ),
          ),
        );
      case WrLabelConfidenceTier.autoSuggest:
        final top = resolved.firstOrNull;
        if (top == null) return const SizedBox.shrink();
        return WrCard(
          key: const Key('wr_label_card_ask'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                wrKeepCompounds(
                  tr('Có vẻ đây là chuyện', 'This seems to be about'),
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  color: WrTokens.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                wrKeepCompounds(top.text),
                key: Key('wr_label_suggested_${top.code}'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.textTitle,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: WrPillButton(
                      key: const Key('wr_label_confirm_yes'),
                      label: tr('Đúng rồi', 'Yes, that is it'),
                      variant: WrPillVariant.coral,
                      isLoading: widget.busy,
                      onPressed: () => widget.onConfirm(top),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('wr_label_confirm_no'),
                      onPressed: widget.busy
                          ? null
                          : () => setState(() => _showAlternatives = true),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: WrTokens.bgSubtle,
                        foregroundColor: WrTokens.textTitle,
                        minimumSize: const Size(0, 48),
                        side: BorderSide(color: WrTokens.borderControl),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                      child: Text(
                        wrKeepCompounds(tr('Không phải', 'Not this')),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              WrParagraph(
                tr(
                  'App không tự gọi tên khi chưa hỏi bạn. Bạn có thể bỏ qua, '
                      'ghi nhận vẫn được giữ.',
                  'The app never labels a moment without asking you first. You '
                      'can skip this and your note is still kept.',
                ),
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: 12.5,
                  color: WrTokens.textMuted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        );
    }
  }
}
