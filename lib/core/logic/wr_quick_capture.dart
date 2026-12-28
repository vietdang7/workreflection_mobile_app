// Ghi nhanh / Lưu lại khoảnh khắc: lưu ngay, rồi hỏi MỘT câu để gắn tình huống.
//
// Sửa lỗi D1 của gói đặc tả 13/12/2026: bản mẫu lưu ghi nhanh mà không gắn mã
// tình huống, nên ghi nhanh không bao giờ vào Điểm lặp lại. Ở đây người dùng
// chọn tình huống từ ba gợi ý (hoặc "Để sau" thì vào hàng chờ trên Hôm nay).
//
// Đặc tả (rules/ai-layers.json, tầng 1) muốn AI trên máy tự đoán tình huống,
// và "không bao giờ gắn nhãn lặng lẽ". Bản này chưa có AI: ba gợi ý xếp bằng
// luật đơn giản chạy trên máy, chữ người dùng không rời máy. Khi có AI, chỉ
// thay [rankQuickSituations], phần xác nhận giữ nguyên.
//
// Pure Dart, không phụ thuộc Flutter.

import '../models/wr_content.dart';
import '../models/wr_episode.dart';

/// Khoá đánh dấu một ghi nhận đến từ Ghi nhanh. Giá trị là các chip đã chọn,
/// nối bằng dấu phẩy (rỗng nếu không chọn chip nào).
const String kQuickCaptureNoteKey = 'quick_capture';

/// Chữ người dùng viết nằm ở khoá của bước Khám phá, để các màn đang đọc
/// "Bạn đã viết" (chi tiết ghi nhận, trích dẫn ở Hiểu mình) đọc được luôn.
String get kQuickCaptureTextKey => ReflectionPattern.explore.dbValue;

/// Số gợi ý hiện mỗi lần.
const int kQuickSuggestionCount = 3;

/// Khoá đánh dấu trạng thái gắn nhãn tầng 1 trên `episode.notes`.
const String kQuickLabelStatusKey = 'quick_label_status';

/// Khoá ứng viên đứng đầu đang chờ xác nhận (nếu ở nhánh hàng chờ).
const String kQuickLabelCandidateKey = 'quick_label_candidate';

/// Khoá độ chắc (0..1) của ứng viên đứng đầu.
const String kQuickLabelConfidenceKey = 'quick_label_confidence';

/// Giá trị của [kQuickLabelStatusKey].
enum QuickLabelStatus { pending, confirmed, rejected, unlabeled }

/// Các chip của tấm trượt Ghi nhanh. Lưu mã, không lưu nhãn đã dịch.
enum QuickTag { meeting, deadline, people, goal, win }

/// Ghi nhận này có phải ghi nhanh không.
bool isQuickCapture(ReflectionEpisode e) =>
    e.notes.containsKey(kQuickCaptureNoteKey);

/// Trạng thái gắn nhãn tầng 1 của [e]. Kết hợp `episode.notes` với bộ trạng
/// thái lưu trên máy ([rejectedIds] / [pendingIds]) vì repository remote chỉ
/// vá `situation_code`.
QuickLabelStatus? quickLabelStatusOf(
  ReflectionEpisode e, {
  Set<String> rejectedIds = const {},
  Set<String> pendingIds = const {},
}) {
  final id = e.id;
  if (id != null && rejectedIds.contains(id)) return QuickLabelStatus.rejected;
  final raw = e.notes[kQuickLabelStatusKey]?.trim();
  if (raw == QuickLabelStatus.rejected.name) return QuickLabelStatus.rejected;
  if (raw == QuickLabelStatus.confirmed.name) return QuickLabelStatus.confirmed;
  if (id != null && pendingIds.contains(id)) return QuickLabelStatus.pending;
  if (raw == QuickLabelStatus.pending.name) return QuickLabelStatus.pending;
  if (raw == QuickLabelStatus.unlabeled.name) return QuickLabelStatus.unlabeled;
  return null;
}

