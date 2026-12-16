// Providers dùng chung cho nhóm màn Phát triển.
//
// Trước đây tất cả nằm private trong `wr_growth_screen.dart`. Sau khi tách
// "Thực hành khác", "Kỹ năng đã hình thành" và "Chặng đường phát triển" ra
// những màn riêng (một màn – một hành động), các màn này cần đọc chung nguồn.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/wr_content_repository.dart';
import '../../core/data/wr_intelligence_repository.dart';
import '../../core/l10n/wr_tr.dart';
import '../../core/data/wr_practice_options_loader.dart';
import '../../core/logic/wr_dominant_need.dart';
import '../../core/logic/wr_gap_matrix.dart';
import '../../core/logic/wr_practice_legacy_titles.dart';
import '../../core/logic/wr_practice_match.dart';
import '../../core/logic/wr_practice_v47.dart';
import '../../core/logic/wr_practice_theme_grant.dart';
import '../../core/logic/wr_repeated_situations.dart';
import '../../core/logic/wr_seniority.dart';
import '../../core/logic/wr_skill_formation.dart';
import '../../core/logic/wr_skill_jd_match.dart';
import '../../core/models/wr_content.dart';
import '../../core/models/wr_mood_content.dart' show PracticeStepNote;
import '../../core/models/wr_intelligence.dart';
import '../profile/profile_providers.dart';
import 'owned_skill_providers.dart';
import 'wr_providers.dart';

final practiceThemesProvider = FutureProvider<List<PracticeTheme>>((ref) async {
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchPracticeThemes();
});

/// Mọi bước thực hành của mọi chủ đề — nguồn để đọc lại TÊN một bước.
///
/// Khác [practiceStepsProvider] ở chỗ không cần biết chủ đề trước: mảnh ký ức
/// "điều mình ghi lại" chỉ lưu tên bước, không lưu `theme_id`.
final allPracticeStepsProvider = FutureProvider<List<PracticeStep>>((
  ref,
) async {
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchAllPracticeSteps();
});

/// Bảng tra: một tên chủ đề / tên bước viết ở BẤT KỲ ngôn ngữ nào → tên ấy
/// trong ngôn ngữ đang bật.
///
/// Sinh ra để chữa chỗ khách chỉ 11/09: bật tiếng Anh mà màn Hành trình vẫn
/// một nửa tiếng Việt. Gốc rễ là `wr_career_memory.reflection_text` — chuỗi
/// "‹tên chủ đề› · ‹tên bước›" được GHÉP SẴN lúc bấm xong bước, bằng ngôn ngữ
/// đang bật khi ấy, rồi đóng băng trong DB. Nhãn loại quanh nó đi qua `tr()`
/// nên dịch được; câu chữ bên trong thì không.
///
/// Cùng một bệnh với `draft_meaning` ở Episode, và chữa cùng một cách: dựng
/// lại lúc ĐỌC. Khoá cả `titleVi` lẫn `titleEn` vì bản ghi cũ có thể đã đóng
/// băng bằng một trong hai.
///
/// Không đụng vào DB: chữ NGƯỜI DÙNG tự viết vẫn giữ nguyên văn — họ viết
/// tiếng gì thì đọc lại đúng tiếng ấy, dịch máy lời của người ta là chuyện
/// khác hẳn.
final wrPracticeLabelMapProvider = Provider<Map<String, String>>((ref) {
  // Giá trị của map là tên theo ngôn ngữ LÚC DỰNG; không theo dõi ngôn ngữ thì
  // đổi tiếng xong map vẫn trả tiếng cũ tới khi danh sách chủ đề tải lại.
  wrWatchLocale(ref);
  final themes = ref.watch(practiceThemesProvider).valueOrNull ?? const [];
  final steps = ref.watch(allPracticeStepsProvider).valueOrNull ?? const [];

  final map = <String, String>{};
  void put(String? vi, String? en, String now) {
    for (final key in [vi, en]) {
      if (key == null) continue;
      final k = key.trim();
      if (k.isEmpty) continue;
      map[k] = now;
    }
  }

  for (final t in themes) {
    put(t.titleVi, t.titleEn, t.title);
  }
  for (final s in steps) {
    put(s.titleVi, s.titleEn, s.title);
    // Bản ghi trước 05/08 còn mang dấu gạch dài ("Nhận diện — …").
    for (final k in practiceLegacyTitleKeys(s.titleVi)) {
      put(k, null, s.title);
    }
  }
  // Tên bước cũ trước migration 4 bước, còn đóng băng trong Career Memory.
  for (final (vi, en) in kLegacyPracticeStepTitles) {
    for (final k in practiceLegacyTitleKeys(vi)) {
      put(k, en, tr(vi, en));
    }
  }
  // Hậu tố của mảnh "duy trì" (`logPracticeMaintained`).
  put('Duy trì', 'Upkeep', tr('Duy trì', 'Upkeep'));
  return map;
});

