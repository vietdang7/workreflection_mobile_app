// Bốn bước của một chủ đề người dùng tự thêm (`buildUserPracticeSteps`).

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_practice_v47.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';

void main() {
  group('buildUserPracticeSteps', () {
    test('mô tả bước 3 theo script, không nhắc lại điều đã thử', () {
      final steps = buildUserPracticeSteps(
        themeId: 'u-1',
        intake: const PracticeIntake(
          situation: 's',
          goal: 'Nói rõ hơn',
          tried: 'Góp ý ngay trong họp.',
        ),
      );
      expect(
        steps[2].content,
        'Mở phần gợi ý, chọn một cách, rồi thử trong một tình huống thật liên '
        'quan tới nói rõ hơn.',
      );
      expect(steps[2].contentEn, isNot(contains('do not repeat')));
    });

    test('bước 4 là "Câu hỏi cho lần sau", cả bốn bước miễn phí', () {
      final steps = buildUserPracticeSteps(
        themeId: 'u-1',
        intake: const PracticeIntake(situation: 's', goal: 'Nói rõ hơn'),
      );
      expect(steps[3].title, 'Câu hỏi cho lần sau: Điều bạn muốn hỏi lần tới');
      expect(
        steps[3].content,
        'Sau khi thử, bạn muốn mang theo câu hỏi nào cho lần sau?',
      );
      expect(steps.any((s) => s.isPremium), isFalse);
      expect(steps[0].title, 'Nhận diện: Quan sát một tình huống thật');
      expect(steps[1].title, 'Phần của tôi: Tách phần mình và phần bối cảnh');
      expect(steps[2].title, 'Chọn một cách: Chọn một cách rồi thử');
    });
  });
}
