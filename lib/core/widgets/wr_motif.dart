import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';

/// Kiểu hình trang trí góc thẻ (tương ứng `MOTIF` trong bản mẫu v568).
enum WrMotifKind {
  /// Ba cung tròn đồng tâm ở góc trên phải (ảnh 01, 28).
  arcs,

  /// Cung dày coral + vòng tròn ngoài navy ở góc dưới phải (ảnh 28, 42).
  ring,

  /// Cung dày navy + vòng tròn ngoài coral ở góc dưới phải.
  ringNavy,

  /// Vòng tròn đồng tâm có chấm ở giữa.
  rings,

  /// Hình vuông bo góc đồng tâm.
  squircle,

  /// Vòm chữ U soi gương.
  arches,

  /// Nửa hình tròn đặc xếp chồng.
  halfs,
}

/// Hình trang trí góc thẻ bằng `CustomPaint` (bản mẫu v568 `MOTIF`).
///
/// Đặt trực tiếp trong `Stack` của thẻ; widget tự neo đúng góc (`topRight`
/// cho [WrMotifKind.arcs], `bottomRight` cho các mẫu còn lại) và bỏ qua chạm.
class WrMotif extends StatelessWidget {
  const WrMotif({
    super.key,
    this.kind = WrMotifKind.arcs,
    this.small = false,
    this.opacity,
    this.positioned = true,
  });

  final WrMotifKind kind;
  final bool small;
  final double? opacity;

  /// Đặt `false` nếu muốn đặt thủ công ngoài `Stack`.
  final bool positioned;

  @override
  Widget build(BuildContext context) {
    final Size size;
    final double defaultOpacity;
    switch (kind) {
      case WrMotifKind.arcs:
        size = small ? const Size(84, 84) : const Size(120, 120);
        defaultOpacity = small ? 0.7 : 1.0;
      case WrMotifKind.ring:
      case WrMotifKind.ringNavy:
      case WrMotifKind.rings:
      case WrMotifKind.squircle:
      case WrMotifKind.halfs:
        size = small ? const Size(64, 64) : const Size(84, 84);
        defaultOpacity = 1.0;
      case WrMotifKind.arches:
        size = small ? const Size(76, 51) : const Size(92, 62);
        defaultOpacity = 0.5;
    }

    final effectiveOpacity = opacity ?? defaultOpacity;
    Widget painted = IgnorePointer(
      child: ExcludeSemantics(
        child: Opacity(
          opacity: effectiveOpacity,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: CustomPaint(
              painter: _WrMotifPainter(
                kind: kind,
                navy: WrTokens.accentNavy,
                coral: WrTokens.accentCoralMotif,
                subtleSlate: WrTokens.benchBar,
              ),
            ),
          ),
        ),
      ),
    );

    if (!positioned) return painted;
    if (kind == WrMotifKind.arcs) {
      return Positioned(top: 0, right: 0, child: painted);
    }
    if (kind == WrMotifKind.arches) {
      return Positioned(right: 12, bottom: 10, child: painted);
    }
    return Positioned(right: 0, bottom: 0, child: painted);
  }
}

class _WrMotifPainter extends CustomPainter {
  const _WrMotifPainter({
    required this.kind,
    required this.navy,
    required this.coral,
    required this.subtleSlate,
  });

