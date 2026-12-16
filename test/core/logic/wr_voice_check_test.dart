// Bộ kiểm văn phong (voice/style.json của gói đặc tả 13/12/2026).
//
// Phần 1: hàm kiểm bắt đúng từng luật.
// Phần 2: quét mọi chuỗi tiếng Việt trong `tr('…', '…')` của lib/, gồm cả
// khuôn câu do các hàm ghép câu sinh ra (đặc tả: "lỗi dễ xảy ra nhất nằm
// trong các hàm ghép câu").

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_voice_check.dart';

/// Chỗ còn vi phạm đã biết, chờ quyết định. Mỗi dòng: "file:luật".
/// Xoá dòng khi đã sửa; test báo lỗi nếu dòng không còn cần.
const Set<String> _knownExceptions = {
  // Bộ 15 câu cũ, chỉ giữ để đọc lại kết quả của người đã làm trước đây.
  'lib/core/logic/wr_self_check_questions.dart:minhChiNguoiDung',
  // Lời đọc video giới thiệu: khớp file âm thanh đã thu sẵn, đổi chữ phải
  // thu lại tiếng.
  'lib/features/onboarding/intro_video_script.dart:minhChiNguoiDung',
  // deepSelfCheckTrendText: GitNexus báo CRITICAL, chờ Duy duyệt sửa chữ.
  'lib/core/logic/wr_deep_interpretation.dart:minhChiNguoiDung',
};

/// Chuỗi tiếng Việt (tham số đầu) của mọi lời gọi tr(...) trong [src].
Iterable<(int, String)> _viStrings(String src) sync* {
  final call = RegExp(r"\btr\(\s*((?:'(?:[^'\\]|\\.)*'\s*)+)");
  final lit = RegExp(r"'((?:[^'\\]|\\.)*)'");
  for (final m in call.allMatches(src)) {
    final text = lit.allMatches(m.group(1)!).map((x) => x.group(1)!).join();
    final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
    yield (line, text);
  }
}

void main() {
  group('wrVoiceViolations', () {
    test('mã tiểu cấu phần', () {
      expect(
        wrVoiceViolations('Nhóm S1 đang yếu'),
        contains(WrVoiceRule.scaCode),
      );
      expect(
        wrVoiceViolations('Tình huống C2-01'),
        isNot(contains(WrVoiceRule.scaCode)),
      );
    });
    test('dấu gạch ngang dài', () {
      expect(wrVoiceViolations('Một — hai'), contains(WrVoiceRule.emDash));
    });
    test('từ cấm', () {
      expect(
        wrVoiceViolations('Đổi mindset'),
        contains(WrVoiceRule.bannedWord),
      );
      expect(
        wrVoiceViolations('Một bước bứt phá'),
        contains(WrVoiceRule.bannedWord),
      );
    });
    test('hệ thống xưng tôi, giọng người dùng thì được', () {
      expect(
        wrVoiceViolations('Tôi nghĩ bạn nên thử'),
        contains(WrVoiceRule.systemSaysToi),
      );
      expect(wrVoiceOk('Đúng với tôi', systemVoice: false), isTrue);
    });
    test('mình chỉ người dùng', () {
      expect(
        wrVoiceViolations('Bạn nhìn lại công việc của mình'),
        contains(WrVoiceRule.minhChiNguoiDung),
      );
      expect(
        wrVoiceOk('Bạn nhìn lại công việc của bạn, có thể thử một bước nhỏ.'),
        isTrue,
      );
    });
    test('từ tuyệt đối, trừ cụm được miễn', () {
      expect(
        wrVoiceViolations('Bạn luôn luôn im lặng'),
        contains(WrVoiceRule.absoluteWord),
      );
      expect(
        wrVoiceViolations('Các lần đều giống nhau'),
        contains(WrVoiceRule.absoluteWord),
      );
      expect(wrVoiceViolations('Bạn ghi lại đều đặn'), isEmpty);
      expect(wrVoiceViolations('Mình chưa chắc chắn điều này'), isEmpty);
    });
    test('chúng ta gộp nhóm, văn nói', () {
      expect(
        wrVoiceViolations('Chúng ta vừa thấy'),
        contains(WrVoiceRule.chungTaGopNhom),
      );
      expect(
        wrVoiceViolations('Vậy thì thử lại'),
        contains(WrVoiceRule.spokenRegister),
      );
    });
  });

  test('chuỗi tiếng Việt trong lib/ không phạm luật văn phong', () {
    final found = <String, List<String>>{};
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final f in files) {
      final path = f.path.replaceAll(r'\', '/');
      for (final (line, text) in _viStrings(f.readAsStringSync())) {
        // Nhãn giao diện và giọng người dùng ("Đúng với tôi") nằm lẫn trong
        // tr(), nên ở đây chỉ chặn những luật đúng ở mọi chỗ cùng luật "mình
        // chỉ người dùng". Từ tuyệt đối và "tôi" được kiểm trong các câu đọc
        // do hệ thống sinh, qua wrVoiceViolations lúc chạy.
        final rules = wrVoiceViolations(
          text,
          checkAbsolute: false,
        ).difference({WrVoiceRule.systemSaysToi});
        for (final r in rules) {
          found.putIfAbsent('$path:${r.name}', () => []).add('$line: $text');
        }
      }
    }
    final unexpected = Map.of(found)
      ..removeWhere((k, _) => _knownExceptions.contains(k));
    expect(unexpected, isEmpty, reason: unexpected.toString());
    final stale = _knownExceptions.difference(found.keys.toSet());
    expect(stale, isEmpty, reason: 'Ngoại lệ đã sửa xong, xoá khỏi danh sách');
  });
}
