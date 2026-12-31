// Trạng thái đồng ý gửi dữ liệu sang dịch vụ AI bên thứ ba và quyền đọc theo
// từng ghi nhận cho Người đồng hành.
//
// Guideline 5.1.1(i) / 5.1.2(i) — xem `lib/core/logic/wr_ai_disclosure.dart`.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/data/wr_ai_consent_repository.dart';
import '../../core/data/wr_episode_repository.dart';
import '../../core/models/wr_episode.dart';
import 'chat_providers.dart';
import 'wr_providers.dart';

/// Khoá lưu trạng thái đã xem thẻ thông báo quyền đọc lần đầu ở màn Trò chuyện.
const String kWrCompanionPermissionsNoticeSeenKey =
    'wr_companion_permissions_notice_seen';

/// Lựa chọn hiện tại của người dùng.
///
/// Không bao giờ ném: đọc hỏng thì trả [WrAiConsent.unknown], tức "chưa trả
/// lời". Nghiêng về phía CHƯA CHO PHÉP là hướng an toàn duy nhất ở đây — đoán
/// nhầm thành "đã cho phép" là gửi dữ liệu đi khi chưa được phép, đúng thứ
/// Apple từ chối bản trước.
final wrAiConsentProvider = FutureProvider<WrAiConsent>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return WrAiConsent.unknown;
  try {
    return await ref.watch(wrAiConsentRepositoryProvider).fetch();
  } catch (_) {
    return WrAiConsent.unknown;
  }
});

/// True khi được phép gọi các tính năng AI.
///
/// Trong lúc còn đang tải thì trả false. Người dùng thấy chậm một nhịp còn hơn
/// một lượt dữ liệu rời máy trước khi biết câu trả lời.
final wrAiConsentGrantedProvider = Provider<bool>((ref) {
  return ref.watch(wrAiConsentProvider).valueOrNull?.isGranted ?? false;
});

/// Toàn bộ ghi nhận của người dùng (không giới hạn 50) để quản lý quyền đọc
/// của Người đồng hành.
final wrAllEpisodesForPermissionsProvider =
    FutureProvider<List<ReflectionEpisode>>((ref) async {
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null) return const [];
      try {
        return await ref.watch(wrEpisodeRepositoryProvider).fetchEpisodes(userId);
      } catch (_) {
        return const [];
      }
    });

/// Số ghi nhận đang chia sẻ với Người đồng hành trên tổng số ghi nhận.
final wrAiSharedCountsProvider = Provider<({int shared, int total})>((ref) {
  final episodes =
      ref.watch(wrAllEpisodesForPermissionsProvider).valueOrNull ?? const [];
  final shared = episodes.where((e) => e.aiShared).length;
  return (shared: shared, total: episodes.length);
});

/// Lưu trạng thái người dùng đã xem hoặc bỏ qua thông báo lần đầu về quyền đọc
/// trên màn Trò chuyện (`WrAskScreen`).
class WrCompanionPermissionsNoticeSeenNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(kWrCompanionPermissionsNoticeSeenKey) ?? false;
    } catch (_) {
      return true;
    }
  }

  Future<void> markSeen() async {
    state = const AsyncData(true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kWrCompanionPermissionsNoticeSeenKey, true);
    } catch (_) {
      // Đã cập nhật state trong bộ nhớ để thông báo không hiện lại trong phiên.
    }
  }
}

final wrCompanionPermissionsNoticeSeenProvider =
    AsyncNotifierProvider<WrCompanionPermissionsNoticeSeenNotifier, bool>(
      WrCompanionPermissionsNoticeSeenNotifier.new,
    );

/// Ghi nhận lựa chọn của người dùng.
class WrAiConsentController {
  WrAiConsentController(this._ref);

  final Ref _ref;

  WrAiConsentRepository get _repo => _ref.read(wrAiConsentRepositoryProvider);

  /// Người dùng bấm đồng ý. Trả false khi ghi hỏng — KHÔNG được coi như đã
  /// đồng ý, vì lần mở app sau đọc lại vẫn là chưa.
  Future<bool> grant() async {
    try {
      await _repo.grant();
    } catch (_) {
      return false;
    }
    _invalidateAiSurfaces();
    return true;
  }

  /// Người dùng rút lại.
  Future<bool> revoke() async {
    try {
      await _repo.revoke();
    } catch (_) {
      return false;
    }
    _invalidateAiSurfaces();
    return true;
  }

  /// Bật/tắt quyền đọc của Người đồng hành cho một hoặc nhiều ghi nhận.
  ///
  /// Khi tắt chia sẻ, bắt đầu cuộc trò chuyện mới (nếu màn chat đang mở) để
  /// lịch sử hội thoại cũ không tiếp tục giữ ngữ cảnh đã thu hồi.
  Future<bool> setEpisodesShared(List<String> episodeIds, bool shared) async {
    final userId = _ref.read(currentUserIdProvider);
    if (userId == null) return false;
    if (episodeIds.isEmpty) return true;
    try {
      await _ref
          .read(wrEpisodeRepositoryProvider)
          .setEpisodesAiShared(
            userId: userId,
            episodeIds: episodeIds,
            shared: shared,
          );
    } catch (_) {
      return false;
    }
    _ref.invalidate(wrAllEpisodesForPermissionsProvider);
    _ref.invalidate(wrEpisodeHistoryProvider);
    if (!shared) {
      _resetChatConversation();
    }
    return true;
  }

  /// Thu hồi toàn bộ quyền đọc: tắt `ai_shared` trên mọi ghi nhận, rút lại
  /// đồng ý AI chung, làm mới các provider liên quan và bắt đầu cuộc chat mới.
  Future<bool> revokeAllPermissions() async {
    final userId = _ref.read(currentUserIdProvider);
    if (userId == null) return false;
    try {
      await _ref.read(wrEpisodeRepositoryProvider).revokeAllEpisodesAiShared(userId);
      await _repo.revoke();
    } catch (_) {
      return false;
    }
    _invalidateAiSurfaces();
    _ref.invalidate(wrAllEpisodesForPermissionsProvider);
    _ref.invalidate(wrEpisodeHistoryProvider);
    _resetChatConversation();
    return true;
  }

  void _resetChatConversation() {
    if (_ref.exists(wrChatControllerProvider)) {
      _ref.read(wrChatControllerProvider.notifier).startNew();
    }
  }

  /// Bắt các phần phụ thuộc AI đọc lại.
  ///
  /// Không chỉ `wrAiConsentProvider`: mục Diễn biến chạy tự động và đã trả
  /// "không có gì" trong lúc chưa được phép. Không dựng lại nó thì người vừa
  /// bấm đồng ý phải thoát ra vào lại mới thấy.
  void _invalidateAiSurfaces() {
    _ref.invalidate(wrAiConsentProvider);
    _ref.invalidate(wrNarrativeRefreshProvider);
    _ref.invalidate(wrExperienceAiReadingProvider);
  }
}

final wrAiConsentControllerProvider = Provider<WrAiConsentController>((ref) {
  return WrAiConsentController(ref);
});
