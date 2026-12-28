// Ma trận nhu cầu × điều kiện ở mức 10 tiểu cấu phần.
//
// Nguồn: `docs/spec-13-12-2026/rules/matrix.json` và `rules/thresholds.json`.
// Toàn bộ bằng luật; AI không xếp ô, không chọn phép thử (`rules/ai-layers.json`).
//
//   Trục nhu cầu: số ghi nhận hợp lệ của tiểu cấu phần trong [kWrRepeatWindowDays]
//   ngày. Từ [kWrNeedMin] trở lên là nhu cầu cao.
//   Trục điều kiện: trung bình 2 câu khảo sát của tiểu cấu phần. Dưới
//   [kWrConditionWeak] là điều kiện yếu. Chưa có khảo sát 20 câu thì chưa xếp ô,
//   không đoán.
//
//   Ô 1 Khoảng trống thực sự   nhu cầu cao, điều kiện yếu   → phép thử ô 1
//   Ô 2 Khoảng trống khai thác  nhu cầu cao, điều kiện tốt   → hỏi ba nhánh, phép thử ô 2
//   Ô 3 Theo dõi thêm           nhu cầu thấp, điều kiện yếu  → không gợi ý
//   Ô 4 Đang ổn định            nhu cầu thấp, điều kiện tốt  → không gợi ý
//
// Cờ JD (`rules/ai-layers.json` tầng 2) đi kèm mỗi tiểu cấu phần nhưng KHÔNG
// đổi ô: [GapReading.cell] không đọc nó. Nó chỉ là nguồn "availability khách
// quan" (`matrix.json` → aau_sources) để màn hình nói rõ JD có thiết kế điều
// kiện này hay chưa. Không có JD thì mọi phép đọc vẫn chạy đủ.
//
// Pure Dart, không phụ thuộc Flutter.

import '../models/wr_content.dart';
import '../models/wr_episode.dart';
import '../models/wr_jd_flag.dart';
import 'wr_quick_capture.dart' show isLabelRejected;
import 'wr_self_check_questions.dart' show conditionScoreOf;
import 'wr_thresholds.dart';

/// 10 tiểu cấu phần của khung SCA, theo thứ tự `rules/sca.json`. Nhóm P và N
/// đứng ngoài ma trận.
const List<ScaDimension> kWrMatrixDimensions = [
  ScaDimension.s1,
  ScaDimension.s2,
  ScaDimension.s3,
  ScaDimension.c1,
  ScaDimension.c2,
  ScaDimension.c3,
  ScaDimension.a1,
  ScaDimension.a2,
  ScaDimension.a3,
  ScaDimension.a4,
];

/// Ba tiểu cấu phần Văn hoá: ô 2 không hỏi câu ba nhánh, dùng bộ phép thử ô 1
/// (`matrix.json` → culture_fallback).
const Set<ScaDimension> kWrCultureDimensions = {
  ScaDimension.c1,
  ScaDimension.c2,
  ScaDimension.c3,
};

enum GapCell {
  realGap,
  exploitGap,
  watch,
  stable;

  /// Số ô như trong `matrix.json` (1 đến 4).
  int get number => index + 1;

  /// Chỉ ô 1 và ô 2 sinh đề xuất thực hành.
  bool get generatesPractice => this == realGap || this == exploitGap;
}

/// Tên hiển thị của 10 tiểu cấu phần: câu hỏi của khách, nguyên văn
/// (`rules/sca.json` → labels). Không bao giờ hiện mã `S1`…`A4`. Chưa có bản
/// tiếng Anh nên luôn là tiếng Việt.
const Map<ScaDimension, String> kWrDimensionQuestion = {
  ScaDimension.s1: 'Ai làm gì, đến đâu thì xong?',
  ScaDimension.s2: 'Việc phối hợp diễn ra theo cách nào?',
  ScaDimension.s3: 'Thông tin đến đúng người, đúng lúc không?',
  ScaDimension.c1: 'Bạn có thể tin người làm cùng không?',
  ScaDimension.c2: 'Bạn có được là chính mình ở đây không?',
  ScaDimension.c3: 'Mọi người có thực sự nói chuyện được với nhau không?',
  ScaDimension.a1: 'Bạn có đang đi đúng hướng không?',
  ScaDimension.a2: 'Nhịp làm việc của bạn có ổn định không?',
  ScaDimension.a3: 'Bạn có đang học từ những gì đã trải qua không?',
  ScaDimension.a4: 'Bạn có đang làm tốt hơn theo thời gian không?',
};

