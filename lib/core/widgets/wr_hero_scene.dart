import 'package:flutter/material.dart';

import '../l10n/wr_tr.dart';
import '../theme/wr_palette.dart';
import '../theme/wr_tokens.dart';

/// Bốn khung giờ của §5.
enum WrDayPeriod {
  morning,
  afternoon,
  evening,
  latenight;

  /// Khung giờ ứng với [hour] (0–23):
  /// 5h–11h sáng · 11h–18h chiều · 18h–22h tối · còn lại khuya.
  static WrDayPeriod fromHour(int hour) {
    if (hour >= 5 && hour < 11) return WrDayPeriod.morning;
    if (hour >= 11 && hour < 18) return WrDayPeriod.afternoon;
    if (hour >= 18 && hour < 22) return WrDayPeriod.evening;
    return WrDayPeriod.latenight;
  }
}

class _SceneTheme {
  const _SceneTheme({
    required this.background,
    required this.ink,
    required this.inkOpacity,
    required this.sun,
    required this.sunCenter,
    required this.sunRadius,
    this.sunGlow,
    this.stars = const [],
    this.lampGlow = false,
    this.hasLampShade = true,
    this.floorOpacity = 0.15,
  });

  final Color background;
  final Color ink;
  final double inkOpacity;
  final Color sun;
  final Offset sunCenter;
  final double sunRadius;
  final ({Offset a, Offset b, Offset c, double opacity})? sunGlow;
  final List<Offset> stars;
  final bool lampGlow;
  final bool hasLampShade;
  final double floorOpacity;
}

_SceneTheme _themeFor(WrDayPeriod period) {
  final dayBg = WrTokens.isDark ? WrTokens.bgSubtle : WrTokens.bgApp;
  final dayInk = WrTokens.textTitle;
  final nightBg = WrTokens.isDark ? WrTokens.bgCard : WrPalette.dark.bgCard;
  final deepNightBg = WrTokens.isDark ? WrTokens.bgNav : WrPalette.dark.bgApp;
  final nightInk = WrTokens.onDark;
  final sunCoral = WrTokens.ctaBg;

  return switch (period) {
    WrDayPeriod.morning => _SceneTheme(
      background: WrTokens.bgSubtle,
      ink: dayInk,
      inkOpacity: 1,
      sun: sunCoral,
      sunCenter: const Offset(145, 34),
      sunRadius: 9,
      sunGlow: (
        a: const Offset(145, 34),
        b: const Offset(60, 158),
        c: const Offset(250, 158),
        opacity: 0.06,
      ),
    ),
    WrDayPeriod.afternoon => _SceneTheme(
      background: dayBg,
      ink: dayInk,
      inkOpacity: 1,
      sun: sunCoral,
      sunCenter: const Offset(196, 32),
      sunRadius: 11,
      sunGlow: (
        a: const Offset(196, 32),
        b: const Offset(90, 158),
        c: const Offset(290, 158),
        opacity: 0.08,
      ),
    ),
    WrDayPeriod.evening => _SceneTheme(
      background: nightBg,
      ink: nightInk,
      inkOpacity: 1,
      sun: nightInk,
      sunCenter: const Offset(195, 32),
      sunRadius: 10,
      stars: const [Offset(140, 30), Offset(150, 52), Offset(133, 46)],
      lampGlow: true,
    ),
    WrDayPeriod.latenight => _SceneTheme(
      background: deepNightBg,
      ink: nightInk,
      inkOpacity: 0.55,
      sun: nightInk,
      sunCenter: const Offset(145, 34),
      sunRadius: 8,
      stars: const [Offset(200, 52), Offset(205, 30)],
      hasLampShade: false,
      floorOpacity: 0.12,
    ),
  };
}

/// Minh hoạ mở đầu Home. Tỉ lệ khung cố định 335:170.
class WrHeroScene extends StatelessWidget {
  const WrHeroScene({super.key, required this.period});

  final WrDayPeriod period;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 335 / 170,
        child: CustomPaint(
          key: Key('wr_hero_scene_${period.name}'),
          painter: _HeroScenePainter(
            _themeFor(period),
            glowColor: WrTokens.ctaBg,
          ),
          child: Semantics(
            label: tr(
              'Minh hoạ: một chỗ ngồi đang chờ bạn',
              'Illustration: a seat waiting for you',
            ),
            image: true,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _HeroScenePainter extends CustomPainter {
  const _HeroScenePainter(this.theme, {required this.glowColor});

  final _SceneTheme theme;
  final Color glowColor;

  static const double _w = 335;
  static const double _h = 170;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _w, size.height / _h);

    final ink = theme.ink.withValues(alpha: theme.inkOpacity);

    Paint fill(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.fill;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;

    canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), fill(theme.background));

    final windowInk = theme.ink.withValues(
      alpha: theme.inkOpacity * (theme.hasLampShade ? 1 : 0.9),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(127, 20, 90, 56),
        const Radius.circular(3),
      ),
      stroke(windowInk, 1.2),
    );
    canvas.drawLine(
      const Offset(172, 20),
      const Offset(172, 76),
      stroke(windowInk, 0.8),
    );
    canvas.drawLine(
      const Offset(127, 48),
      const Offset(217, 48),
      stroke(windowInk, 0.8),
    );

    canvas.drawCircle(
      theme.sunCenter,
      theme.sunRadius,
      fill(theme.sun.withValues(alpha: theme.hasLampShade ? 1 : 0.6)),
    );
    for (final s in theme.stars) {
      canvas.drawCircle(
        s,
        theme.hasLampShade ? 1.4 : 1.2,
        fill(theme.sun.withValues(alpha: theme.hasLampShade ? 1 : 0.6)),
      );
    }
    final glow = theme.sunGlow;
    if (glow != null) {
      final path = Path()
        ..moveTo(glow.a.dx, glow.a.dy)
        ..lineTo(glow.b.dx, glow.b.dy)
        ..lineTo(glow.c.dx, glow.c.dy)
        ..close();
      canvas.drawPath(path, fill(glowColor.withValues(alpha: glow.opacity)));
    }
    if (theme.lampGlow) {
      canvas.drawCircle(
        const Offset(118, 140),
        30,
        fill(glowColor.withValues(alpha: 0.16)),
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(100, 126, 44, 9),
        const Radius.circular(4),
      ),
      fill(ink),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(108, 78, 28, 52),
        const Radius.circular(6),
      ),
      fill(ink),
    );
    canvas.drawLine(
      const Offset(106, 135),
      const Offset(106, 158),
      stroke(ink, 2.2),
    );
    canvas.drawLine(
      const Offset(138, 135),
      const Offset(138, 158),
      stroke(ink, 2.2),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(160, 104, 52, 8),
        const Radius.circular(2),
      ),
      fill(ink),
    );
    if (theme.hasLampShade) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(170, 92, 32, 8),
          const Radius.circular(2),
        ),
        fill(ink),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(176, 78, 20, 14),
          const Radius.circular(2),
        ),
        stroke(ink, 1.2),
      );
    }
    canvas.drawLine(
      const Offset(168, 112),
      const Offset(168, 158),
      stroke(ink, 2),
    );
    canvas.drawLine(
      const Offset(204, 112),
      const Offset(204, 158),
      stroke(ink, 2),
    );

    canvas.drawRect(
      const Rect.fromLTWH(60, 158, 210, 3),
      fill(theme.ink.withValues(alpha: theme.floorOpacity)),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeroScenePainter old) =>
      old.theme.background != theme.background ||
      old.theme.ink != theme.ink ||
      old.glowColor != glowColor;
}
