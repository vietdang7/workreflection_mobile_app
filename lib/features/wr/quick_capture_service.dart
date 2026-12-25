// Lưu Ghi nhanh / Lưu lại khoảnh khắc. Xem `lib/core/logic/wr_quick_capture.dart`.
//
// Tách khỏi EpisodeFlowController (luồng nhìn lại 4 bước) có chủ đích: ghi
// nhanh không đi qua các bước phản tư và không được làm lệch state machine
// của luồng kia.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/wr_episode_repository.dart';
import '../../core/data/wr_intelligence_repository.dart';
import '../../core/logic/wr_quick_capture.dart';
import '../../core/models/wr_content.dart';
import '../../core/models/wr_episode.dart';
import 'wr_providers.dart';

class QuickCaptureService {
  QuickCaptureService(this._ref);

  final Ref _ref;

  /// Lưu ghi nhanh. [situation] null = "Để sau": lưu chưa gắn tình huống, vào
  /// hàng chờ trên Hôm nay.
  Future<ReflectionEpisode> save({
    required String text,
    required Iterable<QuickTag> tags,
    WrSituation? situation,
  }) async {
    final userId = _ref.read(currentUserIdProvider);
    if (userId == null) throw StateError('Chưa đăng nhập');
    final checkin = _ref.read(todayCheckinProvider).valueOrNull;
    final now = DateTime.now();
    final saved = await _ref
        .read(wrEpisodeRepositoryProvider)
        .saveQuickCapture(
          ReflectionEpisode(
            userId: userId,
            humanMoment: HumanMoment.arrival,
            state: ExperienceState.integrated,
            energy: checkin?.energy,
            situationCode: situation?.code,
            scaDimension: situation?.scaDimension,
            humanNeed: situation?.humanNeed,
            notes: quickCaptureNotes(text, tags),
            openedAt: now,
            closedAt: now,
          ),
        );
    if (situation != null) await _recordOccurrence(userId, situation);
    _refresh();
    return saved;
  }

  /// Gắn tình huống cho một ghi nhanh đang ở hàng chờ.
  Future<ReflectionEpisode> label(
    ReflectionEpisode episode,
    WrSituation situation,
  ) async {
    final saved = await _ref
        .read(wrEpisodeRepositoryProvider)
        .labelQuickCapture(episode: episode, situation: situation);
    await _recordOccurrence(episode.userId, situation);
    _refresh();
    return saved;
  }

  /// Đếm tình huống ở bảng đếm của tab Hiểu mình, như luồng nhìn lại 4 bước.
  /// Hỏng thì bỏ qua: ghi nhận đã lưu, Điểm lặp lại vẫn đếm từ ghi nhận.
  Future<void> _recordOccurrence(String userId, WrSituation s) async {
    try {
      await _ref
          .read(wrIntelligenceRepositoryProvider)
          .recordSituationOccurrence(
            userId: userId,
            situationCode: s.code,
            scaDimensionDb: s.scaDimension.dbValue,
          );
    } catch (_) {}
  }

  void _refresh() {
    _ref.invalidate(wrEpisodeHistoryProvider);
    _ref.invalidate(wrEpisodeByIdProvider);
    _ref.invalidate(wrPatternCountsProvider);
    _ref.invalidate(wrMemoryEventsProvider);
  }
}

final quickCaptureServiceProvider = Provider<QuickCaptureService>(
  (ref) => QuickCaptureService(ref),
);
