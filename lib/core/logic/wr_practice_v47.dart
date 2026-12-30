// Thực hành theo mockup v47 (06/10/2026): bộ 4 bước dùng chung và ba cách để
// chọn.
//
// Mockup: "Mỗi chủ đề, dù đến từ thư viện hay do người dùng tự thêm, đều dùng
// đúng bộ 4 bước này" — Nhận diện → Phần của tôi → Chọn một cách → Mang về.
// Thư viện đã chuyển sang 4 bước bằng migration 20261006120000; file này lo
// phần chủ đề người dùng tự thêm (`buildUserPracticeSteps`) và các cách ở bước
// 3 (`practiceOptionsFromCell1`, `getMentorOptions`).
//
// Pure Dart → test được trực tiếp.

import '../l10n/wr_tr.dart';
import 'wr_gap_matrix.dart' show GapBranch, PracticeOption, WrPracticeOptions;
import 'wr_thresholds.dart';
import '../models/wr_content.dart' show CareerMemoryEvent, ScaDimension;
import '../models/wr_intelligence.dart';
import '../models/wr_mood_content.dart' show PracticeStepNote;
import 'wr_skill_formation.dart'
    show
        kPracticeBehaviors,
        kPracticeMaintainedBehavior,
        maintainedToday,
        splitPracticeTry;

/// Số bước của mọi chủ đề.
const int kPracticeStageCount = 4;

/// Bốn bước cho một chủ đề người dùng tự thêm (`buildPracticeSteps`).
List<PracticeStep> buildUserPracticeSteps({
  required String themeId,
  required PracticeIntake intake,
}) {
  final g = intake.goal.trim().toLowerCase().replaceAll(RegExp(r'\.$'), '');
  final what = g.isEmpty ? 'điều bạn muốn khác đi' : g;
  final whatEn = g.isEmpty ? 'what you want to change' : g;
  return [
    PracticeStep(
      stepId: '$themeId-1',
      themeId: themeId,
      stepOrder: 1,
      title: 'Nhận diện: Quan sát một tình huống thật',
      titleEn: 'Notice: Watch one real situation',
      content:
          'Lần tới khi chuyện này xảy ra, chú ý xem bạn phản ứng thế nào trước '
          'khi kịp nghĩ.',
      contentEn:
          'Next time this happens, notice how you react before you have time '
          'to think.',
      isPremium: false,
    ),
    PracticeStep(
      stepId: '$themeId-2',
      themeId: themeId,
      stepOrder: 2,
      title: 'Phần của tôi: Tách phần mình và phần bối cảnh',
      titleEn: 'Your part: Separate your part from the context',
      content:
          'Trong tình huống đó, điều gì thuộc quyền quyết định của bạn, và điều '
          'gì thì chưa?',
      contentEn:
          'In that situation, what is yours to decide, and what is not yet?',
      isPremium: false,
    ),
    PracticeStep(
      stepId: '$themeId-3',
      themeId: themeId,
      stepOrder: 3,
      title: 'Chọn một cách: Chọn một cách rồi thử',
      titleEn: 'Pick one way: Pick one way and try it',
      content:
          'Mở phần gợi ý, chọn một cách, rồi thử trong một tình huống thật liên '
          'quan tới $what.',
      contentEn:
          'Open the suggestions, pick one way, then try it in a real situation '
          'related to $whatEn.',
      isPremium: false,
    ),
    PracticeStep(
      stepId: '$themeId-4',
      themeId: themeId,
      stepOrder: 4,
      title: 'Câu hỏi cho lần sau: Điều bạn muốn hỏi lần tới',
      titleEn: 'A question for next time: What you want to ask next time',
      content: 'Sau khi thử, bạn muốn mang theo câu hỏi nào cho lần sau?',
      contentEn:
          'After trying, what question do you want to carry into next time?',
      isPremium: false,
    ),
  ];
}

