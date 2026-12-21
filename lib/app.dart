import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/analytics/wr_analytics_providers.dart';
import 'core/data/seed_service.dart';
import 'core/l10n/wr_locale_scope.dart';
import 'core/l10n/wr_tr.dart';
import 'core/data/user_session_scope.dart';
import 'core/router/app_router.dart';
import 'core/theme/wr_text_scale.dart';
import 'core/theme/wr_theme.dart';
import 'core/theme/wr_theme_mode.dart';
import 'core/theme/wr_tokens.dart';
import 'core/widgets/wr_app_background.dart';
import 'core/widgets/wr_status_bar_strip.dart';
import 'features/profile/profile_providers.dart';
import 'features/wr/iap_providers.dart';
import 'l10n/app_localizations.dart';

/// Bọc cây widget của app: cỡ chữ, và ngôn ngữ đang bật.
Widget wrLocaleAwareBuilder(BuildContext context, Widget? child) {
  final scaled = wrTextScaleBuilder(context, child);
  return WrLocaleScope(localeCode: wrLocaleCode, child: scaled);
}

class WrApp extends ConsumerStatefulWidget {
  const WrApp({super.key});

  @override
  ConsumerState<WrApp> createState() => _WrAppState();
}

class _WrAppState extends ConsumerState<WrApp> {
  StreamSubscription<AuthState>? _authSub;

  /// Ai đang đăng nhập ở lần sự kiện trước. Dùng để tách "đổi tài khoản" khỏi
  /// "vẫn người đó, chỉ làm mới token" — trường hợp sau không cần xoá cache.
  String? _lastUserId;

  @override
  void initState() {
    super.initState();
    _lastUserId = Supabase.instance.client.auth.currentUser?.id;
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((
      data,
    ) async {
      final newUserId = data.session?.user.id;
      if (isUserSwitch(previous: _lastUserId, next: newUserId)) {
        _lastUserId = newUserId;
        resetUserScopedProviders(ref.invalidate);
      }

      ref.read(authChangeNotifierProvider).notify();

      if (data.event == AuthChangeEvent.signedIn) {
        try {
          await ref.read(seedServiceProvider).ensureSeeded();
        } catch (_) {
          // Seeding is best-effort; do not crash the app.
        }
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final localeCode = ref.watch(appLocaleProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final effectiveBrightness = resolveEffectiveBrightness(
      themeMode,
      platformBrightness,
    );

    // Đặt bảng màu đang dùng TRƯỚC khi dựng cây giao diện để mọi widget và
    // TextStyle đọc qua `WrTokens` đều nhận đúng bảng sáng/tối ở khung hình này.
    WrTokens.setBrightness(effectiveBrightness);

    ref.listen<String>(appLocaleProvider, (previous, next) {
      if (previous == next) return;
      wrSetLocale(next);
    });

    wrSetLocale(localeCode);

    ref.watch(wrIapControllerProvider);

    // Thống kê hành vi: nghe router, vòng đời app, luồng mua.
    // Người dùng tắt được ở màn Tài khoản. Xem lib/core/analytics/.
    ref.watch(wrAnalyticsTrackerProvider);

    final bgMode = ref.watch(appBackgroundModeProvider);
    final isWatercolor = bgMode == AppBackgroundMode.watercolor;

    return MaterialApp.router(
      title: 'WorkReflection',
      themeMode: themeMode,
      theme: wrTheme(
        isWatercolor: isWatercolor,
        brightness: Brightness.light,
      ),
      darkTheme: wrTheme(
        isWatercolor: isWatercolor,
        brightness: Brightness.dark,
      ),
      builder: (context, child) {
        final inner = wrLocaleAwareBuilder(context, child);
        return KeyedSubtree(
          key: ValueKey<Brightness>(effectiveBrightness),
          child: WrAppBackground(
            mode: bgMode,
            child: WrStatusBarStrip(
              isPaper: isWatercolor,
              routeChanges: router.routerDelegate,
              currentPath: () =>
                  router.routerDelegate.currentConfiguration.uri.path,
              child: inner,
            ),
          ),
        );
      },
      routerConfig: router,
      locale: Locale(localeCode),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