  final WrMotifKind kind;
  final Color navy;
  final Color coral;
  final Color subtleSlate;

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  Paint _fill(Color c) => Paint()
    ..color = c
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    switch (kind) {
      case WrMotifKind.arcs:
        canvas.scale(size.width / 120, size.height / 120);
        canvas.drawCircle(const Offset(120, 0), 38, _stroke(navy, 1.4));
        canvas.drawCircle(const Offset(120, 0), 62, _stroke(coral, 1.8));
        canvas.drawCircle(const Offset(120, 0), 86, _stroke(navy, 1.2));
      case WrMotifKind.ring:
      case WrMotifKind.ringNavy:
        canvas.scale(size.width / 84, size.height / 84);
        final bandColor = kind == WrMotifKind.ring ? coral : navy;
        final lineColor = kind == WrMotifKind.ring ? navy : coral;
        final band = Path()
          ..moveTo(84, 24)
          ..arcToPoint(
            const Offset(24, 84),
            radius: const Radius.circular(60),
            clockwise: false,
          )
          ..lineTo(50, 84)
          ..arcToPoint(
            const Offset(84, 50),
            radius: const Radius.circular(34),
            clockwise: true,
          )
          ..close();
        canvas.drawPath(band, _fill(bandColor));
        canvas.drawCircle(const Offset(84, 84), 72, _stroke(lineColor, 1.2));
      case WrMotifKind.rings:
        canvas.scale(size.width / 84, size.height / 84);
        canvas.drawCircle(const Offset(52, 32), 30, _stroke(navy, 1.2));
        canvas.drawCircle(const Offset(52, 32), 18, _stroke(coral, 1.6));
        canvas.drawCircle(const Offset(52, 32), 6, _fill(navy));
      case WrMotifKind.squircle:
        canvas.scale(size.width / 84, size.height / 84);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(20, 12, 48, 48),
            const Radius.circular(15),
          ),
          _stroke(navy, 1.3),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(30, 22, 28, 28),
            const Radius.circular(9),
          ),
          _stroke(coral, 1.6),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(40, 32, 8, 8),
            const Radius.circular(2.5),
          ),
          _fill(navy),
        );
      case WrMotifKind.arches:
        canvas.scale(size.width / 108, size.height / 72);
        // Vòm trên hướng xuống
        final nOuter = Path()
          ..moveTo(26, 0)
          ..lineTo(26, 30)
          ..arcToPoint(
            const Offset(54, 30),
            radius: const Radius.circular(14),
            clockwise: false,
          )
          ..lineTo(54, 0);
        final nInner = Path()
          ..moveTo(36, 0)
          ..lineTo(36, 30)
          ..arcToPoint(
            const Offset(44, 30),
            radius: const Radius.circular(4),
            clockwise: false,
          )
          ..lineTo(44, 0);
        canvas.drawPath(nOuter, _stroke(navy, 1.6));
        canvas.drawPath(nInner, _stroke(navy, 1.6));
        // Vòm dưới hướng lên
        final cOuter = Path()
          ..moveTo(62, 72)
          ..lineTo(62, 42)
          ..arcToPoint(
            const Offset(90, 42),
            radius: const Radius.circular(14),
            clockwise: true,
          )
          ..lineTo(90, 72);
        final cInner = Path()
          ..moveTo(72, 72)
          ..lineTo(72, 42)
          ..arcToPoint(
            const Offset(80, 42),
            radius: const Radius.circular(4),
            clockwise: true,
          )
          ..lineTo(80, 72);
        canvas.drawPath(cOuter, _stroke(coral, 1.6));
        canvas.drawPath(cInner, _stroke(coral, 1.6));
      case WrMotifKind.halfs:
        canvas.scale(size.width / 84, size.height / 84);
        final topQuarter = Path()
          ..moveTo(84, 10)
          ..arcTo(
            const Rect.fromLTWH(46, 10, 76, 76),
            -math.pi / 2,
            -math.pi / 2,
            false,
          )
          ..lineTo(84, 48)
          ..close();
        final botQuarter = Path()
          ..moveTo(46, 48)
          ..arcTo(
            const Rect.fromLTWH(46, 10, 76, 76),
            math.pi,
            -math.pi / 2,
            false,
          )
          ..lineTo(84, 48)
          ..close();
        canvas.drawPath(topQuarter, _fill(coral));
        canvas.drawPath(botQuarter, _fill(subtleSlate));
        canvas.drawCircle(const Offset(30, 62), 16, _stroke(navy, 1.2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WrMotifPainter old) =>
      old.kind != kind ||
      old.navy != navy ||
      old.coral != coral ||
      old.subtleSlate != subtleSlate;
}
