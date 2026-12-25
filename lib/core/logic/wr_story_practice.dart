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
import 'wr_career_memory_rules.dart' show closedStories;
import 'wr_practice_v47.dart';

/// Độ dài tối đa của tên chủ đề khi lấy từ chữ người dùng viết.
const int kStoryThemeTitleMax = 56;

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

/// Tên chủ đề dựng từ ghi nhận [e].
String storyThemeTitle(ReflectionEpisode e, WrSituation? situation) {
  if (situation == null || situation.custom) return storyTitle(e, situation);
  final vi = situation.textVi.replaceFirst(RegExp(r'^Tôi (vừa )?'), '');
  return tr('Thử khác đi: $vi', 'Try it differently: ${situation.text}');
}

/// Một phép thử hiện ở bước cuối của Chiêm nghiệm sâu.
typedef StoryOption = ({String title, String detail});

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
  return (
    theme: PracticeTheme(
      themeId: themeId,
      title: storyThemeTitle(episode, situation),
      scaDimension: dim,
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
