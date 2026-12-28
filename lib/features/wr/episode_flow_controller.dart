// Episode Flow Controller — điều phối một Reflection Episode qua các màn.
//
// WXS §5 (Experience Orchestration): sản phẩm điều phối Reflection, không điều
// hướng Screen. Controller giữ Episode đang chạy; mỗi màn chỉ đọc state và gọi
// đúng một hành động.
//
// WXS §6.4 (Runtime Persistence): mọi bước đều ghi xuống DB ngay, nên đóng app
// giữa chừng không mất tiến trình.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/wr_commit_draft_store.dart';
import '../../core/data/wr_content_repository.dart';
import '../../core/data/wr_episode_repository.dart';
import '../../core/data/wr_intelligence_repository.dart';
import '../../core/data/wr_repository.dart';
import '../../core/logic/wr_career_memory_rules.dart';
import '../../core/logic/wr_experience_state.dart';
import '../../core/logic/wr_flow_error.dart';
import '../../core/logic/wr_reflect_flow.dart';
import '../../core/logic/wr_reflect_v47.dart' show conditionBandLabel;
import '../../core/logic/wr_sca_deep_dive.dart';
import '../../core/logic/wr_self_check_questions.dart' show conditionScoreOf;
import '../../core/logic/wr_thresholds.dart';
import '../../core/models/checkin.dart';
import '../../core/models/wr_content.dart';
import '../../core/models/wr_episode.dart';
import '../../core/models/wr_intelligence.dart';
import 'wr_providers.dart';

/// Kiểm tra một lựa chọn ở bước 4 có phải lựa chọn "chỉ ghi nhận" (không tạo
/// experiment) hay không.
bool isNoActionOption(String? title) {
  final t = title?.trim();
  if (t == null || t.isEmpty) return true;
  return switch (t) {
    'Chỉ ghi nhận hôm nay' ||
    'Chỉ cần vậy là đủ' ||
    'Chưa trả lời lúc này' ||
    'Just note it today' ||
    'That is enough' ||
    'Not answering yet' => true,
    _ => false,
  };
}

/// Dữ liệu tóm tắt lần hoàn tất gần nhất (`khi_hoan_tat` trong
/// `deep-reflection.json`).
class WrCompletionRecord {
  const WrCompletionRecord({
    required this.situationId,
    required this.aha,
    required this.checkinId,
    this.experimentAction,
    this.conditionBand,
    this.createdMilestone = false,
    this.createdTheme = false,
  });

  final String? situationId;
  final String? aha;
  final String? checkinId;
  final String? experimentAction;
  final String? conditionBand;
  final bool createdMilestone;
  final bool createdTheme;
}

/// Sinh bản nháp `THEME` khi cùng một `situationCode` (khác null/custom) xuất
/// hiện đủ [kWrThemeNameMin] (3) lần trong cửa sổ [kWrRepeatWindowDays] (30)
/// ngày gần nhất (`rules/thresholds.json`, `deep-reflection.json`).
CareerMemoryDraft? situationThemeDraftForStory({
  required ReflectionEpisode story,
  required List<ReflectionEpisode> closedStories,
  required List<CareerMemoryEvent> pastEvents,
  required List<WrSituation> situations,
  required DateTime now,
}) {
  final code = story.situationCode;
  if (code == null || code.isEmpty || code == 'other') return null;

  final alreadyHasTheme = pastEvents.any(
    (e) => e.behavior == kThemeBehavior && e.situationCode == code,
  );
  if (alreadyHasTheme) return null;

  final cutoff = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(const Duration(days: kWrRepeatWindowDays - 1));

  var count = 0;
  for (final ep in closedStories) {
    if (ep.state != ExperienceState.integrated) continue;
    if (ep.situationCode != code) continue;
    final at = ep.closedAt ?? ep.updatedAt ?? ep.openedAt;
    if (at == null || at.isBefore(cutoff)) continue;
    count++;
  }
  if (count < kWrThemeNameMin) return null;

  String label = code;
  for (final s in situations) {
    if (s.code == code) {
      final p = s.ptitle?.trim();
      label = (p != null && p.isNotEmpty) ? p : s.text;
      break;
    }
  }
  return CareerMemoryDraft(
    behavior: kThemeBehavior,
    text:
        '$label: Chuyện này đã quay lại ít nhất $kWrThemeNameMin lần trong '
        '$kWrRepeatWindowDays ngày.',
    need: story.humanNeed,
    scaDimension: story.scaDimension,
    situationCode: code,
  );
}

