// Chặng — hệ thống tự khép một chặng rồi viết bản đọc cho nó.
//
// Nguồn: script Sprint 2 (`CHAPTER_MIN_ENTRIES`, `CHAPTER_MIN_WEEKS`,
// `screenChapterRead`, `screenChapterList`, `answerChapter`).
//
// Script chỉ có ba chặng DỮ LIỆU CỨNG (`CHAPTERS`, chặng 1 · 2 · 3). Trước đây
// app chép nguyên ba chặng đó ra và hiện cho mọi người dùng thật. File này thay
// chúng bằng chặng tính từ Episode thật.
//
// LUẬT CHẶNG — `docs/spec-13-12-2026/rules/chapters.json` (13/12/2026). Điều
// kiện TẠO tách khỏi điều kiện CHUYỂN:
//   · Tạo: chặng đầu tiên hình thành ngay khi có [kChapterMinEntries] ghi nhận
//     hợp lệ trải trong ít nhất [kChapterMinWeeks] tuần (tính từ ghi nhận đầu).
//     Không chờ có thay đổi.
//   · Chuyển: khi một tiểu cấu phần KHÁC tiểu cấu phần đang chiếm ưu thế của
//     chặng xuất hiện ở [kChapterSwitchConsecutive] ghi nhận liên tiếp, chặng
//     cũ khép lại ngay trước ghi nhận đầu của chuỗi đó, chặng mới mở từ đó.
//     Chưa đủ thì giữ chặng hiện tại.
// Chặng cuối cùng là chặng ĐANG MỞ và cũng được hiện ra. Bỏ luật cũ "khép sau
// mỗi 8 lần và 6 tuần".
//
// Ghi nhận hợp lệ: lần nhìn lại có thời điểm và có tình huống tra được tên.
// Tiểu cấu phần của ghi nhận: theo bảng tình huống → tiểu cấu phần
// ([chapterDimensions]). Nhóm P, N và dòng cũ không có tiểu cấu phần: vẫn là
// ghi nhận của chặng nhưng không tính vào chuỗi chuyển chặng (suy diễn của app,
// đặc tả chưa nói).
//
// NỘI DUNG MỘT CHẶNG. Script chỉ có chữ cứng cho ba khối, nên quy tắc dưới đây
// được SUY RA từ ý nghĩa của từng khối, đếm theo tình huống (cùng đơn vị với
// "Những điều đang lặp lại"):
//   · MỚI NỔI LÊN    — tình huống tăng nhiều nhất so với chặng trước, chặng
//                       này ít nhất 2 lần và tăng ít nhất 2 lần. Chặng đầu tiên
//                       không có chặng trước: lấy tình huống nhiều lần nhất
//                       (ít nhất 2 lần), đúng như chặng 1 của script.
//   · ĐÃ THÔI LẶP LẠI — tình huống chặng trước đã lặp (ít nhất 2 lần) mà chặng
//                       này còn dưới 2 lần; lấy cái chặng trước nhiều nhất. Chỉ
//                       có từ chặng thứ hai (script: "chỉ có từ chặng thứ hai
//                       trở đi").
//   · VẪN VẬY         — tình huống lặp ở cả hai chặng (đều ít nhất 2 lần), số
//                       lần chênh không quá 1. Chặng đầu tiên không có khối
//                       này: chưa có gì để nói "không đổi".
// Câu hỏi cuối chặng chỉ có khi có khối ĐÃ THÔI LẶP LẠI — hai nút trả lời của
// script ("Nhẹ đi thật" / "Chỉ thôi để ý") chỉ khớp với đúng câu hỏi đó.
//
// Pure Dart, không phụ thuộc Flutter → test được trực tiếp.

import '../l10n/wr_tr.dart';
import 'wr_thresholds.dart';
import '../models/wr_content.dart';
import '../models/wr_episode.dart';
import 'wr_repeated_situations.dart' show kRepeatedSituationsMinCount;

/// Số lần nhìn lại tối thiểu trong một chặng (script `CHAPTER_MIN_ENTRIES`).
/// Có hiện lối vào "Nhìn lại một chặng" trên giao diện hay không.
///
/// Họp khách 14/10: bản đọc chặng (~3 tháng) đang đọc dữ liệu chồng chéo,
/// người dùng thử thấy rối → TẠM ẨN ở cả tab Hiểu mình lẫn Hành trình. Chỉ ẩn
/// lối vào; dữ liệu Episode vẫn tích luỹ như cũ, route `/wr/chapters` và
/// `/wr/chapter/:id` vẫn còn.
///
/// Khách chốt 15/12/2026: bật lại theo luật mới (8 ghi nhận trong 6 tuần,
/// `chapter_create` của gói đặc tả 13/12/2026).
const bool kWrChaptersVisible = true;

