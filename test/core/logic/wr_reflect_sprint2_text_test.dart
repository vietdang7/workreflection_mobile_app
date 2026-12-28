// Câu chữ luồng Reflect theo script Sprint 2 (dòng 1308, 1444, 1499-1607).
//
// Run: flutter test test/core/logic/wr_reflect_sprint2_text_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/l10n/wr_tr.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_reflect_v47.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';

void main() {
  setUp(() => wrEnglish = false);
  tearDown(() => wrEnglish = false);

  test('nhãn bốn bước nguyên văn script', () {
    expect(reflectStepEyebrow(0), 'Bước 1/4 · Tình huống giống bạn');
    expect(reflectStepEyebrow(1), 'Bước 2/4 · Khoảnh khắc cụ thể');
    expect(reflectStepEyebrow(2), 'Bước 3/4 · Nhìn lại sâu hơn');
    expect(reflectStepEyebrow(3), 'Bước 4/4 · Thử lại lần tới');
  });

  test(
    'aha của "Điều khác" theo khuôn chung với title và aha của mục other',
    () {
      expect(
        reflectionAhaFor(detail: 'bất kỳ'),
        'Điều bạn vừa kể có thể không chỉ là “Điều khác, để tôi tự mô tả”.\n\n'
        'Có thể phần đáng nhìn thêm là: Dừng lại để gọi tên một trải nghiệm cụ '
        'thể đã là bước phản chiếu quan trọng nhất, dù tôi chưa chắc chắn về ý '
        'nghĩa của nó.',
      );
      expect(reflectionAhaFor(code: 'other'), reflectionAhaFor());
    },
  );

  test('câu phụ màn hoàn tất nguyên văn script', () {
    expect(
      kDoneSavedNote,
      'Lần nhìn lại này vừa để lại thêm một mảnh cho hành trình của bạn.',
    );
    expect(
      kDoneCompletionNote,
      'Điều bạn vừa hoàn thành / học được đã được lưu như một sự thật đã xảy '
      'ra, không phải một việc cần làm.',
    );
  });

  group('deep-reflection.json (25/12/2026)', () {
    test('bước 2 dùng trường reflection riêng của tình huống', () {
      expect(
        step2PromptFor('Điều gì khiến bạn dừng lại ở buổi họp đó?'),
        'Điều gì khiến bạn dừng lại ở buổi họp đó?',
      );
      expect(step2PromptFor('   '), 'Khoảnh khắc nào bạn còn nhớ rõ?');
      expect(step2PromptFor(null), 'Khoảnh khắc nào bạn còn nhớ rõ?');
    });

    test('bước 3 đúng tiêu đề và hai nút của đặc tả', () {
      expect(kInsightTitle, 'Một góc nhìn để bạn thử soi lại');
      expect(kInsightAgree, 'Gần với tôi');
      expect(kInsightRetell, 'Chưa đúng lắm');
    });

    test('bước 4 có biến thể tiêu đề riêng cho P và N', () {
      expect(takeAwayTitleForDim('C2'), 'Nếu chỉ chọn một phép thử cho lần sau?');
      expect(takeAwayTitleForDim('P'), 'Điều đáng giữ lại từ lần này?');
      expect(takeAwayTitleForDim('N'), 'Bạn muốn làm gì với câu hỏi này?');
    });

    test('bước 4: P và N tuyệt đối không nhận lựa chọn SCA hay "Quan sát thêm '
        'một lần"', () {
      final pOpts = reflectionNextOptions(
        code: 'P-01',
        dim: 'P',
        ptitle: 'Ghi lại việc đã làm tốt',
        practice: 'Viết 1 dòng về điều giúp tôi hoàn thành.',
      );
      expect(pOpts.first.title, 'Ghi lại việc đã làm tốt');
      expect(pOpts.last.title, 'Chỉ cần vậy là đủ');
      expect(
        pOpts.any((o) => o.title == 'Quan sát thêm một lần'),
        isFalse,
      );
      expect(pOpts.length, lessThanOrEqualTo(4));

      final nOpts = reflectionNextOptions(
        code: 'N-01',
        dim: 'N',
        practice: 'Để câu hỏi đó nằm yên thêm vài ngày.',
      );
      expect(nOpts.last.title, 'Chưa trả lời lúc này');
      expect(
        nOpts.any((o) => o.title == 'Quan sát thêm một lần'),
        isFalse,
      );
      expect(nOpts.length, lessThanOrEqualTo(4));
    });

    test('bước 4 với approvedDimOptions dùng tối đa 2 lựa chọn đã duyệt và '
        '"Chỉ ghi nhận hôm nay"', () {
      const approved = [
        PracticeOption(title: 'Nêu một ý đã chuẩn bị', lead: 'f1', tradeoff: 'x1'),
        PracticeOption(title: 'Gửi ý qua kênh riêng', lead: 'f2', tradeoff: 'x2'),
        PracticeOption(title: 'Chưa nói lần này', lead: 'f3', tradeoff: 'x3'),
      ];
      final opts = reflectionNextOptions(
        code: 'C2-04',
        dim: 'C2',
        ptitle: 'Quay lại ý chính',
        practice: 'Nói thêm một câu ngắn.',
        approvedDimOptions: approved,
      );
      expect(opts.map((o) => o.title).toList(), [
        'Quay lại ý chính',
        'Nêu một ý đã chuẩn bị',
        'Gửi ý qua kênh riêng',
        'Chỉ ghi nhận hôm nay',
      ]);
      expect(opts.any((o) => o.title == 'Quan sát thêm một lần'), isFalse);
    });

    test('conditionBandLabel khớp ngưỡng wr_thresholds.dart', () {
      expect(conditionBandLabel(null), isNull);
      expect(conditionBandLabel(kWrBandNangDo), 'Đang nâng đỡ');
      expect(conditionBandLabel(kWrBandChuaDeu), 'Nâng đỡ chưa đều');
      expect(conditionBandLabel(kWrBandThatThuong), 'Thất thường');
      expect(conditionBandLabel(1.0), 'Đang cản trở');
    });
  });
}