/// Episode đang được thao tác trong luồng check-in. Null = không có luồng nào.
final episodeFlowProvider =
    StateNotifierProvider<EpisodeFlowController, ReflectionEpisode?>((ref) {
      return EpisodeFlowController(ref);
    });

/// Năng lượng vừa chọn ở màn đầu — chưa gắn vào Episode nào cho tới khi người
/// dùng chọn Human Moment.
final pendingEnergyProvider = StateProvider<CheckinEnergy?>((ref) => null);

/// Cảm xúc vừa chọn ở lưới check-in, giữ nguyên bốn mức của [Mood].
///
/// Vì sao cần tách khỏi [pendingEnergyProvider]: "căng thẳng" và "mệt mỏi" đều
/// là năng lượng thấp, nên `CheckinEnergy.low.toMood()` gộp cả hai thành
/// [Mood.tired]. Nhưng Kiến trúc Dữ liệu v1.6 §III lọc tình huống theo hai cụm
/// chiều KHÁC nhau cho hai cảm xúc đó (A3+C2 với A3+A1). Mất phân biệt ở đây là
/// mất luôn bộ lọc.
final pendingMoodProvider = StateProvider<Mood?>((ref) => null);

/// Một cặp hỏi–đáp người dùng đã đi qua trong Episode.
class ReflectionRecapItem {
  const ReflectionRecapItem({
    required this.pattern,
    required this.prompt,
    required this.answer,
  });

  /// Bước đã sinh ra câu trả lời này — cần để ghi đè khi người dùng sửa.
  final ReflectionPattern pattern;
  final String prompt;
  final String answer;
}

class EpisodeFlowController extends StateNotifier<ReflectionEpisode?> {
  EpisodeFlowController(this._ref) : super(null);

  final Ref _ref;

  /// Mã check-in của lượt đang chạy (gắn vào STORY khi hoàn tất).
  String? activeCheckinId;

  /// Bản ghi tóm tắt lần hoàn tất gần nhất.
  WrCompletionRecord? lastCompletion;

  WrEpisodeRepository get _repo => _ref.read(wrEpisodeRepositoryProvider);
  WrIntelligenceRepository get _intel =>
      _ref.read(wrIntelligenceRepositoryProvider);
  WrContentRepository get _content => _ref.read(wrContentRepositoryProvider);

  /// Lịch sử Self-Check — nguồn thứ hai của khung "Lệch pha tự nhận thức" (§9).
  WrIntelligenceRepository get _intelligence =>
      _ref.read(wrIntelligenceRepositoryProvider);

  /// Nạp lại một Episode để đi tiếp (nút "Tiếp tục" ở Home).
  ///
  /// Episode đang ngủ phải được đánh thức trước: Dormant chỉ đi được sang
  /// Reactivated (WXS §4.4). Nếu nạp thẳng vào luồng, bước lưu kế tiếp sẽ đâm
  /// vào một transition bất hợp lệ và người dùng chỉ thấy "Không lưu được".
  Future<ReflectionEpisode> resume(ReflectionEpisode episode) async {
    final woken = await reopen(episode);
    state = woken ?? episode;
    return state!;
  }

  /// Rời luồng mà không đóng Episode — Episode vẫn mở, Home mời quay lại.
  void leave() => state = null;

  /// Mở lại một Episode đã khép hoặc đang ngủ để hiểu lại nó.
  ///
  /// WPA Inv.4 / WXS Inv.7: Reflection luôn có thể mở lại, không có trạng thái
  /// khóa vĩnh viễn. Reactivated luôn quay về Exploring (WXS §4.3 State 9),
  /// nên chuỗi Pattern được tiếp tục chứ không bắt đầu lại từ đầu.
  Future<ReflectionEpisode?> reopen(ReflectionEpisode episode) async {
    if (!canTransition(episode.state, ExperienceState.reactivated)) {
      return null;
    }
    final reopened = await _repo.reactivate(episode);
    state = reopened;
    _ref.invalidate(wrEpisodeByIdProvider);
    _ref.invalidate(wrOpenEpisodeProvider);
    _ref.invalidate(wrEpisodeHistoryProvider);
    return reopened;
  }

