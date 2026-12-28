// Providers cho Tầng 2 "Điều nhận ra" (miễn phí, sinh bằng luật + mẫu,
// KHÔNG bao giờ gọi AI).

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/wr_insight_log_store.dart';
import '../../core/data/wr_insight_templates_loader.dart';
import '../../core/logic/wr_gap_matrix.dart';
import '../../core/logic/wr_insight_rules.dart';
import '../../core/logic/wr_quick_capture.dart';
import '../../core/logic/wr_self_check_questions.dart';
import 'label_providers.dart';
import 'wr_providers.dart';

/// 22 mẫu câu từ `assets/spec/insight-templates.json`.
final wrInsightTemplatesProvider = FutureProvider<WrInsightTemplateSet>(
  (ref) => loadWrInsightTemplates(),
);

/// Lịch sử nhận định đã lưu của người dùng hiện tại.
final wrInsightLogProvider = FutureProvider<List<WrInsightLogEntry>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  return WrInsightLogStore.load(userId);
});

/// Trạng thái xác nhận (`yes` / `no`) của từng nhận định.
class WrInsightStatusesController extends StateNotifier<Map<String, String>> {
  WrInsightStatusesController(this._userId) : super(const {}) {
    if (_userId != null) {
      _load(_userId);
    }
  }

  final String? _userId;

  Future<void> _load(String userId) async {
    final loaded = await WrInsightLogStore.loadStatuses(userId);
    if (!mounted) return;
    state = {...loaded, ...state};
  }

  Future<void> setStatus(String insightId, String status) async {
    state = {...state, insightId: status};
    final userId = _userId;
    if (userId != null) {
      await WrInsightLogStore.saveStatus(userId, insightId, status);
    }
  }
}

final wrInsightStatusesProvider =
    StateNotifierProvider<WrInsightStatusesController, Map<String, String>>(
      (ref) => WrInsightStatusesController(ref.watch(currentUserIdProvider)),
    );

/// Kết quả chạy luồng 5 bước "Điều nhận ra" (đồng thời lưu lịch sử mới nếu có).
final wrInsightsProvider = FutureProvider<WrInsightGenerationResult>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  final templates = await ref.watch(wrInsightTemplatesProvider.future);
  final historyLog = await ref.watch(wrInsightLogProvider.future);
  final checks = ref.watch(wrSelfCheckHistoryProvider).valueOrNull ?? const [];
  final latestCheck = checks.isEmpty ? null : checks.first;
  final hasCompleteSurvey =
      latestCheck != null &&
      surveyIsComplete(latestCheck.answers) &&
      !isLegacySurvey(latestCheck.answers);
  final labelState = ref.watch(wrLabelStateProvider);
  final validEpisodes = ref.watch(wrValidNeedEpisodesProvider);
  final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
  final hasPending = ref.watch(wrHasPendingLabelQueueProvider);
  final now = DateTime.now();
  final matrix = readGapMatrix(
    episodes: validEpisodes,
    situations: situations,
    surveyAnswers: latestCheck?.answers,
    now: now,
    rejectedIds: labelState.rejectedIds,
  );

  final validCount = validEpisodes
      .where((e) => e.situationCode?.isNotEmpty ?? false)
      .length;
  final hasUnclassified =
      ref
          .watch(wrEpisodeHistoryProvider)
          .valueOrNull
          ?.any(
            (e) =>
                isQuickCapture(e) &&
                (e.situationCode?.isEmpty ?? true) &&
                !isLabelRejected(e, rejectedIds: labelState.rejectedIds),
          ) ??
      false;

  final result = generateWrInsights(
    matrix: matrix,
    templates: templates,
    hasCompleteSurvey: hasCompleteSurvey,
    surveyTakenAt: latestCheck?.takenAt,
    now: now,
    validEntriesCount: validCount,
    hasPendingLabelQueue: hasPending,
    hasUnclassifiedCheckin: hasUnclassified,
    historyLog: historyLog,
    validEpisodes: validEpisodes,
    situations: situations,
  );

  if (userId != null && result.newLogEntries.isNotEmpty) {
    await WrInsightLogStore.append(userId, result.newLogEntries);
  }
  return result;
});

/// Số lượng "Điều nhận ra" đang chờ người dùng xác nhận (badge trên Discover).
final wrPendingInsightsCountProvider = Provider<int>((ref) {
  final result = ref.watch(wrInsightsProvider).valueOrNull;
  if (result == null) return 0;
  final statuses = ref.watch(wrInsightStatusesProvider);
  return result.insights.where((i) => !statuses.containsKey(i.id)).length;
});