/// Tên và câu mô tả của bốn ô, nguyên văn `rules/matrix.json`.
extension GapCellText on GapCell {
  String get label => switch (this) {
    GapCell.realGap => 'Khoảng trống thực sự',
    GapCell.exploitGap => 'Khoảng trống khai thác',
    GapCell.watch => 'Theo dõi thêm',
    GapCell.stable => 'Đang ổn định',
  };

  String get blurb => switch (this) {
    GapCell.realGap =>
      'Bạn để tâm tới điều này, mà điều kiện quanh nó chưa đỡ được.',
    GapCell.exploitGap =>
      'Bạn để tâm tới điều này, và điều kiện quanh nó có vẻ đã có sẵn.',
    GapCell.watch =>
      'Điều kiện ở đây còn yếu, nhưng chưa xuất hiện trong những lần bạn nhìn lại.',
    GapCell.stable => 'Chưa thấy khoảng trống đáng kể ở đây.',
  };
}

/// Kết quả đọc một tiểu cấu phần.
class GapReading {
  const GapReading({
    required this.dimension,
    required this.need,
    required this.condition,
    this.jdFlag = JdFlag.chuaDuDuLieu,
  });

  final ScaDimension dimension;

  /// Cờ JD của tiểu cấu phần này. Không bao giờ đổi [cell].
  final JdFlag jdFlag;

  /// Số ghi nhận hợp lệ trong cửa sổ.
  final int need;

  /// Trung bình 2 câu khảo sát (1 đến 5); null khi chưa có khảo sát 20 câu.
  final double? condition;

  bool get highNeed => need >= kWrNeedMin;

  /// Ô của tiểu cấu phần; null khi chưa đủ dữ liệu điều kiện.
  GapCell? get cell {
    final c = condition;
    if (c == null) return null;
    final weak = c < kWrConditionWeak;
    if (highNeed) return weak ? GapCell.realGap : GapCell.exploitGap;
    return weak ? GapCell.watch : GapCell.stable;
  }

  /// Ô 2 của Cấu trúc và Hoạt động phải hỏi người dùng thuộc nhánh nào trước
  /// khi chọn phép thử.
  bool get needsBranchQuestion =>
      cell == GapCell.exploitGap && !kWrCultureDimensions.contains(dimension);
}

/// Số ghi nhận hợp lệ của từng tiểu cấu phần trong [windowDays] ngày tính tới
/// [now]. Chỉ đếm tình huống của bộ hiện hành, qua bảng tình huống → tiểu cấu
/// phần ([WrSituation.needDimension]); nhóm P, N, "Điều khác" và ghi nhận đã bị
/// người dùng từ chối nhãn ([isLabelRejected]) không đếm.
Map<ScaDimension, int> needCounts({
  required List<ReflectionEpisode> episodes,
  required List<WrSituation> situations,
  required DateTime now,
  int windowDays = kWrRepeatWindowDays,
  Set<String> rejectedIds = const {},
}) {
  final byCode = {for (final s in situations) s.code: s};
  final from = now.subtract(Duration(days: windowDays));
  final out = <ScaDimension, int>{};
  for (final e in episodes) {
    if (isLabelRejected(e, rejectedIds: rejectedIds)) continue;
    final at = e.openedAt;
    if (at == null || at.isBefore(from) || at.isAfter(now)) continue;
    final s = byCode[e.situationCode];
    if (s == null || !s.hasV2Classification || s.isRetired) continue;
    final dim = s.needDimension;
    if (dim == null) continue;
    out[dim] = (out[dim] ?? 0) + 1;
  }
  return out;
}

/// Đọc cả 10 tiểu cấu phần. [surveyAnswers] là câu trả lời của lần khảo sát
/// gần nhất (null khi chưa làm); kết quả 15 câu cũ cho điều kiện null.
List<GapReading> readGapMatrix({
  required List<ReflectionEpisode> episodes,
  required List<WrSituation> situations,
  required Map<String, dynamic>? surveyAnswers,
  required DateTime now,
  Map<ScaDimension, JdFlag> jdFlags = const {},
  Set<String> rejectedIds = const {},
}) {
  final need = needCounts(
    episodes: episodes,
    situations: situations,
    now: now,
    rejectedIds: rejectedIds,
  );
  return [
    for (final d in kWrMatrixDimensions)
      GapReading(
        dimension: d,
        need: need[d] ?? 0,
        condition: surveyAnswers == null
            ? null
            : conditionScoreOf(surveyAnswers, d),
        jdFlag: kJdScopeDims.contains(d)
            ? (jdFlags[d] ?? JdFlag.chuaDuDuLieu)
            : JdFlag.chuaDuDuLieu,
      ),
  ];
}

