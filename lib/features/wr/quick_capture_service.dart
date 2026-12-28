// Lưu Ghi nhanh / Lưu lại khoảnh khắc và xử lý trạng thái nhãn Tầng 1.
// Xem `lib/core/logic/wr_quick_capture.dart` và `wr_label_guess.dart`.
//
// Tách khỏi EpisodeFlowController (luồng nhìn lại 4 bước) có chủ đích: ghi
// nhanh không đi qua các bước phản tư và không được làm lệch state machine
// của luồng kia.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/wr_episode_repository.dart';
import '../../core/data/wr_intelligence_repository.dart';
import '../../core/logic/wr_label_guess.dart';
import '../../core/logic/wr_quick_capture.dart';
import '../../core/models/wr_content.dart';
import '../../core/models/wr_episode.dart';
import 'label_providers.dart';
import 'wr_providers.dart';

class QuickCaptureService {
  QuickCaptureService(this._ref);

  final Ref _ref;

  /// Lưu ghi nhanh. [situation] null = lưu chưa gắn tình huống (vào hàng chờ
  /// khi [labelStatus] là [QuickLabelStatus.pending], đánh dấu đã từ chối khi
  /// [QuickLabelStatus.rejected], hoặc không làm phiền khi
  /// [QuickLabelStatus.unlabeled]).
  Future<ReflectionEpisode> save({
    required String text,
    required Iterable<QuickTag> tags,
    WrSituation? situation,
    QuickLabelStatus? labelStatus,
    List<WrLabelCandidate> candidates = const [],
  }) async {
    final userId = _ref.read(currentUserIdProvider);
    if (userId == null) throw StateError('Chưa đăng nhập');
    final checkin = _ref.read(todayCheckinProvider).valueOrNull;
    final now = DateTime.now();
    final top = candidates.firstOrNull;
    final resolvedStatus = situation != null
        ? QuickLabelStatus.confirmed
        : labelStatus;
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
            notes: quickCaptureNotes(
              text,
              tags,
              labelStatus: resolvedStatus,
              candidateSituationId: top?.situationId,
              confidence: top?.confidence,
            ),
            openedAt: now,
            closedAt: now,
          ),
        );
    final id = saved.id;
    if (id != null) {
      final labelCtrl = _ref.read(wrLabelStateProvider.notifier);
      if (situation != null) {
        await labelCtrl.markConfirmed(id);
      } else if (resolvedStatus == QuickLabelStatus.rejected) {
        await labelCtrl.markRejected(id, candidates: candidates);
      } else if (resolvedStatus == QuickLabelStatus.pending) {
        await labelCtrl.markPending(id, candidates: candidates);
      } else if (candidates.isNotEmpty) {
        await labelCtrl.cacheCandidates(id, candidates);
      }
    }
    if (situation != null) await _recordOccurrence(userId, situation);
    _refresh();
    return saved;
  }

  /// Gắn tình huống cho một ghi nhanh đang ở hàng chờ hoặc sửa nhãn từ sheet
  /// "Chưa đúng lắm".
  Future<ReflectionEpisode> label(
    ReflectionEpisode episode,
    WrSituation situation,
  ) async {
    final saved = await _ref
        .read(wrEpisodeRepositoryProvider)
        .labelQuickCapture(episode: episode, situation: situation);
    final id = saved.id ?? episode.id;
    if (id != null) {
      await _ref.read(wrLabelStateProvider.notifier).markConfirmed(id);
    }
    await _recordOccurrence(episode.userId, situation);
    _refresh();
    return saved;
  }

  /// Đánh dấu người dùng đã bấm "Không phải điều nào ở trên": vẫn giữ ghi
  /// nhận trong lịch sử, nhưng loại khỏi nhu cầu, Điểm lặp lại và hàng chờ.
  Future<void> rejectLabel(
    ReflectionEpisode episode, {
    List<WrLabelCandidate> candidates = const [],
  }) async {
    final id = episode.id;
    if (id == null) return;
    await _ref
        .read(wrLabelStateProvider.notifier)
        .markRejected(id, candidates: candidates);
    _refresh();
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
