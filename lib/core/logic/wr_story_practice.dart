// Biến một ghi nhận thành chủ đề thực hành ("Đưa phép thử vào Phát triển", bản
// mẫu v574 `themeFrom`), và tìm ngược lại những ghi nhận đứng sau một chủ đề
// ("Dựa trên N ghi chép").
//
// Dùng lại đường tạo chủ đề tự thêm (`createUserTheme`): không cần bảng mới.
// Pure Dart.

import '../l10n/wr_tr.dart';
import '../models/wr_content.dart';
import '../models/wr_episode.dart';
import '../models/wr_intelligence.dart';
import 'wr_career_memory_rules.dart' show closedStories, kThemeBehavior;
import 'wr_practice_v47.dart';

/// Độ dài tối đa của tên chủ đề khi lấy từ chữ người dùng viết.
const int kStoryThemeTitleMax = 56;

/// Quy tắc đặt tên chủ đề dùng chung cho mọi đường sinh (`theme_name_rule`,
/// `docs/spec-13-12-2026/rules/display.json` và mockup v586 `themeName()`):
/// 1. Hướng người dùng đã chọn trong phép thử ([chosenDirection]).
/// 2. Tên thực hành ngắn của tình huống ([WrSituation.ptitle]).
/// 3. Tiêu đề ghi nhận ([episodeTitle]).
/// Không gắn tiền tố `"Thử khác đi: "` hay `"Bắt đầu thực hành: "`.
String themeName({
  String? chosenDirection,
  WrSituation? situation,
  required String episodeTitle,
}) {
  final chosen = chosenDirection?.trim() ?? '';
  if (chosen.isNotEmpty) return chosen;
  if (situation != null && !situation.custom) {
    final ptitle = situation.ptitle?.trim() ?? '';
    if (ptitle.isNotEmpty) return ptitle;
  }
  return episodeTitle.trim();
}

/// Chữ người dùng đã viết trong ghi nhận [e], rỗng khi chưa viết gì.
String storyText(ReflectionEpisode e) =>
    e.notes[ReflectionPattern.explore.dbValue]?.trim() ?? '';

/// Tên ngắn của một ghi nhận: tình huống đã chọn, không có thì chữ đã viết.
String storyTitle(ReflectionEpisode e, WrSituation? situation) {
  if (situation != null && !situation.custom) return situation.text;
  final text = storyText(e);
  if (text.isEmpty) return e.humanMoment.label;
  final line = text.split('\n').first.trim();
  return line.length <= kStoryThemeTitleMax
      ? line
      : '${line.substring(0, kStoryThemeTitleMax).trimRight()}…';
}

/// Tên chủ đề dựng từ ghi nhận [e] theo [themeName] (không tiền tố).
String storyThemeTitle(ReflectionEpisode e, WrSituation? situation) => themeName(
  chosenDirection: e.tinyAction,
  situation: situation,
  episodeTitle: storyTitle(e, situation),
);

/// Một phép thử hiện ở bước cuối của Chiêm nghiệm sâu.
typedef StoryOption = ({String title, String detail});

String? _pillarOfDim(ScaDimension? dim) {
  if (dim == null || !dim.isSca) return null;
  final code = dim.dbValue;
  return code.isEmpty ? null : code[0];
}

/// Chủ đề và bốn bước dựng từ ghi nhận [episode]. Phép thử người dùng đã chọn
/// ([ReflectionEpisode.tinyAction]) đứng đầu các cách ở bước 3, rồi tới những
/// phép thử còn lại của cùng tình huống ([options]).
({PracticeTheme theme, List<PracticeStep> steps}) buildStoryPracticeTheme({
  required String themeId,
  required String userId,
  required ReflectionEpisode episode,
  required WrSituation? situation,
  required List<StoryOption> options,
}) {
  final action = episode.tinyAction?.trim() ?? '';
  final intake = PracticeIntake(
    situation: situation != null && !situation.custom
        ? situation.text
        : (storyText(episode).isEmpty
              ? storyTitle(episode, situation)
              : storyText(episode)),
    goal: action,
  );
  final ways = <StoryOption>[
    if (action.isNotEmpty)
      options.where((o) => o.title == action).firstOrNull ??
          (title: action, detail: ''),
    ...options.where((o) => o.title != action),
  ];
  final dim = situation?.scaDimension ?? episode.scaDimension;
  final pillar = situation?.pillarCode ?? _pillarOfDim(dim);
  return (
    theme: PracticeTheme(
      themeId: themeId,
      title: storyThemeTitle(episode, situation),
      scaDimension: dim,
      pillar: pillar,
      source: PracticeThemeSource.user,
      ownerId: userId,
      intake: intake,
      mentorOptions: [
        for (var i = 0; i < ways.length; i++)
          PracticeMentorOption(
            id: '$themeId-o${i + 1}',
            title: ways[i].title,
            fit: ways[i].detail,
            tradeoff: '',
          ),
      ],
    ),
    steps: buildUserPracticeSteps(themeId: themeId, intake: intake),
  );
}

/// Mục Hành trình (`THEME`) khi một chủ đề sinh ra từ ghi nhận / điểm lặp lại
/// (`every_birth_writes_a_journey_entry`).
CareerMemoryEvent buildStoryThemeMemoryEvent({
  required String userId,
  required PracticeTheme theme,
  required ReflectionEpisode episode,
  WrSituation? situation,
}) {
  final d = episode.openedAt?.toLocal();
  final date = d == null
      ? ''
      : ' ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  return CareerMemoryEvent(
    id: '${DateTime.now().millisecondsSinceEpoch}t',
    userId: userId,
    behavior: kThemeBehavior,
    themeId: theme.themeId,
    humanNeed: episode.humanNeed,
    situationCode: (situation != null && !situation.custom)
        ? situation.code
        : null,
    scaDimension: (theme.scaDimension?.isSca ?? false)
        ? theme.scaDimension
        : null,
    reflectionText: tr(
      'Bắt đầu thực hành · Từ ghi nhận$date',
      'Started practising · From reflection$date',
    ),
  );
}

/// Chủ đề [theme] có được dựng từ tình huống [situation] không.
bool themeIsAbout(PracticeTheme theme, WrSituation situation) {
  final s = theme.intake?.situation.trim();
  if (!theme.isUserAdded || s == null || s.isEmpty) return false;
  return s == situation.textVi.trim() || s == situation.textEn?.trim();
}

/// Những ghi nhận đứng sau [theme], mới nhất trước.
///
/// Chủ đề dựng từ một tình huống: mọi lần gặp đúng tình huống đó. Dựng từ chữ
/// tự viết: đúng ghi nhận ấy. Còn lại (thư viện, khoảng trống): các ghi nhận
/// cùng tiểu cấu phần. Chủ đề tự gõ không gắn với ghi nhận nào thì rỗng.
List<ReflectionEpisode> themeEvidence({
  required PracticeTheme theme,
  required List<ReflectionEpisode> episodes,
  required List<WrSituation> situations,
}) {
  final stories = closedStories(episodes);
  final about = situations.where((s) => themeIsAbout(theme, s)).firstOrNull;
  if (about != null) {
    return [
      for (final e in stories)
        if (e.situationCode == about.code) e,
    ];
  }
  final written = theme.isUserAdded ? theme.intake?.situation.trim() : null;
  if (written != null && written.isNotEmpty) {
    final same = [
      for (final e in stories)
        if (storyText(e) == written) e,
    ];
    if (same.isNotEmpty) return same;
  }
  final dim = theme.scaDimension;
  if (dim == null) return const [];
  return [
    for (final e in stories)
      if (e.scaDimension == dim) e,
  ];
}
