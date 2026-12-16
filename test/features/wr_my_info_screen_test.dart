// Màn "Thông tin của bạn": bản mẫu v568, `openInfo()`.
//
// Run: flutter test test/features/wr_my_info_screen_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/models/mobile_profile.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/widgets/wr_chip.dart';
import 'package:workreflection_mobile/features/profile/presentation/my_info_screen.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_repository.dart';

MobileProfile _profile({
  String? city,
  String? orgIndustry,
  String? orgCompanyType,
  String? roleText,
}) => MobileProfile(
  userId: 'u1',
  displayName: 'Thông',
  reminderEnabled: true,
  language: 'vi',
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
  city: city,
  orgIndustry: orgIndustry,
  orgCompanyType: orgCompanyType,
  roleText: roleText,
);

bool _selected(WidgetTester tester, String key) =>
    tester.widget<WrChip>(find.byKey(Key('my_info_option_$key'))).selected;

Widget _wrap(FakeWrRepository repo) {
  final router = GoRouter(
    initialLocation: '/profile/my-info',
    routes: [
      GoRoute(
        path: '/profile/my-info',
        builder: (_, __) => const MyInfoScreen(),
      ),
      GoRoute(
        path: '/wr/work-info',
        builder: (_, __) => const Scaffold(body: Text('THÔNG TIN CÔNG VIỆC')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [wrRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('vi'),
      routerConfig: router,
    ),
  );
}

void main() {
  // Màn này dài hơn khung 800px mặc định của flutter_test — bảy dòng cộng phần
  // mở đầu. Nới khung ra thay vì cuộn từng lần: mọi khẳng định ở đây nói về nội
  // dung, không nói về việc cuộn.
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.devicePixelRatio = 1.0;
    view.physicalSize = const Size(420, 2000);
  });

  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetDevicePixelRatio();
    view.resetPhysicalSize();
  });

  testWidgets('bày đủ bảy trường, gom theo ba nhóm', (tester) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    for (final column in [
      'total_work_experience',
      'city',
      'org_industry',
      'company_size',
      'org_company_type',
      'department',
      'position',
    ]) {
      expect(
        find.byKey(Key('my_info_row_$column')),
        findsOneWidget,
        reason: column,
      );
    }
    // Bố cục v568: một thẻ, không chia nhóm, có nút "Xong" ở cuối.
    expect(find.text('Về bạn'), findsNothing);
    expect(find.byKey(const Key('my_info_done')), findsOneWidget);
  });

  testWidgets('đã điền thì chip đúng NHÃN sáng lên, không hiện mã thô', (
    tester,
  ) async {
    final repo = FakeWrRepository()
      ..seedProfile(_profile(city: 'hcm'))
      ..seedCcProfile({'position': 'team_lead'});
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(_selected(tester, 'city_hcm'), isTrue);
    expect(_selected(tester, 'city_hanoi'), isFalse);
    expect(_selected(tester, 'position_team_lead'), isTrue);
    // Mã thô không được lọt ra màn hình.
    expect(find.text('hcm'), findsNothing);
    expect(find.text('team_lead'), findsNothing);
    // Năm trường còn lại không có chip nào sáng.
    final lit = tester
        .widgetList<WrChip>(find.byType(WrChip))
        .where((c) => c.selected);
    expect(lit.length, 2);
  });

  testWidgets('dòng đếm hợp số từ CẢ hai bảng', (tester) async {
    // Đây là chỗ dễ sai nhất: đếm mỗi một bảng thì con số luôn thiếu, mà vẫn
    // trông hợp lý nên không ai để ý.
    final repo = FakeWrRepository()
      ..seedProfile(_profile(city: 'hcm', orgIndustry: 'tech'))
      ..seedCcProfile({'position': 'manager'});
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('my_info_filled_count'))).data,
      startsWith('3/7'),
    );
  });

  testWidgets('mọi lựa chọn hiện sẵn dạng chip, không cần chạm mở', (
    tester,
  ) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('my_info_option_city_hcm')), findsOneWidget);
    expect(find.byKey(const Key('my_info_option_city_hanoi')), findsOneWidget);
    expect(
      find.byKey(const Key('my_info_option_org_industry_tech')),
      findsOneWidget,
    );
  });

  testWidgets('cùng mã "other" ở hai trường vẫn là hai chip riêng', (
    tester,
  ) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('my_info_option_city_other')), findsOneWidget);
    expect(
      find.byKey(const Key('my_info_option_org_industry_other')),
      findsOneWidget,
    );
  });

  testWidgets('giá trị lưu bằng nhãn thì chip tương ứng sáng, không nhân đôi', (
    tester,
  ) async {
    final repo = FakeWrRepository()
      ..seedProfile(_profile(orgIndustry: 'Công nghệ'));
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(_selected(tester, 'org_industry_tech'), isTrue);
    expect(find.text('Công nghệ'), findsOneWidget);
  });

  testWidgets('giá trị lạ từ web vẫn hiện nguyên văn, không bị coi là trống', (
    tester,
  ) async {
    final repo = FakeWrRepository()
      ..seedProfile(_profile())
      ..seedCcProfile({'position': 'Giám đốc vùng'});
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Giám đốc vùng'), findsOneWidget);
  });

  testWidgets(
    'trường của app ghi vào wr_mobile_profiles, chỉ gửi ĐÚNG một khoá',
    (tester) async {
      final repo = FakeWrRepository()..seedProfile(_profile());
      await tester.pumpWidget(_wrap(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('my_info_option_city_hanoi')));
      await tester.pumpAndSettle();

      expect(repo.saveMyInfoCalls, [
        {'city': 'hanoi'},
      ]);
      // Gửi kèm hai khoá kia là xoá trắng hai trường người dùng không đụng tới.
      expect(repo.saveMyInfoCalls.single.keys, ['city']);
      expect(repo.updateCcProfileCalls, isEmpty);
    },
  );

  testWidgets('trường dùng chung ghi vào cc_profiles, đúng tên cột của web', (
    tester,
  ) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('my_info_option_position_manager')));
    await tester.pumpAndSettle();

    expect(repo.updateCcProfileCalls, [
      {'position': 'manager'},
    ]);
    expect(repo.saveMyInfoCalls, isEmpty);
  });

  testWidgets('chọn xong thì chip mới sáng lên', (tester) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('my_info_option_city_hanoi')));
    await tester.pumpAndSettle();

    expect(_selected(tester, 'city_hanoi'), isTrue);
    expect(_selected(tester, 'city_hcm'), isFalse);
  });

  testWidgets('dòng Thông tin công việc dẫn sang màn riêng', (tester) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có, chạm để thêm'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('my_info_work_info_row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my_info_work_info_row')));
    await tester.pumpAndSettle();
    expect(find.text('THÔNG TIN CÔNG VIỆC'), findsOneWidget);
  });

  testWidgets('đã có mô tả vai trò thì dòng đó đổi lời', (tester) async {
    final repo = FakeWrRepository()
      ..seedProfile(_profile(roleText: 'phụ trách mảng B2C'));
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Đã có, chạm để xem hoặc sửa'), findsOneWidget);
  });
}
