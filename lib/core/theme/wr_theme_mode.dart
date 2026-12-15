import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kThemeModePrefKey = 'wr_app_theme_mode';

/// Đọc chế độ giao diện đã lưu từ [SharedPreferences]. Mặc định [ThemeMode.system].
Future<ThemeMode> readPersistedThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return parseWrThemeMode(prefs.getString(_kThemeModePrefKey));
  } catch (_) {
    return ThemeMode.system;
  }
}

ThemeMode parseWrThemeMode(String? value) => switch (value) {
  'light' => ThemeMode.light,
  'dark' => ThemeMode.dark,
  _ => ThemeMode.system,
};

/// Tính độ sáng hiệu lực từ lựa chọn người dùng và độ sáng của hệ thống.
Brightness resolveEffectiveBrightness(
  ThemeMode mode,
  Brightness platformBrightness,
) => switch (mode) {
  ThemeMode.light => Brightness.light,
  ThemeMode.dark => Brightness.dark,
  ThemeMode.system => platformBrightness,
};

/// Lưu lựa chọn Sáng / Tối / Theo máy bằng [SharedPreferences], mặc định Theo máy.
class WrThemeModeNotifier extends StateNotifier<ThemeMode> {
  WrThemeModeNotifier([super.initial = ThemeMode.system, bool load = true]) {
    if (load) {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final val = prefs.getString(_kThemeModePrefKey);
      if (val != null) {
        state = parseWrThemeMode(val);
      }
    } catch (_) {
      // Giữ mặc định ThemeMode.system nếu chưa đọc được bộ nhớ máy.
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeModePrefKey, mode.name);
    } catch (_) {
      // Best-effort: vẫn đổi ngay trong phiên hiện tại.
    }
  }
}

final appThemeModeProvider =
    StateNotifierProvider<WrThemeModeNotifier, ThemeMode>((ref) {
      return WrThemeModeNotifier();
    });
