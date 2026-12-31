// Reflection Episode — WXS v1.0 Chương 4 + HXA v1.0 Chương 2 & 3.
// Plain immutable classes + fromJson/toInsert, mirroring wr_intelligence.dart.
// No Flutter dependencies.
//
// Một Episode là đơn vị ý nghĩa cơ bản của trải nghiệm (WXS §1.6), không phải
// một màn hình. Nó có thể kéo dài qua nhiều màn, nhiều phiên, nhiều ngày.

import 'package:workreflection_mobile/core/models/checkin.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import '../l10n/wr_tr.dart';

// ---------------------------------------------------------------------------
// HumanMoment — HXA §2.5, sáu Archetype. Không được thêm giá trị thứ bảy.
// ---------------------------------------------------------------------------

enum HumanMoment {
  arrival,
  confusion,
  decision,
  growth,
  recovery,
  celebration;

  String get dbValue => name;

  static HumanMoment fromDb(String value) => switch (value) {
    'arrival' => HumanMoment.arrival,
    'confusion' => HumanMoment.confusion,
    'decision' => HumanMoment.decision,
    'growth' => HumanMoment.growth,
    'recovery' => HumanMoment.recovery,
    'celebration' => HumanMoment.celebration,
    _ => throw ArgumentError('Unknown HumanMoment db value: $value'),
  };

  /// Nhãn hiển thị trên thẻ chọn khoảnh khắc.
  String get label => switch (this) {
    HumanMoment.arrival => tr(
      'Muốn dừng lại một chút',
      'I want to stop for a moment',
    ),
    HumanMoment.confusion => tr('Có gì đó chưa ổn', 'Something is off'),
    HumanMoment.decision => tr('Đang phải chọn', 'I have a choice to make'),
    HumanMoment.growth => tr('Muốn tiến bộ hơn', 'I want to get better'),
    HumanMoment.recovery => tr('Vừa mất năng lượng', 'I have just lost energy'),
    HumanMoment.celebration => tr(
      'Vừa làm được điều hay',
      'I have just done something good',
    ),
  };

  /// Reflection Tension — HXA §2.5, câu hỏi nội tâm của archetype.
  String get tension => switch (this) {
    HumanMoment.arrival => tr(
      'Điều gì đang diễn ra trong mình lúc này?',
      'What is going on inside me right now?',
    ),
    HumanMoment.confusion => tr(
      'Điều gì mình chưa nhìn thấy?',
      'What am I not seeing?',
    ),
    HumanMoment.decision => tr(
      'Giá trị nào đang dẫn dắt lựa chọn này?',
      'Which value is guiding this choice?',
    ),
    HumanMoment.growth => tr(
      'Điều gì giúp phiên bản tiếp theo của mình hình thành?',
      'What helps the next version of me take shape?',
    ),
    HumanMoment.recovery => tr(
      'Điều gì đang cần được lắng nghe?',
      'What needs to be heard?',
    ),
    HumanMoment.celebration => tr(
      'Điều gì mình muốn giữ lại từ trải nghiệm này?',
      'What do I want to keep from this?',
    ),
  };

  /// Human Need mà archetype này thường chạm tới — dùng để lọc gợi ý.
  HumanNeed get relatedNeed => switch (this) {
    HumanMoment.arrival => HumanNeed.roRang,
    HumanMoment.confusion => HumanNeed.roRang,
    HumanMoment.decision => HumanNeed.roRang,
    HumanMoment.growth => HumanNeed.phatTrien,
    HumanMoment.recovery => HumanNeed.ketNoi,
    HumanMoment.celebration => HumanNeed.phatTrien,
  };
}

// ---------------------------------------------------------------------------
// ReflectionPattern — HXA §3.5, sáu Pattern. Người dùng KHÔNG chọn theo tên
// (HXA Invariant 5) — hệ thống suy ra từ Human Moment và bước đã đi qua.
// ---------------------------------------------------------------------------

enum ReflectionPattern {
  notice,
  name,
  explore,
  reframe,
  commit,
  preserve;

  // Không dùng `name` của enum ở đây: giá trị `ReflectionPattern.name` che mất
  // getter tổng hợp, nên phải liệt kê tường minh.
  String get dbValue => switch (this) {
    ReflectionPattern.notice => 'notice',
    ReflectionPattern.name => 'name',
    ReflectionPattern.explore => 'explore',
    ReflectionPattern.reframe => 'reframe',
    ReflectionPattern.commit => 'commit',
    ReflectionPattern.preserve => 'preserve',
  };