/// Tiểu cấu phần đầu tiên của trụ (`S -> S1`, `C -> C1`, `A -> A1`).
/// Dùng làm bước lùi thứ hai khi chủ đề chỉ có [pillar] mà chưa có [dim]
/// (ví dụ chủ đề người dùng tự thêm, `display.json > choices_screen.option_source`).
String firstDimOfPillar(String? pillar) =>
    switch (pillar?.trim().toUpperCase()) {
      'S' => 'S1',
      'C' => 'C1',
      'A' => 'A1',
      _ => 'GEN',
    };

/// Khoá tra bộ lựa chọn trong `options-cell1.json` theo đúng thứ tự lùi:
/// 1. Tiểu cấu phần của chủ đề (`dim`, nhóm tích cực P-* quy về `'P'`).
/// 2. Tiểu cấu phần đầu tiên của trụ (`S -> S1`, `C -> C1`, `A -> A1`).
/// 3. Bộ `'GEN'` chỉ khi cả hai trên đều không có.
String practiceOptionSetKey(
  WrPracticeOptions options, {
  ScaDimension? dim,
  String? pillar,
}) {
  if (dim != null) {
    final dimKey = dim.isPositive ? 'P' : dim.dbValue;
    if (options.cell1.containsKey(dimKey)) return dimKey;
  }
  final pKey = firstDimOfPillar(pillar);
  if (pKey != 'GEN' && options.cell1.containsKey(pKey)) return pKey;
  return 'GEN';
}

/// Bộ lựa chọn ô 1 (`assets/spec/options-cell1.json`) theo thứ tự lùi
/// `dim -> firstDimOfPillar -> GEN`. Không bao giờ bịa bộ ba chung.
List<PracticeMentorOption> practiceOptionsFromCell1(
  WrPracticeOptions options, {
  ScaDimension? dim,
  String? pillar,
}) {
  final key = practiceOptionSetKey(options, dim: dim, pillar: pillar);
  final raw =
      options.cell1[key] ?? options.cell1['GEN'] ?? const <PracticeOption>[];
  return [
    for (var i = 0; i < raw.length; i++)
      PracticeMentorOption(
        id: '${key.toLowerCase()}-${i + 1}',
        title: raw[i].title,
        fit: raw[i].lead,
        tradeoff: raw[i].tradeoff,
      ),
  ];
}

/// Bộ lựa chọn ô 2 (`assets/spec/options-cell2.json`) của một tiểu cấu phần
/// Cấu trúc/Hoạt động theo ba nhánh A/A/U.
List<PracticeMentorOption> cell2MentorOptionsFor(
  WrPracticeOptions options, {
  required ScaDimension dim,
}) {
  final byBranch = options.cell2[dim.dbValue];
  if (byBranch == null || byBranch.isEmpty) return const [];
  return [
    for (final b in GapBranch.values)
      if (byBranch[b] case final o?)
        PracticeMentorOption(
          id: '${dim.dbValue.toLowerCase()}-${b.name}',
          title: o.title,
          fit: o.lead,
          tradeoff: o.tradeoff,
        ),
  ];
}

bool _isApprovedCell2Set(
  List<PracticeMentorOption> stored,
  WrPracticeOptions options,
) {
  if (stored.isEmpty) return false;
  final titles = <String>{
    for (final byBranch in options.cell2.values)
      for (final opt in byBranch.values) opt.title,
  };
  return stored.every((o) => titles.contains(o.titleVi));
}

/// Danh sách lựa chọn hiện ở màn **Lựa chọn** (`choices_screen.option_source`):
/// - Chủ đề sinh từ ô 2 giữ đúng các lựa chọn đã duyệt từ `options-cell2.json`.
/// - Còn lại tra `options-cell1.json` theo `dim -> firstDimOfPillar -> GEN`.
/// - Chưa nạp được asset thì trả rỗng (hoặc lựa chọn riêng đã lưu trên chủ đề),
///   KHÔNG bịa bộ ba lựa chọn chung.
List<PracticeMentorOption> choicesOptionsFor(
  PracticeTheme theme,
  WrPracticeOptions? options,
) {
  if (options == null) return theme.mentorOptions;
  if (_isApprovedCell2Set(theme.mentorOptions, options)) {
    return theme.mentorOptions;
  }
  return practiceOptionsFromCell1(
    options,
    dim: theme.scaDimension,
    pillar: theme.pillar,
  );
}

