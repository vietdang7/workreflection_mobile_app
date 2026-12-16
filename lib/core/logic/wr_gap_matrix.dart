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
// Cờ JD không đổi ô (chỉ tinh chỉnh phép thử), nên không có mặt ở đây.
//
// Pure Dart, không phụ thuộc Flutter.

import '../models/wr_content.dart';
import '../models/wr_episode.dart';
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

/// Kết quả đọc một tiểu cấu phần.
class GapReading {
  const GapReading({
    required this.dimension,
    required this.need,
    required this.condition,
  });

  final ScaDimension dimension;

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
/// phần ([WrSituation.needDimension]); nhóm P, N và "Điều khác" không đếm.
Map<ScaDimension, int> needCounts({
  required List<ReflectionEpisode> episodes,
  required List<WrSituation> situations,
  required DateTime now,
  int windowDays = kWrRepeatWindowDays,
}) {
  final byCode = {for (final s in situations) s.code: s};
  final from = now.subtract(Duration(days: windowDays));
  final out = <ScaDimension, int>{};
  for (final e in episodes) {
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
}) {
  final need = needCounts(episodes: episodes, situations: situations, now: now);
  return [
    for (final d in kWrMatrixDimensions)
      GapReading(
        dimension: d,
        need: need[d] ?? 0,
        condition: surveyAnswers == null
            ? null
            : conditionScoreOf(surveyAnswers, d),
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
  List<PracticeOption> optionsFor(GapReading r, {GapBranch? branch}) {
    final key = r.dimension.dbValue;
    switch (r.cell) {
      case GapCell.realGap:
        return cell1[key] ?? const [];
      case GapCell.exploitGap:
        if (!r.needsBranchQuestion) return cell1[key] ?? const [];
        final o = branch == null ? null : cell2[key]?[branch];
        return o == null ? const [] : [o];
      case GapCell.watch || GapCell.stable || null:
        return const [];
    }
  }
}