const int kChapterMinEntries = kWrChapterValidEntries;

/// Số tuần tối thiểu mà các ghi nhận của chặng đầu phải trải qua.
const int kChapterMinWeeks = kWrChapterMinWeeks;

/// Số ngày một chặng vừa hình thành còn được gắn nhãn "Có chặng mới".
const int kChapterNewDays = 14;

/// Số ghi nhận liên tiếp cùng một tiểu cấu phần mới để chuyển chặng.
const int kChapterSwitchConsecutive = kWrChapterSwitchConsecutive;

/// Tiểu cấu phần của từng mã tình huống, cho phép chuyển chặng. Chỉ tình huống
/// của bộ hiện hành mới có; nhóm P, N và dòng cũ là null.
Map<String, ScaDimension?> chapterDimensions(List<WrSituation> situations) => {
  for (final s in situations)
    s.code: s.hasV2Classification && !s.isRetired ? s.needDimension : null,
};

/// Một khối trong bản đọc chặng: một tình huống, số lần chặng này, số lần
/// chặng trước (null ở chặng đầu tiên).
class WrChapterItem {
  const WrChapterItem({
    required this.situationCode,
    required this.title,
    required this.count,
    this.previousCount,
  });

  final String situationCode;
  final String title;
  final int count;
  final int? previousCount;
}

class WrChapter {
  const WrChapter({
    required this.number,
    required this.start,
    required this.end,
    required this.episodes,
    required this.isLatest,
    required this.formedAt,
    this.dominant,
    this.rose,
    this.faded,
    this.steady,
  });

  /// Thứ tự từ 1, chặng cũ nhất là 1.
  final int number;

  /// Thời điểm ghi nhận đầu tiên của chặng.
  final DateTime start;

  /// Thời điểm ghi nhận cuối cùng của chặng (chặng đang mở: ghi nhận gần nhất).
  final DateTime end;

  /// Tiểu cấu phần chiếm ưu thế của chặng; null khi chưa có ghi nhận nào mang
  /// tiểu cấu phần. Không hiện ra màn hình.
  final ScaDimension? dominant;

  final List<ReflectionEpisode> episodes;

  /// Chặng cuối cùng, tức chặng đang mở.
  final bool isLatest;

  bool get isOpen => isLatest;

  /// Lúc chặng hình thành: chặng đầu là lúc đủ ngưỡng tạo, các chặng sau là
  /// ghi nhận đầu của chuỗi chuyển chặng.
  final DateTime formedAt;

  /// Chặng vừa hình thành trong [kChapterNewDays] ngày qua.
  bool isNewAt(DateTime now) =>
      now.difference(formedAt).inDays < kChapterNewDays;

  final WrChapterItem? rose;
  final WrChapterItem? faded;
  final WrChapterItem? steady;

  /// Mã ổn định của chặng, dùng trong đường dẫn `/wr/chapter/:id`.
  String get id => 'ch$number';

  int get entries => episodes.length;

  bool get isFirst => number == 1;

  String get label => tr('Chặng $number', 'Chapter $number');

  /// "Tháng 8 đến tháng 10" — đúng dạng của script.
  String get range => chapterRangeLabel(start, end);

  String get lead {
    if (isFirst) {
      return tr(
        'Chặng đầu tiên. Chưa có chặng nào trước để so, nên đây là nền.',
        'The first chapter. There is no earlier chapter to compare with, so '
            'this is the baseline.',
      );
    }
    if (rose != null || faded != null) {
      return tr(
        'Những gì bạn ghi lại ở chặng này đã đổi chỗ so với chặng trước.',
        'What you wrote down in this chapter has shifted compared with the '
            'one before.',
      );
    }
    return tr(
      'Những gì bạn ghi lại ở chặng này gần giống chặng trước.',
      'What you wrote down in this chapter looks much like the one before.',
    );
  }

  String get note {
    if (isFirst) {
      return tr(
        'Đây là chặng nền. Từ chặng sau, phần "đã thôi lặp lại" mới có nghĩa.',
        'This is the baseline chapter. From the next one on, the "no longer '
            'repeating" part starts to mean something.',
      );
    }
    final f = faded;
    if (f != null) {
      return tr(
        'Chuyện "${f.title}" gần như không còn xuất hiện ở chặng này, sau khi '
            'lặp lại ${f.previousCount} lần ở chặng trước. Nó có thể đã được '
            'giải quyết, cũng có thể chỉ là bạn đã quen với nó.',
        '"${f.title}" barely shows up in this chapter, after coming back '
            '${f.previousCount} times in the one before. It may have been '
            'resolved, or you may simply have got used to it.',
      );
    }
    final r = rose;
    if (r != null) {
      return tr(
        'Chuyện "${r.title}" quay lại nhiều hơn hẳn ở chặng này: ${r.count} '
            'lần, chặng trước ${r.previousCount} lần.',
        '"${r.title}" came back far more often in this chapter: ${r.count} '
            'times, against ${r.previousCount} in the one before.',
      );
    }
    return tr(
      'Không có chuyện nào nổi lên hay lắng xuống rõ rệt so với chặng trước.',
      'Nothing rose or faded clearly compared with the chapter before.',
    );
  }