  // -------------------------------------------------------------------------
  // Capture
  // -------------------------------------------------------------------------

  /// Ghi check-in hôm nay mà CHƯA mở Episode nào.
  ///
  /// Home gọi hàm này ngay khi người dùng chạm một ô cảm xúc, rồi mới đẩy sang
  /// bước chọn tình huống. Tách khỏi [start] là có chủ ý: chạm ô cảm xúc đã là
  /// một câu trả lời đầy đủ và Home phải mở khoá hai khối "Hệ thống nhận ra" /
  /// "Gợi ý" ngay, nhưng ai quay lui ở bước chọn tình huống thì không được để
  /// lại một Episode rỗng — Career Health Check đếm Episode.
  ///
  /// Best-effort: hỏng thì luồng phản tư vẫn đi tiếp bình thường.
  Future<void> saveCheckin({
    required CheckinEnergy energy,
    required Mood mood,
  }) async {
    try {
      await _ref.read(wrRepositoryProvider).upsertCheckin(mood, energy: energy);
      _ref.invalidate(todayCheckinProvider);
    } catch (e, s) {
      logFlowError('upsertCheckin', e, s);
    }
  }

  /// Mở Episode mới sau khi người dùng chọn năng lượng + Human Moment.
  ///
  /// Ghi luôn check-in ngày hôm nay. [mood] là cảm xúc người dùng thực sự chạm
  /// ở lưới check-in; bỏ trống thì suy ra từ [energy] như trước (dùng cho lối
  /// vào không qua lưới, ví dụ mở phiên mới khi đang dở một phiên khác).
  ///
  /// Truyền [mood] vào thay vì luôn suy từ energy là có lý do: `energy.toMood()`
  /// gộp "căng thẳng" và "mệt mỏi" thành [Mood.tired], trong khi v1.6 §III cần
  /// hai cụm chiều khác nhau cho hai cảm xúc này.
  Future<ReflectionEpisode> start({
    required CheckinEnergy energy,
    required HumanMoment moment,
    Mood? mood,
    String? checkinId,
  }) async {
    final userId = _ref.read(currentUserIdProvider) ?? '';
    activeCheckinId =
        checkinId ?? _ref.read(todayCheckinProvider).valueOrNull?.id;
    lastCompletion = null;
    final episode = await _repo.openEpisode(
      ReflectionEpisode(
        userId: userId,
        humanMoment: moment,
        state: ExperienceState.captured,
        energy: energy,
        humanNeed: moment.relatedNeed,
        intention: moment.tension,
      ),
    );
    state = episode;

    // Check-in ngày — upsert nên gọi lại sau [saveCheckin] của Home là vô hại.
    await saveCheckin(energy: energy, mood: mood ?? energy.toMood());

    return episode;
  }

  // -------------------------------------------------------------------------
  // Exploring
  // -------------------------------------------------------------------------

  /// Ghi lại một bước phản tư: ghi chú tự viết hoặc tình huống đã chọn.
  ///
  /// [clearSituation]: gỡ tình huống đã gắn khi người dùng lùi về bước 1 rồi
  /// đổi sang "Điều khác" ([situation] null).
  Future<void> submitStep({
    required ReflectionPattern pattern,
    String? note,
    WrSituation? situation,
    bool clearSituation = false,
  }) async {
    final ep = state;
    if (ep == null) return;

    // [situation] gắn thêm ngữ cảnh tình huống — nguồn cho Pattern Intelligence.
    state = await _repo.recordPattern(
      episode: ep,
      pattern: pattern,
      note: note ?? situation?.text,
      situation: situation,
      clearSituation: clearSituation,
    );
  }

  // -------------------------------------------------------------------------
  // Meaning
  // -------------------------------------------------------------------------

