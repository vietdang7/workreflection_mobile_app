import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/wr_palette.dart';
import '../theme/wr_tokens.dart';

enum AppBackgroundMode {
  plain,
  watercolor,
}

const String _kBgPrefKey = 'wr_app_background_mode';

class AppBackgroundNotifier extends StateNotifier<AppBackgroundMode> {
  AppBackgroundNotifier() : super(AppBackgroundMode.watercolor) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getString(_kBgPrefKey);
    if (val == 'plain') {
      state = AppBackgroundMode.plain;
    } else {
      state = AppBackgroundMode.watercolor;
    }
  }

  Future<void> setMode(AppBackgroundMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBgPrefKey, mode.name);
  }
}

final appBackgroundModeProvider =
    StateNotifierProvider<AppBackgroundNotifier, AppBackgroundMode>((ref) {
      return AppBackgroundNotifier();
    });

/// Trạng thái cảm xúc hiện tại dùng để đổi 4 vệt màu nước nền app.
final wrAppMoodProvider = StateProvider<String?>((ref) => null);

/// Scope truyền trạng thái nền giấy vẽ xuống cây widget con.
class WrBackgroundScope extends InheritedWidget {
  const WrBackgroundScope({
    super.key,
    required this.isPaper,
    required super.child,
  });

  final bool isPaper;

  static bool of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<WrBackgroundScope>();
    return scope?.isPaper ?? false;
  }

  @override
  bool updateShouldNotify(WrBackgroundScope oldWidget) =>
      isPaper != oldWidget.isPaper;
}

/// Bộ 3 màu vệt màu nước theo cảm xúc (`design-tokens.md` §3).
List<Color> wrWatercolorBlobsForMood(String? mood) {
  final key = switch (mood) {
    'cang_thang' || 'stress' => 'cang_thang',
    'can_pin' || 'tired' => 'can_pin',
    'chenh_venh' || 'foggy' => 'chenh_venh',
    'on_ap' || 'ok' => 'on_ap',
    'lech_nhip' || 'outofsync' => 'lech_nhip',
    'hao_hung' || 'happy' => 'hao_hung',
    _ => null,
  };
  if (key != null) return kWrWatercolorMoodBlobs[key]!;
  return [
    WrTokens.accentCoralSoft,
    WrTokens.accentAquaSoft,
    WrTokens.accentCoralSoft,
  ];
}

/// Widget bọc nền ứng dụng: nền `bgApp` + đường kẻ ngang 98px (`gridLn`) +
/// 4 vệt màu nước khi chọn chế độ màu nước.
class WrAppBackground extends ConsumerWidget {
  const WrAppBackground({
    super.key,
    required this.child,
    this.mode,
    this.backgroundColor,
    this.mood,
  });

  final Widget child;
  final AppBackgroundMode? mode;
  final Color? backgroundColor;
  final String? mood;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppBackgroundMode effectiveMode = mode ?? AppBackgroundMode.watercolor;
    String? effectiveMood = mood;
    if (mode == null) {
      try {
        effectiveMode = ref.watch(appBackgroundModeProvider);
      } catch (_) {
        effectiveMode = AppBackgroundMode.watercolor;
      }
    }
    if (effectiveMood == null) {
      try {
        effectiveMood = ref.watch(wrAppMoodProvider);
      } catch (_) {
        effectiveMood = null;
      }
    }

    final isPaper = effectiveMode == AppBackgroundMode.watercolor;
    final bg = backgroundColor ?? WrTokens.bgApp;
    final blobs = wrWatercolorBlobsForMood(effectiveMood);

    return WrBackgroundScope(
      isPaper: isPaper,
      child: DecoratedBox(
        decoration: BoxDecoration(color: bg),
        child: CustomPaint(
          painter: _WrPaperBackgroundPainter(
            showWatercolor: isPaper && backgroundColor == null,
            wc1: blobs[0],
            wc2: blobs[1],
            wc3: blobs[2],
            gridColor: WrTokens.gridLn,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _WrPaperBackgroundPainter extends CustomPainter {
  const _WrPaperBackgroundPainter({
    required this.showWatercolor,
    required this.wc1,
    required this.wc2,
    required this.wc3,
    required this.gridColor,
  });

  final bool showWatercolor;
  final Color wc1;
  final Color wc2;
  final Color wc3;
  final Color gridColor;

  static const double _gridSpacing = 98.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (showWatercolor) {
      // 4 vệt màu nước theo đúng toạ độ ellipse trong `design-tokens.md` §3.
      _drawEllipseBlob(
        canvas,
        size,
        centerFrac: const Offset(0.10, 0.08),
        rxFrac: 0.85,
        ryFrac: 0.42,
        color: wc1,
        stopFade: 0.65,
      );
      _drawEllipseBlob(
        canvas,
        size,
        centerFrac: const Offset(0.92, 0.18),
        rxFrac: 0.75,
        ryFrac: 0.38,
        color: wc2,
        stopFade: 0.64,
      );
      _drawEllipseBlob(
        canvas,
        size,
        centerFrac: const Offset(0.15, 0.62),
        rxFrac: 0.70,
        ryFrac: 0.42,
        color: wc3,
        stopFade: 0.68,
      );
      _drawEllipseBlob(
        canvas,
        size,
        centerFrac: const Offset(0.88, 0.88),
        rxFrac: 0.80,
        ryFrac: 0.40,
        color: wc2,
        stopFade: 0.68,
      );
    }

    // Đường kẻ ngang vân giấy cách 98px (mockup `.papergrid`).
    final linePaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;
    for (double y = _gridSpacing - 1; y < size.height; y += _gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  void _drawEllipseBlob(
    Canvas canvas,
    Size size, {
    required Offset centerFrac,
    required double rxFrac,
    required double ryFrac,
    required Color color,
    required double stopFade,
  }) {
    final cx = size.width * centerFrac.dx;
    final cy = size.height * centerFrac.dy;
    final rx = size.width * rxFrac;
    final ry = size.height * ryFrac;
    if (rx <= 0 || ry <= 0) return;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(1.0, ry / rx);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        rx,
        [color, color.withValues(alpha: 0)],
        [0.0, stopFade],
      );
    canvas.drawCircle(Offset.zero, rx, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WrPaperBackgroundPainter old) =>
      old.showWatercolor != showWatercolor ||
      old.wc1 != wc1 ||
      old.wc2 != wc2 ||
      old.wc3 != wc3 ||
      old.gridColor != gridColor;
}
