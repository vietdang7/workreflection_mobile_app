// Chặng theo rules/chapters.json (13/12/2026): điều kiện tạo tách khỏi điều
// kiện chuyển, và ba khối của bản đọc (`wr_chapters.dart`).
//
// Run: flutter test test/core/logic/wr_chapters_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_chapters.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';

ReflectionEpisode _ep(String? code, DateTime at) => ReflectionEpisode(
  userId: 'u1',
  humanMoment: HumanMoment.confusion,
  situationCode: code,
  openedAt: at,
);

const _labels = {
  'A': 'Phụ thuộc vào một người để việc chạy',
  'B': 'Ranh giới giữa vai trò và kỳ vọng',
  'C': 'Mối quan hệ trong công việc',
  'D': 'Không rõ phạm vi việc được giao',
  'P': 'Một ngày làm việc trơn tru',
};

/// A, D thuộc S1; B thuộc C2; C thuộc A3; P là nhóm tích cực (không có tiểu
/// cấu phần).
const _dims = <String, ScaDimension?>{
  'A': ScaDimension.s1,
  'D': ScaDimension.s1,
  'B': ScaDimension.c2,
  'C': ScaDimension.a3,
  'P': null,
};

final _t0 = DateTime(2026, 4, 1, 9);
DateTime _day(int d) => _t0.add(Duration(days: d));

List<WrChapter> _build(List<ReflectionEpisode> eps, {int nowDay = 400}) =>
    buildChapters(eps, labels: _labels, dimensions: _dims, now: _day(nowDay));

/// Tám lần A trong 6 tuần: đủ để chặng đầu hình thành ở ngày 42.
List<ReflectionEpisode> _base() => [
  for (var i = 0; i < 7; i++) _ep('A', _day(i)),
  _ep('A', _day(42)),
];