/// Dự phòng cho chủ đề chưa có `mentorOptions`. Chỉ trả dữ liệu đã duyệt từ
/// `options-cell1.json` khi [practiceOptions] được truyền vào; không còn bộ ba
/// chung viết cứng (`OPT-1`, `OPT-2`).
List<PracticeMentorOption> fallbackMentorOptions({
  String? practice,
  WrPracticeOptions? practiceOptions,
  ScaDimension? dim,
  String? pillar,
}) => practiceOptions == null
    ? const []
    : practiceOptionsFromCell1(practiceOptions, dim: dim, pillar: pillar);

/// Các cách của một chủ đề: của riêng nó nếu có, không thì tra
/// `options-cell1.json` theo tiểu cấu phần → trụ → GEN.
List<PracticeMentorOption> mentorOptionsFor(
  PracticeTheme theme, {
  WrPracticeOptions? practiceOptions,
}) => theme.mentorOptions.isNotEmpty
    ? theme.mentorOptions
    : fallbackMentorOptions(
        practiceOptions: practiceOptions,
        dim: theme.scaDimension,
        pillar: theme.pillar,
      );

/// Dòng nguồn trên thẻ chủ đề (`t.src` của mockup): "Bạn thêm · 08/06" /
/// "Từ Reflection · 13/6".
String practiceThemeSourceLabel(PracticeTheme theme, DateTime? startedAt) {
  final d = startedAt ?? theme.createdAt;
  final date = d == null
      ? ''
      : ' · ${d.toLocal().day.toString().padLeft(2, '0')}/'
            '${d.toLocal().month.toString().padLeft(2, '0')}';
  return theme.isUserAdded
      ? tr('Bạn thêm$date', 'Added by you$date')
      : tr('Từ lần nhìn lại$date', 'From a look-back$date');
}

// ─────────────────────────────────────────────────────────────────────────────
// Script Sprint 2 — màn chủ đề, phần duy trì, câu tâm thế.
// ─────────────────────────────────────────────────────────────────────────────

/// Tên của bước thứ [stepOrder] (`content/practice-steps.json`), null khi không
/// thuộc bốn bước.
///
/// Bốn bước giống nhau ở mọi chủ đề, nên tên lấy theo THỨ TỰ chứ không đọc
/// tiêu đề riêng của từng chủ đề trong DB.
String? practiceStageLabel(int stepOrder) => switch (stepOrder) {
  1 => tr('Nhận diện', 'Notice'),
  2 => tr('Phần của tôi', 'Your part'),
  3 => tr('Chọn một cách', 'Pick one way'),
  4 => tr('Câu hỏi cho lần sau', 'A question for next time'),
  _ => null,
};

/// Câu hỏi của bước thứ [stepOrder], nguyên văn `content/practice-steps.json`.
String? practiceStepQuestion(int stepOrder) => switch (stepOrder) {
  1 => tr(
    'Quan sát một tình huống thật. Bạn để ý thấy gì?',
    'Watch one real situation. What do you notice?',
  ),
  2 => tr(
    'Điều gì thuộc quyền quyết định của bạn, điều gì thì chưa?',
    'What is yours to decide, and what is not yet?',
  ),
  3 => tr(
    'Bạn đã thử cách nào, và điều gì xảy ra sau đó?',
    'Which way did you try, and what happened next?',
  ),
  4 => tr(
    'Điều gì đã khác đi, và lần tới bạn muốn điều chỉnh gì?',
    'What was different, and what do you want to adjust next time?',
  ),
  _ => null,
};

