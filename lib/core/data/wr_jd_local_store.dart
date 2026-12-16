// Lưu kết quả đọc JD trên máy (chỉ cờ, không lưu chữ của JD) bằng
// shared_preferences, theo từng người dùng. Không đụng Supabase.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../logic/wr_jd_reader.dart';

String _key(String userId) => 'wr_jd_local_reading_$userId';

class WrJdLocalStore {
  const WrJdLocalStore();

  Future<WrJdReading?> load(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(userId));
    if (raw == null) return null;
    try {
      return WrJdReading.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String userId, WrJdReading r) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(userId), jsonEncode(r.toJson()));
  }

  Future<void> clear(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(userId));
  }
}
