// Biến một phép thử đọc ra từ ma trận thành chủ đề thực hành của người dùng
// ("Đưa vào thực hành" ở thẻ Từ khoảng trống, bản mẫu v568 `toGapTheme`).
//
// Dùng lại đường tạo chủ đề tự thêm (`createUserTheme`): không cần bảng mới.
// Pure Dart.

import '../l10n/wr_tr.dart';
import '../models/wr_content.dart' show CareerMemoryEvent;
import '../models/wr_intelligence.dart';
import 'wr_career_memory_rules.dart' show kThemeBehavior;
import 'wr_gap_matrix.dart';
import 'wr_practice_v47.dart';
import 'wr_story_practice.dart' show themeName;
import 'wr_ui_copy.dart' show kWrDimNoun;

/// Chủ đề và bốn bước cho phép thử [chosen] của tiểu cấu phần [reading].
/// [choices] là các lựa chọn đang bày ra cùng lúc; chúng thành các cách ở bước
/// "Chọn một cách", với "Phù hợp" là câu dẫn và "Đánh đổi" là đánh đổi.
({PracticeTheme theme, List<PracticeStep> steps}) buildGapPracticeTheme({
  required String themeId,
  required String userId,
  required GapReading reading,
  required PracticeOption chosen,
  required List<PracticeOption> choices,
}) {
  final dimKey = reading.dimension.dbValue;
  final dimNoun = kWrDimNoun[dimKey] ?? '';
  final intake = PracticeIntake(
    situation: dimNoun,
    goal: chosen.practice ?? chosen.lead,
  );
  final options = [chosen, ...choices.where((o) => o.title != chosen.title)];
  final title = themeName(
    chosenDirection: chosen.title,
    episodeTitle: chosen.title,
  );
  final theme = PracticeTheme(
    themeId: themeId,
    title: title,
    scaDimension: reading.dimension,
    pillar: dimKey.isNotEmpty ? dimKey[0] : null,
    source: PracticeThemeSource.user,
    ownerId: userId,
    intake: intake,
    mentorOptions: [
      for (var i = 0; i < options.length; i++)
        PracticeMentorOption(
          id: '$themeId-o${i + 1}',
          title: options[i].title,
          fit: options[i].lead,
          tradeoff: options[i].tradeoff,
        ),
    ],
  );
  return (
    theme: theme,
    steps: buildUserPracticeSteps(themeId: themeId, intake: intake),
  );
}

/// Mục Hành trình (`THEME`) khi một chủ đề sinh ra từ khoảng trống ma trận
/// (ô 1 hoặc ô 2). Dùng `kWrDimNoun`, không ghép câu hỏi `DIMLABEL` vào giữa
/// câu trần thuật (`every_birth_writes_a_journey_entry`).
CareerMemoryEvent buildGapThemeMemoryEvent({
  required String userId,
  required PracticeTheme theme,
  required GapReading reading,
}) {
  final dimNoun = kWrDimNoun[reading.dimension.dbValue] ?? '';
  final suffix = dimNoun.isEmpty ? '' : ' · $dimNoun';
  return CareerMemoryEvent(
    id: '${DateTime.now().millisecondsSinceEpoch}g',
    userId: userId,
    behavior: kThemeBehavior,
    themeId: theme.themeId,
    scaDimension: reading.dimension.isSca ? reading.dimension : null,
    reflectionText: tr(
      'Bắt đầu thực hành · Từ khoảng trống$suffix',
      'Started practising · From gap$suffix',
    ),
  );
}
