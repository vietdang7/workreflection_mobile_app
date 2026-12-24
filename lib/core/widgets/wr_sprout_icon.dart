// Cây hai lá trong vòng tròn: icon của tab Phát triển, vẽ theo thanh dưới của
// mockup v574 (khung 24 đơn vị). Bộ icon có sẵn của Flutter không có hình này.

import 'package:flutter/material.dart';

/// Lấy màu và cỡ từ [IconTheme] như một [Icon] thường.
class WrSproutIcon extends StatelessWidget {
  const WrSproutIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(theme.size ?? 24),
      painter: _SproutPainter(theme.color ?? Colors.black),
    );
  }
}

class _SproutPainter extends CustomPainter {
  const _SproutPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Mockup vẽ vòng tròn bán kính 8,4; phóng lên 9 cho bằng icon la bàn ở tab
    // Hiểu mình.
    const grow = 9 / 8.4;
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 24 * grow)
      ..translate(-12, -12);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas
      ..drawCircle(const Offset(12, 12), 8.4, paint)
      ..drawPath(
        Path()
          // Mặt đất và thân cây.
          ..moveTo(9.1, 17.1)
          ..relativeLineTo(5.8, 0)
          ..moveTo(12, 17.1)
          ..relativeLineTo(0, -4.3)
          // Lá phải.
          ..moveTo(12, 12.8)
          ..relativeCubicTo(0, -2.1, 1.5, -3.6, 3.5, -3.7)
          ..relativeCubicTo(-0.1, 2.1, -1.6, 3.7, -3.5, 3.7)
          ..close()
          // Lá trái.
          ..moveTo(12, 14)
          ..relativeCubicTo(-1.7, 0, -3, -1.2, -3.1, -3)
          ..relativeCubicTo(1.7, 0.1, 3, 1.4, 3.1, 3)
          ..close(),
        paint,
      );
  }

  @override
  bool shouldRepaint(_SproutPainter old) => old.color != color;
}