  /// Những gì người dùng vừa chọn và vừa viết, KÈM câu hỏi đã sinh ra chúng.
  ///
  /// Một câu trả lời tách khỏi câu hỏi của nó thì vô nghĩa: "hôm nay" không
  /// nói lên điều gì nếu không biết nó trả lời cho câu nào. Bước Insight phải
  /// đọc lại đủ cặp hỏi–đáp thì người dùng mới rút ra được điều muốn giữ.
  ///
  /// Duyệt [kReflectCapturePatterns] chứ KHÔNG duyệt `patternSequences` của
  /// archetype: từ v2.0 §V mọi phiên đều đi đúng hai bước ghi chữ, trong khi
  /// chuỗi của `arrival` và `celebration` không có `explore` — đọc theo
  /// archetype sẽ nuốt mất phần chi tiết của ai check-in "khá ổn"/"đang vui".
  ///
  /// [detailPrompt] là câu hỏi gợi mở của bước Chi tiết. Từ mục 3.2 (khách
  /// 09/09) câu đó là MỘT câu cố định, nên tham số này chỉ còn để tầng UI truyền
  /// đúng chuỗi nó đang hiện; bỏ trống thì lùi về chính hằng đó.
  List<ReflectionRecapItem> recap({String? detailPrompt}) {
    final ep = state;
    if (ep == null) return const [];
    final prompts = <ReflectionPattern, String>{
      ReflectionPattern.notice: kNoticePrompt,
      ReflectionPattern.explore: detailPrompt ?? kDetailPrompt,
    };
    final items = <ReflectionRecapItem>[];
    for (final pattern in kReflectCapturePatterns) {
      final note = ep.notes[pattern.dbValue]?.trim();
      if (note == null || note.isEmpty) continue;
      items.add(
        ReflectionRecapItem(
          pattern: pattern,
          prompt: prompts[pattern] ?? promptFor(ep.humanMoment, pattern),
          answer: note,
        ),
      );
    }
    return items;
  }

  /// Sửa lại câu trả lời của một bước đã đi qua.
  ///
  /// WPA Inv.4: không có gì trong một Reflection bị khoá vĩnh viễn. Người dùng
  /// đọc lại rồi thấy mình viết cụt thì phải sửa được ngay tại chỗ, không phải
  /// lùi qua từng màn.
  Future<void> editNote({
    required ReflectionPattern pattern,
    required String note,
  }) async {
    final ep = state;
    if (ep == null || note.trim().isEmpty) return;
    state = await _repo.recordPattern(
      episode: ep,
      pattern: pattern,
      note: note,
    );
  }

  /// Lưu bản nháp ý nghĩa — chưa vào Career Memory.
  Future<void> saveDraft(String meaning) async {
    final ep = state;
    if (ep == null) return;
    state = await _repo.saveDraftMeaning(episode: ep, meaning: meaning);
  }

  /// Người dùng xác nhận ý nghĩa. Chỉ ở đây Insight mới được tạo.
  ///
  /// [recordInsight] false là người dùng bấm **Không đồng ý** ở bước Góc nhìn
  /// khác (§10, khách 10/09). Khi đó:
  ///
  /// - KHÔNG ghi hàng nào vào bảng Insight — đúc kết bị từ chối không được lưu.
  /// - Episode VẪN đi tiếp sang `meaning_confirmed`. §10.1 nói rõ: "lần
  ///   Reflection đó VẪN tạo ra một Câu chuyện (STORY) bình thường, chỉ là không
  ///   kèm đúc kết. Không bỏ luôn cả lần Reflection."
  /// - [meaning] lúc đó chỉ còn phần người dùng TỰ viết, không kèm câu aha. Từ
  ///   chối một góc nhìn được đề xuất không có nghĩa là vứt bỏ chữ của chính
  ///   mình.
  ///
  /// Phép đếm tần suất theo trụ **không** đọc bảng Insight mà đọc Episode, nên
  /// lần bị từ chối vẫn được đếm — đúng §10.1: "Tần suất đo việc người dùng GẶP
  /// tình huống đó, không đo việc họ ĐỒNG Ý với cách diễn giải."
  Future<void> confirmMeaning(
    String meaning, {
    bool recordInsight = true,
  }) async {
    var ep = state;
    if (ep == null) return;

    // Ý nghĩa đã xác lập mà quay lại bấm lần nữa. Màn Lựa chọn và màn Đóng đều
    // mở bằng push, nên bấm Back là về đúng đây từ bất kỳ chặng nào sau đó —
    // gặp được cả ba state, không riêng meaning_confirmed. Chạy lại chuỗi
    // forming → confirmed lúc này là đâm vào "Transition bất hợp lệ" (WXS §4.4).
    if (ep.state.meaningAlreadySettled) {
      final text = meaning.trim();
      if (ep.state.canReviseMeaningInPlace &&
          text.isNotEmpty &&
          text != ep.draftMeaning?.trim()) {
        // Sửa câu chữ — cập nhật thuần, không đổi trạng thái.
        state = await _repo.reviseMeaning(episode: ep, meaning: text);
      }
      // Còn lại thì KHÔNG ghi gì: không sinh Insight trùng, và không lặng lẽ
      // sửa một phiên đã cam kết hoặc đã vào Career Memory.
      return;
    }

    if (ep.state != ExperienceState.meaningForming) {
      ep = await _repo.saveDraftMeaning(episode: ep, meaning: meaning);
    }

    final userId = ep.userId;
    // insertInsight không trả id — Episode vẫn truy vết được qua draft_meaning
    // và memory event, nên confirmed_insight_id để trống ở bản này.
    if (recordInsight && meaning.trim().isNotEmpty) {
      try {
        await _intel.insertInsight(
          WrInsight(
            userId: userId,
            source: 'episode',
            scaDimension: ep.scaDimension,
            humanNeed: ep.humanNeed,
            content: meaning.trim(),
          ),
        );
      } catch (e, s) {
        // Đúng chỗ đã giấu lỗi 400 `source = 'episode'` suốt từ 2026-07-27:
        // Episode vẫn giữ draft_meaning nên màn hình đi tiếp như không có gì,
        // trong khi bảng Insight rỗng. Best-effort thì được, nhưng phải kêu.
        logFlowError('insertInsight', e, s);
      }
    }

    state = await _repo.confirmMeaning(episode: ep, meaning: meaning);
    _ref.invalidate(wrLatestInsightProvider);
  }