/// Ghi chú các bước thực hành của người dùng, theo `step_id`.
final practiceStepNotesProvider = FutureProvider<Map<String, PracticeStepNote>>(
  (ref) async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return const {};
    try {
      final notes = await ref
          .read(wrIntelligenceRepositoryProvider)
          .fetchPracticeStepNotes(userId);
      return {for (final n in notes) n.stepId: n};
    } catch (_) {
      return const {};
    }
  },
);

final practiceEnrollmentsProvider = FutureProvider<List<PracticeEnrollment>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchEnrollments(userId);
});

/// Cấp bậc của người dùng, suy từ `cc_profiles.position`.
///
/// Null khi chưa khai hoặc mã không nói lên cấp bậc nào — mọi chỗ dùng đều phải
/// giữ nguyên bản mặc định khi null (Phần B.3).
final wrSeniorityTierProvider = Provider<SeniorityTier?>((ref) {
  final cc = ref.watch(ccProfileProvider).valueOrNull;
  return seniorityFromPosition(cc?['position'] as String?);
});

/// Chuỗi bước của một chủ đề, đã cá nhân hoá bước Chuyển hoá theo cấp bậc.
///
/// Cá nhân hoá LÚC ĐỌC (§XIV Kiến trúc Dữ liệu): dữ liệu gốc trong DB không
/// đổi, người dùng đổi vị trí thì nội dung đổi theo ngay lần mở tới.
final practiceStepsProvider = FutureProvider.family<List<PracticeStep>, String>(
  (ref, themeId) async {
    final repo = ref.watch(wrIntelligenceRepositoryProvider);
    final steps = await repo.fetchPracticeSteps(themeId);
    return personalizePracticeSteps(
      themeId: themeId,
      steps: steps,
      tier: ref.watch(wrSeniorityTierProvider),
    );
  },
);

/// Một bước thực hành đang chờ người dùng — chủ đề nào, bước nào.
class PendingPracticeStep {
  const PendingPracticeStep({
    required this.theme,
    required this.step,
    this.completedCount = 0,
    this.totalSteps = 4,
    this.stepNumber = 0,
  });

  final PracticeTheme theme;
  final PracticeStep step;

  /// Số bước đã xong của chủ đề — "Bước ${completedCount + 1} / 4".
  final int completedCount;

  /// Tổng số bước của chủ đề (bốn bước làm quen).
  final int totalSteps;

  /// Vị trí (1-based) của [step] trong chủ đề — số hiện ở "Bước n / 4".
  /// Không suy từ [completedCount]: dữ liệu cũ có thể đã xong bước sau mà
  /// chưa xong bước trước, khi đó "đã xong + 1" lệch với câu của [step].
  /// 0 = không rõ, nơi dùng tự lùi về `completedCount + 1`.
  final int stepNumber;
}

