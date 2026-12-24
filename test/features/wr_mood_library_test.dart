// Thư viện Nội dung Cảm xúc — màn danh sách + màn đọc/nghe.
// Kiến trúc Dữ liệu Hai Lớp v1.6 §VIII, §8.1, §8.2, §8.3.
// Run: flutter test test/features/wr_mood_library_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_mood_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/models/checkin.dart';
import 'package:workreflection_mobile/core/models/wr_mood_content.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_mood_library_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_mood_reader_screen.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/fake_wr_mood_content_repository.dart';

Widget _wrap({
  required FakeWrMoodContentRepository moodContent,
  String initial = '/wr/mood-library',
  Mood? checkedInMood,
}) {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/wr/mood-library',
        builder: (_, s) => WrMoodLibraryScreen(
          initialMood: moodFromContentKey(s.uri.queryParameters['mood']),
          fromList: s.uri.queryParameters['from'] == 'list',
        ),
      ),
      GoRoute(
        path: '/wr/mood-content/:id',
        builder: (_, s) => WrMoodReaderScreen(
          contentId: s.pathParameters['id']!,
          fromLibrary: s.uri.queryParameters['from'] == 'library',
        ),
      ),
    ],
  );
  final repo = FakeWrRepository();
  if (checkedInMood != null) {
    repo.seedTodayCheckin(
      Checkin(
        id: 'c1',
        userId: 'u1',
        mood: checkedInMood,
        checkinDate: DateTime(2026, 7, 29),
        createdAt: DateTime(2026, 7, 29),
      ),
    );
  }

  return ProviderScope(
    overrides: [
      wrMoodContentRepositoryProvider.overrideWithValue(moodContent),
      wrRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      routerConfig: router,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('vi'),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

void main() {
  // -------------------------------------------------------------------------
  group('Màn Thư viện', () {
    testWidgets('danh sách sáu cảm xúc, đúng thứ tự lưới check-in', (
      tester,
    ) async {
      // Có check-in rồi thì vẫn mở danh sách, như mockup.
      await _pump(
        tester,
        _wrap(
          moodContent: FakeWrMoodContentRepository(),
          checkedInMood: Mood.tired,
        ),
      );
      final positions = [
        for (final l in [
          'Căng thẳng',
          'Mệt mỏi',
          'Mơ hồ',
          'Lệch nhịp',
          'Khá ổn',
          'Đang vui',
        ])
          tester.getTopLeft(find.text(l)).dy,
      ];
      expect(positions, [...positions]..sort());
      expect(
        find.text(
          'Có thể vai trò, kỳ vọng hoặc hướng đi của bạn chưa được nói rõ.',
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Thư viện cảm xúc')).dy,
        greaterThan(112),
      );
    });

    testWidgets('mở một cảm xúc: một bài đọc, một bài nghe, còn lại thu gọn', (
      tester,
    ) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(
            id: 'r1',
            mood: Mood.tired,
            sortOrder: 1,
            title: 'Đọc một',
          ),
          fakeMoodContent(
            id: 'r2',
            mood: Mood.tired,
            sortOrder: 2,
            title: 'Đọc hai',
          ),
          fakeMoodContent(
            id: 'a1',
            mood: Mood.tired,
            sortOrder: 3,
            type: MoodContentType.audio,
            title: 'Nghe một',
          ),
          fakeMoodContent(id: 'v', mood: Mood.happy, title: 'Của vui'),
        ]);
      await _pump(tester, _wrap(moodContent: repo));
      await tester.tap(find.byKey(const Key('wr_mood_library_tired')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_reflect_band_tired')), findsOneWidget);
      expect(find.byKey(const Key('wr_mood_reading_r1')), findsOneWidget);
      expect(find.byKey(const Key('wr_mood_row_a1')), findsOneWidget);
      expect(find.text('Đọc hai'), findsNothing);
      expect(find.text('Của vui'), findsNothing);

      await tester.tap(find.text('Xem thêm 1 bài nữa'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wr_mood_row_r2')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('wr_mood_library_other')),
      );
      await tester.tap(find.byKey(const Key('wr_mood_library_other')));
      await tester.pumpAndSettle();
      expect(find.text('Thư viện cảm xúc'), findsOneWidget);
    });

    testWidgets('mở thẳng một cảm xúc thì nút lùi về danh sách', (
      tester,
    ) async {
      await _pump(
        tester,
        _wrap(
          moodContent: FakeWrMoodContentRepository(),
          initial: '/wr/mood-library?mood=happy',
        ),
      );
      expect(find.byKey(const Key('wr_mood_library_none')), findsOneWidget);
      await tester.tap(find.byKey(const Key('wr_mood_library_back')));
      await tester.pumpAndSettle();
      expect(find.text('Thư viện cảm xúc'), findsOneWidget);
    });

    testWidgets('lỗi đọc cũng không làm vỡ màn', (tester) async {
      final repo = FakeWrMoodContentRepository()
        ..nextError = Exception('mất mạng');
      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-library?mood=tired'),
      );
      expect(find.byKey(const Key('wr_mood_library_none')), findsOneWidget);
      expect(find.byKey(const Key('wr_mood_library_capture')), findsOneWidget);
    });

    testWidgets('chạm bài mở đúng màn đọc; Xong thì quay về cảm xúc đó', (
      tester,
    ) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(id: 'abc', mood: Mood.tired, title: 'Nghỉ một nhịp'),
        ]);
      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-library?mood=tired'),
      );
      await tester.tap(find.byKey(const Key('wr_mood_reading_abc')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wr_mood_reader_title')), findsOneWidget);
      await tester.tap(find.byKey(const Key('wr_mood_reader_done')));
      await tester.pumpAndSettle();
      expect(find.byType(WrMoodReaderScreen), findsNothing);
      expect(find.byKey(const Key('wr_mood_reading_abc')), findsOneWidget);
    });
  });

  // -------------------------------------------------------------------------
  group('Màn đọc / nghe', () {
    testWidgets('BÀI ĐỌC hiện từng đoạn, không có khối trình phát', (
      tester,
    ) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(
            id: 'r1',
            mood: Mood.stressed,
            title: 'Khi áp lực đến từ việc muốn kiểm soát',
            body: 'Đoạn mở đầu.\n\nĐoạn thứ hai.\n\nĐoạn kết.',
          ),
        ]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/r1'),
      );

      expect(find.text('Đoạn mở đầu.'), findsOneWidget);
      expect(find.text('Đoạn thứ hai.'), findsOneWidget);
      expect(find.text('Đoạn kết.'), findsOneWidget);
      expect(find.byKey(const Key('wr_mood_audio_player')), findsNothing);
    });

    testWidgets('HEALING AUDIO có khối trình phát', (tester) async {
      // §8.1: type quyết định giao diện — audio có thêm khối trình phát.
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(
            id: 'a1',
            mood: Mood.stressed,
            type: MoodContentType.audio,
            kind: 'HEALING AUDIO',
            duration: '3 phút',
            body: 'Một bài hướng dẫn hít thở ngắn.',
          ),
        ]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/a1'),
      );

      expect(find.byKey(const Key('wr_mood_audio_player')), findsOneWidget);
      expect(find.text('3 phút'), findsOneWidget);
    });

    testWidgets('đoạn đầu là lời dẫn, đoạn cuối hỏi thì thành "Câu hỏi để '
        'mang theo"', (tester) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(
            id: 'q1',
            mood: Mood.stressed,
            body: 'Lời dẫn.\n\nThân bài.\n\nĐiều gì bạn muốn giữ lại?',
          ),
        ]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/q1'),
      );

      expect(
        tester.widget<Text>(find.byKey(const Key('wr_mood_reader_lead'))).data,
        'Lời dẫn.',
      );
      expect(find.text('Thân bài.'), findsOneWidget);
      expect(find.byKey(const Key('wr_mood_reader_ask')), findsOneWidget);
      expect(find.text('CÂU HỎI ĐỂ MANG THEO'), findsOneWidget);
      expect(find.text('Điều gì bạn muốn giữ lại?'), findsOneWidget);
    });

    testWidgets('bài hai đoạn thì không tách câu hỏi', (tester) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(
            id: 'q2',
            mood: Mood.stressed,
            body: 'Lời dẫn.\n\nBạn thấy sao?',
          ),
        ]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/q2'),
      );

      expect(find.byKey(const Key('wr_mood_reader_ask')), findsNothing);
      expect(find.text('Bạn thấy sao?'), findsOneWidget);
    });

    testWidgets('mở từ Home thì Xong thay bằng Thư viện của đúng cảm xúc bài', (
      tester,
    ) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(id: 'h1', mood: Mood.happy, title: 'Của vui'),
          fakeMoodContent(id: 'o1', mood: Mood.okay, title: 'Của ổn'),
        ]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/h1'),
      );
      await tester.tap(find.byKey(const Key('wr_mood_reader_done')));
      await tester.pumpAndSettle();

      expect(find.byType(WrMoodLibraryScreen), findsOneWidget);
      expect(find.byKey(const Key('wr_reflect_band_happy')), findsOneWidget);
      expect(find.text('Của vui'), findsOneWidget);
      expect(find.text('Của ổn'), findsNothing);
    });

    testWidgets('mở từ Home thì nút lùi cũng về Thư viện (mockup Sprint 2)', (
      tester,
    ) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(id: 'h1', mood: Mood.happy, title: 'Của vui'),
        ]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/h1'),
      );
      await tester.tap(find.byKey(const Key('wr_mood_reader_back')));
      await tester.pumpAndSettle();

      expect(find.byType(WrMoodLibraryScreen), findsOneWidget);
      expect(find.text('Của vui'), findsOneWidget);
    });

    testWidgets('tiêu đề serif 22 đậm 600; meta giữ chữ "phút đọc"', (
      tester,
    ) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([fakeMoodContent(id: 'r1', mood: Mood.okay)]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/r1'),
      );

      final title = tester.widget<Text>(
        find.byKey(const Key('wr_mood_reader_title')),
      );
      expect(title.style!.fontFamily, 'Lora');
      expect(title.style!.fontSize, 22);
      expect(title.style!.fontWeight, FontWeight.w600);
      expect(find.text('3 phút đọc'), findsOneWidget);
    });

    testWidgets('nội dung nháp báo rõ chưa thu âm/biên tập', (tester) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(id: 'd1', mood: Mood.okay, placeholder: true),
        ]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/d1'),
      );

      expect(find.byKey(const Key('wr_mood_draft_notice')), findsOneWidget);
    });

    testWidgets('màn đọc KHÔNG bao giờ hiện kịch bản lồng tiếng', (
      tester,
    ) async {
      // §XII.3: script chỉ dùng nội bộ cho đội sản xuất audio, không render ra
      // API trả về cho app. Ràng buộc thật nằm ở view `wr_mood_content_public`
      // (không có cột script) và ở model MoodContent (không có trường script).
      // Test này khoá lại ý định: nếu ai đó thêm trường script vào model và
      // đem hiển thị, mấy dòng dưới sẽ bắt được.
      final repo = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(
            id: 'a1',
            mood: Mood.stressed,
            type: MoodContentType.audio,
            kind: 'HEALING AUDIO',
            body: 'Mô tả ngắn hiển thị dưới khối trình phát.',
          ),
        ]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/a1'),
      );

      expect(find.textContaining('dừng'), findsNothing);
      expect(find.textContaining('Kịch bản'), findsNothing);
      expect(find.textContaining('kịch bản'), findsNothing);
    });

    testWidgets('id không tồn tại thì báo lỗi nhẹ, không văng', (tester) async {
      final repo = FakeWrMoodContentRepository()
        ..seedContent([fakeMoodContent(id: 'có-thật', mood: Mood.okay)]);

      await _pump(
        tester,
        _wrap(moodContent: repo, initial: '/wr/mood-content/không-có'),
      );

      expect(find.textContaining('Không mở được'), findsOneWidget);
    });
  });
}
