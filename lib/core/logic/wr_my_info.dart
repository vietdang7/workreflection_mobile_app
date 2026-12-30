// "Thông tin của bạn": sáu trường chốt 30/12/2026 (`rules/display.json >
// profile_fields`, mockup v588 `INFO_FIELDS`). Chỉ hỏi những gì có chỗ dùng: đặt
// kết quả cạnh mặt bằng chung cùng ngành, cùng cấp bậc, và Thành phố cho Trà
// chiều. Đã bỏ Loại hình công ty và Mảng công việc khỏi màn này; dữ liệu cũ
// trong DB giữ nguyên.
//
// Mỗi trường phải nói rõ nó nằm ở bảng nào ([MyInfoStore]): bốn trường dùng
// chung cột với web ở `cc_profiles`, hai trường còn lại của riêng app ở
// `wr_mobile_profiles`. Ghi nhầm bảng thì hai nơi hiện hai giá trị khác nhau cho
// cùng một câu hỏi.
//
// ⚠ Danh sách lựa chọn của ba trường chung LẤY NGUYÊN từ `profile_options.dart`,
//   không lấy theo mockup: dữ liệu đang lưu là mã của web, đổi danh sách là làm
//   mồ côi giá trị của những người đã điền.

import '../../l10n/app_localizations.dart';
import '../l10n/wr_tr.dart';
import 'profile_options.dart';

/// Trường này lưu ở bảng nào. Quyết định luôn đường ghi: [ccProfile] đi qua
/// `updateCcProfile`, [mobileProfile] đi qua `saveMyInfo`.
enum MyInfoStore { ccProfile, mobileProfile }

typedef MyInfoField = ({
  /// Tên CỘT trong bảng, không phải nhãn. Dùng thẳng làm khoá khi ghi.
  String column,
  String label,
  MyInfoStore store,
  List<ProfileOption> options,
});

/// Tên cột của ô gõ tay duy nhất ở màn này.
const String kMyInfoNameColumn = 'full_name';

/// Thành phố đang làm việc. Trường của riêng app.
List<ProfileOption> myInfoCityOptions() => [
  (value: 'hcm', label: 'TP.HCM'),
  (value: 'hanoi', label: tr('Hà Nội', 'Hanoi')),
  (value: 'danang', label: tr('Đà Nẵng', 'Da Nang')),
  (value: 'cantho', label: tr('Cần Thơ', 'Can Tho')),
  (value: 'haiphong', label: tr('Hải Phòng', 'Hai Phong')),
  (value: 'other', label: tr('Tỉnh thành khác', 'Another province or city')),
  (value: 'abroad', label: tr('Đang ở nước ngoài', 'Living abroad')),
];

/// Ngành nghề: 12 mục của mockup v588. Tám mã có từ trước giữ nguyên mã, chỉ
/// đổi nhãn, nên người đã chọn vẫn thấy lựa chọn của mình.
///
/// ⚠ Khảo sát tổ chức KHÔNG dùng danh sách này, xem [orgSurveyIndustryOptions].
List<ProfileOption> myInfoIndustryOptions() => [
  (value: 'tech', label: tr('Công nghệ thông tin', 'Information technology')),
  (
    value: 'finance',
    label: tr(
      'Tài chính, ngân hàng, bảo hiểm',
      'Finance, banking and insurance',
    ),
  ),
  (
    value: 'retail',
    label: tr('Bán lẻ, hàng tiêu dùng', 'Retail and consumer goods'),
  ),
  (value: 'manufacturing', label: tr('Sản xuất, chế tạo', 'Manufacturing')),
  (
    value: 'education',
    label: tr('Giáo dục, đào tạo', 'Education and training'),
  ),
  (value: 'healthcare', label: tr('Y tế, dược', 'Healthcare and pharma')),
  (
    value: 'construction',
    label: tr('Xây dựng, bất động sản', 'Construction and property'),
  ),
  (
    value: 'logistics',
    label: tr('Vận tải, kho vận', 'Transport and logistics'),
  ),
  (
    value: 'media',
    label: tr('Truyền thông, quảng cáo', 'Media and advertising'),
  ),
  (
    value: 'hospitality',
    label: tr('Du lịch, nhà hàng, khách sạn', 'Travel, restaurants and hotels'),
  ),
  (
    value: 'public',
    label: tr('Nhà nước, phi lợi nhuận', 'Government and non-profit'),
  ),
  (value: 'other', label: tr('Ngành khác', 'Another industry')),
];