/// Bước thực hành gần nhất còn dở — nguồn cho khối "Tiếp tục hôm nay" ở Home.
///
/// Xét TẤT CẢ chủ đề đang theo, không chỉ chủ đề đầu danh sách.
///
/// Bản trước chỉ soi đúng một ghi danh — cái đầu tiên — rồi bỏ cuộc nếu chủ đề
/// đó không còn bước nào mở được. Khách 2026-07-30 đang theo 3 chủ đề, hai chủ
/// đề đầu đã xong 2/3 bước và bước thứ ba của chúng là bước Premium, nên Home im
/// lặng dù chủ đề thứ ba mới 0/3 và bước đầu của nó mở thoải mái. Một chủ đề bí
/// không có nghĩa là cả ba đều bí.
///
/// Trong số các chủ đề còn bước mở được, chọn chủ đề ĐANG GẦN ĐÍCH NHẤT (nhiều
/// bước hoàn thành nhất). Hoà thì lấy chủ đề bắt đầu sớm hơn. "Tiếp tục" nên
/// nghĩa là tiếp tục việc dở dang nhất, không phải việc mới nhất.
///
/// Bỏ qua bước bị khoá là có chủ đích: mời người dùng "tiếp tục" một bước họ
/// không mở được là dẫn thẳng vào paywall từ màn Home, đúng chỗ khách muốn giữ
/// tối giản nhất.
final wrPendingPracticeStepProvider = FutureProvider<PendingPracticeStep?>((
  ref,
) async {
  final enrollments = await ref.watch(practiceEnrollmentsProvider.future);
  // Mockup Sprint 2 `resumeTheme()`: chỉ chủ đề ĐANG DỞ — đã xong ít nhất một
  // bước và còn bước chưa xong. Chủ đề mới ghi danh, chưa làm bước nào, không
  // phải "tiếp tục".
  final active = enrollments
      .where((e) => e.completedAt == null && e.completedSteps.isNotEmpty)
      .toList();
  if (active.isEmpty) return null;

  final themes = await ref.watch(practiceThemesProvider.future);
  final entitlement = await ref.watch(wrEntitlementProvider.future);
  final themeById = {for (final t in themes) t.themeId: t};

  // Gần đích nhất trước; hoà thì chủ đề bắt đầu sớm hơn. Ghi danh chưa có
  // `startedAt` xếp cuối — không có mốc thời gian thì không thể coi là sớm.
  active.sort((a, b) {
    final byProgress = b.completedSteps.length.compareTo(
      a.completedSteps.length,
    );
    if (byProgress != 0) return byProgress;
    final sa = a.startedAt;
    final sb = b.startedAt;
    if (sa == null && sb == null) return 0;
    if (sa == null) return 1;
    if (sb == null) return -1;
    return sa.compareTo(sb);
  });

  // Bản cũ đã retire (`pt-voice`) trùng TÊN với bản đang dùng (`pt-c2`): tab
  // Phát triển gộp hai thẻ cùng tên làm một và chỉ hiện bản mới, nên Home cũng
  // phải bỏ bản cũ, nếu không dòng "Tiếp tục" dẫn sang một chủ đề không có ở đó.
  final liveTitles = {
    for (final e in active)
      if (themeById[e.themeId] case final t? when !t.isRetired) t.title,
  };

  for (final enrollment in active) {
    final theme = themeById[enrollment.themeId];
    if (theme == null) continue;
    if (theme.isRetired && liveTitles.contains(theme.title)) continue;

    final steps = (await ref.watch(
      practiceStepsProvider(theme.themeId).future,
    )).toList()..sort((a, b) => a.stepOrder.compareTo(b.stepOrder));

    final next = steps
        .where(
          (s) =>
              !enrollment.completedSteps.contains(s.stepId) &&
              !(s.isPremium &&
                  !entitlement.canAccessPracticeStep(isPremiumStep: true)),
        )
        .firstOrNull;
    if (next != null) {
      return PendingPracticeStep(
        theme: theme,
        step: next,
        completedCount: steps
            .where((s) => enrollment.completedSteps.contains(s.stepId))
            .length,
        totalSteps: steps.length,
        stepNumber: steps.indexOf(next) + 1,
      );
    }
  }

  // Không có chủ đề nào đang dở: Home ẩn hẳn khối "Tiếp tục hôm nay".
  return null;
});

