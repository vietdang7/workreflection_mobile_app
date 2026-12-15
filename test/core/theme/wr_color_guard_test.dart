import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Danh sách đường dẫn trong `lib/` được miễn kiểm tra màu cứng, kèm lý do rõ ràng:
/// - `lib/core/theme/`: nơi định nghĩa `WrPalette`, `WrTokens` và `WrTheme`.
/// - `lib/core/pdf/`: dựng file PDF in ấn (nền giấy trắng cố định, dùng `PdfColor.fromInt`
///   của gói `pdf` chứ không phải màu giao diện Flutter / `WrTokens`).
const _kExcludedPrefixes = <String>[
  'lib/core/theme/',
  'lib/core/pdf/',
];

bool _isExcluded(String relativePath) {
  final normalized = relativePath.replaceAll('\\', '/');
  return _kExcludedPrefixes.any(normalized.startsWith);
}

void main() {
  test('mọi file Dart trong lib/ ngoài lib/core/theme/ không còn WrColors. hay Color(0x', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue, reason: 'Phải chạy test từ gốc repo');

    final violations = <String>[];
    final pattern = RegExp(r'\bWrColors\.|Color\(0x|Color\.from(?:RGBO|ARGB)\(');

    final dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    for (final file in dartFiles) {
      final path = file.path.replaceAll('\\', '/');
      if (_isExcluded(path)) continue;

      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (pattern.hasMatch(line)) {
          violations.add('$path:${i + 1}: ${line.trim()}');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Mọi màu giao diện ngoài lib/core/theme/ phải đi qua WrTokens / WrPalette:\n'
          '${violations.join('\n')}',
    );
  });
}