/// Phần hành động của tiêu đề bước, bỏ nhãn giai đoạn ở đầu.
///
/// Tiêu đề trong DB có dạng "Nhận diện: Quan sát lúc muốn im lặng"; nhãn giai
/// đoạn hiện riêng (`practiceStageTag`), nên phần còn lại mới là việc cần làm.
String practiceStepAction(String title) {
  final i = title.indexOf(':');
  if (i < 0) return title.trim();
  final rest = title.substring(i + 1).trim();
  return rest.isEmpty ? title.trim() : rest;
}

const Set<String> _kLegacyGenericOptionTitles = {
  'Thử một thay đổi nhỏ nhất',
  'Quan sát thêm một lần',
  'Đưa người khác vào cuộc',
};

const Set<String> _kLegacyGenericOptionIds = {
  'small',
  'reframe',
  'observe',
  'talk',
};

bool _isLegacyGenericOptions(List<PracticeMentorOption> options) => options.any(
  (o) =>
      _kLegacyGenericOptionTitles.contains(o.titleVi) ||
      _kLegacyGenericOptionIds.contains(o.id),
);

/// Các lựa chọn ở bước "Chọn một cách" cho một chủ đề (`OPT-1`, `OPT-2`).
///
/// Chủ đề đã có [PracticeTheme.mentorOptions] riêng (AI gợi ý, sinh từ ghi
/// nhận, hoặc sinh từ ô 1 / ô 2) giữ nguyên danh sách đó. Chủ đề chưa có hoặc
/// còn mang bộ ba chung đời cũ (`small`/`reframe`/`observe`/`talk`, hoặc tiêu
/// đề chung cũ) sẽ tra qua [choicesOptionsFor] (`options-cell1/2.json` theo
/// `dim -> firstDimOfPillar -> GEN`) khi [practiceOptions] đã sẵn sàng.
List<PracticeMentorOption> step3OptionsFor(
  PracticeTheme theme, {
  WrPracticeOptions? practiceOptions,
}) {
  if (practiceOptions != null &&
      (theme.mentorOptions.isEmpty ||
          _isLegacyGenericOptions(theme.mentorOptions))) {
    return choicesOptionsFor(theme, practiceOptions);
  }
  if (theme.mentorOptions.isNotEmpty) return theme.mentorOptions;
  return const [];
}

/// Cách đã chọn, tra từ giá trị lưu ở `pending_choice`.
///
/// Bản mới lưu `id` của cách; bản cũ (trước script Sprint 2) lưu tên cách, có
/// thể bằng tiếng Việt hoặc tiếng Anh tuỳ ngôn ngữ lúc chọn. Nhận cả ba.
PracticeMentorOption? findPracticeOption(
  List<PracticeMentorOption> options,
  String? saved,
) {
  final v = saved?.trim();
  if (v == null || v.isEmpty) return null;
  for (final o in options) {
    if (o.id == v || o.titleVi == v || o.titleEn == v) return o;
  }
  return null;
}

/// Chủ đề còn đang thử: chưa đi hết bốn bước và chưa chuyển sang duy trì.
bool isTryingTheme(PracticeEnrollment e) =>
    e.completedAt == null && e.completedSteps.length < kPracticeStageCount;

/// Số chủ đề đang thử, con số mà giới hạn của bản miễn phí dựa vào (GT-8,
/// 18/12/2026): chủ đề đã đi hết bốn bước không tính.
int tryingThemeCount(Iterable<PracticeEnrollment> enrollments) =>
    enrollments.where(isTryingTheme).length;

/// Một chủ đề trong phần "Đang duy trì".
class KeepingTheme {
  const KeepingTheme({
    required this.theme,
    required this.count,
    required this.lastAt,
    required this.markedToday,
  });

  final PracticeTheme theme;

  /// Số lần: lần đưa vào duy trì (script `moveToKeep`, `count:1`) cộng mỗi lần
  /// người dùng bấm "Ghi nhận" (một mảnh `practice_maintained` trong Career
  /// Memory).
  final int count;

  /// Lần gần nhất: lần bấm "Ghi nhận" mới nhất, chưa bấm lần nào thì là ngày
  /// đưa vào duy trì.
  final DateTime? lastAt;