/// Nhu cầu chủ đạo của người dùng — nguồn NÀO MỚI HƠN thì nguồn đó thắng.
///
/// Hai hướng khách chốt 2026-07-31: tích luỹ hàng ngày, hoặc làm bộ 15 câu.
///
/// Bản trước luôn ưu tiên hành vi, self-check chỉ là dự phòng khi chưa nhìn lại
/// lần nào. Hệ quả: người đã nhìn lại vài lần rồi mới ngồi trả lời 15 câu thì
/// kết quả bộ đó không đổi được gì — họ vừa nói thẳng mình đang vướng ở đâu mà
/// phần mềm vẫn đọc theo hành vi cũ (khách chỉ ra 2026-08-04).
///
/// Giờ so mốc thời gian: bộ tự đánh giá làm sau lần nhìn lại gần nhất thì nó là
/// tiếng nói mới nhất và nó thắng; nhìn lại tiếp sau đó thì hành vi thắng lại.
final wrDominantNeedProvider = Provider<HumanNeed?>((ref) {
  final episodes = ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
  final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
  final history = ref.watch(wrSelfCheckHistoryProvider).valueOrNull ?? const [];

  final behaviour = dominantNeedFromBehaviour(
    recentSituationIds(episodes),
    situations,
  );
  final latest = history.isNotEmpty ? history.first : null;
  if (latest == null) return behaviour;

  final fromSelfCheck = dominantNeedFromSelfCheck(latest);
  if (behaviour == null) return fromSelfCheck;

  // Mốc của hành vi = lần nhìn lại gần nhất. Không tin thứ tự danh sách, tự lấy
  // mốc lớn nhất: Episode bỏ dở vẫn đếm nên thứ tự không phải lúc nào cũng theo
  // thời gian.
  DateTime? lastReflectionAt;
  for (final e in episodes) {
    final at = e.closedAt ?? e.updatedAt ?? e.openedAt;
    if (at == null) continue;
    if (lastReflectionAt == null || at.isAfter(lastReflectionAt)) {
      lastReflectionAt = at;
    }
  }

  // Không biết mốc hành vi thì nhường cho self-check: nó có mốc rõ ràng.
  if (lastReflectionAt == null) return fromSelfCheck;
  return latest.takenAt.isAfter(lastReflectionAt) ? fromSelfCheck : behaviour;
});

/// Chủ đề hệ thống đề xuất tiếp theo, kèm lý do — MỘT nguồn cho mọi màn.
///
/// null = chưa đủ dữ liệu để nói gì (chưa được hưởng chủ đề nào theo
/// [earnedPracticeThemes], chưa suy được nhu cầu chủ đạo), hoặc đã ghi danh hết
/// chủ đề trong thư viện.
/// Lúc đó màn hình phải nói thẳng là chưa có, KHÔNG được bày một danh sách chủ
/// đề trần ra cho người dùng tự chọn: chủ đề là thứ phần mềm chuẩn bị dựa trên
/// những gì họ đã nhìn lại, không phải một thực đơn (yêu cầu khách 2026-08-04).
final wrPracticeSuggestionProvider = Provider<PracticeSuggestion?>((ref) {
  final themes = ref.watch(practiceThemesProvider).valueOrNull ?? const [];
  final enrollments =
      ref.watch(practiceEnrollmentsProvider).valueOrNull ?? const [];
  final episodes = ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
  final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
  final history = ref.watch(wrSelfCheckHistoryProvider).valueOrNull ?? const [];

  final recent = recentSituationIds(episodes);
  final need = ref.watch(wrDominantNeedProvider);

  // Chủ đề đã ngưng đề xuất không nằm trong danh sách mời; đã ghi danh (kể cả
  // đã hoàn thành) cũng vậy — mời lại là mời làm lại việc đã làm.
  final enrolledIds = enrollments.map((e) => e.themeId).toSet();
  // Chủ đề người dùng tự khai đã có (chứng chỉ, khoá học, kỹ năng; Task D2)
  // phải lọc TRƯỚC `suggestPracticeTheme`: hàm đó không khớp được gì thì lùi về
  // `candidates.first`, nên lọc sau là vẫn có đường lọt.
  final owned = ref.watch(wrOwnedThemeIdsProvider);
  final candidates = themes
      .where(
        (t) =>
            !enrolledIds.contains(t.themeId) &&
            !owned.contains(t.themeId) &&
            !t.isRetired,
      )
      .toList();

  final earned = earnedPracticeThemes(
    reflectionCount: episodes.length,
    selfCheckCount: history.length,
  );
  if (earned < 1 || need == null || candidates.isEmpty) return null;

  return suggestPracticeTheme(
    candidates: candidates,
    recent: recent,
    situations: situations,
    need: need,
    jobPillars:
        ref.watch(wrSkillJdMatchProvider).valueOrNull?.matchedPillars ??
        const [],
  );
});

