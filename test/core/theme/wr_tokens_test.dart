import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/theme/wr_palette.dart';
import 'package:workreflection_mobile/core/theme/wr_theme_mode.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';

void main() {
  tearDown(() {
    WrTokens.setBrightness(Brightness.light);
  });

  group('WrPalette', () {
    test('WrPalette.light khop design-tokens.md va du vai tro bo sung', () {
      const p = WrPalette.light;
      expect(p.brightness, Brightness.light);
      expect(p.bgApp, const Color(0xFFFBF3EA));
      expect(p.bgCard, const Color(0xFFFFFDF9));
      expect(p.bgSubtle, const Color(0xFFDCE5EF));
      expect(p.bgNav, const Color(0xFFFFFDF9));
      expect(p.textTitle, const Color(0xFF1B3563));
      expect(p.textPrimary, const Color(0xFF22305A));
      expect(p.textSecondary, const Color(0xFF4D5778));
      expect(p.textMuted, const Color(0xFF58617F));
      expect(p.ctaBg, const Color(0xFFEB8375));
      expect(p.ctaFg, const Color(0xFF3D1814));
      expect(p.accentCoral, const Color(0xFFA84A3F));
      expect(p.accentCoralMotif, const Color(0xFFEB8375));
      expect(p.accentCoralSoft, const Color(0xFFFAE8E4));
      expect(p.accentAqua, const Color(0xFF85CED1));
      expect(p.accentAquaText, const Color(0xFF197076));
      expect(p.accentAquaSoft, const Color(0xFFE1F5F6));
      expect(p.accentNavy, const Color(0xFF1B3563));
      expect(p.accentNavySoft, const Color(0xFFEAEFF6));
      expect(p.divider, const Color.fromRGBO(27, 53, 99, 0.10));
      expect(p.borderControl, const Color.fromRGBO(27, 53, 99, 0.22));
      expect(p.shadowCard, isNotEmpty);
      expect(p.shadowNav, isNotEmpty);
      expect(p.authGlass, const Color.fromRGBO(255, 253, 248, 0.93));
      expect(p.authGlassSoft, const Color.fromRGBO(255, 253, 248, 0.84));
      expect(p.gridLn, const Color.fromRGBO(27, 54, 93, 0.05));
      expect(p.benchBar, const Color(0xFFA9B0C4));
      expect(p.heroOverlay.colors.last, const Color(0xFFFBF3EA));
      expect(p.heroOverlayC.colors.last, const Color(0xFFFBF3EA));
      expect(p.destructive, const Color(0xFFFF3B30));
      expect(p.success, const Color(0xFF2E7D32));
      expect(p.successBg, const Color(0xFFE6F4EA));
      expect(p.amber, const Color(0xFFD4A017));
      expect(p.onDark, const Color(0xFFFFF3E6));
    });

    test('WrPalette.dark khop design-tokens.md va giu ctaBg/ctaFg', () {
      const p = WrPalette.dark;
      expect(p.brightness, Brightness.dark);
      expect(p.bgApp, const Color(0xFF1B2038));
      expect(p.bgCard, const Color(0xFF252C4C));
      expect(p.bgSubtle, const Color(0xFF313961));
      expect(p.bgNav, const Color(0xFF161A30));
      expect(p.textTitle, const Color(0xFFFFF3E6));
      expect(p.textPrimary, const Color(0xFFF3EFEA));
      expect(p.textSecondary, const Color(0xFFC3CBDA));
      expect(p.textMuted, const Color(0xFFA4AEC4));
      expect(p.ctaBg, WrPalette.light.ctaBg);
      expect(p.ctaFg, WrPalette.light.ctaFg);
      expect(p.accentCoral, const Color(0xFFF09386));
      expect(p.accentCoralMotif, const Color(0xFFEB8375));
      expect(p.accentCoralSoft, const Color.fromRGBO(235, 131, 117, 0.18));
      expect(p.accentAqua, const Color(0xFF85CED1));
      expect(p.accentAquaText, const Color(0xFF85CED1));
      expect(p.accentAquaSoft, const Color.fromRGBO(133, 206, 209, 0.18));
      expect(p.accentNavy, const Color(0xFF9DBBEE));
      expect(p.accentNavySoft, const Color.fromRGBO(157, 187, 238, 0.14));
      expect(p.divider, const Color.fromRGBO(243, 239, 234, 0.10));
      expect(p.borderControl, const Color.fromRGBO(243, 239, 234, 0.20));
      expect(p.shadowCard, isNotEmpty);
      expect(p.shadowNav, isNotEmpty);
      expect(p.authGlass, const Color.fromRGBO(32, 36, 66, 0.93));
      expect(p.authGlassSoft, const Color.fromRGBO(32, 36, 66, 0.86));
      expect(p.gridLn, const Color.fromRGBO(243, 239, 234, 0.045));
      expect(p.benchBar, const Color(0xFF5A6486));
      expect(p.heroOverlay.colors.last, const Color(0xFF1B2038));
      expect(p.heroOverlayC.colors.last, const Color(0xFF1B2038));
      expect(p.destructive, const Color(0xFFFF6961));
      expect(p.success, const Color(0xFF81C784));
      expect(p.successBg, const Color.fromRGBO(129, 199, 132, 0.18));
      expect(p.amber, const Color(0xFFF2C94C));
      expect(p.onDark, const Color(0xFFFFF3E6));
    });
  });

  group('WrTokens', () {
    test('setBrightness doi ngay gia tri moi getter giua sang va toi', () {
      WrTokens.setBrightness(Brightness.light);
      expect(WrTokens.isDark, isFalse);
      expect(WrTokens.brightness, Brightness.light);
      expect(WrTokens.current, WrPalette.light);
      expect(WrTokens.bgApp, WrPalette.light.bgApp);
      expect(WrTokens.bgCard, WrPalette.light.bgCard);
      expect(WrTokens.bgSubtle, WrPalette.light.bgSubtle);
      expect(WrTokens.bgNav, WrPalette.light.bgNav);
      expect(WrTokens.textTitle, WrPalette.light.textTitle);
      expect(WrTokens.textPrimary, WrPalette.light.textPrimary);
      expect(WrTokens.textSecondary, WrPalette.light.textSecondary);
      expect(WrTokens.textMuted, WrPalette.light.textMuted);
      expect(WrTokens.ctaBg, WrPalette.light.ctaBg);
      expect(WrTokens.ctaFg, WrPalette.light.ctaFg);
      expect(WrTokens.accentCoral, WrPalette.light.accentCoral);
      expect(WrTokens.accentCoralMotif, WrPalette.light.accentCoralMotif);
      expect(WrTokens.accentCoralSoft, WrPalette.light.accentCoralSoft);
      expect(WrTokens.accentAqua, WrPalette.light.accentAqua);
      expect(WrTokens.accentAquaText, WrPalette.light.accentAquaText);
      expect(WrTokens.accentAquaSoft, WrPalette.light.accentAquaSoft);
      expect(WrTokens.accentNavy, WrPalette.light.accentNavy);
      expect(WrTokens.accentNavySoft, WrPalette.light.accentNavySoft);
      expect(WrTokens.divider, WrPalette.light.divider);
      expect(WrTokens.borderControl, WrPalette.light.borderControl);
      expect(WrTokens.shadowCard, WrPalette.light.shadowCard);
      expect(WrTokens.shadowNav, WrPalette.light.shadowNav);
      expect(WrTokens.authGlass, WrPalette.light.authGlass);
      expect(WrTokens.authGlassSoft, WrPalette.light.authGlassSoft);
      expect(WrTokens.gridLn, WrPalette.light.gridLn);
      expect(WrTokens.benchBar, WrPalette.light.benchBar);
      expect(WrTokens.heroOverlay, WrPalette.light.heroOverlay);
      expect(WrTokens.heroOverlayC, WrPalette.light.heroOverlayC);
      expect(WrTokens.destructive, WrPalette.light.destructive);
      expect(WrTokens.success, WrPalette.light.success);
      expect(WrTokens.successBg, WrPalette.light.successBg);
      expect(WrTokens.amber, WrPalette.light.amber);
      expect(WrTokens.onDark, WrPalette.light.onDark);

      WrTokens.setBrightness(Brightness.dark);
      expect(WrTokens.isDark, isTrue);
      expect(WrTokens.brightness, Brightness.dark);
      expect(WrTokens.current, WrPalette.dark);
      expect(WrTokens.bgApp, WrPalette.dark.bgApp);
      expect(WrTokens.bgCard, WrPalette.dark.bgCard);
      expect(WrTokens.bgSubtle, WrPalette.dark.bgSubtle);
      expect(WrTokens.bgNav, WrPalette.dark.bgNav);
      expect(WrTokens.textTitle, WrPalette.dark.textTitle);
      expect(WrTokens.textPrimary, WrPalette.dark.textPrimary);
      expect(WrTokens.textSecondary, WrPalette.dark.textSecondary);
      expect(WrTokens.textMuted, WrPalette.dark.textMuted);
      expect(WrTokens.accentCoral, WrPalette.dark.accentCoral);
      expect(WrTokens.accentCoralSoft, WrPalette.dark.accentCoralSoft);
      expect(WrTokens.accentAquaText, WrPalette.dark.accentAquaText);
      expect(WrTokens.accentAquaSoft, WrPalette.dark.accentAquaSoft);
      expect(WrTokens.accentNavy, WrPalette.dark.accentNavy);
      expect(WrTokens.accentNavySoft, WrPalette.dark.accentNavySoft);
      expect(WrTokens.divider, WrPalette.dark.divider);
      expect(WrTokens.borderControl, WrPalette.dark.borderControl);
      expect(WrTokens.shadowCard, WrPalette.dark.shadowCard);
      expect(WrTokens.shadowNav, WrPalette.dark.shadowNav);
      expect(WrTokens.authGlass, WrPalette.dark.authGlass);
      expect(WrTokens.authGlassSoft, WrPalette.dark.authGlassSoft);
      expect(WrTokens.gridLn, WrPalette.dark.gridLn);
      expect(WrTokens.benchBar, WrPalette.dark.benchBar);
      expect(WrTokens.heroOverlay, WrPalette.dark.heroOverlay);
      expect(WrTokens.heroOverlayC, WrPalette.dark.heroOverlayC);
      expect(WrTokens.destructive, WrPalette.dark.destructive);
      expect(WrTokens.success, WrPalette.dark.success);
      expect(WrTokens.successBg, WrPalette.dark.successBg);
      expect(WrTokens.amber, WrPalette.dark.amber);
      expect(WrTokens.onDark, WrPalette.dark.onDark);
    });
  });

  group('WrThemeModeNotifier & luu/doc SharedPreferences', () {
    test(
      'mac dinh ThemeMode.system va resolveEffectiveBrightness dung',
      () async {
        SharedPreferences.setMockInitialValues({});
        expect(await readPersistedThemeMode(), ThemeMode.system);
        expect(parseWrThemeMode(null), ThemeMode.system);
        expect(parseWrThemeMode('khong-hop-le'), ThemeMode.system);
        expect(parseWrThemeMode('light'), ThemeMode.light);
        expect(parseWrThemeMode('dark'), ThemeMode.dark);

        expect(
          resolveEffectiveBrightness(ThemeMode.light, Brightness.dark),
          Brightness.light,
        );
        expect(
          resolveEffectiveBrightness(ThemeMode.dark, Brightness.light),
          Brightness.dark,
        );
        expect(
          resolveEffectiveBrightness(ThemeMode.system, Brightness.light),
          Brightness.light,
        );
        expect(
          resolveEffectiveBrightness(ThemeMode.system, Brightness.dark),
          Brightness.dark,
        );
      },
    );

    test(
      'setMode cap nhat state ngay, luu va doc lai qua SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({});
        final container = ProviderContainer();
        addTearDown(container.dispose);

        expect(container.read(appThemeModeProvider), ThemeMode.system);

        await container
            .read(appThemeModeProvider.notifier)
            .setMode(ThemeMode.dark);
        expect(container.read(appThemeModeProvider), ThemeMode.dark);
        expect(await readPersistedThemeMode(), ThemeMode.dark);

        // Khoi tao container moi de xac minh doc lai tu SharedPreferences.
        final container2 = ProviderContainer();
        addTearDown(container2.dispose);
        container2.read(appThemeModeProvider);
        await Future<void>.delayed(Duration.zero);
        expect(container2.read(appThemeModeProvider), ThemeMode.dark);

        await container2
            .read(appThemeModeProvider.notifier)
            .setMode(ThemeMode.light);
        expect(container2.read(appThemeModeProvider), ThemeMode.light);
        expect(await readPersistedThemeMode(), ThemeMode.light);
      },
    );
  });
}
