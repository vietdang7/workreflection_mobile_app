// Bài khảo sát điều kiện làm dở, lưu trên máy.
//
// Nút "Lưu & đóng" (bản mẫu v568, `openSca`) hứa giữ lại câu đã trả lời: bản
// mẫu ghi từng câu ngay khi chọn và lần sau mở lại thấy "Bạn đã trả lời n/20
// câu". Trước 17/12/2026 app chỉ giữ câu trả lời trong màn hình, nên bấm nút
// là mất hết.
//
// Chỉ lưu TRÊN MÁY, không ghi vào database: bài dở chưa phải một kết quả khảo
// sát, ghi lên `sca_self_check_responses` thì mọi phần đọc phía sau sẽ đọc một
// bài thiếu câu như bài đủ.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../logic/wr_self_check_questions.dart';

class WrSelfCheckDraftStore {
  const WrSelfCheckDraftStore._();

  /// Khoá theo từng tài khoản: hai người dùng chung một máy không thấy bài
  /// dở của nhau. Đổi bộ câu hỏi thì tăng `v1`.
  static String keyFor(String userId) => 'wr_self_check_draft_v1_$userId';

  /// Câu đã trả lời của bài dở, rỗng khi không có.
  ///
  /// Chỉ nhận câu thuộc bộ hiện hành và mức 1–5. Bản lưu hỏng hay của bộ câu
  /// cũ thì bỏ qua, coi như làm lại từ đầu: thà hỏi lại còn hơn nạp sai.
  static Future<Map<String, int>> load(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(userId));
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final valid = {for (final q in kSelfCheckQuestions) q.id};
      return {
        for (final e in decoded.entries)
          if (valid.contains(e.key) &&
              e.value is int &&
              (e.value as int) >= 1 &&
              (e.value as int) <= 5)
            e.key as String: e.value as int,
      };
    } catch (_) {
      return {};
    }
  }

  /// Ghi đè bài dở bằng [answers]. Rỗng thì xoá.
  static Future<void> save(String userId, Map<String, int> answers) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (answers.isEmpty) {
        await prefs.remove(keyFor(userId));
      } else {
        await prefs.setString(keyFor(userId), jsonEncode(answers));
      }
    } catch (_) {
      // Không lưu được trên máy thì bài vẫn làm tiếp được trong lượt này.
    }
  }

  /// Xoá bài dở, gọi khi bài đủ câu đã lưu lên máy chủ.
  static Future<void> clear(String userId) => save(userId, const {});
}
