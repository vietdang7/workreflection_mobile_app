// Biến một phép thử đọc ra từ ma trận thành chủ đề thực hành của người dùng
// ("Đưa vào thực hành" ở thẻ Từ khoảng trống, bản mẫu v568 `toGapTheme`).
//
// Dùng lại đường tạo chủ đề tự thêm (`createUserTheme`): không cần bảng mới.
// Pure Dart.

import '../models/wr_intelligence.dart';
import 'wr_gap_matrix.dart';
import 'wr_practice_v47.dart';

/// Chủ đề và bốn bước cho phép thử [chosen] của tiểu cấu phần [reading].
/// [choices] là các lựa chọn đang bày ra cùng lúc; chúng thành ba cách ở bước
/// "Chọn một cách", với "Phù hợp" là câu dẫn và "Đánh đổi" là đánh đổi.
({PracticeTheme theme, List<PracticeStep> steps}) buildGapPracticeTheme({
  required String themeId,
  required String userId,
  required GapReading reading,
  required PracticeOption chosen,
  required List<PracticeOption> choices,
}) {
  final intake = PracticeIntake(
    situation: kWrDimensionQuestion[reading.dimension] ?? '',
    goal: chosen.practice ?? chosen.lead,
  );
  final options = [chosen, ...choices.where((o) => o.title != chosen.title)];
  final theme = PracticeTheme(
    themeId: themeId,
    title: chosen.title,
    scaDimension: reading.dimension,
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
