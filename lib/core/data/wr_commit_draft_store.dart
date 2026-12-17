// Bước cuối Chiêm nghiệm sâu ("Mang theo") làm dở, lưu trên máy.
//
// Nút "Lưu nháp" (bản mẫu v568) giữ lượt chiêm nghiệm bằng cách cho nó ngủ
// (`pause`). Ở bước cuối, trước 17/12/2026, câu người dùng đang tự gõ hoặc thẻ
// đang chọn KHÔNG đi theo: mở lại là ô trống.
//
// Không ghi vào lượt chiêm nghiệm trên database: `tiny_action` là điều ĐÃ cam
// kết, còn ghi qua `recordPattern(commit)` sẽ đánh dấu bước "Mang theo" là đã
// xong trong lịch sử của lượt đó. Bản nháp chỉ là tiện lợi trên máy này.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thẻ đang chọn, hoặc câu đang tự viết. Chỉ một trong hai.
class WrCommitDraft {
  const WrCommitDraft.picked(String this.pickedId) : text = null;
  const WrCommitDraft.text(String this.text) : pickedId = null;

  final String? pickedId;
  final String? text;
}

class WrCommitDraftStore {
  const WrCommitDraftStore._();

  /// Khoá theo lượt chiêm nghiệm (mã Episode, đã riêng cho từng người).
  static String keyFor(String episodeId) => 'wr_commit_draft_v1_$episodeId';

  static Future<WrCommitDraft?> load(String episodeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(episodeId));
      if (raw == null || raw.isEmpty) return null;
      final m = jsonDecode(raw);
      if (m is! Map) return null;
      final text = m['text'];
      if (text is String && text.trim().isNotEmpty) {
        return WrCommitDraft.text(text);
      }
      final picked = m['picked'];
      if (picked is String && picked.isNotEmpty) {
        return WrCommitDraft.picked(picked);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Ghi đè bản nháp. Null thì xoá.
  static Future<void> save(String episodeId, WrCommitDraft? draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (draft == null) {
        await prefs.remove(keyFor(episodeId));
        return;
      }
      await prefs.setString(
        keyFor(episodeId),
        jsonEncode({
          if (draft.text != null) 'text': draft.text,
          if (draft.pickedId != null) 'picked': draft.pickedId,
        }),
      );
    } catch (_) {
      // Không lưu được trên máy thì lượt chiêm nghiệm vẫn được giữ như cũ.
    }
  }

  static Future<void> clear(String episodeId) => save(episodeId, null);
}
