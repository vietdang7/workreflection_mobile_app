// Ghi chú tùy chọn khi đánh dấu xong một bước Thực hành (Hai Lớp v1.6 §VII).
//
// §VII: "việc chia sẻ là phần thưởng ghi nhận thêm, không phải điều kiện bắt
// buộc để hoàn thành." Nên tấm này có hai lối ra ngang hàng nhau — viết rồi
// lưu, hoặc bỏ qua chỉ đánh dấu xong — và bỏ qua KHÔNG sinh thêm gì cả.
//
// Vuốt xuống đóng tấm là huỷ hẳn: bước vẫn chưa xong. Ba kết quả khác nhau nên
// không gộp được vào một `String?`.

import 'package:flutter/material.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_voice_field.dart';

/// Kết quả người dùng chọn trên tấm ghi chú.
enum PracticeNoteAction {
  /// Lưu ghi chú và đánh dấu xong — sinh thêm một mục Career Memory.
  saveWithNote,

  /// Chỉ đánh dấu xong, không ghi gì thêm.
  skip,
}

class PracticeNoteResult {
  const PracticeNoteResult({required this.action, this.note});

  final PracticeNoteAction action;

  /// Chỉ có giá trị khi [action] là [PracticeNoteAction.saveWithNote].
  final String? note;
}

/// Mở tấm ghi chú cho [stepTitle]. Trả về null khi người dùng huỷ (vuốt xuống
/// hoặc bấm nền) — lúc đó bước KHÔNG được đánh dấu xong.
Future<PracticeNoteResult?> showPracticeNoteSheet(
  BuildContext context, {
  required String stepTitle,
}) {
  return showWrSheet<PracticeNoteResult>(
    context: context,
    label: tr('Bạn vừa hoàn thành', 'You have just finished'),
    closeLabel: tr('Đóng', 'Close'),
    builder: (_) => _PracticeNoteSheet(stepTitle: stepTitle),
  );
}

class _PracticeNoteSheet extends StatefulWidget {
  const _PracticeNoteSheet({required this.stepTitle});

  final String stepTitle;

  @override
  State<_PracticeNoteSheet> createState() => _PracticeNoteSheetState();
}

class _PracticeNoteSheetState extends State<_PracticeNoteSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final note = _controller.text.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          wrKeepCompounds(widget.stepTitle),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        WrParagraph(
          tr(
            'Có điều gì đáng nhớ khi bạn làm bước này không? '
                'Không viết cũng không sao.',
            'Anything worth remembering from this step? '
                'Not writing is fine too.',
          ),
          textAlign: TextAlign.start,
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),
        WrVoiceField(
          fieldKey: const Key('wr_practice_note_field'),
          controller: _controller,
          hintText: tr(
            'Điều mình nhận ra khi thử…',
            'What I noticed when I tried…',
          ),
          minLines: 3,
          maxLines: 5,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 18),
        FilledButton(
          key: const Key('wr_practice_note_save'),
          onPressed: note.isEmpty
              ? null
              : () => Navigator.of(context).pop(
                  PracticeNoteResult(
                    action: PracticeNoteAction.saveWithNote,
                    note: note,
                  ),
                ),
          style: FilledButton.styleFrom(
            backgroundColor: WrTokens.ctaBg,
            foregroundColor: WrTokens.ctaFg,
            disabledBackgroundColor: WrTokens.ctaBg.withValues(alpha: 0.4),
            disabledForegroundColor: WrTokens.ctaFg.withValues(alpha: 0.55),
            minimumSize: const Size(double.infinity, 48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: note.isEmpty
                    ? WrTokens.accentCoralMotif.withValues(alpha: 0.4)
                    : WrTokens.accentCoralMotif,
              ),
            ),
            elevation: 0,
          ),
          child: Text(
            wrKeepCompounds(tr('Lưu và hoàn thành', 'Save and finish')),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: GestureDetector(
            key: const Key('wr_practice_note_skip'),
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(
              const PracticeNoteResult(action: PracticeNoteAction.skip),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                wrKeepCompounds(
                  tr('Bỏ qua, chỉ đánh dấu xong', 'Skip, just mark it done'),
                ),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: WrTokens.textMuted,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
