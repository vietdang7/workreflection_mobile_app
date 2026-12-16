import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../widgets/wr_back_circle.dart';
import 'wr_palette.dart';
import 'wr_tokens.dart';

/// Build the app's [ColorScheme]. Pure function — no font loading.
ColorScheme wrColorScheme({Brightness brightness = Brightness.light}) {
  final palette = brightness == Brightness.dark
      ? WrPalette.dark
      : WrPalette.light;
  return ColorScheme.fromSeed(
    seedColor: palette.accentNavy,
    brightness: brightness,
    primary: palette.accentNavy,
    onPrimary: palette.onDark,
    secondary: palette.ctaBg,
    onSecondary: palette.ctaFg,
    tertiary: palette.accentAqua,
    surface: palette.bgCard,
    onSurface: palette.textPrimary,
    error: palette.destructive,
  );
}

/// Full app theme including Be Vietnam Pro font. Requires Flutter binding
/// (call after [WidgetsFlutterBinding.ensureInitialized]).
ThemeData wrTheme({
  bool isWatercolor = false,
  Brightness brightness = Brightness.light,
}) {
  final palette = brightness == Brightness.dark
      ? WrPalette.dark
      : WrPalette.light;
  final baseTextTheme = GoogleFonts.beVietnamProTextTheme(
    ThemeData(brightness: brightness).textTheme,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: wrColorScheme(brightness: brightness),
    scaffoldBackgroundColor: isWatercolor ? Colors.transparent : palette.bgApp,
    appBarTheme: AppBarTheme(
      backgroundColor: isWatercolor ? Colors.transparent : palette.bgApp,
      foregroundColor: palette.textTitle,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const WrNavCircle.back(),
      closeButtonIconBuilder: (_) => const WrNavCircle.close(),
    ),
    textTheme: baseTextTheme.apply(
      bodyColor: palette.textPrimary,
      displayColor: palette.textTitle,
    ),
  );
}

abstract final class WrTextStyles {
  static TextStyle get eyebrow => TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: WrTokens.textSecondary,
  );

  static TextStyle get hLarge => TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: WrTokens.textTitle,
  );

  static TextStyle get hMedium => TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: WrTokens.textPrimary,
  );

  static TextStyle get body => TextStyle(
    fontSize: 15,
    color: WrTokens.textPrimary,
    height: 1.55,
  );

  static TextStyle get insightQuote => TextStyle(
    fontFamily: 'Lora',
    fontSize: 17,
    fontStyle: FontStyle.italic,
    color: WrTokens.textTitle,
    height: 1.55,
  );

  static TextStyle get dateTitle => TextStyle(
    fontFamily: 'Lora',
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: WrTokens.textTitle,
  );

  static TextStyle get greeting => TextStyle(
    fontSize: 15,
    color: WrTokens.textSecondary,
  );
}