  static ReflectionPattern fromDb(String value) => switch (value) {
    'notice' => ReflectionPattern.notice,
    'name' => ReflectionPattern.name,
    'explore' => ReflectionPattern.explore,
    'reframe' => ReflectionPattern.reframe,
    'commit' => ReflectionPattern.commit,
    'preserve' => ReflectionPattern.preserve,
    _ => throw ArgumentError('Unknown ReflectionPattern db value: $value'),
  };
}

// ---------------------------------------------------------------------------
// ExperienceState — WXS §4.2, chín trạng thái nhận thức.
// Đây là trạng thái của con người, không phải trạng thái giao diện.
// ---------------------------------------------------------------------------

enum ExperienceState {
  emerging,
  captured,
  exploring,
  meaningForming,
  meaningConfirmed,
  committed,
  integrated,
  dormant,
  reactivated;

  String get dbValue => switch (this) {
    ExperienceState.emerging => 'emerging',
    ExperienceState.captured => 'captured',
    ExperienceState.exploring => 'exploring',
    ExperienceState.meaningForming => 'meaning_forming',
    ExperienceState.meaningConfirmed => 'meaning_confirmed',
    ExperienceState.committed => 'committed',
    ExperienceState.integrated => 'integrated',
    ExperienceState.dormant => 'dormant',
    ExperienceState.reactivated => 'reactivated',
  };

  static ExperienceState fromDb(String value) => switch (value) {
    'emerging' => ExperienceState.emerging,
    'captured' => ExperienceState.captured,
    'exploring' => ExperienceState.exploring,
    'meaning_forming' => ExperienceState.meaningForming,
    'meaning_confirmed' => ExperienceState.meaningConfirmed,
    'committed' => ExperienceState.committed,
    'integrated' => ExperienceState.integrated,
    'dormant' => ExperienceState.dormant,
    'reactivated' => ExperienceState.reactivated,
    _ => throw ArgumentError('Unknown ExperienceState db value: $value'),
  };

  /// Episode còn đang mở — Home mời người dùng tiếp tục.
  bool get isOpen => switch (this) {
    ExperienceState.integrated || ExperienceState.dormant => false,
    _ => true,
  };

  /// Episode còn có thể quay lại tiếp — gồm cả bản đang ngủ.
  ///
  /// WXS §4.5: tạm dừng là giữ chỗ, không phải bỏ. Nếu chỉ hỏi [isOpen] thì
  /// một Episode vừa Dormant sẽ biến mất khỏi màn Hôm nay và người dùng mất
  /// đường quay lại — trái WPA Inv.4 (Reflection luôn mở lại được).
  bool get isResumable => isOpen || this == ExperienceState.dormant;

  /// Ý nghĩa đã được xác lập rồi — đừng chạy lại chuỗi xác nhận.
  ///
  /// Màn Ý nghĩa mở màn Lựa chọn bằng `push`, nên bấm Back là quay về đúng nó ở
  /// bất kỳ chặng nào sau đó. Chạy lại `saveDraftMeaning` khi đó là đâm vào
  /// `<state> → meaning_forming`, mà WXS §4.4 cấm đi ngược từ CẢ BA state này.
  ///
  /// Hỏi cả lớp trạng thái chứ không so từng cái: bản vá đầu chỉ chặn
  /// `meaning_confirmed` nên người dùng khép phiên xong bấm Back hai lần vẫn
  /// gặp đúng lỗi đó với `integrated`.
  bool get meaningAlreadySettled => switch (this) {
    ExperienceState.meaningConfirmed ||
    ExperienceState.committed ||
    ExperienceState.integrated => true,
    _ => false,
  };

  /// Còn sửa được câu Meaning tại chỗ hay không.
  ///
  /// Chỉ đúng ở [meaningConfirmed]: phiên vẫn đang mở và chưa có gì được chốt
  /// dựa trên câu đó. Từ [committed] trở đi thì đã có lựa chọn gắn vào, và
  /// [integrated] thì Career Memory đã ghi — sửa lặng lẽ sẽ làm bản ghi lệch
  /// với ký ức đã lưu. Muốn đổi thì phải mở lại phiên (WPA Inv.4), là một hành
  /// động có chủ đích của người dùng chứ không phải tác dụng phụ của nút Back.
  bool get canReviseMeaningInPlace => this == ExperienceState.meaningConfirmed;