void main() {
  group('tạo chặng đầu: 8 ghi nhận hợp lệ trải trong ít nhất 6 tuần', () {
    test('chưa đủ 8 lần thì chưa có chặng, dù đã nhiều tuần', () {
      final eps = [for (var i = 0; i < 7; i++) _ep('A', _day(i * 10))];
      expect(_build(eps), isEmpty);
      expect(chapterProgress(eps, labels: _labels), (entries: 7, weeks: 8));
    });

    test('đủ 8 lần mà chưa trải đủ 6 tuần thì chưa có chặng', () {
      final eps = [for (var i = 0; i < 12; i++) _ep('A', _day(i))];
      expect(_build(eps), isEmpty);
    });

    test('đủ cả hai thì chặng đầu hình thành ngay, là chặng đang mở', () {
      final chapters = _build([..._base(), _ep('A', _day(43))]);
      expect(chapters, hasLength(1));
      final c = chapters.single;
      expect(c.id, 'ch1');
      expect(c.isOpen, isTrue);
      expect(c.entries, 9, reason: 'chặng mở nhận cả ghi nhận sau mốc tạo');
      expect(c.formedAt, _day(42));
      expect(c.start, _day(0));
      expect(c.end, _day(43));
      expect(c.dominant, ScaDimension.s1);
      expect(c.isNewAt(_day(50)), isTrue);
      expect(c.isNewAt(_day(57)), isFalse);
    });

    test('ghi nhận không tra được tên thì không phải ghi nhận hợp lệ', () {
      final eps = [
        for (var i = 0; i < 7; i++) _ep('A', _day(i)),
        _ep(null, _day(42)),
        _ep('X-99', _day(43)),
      ];
      expect(_build(eps), isEmpty);
    });
  });

  group('chuyển chặng: tiểu cấu phần mới giữ qua 3 ghi nhận liên tiếp', () {
    test('3 lần liên tiếp một tiểu cấu phần khác thì mở chặng mới', () {
      final eps = [
        ..._base(),
        for (var i = 0; i < 3; i++) _ep('B', _day(50 + i)),
      ];
      final chapters = _build(eps);
      expect(chapters, hasLength(2));
      expect(chapters.first.entries, 8);
      expect(chapters.first.isOpen, isFalse);
      expect(chapters.last.entries, 3);
      expect(chapters.last.start, _day(50));
      expect(chapters.last.formedAt, _day(50));
      expect(chapters.last.dominant, ScaDimension.c2);
      expect(chapters.last.isOpen, isTrue);
    });

    test('chưa đủ 3 lần thì giữ chặng hiện tại', () {
      final eps = [
        ..._base(),
        _ep('B', _day(50)),
        _ep('B', _day(51)),
        _ep('A', _day(52)), // chuỗi bị cắt
        _ep('B', _day(53)),
      ];
      final chapters = _build(eps);
      expect(chapters, hasLength(1));
      expect(chapters.single.entries, 12);
    });

    test('một tình huống khác cùng tiểu cấu phần không làm đổi chặng', () {
      final eps = [
        ..._base(),
        for (var i = 0; i < 4; i++) _ep('D', _day(50 + i)),
      ];
      expect(_build(eps), hasLength(1));
    });

    test('chuỗi lẫn hai tiểu cấu phần khác nhau thì không đổi chặng', () {
      final eps = [
        ..._base(),
        _ep('B', _day(50)),
        _ep('C', _day(51)),
        _ep('B', _day(52)),
      ];
      expect(_build(eps), hasLength(1));
    });

    test('ghi nhận nhóm tích cực nằm giữa không cắt chuỗi, không tính vào', () {
      final eps = [
        ..._base(),
        _ep('B', _day(50)),
        _ep('P', _day(51)),
        _ep('B', _day(52)),
        _ep('B', _day(53)),
      ];
      final chapters = _build(eps);
      expect(chapters, hasLength(2));
      expect(chapters.last.entries, 4, reason: 'P thuộc chặng mới');
    });

    test('trước khi chặng đầu hình thành thì chưa xét chuyển chặng', () {
      final eps = [
        for (var i = 0; i < 4; i++) _ep('A', _day(i)),
        for (var i = 0; i < 3; i++) _ep('B', _day(10 + i)),
        _ep('A', _day(42)),
      ];
      expect(_build(eps), hasLength(1));
    });
  });

  group('bản đọc chặng', () {
    test('chặng đầu: chỉ có "mới nổi lên" là điều nhiều lần nhất, là nền', () {
      final eps = [
        for (var i = 0; i < 5; i++) _ep('D', _day(i)),
        for (var i = 0; i < 2; i++) _ep('C', _day(5 + i)),
        _ep('D', _day(42)),
      ];
      final c = _build(eps).single;
      expect(c.entries, 8);
      expect(c.rose?.title, _labels['D']);
      expect(c.rose?.count, 6);
      expect(c.rose?.previousCount, isNull);
      expect(c.faded, isNull, reason: 'chỉ có từ chặng thứ hai');
      expect(c.steady, isNull);
      expect(c.ask, isNull);
      expect(
        c.lead,
        'Chặng đầu tiên. Chưa có chặng nào trước để so, nên đây là nền.',
      );
    });

    test('chặng sau: mới nổi lên · đã thôi lặp lại', () {
      final eps = [
        // Chặng 1: A 8 lần (S1).
        ..._base(),
        // Chặng 2 mở từ chuỗi B (C2): B 5, A 1.
        for (var i = 0; i < 3; i++) _ep('B', _day(50 + i)),
        _ep('A', _day(53)),
        for (var i = 0; i < 2; i++) _ep('B', _day(54 + i)),
      ];
      final chapters = _build(eps);
      expect(chapters, hasLength(2));
      final c = chapters.last;
      expect(c.label, 'Chặng 2');
      expect(c.rose?.title, _labels['B']);
      expect((c.rose?.count, c.rose?.previousCount), (5, 0));
      expect(c.faded?.title, _labels['A']);
      expect((c.faded?.count, c.faded?.previousCount), (1, 8));
      expect(
        c.lead,
        'Những gì bạn ghi lại ở chặng này đã đổi chỗ so với chặng trước.',
      );
      expect(c.ask, 'Chuyện đó đã nhẹ đi thật, hay bạn chỉ thôi để ý tới nó?');
    });
  });

  test('tiểu cấu phần lấy theo bảng tình huống của bộ hiện hành', () {
    const situations = [
      WrSituation(
        code: 'A2-N1',
        text: 'Việc dồn rồi trống',
        scaDimension: ScaDimension.a2,
        groupCode: 'A2',
        pillarCode: 'A',
        valence: WrValence.thachThuc,
        wave: 1,
      ),
      WrSituation(
        code: 'cu',
        text: 'Dòng cũ',
        scaDimension: ScaDimension.s1,
        wave: 1,
      ),
    ];
    expect(chapterDimensions(situations), {
      'A2-N1': ScaDimension.a2,
      'cu': null,
    });
  });

  test('nhãn quãng thời gian đúng dạng script', () {
    expect(
      chapterRangeLabel(DateTime(2026, 8, 3), DateTime(2026, 10, 2)),
      'Tháng 8 đến tháng 10',
    );
    expect(
      chapterRangeLabel(DateTime(2026, 8, 3), DateTime(2026, 8, 30)),
      'Tháng 8',
    );
    expect(
      chapterRangeLabel(DateTime(2025, 11, 3), DateTime(2026, 1, 2)),
      'Tháng 11/2025 đến tháng 1/2026',
    );
  });
}