/// Người dùng đã bấm "Không phải điều nào ở trên" cho ghi nhận này.
///
/// Bản ghi vẫn giữ trong lịch sử, nhưng bị loại khỏi:
///   - phép đếm nhu cầu của ma trận 4 ô
///   - Điểm lặp lại
///   - hàng chờ xác nhận nhãn
bool isLabelRejected(
  ReflectionEpisode e, {
  Set<String> rejectedIds = const {},
}) => quickLabelStatusOf(e, rejectedIds: rejectedIds) == QuickLabelStatus.rejected;

/// Ghi nhận đang chờ xác nhận nhãn tình huống (nhánh `0.60..0.85` hoặc chưa
/// phân loại). Ghi nhận đã từ chối nhãn KHÔNG tính là đang chờ.
bool isLabelPending(
  ReflectionEpisode e, {
  Set<String> rejectedIds = const {},
  Set<String> pendingIds = const {},
}) {
  if (isLabelRejected(e, rejectedIds: rejectedIds)) return false;
  final status = quickLabelStatusOf(
    e,
    rejectedIds: rejectedIds,
    pendingIds: pendingIds,
  );
  if (status == QuickLabelStatus.pending) return true;
  if (status == QuickLabelStatus.confirmed) return false;
  if (status == QuickLabelStatus.unlabeled) return false;
  return isQuickCapture(e) && (e.situationCode?.isEmpty ?? true);
}

/// Còn bất kỳ ghi nhận nào đang chờ xác nhận nhãn hoặc check-in chưa phân
/// loại không. Dùng để chặn sinh nhận định Ô 3 (`insight-templates.json` →
/// `_khong_sinh_khi`).
bool hasPendingLabelQueue(
  List<ReflectionEpisode> episodes, {
  Set<String> rejectedIds = const {},
  Set<String> pendingIds = const {},
}) => episodes.any(
  (e) => isLabelPending(e, rejectedIds: rejectedIds, pendingIds: pendingIds),
);

/// Ghi nhận hợp lệ cho phép đếm nhu cầu và Điểm lặp lại (đã loại bỏ nhãn bị
/// người dùng từ chối).
bool isEpisodeValidForNeed(
  ReflectionEpisode e, {
  Set<String> rejectedIds = const {},
}) =>
    !isLabelRejected(e, rejectedIds: rejectedIds) &&
    (e.situationCode?.isNotEmpty ?? false);

/// Ghi nhanh chưa gắn tình huống, mới nhất đứng đầu.
///
/// Đã loại bỏ các ghi nhận người dùng đã bấm "Không phải điều nào ở trên"
/// ([isLabelRejected]) để chúng không quay lại hàng chờ.
List<ReflectionEpisode> unlabeledQuickCaptures(
  List<ReflectionEpisode> episodes, {
  Set<String> rejectedIds = const {},
}) {
  final list = [
    for (final e in episodes)
      if (isQuickCapture(e) &&
          (e.situationCode?.isEmpty ?? true) &&
          !isLabelRejected(e, rejectedIds: rejectedIds))
        e,
  ];
  DateTime at(ReflectionEpisode e) =>
      e.closedAt ?? e.openedAt ?? e.updatedAt ?? DateTime(0);
  list.sort((a, b) => at(b).compareTo(at(a)));
  return list;
}

/// Chữ người dùng đã viết trong một ghi nhanh.
String quickCaptureText(ReflectionEpisode e) =>
    e.notes[kQuickCaptureTextKey]?.trim() ?? '';

/// Các chip đã chọn trong một ghi nhanh.
List<QuickTag> quickCaptureTags(ReflectionEpisode e) {
  final raw = e.notes[kQuickCaptureNoteKey] ?? '';
  return [
    for (final name in raw.split(','))
      for (final t in QuickTag.values)
        if (t.name == name.trim()) t,
  ];
}

/// Notes để lưu một ghi nhanh.
Map<String, String> quickCaptureNotes(
  String text,
  Iterable<QuickTag> tags, {
  QuickLabelStatus? labelStatus,
  String? candidateSituationId,
  double? confidence,
}) => {
  kQuickCaptureTextKey: text.trim(),
  kQuickCaptureNoteKey: tags.map((t) => t.name).join(','),
  if (labelStatus != null) kQuickLabelStatusKey: labelStatus.name,
  if (candidateSituationId != null && candidateSituationId.isNotEmpty)
    kQuickLabelCandidateKey: candidateSituationId,
  if (confidence != null)
    kQuickLabelConfidenceKey: confidence.toStringAsFixed(4),
};

