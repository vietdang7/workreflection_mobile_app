import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/theme/wr_palette.dart';
import 'package:workreflection_mobile/core/theme/wr_theme.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';

void main() {
  tearDown(() {
    WrTokens.setBrightness(Brightness.light);
  });

  group('WrPalette', () {
    test('light palette uses v568 tokens', () {
      expect(WrPalette.light.bgApp, const Color(0xFFFBF3EA));
      expect(WrPalette.light.bgCard, const Color(0xFFFFFDF9));
      expect(WrPalette.light.bgSubtle, const Color(0xFFDCE5EF));
      expect(WrPalette.light.textTitle, const Color(0xFF1B3563));
      expect(WrPalette.light.textPrimary, const Color(0xFF22305A));
      expect(WrPalette.light.textSecondary, const Color(0xFF4D5778));
      expect(WrPalette.light.textMuted, const Color(0xFF58617F));
      expect(WrPalette.light.ctaBg, const Color(0xFFEB8375));
      expect(WrPalette.light.ctaFg, const Color(0xFF3D1814));
      expect(WrPalette.light.accentAqua, const Color(0xFF85CED1));
      expect(WrPalette.light.destructive, const Color(0xFFFF3B30));
    });

    test('dark palette uses v568 dark tokens', () {
      expect(WrPalette.dark.brightness, Brightness.dark);
      expect(WrPalette.dark.bgApp, const Color(0xFF1B2038));
      expect(WrPalette.dark.bgCard, const Color(0xFF252C4C));
      expect(WrPalette.dark.textTitle, const Color(0xFFFFF3E6));
      expect(WrPalette.dark.ctaBg, const Color(0xFFEB8375));
      expect(WrPalette.dark.ctaFg, const Color(0xFF3D1814));
    });
  });

  // wrColorScheme() is a pure function — no font loading — safe to test without
  // the Flutter binding or GoogleFonts config.
  group('wrColorScheme', () {
    test('light primary/secondary/tertiary/surface follow WrPalette.light', () {
      final scheme = wrColorScheme();
      expect(scheme.brightness, Brightness.light);
      expect(scheme.primary, WrPalette.light.accentNavy);
      expect(scheme.secondary, WrPalette.light.ctaBg);
      expect(scheme.tertiary, WrPalette.light.accentAqua);
      expect(scheme.surface, WrPalette.light.bgCard);
    });

    test('dark primary/secondary/tertiary/surface follow WrPalette.dark', () {
      final scheme = wrColorScheme(brightness: Brightness.dark);
      expect(scheme.brightness, Brightness.dark);
      expect(scheme.primary, WrPalette.dark.accentNavy);
      expect(scheme.secondary, WrPalette.dark.ctaBg);
      expect(scheme.tertiary, WrPalette.dark.accentAqua);
      expect(scheme.surface, WrPalette.dark.bgCard);
    });
  });

  group('wrTheme', () {
    testWidgets('scaffold background follows WrPalette light/dark', (
      tester,
    ) async {
      expect(wrTheme().scaffoldBackgroundColor, WrPalette.light.bgApp);
      expect(
        wrTheme(brightness: Brightness.dark).scaffoldBackgroundColor,
        WrPalette.dark.bgApp,
      );
      expect(
        wrTheme(isWatercolor: true).scaffoldBackgroundColor,
        Colors.transparent,
      );
    });
  });

  group('WrTextStyles', () {
    test('eyebrow is 13px weight 600 textSecondary', () {
      final style = WrTextStyles.eyebrow;
      expect(style.fontSize, 13);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, WrTokens.textSecondary);
    });

    test('hLarge is 22px weight 700 textTitle', () {
      final style = WrTextStyles.hLarge;
      expect(style.fontSize, 22);
      expect(style.fontWeight, FontWeight.w700);
      expect(style.color, WrTokens.textTitle);
    });

    test('hMedium is 16px weight 600 textPrimary', () {
      final style = WrTextStyles.hMedium;
      expect(style.fontSize, 16);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, WrTokens.textPrimary);
    });

    test('body is 15px height 1.55 textPrimary', () {
      final style = WrTextStyles.body;
      expect(style.fontSize, 15);
      expect(style.height, 1.55);
      expect(style.color, WrTokens.textPrimary);
    });

    test('insightQuote is 17px Lora italic textTitle height 1.55', () {
      final style = WrTextStyles.insightQuote;
      expect(style.fontFamily, 'Lora');
      expect(style.fontSize, 17);
      expect(style.fontStyle, FontStyle.italic);
      expect(style.color, WrTokens.textTitle);
      expect(style.height, 1.55);
    });

    test('dateTitle is 24px Lora weight 600 textTitle', () {
      final style = WrTextStyles.dateTitle;
      expect(style.fontFamily, 'Lora');
      expect(style.fontSize, 24);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, WrTokens.textTitle);
    });

    test('greeting is 15px textSecondary', () {
      final style = WrTextStyles.greeting;
      expect(style.fontSize, 15);
      expect(style.color, WrTokens.textSecondary);
    });
  });
}
