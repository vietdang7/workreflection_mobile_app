// Chặng đã khép đi vào Ký ức nghề nghiệp (rules/chapters.json → switched);
// chặng đang mở thì chưa.
//
// Run: flutter test test/features/wr_journey_chapter_memory_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_chapters.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_journey_screen.dart';

ReflectionEpisode _ep(String code, DateTime at) => ReflectionEpisode(
  userId: 'u1',
  humanMoment: HumanMoment.confusion,
  situationCode: code,
  openedAt: at,
);

final _t0 = DateTime(2026, 4, 1, 9);
DateTime _day(int d) => _t0.add(Duration(days: d));

const _labels = {'A': 'Không rõ phạm vi', 'B': 'Ranh giới vai trò'};
const _dims = <String, ScaDimension?>{
  'A': ScaDimension.s1,
  'B': ScaDimension.c2,
};

List<WrChapter> _chapters(List<ReflectionEpisode> eps) =>
    buildChapters(eps, labels: _labels, dimensions: _dims, now: _day(400));

List<JourneyEntry> _entries(List<WrChapter> chapters) => buildJourneyEntries(
  episodes: const [],
  events: const [],
  situationLabels: const {},
  chapters: chapters,
);

void main() {
  final base = [
    for (var i = 0; i < 7; i++) _ep('A', _day(i)),
    _ep('A', _day(42)),
  ];

  test('chỉ có chặng đang mở thì Ký ức chưa có chặng nào', () {
    final chapters = _chapters(base);
    expect(chapters, hasLength(1));
    expect(_entries(chapters), isEmpty);
  });

  test('chuyển chặng thì chặng trước vào Ký ức, chặng mới thì không', () {
    final chapters = _chapters([
      ...base,
      for (var i = 0; i < 3; i++) _ep('B', _day(50 + i)),
    ]);
    expect(chapters, hasLength(2));
    final entries = _entries(chapters);
    expect(entries, hasLength(1));
    final e = entries.single;
    expect(e.label, kChapterLabel);
    expect(e.title, 'Chặng 1 đã khép lại');
    expect(e.at, chapters.first.end);
    expect(e.kind, JourneyEntryKind.chapter, reason: 'không cộng vào Cột mốc');
    expect(e.detail, contains('3 lần ghi nhận liên tiếp'));
  });

  test('không truyền chặng thì dòng thời gian như cũ', () {
    expect(
      buildJourneyEntries(
        episodes: const [],
        events: const [],
        situationLabels: const {},
      ),
      isEmpty,
    );
  });
}