  /// Ghi lại người dùng đã Đồng ý hay Không đồng ý với đúc kết (§10.3).
  ///
  /// Best-effort: đây là số liệu cho đội nội dung, không phải dữ liệu của người
  /// dùng. Ghi hỏng thì kêu lên log chứ không được chặn họ đi tiếp — bước Góc
  /// nhìn khác là một bước tuỳ chọn của chính họ.
  Future<void> recordInsightFeedback({required bool agreed}) async {
    final ep = state;
    if (ep == null) return;
    try {
      await _intel.insertInsightFeedback(
        userId: ep.userId,
        situationCode: ep.situationCode,
        agreed: agreed,
      );
    } catch (e, s) {
      logFlowError('insertInsightFeedback', e, s);
    }
  }

  // -------------------------------------------------------------------------
  // Commit + Integrate
  // -------------------------------------------------------------------------

  /// Lưu bước nhỏ tiếp theo (có thể bỏ qua).
  ///
  /// [choice] là câu người dùng chạm từ Bể Lựa chọn (v1.6 §V · §VI). Người tự
  /// viết thì để null — không có lựa chọn nào được đưa ra để mà chọn.
  Future<void> commit(String action, {String? choice}) async {
    final ep = state;
    if (ep == null) return;

    // Đã cam kết rồi mà quay lại bấm lần nữa. Màn Đóng mở bằng push, nên bấm
    // Back là về đúng đây với Episode ở committed hoặc integrated — cả hai đều
    // không đi được sang committed (WXS §4.4), chạy lại commitAction lúc này là
    // đâm vào "Transition bất hợp lệ". Cùng một cái bẫy như [confirmMeaning].
    if (ep.state.actionAlreadySettled) {
      final text = action.trim();
      final picked = choice?.trim();
      final changed =
          text != ep.tinyAction?.trim() ||
          _blankToNull(picked) != _blankToNull(ep.reflectChoice);
      if (ep.state.canReviseActionInPlace && text.isNotEmpty && changed) {
        // Đổi câu khi phiên còn mở — cập nhật thuần, không đổi trạng thái.
        state = await _repo.reviseAction(
          episode: ep,
          action: text,
          choice: picked,
        );
      }
      // Còn lại thì KHÔNG ghi gì: không sửa lặng lẽ một phiên đã vào Career
      // Memory, và không ghi đè bằng đúng câu cũ.
      return;
    }

    state = await _repo.commitAction(
      episode: ep,
      action: action,
      choice: choice,
    );
  }

