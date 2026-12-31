// Script Sprint 2 — phần duy trì, ba cách ở bước 3, câu hỏi từng bước, câu
// tâm thế. Logic thuần trong `wr_practice_v47.dart`.
//
// Run: flutter test test/core/logic/wr_practice_keep_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_practice_v47.dart';
import 'package:workreflection_mobile/core/logic/wr_skill_formation.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/models/wr_mood_content.dart';

import '../../support/legacy_mentor_options.dart';

final _approvedOptions = WrPracticeOptions.fromJson(
  cell1Json:
      jsonDecode(File('assets/spec/options-cell1.json').readAsStringSync())
          as Map<String, dynamic>,
  cell2Json:
      jsonDecode(File('assets/spec/options-cell2.json').readAsStringSync())
          as Map<String, dynamic>,
);

CareerMemoryEvent _ev(
  String themeId,
  DateTime at, {
  String behavior = kPracticeMaintainedBehavior,
}) => CareerMemoryEvent(
  id: '$themeId-${at.millisecondsSinceEpoch}-$behavior',
  userId: 'u1',
  behavior: behavior,
  themeId: themeId,
  createdAt: at,
);

PracticeStepNote _note(String stepId, String text, DateTime at) =>
    PracticeStepNote(userId: 'u1', stepId: stepId, note: text, createdAt: at);

