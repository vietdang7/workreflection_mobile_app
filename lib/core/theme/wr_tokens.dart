import 'package:flutter/material.dart';

import 'wr_palette.dart';

/// Điểm truy cập tĩnh cho bảng màu hiện hành ([WrPalette.light] hoặc [WrPalette.dark]).
///
/// Lớp gốc của app (`WrApp`) đặt bảng màu qua [setBrightness] trước khi dựng
/// cây giao diện, nên các `TextStyle` và hàm thuần không có `BuildContext` vẫn
/// đọc đúng màu của chế độ đang dùng.
abstract final class WrTokens {
  static WrPalette _current = WrPalette.light;

  static WrPalette get current => _current;
  static Brightness get brightness => _current.brightness;
  static bool get isDark => _current.brightness == Brightness.dark;

  static void setPalette(WrPalette palette) {
    _current = palette;
  }

  static void setBrightness(Brightness brightness) {
    _current = brightness == Brightness.dark
        ? WrPalette.dark
        : WrPalette.light;
  }

  // 1. Nền và bề mặt
  static Color get bgApp => _current.bgApp;
  static Color get bgCard => _current.bgCard;
  static Color get bgSubtle => _current.bgSubtle;
  static Color get bgNav => _current.bgNav;

  // 2. Chữ, bốn cấp
  static Color get textTitle => _current.textTitle;
  static Color get textPrimary => _current.textPrimary;
  static Color get textSecondary => _current.textSecondary;
  static Color get textMuted => _current.textMuted;

  // 3. Màu nhấn có định nghĩa
  static Color get ctaBg => _current.ctaBg;
  static Color get ctaFg => _current.ctaFg;
  static Color get accentCoral => _current.accentCoral;
  static Color get accentCoralMotif => _current.accentCoralMotif;
  static Color get accentCoralSoft => _current.accentCoralSoft;
  static Color get accentAqua => _current.accentAqua;
  static Color get accentAquaText => _current.accentAquaText;
  static Color get accentAquaSoft => _current.accentAquaSoft;
  static Color get accentNavy => _current.accentNavy;
  static Color get accentNavySoft => _current.accentNavySoft;

  // 4. Đường kẻ, bóng đổ, phủ nền
  static Color get divider => _current.divider;
  static Color get borderControl => _current.borderControl;
  static List<BoxShadow> get shadowCard => _current.shadowCard;
  static List<BoxShadow> get shadowNav => _current.shadowNav;
  static Color get authGlass => _current.authGlass;
  static Color get authGlassSoft => _current.authGlassSoft;
  static Color get gridLn => _current.gridLn;
  static Color get benchBar => _current.benchBar;
  static LinearGradient get heroOverlay => _current.heroOverlay;
  static LinearGradient get heroOverlayC => _current.heroOverlayC;

  // 5. Vai trò bổ sung
  static Color get destructive => _current.destructive;
  static Color get success => _current.success;
  static Color get successBg => _current.successBg;
  static Color get amber => _current.amber;
  static Color get onDark => _current.onDark;
  static Color get sheetBarrier => _current.sheetBarrier;
  static Color get dialogBarrier => _current.dialogBarrier;
}
