// WorkReflection intelligence models — WR Two-Layer Architecture v1.2.
// Plain immutable classes + fromJson/toInsert, mirroring wr_content.dart style.
// No Flutter dependencies.

import 'package:workreflection_mobile/core/l10n/wr_tr.dart';
import 'package:workreflection_mobile/core/logic/wr_plain_text.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_jd_flag.dart';

// ---------------------------------------------------------------------------
// WrPlan enum
// ---------------------------------------------------------------------------

/// Subscription plan. dbValue matches wr_entitlements.plan check constraint.
enum WrPlan {
  free,
  premium;

  String get dbValue => switch (this) {
    WrPlan.free => 'free',
    WrPlan.premium => 'premium',
  };

  static WrPlan fromDb(String value) => switch (value) {
    'free' => WrPlan.free,
    'premium' => WrPlan.premium,
    _ => throw ArgumentError('Unknown WrPlan db value: $value'),
  };
}

// ---------------------------------------------------------------------------
// ReflectionStepType enum
// ---------------------------------------------------------------------------

/// 5 bước phản chiếu. dbValue matches wr_reflection_steps.step check constraint.
enum ReflectionStepType {
  notice,
  meaning,
  insight,
  choice,
  action;

  String get dbValue => switch (this) {
    ReflectionStepType.notice => 'notice',
    ReflectionStepType.meaning => 'meaning',
    ReflectionStepType.insight => 'insight',
    ReflectionStepType.choice => 'choice',
    ReflectionStepType.action => 'action',
  };

  static ReflectionStepType fromDb(String value) => switch (value) {
    'notice' => ReflectionStepType.notice,
    'meaning' => ReflectionStepType.meaning,
    'insight' => ReflectionStepType.insight,
    'choice' => ReflectionStepType.choice,
    'action' => ReflectionStepType.action,
    _ => throw ArgumentError('Unknown ReflectionStepType db value: $value'),
  };
}

// ---------------------------------------------------------------------------
// WrEntitlementRecord
// ---------------------------------------------------------------------------

/// Maps to public.wr_entitlements.
class WrEntitlementRecord {
  const WrEntitlementRecord({
    required this.userId,
    required this.plan,
    this.validUntil,
    this.source,
    this.updatedAt,
  });

  final String userId;
  final WrPlan plan;
  final DateTime? validUntil;
  final String? source;
  final DateTime? updatedAt;

