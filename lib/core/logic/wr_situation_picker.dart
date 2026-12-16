// Chọn tình huống để gợi ý + xoay vòng chống lặp lại.
//
// Kiến trúc Dữ liệu Hai Lớp v1.6 §IV (xoay vòng), §VI (bể Lựa chọn). Bước chọn
// tình huống không còn lọc theo cảm xúc (bộ tình huống 13/12/2026).
// Thẻ "Ghi nhận từ hệ thống" ở Hôm nay cũng không lọc theo cảm xúc (16/12/2026).
//
// Pure Dart, không phụ thuộc Flutter → test được trực tiếp.
//
// Vấn đề đang chữa (§III): trước đây cơ chế gợi ý chỉ ép đúng MỘT tình huống
// liên quan vào danh sách 5, bốn cái còn lại lấy ngẫu nhiên từ toàn thư viện.
// Kết quả là phần lớn gợi ý không dính gì tới cảm xúc người dùng vừa chọn.

import 'dart:math';

import '../models/wr_content.dart';

/// Số tình huống hiện mỗi lần ở bước 1 (script Sprint 2: `slice(0,5)`).
const int kSituationChoiceCount = 5;

/// Sức chứa lịch sử chống lặp (§4.1).
const int kRecentSituationCapacity = 30;

/// Số câu lấy từ bể Lựa chọn khi tình huống CÓ Practice riêng (§VI).
const int kChoicePoolSampleWithPractice = 3;

/// Số câu lấy từ bể Lựa chọn khi KHÔNG có Practice riêng, tức "Điều khác" (§VI).
const int kChoicePoolSampleWithoutPractice = 4;

// ---------------------------------------------------------------------------
// §IV.1 — Chọn tình huống
// ---------------------------------------------------------------------------

/// Năm tình huống cho bước Chiêm nghiệm sâu.
///
/// Theo sơ đồ logic của khách (16/12/2026) và bản mẫu v568: người dùng tự chọn
/// trong cả bộ 81 tình huống, KHÔNG lọc theo cảm xúc check-in. Bộ tình huống
/// 13/12 không còn gắn tình huống với cảm xúc.
///
///   1. Chỉ lấy tình huống của bộ hiện hành ([WrSituation.hasV2Classification]),
///      bỏ mục đã nghỉ và ô "Điều khác".
///   2. Bỏ các mục đã gặp gần đây ([recentIds], tối đa 30 mã); còn ít hơn
///      [count] mục chưa gặp thì cho lặp lại.
///   3. Xáo, lấy [count].
///
/// Mục "Điều khác, để tôi tự mô tả" do tầng UI tự thêm vào cuối.
List<WrSituation> pickSituationChoices({
  required List<WrSituation> all,
  List<String> recentIds = const [],
  int count = kSituationChoiceCount,
  Random? random,
}) {
  final real = <WrSituation>[];
  final codes = <String>{};
  for (final s in all) {
    // Bỏ trùng mã phòng khi người gọi truyền hàng lặp.
    if (_isPickerEligible(s) && codes.add(s.code)) real.add(s);
  }
  final wanted = count < 0 ? 0 : count;
  if (real.isEmpty || wanted == 0) return const [];

  final seen = recentIds.toSet();
  final unseen = real.where((s) => !seen.contains(s.code)).toList();
  final pool = unseen.length >= wanted ? unseen : real;
  return _shuffle(pool, random).take(wanted).toList();
}

bool _isPickerEligible(WrSituation situation) {
  return !situation.isCustom &&
      !situation.isRetired &&
      situation.hasV2Classification;
}

/// Tình huống gần đây nhất đã được chọn mà vẫn còn trong [pool].
///
/// [recentIds] có mới nhất đứng đầu (§4.1), nên duyệt xuôi là ra ngay cái gần
/// nhất. Trả về null khi chưa chọn lần nào, hoặc khi mọi mã đã chọn đều nằm
/// ngoài bể hiện tại.
///
/// Tầng UI gọi lại hàm này trên chính danh sách đang hiện để biết chip nào là ô
/// neo mà gắn nhãn "Lần trước". An toàn: mọi mã khác trong danh sách nếu có mặt
/// trong [recentIds] đều CŨ HƠN ô neo, nên phép duyệt vẫn trả về đúng nó.
WrSituation? anchorSituation(List<WrSituation> pool, List<String> recentIds) {
  for (final code in recentIds) {
    for (final s in pool) {
      if (s.code == code) return s;
    }
  }
  return null;
}

