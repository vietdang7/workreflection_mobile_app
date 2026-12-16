// Tách chữ từ tệp JD ngay trên máy (PDF qua pdfrx, Word .docx qua archive +
// xml). Không gửi tệp đi đâu. Tách thành interface để test bơm bản giả, vì
// pdfium không chạy trong flutter test.

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:xml/xml.dart';

/// Tệp không tách được chữ (hỏng, có mật khẩu, kiểu tệp lạ).
class WrJdTextException implements Exception {
  const WrJdTextException(this.reason);
  final String reason;
  @override
  String toString() => 'WrJdTextException: $reason';
}

abstract class WrJdTextExtractor {
  /// [ext] là đuôi tệp viết thường: 'pdf' hoặc 'docx'.
  Future<String> extract(List<int> bytes, String ext);
}

class WrDeviceJdTextExtractor implements WrJdTextExtractor {
  const WrDeviceJdTextExtractor();

  @override
  Future<String> extract(List<int> bytes, String ext) async {
    switch (ext) {
      case 'docx':
        return extractDocxText(bytes);
      case 'pdf':
        return _extractPdf(bytes);
      default:
        throw WrJdTextException('unsupported:$ext');
    }
  }

  Future<String> _extractPdf(List<int> bytes) async {
    await pdfrxFlutterInitialize();
    final PdfDocument doc;
    try {
      doc = await PdfDocument.openData(
        Uint8List.fromList(bytes),
        sourceName: 'jd-${DateTime.now().microsecondsSinceEpoch}',
      );
    } catch (e) {
      throw WrJdTextException('pdf-open:$e');
    }
    try {
      final b = StringBuffer();
      for (final page in doc.pages) {
        final t = await page.loadText();
        if (t != null) b.writeln(t.fullText);
      }
      return b.toString();
    } finally {
      await doc.dispose();
    }
  }
}

/// Chữ trong word/document.xml của tệp .docx: mỗi đoạn (w:p) một dòng, ghép
/// các mẩu w:t trong đoạn. Thuần Dart nên test được.
String extractDocxText(List<int> bytes) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } catch (e) {
    throw WrJdTextException('docx-zip:$e');
  }
  final entry = zip.findFile('word/document.xml');
  if (entry == null) throw const WrJdTextException('docx-no-document');
  final XmlDocument xml;
  try {
    xml = XmlDocument.parse(utf8.decode(entry.content, allowMalformed: true));
  } catch (e) {
    throw WrJdTextException('docx-xml:$e');
  }
  final lines = <String>[];
  for (final p in xml.descendants.whereType<XmlElement>()) {
    if (p.name.qualified != 'w:p') continue;
    final line = p.descendants
        .whereType<XmlElement>()
        .where((e) => e.name.qualified == 'w:t')
        .map((e) => e.innerText)
        .join();
    if (line.trim().isNotEmpty) lines.add(line);
  }
  return lines.join('\n');
}

final wrJdTextExtractorProvider = Provider<WrJdTextExtractor>(
  (_) => const WrDeviceJdTextExtractor(),
);
