// Bộ mô tả sáu trường của màn "Thông tin của bạn".
//
// Điều đáng canh nhất ở đây KHÔNG phải nhãn hay thứ tự, mà là bản đồ cột: trường
// nào nằm ở bảng nào. Ghi nhầm bảng thì màn này và màn Sửa hồ sơ hiện hai giá
// trị khác nhau cho cùng một câu hỏi, và không test giao diện nào bắt được.
//
// Run: flutter test test/logic/wr_my_info_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_my_info.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';
import 'package:workreflection_mobile/l10n/app_localizations_vi.dart';

void main() {
  final AppLocalizations l10n = AppLocalizationsVi();

  group('myInfoFields', () {
    test('có đúng sáu trường, đúng thứ tự của mockup v588', () {
      expect(myInfoFields(l10n).map((f) => f.column).toList(), [
        'full_name',
        'city',
        'org_industry',
        'position',
        'company_size',
        'total_work_experience',
      ]);
    });

    test('mỗi trường đi về đúng bảng của nó', () {
      final byColumn = {for (final f in myInfoFields(l10n)) f.column: f.store};
      for (final c in [
        'full_name',
        'position',
        'company_size',
        'total_work_experience',
      ]) {
        expect(byColumn[c], MyInfoStore.ccProfile, reason: c);
      }
      for (final c in ['city', 'org_industry']) {
        expect(byColumn[c], MyInfoStore.mobileProfile, reason: c);
      }
    });

    test('12 ngành, tám mã đã có dữ liệu vẫn còn đủ', () {
      final codes = myInfoIndustryOptions().map((o) => o.value).toSet();
      expect(codes, hasLength(12));
      expect(
        codes,
        containsAll(orgSurveyIndustryOptions().map((o) => o.value)),
      );
    });

    // Cột `wr_org_survey_responses.industry` có CHECK đúng tám mã này. Lệch một
    // mã là máy chủ từ chối cả bài khảo sát.
    test('khảo sát tổ chức chỉ gửi mã máy chủ nhận', () {
      final sql = File(
        'supabase/migrations/20261001100000_wr_org_survey_v2.sql',
      ).readAsStringSync();
      final list = RegExp(
        r'check \(industry in \(([^)]*)\)',
      ).firstMatch(sql)![1]!;
      expect(
        orgSurveyIndustryOptions().map((o) => o.value).toSet(),
        RegExp(r"'([a-z_]+)'").allMatches(list).map((m) => m[1]!).toSet(),
      );
    });

    test('trường dùng chung giữ NGUYÊN danh sách mã của web', () {
      // Mockup rút "Vị trí" còn ba mức. Lấy theo mockup là làm mồ côi giá trị
      // của người đã khai bên web — họ sẽ thấy "Chưa có" ở trường mình đã điền.
      final position = myInfoFields(
        l10n,
      ).firstWhere((f) => f.column == 'position');
      expect(position.options.length, 8);
      expect(position.options.map((o) => o.value), contains('team_lead'));
    });

    test('chỉ ô tên là gõ tay', () {
      expect(
        [
          for (final f in myInfoFields(l10n))
            if (f.options.isEmpty) f.column,
        ],
        [kMyInfoNameColumn],
      );
    });
  });

  group('myInfoLabelFor', () {
    final city = myInfoFields(l10n).firstWhere((f) => f.column == 'city');

    test('đổi mã sang nhãn', () {
      expect(myInfoLabelFor(city, 'hcm'), 'TP.HCM');
    });

    test('null và chuỗi trắng đều là chưa điền', () {
      expect(myInfoLabelFor(city, null), isNull);
      expect(myInfoLabelFor(city, '   '), isNull);
    });

    test('mã lạ trả về nguyên văn, KHÔNG coi là chưa điền', () {
      // Người đó có khai, chỉ là app không dịch được mã. Nói "Chưa có" là nói
      // sai và còn xui họ khai đè lên.
      expect(myInfoLabelFor(city, 'da_nang'), 'da_nang');
    });
  });

  group('myInfoFilledCount', () {
    final fields = myInfoFields(l10n);

    test('chưa điền gì là 0', () {
      expect(myInfoFilledCount(fields, (_) => null), 0);
    });

    test('điền hết là 6', () {
      expect(myInfoFilledCount(fields, (_) => 'x'), 6);
    });

    test('chuỗi trắng không tính là đã điền', () {
      expect(
        myInfoFilledCount(fields, (f) => f.column == 'city' ? '  ' : null),
        0,
      );
    });

    test('đếm đúng khi điền một phần', () {
      const filled = {'city', 'position', 'org_industry'};
      expect(
        myInfoFilledCount(
          fields,
          (f) => filled.contains(f.column) ? 'x' : null,
        ),
        3,
      );
    });
  });
}
