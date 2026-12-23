import 'package:flutter/material.dart';

/// Bảng màu theo vai trò của WorkReflection (bản mẫu v568, sáng và tối).
///
/// Giá trị đối chiếu trực tiếp với `docs/spec-13-12-2026/reference/design-tokens.md`.
@immutable
class WrPalette {
  const WrPalette({
    required this.brightness,
    required this.bgApp,
    required this.bgCard,
    required this.bgSubtle,
    required this.bgNav,
    required this.textTitle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.ctaBg,
    required this.ctaFg,
    required this.accentCoral,
    required this.accentCoralMotif,
    required this.accentCoralSoft,
    required this.accentAqua,
    required this.accentAquaText,
    required this.accentAquaSoft,
    required this.accentNavy,
    required this.accentNavySoft,
    required this.divider,
    required this.borderControl,
    required this.shadowCard,
    required this.shadowNav,
    required this.authGlass,
    required this.authGlassSoft,
    required this.gridLn,
    required this.benchBar,
    required this.heroOverlay,
    required this.heroOverlayC,
    required this.destructive,
    required this.success,
    required this.successBg,
    required this.amber,
    required this.onDark,
    required this.sheetBarrier,
    required this.dialogBarrier,
  });

  final Brightness brightness;

  // 1. Nền và bề mặt
  final Color bgApp;
  final Color bgCard;
  final Color bgSubtle;
  final Color bgNav;

  // 2. Chữ, bốn cấp
  final Color textTitle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  // 3. Màu nhấn có định nghĩa
  final Color ctaBg;
  final Color ctaFg;
  final Color accentCoral;
  final Color accentCoralMotif;
  final Color accentCoralSoft;
  final Color accentAqua;
  final Color accentAquaText;
  final Color accentAquaSoft;
  final Color accentNavy;
  final Color accentNavySoft;

  // 4. Đường kẻ, bóng đổ, phủ nền
  final Color divider;
  final Color borderControl;
  final List<BoxShadow> shadowCard;
  final List<BoxShadow> shadowNav;
  final Color authGlass;
  final Color authGlassSoft;
  final Color gridLn;
  final Color benchBar;
  final LinearGradient heroOverlay;
  final LinearGradient heroOverlayC;

  // 5. Vai trò bổ sung của app
  final Color destructive;
  final Color success;
  final Color successBg;
  final Color amber;
  final Color onDark;
  final Color sheetBarrier;
  final Color dialogBarrier;

