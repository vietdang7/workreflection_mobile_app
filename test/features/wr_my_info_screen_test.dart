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

MobileProfile _profile({String? city, String? orgIndustry}) => MobileProfile(
  userId: 'u1',
  displayName: 'Thông',
  reminderEnabled: true,
  language: 'vi',
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
  city: city,
  orgIndustry: orgIndustry,
);

bool _selected(WidgetTester tester, String key) =>
    tester.widget<WrChip>(find.byKey(Key('my_info_option_$key'))).selected;

Widget _wrap(FakeWrRepository repo, {bool startAtHome = false}) {
  final router = GoRouter(
    initialLocation: startAtHome ? '/' : '/profile/my-info',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/profile/my-info'),
            child: const Text('MỞ'),
          ),
        ),
      ),
      GoRoute(
        path: '/profile/my-info',
        builder: (_, __) => const MyInfoScreen(),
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
  // Màn này dài hơn khung 800px mặc định của flutter_test — sáu dòng cộng phần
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

  testWidgets('đúng sáu trường, có câu cam kết, không gộp bối cảnh công việc', (
    tester,
  ) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    for (final column in [
      'full_name',
      'city',
      'org_industry',
      'position',
      'company_size',
      'total_work_experience',
    ]) {
      expect(
        find.byKey(Key('my_info_row_$column')),
        findsOneWidget,
        reason: column,
      );
    }
    for (final column in ['org_company_type', 'department']) {
      expect(find.byKey(Key('my_info_row_$column')), findsNothing);
    }
    expect(find.byKey(const Key('my_info_pledge')), findsOneWidget);
    expect(find.byKey(const Key('my_info_work_info_row')), findsNothing);
    expect(find.byKey(const Key('my_info_done')), findsOneWidget);
  });

  testWidgets('sửa tên rồi bấm Xong: ghi đúng một lần', (tester) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo, startAtHome: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MỞ'));
    await tester.pumpAndSettle();

    final field = find.byKey(const Key('my_info_name_field'));
    expect(tester.widget<TextField>(field).controller!.text, 'Thông');
    await tester.enterText(field, 'Minh Thông');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repo.updateCcProfileCalls, [
      {'full_name': 'Minh Thông'},
    ]);

    await tester.ensureVisible(find.byKey(const Key('my_info_done')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my_info_done')));
    await tester.pumpAndSettle();
    expect(find.text('MỞ'), findsOneWidget);
    expect(repo.updateCcProfileCalls, hasLength(1));
  });

  testWidgets('đang gõ tên mà đóng tấm luôn thì tên vẫn được ghi', (
    tester,
  ) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo, startAtHome: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MỞ'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('my_info_name_field')),
      'Minh Thông',
    );
    await tester.ensureVisible(find.byKey(const Key('my_info_done')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my_info_done')));
    await tester.pumpAndSettle();

    expect(find.text('MỞ'), findsOneWidget);
    expect(repo.updateCcProfileCalls, [
      {'full_name': 'Minh Thông'},
    ]);
  });

  testWidgets('xoá trắng ô tên thì giữ tên cũ', (tester) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('my_info_name_field')), '  ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repo.updateCcProfileCalls, isEmpty);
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
      ..seedProfile(_profile(orgIndustry: 'Công nghệ thông tin'));
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(_selected(tester, 'org_industry_tech'), isTrue);
    expect(find.text('Công nghệ thông tin'), findsOneWidget);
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

  testWidgets('mã legacy hiển thị bằng chip nhãn dịch, không hiện mã thô', (
    tester,
  ) async {
    final repo = FakeWrRepository()
      ..seedProfile(_profile())
      ..seedCcProfile({
        'position': 'manager',
        'company_size': '201_500',
        'total_work_experience': '5_10',
      });
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Quản lý'), findsOneWidget);
    expect(find.text('201–500 người'), findsOneWidget);
    expect(find.text('5–10 năm'), findsOneWidget);
    expect(find.text('manager'), findsNothing);
    expect(find.text('201_500'), findsNothing);
    expect(find.text('5_10'), findsNothing);
  });

  testWidgets('trường dùng chung ghi vào cc_profiles, đúng tên cột của web', (
    tester,
  ) async {
    final repo = FakeWrRepository()..seedProfile(_profile());
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('my_info_option_position_middle_manager')),
    );
    await tester.pumpAndSettle();

    expect(repo.updateCcProfileCalls, [
      {'position': 'middle_manager'},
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
}
