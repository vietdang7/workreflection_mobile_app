// Providers và bộ lưu trạng thái hàng chờ / từ chối nhãn của Tầng 1.
//
// Repository remote chỉ vá `situation_code`, nên tập `rejectedIds`,
// `pendingIds` và ứng viên gần nhất được lưu bền vững trên máy theo từng user
// (cùng mẫu với `WrSelfCheckDraftStore`).

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/logic/wr_label_guess.dart';
import '../../core/logic/wr_quick_capture.dart';
import '../../core/models/wr_episode.dart';
import 'wr_providers.dart';

/// Trạng thái Tầng 1 trên máy của một người dùng.
class WrLabelState {
  const WrLabelState({
    this.rejectedIds = const {},
    this.pendingIds = const {},
    this.candidatesByEpisodeId = const {},
  });

  /// ID các ghi nhận người dùng đã bấm "Không phải điều nào ở trên".
  /// Vẫn giữ trong lịch sử, nhưng bị loại khỏi nhu cầu, Điểm lặp lại và
  /// hàng chờ xác nhận.
  final Set<String> rejectedIds;

  /// ID các ghi nhận rơi vào nhánh `kWrLabelQueueFrom..kWrLabelAutoSuggest`
  /// đang chờ xác nhận tình huống (chặn sinh Ô 3).
  final Set<String> pendingIds;

  /// Danh sách ứng viên gần nhất (tối đa 3) theo episodeId.
  final Map<String, List<WrLabelCandidate>> candidatesByEpisodeId;

  WrLabelState copyWith({
    Set<String>? rejectedIds,
    Set<String>? pendingIds,
    Map<String, List<WrLabelCandidate>>? candidatesByEpisodeId,
  }) => WrLabelState(
    rejectedIds: rejectedIds ?? this.rejectedIds,
    pendingIds: pendingIds ?? this.pendingIds,
    candidatesByEpisodeId: candidatesByEpisodeId ?? this.candidatesByEpisodeId,
  );

  Map<String, dynamic> toJson() => {
    'rejected': rejectedIds.toList(),
    'pending': pendingIds.toList(),
    'candidates': {
      for (final e in candidatesByEpisodeId.entries)
        e.key: [for (final c in e.value) c.toJson()],
    },
  };

  static WrLabelState fromJson(Map<String, dynamic> json) {
    final rawRejected = json['rejected'];
    final rawPending = json['pending'];
    final rawCandidates = json['candidates'];
    final candidates = <String, List<WrLabelCandidate>>{};
    if (rawCandidates is Map) {
      for (final entry in rawCandidates.entries) {
        final key = entry.key;
        final val = entry.value;
        if (key is! String || val is! List) continue;
        final list = <WrLabelCandidate>[
          for (final item in val)
            if (WrLabelCandidate.fromJson(item) case final c?) c,
        ];
        if (list.isNotEmpty) candidates[key] = list;
      }
    }
    return WrLabelState(
      rejectedIds: {
        if (rawRejected is List)
          for (final x in rawRejected)
            if (x is String && x.isNotEmpty) x,
      },
      pendingIds: {
        if (rawPending is List)
          for (final x in rawPending)
            if (x is String && x.isNotEmpty) x,
      },
      candidatesByEpisodeId: candidates,
    );
  }
}

class WrLabelStateStore {
  const WrLabelStateStore._();

  static String keyFor(String userId) => 'wr_label_state_v1_$userId';

  static Future<WrLabelState> load(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(userId));
      if (raw == null || raw.isEmpty) return const WrLabelState();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const WrLabelState();
      return WrLabelState.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return const WrLabelState();
    }
  }

  static Future<void> save(String userId, WrLabelState state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyFor(userId), jsonEncode(state.toJson()));
    } catch (_) {
      // Bỏ qua lỗi lưu trữ tạm thời trên thiết bị.
    }
  }
}

class WrLabelStateController extends StateNotifier<WrLabelState> {
  WrLabelStateController(this._userId) : super(const WrLabelState()) {
    if (_userId != null) {
      _load(_userId);
    }
  }

  final String? _userId;

  Future<void> _load(String userId) async {
    final loaded = await WrLabelStateStore.load(userId);
    if (!mounted) return;
    state = WrLabelState(
      rejectedIds: {...loaded.rejectedIds, ...state.rejectedIds},
      pendingIds: {...loaded.pendingIds, ...state.pendingIds},
      candidatesByEpisodeId: {
        ...loaded.candidatesByEpisodeId,
        ...state.candidatesByEpisodeId,
      },
    );
  }

  Future<void> _persist() async {
    final userId = _userId;
    if (userId != null) {
      await WrLabelStateStore.save(userId, state);
    }
  }

  Future<void> markPending(
    String episodeId, {
    List<WrLabelCandidate> candidates = const [],
  }) async {
    state = state.copyWith(
      rejectedIds: {...state.rejectedIds}..remove(episodeId),
      pendingIds: {...state.pendingIds, episodeId},
      candidatesByEpisodeId: {
        ...state.candidatesByEpisodeId,
        if (candidates.isNotEmpty) episodeId: candidates,
      },
    );
    await _persist();
  }

  Future<void> markConfirmed(String episodeId) async {
    state = state.copyWith(
      rejectedIds: {...state.rejectedIds}..remove(episodeId),
      pendingIds: {...state.pendingIds}..remove(episodeId),
    );
    await _persist();
  }

  Future<void> markRejected(
    String episodeId, {
    List<WrLabelCandidate> candidates = const [],
  }) async {
    state = state.copyWith(
      rejectedIds: {...state.rejectedIds, episodeId},
      pendingIds: {...state.pendingIds}..remove(episodeId),
      candidatesByEpisodeId: {
        ...state.candidatesByEpisodeId,
        if (candidates.isNotEmpty) episodeId: candidates,
      },
    );
    await _persist();
  }

  Future<void> cacheCandidates(
    String episodeId,
    List<WrLabelCandidate> candidates,
  ) async {
    state = state.copyWith(
      candidatesByEpisodeId: {
        ...state.candidatesByEpisodeId,
        episodeId: candidates,
      },
    );
    await _persist();
  }
}

final wrLabelStateProvider =
    StateNotifierProvider<WrLabelStateController, WrLabelState>(
      (ref) => WrLabelStateController(ref.watch(currentUserIdProvider)),
    );

/// Chỉ mục TF-IDF dựng một lần trên catalog tình huống + câu chuyện hiện có.
final wrLabelIndexProvider = Provider<WrLabelIndex>((ref) {
  final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
  final stories = ref.watch(wrStoriesProvider).valueOrNull ?? const [];
  return WrLabelIndex.fromCatalog(situations: situations, stories: stories);
});

/// Có ghi nhận nào đang chờ xác nhận nhãn hoặc check-in chưa phân loại không.
/// Đã loại trừ các ghi nhận bị từ chối nhãn.
final wrHasPendingLabelQueueProvider = Provider<bool>((ref) {
  final episodes = ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
  final labelState = ref.watch(wrLabelStateProvider);
  return hasPendingLabelQueue(
    episodes,
    rejectedIds: labelState.rejectedIds,
    pendingIds: labelState.pendingIds,
  );
});

/// Các ghi nhận hợp lệ để đếm nhu cầu và Điểm lặp lại (đã loại nhãn từ chối).
final wrValidNeedEpisodesProvider = Provider<List<ReflectionEpisode>>((ref) {
  final episodes = ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
  final rejected = ref.watch(wrLabelStateProvider).rejectedIds;
  return [
    for (final e in episodes)
      if (!isLabelRejected(e, rejectedIds: rejected)) e,
  ];
});
