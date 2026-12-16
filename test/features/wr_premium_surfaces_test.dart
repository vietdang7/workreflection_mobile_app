// Widget tests — ba bề mặt Premium bổ sung theo Hai Lớp v1.2 §III/§IV:
//   • Pattern Nâng cao      → Hành trình
//   • Growth Journey        → Phát triển
//   • Context Document      → /wr/context-docs
// Run: flutter test test/features/wr_premium_surfaces_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/l10n/wr_tr.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/models/wr_jd_flag.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_context_doc_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_journey_narrative_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../support/ai_consent.dart';
import '../support/fake_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

WrEntitlementRecord _premium() => WrEntitlementRecord(
  userId: 'u1',
  plan: WrPlan.premium,
  validUntil: DateTime.now().add(const Duration(days: 30)),
);

Widget _wrap(
  Widget screen, {
  required FakeWrIntelligenceRepository intel,
  FakeWrContentRepository? content,
  FakeWrRepository? wr,
}) {
  final router = GoRouter(
    initialLocation: '/screen',
    routes: [
      GoRoute(path: '/screen', builder: (_, __) => screen),
      GoRoute(
        path: '/wr/paywall',
        builder: (_, __) => const Scaffold(body: Text('PAYWALL')),
      ),
      GoRoute(path: '/wr/discover', builder: (_, __) => const Scaffold()),
    ],
  );
  return ProviderScope(
    overrides: [
      wrIntelligenceRepositoryProvider.overrideWithValue(intel),
      wrContentRepositoryProvider.overrideWithValue(
        content ?? FakeWrContentRepository(),
      ),
      wrRepositoryProvider.overrideWithValue(wr ?? FakeWrRepository()),
      currentUserIdProvider.overrideWithValue('u1'),
      grantedAiConsent(),
    ],
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      routerConfig: router,
    ),
  );
}

Future<bool> _seenWhileScrolling(WidgetTester tester, Finder finder) async {
  final scrollable = find.byType(Scrollable).first;
  await tester.drag(scrollable, const Offset(0, 4000));
  await tester.pumpAndSettle();
  for (var i = 0; i < 20; i++) {
    if (finder.evaluate().isNotEmpty) return true;
    await tester.drag(scrollable, const Offset(0, -260));
    await tester.pumpAndSettle();
  }
  return finder.evaluate().isNotEmpty;
}

