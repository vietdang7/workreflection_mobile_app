// Lưu lịch sử "Điều nhận ra" trên thiết bị theo từng user
// (`insight-templates.json > _luu_lich_su`).
//
// Lưu: templateId, cell, dim, conditionBand, validEntriesCount, ruleVersion,
// generatedAt. Nhờ có lịch sử mới trả lời được "vì sao app nói vậy" và dùng
// lại nhận định cũ khi chưa đủ `kWrInsightRefreshMin` (3) ghi nhận mới.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../logic/wr_insight_rules.dart';

class WrInsightLogStore {
  const WrInsightLogStore._();

  static String keyFor(String userId) => 'wr_insight_log_v1_$userId';
  static String statusKeyFor(String userId) => 'wr_insight_status_v1_$userId';

  static Future<List<WrInsightLogEntry>> load(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(userId));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (WrInsightLogEntry.fromJson(item) case final entry?) entry,
      ];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> save(
    String userId,
    List<WrInsightLogEntry> entries,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        keyFor(userId),
        jsonEncode([for (final e in entries) e.toJson()]),
      );
    } catch (_) {
      // Bỏ qua lỗi lưu trữ cục bộ để không chặn màn hình.
    }
  }

  static Future<void> append(
    String userId,
    List<WrInsightLogEntry> newEntries,
  ) async {
    if (newEntries.isEmpty) return;
    final current = await load(userId);
    await save(userId, [...current, ...newEntries]);
  }

  /// Trạng thái xác nhận của người dùng cho từng insight id (`yes` / `no`).
  static Future<Map<String, String>> loadStatuses(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(statusKeyFor(userId));
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final e in decoded.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
      };
    } catch (_) {
      return const {};
    }
  }

  static Future<void> saveStatus(
    String userId,
    String insightId,
    String status,
  ) async {
    try {
      final current = Map<String, String>.from(await loadStatuses(userId));
      current[insightId] = status;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(statusKeyFor(userId), jsonEncode(current));
    } catch (_) {}
  }

  static Future<void> clear(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(keyFor(userId));
      await prefs.remove(statusKeyFor(userId));
    } catch (_) {}
  }
}