/// Lĩnh vực của Khảo sát tổ chức: đúng tám mã mà cột
/// `wr_org_survey_responses.industry` cho phép (CHECK trong
/// `20261001100000_wr_org_survey_v2.sql`). Gửi mã ngoài tám mã này là máy chủ từ
/// chối cả bài khảo sát, nên muốn thêm ngành phải đổi CHECK đó trước.
List<ProfileOption> orgSurveyIndustryOptions() => [
  (value: 'tech', label: tr('Công nghệ', 'Technology')),
  (value: 'finance', label: tr('Tài chính, ngân hàng', 'Finance and banking')),
  (value: 'manufacturing', label: tr('Sản xuất', 'Manufacturing')),
  (value: 'retail', label: tr('Bán lẻ, dịch vụ', 'Retail and services')),
  (value: 'education', label: tr('Giáo dục', 'Education')),
  (value: 'healthcare', label: tr('Y tế', 'Healthcare')),
  (
    value: 'construction',
    label: tr('Xây dựng, bất động sản', 'Construction and property'),
  ),
  (value: 'other', label: tr('Khác', 'Other')),
];

/// Sáu trường, đúng thứ tự của mockup v588. Trường không có lựa chọn nào là ô
/// gõ tay (Họ và tên).
List<MyInfoField> myInfoFields(AppLocalizations l10n) => [
  (
    column: kMyInfoNameColumn,
    label: tr('Họ và tên', 'Full name'),
    store: MyInfoStore.ccProfile,
    options: const [],
  ),
  (
    column: 'city',
    label: tr('Thành phố', 'City'),
    store: MyInfoStore.mobileProfile,
    options: myInfoCityOptions(),
  ),
  (
    column: 'org_industry',
    label: tr('Ngành nghề', 'Industry'),
    store: MyInfoStore.mobileProfile,
    options: myInfoIndustryOptions(),
  ),
  (
    column: 'position',
    label: tr('Chức danh / cấp bậc', 'Title / level'),
    store: MyInfoStore.ccProfile,
    options: positionOptions(l10n),
  ),
  (
    column: 'company_size',
    label: tr('Quy mô công ty', 'Company size'),
    store: MyInfoStore.ccProfile,
    options: companySizeOptions(l10n),
  ),
  (
    column: 'total_work_experience',
    label: tr('Số năm đi làm', 'Years of work'),
    store: MyInfoStore.ccProfile,
    options: workExperienceOptions(l10n),
  ),
];

/// Nhãn hiện ra cho giá trị đang lưu.
///
/// Trả về null khi trường còn trống. Giá trị lạ (mã cũ đã bỏ khỏi danh sách,
/// hoặc chữ người dùng gõ tay bên web) được trả về NGUYÊN VĂN chứ không coi là
/// trống: người đó có khai, chỉ là app không biết dịch mã — nói "Chưa có" là
/// nói sai và còn xui họ khai đè lên.
String? myInfoLabelFor(MyInfoField field, String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final value = raw.trim();
  for (final o in field.options) {
    if (o.value == value) return o.label;
  }
  return value;
}

/// Số trường đã điền. Dùng cho dòng "n/6" ở màn Hồ sơ.
int myInfoFilledCount(
  List<MyInfoField> fields,
  String? Function(MyInfoField) read,
) {
  var n = 0;
  for (final f in fields) {
    final v = read(f);
    if (v != null && v.trim().isNotEmpty) n++;
  }
  return n;
}
