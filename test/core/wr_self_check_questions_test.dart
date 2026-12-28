// Tests for wr_self_check_questions.dart — self-check question list and scoring.
// Run: flutter test test/core/wr_self_check_questions_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_experience_reading.dart';
import 'package:workreflection_mobile/core/logic/wr_sca_deep_dive.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_narrative.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';

Map<String, int> _new(int v) => {for (final q in kSelfCheckQuestions) q.id: v};
Map<String, int> _old(int v) => {
  for (final q in kLegacySelfCheckQuestions) q.id: v,
};

ScaSelfCheckResponse _resp(Map<String, int> a, double s, DateTime at) =>
    ScaSelfCheckResponse(
      userId: 'u1',
      answers: a,
      structureScore: s,
      cultureScore: s,
      activityScore: s,
      takenAt: at,
    );

void main() {
  group('bộ 20 câu khớp file của khách', () {
    final spec =
        jsonDecode(
              File(
                'docs/spec-13-12-2026/content/survey-conditions.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;

    test('chữ, nhóm, tiểu cấu phần và thứ tự', () {
      final items = (spec['items'] as List).cast<Map<String, dynamic>>();
      expect(kSelfCheckQuestions, hasLength(items.length));
      for (var i = 0; i < items.length; i++) {
        final q = kSelfCheckQuestions[i];
        expect(q.id, 'cs-${'${items[i]['id']}'.padLeft(2, '0')}');
        expect(q.text, items[i]['text'], reason: q.id);
        expect(q.pillar.name.toUpperCase(), items[i]['pillar'], reason: q.id);
        expect(q.dim!.dbValue, items[i]['dim'], reason: q.id);
      }
    });

    test('cụm từ ba mức của từng câu', () {
      final phrases = spec['condition_phrase_by_question'] as Map;
      for (final e in phrases.entries) {
        final p = kCondPhrases['cs-${'${e.key}'.padLeft(2, '0')}']!;
        expect(
          [p.up, p.mid, p.down],
          [e.value['up'], e.value['mid'], e.value['down']],
          reason: 'câu ${e.key}',
        );
      }
    });
  });

  group('giữ kết quả 15 câu cũ', () {
    test('mỗi bản trả lời đọc bằng đúng bộ câu của nó', () {
      expect(surveyQuestionsOf(_old(4)), hasLength(15));
      expect(surveyQuestionsOf(_new(4)), hasLength(20));
      expect(surveyIsComplete(_old(4)), isTrue);
      expect(surveyIsComplete(_new(4)), isTrue);
      expect(surveyIsComplete(_old(4)..remove('scq-04')), isFalse);
      expect(surveyIsComplete(_new(4)..remove('cs-20')), isFalse);
      expect(surveyIsComplete(const {}), isFalse);
      expect(computePillarScore(SelfCheckPillar.a, _old(2)), 2);
    });

    test('câu mở màn nói đúng số câu của từng bộ', () {
      expect(surveyLead(_old(5)), contains('Trong 15 điều kiện'));
      expect(surveyLead(_new(5)), contains('Trong 20 điều kiện'));
      String lead(Map<String, int> a, SelfCheckPillar p) =>
          pillarCondShape(p, condSplit(a, p))!;
      expect(lead(_old(5), SelfCheckPillar.a), startsWith('Năm điều kiện'));
      expect(lead(_new(5), SelfCheckPillar.s), startsWith('Sáu điều kiện'));
      expect(lead(_new(5), SelfCheckPillar.a), startsWith('Tám điều kiện'));
    });

    test('không so xu hướng giữa bộ 20 câu và bộ 15 câu', () {
      final old = _resp(_old(2), 2, DateTime(2026, 9));
      final older = _resp(_old(3), 3, DateTime(2026, 6));
      final fresh = _resp(_new(4), 4, DateTime(2026, 12));
      expect(trendFromHistory([fresh, old]), isNull);
      expect(scoredSelfChecks([fresh, old]), [fresh]);
      expect(trendFromHistory([old, older]), isNotNull);
      expect(scoredSelfChecks([old, older]), [old, older]);
    });
  });

  group('điều kiện theo tiểu cấu phần', () {
    test('là trung bình đúng hai câu của tiểu cấu phần đó', () {
      final a = _new(5)..addAll({'cs-01': 2, 'cs-02': 3});
      expect(conditionScoreOf(a, ScaDimension.s1), 2.5);
      expect(conditionScoreOf(a, ScaDimension.s2), 5);
    });

    test('thiếu câu, bộ cũ hoặc nhóm tích cực thì null, không đoán', () {
      expect(
        conditionScoreOf(_new(5)..remove('cs-02'), ScaDimension.s1),
        isNull,
      );
      expect(conditionScoreOf(_old(5), ScaDimension.s1), isNull);
      expect(conditionScoreOf(_new(5), ScaDimension.pSteady), isNull);
    });
  });

  test('nhóm bị cản trở nhiều nhất so theo tỉ lệ, không theo số câu (D5)', () {
    // Sự rõ ràng 3/6 câu, Cách làm việc 3/8 câu: cùng số câu, khác tỉ lệ.
    final a = _new(4)
      ..addAll({
        for (final id in ['cs-01', 'cs-02', 'cs-03']) id: 1,
        for (final id in ['cs-13', 'cs-14', 'cs-15']) id: 1,
      });
    expect(
      condSplit(a, SelfCheckPillar.s).downShare,
      greaterThan(condSplit(a, SelfCheckPillar.a).downShare),
    );
    expect(surveyLead(a), contains('tập trung ở Sự rõ ràng'));
  });

  group('kSelfCheckQuestions', () {
    test('có đúng 20 câu', () {
      expect(kSelfCheckQuestions.length, 20);
    });

    test('6 câu Sự rõ ràng, 6 Mối quan hệ, 8 Cách làm việc', () {
      final sByPillar = <SelfCheckPillar, int>{};
      for (final q in kSelfCheckQuestions) {
        sByPillar[q.pillar] = (sByPillar[q.pillar] ?? 0) + 1;
      }
      expect(sByPillar[SelfCheckPillar.s], 6);
      expect(sByPillar[SelfCheckPillar.c], 6);
      expect(sByPillar[SelfCheckPillar.a], 8);
    });

    test('bộ cũ giữ nguyên mã scq-01..scq-15', () {
      final ids = kLegacySelfCheckQuestions.map((q) => q.id).toList();
      expect(ids.toSet().length, 15, reason: 'All IDs must be unique');
      for (var i = 0; i < 15; i++) {
        expect(ids[i], 'scq-${(i + 1).toString().padLeft(2, '0')}');
      }
    });

    test(
      'no question text contains S1/S2/S3/Structure/Culture/Activity codes',
      () {
        for (final q in kSelfCheckQuestions) {
          expect(
            q.text,
            isNot(contains('Structure')),
            reason: 'id=${q.id} must not contain "Structure"',
          );
          expect(
            q.text,
            isNot(contains('Culture')),
            reason: 'id=${q.id} must not contain "Culture"',
          );
          expect(
            q.text,
            isNot(contains('Activity')),
            reason: 'id=${q.id} must not contain "Activity"',
          );
        }
      },
    );

    test('pillar displayNames are user-friendly Vietnamese (no S/C/A)', () {
      expect(SelfCheckPillar.s.displayName, 'Sự rõ ràng');
      expect(SelfCheckPillar.c.displayName, 'Mối quan hệ');
      expect(SelfCheckPillar.a.displayName, 'Cách làm việc');
    });
  });

  // Khoá nội dung theo tài liệu khách: SCA_QUESTIONS trong
  // FileTam/workreflection/WorkReflection_Sprint2_Mockup (2).html.
  // Test này đỏ nghĩa là có người sửa chữ lệch khỏi bản gốc của khách.
  group('nội dung khớp nguyên văn mockup của khách', () {
    const goldenFromMockup = <String, String>{
      'scq-01':
          'Trước khi bắt đầu một công việc mới, bạn thường được làm rõ về trách nhiệm của mình và người phối hợp cùng.',
      'scq-02':
          'Với các công việc quan trọng, bạn có quy trình và hướng dẫn cụ thể trước khi bắt đầu triển khai.',
      'scq-03':
          'Các nguyên tắc phối hợp trong đội ngũ của bạn được thống nhất rõ ràng và cập nhật đầy đủ đến mọi người liên quan.',
      'scq-04':
          'Bạn biết rõ thông tin nào cần chia sẻ qua kênh nào, không bị lạc trong quá nhiều nhóm chat hay email chồng chéo.',
      'scq-05':
          'Khi có thay đổi trong công việc, nhìn chung bạn không bị bất ngờ hay phải tự tìm hiểu thêm.',
      'scq-06':
          'Bạn nhận thấy cấp quản lý của mình nhất quán giữa những gì nói và những gì làm trong thực tế công việc.',
      'scq-07':
          'Những người bạn làm việc cùng thể hiện sự nhất quán giữa lời nói và hành động, bạn có thể tin vào cam kết của họ.',
      'scq-08':
          'Bạn cảm thấy thoải mái khi nêu ý kiến khác biệt với số đông, kể cả khi điều đó tạo ra tranh luận.',
      'scq-09':
          'Khi bạn nhận thấy rủi ro hoặc vấn đề tiềm ẩn, bạn sẵn sàng lên tiếng, kể cả khi chưa có giải pháp.',
      'scq-10':
          'Khi có bất đồng quan điểm, cuộc trao đổi của bạn tập trung vào tìm giải pháp thay vì tranh luận về ai đúng.',
      'scq-11':
          'Trong công việc hàng ngày, bạn hiểu rõ công việc của mình kết nối với mục tiêu chung của đội nhóm như thế nào.',
      'scq-12':
          'Khi mục tiêu thay đổi, bạn được thông báo kịp thời và rõ lý do, không phải tự đoán hay phát hiện muộn.',
      'scq-13':
          'Nhịp phối hợp của đội nhóm bạn rõ ràng và ổn định, có check-in đều đặn, không bị lạc nhịp.',
      'scq-14':
          'Sau mỗi giai đoạn hoặc dự án, nhóm của bạn có thời gian chính thức để nhìn lại và đánh giá những gì đã làm.',
      'scq-15':
          'Những điểm cần điều chỉnh sau khi nhìn lại được chuyển thành hành động cụ thể, có người theo dõi.',
    };

    test('cả 15 câu cũ đúng từng ký tự so với SCA_QUESTIONS', () {
      expect(kLegacySelfCheckQuestions, hasLength(15));
      for (final q in kLegacySelfCheckQuestions) {
        expect(
          q.text,
          goldenFromMockup[q.id],
          reason: '${q.id} lệch khỏi bản gốc trong mockup của khách',
        );
      }
    });

    test('không câu nào chứa dấu gạch ngang dài', () {
      for (final q in kSelfCheckQuestions) {
        expect(q.text, isNot(contains('\u2014')), reason: '${q.id} còn dấu —');
      }
    });
  });

  group('computePillarScore', () {
    test('returns average score for all answered S questions', () {
      // scq-01..05 are S pillar
      final answers = {
        'scq-01': 4,
        'scq-02': 3,
        'scq-03': 5,
        'scq-04': 2,
        'scq-05': 1,
      };
      final score = computePillarScore(SelfCheckPillar.s, answers);
      // average = (4+3+5+2+1)/5 = 3.0
      expect(score, closeTo(3.0, 0.001));
    });

    test('returns average for C pillar (scq-06..10)', () {
      final answers = {
        'scq-06': 5,
        'scq-07': 5,
        'scq-08': 5,
        'scq-09': 5,
        'scq-10': 5,
      };
      final score = computePillarScore(SelfCheckPillar.c, answers);
      expect(score, closeTo(5.0, 0.001));
    });

    test('returns average for A pillar (scq-11..15)', () {
      final answers = {
        'scq-11': 1,
        'scq-12': 1,
        'scq-13': 1,
        'scq-14': 1,
        'scq-15': 1,
      };
      final score = computePillarScore(SelfCheckPillar.a, answers);
      expect(score, closeTo(1.0, 0.001));
    });

    test('ignores answers for other pillars', () {
      final answers = {
        // S answers only
        'scq-01': 4,
        'scq-02': 4,
        'scq-03': 4,
        'scq-04': 4,
        'scq-05': 4,
        // C answers should not affect S score
        'scq-06': 1,
        'scq-07': 1,
      };
      final sScore = computePillarScore(SelfCheckPillar.s, answers);
      expect(sScore, closeTo(4.0, 0.001));
    });

    test('returns 0 when no answers provided for pillar', () {
      final score = computePillarScore(SelfCheckPillar.s, {});
      expect(score, 0.0);
    });

    test('handles partial answers — only uses answered questions', () {
      // Only 3 of 5 S questions answered
      final answers = {'scq-01': 2, 'scq-02': 4, 'scq-03': 3};
      final score = computePillarScore(SelfCheckPillar.s, answers);
      // average of 2,4,3 = 3.0
      expect(score, closeTo(3.0, 0.001));
    });

    test('all 15 answered correctly computes all 3 pillar scores', () {
      final answers = <String, int>{};
      for (var i = 1; i <= 5; i++) {
        answers['scq-${i.toString().padLeft(2, '0')}'] = 3; // S → 3.0
      }
      for (var i = 6; i <= 10; i++) {
        answers['scq-${i.toString().padLeft(2, '0')}'] = 4; // C → 4.0
      }
      for (var i = 11; i <= 15; i++) {
        answers['scq-${i.toString().padLeft(2, '0')}'] = 5; // A → 5.0
      }

      expect(
        computePillarScore(SelfCheckPillar.s, answers),
        closeTo(3.0, 0.001),
      );
      expect(
        computePillarScore(SelfCheckPillar.c, answers),
        closeTo(4.0, 0.001),
      );
      expect(
        computePillarScore(SelfCheckPillar.a, answers),
        closeTo(5.0, 0.001),
      );
    });
  });

  // ── Ràng buộc câu chữ ────────────────────────────────────────────────────
  //
  // Khách 2026-08-03: bỏ hẳn gạch ngang dài khỏi câu hỏi, thay bằng phẩy hoặc
  // hai chấm, vì gạch ngang làm câu đọc lên có cảm giác máy móc.
  //
  // Khoá bằng test chứ không chỉ sửa một lượt: câu hỏi là thứ được viết lại
  // nhiều lần, và một dấu gạch lọt vào lần biên tập sau sẽ không ai để ý cho
  // tới khi nó nằm trên màn hình người dùng.
  group('câu chữ của 20 câu hỏi', () {
    test('không câu nào còn gạch ngang dài', () {
      for (final q in kSelfCheckQuestions) {
        expect(
          q.text.contains('—'),
          isFalse,
          reason: '${q.id} còn gạch ngang dài: "${q.text}"',
        );
      }
    });

    test('không lọt cả gạch ngang trung bình (–) lẫn gạch nối dùng thay', () {
      // Sửa bằng tay dễ đổi một loại gạch này lấy một loại gạch khác. Chặn luôn
      // cả hai biến thể, và chặn cả " - " kiểu " chữ - chữ " vốn cũng là gạch
      // ngang chỉ khác ký tự.
      for (final q in kSelfCheckQuestions) {
        expect(q.text.contains('–'), isFalse, reason: '${q.id} có gạch (–)');
        expect(
          RegExp(r'\s-\s').hasMatch(q.text),
          isFalse,
          reason: '${q.id} có gạch nối đứng thay gạch ngang',
        );
      }
    });

    test('đủ 20 câu và câu nào cũng kết bằng dấu chấm', () {
      expect(kSelfCheckQuestions.length, 20);
      for (final q in kSelfCheckQuestions) {
        expect(q.text.trim().endsWith('.'), isTrue, reason: q.id);
      }
    });
  });

  group('scoreToPercent', () {
    test('score=1 → 0%', () => expect(scoreToPercent(1), closeTo(0, 0.001)));
    test('score=3 → 50%', () => expect(scoreToPercent(3), closeTo(50, 0.001)));
    test('score=5 → 100%', () {
      expect(scoreToPercent(5), closeTo(100, 0.001));
    });
  });

  group('D13 — không viết cứng 14/15 trong màn khảo sát', () {
    test('wr_self_check_screen.dart dùng kSelfCheckQuestions.length', () {
      final src = File(
        'lib/features/wr/presentation/wr_self_check_screen.dart',
      ).readAsStringSync();
      expect(src, contains('kSelfCheckQuestions.length'));
      expect(RegExp(r'\b_step\s*[<>=]+\s*(14|15)\b').hasMatch(src), isFalse);
      expect(
        RegExp(r'\b_questionIndex\s*[<>=]+\s*(14|15)\b').hasMatch(src),
        isFalse,
      );
    });
  });
}
