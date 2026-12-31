// Bộ mô tả sáu trường của màn "Thông tin của bạn".
//
// Điều đáng canh nhất ở đây KHÔNG phải nhãn hay thứ tự, mà là bản đồ cột: trường
// nào nằm ở bảng nào. Ghi nhầm bảng thì màn này và màn Sửa hồ sơ hiện hai giá
// trị khác nhau cho cùng một câu hỏi, và không test giao diện nào bắt được.
//
// Run: flutter test test/logic/wr_my_info_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/l10n/wr_tr.dart';
import 'package:workreflection_mobile/core/logic/profile_options.dart';
import 'package:workreflection_mobile/core/logic/wr_my_info.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';
import 'package:workreflection_mobile/l10n/app_localizations_en.dart';
import 'package:workreflection_mobile/l10n/app_localizations_vi.dart';

void main() {
  final AppLocalizations l10n = AppLocalizationsVi();
  final AppLocalizations l10nEn = AppLocalizationsEn();

  tearDown(() => wrSetLocale('vi'));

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

    test('ba trường dùng chung khớp bộ v588 (6/5/5) ở cả VI và EN', () {
      expect(
        positionOptions(l10n).map((o) => (o.value, o.label)).toList(),
        [
          ('staff', 'Nhân viên'),
          ('specialist', 'Chuyên viên'),
          ('team_lead', 'Trưởng nhóm'),
          ('middle_manager', 'Quản lý cấp trung'),
          ('senior_manager', 'Quản lý cấp cao'),
          ('business_owner', 'Chủ doanh nghiệp'),
        ],
      );
      expect(
        positionOptions(l10nEn).map((o) => (o.value, o.label)).toList(),
        [
          ('staff', 'Staff'),
          ('specialist', 'Specialist'),
          ('team_lead', 'Team Lead'),
          ('middle_manager', 'Middle Manager'),
          ('senior_manager', 'Senior Manager'),
          ('business_owner', 'Business Owner'),
        ],
      );

      expect(
        companySizeOptions(l10n).map((o) => (o.value, o.label)).toList(),
        [
          ('1_10', 'Dưới 10 người'),
          ('11_50', '10 đến 50'),
          ('51_200', '51 đến 200'),
          ('201_1000', '201 đến 1000'),
          ('1000_plus', 'Trên 1000'),
        ],
      );
      expect(
        companySizeOptions(l10nEn).map((o) => (o.value, o.label)).toList(),
        [
          ('1_10', 'Under 10 people'),
          ('11_50', '10 to 50'),
          ('51_200', '51 to 200'),
          ('201_1000', '201 to 1000'),
          ('1000_plus', 'Over 1000'),
        ],
      );

      expect(
        workExperienceOptions(l10n).map((o) => (o.value, o.label)).toList(),
        [
          ('less_1', 'Dưới 1 năm'),
          ('1_3', '1 đến 3 năm'),
          ('4_7', '4 đến 7 năm'),
          ('8_15', '8 đến 15 năm'),
          ('15_plus', 'Trên 15 năm'),
        ],
      );
      expect(
        workExperienceOptions(l10nEn).map((o) => (o.value, o.label)).toList(),
        [
          ('less_1', 'Under 1 year'),
          ('1_3', '1 to 3 years'),
          ('4_7', '4 to 7 years'),
          ('8_15', '8 to 15 years'),
          ('15_plus', 'Over 15 years'),
        ],
      );
    });

    test('legacyProfileOptionLabel dịch đúng mã cũ cả VI và EN', () {
      expect(legacyProfileOptionLabel('position', 'manager', l10n), 'Quản lý');
      expect(legacyProfileOptionLabel('position', 'manager', l10nEn), 'Manager');
      expect(legacyProfileOptionLabel('position', 'director', l10n), 'Giám đốc');
      expect(legacyProfileOptionLabel('position', 'c_level', l10n), 'C-Level');
      expect(legacyProfileOptionLabel('position', 'intern', l10n), 'Thực tập sinh');
      expect(legacyProfileOptionLabel('position', 'freelancer', l10n), 'Freelancer');
      expect(legacyProfileOptionLabel('position', 'other', l10n), 'Khác');
      expect(
        legacyProfileOptionLabel('company_size', '201_500', l10n),
        '201–500 người',
      );
      expect(
        legacyProfileOptionLabel('company_size', '501_1000', l10nEn),
        '501–1000 people',
      );
      expect(
        legacyProfileOptionLabel('total_work_experience', '3_5', l10n),
        '3–5 năm',
      );
      expect(
        legacyProfileOptionLabel('work_experience', '5_10', l10nEn),
        '5–10 years',
      );
      expect(
        legacyProfileOptionLabel('total_work_experience', '10_plus', l10n),
        'Trên 10 năm',
      );
      expect(legacyProfileOptionLabel('position', 'unknown_slug', l10n), isNull);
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

    test('mã legacy trả về nhãn đã dịch thay vì mã thô', () {
      final fields = myInfoFields(l10n);
      final position = fields.firstWhere((f) => f.column == 'position');
      final size = fields.firstWhere((f) => f.column == 'company_size');
      final exp = fields.firstWhere((f) => f.column == 'total_work_experience');

      expect(myInfoLabelFor(position, 'manager'), 'Quản lý');
      expect(myInfoLabelFor(position, 'director'), 'Giám đốc');
      expect(myInfoLabelFor(size, '201_500'), '201–500 người');
      expect(myInfoLabelFor(size, '501_1000'), '501–1000 người');
      expect(myInfoLabelFor(exp, '5_10'), '5–10 năm');
      expect(myInfoLabelFor(exp, '10_plus'), 'Trên 10 năm');

      wrSetLocale('en');
      expect(myInfoLabelFor(position, 'manager'), 'Manager');
      expect(myInfoLabelFor(size, '201_500'), '201–500 people');
      expect(myInfoLabelFor(exp, '5_10'), '5–10 years');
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