  /// Đóng Episode: ghi Career Memory, pattern count, reflection steps.
  /// WDA Inv.6 — chỉ vào Career Memory sau khi đã có Meaning.
  Future<void> integrate() async {
    final ep = state;
    if (ep == null) return;

    // Không khép được thì DỪNG NGAY, trước khi ghi bất cứ thứ gì.
    //
    // Màn Đóng khép Episode ngay trong initState, nên bấm Back rồi tới lại là
    // chạy hàm này lần hai với state đã là integrated. Trước bản vá này,
    // assertTransition chỉ ném ở dòng cuối — sau khi Career Memory, đếm tình
    // huống và reflection steps đều đã được ghi thêm một lần nữa. Lỗi thì bị
    // màn hình nuốt, còn dữ liệu thì nhân đôi mà không ai thấy.
    //
    // Chặn ở đây cũng giữ luôn WDA Inv.6: state chưa có Meaning thì không
    // canTransition sang integrated, nên không có gì lọt vào Career Memory.
    if (!canTransition(ep.state, ExperienceState.integrated)) return;

    final userId = ep.userId;

    // (1) Career Memory Event — nội dung là Meaning, không phải ghi chú thô.
    try {
      await _content.insertMemoryEvent(
        CareerMemoryEvent(
          id: '',
          userId: userId,
          situationCode: ep.situationCode,
          humanNeed: ep.humanNeed,
          scaDimension: ep.scaDimension,
          emotion: ep.energy?.dbValue,
          behavior: 'reflection_episode',
          reflectionText: ep.draftMeaning,
        ),
      );
    } catch (e, s) {
      logFlowError('insertMemoryEvent', e, s);
    }

    // (2) Đếm tình huống lặp lại — nguồn cho tab Hiểu mình.
    final code = ep.situationCode;
    final dim = ep.scaDimension;
    if (code != null && dim != null) {
      try {
        await _intel.recordSituationOccurrence(
          userId: userId,
          situationCode: code,
          scaDimensionDb: dim.dbValue,
        );
      } catch (e, s) {
        logFlowError('recordSituationOccurrence', e, s);
      }
    }

    // (3) Reflection steps theo Reflection Cycle của WDA §5.3.
    await _insertStep(
      userId,
      ReflectionStepType.notice,
      ep.notes[ReflectionPattern.notice.dbValue],
    );
    await _insertStep(
      userId,
      ReflectionStepType.meaning,
      ep.notes[ReflectionPattern.explore.dbValue],
    );
    await _insertStep(userId, ReflectionStepType.insight, ep.draftMeaning);
    // WDA Inv.9 + §V: Choice là một bước riêng, không phải một phần của Action.
    // Chỉ có dòng này khi người dùng thật sự chọn từ bể; tự viết thì bỏ qua.
    await _insertStep(userId, ReflectionStepType.choice, ep.reflectChoice);
    await _insertStep(userId, ReflectionStepType.action, ep.tinyAction);

    state = await _repo.integrate(episode: ep);

    // (4) Cột mốc · Chủ đề · Insight — `khi_hoan_tat` trong deep-reflection.json.
    //
    // Chạy SAU integrate: STORY chỉ tồn tại khi Episode đã khép.
    // Ngưỡng tạo THEME dùng `kWrThemeNameMin` (3) trong `kWrRepeatWindowDays` (30)
    // ngày theo tình huống — KHÔNG dùng `kWrNeedMin` (2).
    final derived = await _writeDerivedMemory(state ?? ep);
    final resolvedCheckinId =
        activeCheckinId ?? _ref.read(todayCheckinProvider).valueOrNull?.id;
    final hasExperiment = !isNoActionOption(ep.tinyAction);
    lastCompletion = WrCompletionRecord(
      situationId: ep.situationCode == 'other' ? null : ep.situationCode,
      aha: ep.draftMeaning,
      checkinId: resolvedCheckinId,
      experimentAction: hasExperiment ? ep.tinyAction?.trim() : null,
      conditionBand: hasExperiment ? derived.conditionBand : null,
      createdMilestone: situationMilestoneKind(ep.situationCode) != null,
      createdTheme: derived.createdTheme,
    );
    await WrFlowDraftStore.clear(userId);

    _ref.invalidate(wrPatternCountsProvider);
    _ref.invalidate(wrEpisodeByIdProvider);
    _ref.invalidate(wrOpenEpisodeProvider);
    _ref.invalidate(wrEpisodeHistoryProvider);
    _ref.invalidate(wrMemoryEventsProvider);
  }

