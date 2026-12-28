// Một dòng ghi chú của lần nhìn lại (câu hỏi bước + đoạn người dùng viết).
// Tách ra dùng chung giữa màn chi tiết ghi nhận và các màn thực hành / đọc lại.

import 'package:flutter/material.dart';

import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/wr_paragraph.dart';

class WrEpisodeNoteRow extends StatelessWidget {
  const WrEpisodeNoteRow({
    super.key,
    required this.prompt,
    required this.note,
    this.padding = const EdgeInsets.only(bottom: 18),
  });

  final String prompt;
  final String note;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final trimmed = note.trim();
    if (trimmed.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(prompt),
            style: TextStyle(
              fontSize: 14,
              color: WrTokens.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          WrParagraph(
            trimmed,
            style: TextStyle(
              fontSize: 15.5,
              color: WrTokens.textPrimary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