  /// Hôm nay đã ghi nhận chưa — mỗi chủ đề một lần một ngày.
  final bool markedToday;
}

bool _maintainedOf(CareerMemoryEvent e, PracticeTheme theme) {
  if (e.behavior != kPracticeMaintainedBehavior) return false;
  final id = e.themeId;
  if (id != null && id.isNotEmpty) return id == theme.themeId;
  // Mảnh ghi trước khi có cột `theme_id`: so theo tên chủ đề.
  final text = e.reflectionText ?? '';
  return text.startsWith(theme.titleVi) ||
      (theme.titleEn != null && text.startsWith(theme.titleEn!));
}

/// Danh sách "Đang duy trì": chủ đề đã đi hết bốn bước VÀ đã được đưa vào phần
/// duy trì (`completed_at` có giá trị). Mới đưa vào trước.
///
/// Hai hàng thư viện cùng một tên (`pt-voice`, `pt-c2`) là một chủ đề: giữ hàng
/// đầu tiên. Chủ đề người dùng tự thêm thì giữ cả khi trùng tên thư viện.
List<KeepingTheme> buildKeepingThemes({
  required List<PracticeTheme> themes,
  required List<PracticeEnrollment> enrollments,
  required List<CareerMemoryEvent> events,
  required DateTime now,
}) {
  final byId = {for (final t in themes) t.themeId: t};
  final kept = enrollments.where((e) => e.completedAt != null).toList()
    ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
  final seenTitles = <String>{};
  final out = <KeepingTheme>[];
  for (final e in kept) {
    final theme = byId[e.themeId];
    if (theme == null) continue;
    if (!theme.isUserAdded && !seenTitles.add(theme.title)) continue;
    var count = 1;
    DateTime? last = e.completedAt;
    for (final ev in events) {
      if (!_maintainedOf(ev, theme)) continue;
      count++;
      final at = ev.createdAt;
      if (at != null && (last == null || at.isAfter(last))) last = at;
    }
    out.add(
      KeepingTheme(
        theme: theme,
        count: count,
        lastAt: last,
        markedToday: maintainedToday(theme, events, now),
      ),
    );
  }
  return out;
}

/// "gần nhất ‹…›" theo cách script viết: hôm nay · hôm qua · 3 ngày trước ·
/// tuần trước. Xa hơn hai tuần thì đếm tuần, xa hơn hai tháng thì đếm tháng.
String keepLastLabel(DateTime at, DateTime now) {
  final a = at.toLocal();
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(a.year, a.month, a.day)).inDays;
  if (days <= 0) return tr('hôm nay', 'today');
  if (days == 1) return tr('hôm qua', 'yesterday');
  if (days < 7) return tr('$days ngày trước', '$days days ago');
  if (days < 14) return tr('tuần trước', 'last week');
  if (days < 60) {
    final w = days ~/ 7;
    return tr('$w tuần trước', '$w weeks ago');
  }
  final m = days ~/ 30;
  return tr('$m tháng trước', '$m months ago');
}

/// Số lần thực hành tối thiểu, trên số chủ đề tối thiểu, để được sinh câu tâm
/// thế (script, NGUYÊN TẮC SINH CÂU TÂM THẾ §1).
const int kStanceMinPractices = kWrStanceMinPractices;
const int kStanceMinThemes = kWrStanceMinThemes;

/// Đủ dữ liệu để gọi tên một tâm thế chưa: ít nhất [kStanceMinPractices] lần
/// thực hành được ghi nhận, trải trên ít nhất [kStanceMinThemes] chủ đề.
bool stanceHasEnoughData(List<CareerMemoryEvent> events) {
  var count = 0;
  final themeIds = <String>{};
  for (final e in events) {
    if (!kPracticeBehaviors.contains(e.behavior)) continue;
    count++;
    final id = e.themeId;
    if (id != null && id.isNotEmpty) themeIds.add(id);
  }
  return count >= kStanceMinPractices && themeIds.length >= kStanceMinThemes;
}

