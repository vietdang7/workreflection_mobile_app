import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/data/wr_jd_text.dart';
import 'package:workreflection_mobile/core/logic/wr_jd_reader.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';

/// Một JD đủ dài (> kJdMinChars) chỉ nhắc tới vai trò và đào tạo.
String _jd(String body) => '$body ${'Mô tả chung về vị trí. ' * 20}';

List<int> _docx(List<String> paragraphs) {
  final xml = StringBuffer(
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>',
  );
  for (final p in paragraphs) {
    final half = p.length ~/ 2;
    xml.write(
      '<w:p><w:r><w:t>${p.substring(0, half)}</w:t></w:r>'
      '<w:r><w:t xml:space="preserve">${p.substring(half)}</w:t></w:r></w:p>',
    );
  }
  xml.write('</w:body></w:document>');
  final archive = Archive()
    ..addFile(ArchiveFile.string('word/document.xml', xml.toString()));
  return ZipEncoder().encode(archive);
}

void main() {
  group('redactJdText', () {
    test('xoá email và số điện thoại Việt Nam', () {
      final out = redactJdText(
        'Liên hệ hr.team@abc.com.vn hoặc 0912 345 678, +84 912.345.678, '
        '(028) không phải số đủ dài.',
      );
      expect(out, isNot(contains('@')));
      expect(out, isNot(contains('0912 345 678')));
      expect(out, isNot(contains('912.345.678')));
      expect(out, contains('[đã xoá]'));
    });

    test('xoá tên công ty người dùng gõ, không phân biệt hoa thường', () {
      final out = redactJdText(
        'Công ty ABC Corp tuyển. abc corp là nơi...',
        companyName: 'ABC Corp',
      );
      expect(out.toLowerCase(), isNot(contains('abc corp')));
    });

    test('tên công ty quá ngắn hoặc trống thì bỏ qua', () {
      expect(redactJdText('A b c', companyName: ' '), 'A b c');
      expect(redactJdText('A b c', companyName: 'A'), 'A b c');
    });
  });

  group('readJdFlags', () {
    test('JD quá ngắn: cả 10 mảng là chưa đủ dữ liệu', () {
      final f = readJdFlags('Trách nhiệm: báo cáo cho trưởng phòng.');
      expect(f.length, 10);
      expect(f.values.toSet(), {JdFlag.chuaDuDuLieu});
    });

    test('JD đủ dài: có từ khoá thì có, không thì không', () {
      final f = readJdFlags(
        _jd('Trách nhiệm chính: lập kế hoạch. Được đào tạo bài bản.'),
      );
      expect(f[ScaDimension.s1], JdFlag.coTrongJd);
      expect(f[ScaDimension.a3], JdFlag.coTrongJd);
      expect(f[ScaDimension.s2], JdFlag.khongCoTrongJd);
      expect(f[ScaDimension.a2], JdFlag.khongCoTrongJd);
    });

    test('Văn hoá luôn chưa đủ dữ liệu, kể cả khi JD rất đầy đủ', () {
      final f = readJdFlags(
        _jd('Môi trường tin tưởng, cởi mở, giao tiếp tốt, phản hồi thẳng thắn.'),
      );
      for (final d in kJdCultureDims) {
        expect(f[d], JdFlag.chuaDuDuLieu);
      }
    });

    test('khớp không dấu và tiếng Anh, tính từ đầu từ', () {
      final f = readJdFlags(
        _jd('Key responsibilities include cross-functional workflow.'),
      );
      expect(f[ScaDimension.s1], JdFlag.coTrongJd);
      expect(f[ScaDimension.s2], JdFlag.coTrongJd);
      // "microprocessor" không được tính là "process".
      final g = readJdFlags(_jd('Thiết kế microprocessor.'));
      expect(g[ScaDimension.s2], JdFlag.khongCoTrongJd);
      // Gõ không dấu vẫn khớp.
      final h = readJdFlags(_jd('Co lo trinh thang tien ro rang.'));
      expect(h[ScaDimension.a4], JdFlag.coTrongJd);
    });

    test('cùng một JD luôn ra cùng kết quả', () {
      final t = _jd('Mục tiêu quý, KPI, deadline hàng tuần.');
      expect(readJdFlags(t), readJdFlags(t));
    });

    test('có đủ 7 mảng có từ khoá', () {
      expect(kJdKeywords.keys.toSet(), kJdScopeDims.toSet());
      for (final d in kJdScopeDims) {
        expect(kJdKeywords[d], isNotEmpty);
      }
    });
  });

  group('WrJdReading', () {
    test('lưu rồi đọc lại giữ nguyên cờ, không có chữ JD', () {
      final r = WrJdReading(
        fileName: 'jd.pdf',
        readAt: DateTime(2026, 12, 15, 9),
        flags: readJdFlags(_jd('Trách nhiệm rõ ràng.')),
      );
      final j = r.toJson();
      expect(j.keys.toSet(), {'file_name', 'read_at', 'flags'});
      final back = WrJdReading.fromJson(j)!;
      expect(back.fileName, 'jd.pdf');
      expect(back.flags, r.flags);
      expect(back.flagOf(ScaDimension.s1), JdFlag.coTrongJd);
    });

    test('tooShort khi cả 7 mảng chưa đủ dữ liệu', () {
      final r = WrJdReading(
        fileName: 'a.docx',
        readAt: DateTime(2026),
        flags: readJdFlags('ngắn'),
      );
      expect(r.tooShort, isTrue);
    });
  });

  group('extractDocxText', () {
    test('ghép các mẩu chữ trong đoạn, mỗi đoạn một dòng', () {
      final text = extractDocxText(
        _docx(['Trách nhiệm chính', 'Báo cáo cho trưởng phòng']),
      );
      expect(text, 'Trách nhiệm chính\nBáo cáo cho trưởng phòng');
    });

    test('tệp hỏng thì báo lỗi rõ', () {
      expect(
        () => extractDocxText([1, 2, 3]),
        throwsA(isA<WrJdTextException>()),
      );
    });
  });
}
