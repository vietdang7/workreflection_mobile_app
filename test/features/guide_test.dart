// Màn "Hướng dẫn sử dụng" trong Hồ sơ — yêu cầu §4 họp 26_1.
//
// Ba thứ được khoá ở đây:
//   1. Bộ chữ không được gõ tay các ngưỡng — nó phải đọc từ hằng số app đang
//      chạy, nếu không hướng dẫn sẽ nói khác phần mềm ngay lần đổi ngưỡng đầu.
//   2. Màn dựng theo bản mẫu v568: ba ô cam kết, mục gập mở (mục đầu mở
//      sẵn), câu hỏi thường gặp gập mở từng câu, nút "Ghi nhận đầu tiên".
//   3. Không in câu về tính năng app chưa làm thật.
//
// Run: flutter test test/features/guide_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/logic/wr_career_health.dart';
import 'package:workreflection_mobile/core/logic/wr_practice_theme_grant.dart';
import 'package:workreflection_mobile/core/logic/wr_repeated_situations.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/logic/wr_skill_formation.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';
import 'package:workreflection_mobile/core/logic/wr_user_guide.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/profile/presentation/guide_screen.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

Widget _wrap({String initial = '/profile/guide'}) {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: '/profile/guide', builder: (_, __) => const GuideScreen()),
      GoRoute(
        path: '/wr/ask',
        builder: (_, __) => const Scaffold(body: Text('CHATBOT')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const Scaffold(body: Text('HOME')),
      ),
    ],
  );

  return ProviderScope(
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('vi'),
      routerConfig: router,
    ),
  );
}