void main() {
  final now = DateTime(2026, 10, 13, 10);

  group('buildKeepingThemes', () {
    const voice = PracticeTheme(themeId: 'pt-c2', title: 'Dám lên tiếng');
    const trust = PracticeTheme(themeId: 'pt-c1', title: 'Tin và được tin');
    const doing = PracticeTheme(themeId: 'pt-s1', title: 'Rõ ràng');

    test('chỉ chủ đề đã đưa vào duy trì, không có dữ liệu mẫu', () {
      final list = buildKeepingThemes(
        themes: const [voice, trust, doing],
        enrollments: [
          PracticeEnrollment(
            userId: 'u1',
            themeId: 'pt-c2',
            completedAt: DateTime(2026, 10, 1),
          ),
          const PracticeEnrollment(userId: 'u1', themeId: 'pt-s1'),
        ],
        events: const [],
        now: now,
      );
      expect(list.map((k) => k.theme.themeId), ['pt-c2']);
      // Lần đưa vào duy trì là lần thứ nhất (script `moveToKeep`).
      expect(list.single.count, 1);
      expect(list.single.lastAt, DateTime(2026, 10, 1));
      expect(list.single.markedToday, isFalse);
    });

    test('mỗi lần Ghi nhận cộng một, gần nhất là lần ghi mới nhất', () {
      final list = buildKeepingThemes(
        themes: const [voice, trust],
        enrollments: [
          PracticeEnrollment(
            userId: 'u1',
            themeId: 'pt-c2',
            completedAt: DateTime(2026, 9, 1),
          ),
          PracticeEnrollment(
            userId: 'u1',
            themeId: 'pt-c1',
            completedAt: DateTime(2026, 10, 2),
          ),
        ],
        events: [
          _ev('pt-c2', DateTime(2026, 10, 10)),
          _ev('pt-c2', DateTime(2026, 10, 13, 8)),
          // Bước thực hành không phải một lần duy trì.
          _ev('pt-c2', DateTime(2026, 10, 12), behavior: kPracticeStepBehavior),
        ],
        now: now,
      );
      // Mới đưa vào duy trì trước.
      expect(list.map((k) => k.theme.themeId), ['pt-c1', 'pt-c2']);
      final c2 = list.last;
      expect(c2.count, 3);
      expect(c2.lastAt, DateTime(2026, 10, 13, 8));
      expect(c2.markedToday, isTrue);
      expect(list.first.markedToday, isFalse);
    });
  });

  test('keepLastLabel theo cách script viết', () {
    expect(keepLastLabel(DateTime(2026, 10, 13, 1), now), 'hôm nay');
    expect(keepLastLabel(DateTime(2026, 10, 12, 23), now), 'hôm qua');
    expect(keepLastLabel(DateTime(2026, 10, 10), now), '3 ngày trước');
    expect(keepLastLabel(DateTime(2026, 10, 4), now), 'tuần trước');
    expect(keepLastLabel(DateTime(2026, 9, 20), now), '3 tuần trước');
    expect(keepLastLabel(DateTime(2026, 6, 1), now), '4 tháng trước');
  });

  group('lựa chọn bước 3 theo tiểu cấu phần (OPT-1, OPT-2, OPT-3)', () {
    test(
      'đúng dim dùng bộ options-cell1.json tương ứng, không bộ ba chung',
      () {
        final c2 = step3OptionsFor(
          const PracticeTheme(
            themeId: 'pt-c2',
            title: 'Dám lên tiếng',
            scaDimension: ScaDimension.c2,
          ),
          practiceOptions: _approvedOptions,
        );
        expect(c2.map((o) => o.title), [
          'Nêu một ý đã chuẩn bị',
          'Gửi ý qua kênh riêng',
          'Chưa nói lần này',
        ]);
        expect(c2.map((o) => o.id), ['c2-1', 'c2-2', 'c2-3']);

        final c3 = step3OptionsFor(
          const PracticeTheme(
            themeId: 'pt-c3',
            title: 'Phản hồi',
            scaDimension: ScaDimension.c3,
          ),
          practiceOptions: _approvedOptions,
        );
        expect(c3.map((o) => o.title), [
          'Hỏi lại cho rõ trước',
          'Kể lại điều mình quan sát',
          'Xin thời gian cho một ý',
        ]);

        final p = step3OptionsFor(
          const PracticeTheme(
            themeId: 'pt-p',
            title: 'Tích cực',
            scaDimension: ScaDimension.pAchieve,
          ),
          practiceOptions: _approvedOptions,
        );
        expect(p.map((o) => o.title), [
          'Giữ lại điều này',
          'Ghi điều đã giúp được',
        ]);
      },
    );

    test('thứ tự lùi: dim -> tiểu cấu phần đầu tiên của trụ -> GEN', () {
      expect(
        practiceOptionSetKey(
          _approvedOptions,
          dim: ScaDimension.s3,
          pillar: 'A',
        ),
        'S3',
      );
      expect(
        practiceOptionSetKey(_approvedOptions, dim: null, pillar: 'S'),
        'S1',
      );
      expect(
        practiceOptionSetKey(_approvedOptions, dim: null, pillar: 'C'),
        'C1',
      );
      expect(
        practiceOptionSetKey(_approvedOptions, dim: null, pillar: 'A'),
        'A1',
      );
      expect(
        practiceOptionSetKey(_approvedOptions, dim: null, pillar: null),
        'GEN',
      );

      final gen = choicesOptionsFor(
        const PracticeTheme(themeId: 'u-gen', title: 'Chủ đề chung'),
        _approvedOptions,
      );
      expect(gen.map((o) => o.title), [
        'Quan sát thêm một lần',
        'Hỏi lại cho rõ trước',
      ]);
      expect(
        gen.map((o) => o.title),
        isNot(contains('Thử một thay đổi nhỏ nhất')),
      );
      expect(
        gen.map((o) => o.title),
        isNot(contains('Đưa người khác vào cuộc')),
      );
    });

    test(
      'OPT-3: không trường fit nào mở bằng "Hợp khi" và không bịa fallback',
      () {
        for (final entry in _approvedOptions.cell1.entries) {
          for (final opt in entry.value) {
            expect(
              opt.lead.toLowerCase().startsWith('hợp khi'),
              isFalse,
              reason: '${entry.key}: ${opt.lead}',
            );
          }
        }
        for (final entry in _approvedOptions.cell2.entries) {
          for (final opt in entry.value.values) {
            expect(
              opt.lead.toLowerCase().startsWith('hợp khi'),
              isFalse,
              reason: '${entry.key}: ${opt.lead}',
            );
          }
        }
        expect(
          step3OptionsFor(const PracticeTheme(themeId: 'pt-a1', title: 'Khác')),
          isEmpty,
        );
        expect(fallbackMentorOptions(), isEmpty);
      },
    );

    test('chủ đề ô 2 giữ đúng lựa chọn đã duyệt từ options-cell2.json', () {
      final cell2Opts = cell2MentorOptionsFor(
        _approvedOptions,
        dim: ScaDimension.s1,
      );
      expect(cell2Opts, hasLength(3));
      final theme = PracticeTheme(
        themeId: 'u-gap2',
        title: 'Xin quyền xem phân công',
        scaDimension: ScaDimension.s1,
        source: PracticeThemeSource.user,
        ownerId: 'u1',
        mentorOptions: [cell2Opts[1]],
      );
      expect(choicesOptionsFor(theme, _approvedOptions).map((o) => o.title), [
        'Xin quyền xem phân công',
      ]);
    });

    test(
      'chủ đề tự thêm giữ các cách dựng riêng khi chưa nạp options-cell1',
      () {
        const mine = kLegacyMentorOptions;
        final opts = step3OptionsFor(
          PracticeTheme(
            themeId: 'u-1',
            title: 'Của tôi',
            source: PracticeThemeSource.user,
            ownerId: 'u1',
            mentorOptions: mine,
          ),
        );
        expect(opts.map((o) => o.id), mine.map((o) => o.id));
      },
    );

    test(
      'chủ đề có bộ cách chung đời cũ (id hoặc tiêu đề) chuyển sang options-cell1',
      () {
        // Legacy IDs (small/reframe/observe/talk) với dim -> C2
        final byLegacyId = step3OptionsFor(
          PracticeTheme(
            themeId: 'u-legacy-id',
            title: 'Cũ theo id',
            scaDimension: ScaDimension.c2,
            source: PracticeThemeSource.user,
            ownerId: 'u1',
            mentorOptions: kLegacyMentorOptions,
          ),
          practiceOptions: _approvedOptions,
        );
        expect(byLegacyId.map((o) => o.id), ['c2-1', 'c2-2', 'c2-3']);
        expect(
          byLegacyId.map((o) => o.titleVi),
          isNot(contains('Thử một thay đổi nhỏ nhất')),
        );
        expect(
          byLegacyId.map((o) => o.titleVi),
          isNot(contains('Quan sát thêm một lần')),
        );
        expect(
          byLegacyId.map((o) => o.titleVi),
          isNot(contains('Đưa người khác vào cuộc')),
        );

        // Legacy titles với id lạ và chỉ có pillar -> firstDimOfPillar (S1)
        final byLegacyTitle = step3OptionsFor(
          const PracticeTheme(
            themeId: 'u-legacy-title',
            title: 'Cũ theo tiêu đề',
            pillar: 'S',
            source: PracticeThemeSource.user,
            ownerId: 'u1',
            mentorOptions: [
              PracticeMentorOption(
                id: 'opt-1',
                title: 'Thử một thay đổi nhỏ nhất',
                fit: 'f',
                tradeoff: 't',
              ),
              PracticeMentorOption(
                id: 'opt-2',
                title: 'Quan sát thêm một lần',
                fit: 'f',
                tradeoff: 't',
              ),
              PracticeMentorOption(
                id: 'opt-3',
                title: 'Đưa người khác vào cuộc',
                fit: 'f',
                tradeoff: 't',
              ),
            ],
          ),
          practiceOptions: _approvedOptions,
        );
        expect(byLegacyTitle.map((o) => o.id), ['s1-1', 's1-2', 's1-3']);

        // Không có dim lẫn pillar -> GEN
        final fallbackGen = step3OptionsFor(
          PracticeTheme(
            themeId: 'u-legacy-gen',
            title: 'Cũ chung',
            source: PracticeThemeSource.user,
            ownerId: 'u1',
            mentorOptions: kLegacyMentorOptions,
          ),
          practiceOptions: _approvedOptions,
        );
        expect(fallbackGen.map((o) => o.id), ['gen-1', 'gen-2']);
      },
    );

    test(
      'chủ đề có cách AI riêng (không phải bộ chung cũ) được giữ nguyên',
      () {
        const aiOpts = [
          PracticeMentorOption(
            id: 'ai-1',
            title: 'Xin hai phút cuối họp',
            fit: 'f',
            tradeoff: 't',
          ),
          PracticeMentorOption(
            id: 'ai-2',
            title: 'Gửi ghi chú trước buổi',
            fit: 'f',
            tradeoff: 't',
          ),
        ];
        final opts = step3OptionsFor(
          const PracticeTheme(
            themeId: 'u-ai',
            title: 'Chủ đề AI',
            scaDimension: ScaDimension.c2,
            source: PracticeThemeSource.user,
            ownerId: 'u1',
            mentorOptions: aiOpts,
          ),
          practiceOptions: _approvedOptions,
        );
        expect(opts.map((o) => o.id), ['ai-1', 'ai-2']);
      },
    );

    test('nhận ra cách đã lưu bằng id, tên tiếng Việt hoặc tiếng Anh', () {
      final c2 = practiceOptionsFromCell1(
        _approvedOptions,
        dim: ScaDimension.c2,
      );
      expect(findPracticeOption(c2, 'c2-2')?.id, 'c2-2');
      expect(findPracticeOption(c2, 'Gửi ý qua kênh riêng')?.id, 'c2-2');
      expect(findPracticeOption(c2, 'khác'), isNull);
      expect(findPracticeOption(c2, null), isNull);
    });
  });

  test('tên và câu hỏi bốn bước đúng content/practice-steps.json', () {
    final json =
        jsonDecode(
              File(
                'docs/spec-13-12-2026/content/practice-steps.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    expect([
      for (var i = 1; i <= 4; i++)
        [practiceStageLabel(i), practiceStepQuestion(i)],
    ], json['items']);
    expect(practiceStageLabel(5), isNull);
    expect(practiceStepQuestion(5), isNull);
  });

  group('câu tâm thế', () {
    final twoThemesThree = [
      _ev('pt-c2', DateTime(2026, 10, 1), behavior: kPracticeStepBehavior),
      _ev('pt-c2', DateTime(2026, 10, 2), behavior: kPracticeStepBehavior),
      _ev('pt-c1', DateTime(2026, 10, 3)),
    ];

    test('dưới 3 lần hoặc chỉ một chủ đề thì chưa đủ dữ liệu', () {
      expect(stanceHasEnoughData(twoThemesThree.take(2).toList()), isFalse);
      expect(
        stanceHasEnoughData([
          for (var i = 1; i <= 5; i++)
            _ev(
              'pt-c2',
              DateTime(2026, 10, i),
              behavior: kPracticeStepBehavior,
            ),
        ]),
        isFalse,
      );
      expect(stanceHasEnoughData(twoThemesThree), isTrue);
    });

    const titles = {'pt-c2': 'Dám lên tiếng', 'pt-c1': 'Tin và được tin'};

    test('đúng khuôn của bản mẫu, lời ghi gần nhất ở chủ đề thử nhiều nhất', () {
      expect(
        buildStanceObservation(
          events: twoThemesThree,
          themeTitles: titles,
          notes: [
            _note(
              'pt-c2-1',
              'Mình gần như không nói gì.',
              DateTime(2026, 10, 1),
            ),
            _note('pt-c2-2', 'Hỏi lại một câu.', DateTime(2026, 10, 2)),
            _note('pt-c1-1', 'Ở chủ đề khác.', DateTime(2026, 10, 9)),
          ],
        ),
        'Những ghi chép đầu ở Dám lên tiếng phần nhiều dừng ở chỗ nhận ra rồi '
        'để đó. Gần đây bạn viết “hỏi lại một câu”, và cách đó đã quay lại ở '
        'cả Tin và được tin, không chỉ một lần. Nó đang nghiêng về hướng đó, '
        'chưa thành phản xạ.',
      );
    });

    test('chỉ ghi ở "Ghi nhận một lần thử" cũng đủ để có câu', () {
      CareerMemoryEvent tried(
        String id,
        int day,
        String? note,
      ) => CareerMemoryEvent(
        id: '$id-$day',
        userId: 'u1',
        behavior: kPracticeMaintainedBehavior,
        themeId: id,
        reflectionText:
            'Duy trì: ${titles[id]}${note == null ? '' : ' · Có ích: $note'}',
        createdAt: DateTime(2026, 10, day),
      );
      final text = buildStanceObservation(
        events: [
          tried('pt-c2', 1, null),
          tried('pt-c2', 2, 'Nói trước một ý'),
          tried('pt-c1', 3, null),
          tried('pt-c1', 4, null),
        ],
        themeTitles: titles,
        notes: const [],
      );
      expect(text, contains('“nói trước một ý”'));
      expect(text, contains('ở cả Tin và được tin'));
    });

    test('câu quá chín chữ thì dừng ở dấu phẩy đầu', () {
      expect(
        buildStanceObservation(
          events: twoThemesThree,
          themeTitles: titles,
          notes: [
            _note(
              'pt-c2-1',
              'Nói ý chính trước, rồi mới kể vì sao mình nghĩ như vậy.',
              DateTime(2026, 10, 1),
            ),
          ],
        ),
        contains('“nói ý chính trước”'),
      );
    });

    test('đủ số lần nhưng chưa viết chữ nào thì để trống', () {
      expect(
        buildStanceObservation(
          events: twoThemesThree,
          themeTitles: titles,
          notes: const [],
        ),
        isNull,
      );
    });

    test('chưa đủ số lần thì không sinh câu dù có ghi chú', () {
      expect(
        buildStanceObservation(
          events: twoThemesThree.take(1).toList(),
          themeTitles: titles,
          notes: [_note('pt-c2-1', 'Một.', DateTime(2026, 10, 1))],
        ),
        isNull,
      );
    });
  });
}