  factory WrEntitlementRecord.fromJson(Map<String, dynamic> json) {
    return WrEntitlementRecord(
      userId: json['user_id'] as String,
      plan: WrPlan.fromDb(json['plan'] as String),
      validUntil: json['valid_until'] != null
          ? DateTime.parse(json['valid_until'] as String)
          : null,
      source: json['source'] as String?,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  bool get isActivePremium =>
      plan == WrPlan.premium &&
      (validUntil == null || validUntil!.isAfter(DateTime.now()));
}

// ---------------------------------------------------------------------------
// HumanNeedSnapshot
// ---------------------------------------------------------------------------

/// Maps to public.wr_human_need_snapshots.
class HumanNeedSnapshot {
  const HumanNeedSnapshot({
    required this.id,
    required this.userId,
    required this.snapshotDate,
    required this.roRang,
    required this.ketNoi,
    required this.thichNghi,
    required this.phatTrien,
    this.createdAt,
  });

  final String id;
  final String userId;
  final DateTime snapshotDate;
  final int roRang;
  final int ketNoi;
  final int thichNghi;
  final int phatTrien;
  final DateTime? createdAt;

  factory HumanNeedSnapshot.fromJson(Map<String, dynamic> json) {
    return HumanNeedSnapshot(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      snapshotDate: DateTime.parse(json['snapshot_date'] as String),
      roRang: json['ro_rang'] as int,
      ketNoi: json['ket_noi'] as int,
      thichNghi: json['thich_nghi'] as int,
      phatTrien: json['phat_trien'] as int,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// ReflectionStep
// ---------------------------------------------------------------------------

/// Maps to public.wr_reflection_steps.
class ReflectionStep {
  const ReflectionStep({
    required this.userId,
    required this.step,
    this.id,
    this.memoryEventId,
    this.content,
    this.createdAt,
  });

  final String? id;
  final String userId;
  final String? memoryEventId;
  final ReflectionStepType step;
  final String? content;
  final DateTime? createdAt;

  factory ReflectionStep.fromJson(Map<String, dynamic> json) {
    return ReflectionStep(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      memoryEventId: json['memory_event_id'] as String?,
      step: ReflectionStepType.fromDb(json['step'] as String),
      content: json['content'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Returns a map suitable for INSERT into public.wr_reflection_steps.
  /// Excludes server-generated fields: id, created_at.
  Map<String, dynamic> toInsert() => {
    'user_id': userId,
    if (memoryEventId != null) 'memory_event_id': memoryEventId,
    'step': step.dbValue,
    if (content != null) 'content': content,
  };
}

// ---------------------------------------------------------------------------
// WrInsight
// ---------------------------------------------------------------------------

/// Maps to public.wr_reflection_insights.
class WrInsight {
  const WrInsight({
    required this.userId,
    required this.content,
    this.id,
    this.source,
    this.scaDimension,
    this.humanNeed,
    this.createdAt,
  });

  final String? id;
  final String userId;
  final String? source;
  final ScaDimension? scaDimension;
  final HumanNeed? humanNeed;
  final String content;
  final DateTime? createdAt;

  factory WrInsight.fromJson(Map<String, dynamic> json) {
    final rawDim = json['sca_dimension'] as String?;
    final rawNeed = json['human_need'] as String?;
    return WrInsight(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      source: json['source'] as String?,
      scaDimension: ScaDimension.tryFromDb(rawDim),
      humanNeed: rawNeed != null ? HumanNeed.fromDb(rawNeed) : null,
      content: json['content'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Returns a map suitable for INSERT into public.wr_reflection_insights.
  /// Excludes server-generated fields: id, created_at.
  Map<String, dynamic> toInsert() => {
    'user_id': userId,
    if (source != null) 'source': source,
    if (scaDimension != null) 'sca_dimension': scaDimension!.dbValue,
    if (humanNeed != null) 'human_need': humanNeed!.dbValue,
    'content': content,
  };
}

// ---------------------------------------------------------------------------
// PatternCount
// ---------------------------------------------------------------------------

/// Maps to public.wr_pattern_counts.
class PatternCount {
  const PatternCount({
    required this.userId,
    required this.occurrenceCount,
    required this.lastSeenAt,
    this.id,
    this.situationCode,
    this.scaDimension,
  });

  final String? id;
  final String userId;
  final String? situationCode;
  final ScaDimension? scaDimension;
  final int occurrenceCount;
  final DateTime lastSeenAt;

  factory PatternCount.fromJson(Map<String, dynamic> json) {
    final rawDim = json['sca_dimension'] as String?;
    return PatternCount(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      situationCode: json['situation_code'] as String?,
      scaDimension: ScaDimension.tryFromDb(rawDim),
      occurrenceCount: json['occurrence_count'] as int,
      lastSeenAt: DateTime.parse(json['last_seen_at'] as String),
    );
  }
}

// ---------------------------------------------------------------------------
// PatternNarrative
// ---------------------------------------------------------------------------

/// Maps to public.wr_pattern_narratives.
class PatternNarrative {
  const PatternNarrative({
    required this.userId,
    required this.narrative,
    this.id,
    this.periodStart,
    this.periodEnd,
    this.createdAt,
    this.locale = 'vi',
  });

  final String? id;
  final String userId;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final String narrative;
  final DateTime? createdAt;

  /// Ngôn ngữ model đã viết đoạn này.
  ///
  /// Đây là chỗ DUY NHẤT trong app mà đổi ngôn ngữ không dịch được tại chỗ: chữ
  /// do AI viết, muốn có bản tiếng kia thì phải nhờ model viết lại, mất vài
  /// chục giây. Không có trường này thì màn Hành trình cứ hiện đoạn cũ — và
  /// người dùng thấy đúng thứ khách báo 10/09: chọn tiếng Anh thì ra tiếng
  /// Việt, chọn tiếng Việt thì ra tiếng Anh (bản vừa được viết lại lúc trước).
  ///
  /// Dòng ghi trước migration `narrative_locale` không có cột này — coi là tiếng
  /// Việt, cùng quy ước với `supabase/functions/wr-narrative/regeneration.ts`.
  final String locale;

  /// Đoạn này có đúng ngôn ngữ app đang chạy không.
  bool get matchesCurrentLocale => locale == wrLocaleCode;

  factory PatternNarrative.fromJson(Map<String, dynamic> json) {
    return PatternNarrative(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      locale: (json['locale'] as String?) ?? 'vi',
      periodStart: json['period_start'] != null
          ? DateTime.parse(json['period_start'] as String)
          : null,
      periodEnd: json['period_end'] != null
          ? DateTime.parse(json['period_end'] as String)
          : null,
      // Mục 17.1 — bài Diễn biến do model viết, màn Hành trình dựng bằng `Text`
      // thuần. Lột ở đây phủ luôn những bài đã sinh trước khi bật bộ lọc ở
      // Edge Function.
      narrative: stripMarkdown(json['narrative'] as String),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// WrNarrativeRefresh — kết quả một lần xin máy chủ kể lại diễn biến
// ---------------------------------------------------------------------------

/// Vì sao lần gọi `wr-narrative` này không sinh ra bản kể mới.
///
/// Ba trạng thái đầu là chuyện BÌNH THƯỜNG, không phải lỗi — Edge Function trả
/// chúng kèm mã 200. Gộp chúng vào một nhánh "hỏng" là quay lại đúng chỗ cũ:
/// thẻ chỉ còn một câu chung chung và không bao giờ đếm ngược được.
enum WrNarrativeStatus {
  /// Vừa sinh ra một bản kể mới.
  generated,

  /// Chưa đủ số lần nhìn lại để kể lần đầu.
  notEnoughData,

  /// Đã kể rồi và chưa có đủ lần mới để kể lại.
  upToDate,

  /// Gói miễn phí, mất mạng, model hỏng… — app im lặng, giữ nguyên màn hình.
  unavailable,
}

class WrNarrativeRefresh {
  const WrNarrativeRefresh({required this.status, this.needed});

  const WrNarrativeRefresh.unavailable()
    : status = WrNarrativeStatus.unavailable,
      needed = null;

  final WrNarrativeStatus status;

  /// Còn thiếu bao nhiêu lần nữa — nghĩa của nó đổi theo [status]: với
  /// [WrNarrativeStatus.notEnoughData] là số lần để kể LẦN ĐẦU, với
  /// [WrNarrativeStatus.upToDate] là số lần MỚI để kể lại. Null khi máy chủ
  /// không nói được con số.
  final int? needed;

  bool get generated => status == WrNarrativeStatus.generated;

  factory WrNarrativeRefresh.fromJson(Map<String, dynamic> json) {
    if (json['generated'] == true) {
      return const WrNarrativeRefresh(status: WrNarrativeStatus.generated);
    }
    final needed = json['needed'];
    return WrNarrativeRefresh(
      status: switch (json['reason']) {
        'not_enough_data' => WrNarrativeStatus.notEnoughData,
        'up_to_date' => WrNarrativeStatus.upToDate,
        _ => WrNarrativeStatus.unavailable,
      },
      needed: needed is int ? needed : null,
    );
  }
}

// ---------------------------------------------------------------------------
// GrowthJourneySnapshot
// ---------------------------------------------------------------------------

/// Maps to public.wr_growth_journey_snapshots.
class GrowthJourneySnapshot {
  const GrowthJourneySnapshot({
    required this.userId,
    required this.progress,
    this.id,
    this.periodLabel,
    this.direction,
    this.createdAt,
  });

  final String? id;
  final String userId;
  final String? periodLabel;
  final Map<String, dynamic> progress;
  final String? direction;
  final DateTime? createdAt;

  factory GrowthJourneySnapshot.fromJson(Map<String, dynamic> json) {
    return GrowthJourneySnapshot(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      periodLabel: json['period_label'] as String?,
      progress: json['progress'] as Map<String, dynamic>? ?? {},
      direction: json['direction'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// ScaSelfCheckResponse
// ---------------------------------------------------------------------------

/// Maps to public.wr_sca_self_check_responses.
class ScaSelfCheckResponse {
  const ScaSelfCheckResponse({
    required this.userId,
    required this.answers,
    required this.takenAt,
    this.id,
    this.structureScore,
    this.cultureScore,
    this.activityScore,
  });

  final String? id;
  final String userId;
  final Map<String, dynamic> answers;
  final double? structureScore;
  final double? cultureScore;
  final double? activityScore;
  final DateTime takenAt;

  factory ScaSelfCheckResponse.fromJson(Map<String, dynamic> json) {
    return ScaSelfCheckResponse(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      answers: json['answers'] as Map<String, dynamic>,
      structureScore: (json['structure_score'] as num?)?.toDouble(),
      cultureScore: (json['culture_score'] as num?)?.toDouble(),
      activityScore: (json['activity_score'] as num?)?.toDouble(),
      takenAt: DateTime.parse(json['taken_at'] as String),
    );
  }

  /// Returns a map suitable for INSERT into public.wr_sca_self_check_responses.
  /// Excludes server-generated fields: id, taken_at.
  Map<String, dynamic> toInsert() => {
    'user_id': userId,
    'answers': answers,
    if (structureScore != null) 'structure_score': structureScore,
    if (cultureScore != null) 'culture_score': cultureScore,
    if (activityScore != null) 'activity_score': activityScore,
  };
}

// ---------------------------------------------------------------------------
// PracticeTheme
// ---------------------------------------------------------------------------

/// Maps to public.wr_practice_themes.
class PracticeTheme {
  const PracticeTheme({
    required this.themeId,
    required String title,
    this.scaDimension,
    this.pillar,
    String? description,
    String? formedLine,
    this.titleEn,
    this.descriptionEn,
    this.formedLineEn,
    this.createdAt,
    this.retiredAt,
    this.source = PracticeThemeSource.library,
    this.ownerId,
    this.intake,
    this.mentorOptions = const [],
  }) : titleVi = title,
       descriptionVi = description,
       formedLineVi = formedLine;

  final String themeId;
  final ScaDimension? scaDimension;

  /// Trụ tuỳ chọn (`S` / `C` / `A`) khi chủ đề không có tiểu cấu phần cụ thể
  /// (ví dụ chủ đề người dùng tự thêm, `dim: null` theo spec 25/12/2026).
  /// Hiện chưa có cột `pillar` trên bảng `wr_practice_themes`, nên chỉ đọc từ
  /// JSON / truyền trong bộ nhớ, không ghi vào [toUserInsert].
  final String? pillar;

  final String titleVi;
  final String? titleEn;
  String get title => trDb(titleVi, titleEn);

  /// Mô tả mở đầu — hiện ngay dưới tên chủ đề, trước ba bước (bảng A.2).
  final String? descriptionVi;
  final String? descriptionEn;
  String? get description =>
      descriptionVi == null ? null : trDb(descriptionVi!, descriptionEn);

  /// Câu hiện ở màn ăn mừng khi chủ đề này chạm ngưỡng (bảng A.2).
  ///
  /// Viết ở thì hiện tại, ngắn, không lặp lại chữ "kỹ năng" hay "ngưỡng" — chỉ
  /// nói về điều đã đổi. Null thì màn ăn mừng dùng câu chung.
  final String? formedLineVi;
  final String? formedLineEn;
  String? get formedLine =>
      formedLineVi == null ? null : trDb(formedLineVi!, formedLineEn);

  final DateTime? createdAt;

  /// Khác null = chủ đề ngưng đề xuất cho người mới.
  ///
  /// Không xoá khỏi bảng vì người đã ghi danh vẫn phải đi tiếp được chuỗi bước
  /// của mình — xoá là làm hỏng `completedSteps` của họ. Chỉ những nơi CHÀO MỜI
  /// một chủ đề mới mới phải lọc: gợi ý ở màn Phát triển và danh sách "Chủ đề
  /// bạn có thể bắt đầu".
  final DateTime? retiredAt;

  bool get isRetired => retiredAt != null;

  /// Thư viện hay người dùng tự thêm (mockup v47, migration 20261006120000).
  final PracticeThemeSource source;

  /// Chủ nhân của chủ đề tự thêm. Null với chủ đề thư viện.
  final String? ownerId;

  /// Bốn câu của form "Bạn muốn tự thêm điều gì?". Null với chủ đề thư viện.
  final PracticeIntake? intake;

  /// Ba cách ở bước "Chọn một cách", mỗi cách có "Phù hợp" và "Đánh đổi".
  /// Rỗng thì màn chủ đề dùng bộ chung (`fallbackMentorOptions`).
  final List<PracticeMentorOption> mentorOptions;

  bool get isUserAdded => source == PracticeThemeSource.user;

  /// Dòng ghi cho bảng khi người dùng tự thêm chủ đề.
  Map<String, dynamic> toUserInsert() => {
    'theme_id': themeId,
    'title': titleVi,
    'source': source.dbValue,
    'owner_id': ownerId,
    // Chủ đề đọc ra từ ma trận mang tiểu cấu phần của nó (cột nhận S1…A4).
    if (scaDimension case final d? when d.isSca) 'sca_dimension': d.dbValue,
    if (intake != null) 'intake': intake!.toJson(),
    'mentor_options': [for (final o in mentorOptions) o.toJson()],
  };

  factory PracticeTheme.fromJson(Map<String, dynamic> json) {
    final rawDim = json['sca_dimension'] as String?;
    final rawIntake = json['intake'];
    final rawOptions = json['mentor_options'];
    return PracticeTheme(
      themeId: json['theme_id'] as String,
      title: json['title'] as String,
      titleEn: json['title_en'] as String?,
      scaDimension: rawDim != null ? ScaDimension.fromDb(rawDim) : null,
      pillar: json['pillar'] as String?,
      description: json['description'] as String?,
      descriptionEn: json['description_en'] as String?,
      formedLine: json['formed_line'] as String?,
      formedLineEn: json['formed_line_en'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      retiredAt: json['retired_at'] != null
          ? DateTime.parse(json['retired_at'] as String)
          : null,
      source: PracticeThemeSource.fromDb(json['source'] as String?),
      ownerId: json['owner_id'] as String?,
      intake: rawIntake is Map<String, dynamic>
          ? PracticeIntake.fromJson(rawIntake)
          : null,
      mentorOptions: rawOptions is List
          ? [
              for (final o in rawOptions)
                if (o is Map<String, dynamic>) PracticeMentorOption.fromJson(o),
            ]
          : const [],
    );
  }
}

/// `wr_practice_themes.source`.
enum PracticeThemeSource {
  library,
  user;

  String get dbValue => name;

  static PracticeThemeSource fromDb(String? v) =>
      v == 'user' ? PracticeThemeSource.user : PracticeThemeSource.library;
}

/// Bốn câu của form tự thêm chủ đề (mockup v47 `screenAddPracticeTheme`).
///
/// Tên chủ đề nằm ở `PracticeTheme.title`; ba câu còn lại ở đây. `tried` không
/// bắt buộc.
class PracticeIntake {
  const PracticeIntake({
    required this.situation,
    required this.goal,
    this.tried,
  });

  final String situation;
  final String goal;
  final String? tried;

  factory PracticeIntake.fromJson(Map<String, dynamic> json) => PracticeIntake(
    situation: (json['situation'] as String?) ?? '',
    goal: (json['goal'] as String?) ?? '',
    tried: json['tried'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'situation': situation,
    'goal': goal,
    if (tried != null && tried!.trim().isNotEmpty) 'tried': tried,
  };
}

/// Một cách ở bước "Chọn một cách" (mockup `.rf-mentor-card`).
class PracticeMentorOption {
  const PracticeMentorOption({
    required this.id,
    required String title,
    required String fit,
    required String tradeoff,
    this.titleEn,
    this.fitEn,
    this.tradeoffEn,
  }) : titleVi = title,
       fitVi = fit,
       tradeoffVi = tradeoff;

  final String id;
  final String titleVi;
  final String? titleEn;
  final String fitVi;
  final String? fitEn;
  final String tradeoffVi;
  final String? tradeoffEn;

  String get title => trDb(titleVi, titleEn);
  String get fit => trDb(fitVi, fitEn);
  String get tradeoff => trDb(tradeoffVi, tradeoffEn);

  factory PracticeMentorOption.fromJson(Map<String, dynamic> json) =>
      PracticeMentorOption(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        titleEn: json['title_en'] as String?,
        fit: json['fit'] as String? ?? '',
        fitEn: json['fit_en'] as String?,
        tradeoff: json['tradeoff'] as String? ?? '',
        tradeoffEn: json['tradeoff_en'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': titleVi,
    if (titleEn != null) 'title_en': titleEn,
    'fit': fitVi,
    if (fitEn != null) 'fit_en': fitEn,
    'tradeoff': tradeoffVi,
    if (tradeoffEn != null) 'tradeoff_en': tradeoffEn,
  };
}

// ---------------------------------------------------------------------------
// PracticeStep
// ---------------------------------------------------------------------------

/// Maps to public.wr_practice_steps.
class PracticeStep {
  const PracticeStep({
    required this.stepId,
    required this.themeId,
    required this.stepOrder,
    required String title,
    required this.isPremium,
    String? content,
    this.titleEn,
    this.contentEn,
    this.createdAt,
  }) : titleVi = title,
       contentVi = content;

  final String stepId;
  final String themeId;
  final int stepOrder;
  final bool isPremium;
  final DateTime? createdAt;

  final String titleVi;
  final String? titleEn;
  String get title => trDb(titleVi, titleEn);

  final String? contentVi;
  final String? contentEn;
  String? get content => contentVi == null ? null : trDb(contentVi!, contentEn);

  /// Dòng ghi cho bảng khi người dùng tự thêm chủ đề.
  Map<String, dynamic> toInsert() => {
    'step_id': stepId,
    'theme_id': themeId,
    'step_order': stepOrder,
    'title': titleVi,
    if (titleEn != null) 'title_en': titleEn,
    if (contentVi != null) 'content': contentVi,
    if (contentEn != null) 'content_en': contentEn,
    'is_premium': isPremium,
  };

  factory PracticeStep.fromJson(Map<String, dynamic> json) {
    return PracticeStep(
      stepId: json['step_id'] as String,
      themeId: json['theme_id'] as String,
      stepOrder: json['step_order'] as int,
      title: json['title'] as String,
      titleEn: json['title_en'] as String?,
      content: json['content'] as String?,
      contentEn: json['content_en'] as String?,
      isPremium: json['is_premium'] as bool,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// PracticeEnrollment
// ---------------------------------------------------------------------------

/// Maps to public.wr_practice_enrollments.
class PracticeEnrollment {
  const PracticeEnrollment({
    required this.userId,
    required this.themeId,
    this.id,
    this.startedAt,
    this.completedAt,
    this.completedSteps = const [],
    this.pendingChoice,
  });

  final String? id;
  final String userId;
  final String themeId;
  final DateTime? startedAt;
  final DateTime? completedAt;

  /// IDs of practice steps the user has marked done (e.g. ['pt-voice-1']).
  /// Maps to completed_steps text[] column added by migration 20260722000002.
  final List<String> completedSteps;

  /// Cách người dùng đã "Lưu cách tôi muốn thử" mà chưa thử (mockup v47).
  final String? pendingChoice;

  factory PracticeEnrollment.fromJson(Map<String, dynamic> json) {
    final raw = json['completed_steps'];
    final steps = raw is List ? raw.cast<String>() : <String>[];
    return PracticeEnrollment(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      themeId: json['theme_id'] as String,
      startedAt: json['started_at'] != null
          ? DateTime.parse(json['started_at'] as String)
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      completedSteps: steps,
      pendingChoice: json['pending_choice'] as String?,
    );
  }

  /// Returns a map suitable for INSERT into public.wr_practice_enrollments.
  /// Excludes server-generated fields: id, started_at (server default), completed_at.
  Map<String, dynamic> toInsert() => {'user_id': userId, 'theme_id': themeId};

  PracticeEnrollment copyWith({
    List<String>? completedSteps,
    String? Function()? pendingChoice,
  }) {
    return PracticeEnrollment(
      id: id,
      userId: userId,
      themeId: themeId,
      startedAt: startedAt,
      completedAt: completedAt,
      completedSteps: completedSteps ?? this.completedSteps,
      pendingChoice: pendingChoice != null
          ? pendingChoice()
          : this.pendingChoice,
    );
  }
}

// ---------------------------------------------------------------------------
// WrContextDocument
// ---------------------------------------------------------------------------

/// Trạng thái đọc tài liệu bằng AI (migration 20260804090000).
enum DocAnalysisStatus {
  /// Vừa tải lên, chưa gọi phân tích.
  pending,

  /// Edge Function đang đọc.
  processing,

  /// Đã có chữ và bản phân tích.
  ready,

  /// Đọc hỏng — xem [WrContextDocument.analysisError].
  failed;

  String get dbValue => name;

  static DocAnalysisStatus fromDb(String? value) => switch (value) {
    'processing' => DocAnalysisStatus.processing,
    'ready' => DocAnalysisStatus.ready,
    'failed' => DocAnalysisStatus.failed,
    // Cột mới có default 'pending', nhưng dòng cũ tạo trước migration có
    // thể về null. Coi như chưa phân tích, không ném lỗi giữa màn hình.
    _ => DocAnalysisStatus.pending,
  };
}

/// Bản phân tích tài liệu do `wr-doc-analyze` sinh ra.
///
/// Đọc từ cột jsonb `analysis`. Mọi trường đều có thể thiếu: model trả về gì
/// thì Edge Function đã chuẩn hoá một lần, nhưng dòng cũ trong database vẫn có
/// thể rỗng.
class WrDocAnalysis {
  const WrDocAnalysis({
    this.title,
    this.summary = '',
    this.responsibilities = const [],
    this.requirements = const [],
    this.skills = const [],
    this.keywords = const [],
    this.pillars = const {},
    this.dimFlags = const {},
  });

  final String? title;
  final String summary;
  final List<String> responsibilities;
  final List<String> requirements;
  final List<String> skills;
  final List<String> keywords;

  /// Trọng số ba trụ 'S' | 'C' | 'A', thang 0-5, theo mức tài liệu nhấn mạnh.
  final Map<String, int> pillars;

  /// Cờ JD theo tiểu cấu phần (spec 13/12). Rỗng với bản đọc cũ trước khi máy
  /// chủ trả cờ, và với CV hay tài liệu khác.
  final Map<ScaDimension, JdFlag> dimFlags;

  JdFlag flagOf(ScaDimension d) => dimFlags[d] ?? JdFlag.chuaDuDuLieu;

  /// Các mảng trong 7 mảng JD đang mang cờ [f], theo thứ tự S1 → A4.
  List<ScaDimension> dimsWith(JdFlag f) =>
      kJdScopeDims.where((d) => flagOf(d) == f).toList();

  /// True khi có ít nhất một mảng mang cờ "có" hoặc "không có" trong JD.
  bool get hasJdFlags =>
      kJdScopeDims.any((d) => flagOf(d) != JdFlag.chuaDuDuLieu);

  bool get isEmpty =>
      summary.isEmpty &&
      responsibilities.isEmpty &&
      requirements.isEmpty &&
      skills.isEmpty;

  static List<String> _list(dynamic raw) {
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (e != null && e.toString().trim().isNotEmpty)
          stripMarkdown(e.toString()).trim(),
    ];
  }

  factory WrDocAnalysis.fromJson(Map<String, dynamic> json) {
    final rawPillars = json['pillars'];
    // Mục 17.1 — lột Markdown ở CỬA VÀO của model, không rải ở từng widget.
    // Bản phân tích này do model viết; những hàng lưu trước hôm bật bộ lọc phía
    // Edge Function vẫn còn nguyên dấu sao trong database.
    return WrDocAnalysis(
      title: stripMarkdownOrNull(json['title'] as String?)?.trim(),
      // Không đọc `organization` dù dòng cũ còn: spec 13/12 xoá tên công ty.
      summary: stripMarkdownOrNull(json['summary'] as String?)?.trim() ?? '',
      responsibilities: _list(json['responsibilities']),
      requirements: _list(json['requirements']),
      skills: _list(json['skills']),
      keywords: _list(json['keywords']),
      pillars: rawPillars is Map
          ? {
              for (final e in rawPillars.entries)
                e.key.toString().toUpperCase():
                    int.tryParse(e.value.toString()) ?? 0,
            }
          : const {},
      dimFlags: parseJdFlags(json['dim_flags']),
    );
  }
}

/// Maps to public.wr_context_documents.
class WrContextDocument {
  const WrContextDocument({
    required this.userId,
    required this.filePath,
    this.id,
    this.docType,
    this.uploadedAt,
    this.analysisStatus = DocAnalysisStatus.pending,
    this.extractedText,
    this.analysis,
    this.analysisError,
    this.analyzedAt,
  });

  final String? id;
  final String userId;
  final String? docType;
  final String filePath;
  final DateTime? uploadedAt;

  final DocAnalysisStatus analysisStatus;

  /// Chữ đọc được từ tài liệu. Nguồn cho đối chiếu kỹ năng và cho trợ lý.
  final String? extractedText;

  final WrDocAnalysis? analysis;

  /// Vì sao đọc hỏng, viết cho người vận hành đọc.
  final String? analysisError;

  final DateTime? analyzedAt;

  bool get isReady => analysisStatus == DocAnalysisStatus.ready;

  factory WrContextDocument.fromJson(Map<String, dynamic> json) {
    final rawAnalysis = json['analysis'];
    return WrContextDocument(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      docType: json['doc_type'] as String?,
      filePath: json['file_path'] as String,
      uploadedAt: json['uploaded_at'] != null
          ? DateTime.parse(json['uploaded_at'] as String)
          : null,
      analysisStatus: DocAnalysisStatus.fromDb(
        json['analysis_status'] as String?,
      ),
      extractedText: (json['extracted_text'] as String?)?.trim(),
      analysis: rawAnalysis is Map
          ? WrDocAnalysis.fromJson(Map<String, dynamic>.from(rawAnalysis))
          : null,
      analysisError: json['analysis_error'] as String?,
      analyzedAt: json['analyzed_at'] != null
          ? DateTime.parse(json['analyzed_at'] as String)
          : null,
    );
  }

  /// Returns a map suitable for INSERT into public.wr_context_documents.
  /// Excludes server-generated fields: id, uploaded_at.
  Map<String, dynamic> toInsert() => {
    'user_id': userId,
    'file_path': filePath,
    if (docType != null) 'doc_type': docType,
  };
}
