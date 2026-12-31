import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/wr_insight_log_store.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_insight_rules.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';
import 'package:workreflection_mobile/core/logic/wr_voice_check.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';

void main() {
  late WrInsightTemplateSet templates;
  final now = DateTime(2026, 12, 28, 9);

  setUpAll(() {
    final json =
        jsonDecode(
              File('assets/spec/insight-templates.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    templates = WrInsightTemplateSet.fromJson(json);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('assets/spec/insight-templates.json đủ 22 mẫu và đúng 4 dải điều kiện', () {
    expect(templates.slots, hasLength(22));
    expect(templates.slots.where((s) => s.cell == 1), hasLength(10));
    expect(templates.slots.where((s) => s.cell == 2), hasLength(10));
    expect(templates.slots.where((s) => s.cell == 3), hasLength(1));
    expect(templates.slots.where((s) => s.cell == 4), hasLength(1));

    expect(
      templates.phraseFor(WrConditionBand.nangDo),
      'đang hỗ trợ khá tốt',
    );
    expect(
      templates.phraseFor(WrConditionBand.nangDoChuaDeu),
      'chưa hỗ trợ nhất quán',
    );
    expect(templates.phraseFor(WrConditionBand.thatThuong), 'còn thất thường');
    expect(templates.phraseFor(WrConditionBand.canTro), 'đang gây trở ngại');

    for (final b in WrConditionBand.values) {
      expect(templates.phraseFor(b), isNot(contains('nâng đỡ chưa đều')));
    }
  });

  test('cả 22 mẫu điền với cả 4 dải đều không còn biến rỗng và đạt wrVoiceOk', () {
    for (final dim in kWrMatrixDimensions) {
      for (final cell in [1, 2, 3, 4]) {
        for (final band in WrConditionBand.values) {
          final filled = fillInsightTemplate(
            templates: templates,
            cell: cell,
            dim: dim,
            band: band,
          );
          expect(filled, isNotNull, reason: 'o$cell/${dim.dbValue}/${band.key}');
          expect(filled!, isNot(contains('{')));
          expect(filled, isNot(contains('}')));
          expect(filled, isNot(contains('nâng đỡ chưa đều')));
          expect(
            wrVoiceOk(filled),
            isTrue,
            reason:
                'Vi phạm văn phong o$cell/${dim.dbValue}/${band.key}: ${wrVoiceViolations(filled)}',
          );
        }
      }
    }
  });

  test('thiếu khảo sát 20 câu thì không sinh nhận định điều kiện', () {
    final res = generateWrInsights(
      matrix: const [
        GapReading(dimension: ScaDimension.s1, need: 3, condition: 2.0),
      ],
      templates: templates,
      hasCompleteSurvey: false,
      surveyTakenAt: null,
      now: now,
      validEntriesCount: 3,
      hasPendingLabelQueue: false,
    );
    expect(res.insights, isEmpty);
    expect(res.surveyMissing, isTrue);
    expect(res.newLogEntries, isEmpty);
  });

  test('khảo sát quá 92 ngày bị chặn; đúng 92 ngày vẫn chạy bình thường', () {
    const matrix = [
      GapReading(dimension: ScaDimension.s1, need: 2, condition: 2.0),
    ];
    final stale = generateWrInsights(
      matrix: matrix,
      templates: templates,
      hasCompleteSurvey: true,
      surveyTakenAt: now.subtract(const Duration(days: 93)),
      now: now,
      validEntriesCount: 2,
      hasPendingLabelQueue: false,
    );
    expect(stale.insights, isEmpty);
    expect(stale.surveyStale, isTrue);

    final fresh = generateWrInsights(
      matrix: matrix,
      templates: templates,
      hasCompleteSurvey: true,
      surveyTakenAt: now.subtract(const Duration(days: 92)),
      now: now,
      validEntriesCount: 2,
      hasPendingLabelQueue: false,
    );
    expect(fresh.insights, hasLength(1));
    expect(fresh.surveyStale, isFalse);
  });

  test('Ô 3 bị chặn khi còn hàng chờ nhãn hoặc check-in chưa phân loại; Ô 1/2/4 vẫn sinh', () {
    const matrix = [
      GapReading(dimension: ScaDimension.s1, need: 3, condition: 2.0), // O1
      GapReading(dimension: ScaDimension.s2, need: 2, condition: 4.5), // O2
      GapReading(dimension: ScaDimension.s3, need: 0, condition: 2.0), // O3
      GapReading(dimension: ScaDimension.c1, need: 0, condition: 4.5), // O4
    ];

    final pending = generateWrInsights(
      matrix: matrix,
      templates: templates,
      hasCompleteSurvey: true,
      surveyTakenAt: now.subtract(const Duration(days: 5)),
      now: now,
      validEntriesCount: 5,
      hasPendingLabelQueue: true,
    );
    expect(pending.insights.map((i) => i.dim), [
      ScaDimension.s1,
      ScaDimension.s2,
      ScaDimension.c1,
    ]);
    expect(
      pending.skipped.singleWhere((s) => s.dim == ScaDimension.s3).isCell3PendingBlocked,
      isTrue,
    );

    final unclassified = generateWrInsights(
      matrix: matrix,
      templates: templates,
      hasCompleteSurvey: true,
      surveyTakenAt: now.subtract(const Duration(days: 5)),
      now: now,
      validEntriesCount: 5,
      hasPendingLabelQueue: false,
      hasUnclassifiedCheckin: true,
    );
    expect(
      unclassified.insights.any((i) => i.cell == GapCell.watch),
      isFalse,
    );
  });

  test('chưa thêm đủ kWrInsightRefreshMin (3) ghi nhận thì dùng lại bản cũ', () {
    const matrix = [
      GapReading(dimension: ScaDimension.s1, need: 3, condition: 2.0),
    ];
    final first = generateWrInsights(
      matrix: matrix,
      templates: templates,
      hasCompleteSurvey: true,
      surveyTakenAt: now.subtract(const Duration(days: 2)),
      now: now,
      validEntriesCount: 4,
      hasPendingLabelQueue: false,
    );
    expect(first.insights, hasLength(1));
    expect(first.newLogEntries, hasLength(1));

    // Chỉ thêm 2 ghi nhận (< 3) -> dùng lại, không ghi log mới.
    final second = generateWrInsights(
      matrix: matrix,
      templates: templates,
      hasCompleteSurvey: true,
      surveyTakenAt: now.subtract(const Duration(days: 2)),
      now: now.add(const Duration(days: 1)),
      validEntriesCount: 4 + kWrInsightRefreshMin - 1,
      hasPendingLabelQueue: false,
      historyLog: first.newLogEntries,
      previousInsights: first.insights,
    );
    expect(second.insights, hasLength(1));
    expect(second.insights.first.title, first.insights.first.title);
    expect(second.newLogEntries, isEmpty);

    // Đủ 3 ghi nhận mới -> sinh lại và ghi log mới.
    final third = generateWrInsights(
      matrix: matrix,
      templates: templates,
      hasCompleteSurvey: true,
      surveyTakenAt: now.subtract(const Duration(days: 2)),
      now: now.add(const Duration(days: 2)),
      validEntriesCount: 4 + kWrInsightRefreshMin,
      hasPendingLabelQueue: false,
      historyLog: first.newLogEntries,
    );
    expect(third.newLogEntries, hasLength(1));
    expect(third.newLogEntries.first.validEntriesCount, 4 + kWrInsightRefreshMin);
  });

  // `insight-templates.json > _gop_o3_o4` (INS-1, 30/12/2026).
  group('gộp ô 3 và ô 4', () {
    WrInsightGenerationResult run(
      List<GapReading> matrix, {
      List<WrInsightLogEntry> log = const [],
      List<WrInsightItem> previous = const [],
    }) => generateWrInsights(
      matrix: matrix,
      templates: templates,
      hasCompleteSurvey: true,
      surveyTakenAt: now.subtract(const Duration(days: 1)),
      now: now,
      validEntriesCount: 0,
      hasPendingLabelQueue: false,
      historyLog: log,
      previousInsights: previous,
    );

    final allQuiet = [
      for (final d in kWrMatrixDimensions)
        GapReading(dimension: d, need: 0, condition: 4.5),
    ];

    test('có khảo sát, chưa ghi nhận nào: một thẻ, không phải mười', () {
      final r = run(allQuiet);
      expect(r.insights, hasLength(1));
      final card = r.insights.single;
      expect(card.id, 'ins-o4');
      expect(card.groupedDims, kWrMatrixDimensions);
      expect(
        card.body,
        contains(
          'sự rõ ràng của vai trò và phạm vi, cách công việc được phối hợp và '
          '8 chỗ khác đang hỗ trợ khá tốt',
        ),
      );
      // Lịch sử vẫn ghi cho TỪNG tiểu cấu phần.
      expect(r.newLogEntries.map((l) => l.dim), [
        for (final d in kWrMatrixDimensions) d.dbValue,
      ]);
    });

    test('mở lại khi dữ liệu chưa đổi: vẫn một thẻ, không ghi thêm log', () {
      final first = run(allQuiet);
      for (final previous in [first.insights, const <WrInsightItem>[]]) {
        final again = run(
          allQuiet,
          log: first.newLogEntries,
          previous: previous,
        );
        expect(again.insights.single.body, first.insights.single.body);
        expect(again.newLogEntries, isEmpty);
      }
    });

    test('hai dải khác nhau thì nói cả hai, không gán một dải cho cả nhóm', () {
      final r = run([
        for (final (i, d) in kWrMatrixDimensions.indexed)
          GapReading(dimension: d, need: 0, condition: i == 0 ? 3.7 : 4.5),
      ]);
      expect(
        r.insights.single.body,
        contains('đang hỗ trợ khá tốt, có chỗ chưa hỗ trợ nhất quán'),
      );
    });

    test('ô 1 vẫn mỗi tiểu cấu phần một thẻ, đứng trước thẻ gộp', () {
      final r = run(const [
        GapReading(dimension: ScaDimension.s1, need: 0, condition: 4.5),
        GapReading(dimension: ScaDimension.s2, need: 3, condition: 2.0),
        GapReading(dimension: ScaDimension.s3, need: 4, condition: 2.0),
        GapReading(dimension: ScaDimension.c1, need: 0, condition: 2.0),
        GapReading(dimension: ScaDimension.c2, need: 0, condition: 2.0),
      ]);
      expect(r.insights.map((i) => i.id), [
        'ins-S3',
        'ins-S2',
        'ins-o3',
        'ins-o4',
      ]);
    });

    test('mọi cách trộn dải đều qua kiểm văn phong', () {
      for (final cell in [3, 4]) {
        for (final a in WrConditionBand.values) {
          for (final b in WrConditionBand.values) {
            for (var n = 1; n <= kWrMatrixDimensions.length; n++) {
              expect(
                fillSharedInsightTemplate(
                  templates: templates,
                  cell: cell,
                  parts: [
                    for (var i = 0; i < n; i++)
                      (dim: kWrMatrixDimensions[i], band: i.isEven ? a : b),
                  ],
                ),
                isNotNull,
                reason: 'o$cell ${a.key}/${b.key} n=$n',
              );
            }
          }
        }
      }
    });
  });

  test('WrInsightLogStore lưu và đọc lại đầy đủ trường lịch sử', () async {
    final entry = WrInsightLogEntry(
      templateId: 'o1/S1',
      cell: 1,
      dim: 'S1',
      conditionBand: WrConditionBand.canTro.key,
      validEntriesCount: 5,
      ruleVersion: kWrInsightRuleVersion,
      generatedAt: now,
    );
    await WrInsightLogStore.append('user-1', [entry]);
    final loaded = await WrInsightLogStore.load('user-1');
    expect(loaded, hasLength(1));
    expect(loaded.single.templateId, 'o1/S1');
    expect(loaded.single.cell, 1);
    expect(loaded.single.dim, 'S1');
    expect(loaded.single.conditionBand, 'can_tro');
    expect(loaded.single.validEntriesCount, 5);
    expect(loaded.single.ruleVersion, kWrInsightRuleVersion);
  });
}
