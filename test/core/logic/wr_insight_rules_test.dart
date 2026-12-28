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