  /// Câu hỏi cuối chặng. Null khi không có khối "đã thôi lặp lại".
  String? get ask => faded == null
      ? null
      : tr(
          'Chuyện đó đã nhẹ đi thật, hay bạn chỉ thôi để ý tới nó?',
          'Has it really eased, or have you just stopped noticing it?',
        );
}

/// Thời điểm của một lần nhìn lại — sát nhất với lúc người dùng bắt đầu.
DateTime? chapterEpisodeTime(ReflectionEpisode e) =>
    e.openedAt ?? e.closedAt ?? e.updatedAt;

/// Ghi nhận hợp lệ, cũ nhất đứng đầu.
List<ReflectionEpisode> _validEntries(
  List<ReflectionEpisode> episodes,
  Map<String, String> labels,
) => [
  for (final e in episodes)
    if (chapterEpisodeTime(e) != null && labels.containsKey(e.situationCode)) e,
]..sort((a, b) => chapterEpisodeTime(a)!.compareTo(chapterEpisodeTime(b)!));

/// Vị trí ghi nhận làm chặng đầu hình thành, hoặc null khi chưa đủ.
int? _firstChapterIndex(List<ReflectionEpisode> valid) {
  if (valid.length < kChapterMinEntries) return null;
  final first = chapterEpisodeTime(valid.first)!;
  const span = Duration(days: kChapterMinWeeks * 7);
  for (var i = kChapterMinEntries - 1; i < valid.length; i++) {
    if (!chapterEpisodeTime(valid[i])!.difference(first).isNegative &&
        chapterEpisodeTime(valid[i])!.difference(first) >= span) {
      return i;
    }
  }
  return null;
}

/// Tiểu cấu phần nhiều lần nhất; hoà thì theo thứ tự khung để ổn định.
ScaDimension? _dominantOf(
  Iterable<ReflectionEpisode> eps,
  Map<String, ScaDimension?> dimensions,
) {
  final counts = <ScaDimension, int>{};
  for (final e in eps) {
    final d = dimensions[e.situationCode];
    if (d != null) counts[d] = (counts[d] ?? 0) + 1;
  }
  if (counts.isEmpty) return null;
  final ranked = counts.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.index.compareTo(b.key.index);
    });
  return ranked.first.key;
}

/// Mọi chặng, cũ nhất đứng đầu; chặng cuối là chặng đang mở.
///
/// [labels] tra tên tình huống theo mã (đúng map của tab Hiểu mình); mã không
/// có trong map không phải ghi nhận hợp lệ và không bao giờ hiện ra màn hình.
/// [dimensions] lấy từ [chapterDimensions].
List<WrChapter> buildChapters(
  List<ReflectionEpisode> episodes, {
  required Map<String, String> labels,
  required Map<String, ScaDimension?> dimensions,
  required DateTime now,
}) {
  final valid = _validEntries(episodes, labels);
  final created = _firstChapterIndex(valid);
  if (created == null) return const [];

  // Ranh giới các chặng: vị trí ghi nhận đầu của mỗi chặng.
  final starts = <int>[0];
  ScaDimension? streakDim;
  var streakStart = -1;
  var streakLen = 0;
  for (var j = created + 1; j < valid.length; j++) {
    final d = dimensions[valid[j].situationCode];
    if (d == null) continue;
    final dominant = _dominantOf(
      valid.sublist(starts.last, streakLen > 0 ? streakStart : j),
      dimensions,
    );
    if (d == dominant) {
      streakDim = null;
      streakLen = 0;
      continue;
    }
    if (d == streakDim) {
      streakLen++;
    } else {
      streakDim = d;
      streakStart = j;
      streakLen = 1;
    }
    if (streakLen >= kChapterSwitchConsecutive) {
      starts.add(streakStart);
      streakDim = null;
      streakLen = 0;
    }
  }

  final chapters = <WrChapter>[];
  Map<String, int>? previous;
  for (var n = 0; n < starts.length; n++) {
    final from = starts[n];
    final to = n + 1 < starts.length ? starts[n + 1] : valid.length;
    final eps = valid.sublist(from, to);
    final counts = _situationCounts(eps, labels);
    chapters.add(
      WrChapter(
        number: n + 1,
        start: chapterEpisodeTime(eps.first)!,
        end: chapterEpisodeTime(eps.last)!,
        episodes: eps,
        isLatest: n == starts.length - 1,
        formedAt: chapterEpisodeTime(valid[n == 0 ? created : from])!,
        dominant: _dominantOf(eps, dimensions),
        rose: _rose(counts, previous, labels),
        faded: previous == null ? null : _faded(counts, previous, labels),
        steady: previous == null ? null : _steady(counts, previous, labels),
      ),
    );
    previous = counts;
  }
  return chapters;
}