  static const WrPalette light = WrPalette(
    brightness: Brightness.light,
    bgApp: Color(0xFFFBF3EA),
    bgCard: Color(0xFFFFFDF9),
    bgSubtle: Color(0xFFDCE5EF),
    bgNav: Color(0xFFFFFDF9),
    textTitle: Color(0xFF1B3563),
    textPrimary: Color(0xFF22305A),
    textSecondary: Color(0xFF4D5778),
    textMuted: Color(0xFF58617F),
    ctaBg: Color(0xFFEB8375),
    ctaFg: Color(0xFF3D1814),
    accentCoral: Color(0xFFA84A3F),
    accentCoralMotif: Color(0xFFEB8375),
    accentCoralSoft: Color(0xFFFAE8E4),
    accentAqua: Color(0xFF85CED1),
    accentAquaText: Color(0xFF197076),
    accentAquaSoft: Color(0xFFE1F5F6),
    accentNavy: Color(0xFF1B3563),
    accentNavySoft: Color(0xFFEAEFF6),
    divider: Color.fromRGBO(27, 53, 99, 0.10),
    borderControl: Color.fromRGBO(27, 53, 99, 0.22),
    shadowCard: [
      BoxShadow(
        color: Color.fromRGBO(27, 53, 99, 0.045),
        blurRadius: 20,
        offset: Offset(0, 4),
      ),
    ],
    shadowNav: [
      BoxShadow(
        color: Color.fromRGBO(44, 51, 93, 0.08),
        blurRadius: 26,
        offset: Offset(0, -6),
      ),
    ],
    authGlass: Color.fromRGBO(255, 253, 248, 0.93),
    authGlassSoft: Color.fromRGBO(255, 253, 248, 0.84),
    gridLn: Color.fromRGBO(27, 54, 93, 0.05),
    benchBar: Color(0xFFA9B0C4),
    heroOverlay: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.fromRGBO(251, 243, 234, 0),
        Color.fromRGBO(251, 243, 234, 0.05),
        Color.fromRGBO(251, 243, 234, 0.46),
        Color.fromRGBO(251, 243, 234, 0.90),
        Color(0xFFFBF3EA),
      ],
      stops: [0.0, 0.32, 0.54, 0.68, 0.80],
    ),
    heroOverlayC: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.fromRGBO(251, 243, 234, 0),
        Color.fromRGBO(251, 243, 234, 0.04),
        Color.fromRGBO(251, 243, 234, 0.38),
        Color.fromRGBO(251, 243, 234, 0.90),
        Color(0xFFFBF3EA),
      ],
      stops: [0.0, 0.34, 0.58, 0.74, 0.86],
    ),
    destructive: Color(0xFFFF3B30),
    success: Color(0xFF2E7D32),
    successBg: Color(0xFFE6F4EA),
    amber: Color(0xFFD4A017),
    onDark: Color(0xFFFFF3E6),
    sheetBarrier: Color.fromRGBO(18, 20, 24, 0.45),
    dialogBarrier: Color.fromRGBO(18, 20, 24, 0.55),
  );

  static const WrPalette dark = WrPalette(
    brightness: Brightness.dark,
    bgApp: Color(0xFF1B2038),
    bgCard: Color(0xFF252C4C),
    bgSubtle: Color(0xFF313961),
    bgNav: Color(0xFF161A30),
    textTitle: Color(0xFFFFF3E6),
    textPrimary: Color(0xFFF3EFEA),
    textSecondary: Color(0xFFC3CBDA),
    textMuted: Color(0xFFA4AEC4),
    ctaBg: Color(0xFFEB8375),
    ctaFg: Color(0xFF3D1814),
    accentCoral: Color(0xFFF09386),
    accentCoralMotif: Color(0xFFEB8375),
    accentCoralSoft: Color.fromRGBO(235, 131, 117, 0.18),
    accentAqua: Color(0xFF85CED1),
    accentAquaText: Color(0xFF85CED1),
    accentAquaSoft: Color.fromRGBO(133, 206, 209, 0.18),
    accentNavy: Color(0xFF9DBBEE),
    accentNavySoft: Color.fromRGBO(157, 187, 238, 0.14),
    divider: Color.fromRGBO(243, 239, 234, 0.10),
    borderControl: Color.fromRGBO(243, 239, 234, 0.20),
    shadowCard: [
      BoxShadow(
        color: Color.fromRGBO(7, 9, 20, 0.42),
        blurRadius: 28,
        offset: Offset(0, 8),
      ),
    ],
    shadowNav: [
      BoxShadow(
        color: Color.fromRGBO(0, 0, 0, 0.45),
        blurRadius: 26,
        offset: Offset(0, -6),
      ),
    ],
    authGlass: Color.fromRGBO(32, 36, 66, 0.93),
    authGlassSoft: Color.fromRGBO(32, 36, 66, 0.86),
    gridLn: Color.fromRGBO(243, 239, 234, 0.045),
    benchBar: Color(0xFF5A6486),
    heroOverlay: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.fromRGBO(27, 32, 56, 0.04),
        Color.fromRGBO(27, 32, 56, 0.22),
        Color.fromRGBO(27, 32, 56, 0.76),
        Color.fromRGBO(27, 32, 56, 0.96),
        Color(0xFF1B2038),
      ],
      stops: [0.0, 0.26, 0.46, 0.60, 0.74],
    ),
    heroOverlayC: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.fromRGBO(27, 32, 56, 0.06),
        Color.fromRGBO(27, 32, 56, 0.20),
        Color.fromRGBO(27, 32, 56, 0.70),
        Color.fromRGBO(27, 32, 56, 0.96),
        Color(0xFF1B2038),
      ],
      stops: [0.0, 0.26, 0.48, 0.66, 0.80],
    ),
    destructive: Color(0xFFFF6961),
    success: Color(0xFF81C784),
    successBg: Color.fromRGBO(129, 199, 132, 0.18),
    amber: Color(0xFFF2C94C),
    onDark: Color(0xFFFFF3E6),
    sheetBarrier: Color.fromRGBO(18, 20, 24, 0.45),
    dialogBarrier: Color.fromRGBO(18, 20, 24, 0.55),
  );
}