/// Gom toàn bộ chữ của một mục lại để soát nội dung mà không phải bới cây khối.
String _flatten(WrGuideSection s) {
  final buf = StringBuffer('${s.title} ${s.summary} ');
  for (final b in s.blocks) {
    switch (b) {
      case WrGuideHeading(:final text):
        buf.write('$text ');
      case WrGuideText(:final text):
        buf.write('$text ');
      case WrGuideNote(:final text):
        buf.write('$text ');
      case WrGuideChecks(:final items, :final footnote):
        for (final i in items) {
          buf.write('$i ');
        }
        if (footnote != null) buf.write('$footnote ');
      case WrGuideBullets(:final items):
        for (final i in items) {
          buf.write('${i.label} ${i.text} ');
        }
      case WrGuideSteps(:final items):
        for (final i in items) {
          buf.write('${i.title} ${i.text} ');
        }
      case WrGuideQa(:final items):
        for (final i in items) {
          buf.write('${i.question} ${i.answer} ');
        }
    }
  }
  return buf.toString();
}

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.devicePixelRatio = 1.0;
    // Màn cao bất thường: mười một mục cộng thẻ trợ lý vượt xa một màn điện
    // thoại, mà `ListView` chỉ dựng phần nằm trong khung nhìn. Khung nhìn thấp
    // thì `find.byKey` trượt vì widget CHƯA TỪNG được dựng — đọc ra như "không
    // có mục đó", trong khi lỗi thật chỉ là chưa cuộn tới.
    view.physicalSize = const Size(420, 9000);
  });

  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  // -------------------------------------------------------------------------
  // Bộ chữ
  // -------------------------------------------------------------------------

  group('bộ chữ hướng dẫn', () {
    test('mã mục là duy nhất — Key widget và mỏ neo test dựa vào nó', () {
      final ids = wrGuideSections().map((s) => s.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    // Bản v4 cho mỗi mục một biểu tượng riêng. Dùng lại một glyph cho hai mục
    // là mất đúng thứ biểu tượng dùng để làm: phân biệt mục này với mục kia
    // khi lướt qua danh sách đã gập.
    test('mỗi mục một biểu tượng, không trùng nhau', () {
      final icons = wrGuideSections().map((s) => s.icon).toList();
      expect(icons.toSet().length, icons.length);
    });

    test('mọi mục đều có tóm tắt và ít nhất một khối', () {
      for (final s in wrGuideSections()) {
        expect(s.title.trim(), isNotEmpty, reason: s.id);
        expect(s.summary.trim(), isNotEmpty, reason: s.id);
        expect(s.blocks, isNotEmpty, reason: s.id);
      }
    });

    test('đúng một mục mở sẵn — mở hết thì bằng với không gập', () {
      expect(wrGuideSections().where((s) => s.openByDefault).length, 1);
      expect(wrGuideSections().first.openByDefault, isTrue);
    });

    // Đây là test đáng giá nhất của nhóm: nó bắt đúng lỗi "tài liệu nói một
    // đằng, app chạy một nẻo". Đổi ngưỡng ở file logic mà chữ không đổi theo
    // thì test này đỏ.
    test('ngưỡng trong chữ đọc từ hằng số của app', () {
      final byId = {for (final s in wrGuideSections()) s.id: _flatten(s)};

      expect(byId['understand'], contains('$kRepeatedSituationsMinCount lần'));
      expect(byId['understand'], contains('$kRepeatedSituationsTop dòng'));
      expect(byId['understand'], contains('$kCareerHealthThreshold lần'));
      expect(byId['growth'], contains('$kReflectionsPerPracticeTheme lần'));
      expect(byId['growth'], contains('$kSkillThreshold lần'));
      expect(
        byId['understand'],
        contains('(${kSelfCheckQuestions.length} câu)'),
      );
    });

    // Bốn cụm của bản v4, đúng thứ tự. Mục nào rơi sai cụm là nhãn in ra hai
    // lần trên màn — chính thứ test dưới đây bắt.
    test('các mục cùng cụm nằm liền nhau', () {
      final seen = <String>[];
      String? previous;
      for (final s in wrGuideSections()) {
        if (s.group != previous) {
          expect(
            seen,
            isNot(contains(s.group)),
            reason: 'cụm "${s.group}" bị ngắt quãng ở mục ${s.id}',
          );
          seen.add(s.group);
          previous = s.group;
        }
      }
      expect(seen.length, 4);
    });
  });

  // -------------------------------------------------------------------------
  // Màn hình (bản mẫu v568, openGuide)
  // -------------------------------------------------------------------------

  group('màn Hướng dẫn sử dụng', () {
    const sectionIds = [
      'helps',
      'start',
      'tabs',
      'rhythm',
      'companion',
      'stance',
      'premium',
      'privacy',
      'faq',
    ];

    testWidgets('mở ra là thấy tiêu đề, ba ô cam kết và mọi mục', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      expect(find.text('Hướng dẫn sử dụng'), findsOneWidget);
      expect(find.text('Chào bạn đến với WorkReflection'), findsOneWidget);
      for (final vow in ['Không chấm điểm', 'Theo nhịp của bạn', 'Riêng tư']) {
        expect(find.text(vow), findsOneWidget, reason: vow);
      }
      for (final id in sectionIds) {
        expect(
          find.byKey(Key('guide_section_$id')),
          findsOneWidget,
          reason: id,
        );
      }
    });

    testWidgets('mục đầu và khối câu hỏi mở sẵn, các mục khác gập', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      expect(find.text('Ba việc app không làm'), findsOneWidget);
      expect(find.byKey(const Key('guide_q_0')), findsOneWidget);
      // "Bắt đầu" đang gập: chưa thấy thân mục.
      expect(find.textContaining('Bối cảnh công việc.'), findsNothing);
    });

    testWidgets('chạm tiêu đề mục thì mở, chạm nữa thì gập', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      final header = find.descendant(
        of: find.byKey(const Key('guide_section_start')),
        matching: find.text('Bắt đầu'),
      );
      await t.tap(header);
      await t.pumpAndSettle();
      expect(find.textContaining('Bối cảnh công việc.'), findsOneWidget);

      await t.tap(header);
      await t.pumpAndSettle();
      expect(find.textContaining('Bối cảnh công việc.'), findsNothing);
    });

    testWidgets('mở được nhiều mục cùng lúc', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      await t.tap(find.text('Nhịp dùng'));
      await t.pumpAndSettle();

      // Mục đầu vẫn mở, mục vừa chạm cũng mở.
      expect(find.text('Ba việc app không làm'), findsOneWidget);
      expect(find.textContaining('Vài lần một tuần.'), findsOneWidget);
    });

    testWidgets('từng câu hỏi gập mở riêng', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      const answer =
          'Không. App không tính chuỗi ngày liên tục và không có điểm để mất.';
      expect(find.text(answer), findsNothing);

      await t.tap(find.text('Bỏ mấy tuần không ghi thì có mất gì không?'));
      await t.pumpAndSettle();
      expect(find.text(answer), findsOneWidget);

      await t.tap(find.text('Bỏ mấy tuần không ghi thì có mất gì không?'));
      await t.pumpAndSettle();
      expect(find.text(answer), findsNothing);
    });

    // Ngưỡng in trên màn phải đọc từ hằng số app.
    testWidgets('ngưỡng tâm thế đọc từ hằng số', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      expect(
        find.text(
          'Hiện ra sau $kWrStanceMinPractices lần thực hành trên '
          '$kWrStanceMinThemes chủ đề',
        ),
        findsOneWidget,
      );
    });

    // Không đưa lên màn những điều app chưa làm thật.
    testWidgets('không có câu về tính năng app chưa làm', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      await t.tap(find.text('Bắt đầu'));
      await t.tap(find.text('Người đồng hành'));
      await t.pumpAndSettle();

      expect(find.textContaining('Apple'), findsNothing);
      expect(find.textContaining('Trải nghiệm trước'), findsNothing);
      expect(find.textContaining('Tự chọn từng ghi nhận'), findsNothing);
    });

    testWidgets('nút Ghi nhận đầu tiên về /home', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('guide_first_entry_cta')));
      await t.pumpAndSettle();

      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('còn dòng nhỏ Xem video hướng dẫn', (t) async {
      await t.pumpWidget(_wrap());
      await t.pumpAndSettle();

      expect(find.byKey(const Key('guide_replay_video')), findsOneWidget);
      expect(find.text('Xem video hướng dẫn'), findsOneWidget);
    });
  });
}