const Map<QuickTag, List<String>> _tagWords = {
  QuickTag.meeting: [
    'họp',
    'ngắt lời',
    'lên tiếng',
    'ý kiến',
    'phát biểu',
    'trình bày',
    'góp ý',
  ],
  QuickTag.deadline: [
    'hạn',
    'deadline',
    'gấp',
    'trễ',
    'kịp',
    'tiến độ',
    'quá tải',
    'dồn',
  ],
  QuickTag.people: [
    'sếp',
    'đồng nghiệp',
    'quản lý',
    'cấp trên',
    'nhóm',
    'phối hợp',
  ],
  QuickTag.goal: [
    'mục tiêu',
    'phạm vi',
    'rõ',
    'mơ hồ',
    'ưu tiên',
    'kỳ vọng',
    'quyết định',
  ],
  QuickTag.win: [],
};

const Set<String> _stop = {
  'tôi', 'bị', 'và', 'của', 'cho', 'một', 'những', 'các', 'là', 'có',
  'không', 'được', 'đã', 'với', 'khi', 'mình', 'này', 'đó', 'thì', 'mà',
  'ra', 'vào', 'lại', 'để', 'trong', 'người', 'việc', 'vừa', 'rất', 'cũng',
  'nhưng', 'nên', 'hôm', 'nay', 'làm', 'đang', 'sẽ', 'như', 'nhiều', 'hơn',
};

List<String> _words(String s) => s
    .toLowerCase()
    .split(RegExp(r'[^\p{L}\p{M}\d]+', unicode: true))
    .where((w) => w.isNotEmpty)
    .toList();

Set<String> _keys(String s) {
  final w = _words(s);
  return {
    for (final x in w)
      if (!_stop.contains(x)) x,
    for (var i = 0; i + 1 < w.length; i++) '${w[i]} ${w[i + 1]}',
  };
}

bool _isPositive(WrSituation s) =>
    s.valence == WrValence.tichCuc || s.code.startsWith('P-');

/// Xếp các tình huống theo độ gần với ghi nhanh. Trả về toàn bộ danh sách đã
/// xếp (bỏ tình huống tự mô tả và tình huống đã ngừng dùng); màn hình lấy từng
/// [kQuickSuggestionCount] cái một.
///
/// Điểm: từ chung giữa câu người dùng và tên tình huống (cụm hai tiếng tính
/// gấp đôi), cộng điểm khi tình huống chứa từ khoá của chip đã chọn, và một
/// chút cho tình huống người dùng gặp gần đây (chỉ để phân thứ tự khi hoà).
/// Cùng dữ liệu luôn ra cùng thứ tự.
List<WrSituation> rankQuickSituations({
  required String text,
  required Iterable<QuickTag> tags,
  required List<WrSituation> situations,
  Map<String, int> recentCounts = const {},
}) {
  final noteKeys = _keys(text);
  final tagSet = tags.toSet();
  final scored = <(WrSituation, double)>[];
  for (final s in situations) {
    if (s.custom || s.isRetired) continue;
    final title = s.textVi.toLowerCase();
    var score = 0.0;
    for (final k in _keys(s.textVi)) {
      if (noteKeys.contains(k)) score += k.contains(' ') ? 2 : 1;
    }
    for (final t in tagSet) {
      if (t == QuickTag.win) {
        score += _isPositive(s) ? 3 : 0;
      } else if (_tagWords[t]!.any(title.contains)) {
        score += 3;
      }
    }
    if (!tagSet.contains(QuickTag.win) && _isPositive(s) && score == 0) {
      score -= 0.5;
    }
    score += (recentCounts[s.code] ?? 0).clamp(0, 5) * 0.1;
    scored.add((s, score));
  }
  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    return byScore != 0 ? byScore : a.$1.code.compareTo(b.$1.code);
  });
  return [for (final x in scored) x.$1];
}
