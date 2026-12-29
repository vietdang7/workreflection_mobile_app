/// Khảo sát điều kiện làm việc.
///
/// [kSelfCheckQuestions]: bộ 20 câu đang dùng, chép nguyên văn từ
/// `docs/spec-13-12-2026/content/survey-conditions.json` (2 câu mỗi tiểu cấu
/// phần). Câu thứ i của file là `cs-i`.
///
/// [kLegacySelfCheckQuestions]: bộ 15 câu cũ (`scq-01`..`scq-15`). Không hỏi
/// nữa, chỉ để đọc lại kết quả của người đã làm trước đây (khách chốt
/// 15/12/2026: giữ kết quả cũ). Muốn đọc một bản trả lời thì lấy bộ câu qua
/// [surveyQuestionsOf], không dùng thẳng một trong hai danh sách.
///
/// KHÔNG tự biên tập lại chữ. Likert 1-5.
library;

import '../l10n/wr_tr.dart';
import '../models/wr_content.dart' show ScaDimension;

enum SelfCheckPillar {
  s,
  c,
  a;

  /// Tên thân thiện hiển thị cho người dùng — KHÔNG dùng mã kỹ thuật.
  String get displayName => switch (this) {
    SelfCheckPillar.s => tr('Sự rõ ràng', 'Clarity'),
    SelfCheckPillar.c => tr('Mối quan hệ', 'Relationships'),
    SelfCheckPillar.a => tr('Cách làm việc', 'Ways of working'),
  };
}

class WrSelfCheckQuestion {
  const WrSelfCheckQuestion({
    required this.id,
    required this.pillar,
    required this.text,
    this.dim,
  });

  /// Khoá trong `answers` của bản trả lời (cs-01 … cs-20, cũ: scq-01 … scq-15).
  final String id;
  final SelfCheckPillar pillar;

  /// Tiểu cấu phần câu này đo; null với bộ 15 câu cũ.
  final ScaDimension? dim;
  final String text;
}

