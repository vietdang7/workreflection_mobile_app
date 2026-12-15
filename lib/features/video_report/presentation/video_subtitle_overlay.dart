// Dải phụ đề nằm đè lên đáy khung video. Dùng chung cho video báo cáo và
// video hướng dẫn ở màn chào.

import 'package:flutter/material.dart';

import '../../../core/theme/wr_palette.dart';
import '../../../core/widgets/wr_paragraph.dart';

class VideoSubtitleOverlay extends StatelessWidget {
  const VideoSubtitleOverlay({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: WrPalette.dark.bgNav.withValues(alpha: 0.72),
      child: WrParagraph(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: WrPalette.dark.onDark,
          fontSize: 16.5,
          height: 1.3,
        ),
      ),
    );
  }
}