/// Trạng thái tích luỹ khi chưa có chặng nào (`accumulating`): số ghi nhận
/// hợp lệ đã có và số tuần chúng trải qua.
({int entries, int weeks}) chapterProgress(
  List<ReflectionEpisode> episodes, {
  required Map<String, String> labels,
}) {
  final valid = _validEntries(episodes, labels);
  if (valid.isEmpty) return (entries: 0, weeks: 0);
  final days = chapterEpisodeTime(
    valid.last,
  )!.difference(chapterEpisodeTime(valid.first)!).inDays;
  return (entries: valid.length, weeks: days ~/ 7);
}

Map<String, int> _situationCounts(
  List<ReflectionEpisode> eps,
  Map<String, String> labels,
) {
  final counts = <String, int>{};
  for (final e in eps) {
    final code = e.situationCode;
    if (code == null || code.isEmpty || !labels.containsKey(code)) continue;
    counts[code] = (counts[code] ?? 0) + 1;
  }
  return counts;
}

/// Thứ tự ổn định: điểm cao trước, hoà thì theo mã.
int _byScoreThenCode(MapEntry<String, int> a, MapEntry<String, int> b) {
  final c = b.value.compareTo(a.value);
  return c != 0 ? c : a.key.compareTo(b.key);
}

WrChapterItem? _rose(
  Map<String, int> now,
  Map<String, int>? prev,
  Map<String, String> labels,
) {
  const min = kRepeatedSituationsMinCount;
  if (prev == null) {
    final top = now.entries.where((e) => e.value >= min).toList()
      ..sort(_byScoreThenCode);
    if (top.isEmpty) return null;
    final e = top.first;
    return WrChapterItem(
      situationCode: e.key,
      title: labels[e.key]!,
      count: e.value,
    );
  }
  final rises = [
    for (final e in now.entries)
      if (e.value >= min && e.value - (prev[e.key] ?? 0) >= min)
        MapEntry(e.key, e.value - (prev[e.key] ?? 0)),
  ]..sort(_byScoreThenCode);
  if (rises.isEmpty) return null;
  final code = rises.first.key;
  return WrChapterItem(
    situationCode: code,
    title: labels[code]!,
    count: now[code]!,
    previousCount: prev[code] ?? 0,
  );
}

WrChapterItem? _faded(
  Map<String, int> now,
  Map<String, int> prev,
  Map<String, String> labels,
) {
  const min = kRepeatedSituationsMinCount;
  final drops = [
    for (final e in prev.entries)
      if (e.value >= min && (now[e.key] ?? 0) < min) e,
  ]..sort(_byScoreThenCode);
  if (drops.isEmpty) return null;
  final code = drops.first.key;
  return WrChapterItem(
    situationCode: code,
    title: labels[code]!,
    count: now[code] ?? 0,
    previousCount: prev[code],
  );
}

WrChapterItem? _steady(
  Map<String, int> now,
  Map<String, int> prev,
  Map<String, String> labels,
) {
  const min = kRepeatedSituationsMinCount;
  final same = [
    for (final e in now.entries)
      if (e.value >= min &&
          (prev[e.key] ?? 0) >= min &&
          (e.value - prev[e.key]!).abs() <= 1)
        e,
  ]..sort(_byScoreThenCode);
  if (same.isEmpty) return null;
  final code = same.first.key;
  return WrChapterItem(
    situationCode: code,
    title: labels[code]!,
    count: now[code]!,
    previousCount: prev[code],
  );
}

/// "Tháng 8 đến tháng 10" / "Tháng 11/2025 đến tháng 1/2026" / "Tháng 8".
String chapterRangeLabel(DateTime start, DateTime end) {
  const en = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final s = start.toLocal();
  final e = end.toLocal();
  final sameYear = s.year == e.year;
  if (sameYear && s.month == e.month) {
    return tr('Tháng ${s.month}', en[s.month - 1]);
  }
  if (sameYear) {
    return tr(
      'Tháng ${s.month} đến tháng ${e.month}',
      '${en[s.month - 1]} to ${en[e.month - 1]}',
    );
  }
  return tr(
    'Tháng ${s.month}/${s.year} đến tháng ${e.month}/${e.year}',
    '${en[s.month - 1]} ${s.year} to ${en[e.month - 1]} ${e.year}',
  );
}