void main() {
  group('Pattern Nâng cao (màn Diễn biến theo thời gian)', () {
    testWidgets('Free: khối bị khoá kèm nút nâng cấp', (tester) async {
      final intel = FakeWrIntelligenceRepository()..seedEntitlement(null);
      await tester.pumpWidget(
        _wrap(const WrJourneyNarrativeScreen(), intel: intel),
      );
      await tester.pumpAndSettle();

      expect(
        await _seenWhileScrolling(tester, find.text('NHÌN LẠI DÒNG THỜI GIAN')),
        isTrue,
      );
      expect(
        await _seenWhileScrolling(
          tester,
          find.text('Mở phần nhìn lại dòng thời gian'),
        ),
        isTrue,
      );
    });

    testWidgets('Paid: hiện nội dung tường thuật', (tester) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..seedPatternNarratives([
          PatternNarrative(
            userId: 'u1',
            narrative: 'Ba tháng qua bạn ít né tránh đối thoại hơn trước.',
            periodStart: DateTime(2026, 5, 1),
            periodEnd: DateTime(2026, 7, 1),
          ),
        ]);
      await tester.pumpWidget(
        _wrap(const WrJourneyNarrativeScreen(), intel: intel),
      );
      await tester.pumpAndSettle();

      expect(
        await _seenWhileScrolling(
          tester,
          find.text('Ba tháng qua bạn ít né tránh đối thoại hơn trước.'),
        ),
        isTrue,
      );
      expect(
        await _seenWhileScrolling(
          tester,
          find.text('Mở phần nhìn lại dòng thời gian'),
        ),
        isFalse,
      );
    });

    // -----------------------------------------------------------------------
    // Nguồn ghi của bảng — lỗi khách báo 2026-08-24
    //
    // `wr_pattern_narratives` chỉ được ghi bởi Edge Function `wr-narrative`, và
    // trước bản này không có gì trong app gọi hàm đó. Bảng rỗng vĩnh viễn, nên
    // khách Premium với 21 mảnh ký ức vẫn đọc "Chưa đủ dữ liệu để kể lại diễn
    // biến". Ba test dưới đây khoá lại cả ba mặt của đường dây ấy.
    // -----------------------------------------------------------------------

    testWidgets('Paid: mở màn là xin máy chủ kể lại', (tester) async {
      final intel = FakeWrIntelligenceRepository()..seedEntitlement(_premium());
      await tester.pumpWidget(
        _wrap(const WrJourneyNarrativeScreen(), intel: intel),
      );
      await tester.pumpAndSettle();

      expect(
        intel.refreshNarrativeCalls,
        1,
        reason:
            'không ai gọi `wr-narrative` thì bảng không bao giờ có dòng nào',
      );
    });

    testWidgets('Free: KHÔNG gọi máy chủ', (tester) async {
      // Nội dung này Premium mới đọc được, và mỗi lượt gọi là tiền trả cho
      // model. Gọi hộ người không được đọc là đốt tiền cho một màn khoá.
      final intel = FakeWrIntelligenceRepository()..seedEntitlement(null);
      await tester.pumpWidget(
        _wrap(const WrJourneyNarrativeScreen(), intel: intel),
      );
      await tester.pumpAndSettle();

      expect(intel.refreshNarrativeCalls, 0);
    });

    testWidgets('Paid: máy chủ kể xong thì màn tự thay chữ', (tester) async {
      // Đường dây đầy đủ: gọi hàm → hàm ghi vào bảng → provider đọc lại → màn
      // hình đổi. Đứt ở bất kỳ mắt nào là quay về đúng lỗi cũ, nên test đi hết
      // cả bốn mắt thay vì chỉ khẳng định hàm được gọi.
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..nextNarrativeRefresh = const WrNarrativeRefresh(
          status: WrNarrativeStatus.generated,
        )
        ..narrativeToGenerate = PatternNarrative(
          userId: 'u1',
          narrative: 'Gần đây bạn ít quay lại chuyện họp hành hơn trước.',
          periodStart: DateTime(2026, 8, 1),
          periodEnd: DateTime(2026, 8, 24),
        );

      await tester.pumpWidget(
        _wrap(const WrJourneyNarrativeScreen(), intel: intel),
      );
      await tester.pumpAndSettle();

      expect(
        await _seenWhileScrolling(
          tester,
          find.text('Gần đây bạn ít quay lại chuyện họp hành hơn trước.'),
        ),
        isTrue,
      );
    });

    testWidgets('Paid nhưng chưa đủ: nói còn thiếu bao nhiêu lần', (
      tester,
    ) async {
      // Câu cũ ("Ghi thêm vài lần nữa") giống hệt nhau ở lần nhìn lại thứ hai
      // và thứ ba mươi — nó không đếm ngược được, nên không ai biết mình đang ở
      // đâu trên đường tới đó.
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..nextNarrativeRefresh = const WrNarrativeRefresh(
          status: WrNarrativeStatus.notEnoughData,
          needed: 2,
        );

      await tester.pumpWidget(
        _wrap(const WrJourneyNarrativeScreen(), intel: intel),
      );
      await tester.pumpAndSettle();

      // "có chọn tình huống" là phần bắt buộc của câu: hàm chỉ đếm Episode có
      // `situation_code`, còn thẻ Career Health đếm mọi Episode. Thiếu mấy chữ
      // này là hai màn nói hai con số cho cùng một chữ "lần nhìn lại".
      expect(
        await _seenWhileScrolling(
          tester,
          find.textContaining('Còn 2 lần nhìn lại có chọn tình huống nữa'),
        ),
        isTrue,
      );
    });

    testWidgets('Paid nhưng chưa có dữ liệu: hiện thông điệp mời quay lại', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()..seedEntitlement(_premium());
      await tester.pumpWidget(
        _wrap(const WrJourneyNarrativeScreen(), intel: intel),
      );
      await tester.pumpAndSettle();

      expect(
        await _seenWhileScrolling(
          tester,
          find.textContaining('Chưa đủ dữ liệu để kể lại diễn biến'),
        ),
        isTrue,
      );
    });
  });

  group('Context Document (JD/CV)', () {
    // Từ 2026-08-04 màn này KHÔNG còn là kho lưu file: `wr-doc-analyze` đọc
    // tài liệu bằng AI, và nội dung đọc được chảy sang trợ lý trò chuyện, gợi ý
    // chủ đề và đối chiếu kỹ năng.

    WrContextDocument docFixture({
      String id = 'doc-1',
      String docType = 'jd',
      DocAnalysisStatus status = DocAnalysisStatus.pending,
      WrDocAnalysis? analysis,
    }) => WrContextDocument(
      id: id,
      userId: 'u1',
      docType: docType,
      filePath: 'u1/$docType-1.pdf',
      uploadedAt: DateTime(2026, 8, 1),
      analysisStatus: status,
      analysis: analysis,
      extractedText: analysis == null ? null : 'Chữ đọc được.',
    );

    // Spec 13/12, khách chốt 16/12: AI hệ thống đọc JD cho cả bản miễn phí.
    testWidgets('Free: trống, gửi được JD cho AI đọc, trợ lý trò chuyện bị khoá', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()..seedEntitlement(null);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();

      expect(find.text('Tải lên JD hoặc CV của bạn'), findsOneWidget);
      final btn = tester.widget<ElevatedButton>(
        find.byKey(const Key('wr_context_doc_upload')),
      );
      expect(btn.onPressed, isNotNull);
      expect(find.byKey(const Key('wr_context_doc_note')), findsOneWidget);
      expect(find.byKey(const Key('wr_jd_company_field')), findsOneWidget);
      expect(find.text('TRỢ LÝ ĐỌC TÀI LIỆU'), findsOneWidget);
      expect(find.byKey(const Key('wr_context_doc_lock')), findsOneWidget);
    });

    testWidgets('Free đã đủ 1 tài liệu: nút gửi bị khoá và nêu lý do', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(null)
        ..seedContextDocuments([docFixture()]);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();

      expect(find.text('Mô tả công việc (JD)'), findsOneWidget);
      expect(
        find.byKey(const Key('wr_context_doc_delete_doc-1')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wr_context_doc_limit')), findsOneWidget);
      final btn = tester.widget<ElevatedButton>(
        find.byKey(const Key('wr_context_doc_upload')),
      );
      expect(btn.onPressed, isNull);
    });

    testWidgets('Free: bấm đọc thì gọi máy chủ, gửi kèm tên công ty để xoá', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(null)
        ..seedContextDocuments([docFixture()]);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('wr_jd_company_field')),
        'Công ty ABC',
      );
      expect(find.text('Đọc tài liệu (Premium)'), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('wr_context_doc_analyze_doc-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_context_doc_analyze_doc-1')));
      await tester.pumpAndSettle();
      expect(intel.analyzeContextDocumentCalls, ['doc-1']);
      expect(intel.analyzeCompanyNames, ['Công ty ABC']);
      expect(find.text('Đã đọc'), findsOneWidget);
    });

    testWidgets('JD đã đọc có cờ: hiện mảng JD nói rõ và chưa nói, không hiện mã', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(null)
        ..seedContextDocuments([
          docFixture(
            status: DocAnalysisStatus.ready,
            analysis: const WrDocAnalysis(
              dimFlags: {
                ScaDimension.s1: JdFlag.coTrongJd,
                ScaDimension.a4: JdFlag.khongCoTrongJd,
              },
            ),
          ),
        ]);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_jd_flags')), findsOneWidget);
      expect(find.text('JD của bạn có nói rõ'), findsOneWidget);
      expect(find.text('• Vai trò và phạm vi trách nhiệm'), findsOneWidget);
      expect(find.text('JD của bạn chưa nói tới'), findsOneWidget);
      expect(find.text('• Phát triển nghề nghiệp'), findsOneWidget);
      expect(find.textContaining('S1'), findsNothing);
    });

    testWidgets('Premium: bấm đọc thì gọi máy chủ và đổi sang Đã đọc', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..seedContextDocuments([docFixture()]);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();

      expect(find.text('Chưa đọc'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('wr_context_doc_analyze_doc-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_context_doc_analyze_doc-1')));
      await tester.pumpAndSettle();

      expect(intel.analyzeContextDocumentCalls, ['doc-1']);
      expect(find.text('Đã đọc'), findsOneWidget);
      // Người dùng phải KIỂM được máy đã hiểu gì: OCR đọc nhầm một dòng thì mọi
      // gợi ý phía sau lệch theo.
      expect(find.text('Chuyên viên nhân sự'), findsOneWidget);
      expect(find.textContaining('Tuyển dụng nhân sự mới'), findsOneWidget);
    });

    testWidgets('tài liệu đã đọc hiện bản phân tích, kèm lối đọc lại', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..seedContextDocuments([
          docFixture(
            status: DocAnalysisStatus.ready,
            analysis: const WrDocAnalysis(
              title: 'Trưởng nhóm kinh doanh',
              summary: 'Dẫn dắt nhóm bán hàng khu vực phía Nam.',
              requirements: ['3 năm kinh nghiệm quản lý'],
            ),
          ),
        ]);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();

      expect(find.text('Trưởng nhóm kinh doanh'), findsOneWidget);
      expect(find.textContaining('3 năm kinh nghiệm quản lý'), findsOneWidget);
      expect(
        find.byKey(const Key('wr_context_doc_reanalyze_doc-1')),
        findsOneWidget,
      );
    });

    // Máy thật 16/10: bản đọc viết lúc app tiếng Việt, bật tiếng Anh vẫn hiện
    // nguyên khối tiếng Việt mà không ai nói vì sao.
    testWidgets('bản đọc tiếng Việt khi đang bật tiếng Anh thì nhắc đọc lại', (
      tester,
    ) async {
      wrSetLocale('en');
      addTearDown(() => wrSetLocale('vi'));
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..seedContextDocuments([
          docFixture(
            status: DocAnalysisStatus.ready,
            analysis: const WrDocAnalysis(
              title: 'Trưởng nhóm kinh doanh',
              summary: 'Dẫn dắt nhóm bán hàng khu vực phía Nam.',
            ),
          ),
        ]);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('wr_context_doc_lang_note_doc-1')),
        findsOneWidget,
      );
    });

    testWidgets('bản đọc đã là tiếng Anh thì không nhắc', (tester) async {
      wrSetLocale('en');
      addTearDown(() => wrSetLocale('vi'));
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..seedContextDocuments([
          docFixture(
            status: DocAnalysisStatus.ready,
            analysis: const WrDocAnalysis(
              title: 'Sales team lead',
              summary: 'Leads the regional sales team in the South.',
            ),
          ),
        ]);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('wr_context_doc_lang_note_doc-1')),
        findsNothing,
      );
    });

    testWidgets('máy chủ từ chối thì hiện đúng câu máy chủ soạn', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..seedContextDocuments([docFixture()]);
      intel.nextAnalysisError = const WrDocAnalysisException(
        'Mình chưa đọc được chữ trong tài liệu này. Bạn thử chụp rõ hơn nhé.',
      );

      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('wr_context_doc_analyze_doc-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_context_doc_analyze_doc-1')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Mình chưa đọc được chữ trong tài liệu này. Bạn thử chụp rõ hơn nhé.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('tải lên xong là đọc luôn, không bắt bấm thêm nút nữa', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()..seedEntitlement(_premium());
      final wr = FakeWrRepository();

      await tester.pumpWidget(
        _wrap(
          WrContextDocScreen(
            picker: () async =>
                (name: 'jd.pdf', ext: 'pdf', bytes: <int>[1, 2, 3]),
          ),
          intel: intel,
          wr: wr,
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Chọn tệp để AI đọc'));
      await tester.tap(find.text('Chọn tệp để AI đọc'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mô tả công việc (JD)'));
      await tester.pumpAndSettle();

      expect(wr.uploadContextDocumentCalls.single.ext, 'pdf');
      expect(intel.insertContextDocumentCalls, hasLength(1));
      expect(intel.analyzeContextDocumentCalls, hasLength(1));
      expect(find.text('Đã đọc'), findsOneWidget);
    });

    testWidgets('xoá tài liệu thì bản đọc được cũng đi theo', (tester) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(_premium())
        ..seedContextDocuments([docFixture(status: DocAnalysisStatus.ready)]);
      await tester.pumpWidget(_wrap(const WrContextDocScreen(), intel: intel));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('wr_context_doc_delete_doc-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_context_doc_delete_doc-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_context_doc_delete_confirm')));
      await tester.pumpAndSettle();

      expect(find.text('Chưa có tài liệu nào.'), findsOneWidget);
    });
  });
}
