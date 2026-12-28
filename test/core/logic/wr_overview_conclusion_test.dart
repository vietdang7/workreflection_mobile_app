import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/data/wr_canonical_catalog.dart';
import 'package:workreflection_mobile/core/logic/wr_experience_reading.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_insight_rules.dart';
import 'package:workreflection_mobile/core/logic/wr_overview_reading.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';
import 'package:workreflection_mobile/core/logic/wr_ui_copy.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late WrCanonicalCatalog catalog;
  final now = DateTime(2026, 12, 28, 9);

  setUpAll(() async {
    catalog = await loadWrCanonicalCatalog();
  });

  ReflectionEpisode ep(String id, String code, {int daysAgo = 2}) =>
      ReflectionEpisode(
        id: id,
        userId: 'u1',
        humanMoment: HumanMoment.arrival,
        situationCode: code,
        openedAt: now.subtract(Duration(days: daysAgo)),
      );

  test('needCounts cửa sổ 30 ngày loại P, N và ghi nhận bị từ chối nhãn', () {
    final counts = needCounts(
      episodes: [
        ep('e1', 'S1-01', daysAgo: 10),
        ep('e2', 'S1-04', daysAgo: 29),
        ep('e3', 'S1-01', daysAgo: 31), // quá 30 ngày
        ep('e4', 'S1-01', daysAgo: 2), // bị từ chối
        ep('e5', 'P-11', daysAgo: 2), // nhóm P
        ep('e6', 'A1-01', daysAgo: 2), // nhóm N
      ],
      situations: catalog.situations,
      now: now,
      rejectedIds: {'e4'},
    );
    expect(counts[ScaDimension.s1], 2);
    expect(counts.length, 1);
  });

  test('buildOverviewConclusion kết luận ở mức 10 tiểu cấu phần với kWrDimNoun', () {
    const sameMatrix = [
      GapReading(dimension: ScaDimension.s1, need: 3, condition: 2.0),
      GapReading(dimension: ScaDimension.c1, need: 0, condition: 4.5),
    ];
    final same = buildOverviewConclusion(sameMatrix)!;
    expect(same.sameSpot, isTrue);
    expect(same.narrative, contains(kWrDimNoun['S1']!));
    expect(same.narrative, isNot(contains(kWrDimensionQuestion[ScaDimension.s1]!)));

    const diffMatrix = [
      GapReading(dimension: ScaDimension.s1, need: 4, condition: 4.5),
      GapReading(dimension: ScaDimension.c3, need: 1, condition: 1.8),
    ];
    final diff = buildOverviewConclusion(diffMatrix)!;
    expect(diff.sameSpot, isFalse);
    expect(diff.narrative, contains(kWrDimNoun['S1']!));
    expect(diff.narrative, contains(kWrDimNoun['C3']!));
    expect(diff.narrative, contains('$kWrRepeatWindowDays ngày'));
  });

  test('buildPillarCombinedReading cổng kWrPillarShapeMin=2 và kWrCondShape', () {
    const matrix = [
      GapReading(dimension: ScaDimension.s1, need: 3, condition: 2.0),
      GapReading(dimension: ScaDimension.s2, need: 0, condition: 4.0),
    ];
    final oneStory = buildPillarCombinedReading(
      pillarKey: 'S',
      matrix: matrix,
      storyCount: 1,
      hasDownCondition: true,
    )!;
    expect(oneStory.difficultyShape, isNull);
    expect(oneStory.conditionShape, kWrCondShape['S']);
    expect(oneStory.focusLine, contains(kWrDimNoun['S1']!));
    expect(oneStory.suggestsPractice, isTrue);
    expect(PillarCombinedReading.eyebrow, 'Đọc hai phía lại thành một');

    final twoStories = buildPillarCombinedReading(
      pillarKey: 'S',
      matrix: matrix,
      storyCount: kWrPillarShapeMin,
      hasDownCondition: false,
    )!;
    expect(twoStories.difficultyShape, kWrPillarDifficulty['S']!.shape);
    expect(twoStories.conditionShape, isNull);
  });

  test('wrGrpLeadFor trả về đúng câu dẫn của kWrGrpLead', () {
    expect(wrGrpLeadFor('Đang nâng đỡ'), kWrGrpLead['Đang nâng đỡ']);
    expect(wrGrpLeadFor('Thất thường'), kWrGrpLead['Thất thường']);
    expect(wrGrpLeadFor('Đang cản trở'), kWrGrpLead['Đang cản trở']);
  });

  test('wrPillarDifficultyFor chặn khi dưới kWrPillarShapeMin', () {
    expect(wrPillarDifficultyFor(SelfCheckPillar.c, 1), isNull);
    expect(
      wrPillarDifficultyFor(SelfCheckPillar.c, 2)?.shape,
      kWrPillarDifficulty['C']!.shape,
    );
  });

  test('4 dải điều kiện tuyệt đối không chứa cụm cũ "nâng đỡ chưa đều"', () {
    for (final b in WrConditionBand.values) {
      expect(b.defaultPhrase, isNot(contains('nâng đỡ chưa đều')));
    }
  });
}
