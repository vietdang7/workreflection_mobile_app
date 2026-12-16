// Đọc JD ngay trên máy (spec 13/12, tầng 2): chọn tệp, tách chữ, dò cờ, lưu cờ
// trên máy. Không gửi tệp lên máy chủ.
// Run: flutter test test/features/wr_jd_local_read_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_jd_text.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_jd_reader.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/jd_local_reading.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_context_doc_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../support/ai_consent.dart';
import '../support/fake_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

class _FakeExtractor implements WrJdTextExtractor {
  _FakeExtractor(this.text);
  final String text;
  final calls = <String>[];
  @override
  Future<String> extract(List<int> bytes, String ext) async {
    calls.add(ext);
    return text;
  }
}

const _longJd =
    'Trách nhiệm chính: lập kế hoạch tuyển dụng. Liên hệ hr@abc.vn, '
    '0912345678. Được đào tạo và kèm cặp khi mới vào. ';

Widget _wrap({
  required _FakeExtractor extractor,
  required FakeWrRepository wr,
  required FakeWrIntelligenceRepository intel,
}) {
  final router = GoRouter(
    initialLocation: '/screen',
    routes: [
      GoRoute(
        path: '/screen',
        builder: (_, __) => WrContextDocScreen(
          picker: () async => (name: 'jd.pdf', ext: 'pdf', bytes: <int>[1, 2]),
        ),
      ),
      GoRoute(path: '/wr/paywall', builder: (_, __) => const Scaffold()),
      GoRoute(path: '/wr/jd-builder', builder: (_, __) => const Scaffold()),
    ],
  );
  return ProviderScope(
    overrides: [
      wrIntelligenceRepositoryProvider.overrideWithValue(intel),
      wrRepositoryProvider.overrideWithValue(wr),
      currentUserIdProvider.overrideWithValue('u1'),
      wrJdTextExtractorProvider.overrideWithValue(extractor),
      grantedAiConsent(),
    ],
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      routerConfig: router,
    ),
  );
}

Future<void> _pick(WidgetTester tester) async {
  final btn = find.byKey(const Key('wr_jd_local_pick'));
  await tester.ensureVisible(btn);
  await tester.pumpAndSettle();
  await tester.tap(btn);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('đọc trên máy: hiện mảng JD có nhắc, không gửi gì lên máy chủ', (
    tester,
  ) async {
    final ex = _FakeExtractor(_longJd * 4);
    final wr = FakeWrRepository();
    final intel = FakeWrIntelligenceRepository()..seedEntitlement(null);
    await tester.pumpWidget(_wrap(extractor: ex, wr: wr, intel: intel));
    await tester.pumpAndSettle();

    await _pick(tester);

    expect(ex.calls, ['pdf']);
    expect(find.byKey(const Key('wr_jd_local_result')), findsOneWidget);
    expect(find.text('JD của bạn có nhắc tới'), findsOneWidget);
    expect(find.textContaining('Vai trò và phạm vi trách nhiệm'), findsOneWidget);
    expect(find.textContaining('Học hỏi từ trải nghiệm'), findsOneWidget);
    // Không hiện mã tiểu cấu phần.
    expect(find.textContaining(RegExp(r'\b[SCA][1-4]\b')), findsNothing);
    // Không tải tệp lên, không tạo dòng tài liệu, không gọi AI.
    expect(wr.uploadContextDocumentCalls, isEmpty);
    expect(intel.insertContextDocumentCalls, isEmpty);
    expect(intel.analyzeContextDocumentCalls, isEmpty);

    // Chỉ lưu cờ, không lưu chữ của JD.
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('wr_jd_local_reading_u1')!;
    expect(saved, isNot(contains('kế hoạch')));
    expect(saved, isNot(contains('hr@abc.vn')));
    expect(saved, contains('co_trong_jd'));
  });

  testWidgets('JD ngắn: báo chưa đủ để biết, không liệt kê mảng', (
    tester,
  ) async {
    final ex = _FakeExtractor('Trách nhiệm: báo cáo.');
    await tester.pumpWidget(
      _wrap(
        extractor: ex,
        wr: FakeWrRepository(),
        intel: FakeWrIntelligenceRepository()..seedEntitlement(null),
      ),
    );
    await tester.pumpAndSettle();
    await _pick(tester);

    expect(find.byKey(const Key('wr_jd_local_too_short')), findsOneWidget);
    expect(find.text('JD của bạn có nhắc tới'), findsNothing);
  });

  testWidgets('tệp không có chữ: báo lỗi, không lưu gì', (tester) async {
    final ex = _FakeExtractor('   ');
    await tester.pumpWidget(
      _wrap(
        extractor: ex,
        wr: FakeWrRepository(),
        intel: FakeWrIntelligenceRepository()..seedEntitlement(null),
      ),
    );
    await tester.pumpAndSettle();
    await _pick(tester);

    expect(find.byKey(const Key('wr_jd_local_error')), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('wr_jd_local_reading_u1'), isNull);
  });

  testWidgets('kết quả cũ hiện lại khi mở màn, bấm Gỡ thì xoá', (tester) async {
    final r = WrJdReading(
      fileName: 'cu.docx',
      readAt: DateTime(2026, 12, 1),
      flags: readJdFlags(_longJd * 4),
    );
    await const WrJdLocalStoreForTest().seed('u1', r);
    await tester.pumpWidget(
      _wrap(
        extractor: _FakeExtractor(''),
        wr: FakeWrRepository(),
        intel: FakeWrIntelligenceRepository()..seedEntitlement(null),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('cu.docx'), findsOneWidget);
    expect(r.flagOf(ScaDimension.c1), JdFlag.chuaDuDuLieu);

    final remove = find.byKey(const Key('wr_jd_local_remove'));
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_jd_local_result')), findsNothing);
  });

  test('provider trả null khi chưa đăng nhập', () async {
    final c = ProviderContainer(
      overrides: [currentUserIdProvider.overrideWithValue(null)],
    );
    addTearDown(c.dispose);
    expect(await c.read(wrJdLocalReadingProvider.future), isNull);
  });
}

class WrJdLocalStoreForTest {
  const WrJdLocalStoreForTest();
  Future<void> seed(String userId, WrJdReading r) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(wrJdLocalStoreProvider).save(userId, r);
  }
}