List<WrSelfCheckQuestion> get kSelfCheckQuestions => <WrSelfCheckQuestion>[
  WrSelfCheckQuestion(
    id: 'cs-01',
    pillar: SelfCheckPillar.s,
    dim: ScaDimension.s1,
    text: tr(
      'Ở công ty bạn, trước khi bắt tay vào một công việc, bạn luôn được làm rõ ai là người chịu trách nhiệm chính và ai sẽ phối hợp cùng bạn.',
      'At your company, before a piece of work begins, it is always made clear to you who is mainly responsible and who will work with you.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-02',
    pillar: SelfCheckPillar.s,
    dim: ScaDimension.s1,
    text: tr(
      'Khi được giao việc mới, bạn được thống nhất rõ ngay từ đầu về kết quả mong đợi, như thời hạn hay mức chất lượng cần đạt.',
      'When you are given new work, the expected result is agreed clearly with you from the start, such as the deadline or the quality needed.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-03',
    pillar: SelfCheckPillar.s,
    dim: ScaDimension.s2,
    text: tr(
      'Nguyên tắc phối hợp trong nhóm bạn được thống nhất rõ ràng và cập nhật đầy đủ đến những người liên quan.',
      'How your team works together is agreed clearly and kept fully up to date for the people involved.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-04',
    pillar: SelfCheckPillar.s,
    dim: ScaDimension.s2,
    text: tr(
      'Trong công việc hằng ngày, mọi người trong nhóm bạn hiểu và áp dụng quy trình tương đối thống nhất với nhau.',
      'In day-to-day work, people in your team understand and apply the process in a fairly consistent way.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-05',
    pillar: SelfCheckPillar.s,
    dim: ScaDimension.s3,
    text: tr(
      'Khi công việc có thay đổi, bạn được cập nhật thông tin kịp thời.',
      'When work changes, you are updated in time.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-06',
    pillar: SelfCheckPillar.s,
    dim: ScaDimension.s3,
    text: tr(
      'Thông tin quan trọng được lưu trữ theo quy định rõ ràng và được mọi người tuân thủ, nên khi cần bạn tra cứu lại được nhanh chóng.',
      'Important information is stored under clear rules that everyone follows, so you can find it again quickly when you need it.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-07',
    pillar: SelfCheckPillar.c,
    dim: ScaDimension.c1,
    text: tr(
      'Quản lý của bạn làm đúng những gì đã cam kết; khi có thay đổi, bạn luôn được giải thích rõ ràng.',
      'Your manager does what they committed to; when something changes, it is always explained to you clearly.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-08',
    pillar: SelfCheckPillar.c,
    dim: ScaDimension.c1,
    text: tr(
      'Khi làm việc cùng đồng nghiệp, bạn thấy lời nói và hành động của mọi người nhất quán với nhau.',
      'When working with colleagues, you find that what people say and what they do are consistent.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-09',
    pillar: SelfCheckPillar.c,
    dim: ScaDimension.c2,
    text: tr(
      'Khi làm sai, bạn có thể thẳng thắn thừa nhận và rút kinh nghiệm mà không lo bị đánh giá hay khiển trách.',
      'When you get something wrong, you can admit it openly and learn from it without worrying about being judged or reprimanded.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-10',
    pillar: SelfCheckPillar.c,
    dim: ScaDimension.c2,
    text: tr(
      'Bạn vẫn có thể chia sẻ quan điểm một cách cởi mở, kể cả khi có mặt quản lý.',
      'You can still share your view openly, even when a manager is present.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-11',
    pillar: SelfCheckPillar.c,
    dim: ScaDimension.c3,
    text: tr(
      'Khi đưa ra ý kiến phản hồi, bạn nhận thấy các đồng nghiệp tập trung vào sự việc cụ thể, có ví dụ rõ ràng hoặc gợi ý cách cải thiện.',
      'When giving feedback, your colleagues focus on the specific matter, with clear examples or suggestions for improvement.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-12',
    pillar: SelfCheckPillar.c,
    dim: ScaDimension.c3,
    text: tr(
      'Khi có bất đồng quan điểm trong công việc, cuộc trao đổi tập trung vào vấn đề và nguyên nhân cụ thể, không nhắm vào cá nhân.',
      'When people disagree at work, the discussion focuses on the specific problem and its causes, not on the person.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-13',
    pillar: SelfCheckPillar.a,
    dim: ScaDimension.a1,
    text: tr(
      'Trong công việc hằng ngày, bạn hiểu rõ phần việc của bạn đang đóng góp thế nào vào mục tiêu chung.',
      'In day-to-day work, you understand clearly how your part contributes to the shared goal.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-14',
    pillar: SelfCheckPillar.a,
    dim: ScaDimension.a1,
    text: tr(
      'Trong các buổi họp, khi chia sẻ nhiệm vụ, đề xuất ý kiến hay ra quyết định, mọi thứ đều được gắn rõ với mục tiêu chung.',
      'In meetings, when tasks are shared, ideas are raised or decisions are made, they are clearly tied to the shared goal.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-15',
    pillar: SelfCheckPillar.a,
    dim: ScaDimension.a2,
    text: tr(
      'Nhịp phân công công việc trong nhóm bạn diễn ra đều đặn và ổn định, không bị xáo trộn liên tục.',
      'The rhythm of assigning work in your team is regular and steady, without constant disruption.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-16',
    pillar: SelfCheckPillar.a,
    dim: ScaDimension.a2,
    text: tr(
      'Nhóm bạn luôn duy trì một nhịp phối hợp ổn định, như check-in, cập nhật tiến độ hay họp ngắn định kỳ.',
      'Your team keeps a steady rhythm of working together, such as check-ins, progress updates or short regular meetings.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-17',
    pillar: SelfCheckPillar.a,
    dim: ScaDimension.a3,
    text: tr(
      'Sau mỗi giai đoạn công việc hay dự án, nhóm bạn dành thời gian chính thức để cùng nhìn lại và đánh giá những gì đã làm.',
      'After each phase of work or project, your team sets aside proper time to look back together and assess what was done.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-18',
    pillar: SelfCheckPillar.a,
    dim: ScaDimension.a3,
    text: tr(
      'Khi nhìn lại công việc đã làm, nhóm bạn tìm ra được nguyên nhân gốc rễ của vấn đề, không chỉ dừng ở bề mặt.',
      'When looking back at finished work, your team finds the root cause of a problem rather than stopping at the surface.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-19',
    pillar: SelfCheckPillar.a,
    dim: ScaDimension.a4,
    text: tr(
      'Những điều cần điều chỉnh sau khi nhìn lại, được chuyển thành hành động cụ thể ở các công việc tiếp theo.',
      'What needs adjusting after looking back is turned into concrete action in the work that follows.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'cs-20',
    pillar: SelfCheckPillar.a,
    dim: ScaDimension.a4,
    text: tr(
      'Các đề xuất cải tiến thường có người phụ trách theo dõi, cập nhật và đánh giá tiến độ thực hiện.',
      'Suggestions for improvement usually have someone in charge of following, updating and assessing their progress.',
    ),
  ),
];

/// Bản trả lời này thuộc bộ 15 câu cũ.
bool isLegacySurvey(Map<String, dynamic> answers) =>
    answers.keys.any((k) => k.startsWith('scq-'));

/// Bộ câu đã sinh ra bản trả lời [answers].
List<WrSelfCheckQuestion> surveyQuestionsOf(Map<String, dynamic> answers) =>
    isLegacySurvey(answers) ? kLegacySelfCheckQuestions : kSelfCheckQuestions;

/// Người đã làm bộ 15 câu cũ: kết quả vẫn giữ, nhưng phần đọc mới cần bộ này.
String get kSurveySetChangedNote => tr(
  'Bộ khảo sát điều kiện đã đổi sang ${kSelfCheckQuestions.length} câu.',
  'The conditions survey now has ${kSelfCheckQuestions.length} questions.',
);

String get kSurveyTakeNewSet => tr(
  'Làm khảo sát ${kSelfCheckQuestions.length} câu',
  'Take the ${kSelfCheckQuestions.length}-question survey',
);

/// Đã trả lời đủ mọi câu của chính bộ mình làm (15 với bộ cũ, 20 với bộ mới).
bool surveyIsComplete(Map<String, dynamic> answers) =>
    surveyQuestionsOf(answers).every((q) => answers[q.id] != null);

/// Điều kiện của một tiểu cấu phần: trung bình 2 câu khảo sát, thang 1–5
/// (`rules/matrix.json`). Null khi chưa đủ cả hai câu, và luôn null với bộ 15
/// câu cũ vì bộ đó không chia theo tiểu cấu phần. Không đoán.
double? conditionScoreOf(Map<String, dynamic> answers, ScaDimension dim) {
  if (isLegacySurvey(answers)) return null;
  final questions = kSelfCheckQuestions.where((q) => q.dim == dim).toList();
  if (questions.isEmpty) return null;
  var total = 0.0;
  for (final q in questions) {
    final v = answers[q.id];
    if (v is! num || v < 1 || v > 5) return null;
    total += v;
  }
  return total / questions.length;
}

List<WrSelfCheckQuestion>
get kLegacySelfCheckQuestions => <WrSelfCheckQuestion>[
  // ── Pillar S (Sự rõ ràng) ── gốc SCA_QUESTIONS id: 1, 2, 3, 4, 5
  WrSelfCheckQuestion(
    id: 'scq-01',
    pillar: SelfCheckPillar.s,
    text: tr(
      'Trước khi bắt đầu một công việc mới, bạn thường được làm rõ về trách nhiệm của mình và người phối hợp cùng.',
      'Before you start something new, your responsibilities and who you work with are usually made clear.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-02',
    pillar: SelfCheckPillar.s,
    text: tr(
      'Với các công việc quan trọng, bạn có quy trình và hướng dẫn cụ thể trước khi bắt đầu triển khai.',
      'For work that matters, you have a concrete process and guidance before you begin.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-03',
    pillar: SelfCheckPillar.s,
    text: tr(
      'Các nguyên tắc phối hợp trong đội ngũ của bạn được thống nhất rõ ràng và cập nhật đầy đủ đến mọi người liên quan.',
      'How your team works together is agreed clearly, and everyone involved is kept up to date.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-04',
    pillar: SelfCheckPillar.s,
    text: tr(
      'Bạn biết rõ thông tin nào cần chia sẻ qua kênh nào, không bị lạc trong quá nhiều nhóm chat hay email chồng chéo.',
      'You know what to share through which channel, without getting lost across too many chats or overlapping emails.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-05',
    pillar: SelfCheckPillar.s,
    text: tr(
      'Khi có thay đổi trong công việc, nhìn chung bạn không bị bất ngờ hay phải tự tìm hiểu thêm.',
      'When work changes, you are generally not caught off guard or left to find out on your own.',
    ),
  ),
  // ── Pillar C (Mối quan hệ) ── gốc SCA_QUESTIONS id: 6, 7, 8, 9, 10
  WrSelfCheckQuestion(
    id: 'scq-06',
    pillar: SelfCheckPillar.c,
    text: tr(
      'Bạn nhận thấy cấp quản lý của mình nhất quán giữa những gì nói và những gì làm trong thực tế công việc.',
      'You find your manager consistent between what they say and what they actually do.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-07',
    pillar: SelfCheckPillar.c,
    text: tr(
      'Những người bạn làm việc cùng thể hiện sự nhất quán giữa lời nói và hành động, bạn có thể tin vào cam kết của họ.',
      'The people you work with are consistent between word and action, so you can rely on what they commit to.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-08',
    pillar: SelfCheckPillar.c,
    text: tr(
      'Bạn cảm thấy thoải mái khi nêu ý kiến khác biệt với số đông, kể cả khi điều đó tạo ra tranh luận.',
      'You are comfortable voicing a view that differs from the majority, even when it starts an argument.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-09',
    pillar: SelfCheckPillar.c,
    text: tr(
      'Khi bạn nhận thấy rủi ro hoặc vấn đề tiềm ẩn, bạn sẵn sàng lên tiếng, kể cả khi chưa có giải pháp.',
      'When you spot a risk or a problem forming, you are willing to say so, even without a solution yet.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-10',
    pillar: SelfCheckPillar.c,
    text: tr(
      'Khi có bất đồng quan điểm, cuộc trao đổi của bạn tập trung vào tìm giải pháp thay vì tranh luận về ai đúng.',
      'When people disagree, your conversations focus on finding a way forward rather than on who is right.',
    ),
  ),
  // ── Pillar A (Cách làm việc) ── gốc SCA_QUESTIONS id: 11, 12, 13, 14, 15
  WrSelfCheckQuestion(
    id: 'scq-11',
    pillar: SelfCheckPillar.a,
    text: tr(
      'Trong công việc hàng ngày, bạn hiểu rõ công việc của mình kết nối với mục tiêu chung của đội nhóm như thế nào.',
      'In day-to-day work, you understand how your own work connects to what the team is aiming for.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-12',
    pillar: SelfCheckPillar.a,
    text: tr(
      'Khi mục tiêu thay đổi, bạn được thông báo kịp thời và rõ lý do, không phải tự đoán hay phát hiện muộn.',
      'When goals change, you are told in time and told why, rather than guessing or finding out late.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-13',
    pillar: SelfCheckPillar.a,
    text: tr(
      'Nhịp phối hợp của đội nhóm bạn rõ ràng và ổn định, có check-in đều đặn, không bị lạc nhịp.',
      'Your team has a clear, steady rhythm for working together, with regular check-ins and nothing falling out of step.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-14',
    pillar: SelfCheckPillar.a,
    text: tr(
      'Sau mỗi giai đoạn hoặc dự án, nhóm của bạn có thời gian chính thức để nhìn lại và đánh giá những gì đã làm.',
      'After each phase or project, your team has proper time set aside to look back at what was done.',
    ),
  ),
  WrSelfCheckQuestion(
    id: 'scq-15',
    pillar: SelfCheckPillar.a,
    text: tr(
      'Những điểm cần điều chỉnh sau khi nhìn lại được chuyển thành hành động cụ thể, có người theo dõi.',
      'What comes out of looking back turns into concrete actions with someone following through.',
    ),
  ),
];

/// Tính điểm trung bình (1.0–5.0) cho một pillar từ map {questionId → score (1-5)}.
double computePillarScore(SelfCheckPillar pillar, Map<String, int> answers) {
  final questions = surveyQuestionsOf(
    answers,
  ).where((q) => q.pillar == pillar).toList();
  if (questions.isEmpty) return 0;
  double total = 0;
  int count = 0;
  for (final q in questions) {
    final v = answers[q.id];
    if (v != null) {
      total += v;
      count++;
    }
  }
  if (count == 0) return 0;
  return total / count;
}

/// Chuyển điểm 1-5 sang phần trăm (0-100) để vẽ thanh.
double scoreToPercent(double score) => ((score - 1) / 4) * 100;