  /// Lựa chọn đã được chốt rồi — đừng chạy lại `commitAction`.
  ///
  /// Cùng một cái bẫy như [meaningAlreadySettled], chỉ lùi thêm một màn: màn
  /// Đóng cũng mở bằng `push`, nên bấm Back từ đó là về đúng màn Lựa chọn với
  /// Episode đã ở [committed] hoặc [integrated]. Cả hai đều không đi được sang
  /// [committed] (WXS §4.4), nên bấm "Lưu lựa chọn này" lần nữa sẽ ném
  /// "Transition bất hợp lệ".
  bool get actionAlreadySettled => switch (this) {
    ExperienceState.committed || ExperienceState.integrated => true,
    _ => false,
  };

  /// Còn đổi lựa chọn tại chỗ được hay không.
  ///
  /// Chỉ đúng ở [committed]: phiên vẫn đang mở, chưa có gì được chốt dựa trên
  /// câu đó. Sang [integrated] thì Career Memory và reflection steps đã ghi
  /// `tiny_action` rồi — sửa lặng lẽ sẽ làm Episode lệch với ký ức đã lưu.
  /// Muốn đổi thì mở lại phiên (WPA Inv.4), là một hành động có chủ đích.
  bool get canReviseActionInPlace => this == ExperienceState.committed;
}

// ---------------------------------------------------------------------------
// ReflectionEpisode — maps to public.wr_reflection_episodes.
// ---------------------------------------------------------------------------

class ReflectionEpisode {
  const ReflectionEpisode({
    required this.userId,
    required this.humanMoment,
    this.id,
    this.state = ExperienceState.captured,
    this.energy,
    this.situationCode,
    this.scaDimension,
    this.humanNeed,
    this.intention,
    this.patternsDone = const [],
    this.notes = const {},
    this.draftMeaning,
    this.confirmedInsightId,
    this.reflectChoice,
    this.tinyAction,
    this.themeId,
    this.memoryEventId,
    this.openedAt,
    this.updatedAt,
    this.closedAt,
    this.aiShared = false,
  });

  final String? id;
  final String userId;
  final HumanMoment humanMoment;
  final ExperienceState state;
  final CheckinEnergy? energy;
  final String? situationCode;
  final ScaDimension? scaDimension;
  final HumanNeed? humanNeed;
  final String? intention;

  /// Các Pattern đã đi qua, theo thứ tự.
  final List<ReflectionPattern> patternsDone;

  /// Ghi chú người dùng tự viết, khoá là dbValue của Pattern.
  final Map<String, String> notes;

  final String? draftMeaning;
  final String? confirmedInsightId;

  /// Câu được CHỌN từ Bể Lựa chọn ở bước Choice (v1.6 §V · §VI).
  ///
  /// null khi người dùng bỏ qua bể và tự viết: lúc đó không có lựa chọn nào
  /// được đưa ra để mà chọn, nên ghi một dòng 'choice' sẽ là bịa.
  ///
  /// Tách khỏi [tinyAction] vì hai thứ trả lời hai câu khác nhau — "đã chọn
  /// phương án nào trong số được đưa ra" và "cam kết sẽ làm gì". Khi chọn từ
  /// bể thì hai trường trùng nội dung, nhưng khi tự viết thì chỉ có cái sau.
  final String? reflectChoice;

  final String? tinyAction;
  final String? themeId;
  final String? memoryEventId;
  final DateTime? openedAt;
  final DateTime? updatedAt;
  final DateTime? closedAt;

  /// Người dùng đã cho phép Người đồng hành (AI chat) đọc ghi nhận này chưa.
  /// Mặc định false (ghi nhận mới luôn chưa chia sẻ).
  final bool aiShared;