/// Các tiểu cấu phần được gợi ý thực hành, theo thứ tự ưu tiên của
/// `matrix.json`: ô 1 trước ô 2; cùng ô thì nhu cầu cao hơn trước, rồi điều
/// kiện yếu hơn trước; vẫn hoà thì theo thứ tự khung, để cùng dữ liệu ra cùng
/// kết quả.
List<GapReading> practiceGaps(List<GapReading> readings) {
  final out = [
    for (final r in readings)
      if (r.cell?.generatesPractice ?? false) r,
  ];
  out.sort((a, b) {
    final byCell = a.cell!.index.compareTo(b.cell!.index);
    if (byCell != 0) return byCell;
    final byNeed = b.need.compareTo(a.need);
    if (byNeed != 0) return byNeed;
    final byCond = a.condition!.compareTo(b.condition!);
    if (byCond != 0) return byCond;
    return a.dimension.index.compareTo(b.dimension.index);
  });
  return out;
}

// ---------------------------------------------------------------------------
// Phép thử (content/options-cell1.json, content/options-cell2.json)
// ---------------------------------------------------------------------------

/// Ba nhánh của câu hỏi ô 2.
enum GapBranch { availability, accessibility, usability }

/// Một lựa chọn phép thử, nguyên văn của khách.
class PracticeOption {
  const PracticeOption({
    required this.title,
    required this.lead,
    required this.tradeoff,
    this.practice,
  });

  factory PracticeOption.fromJson(Map<String, dynamic> j) => PracticeOption(
    title: j['t'] as String,
    lead: j['f'] as String,
    tradeoff: j['x'] as String,
    practice: j['p'] as String?,
  );

  final String title;

  /// Câu dẫn: khi nào lựa chọn này hợp.
  final String lead;

  /// Đánh đổi.
  final String tradeoff;

  /// Nội dung thực hành (chỉ bộ ô 2 có), giọng người dùng.
  final String? practice;
}

class WrPracticeOptions {
  const WrPracticeOptions({
    required this.cell1,
    required this.cell2,
    required this.branchLabels,
  });

  factory WrPracticeOptions.fromJson({
    required Map<String, dynamic> cell1Json,
    required Map<String, dynamic> cell2Json,
  }) {
    final sets1 = cell1Json['sets'] as Map<String, dynamic>;
    final sets2 = cell2Json['sets'] as Map<String, dynamic>;
    GapBranch branchOf(String k) =>
        GapBranch.values.firstWhere((b) => b.name == k);
    return WrPracticeOptions(
      cell1: {
        for (final e in sets1.entries)
          e.key: [
            for (final o in e.value as List)
              PracticeOption.fromJson(o as Map<String, dynamic>),
          ],
      },
      cell2: {
        for (final e in sets2.entries)
          e.key: {
            for (final b in (e.value as Map<String, dynamic>).entries)
              branchOf(b.key): PracticeOption.fromJson(
                b.value as Map<String, dynamic>,
              ),
          },
      },
      branchLabels: {
        for (final b in cell2Json['_branches'] as List)
          branchOf((b as Map)['k'] as String): b['t'] as String,
      },
    );
  }

  /// Bộ ô 1, khoá theo mã tiểu cấu phần (cùng P, N, GEN dự phòng).
  final Map<String, List<PracticeOption>> cell1;

  /// Bộ ô 2, khoá theo tiểu cấu phần rồi theo nhánh.
  final Map<String, Map<GapBranch, PracticeOption>> cell2;

  /// Chữ của ba nhánh, để hỏi người dùng.
  final Map<GapBranch, String> branchLabels;

