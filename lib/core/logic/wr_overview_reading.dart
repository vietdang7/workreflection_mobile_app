// Bản đọc Tổng quan ở mức 10 tiểu cấu phần, kèm phần lưu để giữ lại bản cũ
// sau "Chưa đúng lắm" (`rules/thresholds.json` → reread_after_disagree, áp
// dụng cho mọi bản đọc của hệ thống) và khối kết luận hợp nhất theo
// `mockup-v586.html` (`uSca`, `pillarNext`) cùng `wr_ui_copy.dart`.

import '../models/wr_content.dart';
import 'wr_gap_matrix.dart';
import 'wr_thresholds.dart';
import 'wr_ui_copy.dart';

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

/// Kết luận Tổng quan chạy ở mức 10 tiểu cấu phần (`mockup-v586.html > uSca`).
/// Dùng [kWrDimNoun] trong câu trần thuật, KHÔNG nhét câu hỏi `DIMLABEL` vào
/// giữa câu.
class OverviewConclusion {
  const OverviewConclusion({
    required this.domDim,
    required this.blockDim,
    required this.sameSpot,
    required this.headline,
    required this.narrative,
    required this.domNeedCount,
    required this.windowDays,
  });

  final ScaDimension? domDim;
  final ScaDimension? blockDim;
  final bool sameSpot;
  final String headline;
  final String narrative;
  final int domNeedCount;
  final int windowDays;
}

OverviewConclusion? buildOverviewConclusion(
  List<GapReading> matrix, {
  int windowDays = kWrRepeatWindowDays,
}) {
  if (matrix.isEmpty) return null;
  final byNeed = [...matrix]
    ..sort((a, b) {
      final c = b.need.compareTo(a.need);
      return c != 0 ? c : a.dimension.index.compareTo(b.dimension.index);
    });
  final dom = byNeed.first.need >= kWrNeedMin ? byNeed.first : null;

  final withCond = matrix.where((r) => r.condition != null).toList()
    ..sort((a, b) {
      final c = a.condition!.compareTo(b.condition!);
      return c != 0 ? c : a.dimension.index.compareTo(b.dimension.index);
    });
  final block = withCond.isEmpty ? null : withCond.first;

  if (dom == null || block == null) return null;
  final sameSpot = dom.dimension == block.dimension;
  final domNoun = kWrDimNoun[dom.dimension.dbValue] ?? '';
  final blockNoun = kWrDimNoun[block.dimension.dbValue] ?? '';

  final headline = sameSpot
      ? 'Chỗ bạn để tâm nhiều nhất và chỗ điều kiện đang cản trở nhiều nhất trùng nhau.'
      : 'Chỗ bạn để tâm nhiều nhất và chỗ điều kiện đang cản trở nhiều nhất không trùng nhau.';
  final narrative = sameSpot
      ? 'Cả hai phía cùng chỉ về $domNoun. Đây là chỗ đáng nhìn kỹ trước.'
      : 'Những gì bạn ghi lại tập trung nhiều nhất ở $domNoun, ${dom.need} lần trong $windowDays ngày. Còn điều kiện đang cản trở rõ nhất lại ở $blockNoun. Chỗ đáng thử trước có thể không phải chỗ bạn đang để tâm.';

  return OverviewConclusion(
    domDim: dom.dimension,
    blockDim: block.dimension,
    sameSpot: sameSpot,
    headline: headline,
    narrative: narrative,
    domNeedCount: dom.need,
    windowDays: windowDays,
  );
}

/// Khối "Đọc hai phía lại thành một" ở màn chi tiết trụ (`mockup-v586.html >
/// pillarNext`).
class PillarCombinedReading {
  const PillarCombinedReading({
    required this.pillarKey,
    required this.topDimension,
    required this.focusLine,
    required this.body,
    required this.suggestsPractice,
    this.difficultyShape,
    this.difficultyDetail,
    this.conditionShape,
  });

  final String pillarKey;
  final ScaDimension topDimension;
  final String focusLine;
  final String body;
  final bool suggestsPractice;

  /// Mô tả hình dạng khó khăn (`kWrPillarDifficulty`), chỉ có khi số câu
  /// chuyện >= [kWrPillarShapeMin] (2).
  final String? difficultyShape;
  final String? difficultyDetail;

  /// Mô tả hình dạng điều kiện (`kWrCondShape`), chỉ có khi trụ có điều kiện
  /// đang cản trở.
  final String? conditionShape;

  static const String eyebrow = 'Đọc hai phía lại thành một';
}

PillarCombinedReading? buildPillarCombinedReading({
  required String pillarKey,
  required List<GapReading> matrix,
  required int storyCount,
  required bool hasDownCondition,
}) {
  final upper = pillarKey.toUpperCase();
  final candidates = [
    for (final g in matrix)
      if (g.dimension.dbValue.startsWith(upper) && g.cell != null) g,
  ]..sort((a, b) {
      final byCell = a.cell!.number.compareTo(b.cell!.number);
      if (byCell != 0) return byCell;
      final byNeed = b.need.compareTo(a.need);
      if (byNeed != 0) return byNeed;
      return (a.condition ?? 99.0).compareTo(b.condition ?? 99.0);
    });

  final top = candidates.firstOrNull;
  if (top == null) return null;

  final noun = kWrDimNoun[top.dimension.dbValue] ?? '';
  final heavyNeed = top.need >= kWrNeedMin;
  final heavyCond = (top.condition ?? 5.0) < kWrConditionWeak;

  final String body;
  if (heavyNeed && heavyCond) {
    body =
        'Hai phía đang nói cùng một chuyện. Bạn ghi lại nhiều lần quanh $noun, và điều kiện ở đó cũng đang cản. Đây là chỗ đáng bắt đầu, vì sửa được phần điều kiện thì phần bạn đang gắng sức sẽ nhẹ đi.';
  } else if (heavyNeed) {
    body =
        'Phía bạn đang nặng hơn. Bạn ghi lại nhiều lần quanh $noun, trong khi điều kiện ở đó không đến nỗi. Chỗ này nghiêng về cách bạn đang xoay xở hơn là về hệ thống, nên một phép thử nhỏ có thể đủ.';
  } else if (heavyCond) {
    body =
        'Phía điều kiện đang nặng hơn. Điều kiện quanh $noun đang cản, nhưng bạn chưa ghi lại nhiều về nó. Có thể bạn đang tránh được, hoặc nó chưa chạm tới việc bạn làm.';
  } else {
    body =
        'Chưa phía nào nặng rõ ở nhóm này. Bạn ghi lại không nhiều quanh $noun, và điều kiện ở đó cũng chưa cản.';
  }

  final diff = storyCount >= kWrPillarShapeMin
      ? kWrPillarDifficulty[upper]
      : null;
  final condShape = hasDownCondition ? kWrCondShape[upper] : null;

  return PillarCombinedReading(
    pillarKey: upper,
    topDimension: top.dimension,
    focusLine: 'Bắt đầu từ $noun.',
    body: body,
    suggestsPractice: top.cell!.generatesPractice,
    difficultyShape: diff?.shape,
    difficultyDetail: diff?.detail,
    conditionShape: condShape,
  );
}