/// Câu tâm thế, đúng khuôn của bản mẫu v586 `stanceText` (NK-1, 25/12/2026):
/// chủ đề được thử nhiều nhất, lời ghi gần nhất ở đó, rồi một chủ đề khác cũng
/// có lần thử. Null khi chưa đủ dữ liệu ([stanceHasEnoughData]) hoặc người dùng
/// chưa viết chữ nào.
///
/// Lời ghi lấy ở cả hai chỗ người dùng viết được: ghi chú của một bước, và
/// "Ghi nhận một lần thử" trong Nhật ký thực hành.
String? buildStanceObservation({
  required List<CareerMemoryEvent> events,
  required List<PracticeStepNote> notes,
  required Map<String, String> themeTitles,
}) {
  if (!stanceHasEnoughData(events)) return null;

  final tries = <String, int>{};
  for (final e in events) {
    final id = e.themeId;
    if (!kPracticeBehaviors.contains(e.behavior) ||
        id == null ||
        !themeTitles.containsKey(id)) {
      continue;
    }
    tries[id] = (tries[id] ?? 0) + 1;
  }
  final written = <({String themeId, String text, DateTime? at})>[
    for (final n in notes)
      if (_themeIdOfStep(n.stepId, themeTitles) case final id?)
        if (n.note.trim().isNotEmpty)
          (themeId: id, text: n.note.trim(), at: n.createdAt),
    for (final e in events)
      if (e.behavior == kPracticeMaintainedBehavior &&
          themeTitles.containsKey(e.themeId))
        if (splitPracticeTry(e.reflectionText ?? '').note?.trim()
            case final note? when note.isNotEmpty)
          (themeId: e.themeId!, text: note, at: e.createdAt),
  ];

  // Nhiều lần thử nhất trước; bằng nhau thì theo mã chủ đề, để cùng dữ liệu ra
  // cùng một câu.
  final ranked = tries.keys.toList()
    ..sort((a, b) {
      final byCount = tries[b]!.compareTo(tries[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  final main = ranked
      .where((id) => written.any((w) => w.themeId == id))
      .firstOrNull;
  if (main == null) return null;
  final other = ranked
      .where((id) => themeTitles[id] != themeTitles[main])
      .firstOrNull;
  if (other == null) return null;

  final latest =
      [
        for (final w in written)
          if (w.themeId == main) w,
      ]..sort((a, b) {
        if (a.at == null && b.at == null) return 0;
        if (a.at == null) return 1;
        if (b.at == null) return -1;
        return b.at!.compareTo(a.at!);
      });
  final quote = _stanceQuote(latest.first.text);
  final a = themeTitles[main]!;
  final b = themeTitles[other]!;
  return tr(
    'Những ghi chép đầu ở $a phần nhiều dừng ở chỗ nhận ra rồi để đó. Gần đây '
        'bạn viết “$quote”, và cách đó đã quay lại ở cả $b, không chỉ một lần. '
        'Nó đang nghiêng về hướng đó, chưa thành phản xạ.',
    'Your first notes in $a mostly stopped at noticing and leaving it there. '
        'Lately you wrote “$quote”, and that way has come back in $b too, more '
        'than once. It is leaning in that direction, not yet a reflex.',
  );
}

/// Chủ đề của một bước: mã bước là mã chủ đề cộng hậu tố (`pt-voice-1`).
String? _themeIdOfStep(String stepId, Map<String, String> titles) {
  String? best;
  for (final id in titles.keys) {
    if (stepId.startsWith('$id-') && id.length > (best?.length ?? 0)) best = id;
  }
  return best;
}

/// Trích lời người dùng như bản mẫu: bỏ dấu chấm cuối, dài quá chín chữ thì
/// dừng ở dấu phẩy đầu, và viết thường chữ đầu.
String _stanceQuote(String note) {
  var t = note
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceFirst(RegExp(r'\.$'), '');
  if (t.split(' ').length > 9) t = t.split(',').first.trim();
  return t.isEmpty ? t : '${t[0].toLowerCase()}${t.substring(1)}';
}