/// Ghi nhận [code] vừa được chọn vào lịch sử chống lặp.
///
/// Mới nhất đứng đầu, tối đa [capacity] mục (§4.1). Chọn lại một tình huống đã
/// có trong danh sách thì nó được đẩy lên đầu chứ không nhân đôi — nếu không,
/// một mã chọn nhiều lần sẽ chiếm hết 30 chỗ và vô hiệu hoá cơ chế xoay vòng.
List<String> rememberSituation(
  String code,
  List<String> recentIds, {
  int capacity = kRecentSituationCapacity,
}) {
  return [code, ...recentIds.where((c) => c != code)].take(capacity).toList();
}

// ---------------------------------------------------------------------------
// §VI — Bể Lựa chọn
// ---------------------------------------------------------------------------

/// Các lựa chọn hiện ở bước Lựa chọn.
///
/// [practice] là gợi ý hành động riêng của tình huống. Có thì nó LUÔN đứng đầu
/// và được gắn nhãn "Gợi ý" ở tầng UI, cộng 3 câu ngẫu nhiên từ [pool]. Không có
/// (nhánh "Điều khác") thì lấy 4 câu ngẫu nhiên.
///
/// Vị trí đầu tiên cố định là có chủ ý: Practice bám đúng tình huống người dùng
/// vừa kể, còn 8 câu trong bể là câu chung cho mọi tình huống. Trộn lẫn thì gợi
/// ý sát nhất bị chìm.
List<String> pickChoiceOptions({
  String? practice,
  required List<String> pool,
  Random? random,
}) {
  final suggestion = practice?.trim();
  final hasPractice = suggestion != null && suggestion.isNotEmpty;

  // Không để câu chung trùng lặp gợi ý riêng của tình huống.
  final candidates = hasPractice
      ? pool.where((c) => c.trim() != suggestion).toList()
      : pool;

  final sample = _shuffle(candidates, random)
      .take(
        hasPractice
            ? kChoicePoolSampleWithPractice
            : kChoicePoolSampleWithoutPractice,
      )
      .toList();

  return hasPractice ? [suggestion, ...sample] : sample;
}

// ---------------------------------------------------------------------------
// Nối Situation (chip) với Story (nội dung 5 trường)
// ---------------------------------------------------------------------------

/// Story chứa story/reflection/selfReflection/aha/practice cho [situation].
///
/// v2.0 §2.2 mô tả Situation là MỘT thực thể có đủ chín trường. Trong app, dữ
/// liệu đó nằm ở hai bảng ra đời tách nhau — nhưng catalog v2 giữ cùng một mã
/// cho nội dung trong cả hai bảng:
///
///   wr_situations : 72 mục thư viện và một lựa chọn `other` phía client
///   wr_stories    : đúng 72 mã của các mục thư viện
///
/// Chỉ phép ghép mã tuyệt đối mới được trả về. Mã lịch sử cũ, mã không biết,
/// hoặc mã không còn Story tương ứng đều trả về null; không suy diễn theo
/// `scaDimension`, không băm mã, và không mượn Story của tình huống khác.
///
/// Trả về null khi không có Story chính xác — khi đó tầng UI phải tự lo, tuyệt
/// đối không bịa một câu Aha.
WrStory? resolveStoryFor(WrSituation situation, List<WrStory> stories) {
  if (situation.isCustom) return null;
  if (stories.isEmpty) return null;

  for (final s in stories) {
    if (s.storyId == situation.code) return s;
  }

  return null;
}

// ---------------------------------------------------------------------------

/// Trộn một bản sao, không đụng vào danh sách gốc.
List<T> _shuffle<T>(List<T> items, Random? random) {
  final copy = [...items];
  copy.shuffle(random ?? Random());
  return copy;
}