/// Bảng màu theo cảm xúc (`RF_PAL`): [trời, mặt trời, núi xa, núi gần, chấm].
const Map<String, List<Color>> kWrMoodBandPalettes = {
  'happy': [
    Color(0xFFFFE3D4),
    Color(0xFFFBBFA6),
    Color(0xFFB9CCE2),
    Color(0xFFF6D3C3),
    Color(0xFFF08F76),
  ],
  'ok': [
    Color(0xFFE3F2EC),
    Color(0xFFBFE6DA),
    Color(0xFFB5CFDD),
    Color(0xFFD5EAE2),
    Color(0xFF4FB59B),
  ],
  'stress': [
    Color(0xFFE4E9F0),
    Color(0xFFC9D3E3),
    Color(0xFF9FB1C9),
    Color(0xFFC3CFDF),
    Color(0xFF6F86AD),
  ],
  'tired': [
    Color(0xFFE9E6F3),
    Color(0xFFD8D0EC),
    Color(0xFFA9B4D6),
    Color(0xFFCEC9E6),
    Color(0xFF8C84C4),
  ],
  'foggy': [
    Color(0xFFEEF0F3),
    Color(0xFFD9DFE6),
    Color(0xFFBCC7D4),
    Color(0xFFDCE2E9),
    Color(0xFF8FA0B3),
  ],
  'outofsync': [
    Color(0xFFF3E8E4),
    Color(0xFFF1C9BC),
    Color(0xFFA8B8CE),
    Color(0xFFE5D4D0),
    Color(0xFFD48E7E),
  ],
};

/// Bộ 3 màu vệt màu nước theo cảm xúc (`design-tokens.md` §3).
const Map<String, List<Color>> kWrWatercolorMoodBlobs = {
  'cang_thang': [
    Color.fromRGBO(255, 104, 89, 0.30),
    Color.fromRGBO(156, 126, 170, 0.20),
    Color.fromRGBO(214, 158, 76, 0.16),
  ],
  'can_pin': [
    Color.fromRGBO(88, 110, 160, 0.26),
    Color.fromRGBO(168, 154, 136, 0.22),
    Color.fromRGBO(21, 181, 176, 0.14),
  ],
  'chenh_venh': [
    Color.fromRGBO(120, 140, 185, 0.26),
    Color.fromRGBO(176, 142, 168, 0.20),
    Color.fromRGBO(21, 181, 176, 0.15),
  ],
  'on_ap': [
    Color.fromRGBO(21, 181, 176, 0.24),
    Color.fromRGBO(142, 176, 132, 0.22),
    Color.fromRGBO(214, 178, 106, 0.18),
  ],
  'lech_nhip': [
    Color.fromRGBO(224, 154, 68, 0.28),
    Color.fromRGBO(255, 104, 89, 0.20),
    Color.fromRGBO(21, 181, 176, 0.18),
  ],
  'hao_hung': [
    Color.fromRGBO(196, 109, 138, 0.26),
    Color.fromRGBO(226, 162, 86, 0.24),
    Color.fromRGBO(120, 150, 200, 0.16),
  ],
};
