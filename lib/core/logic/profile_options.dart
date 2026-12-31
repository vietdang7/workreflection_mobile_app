import '../../l10n/app_localizations.dart';

typedef ProfileOption = ({String value, String label});

List<ProfileOption> positionOptions(AppLocalizations l10n) => [
  (value: 'staff', label: l10n.profileEditPositionStaff),
  (value: 'specialist', label: l10n.profileEditPositionSpecialist),
  (value: 'team_lead', label: l10n.profileEditPositionTeamLead),
  (value: 'middle_manager', label: l10n.profileEditPositionMiddleManager),
  (value: 'senior_manager', label: l10n.profileEditPositionSeniorManager),
  (value: 'business_owner', label: l10n.profileEditPositionBusinessOwner),
];

List<ProfileOption> workExperienceOptions(AppLocalizations l10n) => [
  (value: 'less_1', label: l10n.profileEditExpLess1),
  (value: '1_3', label: l10n.profileEditExp1to3),
  (value: '4_7', label: l10n.profileEditExp4to7),
  (value: '8_15', label: l10n.profileEditExp8to15),
  (value: '15_plus', label: l10n.profileEditExp15Plus),
];

List<ProfileOption> companyTenureOptions(AppLocalizations l10n) => [
  (value: 'less_6m', label: l10n.profileEditTenureLess6m),
  (value: '6m_1y', label: l10n.profileEditTenure6mto1y),
  (value: '1_2', label: l10n.profileEditTenure1to2),
  (value: '2_5', label: l10n.profileEditTenure2to5),
  (value: '5_plus', label: l10n.profileEditTenure5Plus),
];

List<ProfileOption> companySizeOptions(AppLocalizations l10n) => [
  (value: '1_10', label: l10n.profileEditCompanySize1to10),
  (value: '11_50', label: l10n.profileEditCompanySize11to50),
  (value: '51_200', label: l10n.profileEditCompanySize51to200),
  (value: '201_1000', label: l10n.profileEditCompanySize201to1000),
  (value: '1000_plus', label: l10n.profileEditCompanySize1000Plus),
];

/// Nhãn dịch cho các mã cũ đã rời khỏi danh sách lựa chọn v588.
///
/// Trả null nếu [value] không thuộc bảng mã legacy của [column].
String? legacyProfileOptionLabel(
  String column,
  String value,
  AppLocalizations l10n,
) {
  return switch (column) {
    'position' => switch (value) {
      'manager' => l10n.profileEditPositionManager,
      'director' => l10n.profileEditPositionDirector,
      'c_level' => l10n.profileEditPositionCLevel,
      'intern' => l10n.profileEditPositionIntern,
      'freelancer' => l10n.profileEditPositionFreelancer,
      'other' => l10n.profileEditPositionOther,
      _ => null,
    },
    'company_size' => switch (value) {
      '201_500' => l10n.profileEditCompanySize201to500,
      '501_1000' => l10n.profileEditCompanySize501to1000,
      _ => null,
    },
    'total_work_experience' || 'work_experience' => switch (value) {
      '3_5' => l10n.profileEditExp3to5,
      '5_10' => l10n.profileEditExp5to10,
      '10_plus' => l10n.profileEditExp10Plus,
      _ => null,
    },
    _ => null,
  };
}

List<ProfileOption> departmentOptions(AppLocalizations l10n) => [
  (value: 'marketing', label: l10n.profileEditDeptMarketing),
  (value: 'accounting', label: l10n.profileEditDeptAccounting),
  (value: 'sales', label: l10n.profileEditDeptSales),
  (value: 'purchasing', label: l10n.profileEditDeptPurchasing),
  (value: 'hr', label: l10n.profileEditDeptHr),
  (value: 'it', label: l10n.profileEditDeptIt),
  (value: 'production', label: l10n.profileEditDeptProduction),
  (value: 'admin', label: l10n.profileEditDeptAdmin),
  (value: 'other', label: l10n.profileEditDeptOther),
];
