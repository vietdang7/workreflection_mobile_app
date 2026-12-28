// "Diễn giải sâu & xu hướng" — ba lớp cho mỗi trụ.
//
// Nguồn: WorkReflection_Changelog_20260824.docx §7.
//
// Run: flutter test test/core/logic/wr_sca_deep_dive_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_sca_deep_dive.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/logic/wr_ui_copy.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

final _now = DateTime(2026, 8, 25, 10);

ScaSelfCheckResponse _check({
  required DateTime at,
  double s = 3.0,
  double c = 3.0,
  double a = 3.0,
}) => ScaSelfCheckResponse(
  userId: 'u1',
  answers: const {},
  takenAt: at,
  structureScore: s,
  cultureScore: c,
  activityScore: a,
);

ReflectionEpisode _ep(String code, DateTime openedAt) => ReflectionEpisode(
  userId: 'u1',
  humanMoment: HumanMoment.confusion,
  situationCode: code,
  openedAt: openedAt,
);

const _situations = <WrSituation>[
  WrSituation(
    code: 'S1-01',
    text: 'Vai trò chưa rõ',
    scaDimension: ScaDimension.s1,
    groupCode: 'S1',
    pillarCode: 'S',
    subgroup: 'S1',
    mood: 'foggy',
    valence: WrValence.thachThuc,
    wave: 1,
  ),
  WrSituation(
    code: 'C2-01',
    text: 'Không dám nói',
    scaDimension: ScaDimension.c2,
    groupCode: 'C2',
    pillarCode: 'C',
    subgroup: 'C2',
    mood: 'stress',
    valence: WrValence.thachThuc,
    wave: 1,
  ),
  WrSituation(
    code: 'A3-01',
    text: 'Việc bị cắt ngang',
    scaDimension: ScaDimension.a3,
    groupCode: 'A3',
    pillarCode: 'A',
    subgroup: 'A3',
    mood: 'tired',
    valence: WrValence.thachThuc,
    wave: 1,
  ),
];