  /// Phép thử cho một tiểu cấu phần đã xếp ô. Rỗng với ô 3, ô 4 và khi chưa
  /// xếp được ô. Ô 2 của Cấu trúc và Hoạt động cần [branch]; chưa có thì rỗng.
  ///
  /// Bộ ô 1 được xếp lại theo cờ JD ([orderByJd]); không thêm, không bỏ lựa
  /// chọn nào.
  List<PracticeOption> optionsFor(GapReading r, {GapBranch? branch}) {
    final key = r.dimension.dbValue;
    switch (r.cell) {
      case GapCell.realGap:
        return orderByJd(key, cell1[key] ?? const [], r.jdFlag);
      case GapCell.exploitGap:
        if (!r.needsBranchQuestion) {
          return orderByJd(key, cell1[key] ?? const [], r.jdFlag);
        }
        final o = branch == null ? null : cell2[key]?[branch];
        return o == null ? const [] : [o];
      case GapCell.watch || GapCell.stable || null:
        return const [];
    }
  }
}

// ---------------------------------------------------------------------------
// Cờ JD tinh chỉnh phép thử (`rules/ai-layers.json`, tầng 2)
// ---------------------------------------------------------------------------

/// Một phép thử ô 1 nhắm vào điều kiện theo cách nào.
///
/// `ai-layers.json` → effect: "điều kiện chưa được thiết kế cần một phép thử
/// khác với điều kiện đã có mà chưa tới tay".
enum PracticeApproach {
  /// Tiếp cận điều kiện đã có: hỏi, tìm, xác nhận, dùng cái sẵn có.
  access,

  /// Tạo điều kiện chưa có: hẹn, ghi lại, đặt nhịp mới.
  create,
}

/// BẢN NHÁP, CHỜ KHÁCH DUYỆT (16/12/2026). Bộ phép thử của khách không đánh
/// dấu cách tiếp cận, nên bảng này do bên mình phân loại theo tiêu đề. Lựa chọn
/// không có trong bảng là "không rõ" và giữ nguyên vị trí tương đối. Chỉ 7 tiểu
/// cấu phần có cờ JD (Văn hoá luôn "chưa đủ dữ liệu"). Test đối chiếu từng tiêu
/// đề với `assets/spec/options-cell1.json`, nên khách đổi chữ là test báo.
const Map<String, Map<String, PracticeApproach>> kPracticeApproachDraft = {
  'S1': {
    'Hỏi ai là người chốt': PracticeApproach.access,
    'Hỏi thế nào là xong': PracticeApproach.access,
  },
  'S2': {
    'Hỏi người đã làm trước': PracticeApproach.access,
    'Hẹn trước cách làm thử': PracticeApproach.create,
    'Ghi lại cách mình đã làm': PracticeApproach.create,
  },
  'S3': {
    'Hỏi nên theo kênh nào': PracticeApproach.access,
    'Gửi lại bản tóm tắt': PracticeApproach.create,
    'Xác nhận trước khi làm theo': PracticeApproach.access,
  },
  'A1': {
    'Hỏi phần việc nối vào đâu': PracticeApproach.access,
    'Tìm người dùng kết quả': PracticeApproach.access,
    'Hỏi lý do khi hướng đổi': PracticeApproach.access,
  },
  'A2': {
    'Hẹn một mốc trao đổi tiến độ': PracticeApproach.create,
    'Hỏi mốc bắt đầu chung': PracticeApproach.access,
  },
  'A3': {
    'Dừng mười phút cuối ngày': PracticeApproach.create,
    'Hỏi về buổi nhìn lại': PracticeApproach.access,
  },
  'A4': {'Hỏi điều chỉnh đã tới đâu': PracticeApproach.access},
};

/// Xếp lại [options] của tiểu cấu phần [dim] theo cờ JD.
///
/// JD có nói tới thì điều kiện đã được thiết kế: lựa chọn "tiếp cận" lên
/// trước. JD chưa nói tới thì lựa chọn "tạo mới" lên trước. Chưa đủ dữ liệu thì
/// giữ nguyên thứ tự của khách. Xếp ổn định: trong mỗi nhóm giữ thứ tự gốc.
List<PracticeOption> orderByJd(
  String dim,
  List<PracticeOption> options,
  JdFlag flag,
) {
  final want = switch (flag) {
    JdFlag.coTrongJd => PracticeApproach.access,
    JdFlag.khongCoTrongJd => PracticeApproach.create,
    JdFlag.chuaDuDuLieu => null,
  };
  final kinds = kPracticeApproachDraft[dim];
  if (want == null || kinds == null) return options;
  return [
    for (final o in options)
      if (kinds[o.title] == want) o,
    for (final o in options)
      if (kinds[o.title] != want) o,
  ];
}
