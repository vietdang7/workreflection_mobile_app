// Ma trận 4 ô theo rules/matrix.json.
//
// Run: flutter test test/core/logic/wr_gap_matrix_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/data/wr_canonical_catalog.dart';
import 'package:workreflection_mobile/core/data/wr_practice_options_loader.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_jd_flag.dart';

final _now = DateTime(2026, 12, 16, 9);

ReflectionEpisode _ep(String code, {int daysAgo = 1}) => ReflectionEpisode(
  userId: 'u1',
  humanMoment: HumanMoment.arrival,
  situationCode: code,
  openedAt: _now.subtract(Duration(days: daysAgo)),
);

/// Câu trả lời 20 câu: mọi câu [base], riêng các tiểu cấu phần trong [dims]
/// chấm [value] cả hai câu.
Map<String, dynamic> _survey(Map<ScaDimension, int> dims, {int base = 4}) => {
  for (final q in kSelfCheckQuestions) q.id: dims[q.dim] ?? base,
};

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('nhãn 10 tiểu cấu phần trùng `rules/sca.json`', () {
    final labels = _json('docs/spec-13-12-2026/rules/sca.json')['labels'] as Map;
    expect({
      for (final e in kWrDimensionQuestion.entries) e.key.dbValue: e.value,
    }, labels);
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  late WrCanonicalCatalog catalog;
  late WrPracticeOptions options;
  setUpAll(() async {
    catalog = await loadWrCanonicalCatalog();
    options = await loadWrPracticeOptions();
  });

  GapReading reading(ScaDimension d, List<GapReading> all) =>
      all.firstWhere((r) => r.dimension == d);

  group('cờ JD', () {
    test('không đổi ô, chỉ đi kèm; Văn hoá luôn chưa đủ dữ liệu', () {
      List<GapReading> read(Map<ScaDimension, JdFlag> flags) => readGapMatrix(
        episodes: [_ep('S1-01'), _ep('S1-04')],
        situations: catalog.situations,
        surveyAnswers: _survey({ScaDimension.s1: 2}),
        now: _now,
        jdFlags: flags,
      );
      final none = read(const {});
      final withJd = read(const {
        ScaDimension.s1: JdFlag.khongCoTrongJd,
        ScaDimension.a1: JdFlag.coTrongJd,
        ScaDimension.c1: JdFlag.coTrongJd,
      });
      for (var i = 0; i < none.length; i++) {
        expect(withJd[i].cell, none[i].cell);
      }
      expect(
        practiceGaps(withJd).map((r) => r.dimension),
        practiceGaps(none).map((r) => r.dimension),
      );
      expect(reading(ScaDimension.s1, withJd).jdFlag, JdFlag.khongCoTrongJd);
      expect(reading(ScaDimension.a1, withJd).jdFlag, JdFlag.coTrongJd);
      expect(reading(ScaDimension.c1, withJd).jdFlag, JdFlag.chuaDuDuLieu);
      expect(reading(ScaDimension.s1, none).jdFlag, JdFlag.chuaDuDuLieu);
    });
  });

  group('xếp ô', () {
    test('đủ bốn ô theo hai trục', () {
      // S1: 2 ghi nhận, điều kiện 2 → ô 1. A3: 3 ghi nhận, điều kiện 4 → ô 2.
      // C2: 1 ghi nhận, điều kiện 3 → ô 3. A1: 0 ghi nhận, điều kiện 4 → ô 4.
      final all = readGapMatrix(
        episodes: [
          _ep('S1-01'),
          _ep('S1-04'),
          for (var i = 0; i < 3; i++) _ep('A3-01'),
          _ep('C2-01'),
        ],
        situations: catalog.situations,
        surveyAnswers: _survey({ScaDimension.s1: 2, ScaDimension.c2: 3}),
        now: _now,
      );
      expect(all, hasLength(10));
      expect(reading(ScaDimension.s1, all).cell, GapCell.realGap);
      expect(reading(ScaDimension.a3, all).cell, GapCell.exploitGap);
      expect(reading(ScaDimension.c2, all).cell, GapCell.watch);
      expect(reading(ScaDimension.a1, all).cell, GapCell.stable);
    });

    test('ngưỡng: 2 ghi nhận là cao, 3,4 điểm là chưa yếu', () {
      expect(
        const GapReading(
          dimension: ScaDimension.s1,
          need: 2,
          condition: 3.4,
        ).cell,
        GapCell.exploitGap,
      );
      expect(
        const GapReading(
          dimension: ScaDimension.s1,
          need: 1,
          condition: 3.39,
        ).cell,
        GapCell.watch,
      );
    });

    test('chưa có khảo sát 20 câu thì chưa xếp ô, không đoán', () {
      final none = readGapMatrix(
        episodes: [_ep('S1-01'), _ep('S1-04')],
        situations: catalog.situations,
        surveyAnswers: null,
        now: _now,
      );
      expect(none.every((r) => r.cell == null), isTrue);
      expect(reading(ScaDimension.s1, none).need, 2);
      final legacy = readGapMatrix(
        episodes: const [],
        situations: catalog.situations,
        surveyAnswers: {for (final q in kLegacySelfCheckQuestions) q.id: 1},
        now: _now,
      );
      expect(legacy.every((r) => r.cell == null), isTrue);
    });
  });

  group('trục nhu cầu', () {
    test('chỉ đếm trong 30 ngày', () {
      final n = needCounts(
        episodes: [_ep('S1-01', daysAgo: 29), _ep('S1-04', daysAgo: 31)],
        situations: catalog.situations,
        now: _now,
      );
      expect(n[ScaDimension.s1], 1);
    });

    test('đếm theo bảng tình huống mới, kể cả tình huống không có cảm xúc', () {
      // S2-06 đổi sang A2 trong bộ 13/12; A2-N1 là tình huống mới.
      final n = needCounts(
        episodes: [_ep('S2-06'), _ep('A2-N1')],
        situations: catalog.situations,
        now: _now,
      );
      expect(n[ScaDimension.a2], 2);
      expect(n[ScaDimension.s2], isNull);
    });

    test('nhóm P, nhóm N và mã lạ không đếm', () {
      final n = needCounts(
        episodes: [_ep('P-11'), _ep('A1-01'), _ep('khong-co'), _ep('other')],
        situations: catalog.situations,
        now: _now,
      );
      expect(n, isEmpty);
    });
  });

  test('thứ tự ưu tiên: ô 1 trước ô 2, rồi nhu cầu, rồi điều kiện yếu hơn', () {
    const r = [
      GapReading(dimension: ScaDimension.a3, need: 5, condition: 4.5),
      GapReading(dimension: ScaDimension.s2, need: 2, condition: 3.0),
      GapReading(dimension: ScaDimension.s1, need: 3, condition: 3.0),
      GapReading(dimension: ScaDimension.c1, need: 3, condition: 2.0),
      GapReading(dimension: ScaDimension.a1, need: 9, condition: 3.0),
      GapReading(dimension: ScaDimension.a2, need: 1, condition: 1.0),
      GapReading(dimension: ScaDimension.c3, need: 4, condition: null),
    ];
    expect(practiceGaps(r).map((g) => g.dimension), [
      ScaDimension.a1,
      ScaDimension.c1,
      ScaDimension.s1,
      ScaDimension.s2,
      ScaDimension.a3,
    ]);
  });

  group('phép thử', () {
    test('asset trùng nguyên văn file của khách, đủ 36 + 21', () {
      for (final n in ['options-cell1.json', 'options-cell2.json']) {
        expect(
          File('assets/spec/$n').readAsStringSync(),
          File('docs/spec-13-12-2026/content/$n').readAsStringSync(),
          reason: n,
        );
      }
      final c1 = _json('docs/spec-13-12-2026/content/options-cell1.json');
      final c2 = _json('docs/spec-13-12-2026/content/options-cell2.json');
      expect(options.cell1.values.expand((l) => l), hasLength(c1['count']));
      expect(
        options.cell2.values.expand((m) => m.values),
        hasLength(c2['count']),
      );
      expect(
        options.branchLabels[GapBranch.availability],
        'Tôi chưa biết là có',
      );
    });

    test('ô 1 lấy bộ của tiểu cấu phần', () {
      const r = GapReading(dimension: ScaDimension.s1, need: 2, condition: 2);
      final o = options.optionsFor(r);
      expect(o, hasLength(3));
      expect(o.first.title, 'Hỏi ai là người chốt');
    });

    test('ô 2 Cấu trúc và Hoạt động: hỏi nhánh trước, rồi lấy đúng nhánh', () {
      const r = GapReading(dimension: ScaDimension.s1, need: 2, condition: 4);
      expect(r.needsBranchQuestion, isTrue);
      expect(options.optionsFor(r), isEmpty);
      final o = options.optionsFor(r, branch: GapBranch.availability);
      expect(o.single.title, 'Tìm nơi làm rõ vai trò');
      expect(o.single.practice, isNotNull);
    });

    test('ô 2 Văn hoá không hỏi nhánh, dùng bộ ô 1', () {
      const r = GapReading(dimension: ScaDimension.c2, need: 2, condition: 4);
      expect(r.needsBranchQuestion, isFalse);
      expect(
        options.optionsFor(r).map((o) => o.title),
        options.cell1['C2']!.map((o) => o.title),
      );
    });

    test('ô 3, ô 4 và chưa xếp ô thì không gợi ý', () {
      for (final r in const [
        GapReading(dimension: ScaDimension.s1, need: 1, condition: 2),
        GapReading(dimension: ScaDimension.s1, need: 0, condition: 5),
        GapReading(dimension: ScaDimension.s1, need: 5, condition: null),
      ]) {
        expect(options.optionsFor(r, branch: GapBranch.usability), isEmpty);
      }
    });
  });

  // ai-layers.json, tầng 2: cờ JD không đổi ô, chỉ tinh chỉnh phép thử.
  group('cờ JD xếp lại phép thử (bảng phân loại nháp)', () {
    List<String> titles(ScaDimension d, JdFlag f, {double condition = 2}) =>
        options
            .optionsFor(
              GapReading(
                dimension: d,
                need: 3,
                condition: condition,
                jdFlag: f,
              ),
            )
            .map((o) => o.title)
            .toList();

    test('mọi tiêu đề trong bảng phân loại có thật trong bộ của khách', () {
      for (final e in kPracticeApproachDraft.entries) {
        final real = options.cell1[e.key]!.map((o) => o.title).toSet();
        for (final t in e.value.keys) {
          expect(real, contains(t), reason: '${e.key}: $t');
        }
        expect(
          kJdScopeDims.map((d) => d.dbValue),
          contains(e.key),
          reason: 'Văn hoá không có cờ JD',
        );
      }
    });

    test('chưa đủ dữ liệu: giữ nguyên thứ tự của khách', () {
      expect(
        titles(ScaDimension.s2, JdFlag.chuaDuDuLieu),
        options.cell1['S2']!.map((o) => o.title),
      );
    });

    test('JD có nói tới: lựa chọn tiếp cận cái đã có lên trước', () {
      expect(titles(ScaDimension.a2, JdFlag.coTrongJd), [
        'Hỏi mốc bắt đầu chung',
        'Hẹn một mốc trao đổi tiến độ',
        'Đặt hai lịch cạnh nhau',
      ]);
    });

    test('JD chưa nói tới: lựa chọn tạo mới lên trước, giữ thứ tự gốc', () {
      expect(titles(ScaDimension.s2, JdFlag.khongCoTrongJd), [
        'Hẹn trước cách làm thử',
        'Ghi lại cách mình đã làm',
        'Hỏi người đã làm trước',
      ]);
    });

    test('không thêm, không bỏ lựa chọn nào', () {
      for (final d in kJdScopeDims) {
        for (final f in JdFlag.values) {
          expect(
            titles(d, f).toSet(),
            options.cell1[d.dbValue]!.map((o) => o.title).toSet(),
          );
        }
      }
    });

    test('ô 2 vẫn theo nhánh người dùng chọn, cờ JD không chen vào', () {
      const r = GapReading(
        dimension: ScaDimension.s1,
        need: 3,
        condition: 4,
        jdFlag: JdFlag.khongCoTrongJd,
      );
      expect(
        options.optionsFor(r, branch: GapBranch.availability).single.title,
        'Tìm nơi làm rõ vai trò',
      );
    });
  });
}