  /// Ghi các mảnh ký ức được SINH THÊM từ lượt vừa khép.
  ///
  /// - Loại bỏ bản nháp `THEME` cũ từ `memoryFragmentsAfterStory` (vốn dùng
  ///   ngưỡng `kWrNeedMin` = 2 trong 14 ngày).
  /// - Thay bằng kiểm tra `THEME` theo tình huống với `kWrThemeNameMin` = 3
  ///   trong `kWrRepeatWindowDays` = 30 ngày (`situationThemeDraftForStory`).
  /// - Tính dải điều kiện hiện tại cho phép thử đã chọn (nếu có khảo sát).
  Future<({String? conditionBand, bool createdTheme})> _writeDerivedMemory(
    ReflectionEpisode story,
  ) async {
    String? conditionBand;
    var createdTheme = false;
    try {
      final userId = story.userId;
      final episodes = await _repo.fetchEpisodes(userId, limit: 200);
      final events = await _content.fetchMemoryEventsForUser(userId);
      final situations = await _content.fetchSituations();

      final now = DateTime.now();
      final closed = closedStories(episodes);

      List<ScaSelfCheckResponse> selfChecks = const [];
      try {
        selfChecks = await _intelligence.fetchSelfCheckHistory(userId);
      } catch (e, s) {
        logFlowError('selfCheckHistoryForInsight', e, s);
      }

      final dim = story.scaDimension;
      if (dim != null && dim.isSca && selfChecks.isNotEmpty) {
        final latest = selfChecks.first;
        conditionBand = conditionBandLabel(
          conditionScoreOf(latest.answers, dim),
        );
      }

      final legacyDrafts = memoryFragmentsAfterStory(
        stories: closed,
        pastEvents: events,
        situationLabels: {for (final s in situations) s.code: s.text},
        now: now,
        selfAwarenessGapText: selfAwarenessGapNarrative(
          history: selfChecks,
          episodes: episodes,
          situations: situations,
          now: now,
        ),
      );

      final drafts = <CareerMemoryDraft>[
        // Chặn THEME theo ngưỡng cũ (need_min = 2); chỉ giữ Insight ở đây.
        for (final d in legacyDrafts)
          if (d.behavior != kThemeBehavior) d,
      ];

      final themeDraft = situationThemeDraftForStory(
        story: story,
        closedStories: closed,
        pastEvents: events,
        situations: situations,
        now: now,
      );
      if (themeDraft != null) {
        drafts.add(themeDraft);
        createdTheme = true;
      }

      for (final d in drafts) {
        await _content.insertMemoryEvent(
          CareerMemoryEvent(
            id: '',
            userId: userId,
            humanNeed: d.need,
            scaDimension: d.scaDimension,
            situationCode: d.situationCode,
            behavior: d.behavior,
            reflectionText: d.text,
          ),
        );
      }
    } catch (e, s) {
      logFlowError('writeDerivedMemory', e, s);
    }
    return (conditionBand: conditionBand, createdTheme: createdTheme);
  }

  /// Tạm dừng Episode — giữ nguyên tiến trình (WXS §4.5).
  Future<void> pause() async {
    final ep = state;
    if (ep == null) return;
    if (canTransition(ep.state, ExperienceState.dormant)) {
      try {
        await _repo.makeDormant(ep);
      } catch (e, s) {
        logFlowError('makeDormant', e, s);
      }
    }
    state = null;
    _ref.invalidate(wrOpenEpisodeProvider);
  }

  /// Chuỗi rỗng và null là cùng một chuyện: "không có lựa chọn nào".
  static String? _blankToNull(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  Future<void> _insertStep(
    String userId,
    ReflectionStepType type,
    String? content,
  ) async {
    if (content == null || content.trim().isEmpty) return;
    try {
      await _intel.insertReflectionStep(
        ReflectionStep(userId: userId, step: type, content: content.trim()),
      );
    } catch (e, s) {
      logFlowError('insertReflectionStep(${type.dbValue})', e, s);
    }
  }
}