/// Career Memory events — nguồn để đếm số lần đã thực hành.
final practiceMemoryEventsProvider = FutureProvider<List<CareerMemoryEvent>>((
  ref,
) async {
  final repo = ref.watch(wrContentRepositoryProvider);
  try {
    return await repo.fetchMemoryEvents(limit: 200);
  } catch (_) {
    return const [];
  }
});

/// Ngưỡng số lần thực hành để một chủ đề thành kỹ năng.
///
/// Đi qua provider chứ không đọc thẳng hằng số ở màn hình: spec yêu cầu ngưỡng
/// phải chỉnh được. Hôm nay nguồn là build flag `WR_SKILL_THRESHOLD`; mai đổi
/// sang remote config thì chỉ sửa đúng chỗ này, và test vẫn override được.
final wrSkillThresholdProvider = Provider<int>((ref) => kSkillThreshold);

/// Trạng thái hình thành kỹ năng của mọi chủ đề đang theo.
///
/// Một nguồn duy nhất cho màn Kỹ năng, màn chủ đề và khoảnh khắc ăn mừng — ba
/// nơi này mà tự đếm riêng thì sẽ có ngày nói ba con số khác nhau.
final wrSkillFormationsProvider = Provider<List<SkillFormation>>((ref) {
  final themes = ref.watch(practiceThemesProvider).valueOrNull ?? const [];
  final enrollments =
      ref.watch(practiceEnrollmentsProvider).valueOrNull ?? const [];
  final events =
      ref.watch(practiceMemoryEventsProvider).valueOrNull ?? const [];
  return skillFormations(
    themes: themes,
    enrollments: enrollments,
    events: events,
    threshold: ref.watch(wrSkillThresholdProvider),
  );
});

/// Đối chiếu kỹ năng đã hình thành với mô tả công việc (Premium).
///
/// Null = chưa có mô tả vai trò, hoặc mô tả không đủ để nói gì chắc chắn.
/// Nguồn chữ là [wrJobContextTextProvider]: JD/CV đã được AI đọc nếu có, cộng
/// mô tả vai trò người dùng tự viết. Trước 2026-08-04 chỉ có `role_text`, vì
/// tài liệu tải lên chưa ai đọc.
final wrSkillJdMatchProvider = FutureProvider<SkillJdMatch?>((ref) async {
  final contextText = await ref.watch(wrJobContextTextProvider.future);
  final themes = await ref.watch(practiceThemesProvider.future);
  return matchSkillsToContext(
    contextText: contextText,
    formations: ref.watch(wrSkillFormationsProvider),
    allThemes: themes,
    tier: ref.watch(wrSeniorityTierProvider),
    ownedThemeIds: ref.watch(wrOwnedThemeIdsProvider),
  );
});

/// Danh sách "Đang duy trì" — một nguồn cho cả tab Phát triển lẫn màn Tâm thế
/// & duy trì (script `KEEPING`, nhưng dựng từ dữ liệu thật).
final wrKeepingThemesProvider = Provider<List<KeepingTheme>>((ref) {
  return buildKeepingThemes(
    themes: ref.watch(practiceThemesProvider).valueOrNull ?? const [],
    enrollments: ref.watch(practiceEnrollmentsProvider).valueOrNull ?? const [],
    events: ref.watch(practiceMemoryEventsProvider).valueOrNull ?? const [],
    now: DateTime.now(),
  );
});

/// Bộ phép thử ô 1 và ô 2 của khách (asset, không đổi trong lúc chạy).
final wrPracticeOptionsProvider = FutureProvider<WrPracticeOptions>(
  (ref) => loadWrPracticeOptions(),
);

/// Ma trận 4 ô của 10 tiểu cấu phần, đọc từ lịch sử nhìn lại và lần khảo sát
/// gần nhất (`rules/matrix.json`).
final wrGapMatrixProvider = Provider<List<GapReading>>((ref) {
  final episodes = ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
  final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
  final checks = ref.watch(wrSelfCheckHistoryProvider).valueOrNull ?? const [];
  return readGapMatrix(
    episodes: episodes,
    situations: situations,
    surveyAnswers: checks.isEmpty ? null : checks.first.answers,
    now: DateTime.now(),
    jdFlags: ref.watch(wrJdAnalysisProvider)?.dimFlags ?? const {},
  );
});
