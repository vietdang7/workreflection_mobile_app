// Bản đọc Tổng quan ở mức 10 tiểu cấu phần, kèm phần lưu để giữ lại bản cũ
// sau "Chưa đúng lắm" (`rules/thresholds.json` → reread_after_disagree, áp
// dụng cho mọi bản đọc của hệ thống).

import 'wr_gap_matrix.dart';

class OverviewReading {
  const OverviewReading({required this.gaps, required this.answers});

  /// Dựng từ ma trận: chỗ đáng bắt đầu trước và tối đa ba chỗ còn lại.
  factory OverviewReading.of(
    List<GapReading> matrix,
    Map<String, dynamic> answers,
  ) => OverviewReading(
    gaps: practiceGaps(matrix).take(4).toList(),
    answers: answers,
  );

  final List<GapReading> gaps;
  final Map<String, dynamic> answers;

  /// Khoá nhận diện: tiểu cấu phần đứng đầu và ô của nó. Null khi chưa đọc
  /// được chỗ nào.
  String? get key => gaps.isEmpty
      ? null
      : 'gap:${gaps.first.dimension.dbValue}:${gaps.first.cell!.number}';

  Map<String, dynamic> toJson() => {
    'gaps': [
      for (final g in gaps)
        {'dim': g.dimension.dbValue, 'need': g.need, 'condition': g.condition},
    ],
    'answers': answers,
  };

  /// Null khi không dựng lại được, gồm cả phản hồi cũ ở mức 3 trụ.
  static OverviewReading? fromJson(Map<String, dynamic> json) {
    final raw = json['gaps'];
    final answers = json['answers'];
    if (raw is! List || answers is! Map) return null;
    final gaps = <GapReading>[];
    for (final g in raw) {
      if (g is! Map) return null;
      final dim = kWrMatrixDimensions
          .where((d) => d.dbValue == g['dim'])
          .firstOrNull;
      final need = g['need'];
      final condition = g['condition'];
      if (dim == null || need is! num || condition is! num) return null;
      final r = GapReading(
        dimension: dim,
        need: need.toInt(),
        condition: condition.toDouble(),
      );
      if (!(r.cell?.generatesPractice ?? false)) return null;
      gaps.add(r);
    }
    return gaps.isEmpty
        ? null
        : OverviewReading(
            gaps: gaps,
            answers: Map<String, dynamic>.from(answers),
          );
  }
}