  factory ReflectionEpisode.fromJson(Map<String, dynamic> json) {
    final rawPatterns = json['patterns_done'];
    final rawNotes = json['notes'];
    final rawDim = json['sca_dimension'] as String?;
    final rawNeed = json['human_need'] as String?;
    final rawEnergy = json['energy'] as String?;
    return ReflectionEpisode(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      humanMoment: HumanMoment.fromDb(json['human_moment'] as String),
      state: ExperienceState.fromDb(json['state'] as String),
      energy: rawEnergy != null ? CheckinEnergy.fromDb(rawEnergy) : null,
      situationCode: json['situation_code'] as String?,
      scaDimension: ScaDimension.tryFromDb(rawDim),
      humanNeed: HumanNeed.tryFromDb(rawNeed),
      intention: json['intention'] as String?,
      patternsDone: rawPatterns is List
          ? rawPatterns
                .cast<String>()
                .map(ReflectionPattern.fromDb)
                .toList(growable: false)
          : const [],
      notes: rawNotes is Map
          ? rawNotes.map((k, v) => MapEntry(k as String, v?.toString() ?? ''))
          : const {},
      draftMeaning: json['draft_meaning'] as String?,
      confirmedInsightId: json['confirmed_insight_id'] as String?,
      reflectChoice: json['reflect_choice'] as String?,
      tinyAction: json['tiny_action'] as String?,
      themeId: json['theme_id'] as String?,
      memoryEventId: json['memory_event_id'] as String?,
      openedAt: json['opened_at'] != null
          ? DateTime.parse(json['opened_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      closedAt: json['closed_at'] != null
          ? DateTime.parse(json['closed_at'] as String)
          : null,
      aiShared: json['ai_shared'] as bool? ?? false,
    );
  }

  /// Map cho INSERT — bỏ các trường server sinh (id, opened_at, updated_at).
  Map<String, dynamic> toInsert() => {
    'user_id': userId,
    'human_moment': humanMoment.dbValue,
    'state': state.dbValue,
    if (energy != null) 'energy': energy!.dbValue,
    if (situationCode != null) 'situation_code': situationCode,
    if (scaDimension != null) 'sca_dimension': scaDimension!.dbValue,
    if (humanNeed != null) 'human_need': humanNeed!.dbValue,
    if (intention != null) 'intention': intention,
    'patterns_done': patternsDone.map((p) => p.dbValue).toList(),
    'notes': notes,
  };

  ReflectionEpisode copyWith({
    String? id,
    ExperienceState? state,
    CheckinEnergy? energy,
    String? situationCode,
    ScaDimension? scaDimension,
    HumanNeed? humanNeed,
    String? intention,
    List<ReflectionPattern>? patternsDone,
    Map<String, String>? notes,
    String? draftMeaning,
    String? confirmedInsightId,
    String? reflectChoice,
    String? tinyAction,
    String? themeId,
    String? memoryEventId,
    DateTime? closedAt,
    bool? aiShared,

    /// Xoá hẳn `reflectChoice` về null. Cần riêng một cờ vì truyền null vào
    /// [reflectChoice] chỉ có nghĩa "giữ nguyên", trong khi đổi từ câu chọn sẵn
    /// sang câu tự viết thì lựa chọn cũ phải biến mất.
    bool clearReflectChoice = false,

    /// Xoá `situationCode` và `scaDimension` về null: người dùng lùi về bước 1
    /// rồi đổi sang "Điều khác, để tôi tự mô tả".
    bool clearSituation = false,
  }) {
    return ReflectionEpisode(
      id: id ?? this.id,
      userId: userId,
      humanMoment: humanMoment,
      state: state ?? this.state,
      energy: energy ?? this.energy,
      situationCode: clearSituation
          ? null
          : (situationCode ?? this.situationCode),
      scaDimension: clearSituation ? null : (scaDimension ?? this.scaDimension),
      humanNeed: humanNeed ?? this.humanNeed,
      intention: intention ?? this.intention,
      patternsDone: patternsDone ?? this.patternsDone,
      notes: notes ?? this.notes,
      draftMeaning: draftMeaning ?? this.draftMeaning,
      confirmedInsightId: confirmedInsightId ?? this.confirmedInsightId,
      reflectChoice: clearReflectChoice
          ? null
          : (reflectChoice ?? this.reflectChoice),
      tinyAction: tinyAction ?? this.tinyAction,
      themeId: themeId ?? this.themeId,
      memoryEventId: memoryEventId ?? this.memoryEventId,
      openedAt: openedAt,
      updatedAt: updatedAt,
      closedAt: closedAt ?? this.closedAt,
      aiShared: aiShared ?? this.aiShared,
    );
  }
}
