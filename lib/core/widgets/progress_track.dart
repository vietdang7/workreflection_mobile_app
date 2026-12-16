import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';

/// Thanh phần trăm (`.bar` trong `design-tokens.md` §5): cao 7, bo 6, nền `bgSubtle`.
class WrProgressTrack extends StatelessWidget {
  const WrProgressTrack({
    super.key,
    required this.value,
    required this.color,
    this.trackColor,
    this.height = 7,
  });

  final double value;
  final Color color;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final bg = trackColor ?? WrTokens.bgSubtle;
    final radius = BorderRadius.circular(6);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Stack(
          children: [
            Container(
              height: height,
              width: width,
              decoration: BoxDecoration(color: bg, borderRadius: radius),
            ),
            Container(
              height: height,
              width: width * clamped,
              decoration: BoxDecoration(color: color, borderRadius: radius),
            ),
          ],
        );
      },
    );
  }
}