void main() {
  group('Lớp 1 · mức điểm dùng chung với màn Kết quả', () {
    // Script `pillarLevelText`: >=3 / >=2 trên thang 0–4 (LIKERT lưu theo
    // chỉ số). App lưu thang 1–5 (chỉ số + 1), nên ngưỡng là 4.0 / 3.0.
    test('ba mức theo condition_bands (đặc tả 13/12/2026): 4.2 / 3.4', () {
      expect(scaPillarStatus(4.2), ScaPillarStatus.developing);
      expect(scaPillarStatus(4.19), ScaPillarStatus.needsAttention);
      expect(scaPillarStatus(4.0), ScaPillarStatus.needsAttention);
      expect(scaPillarStatus(3.4), ScaPillarStatus.needsAttention);
      expect(scaPillarStatus(3.39), ScaPillarStatus.priority);
      expect(scaPillarStatus(3.0), ScaPillarStatus.priority);
      expect(scaPillarStatus(2.5), ScaPillarStatus.priority);
    });

    test('mức LIKERT đều cả trụ rơi vào dải nào', () {
      // "Luôn luôn" (5) đều cả trụ là mức cao nhất.
      expect(scaPillarStatus(5), ScaPillarStatus.developing);
      // "Thường xuyên" (4) đều cả trụ chưa tới 4.2: nâng đỡ nhưng chưa đều.
      expect(scaPillarStatus(4), ScaPillarStatus.needsAttention);
      // "Đôi khi" (3) đều cả trụ dưới 3.4: điều kiện yếu.
      expect(scaPillarStatus(3), ScaPillarStatus.priority);
    });

    test('câu đối chiếu của script theo từng trụ', () {
      final counts = {
        SelfCheckPillar.s: 0,
        SelfCheckPillar.c: 5,
        SelfCheckPillar.a: 2,
      };
      expect(
        scaScriptPatternText(
          pillar: SelfCheckPillar.s,
          status: ScaPillarStatus.priority,
          counts: counts,
        ),
        startsWith('Chưa có đủ tín hiệu'),
      );
      // Trụ nổi trội, tự chấm mức giữa: script vẫn coi là "mức tốt".
      expect(
        scaScriptPatternText(
          pillar: SelfCheckPillar.c,
          status: ScaPillarStatus.needsAttention,
          counts: counts,
        ),
        startsWith('Bạn tự đánh giá phần này chưa hỗ trợ nhất quán, nhưng'),
      );
      expect(
        scaScriptPatternText(
          pillar: SelfCheckPillar.c,
          status: ScaPillarStatus.priority,
          counts: counts,
        ),
        contains('Hai nguồn dữ liệu đang xác nhận lẫn nhau.'),
      );
      expect(
        scaScriptPatternText(
          pillar: SelfCheckPillar.a,
          status: ScaPillarStatus.developing,
          counts: counts,
        ),
        'Nhóm này xuất hiện 2 lần trong những lần nhìn lại gần đây, chưa phải nhóm '
        'chiếm ưu thế nhất.',
      );
    });

    test('trụ nổi trội theo script: hoà thì theo thứ tự S · C · A', () {
      expect(
        scriptDominantPillar({
          SelfCheckPillar.s: 2,
          SelfCheckPillar.c: 2,
          SelfCheckPillar.a: 1,
        }),
        SelfCheckPillar.s,
      );
      expect(scriptDominantPillar(const {}), isNull);
    });

    test('nhãn đúng bộ khách chốt ở A7', () {
      expect(ScaPillarStatus.developing.label, 'Đang nâng đỡ bạn');
      expect(ScaPillarStatus.needsAttention.label, 'Nâng đỡ nhưng chưa đều');
      expect(ScaPillarStatus.priority.label, 'Đang cản trở');
    });

    // Nhãn mức giữa mang sẵn một dấu phẩy, nên dạng nhúng giữa câu KHÔNG được
    // là `label.toLowerCase()` — nếu là, câu "tự đánh giá ổn, còn dư địa, vừa
    // là nơi…" vỡ thành hai mệnh đề rời.
    test('dạng nhúng giữa câu không mang dấu phẩy', () {
      for (final s in ScaPillarStatus.values) {
        expect(s.inlineLabel.contains(','), isFalse, reason: s.name);
        expect(s.inlineLabel, s.inlineLabel.toLowerCase(), reason: s.name);
      }
      expect(ScaPillarStatus.needsAttention.inlineLabel, 'chưa hỗ trợ nhất quán');
    });

    // "Ổn, còn dư địa" không phải lời tự nhận là ổn — gộp nó vào nhóm ổn thì
    // câu lệch pha sẽ bịa lại lời người dùng.
    test('chỉ mức cao nhất mới được coi là tự đánh giá ổn', () {
      expect(ScaPillarStatus.developing.isReassuring, isTrue);
      expect(ScaPillarStatus.needsAttention.isReassuring, isFalse);
      expect(ScaPillarStatus.priority.isReassuring, isFalse);
    });
  });

  group('Lớp 2 · xu hướng so với lần Self-Check trước', () {
    final prev = _check(at: DateTime(2026, 7, 20), s: 3.0);

    test('chưa có lần trước thì không có câu nào', () {
      expect(
        scaTrendText(pillar: SelfCheckPillar.s, score: 3.0, previous: null),
        isNull,
      );
    });

    test('chênh dưới 0.15 là gần như không đổi, kèm ngày lần trước', () {
      expect(
        scaTrendText(pillar: SelfCheckPillar.s, score: 3.1, previous: prev),
        'Gần như không đổi so với lần trước (20/07/2026).',
      );
    });

    test('tăng và giảm nói đúng chiều', () {
      expect(
        scaTrendText(pillar: SelfCheckPillar.s, score: 3.6, previous: prev),
        'Tăng nhẹ so với lần trước (20/07/2026).',
      );
      expect(
        scaTrendText(pillar: SelfCheckPillar.s, score: 2.4, previous: prev),
        'Giảm nhẹ so với lần trước (20/07/2026).',
      );
    });

    test('lần trước thiếu điểm trụ đó thì im lặng, không so bừa với 0', () {
      final noScore = ScaSelfCheckResponse(
        userId: 'u1',
        answers: const {},
        takenAt: DateTime(2026, 7, 20),
      );
      expect(
        scaTrendText(pillar: SelfCheckPillar.s, score: 3.0, previous: noScore),
        isNull,
      );
    });

    test('ngày luôn có hai chữ số', () {
      expect(scaDateLabel(DateTime(2026, 1, 5)), '05/01/2026');
    });
  });

  group('Lớp 3 · cửa sổ 30 ngày lịch', () {
    // §7 ghi rõ đây là chỗ mockup làm sai: mockup đếm 30 MỤC gần nhất, còn chữ
    // trên màn thì nói 30 NGÀY.
    test('lấy đúng 30 ngày lịch, không lấy 30 mục gần nhất', () {
      final episodes = [
        for (var i = 0; i < 40; i++)
          _ep('S1-01', _now.subtract(Duration(days: i))),
      ];
      final window = episodesWithinDays(episodes, now: _now);
      expect(window.length, kScaPatternWindowDays);
    });

    test('mốc cắt tính theo ngày, hôm nay là ngày thứ nhất', () {
      final episodes = [
        _ep('S1-01', _now),
        _ep('S1-01', _now.subtract(const Duration(days: 29))),
        _ep('S1-01', _now.subtract(const Duration(days: 30))),
      ];
      expect(episodesWithinDays(episodes, now: _now).length, 2);
    });

    test('Episode không có ngày thì bị loại, không đội lốt lượt vừa xong', () {
      final episodes = [
        const ReflectionEpisode(
          userId: 'u1',
          humanMoment: HumanMoment.confusion,
          situationCode: 'S1-01',
        ),
        _ep('S1-01', _now),
      ];
      expect(episodesWithinDays(episodes, now: _now).length, 1);
    });
  });

  group('Lớp 3 · đếm và tìm nhóm nổi bật', () {
    test('đếm theo lượt, chọn lại cùng tình huống vẫn là nhiều lượt', () {
      final counts = pillarPatternCounts(
        [
          _ep('C2-01', _now),
          _ep('C2-01', _now.subtract(const Duration(days: 1))),
          _ep('C2-01', _now.subtract(const Duration(days: 2))),
          _ep('S1-01', _now.subtract(const Duration(days: 3))),
        ],
        _situations,
        now: _now,
      );
      expect(counts[SelfCheckPillar.c], 3);
      expect(counts[SelfCheckPillar.s], 1);
      expect(counts[SelfCheckPillar.a], 0);
    });

    test('lượt ngoài cửa sổ không được đếm', () {
      final counts = pillarPatternCounts(
        [
          _ep('C2-01', _now),
          _ep('C2-01', _now.subtract(const Duration(days: 45))),
        ],
        _situations,
        now: _now,
      );
      expect(counts[SelfCheckPillar.c], 1);
    });

    test('mã lạ không thuộc thư viện thì bỏ qua, không nhét vào trụ nào', () {
      final counts = pillarPatternCounts(
        [_ep('X9-99', _now)],
        _situations,
        now: _now,
      );
      expect(counts.values.every((v) => v == 0), isTrue);
    });

    test('nhóm nổi bật là nhóm nhiều lượt nhất', () {
      expect(
        dominantPatternPillar(const {
          SelfCheckPillar.s: 1,
          SelfCheckPillar.c: 4,
          SelfCheckPillar.a: 2,
        }),
        SelfCheckPillar.c,
      );
    });

    test('hoà thì không có nhóm nổi bật', () {
      expect(
        dominantPatternPillar(const {
          SelfCheckPillar.s: 3,
          SelfCheckPillar.c: 3,
          SelfCheckPillar.a: 0,
        }),
        isNull,
      );
    });

    test('chưa có lượt nào thì không có nhóm nổi bật', () {
      expect(
        dominantPatternPillar(const {
          SelfCheckPillar.s: 0,
          SelfCheckPillar.c: 0,
          SelfCheckPillar.a: 0,
        }),
        isNull,
      );
    });
  });

  // Nhóm test của `scaPatternText` ĐÃ BỎ cùng với chính hàm đó.
  //
  // `DienGiaiSau v2` §1.3: ba câu đối chiếu pattern theo trụ lặp lại nguyên si
  // Career Snapshot và nói gần như giống hệt nhau ba lần. Điều chúng nói đúng —
  // chỗ lệch pha giữa tự đánh giá và tần suất — nay do khối chính nói đúng MỘT
  // lần, ở bậc R3 của thang ưu tiên, và được khoá trong
  // `wr_deep_interpretation_test.dart`.

  group('Ghép cả màn', () {
    test('chưa làm Self-Check lần nào thì không dựng thẻ nào', () {
      expect(
        buildScaDeepDive(
          history: const [],
          episodes: const [],
          situations: _situations,
          now: _now,
        ),
        isEmpty,
      );
    });

    test('lần trả lời thiếu điểm không được tính là một lần', () {
      final history = [
        ScaSelfCheckResponse(
          userId: 'u1',
          answers: const {},
          takenAt: DateTime(2026, 8, 20),
        ),
      ];
      expect(
        buildScaDeepDive(
          history: history,
          episodes: const [],
          situations: _situations,
          now: _now,
        ),
        isEmpty,
      );
    });

    test('đủ ba trụ, đúng thứ tự S · C · A, lấy điểm của lần mới nhất', () {
      final history = [
        _check(at: DateTime(2026, 7, 1), s: 2.0, c: 2.0, a: 2.0),
        _check(at: DateTime(2026, 8, 20), s: 4.4, c: 3.0, a: 2.0),
      ];
      final pillars = buildScaDeepDive(
        history: history,
        episodes: const [],
        situations: _situations,
        now: _now,
      );

      expect(pillars.map((p) => p.pillar).toList(), SelfCheckPillar.values);
      expect(pillars[0].score, 4.4);
      expect(pillars[0].status, ScaPillarStatus.developing);
      // Lần mới nhất là 20/08, lần trước là 01/07 — cả ba trụ đều tăng.
      expect(pillars[0].trendText, contains('01/07/2026'));
      expect(pillars[0].trendText, contains('Tăng nhẹ'));
    });

    test('lịch sử không sắp sẵn vẫn nhận đúng đâu là lần mới nhất', () {
      final history = [
        _check(at: DateTime(2026, 8, 20), s: 4.0),
        _check(at: DateTime(2026, 7, 1), s: 2.0),
      ];
      final reversed = history.reversed.toList();
      expect(
        buildScaDeepDive(
          history: reversed,
          episodes: const [],
          situations: _situations,
          now: _now,
        ).first.score,
        4.0,
      );
    });

    test('mỗi trụ đều có câu Lớp 3, kể cả trụ không có lượt nào', () {
      final pillars = buildScaDeepDive(
        history: [_check(at: DateTime(2026, 8, 20), s: 4.5, c: 4.5, a: 4.5)],
        episodes: [
          for (var i = 0; i < 4; i++)
            _ep('C2-01', _now.subtract(Duration(days: i))),
        ],
        situations: _situations,
        now: _now,
      );

      final c = pillars.firstWhere((p) => p.pillar == SelfCheckPillar.c);
      expect(c.isDominant, isTrue);
      expect(c.patternCount, 4);

      final s = pillars.firstWhere((p) => p.pillar == SelfCheckPillar.s);
      expect(s.isDominant, isFalse);
      expect(s.patternCount, 0);
      // Câu xu hướng là thứ duy nhất còn lại trong thẻ, và nó phải luôn có chữ.
      for (final p in pillars) {
        expect(
          (p.trendText ?? kScaNoTrendText).trim(),
          isNotEmpty,
          reason: p.pillar.name,
        );
      }
    });

    test('chú thích cuối màn nói đúng cửa sổ và ngày lần trước', () {
      expect(scaDeepDiveFootnote(null), contains('chưa có'));
      expect(
        scaDeepDiveFootnote(_check(at: DateTime(2026, 7, 20))),
        contains('20/07/2026'),
      );
      expect(scaDeepDiveFootnote(null), contains('30 ngày'));
    });
  });

  // ── Khung "Lệch pha tự nhận thức" — §9, khung thứ ba của Insight ─────────
  //
  // Câu này dựng ở đây chứ không ở `wr_career_memory_rules.dart`: §9 nói thẳng
  // "tái dùng logic đã có ở Diễn giải sâu", và tính lại bên kia là dựng nguồn
  // sự thật thứ hai cho cùng một chênh lệch.

  group('selfAwarenessGapNarrative', () {
    List<ReflectionEpisode> fourCulture() => [
      for (var i = 0; i < 4; i++)
        _ep('C2-01', _now.subtract(Duration(days: i + 1))),
    ];

    test('tự chấm là ổn nhưng quay lại nhiều nhất → có câu', () {
      final text = selfAwarenessGapNarrative(
        history: [_check(at: _now.subtract(const Duration(days: 3)), c: 4.2)],
        episodes: fourCulture(),
        situations: _situations,
        now: _now,
      );

      expect(text, isNotNull);
      expect(text, contains('4 lần'));
      expect(text, contains(ScaPillarStatus.developing.inlineLabel));
    });

    test('tự chấm đã thấp thì KHÔNG phải lệch pha', () {
      // Hai nguồn xác nhận lẫn nhau không phải một Insight — đó là điều người
      // dùng đã biết.
      expect(
        selfAwarenessGapNarrative(
          history: [_check(at: _now, c: 2.0)],
          episodes: fourCulture(),
          situations: _situations,
          now: _now,
        ),
        isNull,
      );
    });

    test('chưa từng tự đánh giá thì im lặng', () {
      // §9: điều kiện kích hoạt là "có CẢ dữ liệu Self-Check lẫn Reflection".
      expect(
        selfAwarenessGapNarrative(
          history: const [],
          episodes: fourCulture(),
          situations: _situations,
          now: _now,
        ),
        isNull,
      );
    });

    test('không có nhóm nào chiếm ưu thế thì im lặng', () {
      expect(
        selfAwarenessGapNarrative(
          history: [_check(at: _now, c: 4.2, s: 4.2)],
          episodes: [
            _ep('C2-01', _now.subtract(const Duration(days: 1))),
            _ep('S1-01', _now.subtract(const Duration(days: 2))),
          ],
          situations: _situations,
          now: _now,
        ),
        isNull,
      );
    });

    test('chỉ đếm trong cửa sổ 30 ngày', () {
      expect(
        selfAwarenessGapNarrative(
          history: [_check(at: _now, c: 4.2)],
          episodes: [
            for (var i = 0; i < 4; i++)
              _ep('C2-01', _now.subtract(Duration(days: 60 + i))),
          ],
          situations: _situations,
          now: _now,
        ),
        isNull,
      );
    });
  });

  group('đồng bộ đặc tả 25/12/2026', () {
    test('kWrScaDimLabels khớp rules/sca.json và không xưng tôi/chúng ta', () {
      final sca =
          jsonDecode(
                File('docs/spec-13-12-2026/rules/sca.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final labels = Map<String, String>.from(sca['labels'] as Map);
      expect(kWrScaDimLabels, labels);
      final toi = RegExp(r'(?<![\p{L}])tôi(?![\p{L}])', unicode: true);
      final chungTa = RegExp(
        r'(?<![\p{L}])chúng ta(?![\p{L}])',
        unicode: true,
      );
      for (final entry in kWrScaDimLabels.entries) {
        final lower = entry.value.toLowerCase();
        expect(toi.hasMatch(lower), isFalse, reason: entry.key);
        expect(chungTa.hasMatch(lower), isFalse, reason: entry.key);
      }
    });

    test('wr_ui_copy.dart khớp content/ui-copy.json', () {
      final uiCopy =
          jsonDecode(
                File(
                  'docs/spec-13-12-2026/content/ui-copy.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      Map<String, dynamic> items(String key) =>
          Map<String, dynamic>.from((uiCopy[key] as Map)['items'] as Map);

      final pd = items('PILLAR_DIFFICULTY');
      expect(kWrPillarDifficulty.keys.toSet(), pd.keys.toSet());
      for (final e in pd.entries) {
        final m = Map<String, dynamic>.from(e.value as Map);
        expect(kWrPillarDifficulty[e.key]!.shape, m['shape']);
        expect(kWrPillarDifficulty[e.key]!.detail, m['detail']);
      }
      expect(kWrCondShape, Map<String, String>.from(items('COND_SHAPE')));
      expect(kWrDimNoun, Map<String, String>.from(items('DIMNOUN')));
      expect(kWrGrpLead, Map<String, String>.from(items('GRP_LEAD')));
      expect(kWrPillarNames, Map<String, String>.from(items('PILLARS')));
      final fw = items('FIXWHAT');
      expect(kWrFixWhat.keys.toSet(), fw.keys.toSet());
      for (final e in fw.entries) {
        final pair = List<String>.from(e.value as List);
        expect(kWrFixWhat[e.key]!.title, pair[0]);
        expect(kWrFixWhat[e.key]!.detail, pair[1]);
      }
    });

    test('kWrNoBreakPairs khớp đủ 75 cặp voice/no-break-pairs.json', () {
      final nb =
          jsonDecode(
                File(
                  'docs/spec-13-12-2026/voice/no-break-pairs.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      final pairs = List<String>.from(nb['pairs'] as List);
      expect(pairs, hasLength(75));
      expect(kWrNoBreakPairs, pairs.toSet());

      final saved = wrParagraphKeepsTail;
      wrParagraphKeepsTail = true;
      addTearDown(() => wrParagraphKeepsTail = saved);
      for (final p in const [
        'nhìn lại',
        'làm rõ',
        'ghi lại',
        'gặp mặt',
        'văn hóa',
        'đội nhóm',
      ]) {
        expect(wrKeepCompounds('một $p nữa'), contains(p.replaceAll(' ', nbsp)));
      }
    });
  });
}
