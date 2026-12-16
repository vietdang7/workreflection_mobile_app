// Màn /wr/ai-consent theo bố cục v568 (`aiIntro()`): vẫn là chỗ xin phép và
// đổi ý, nên kiểm HÀNH VI (bật, tắt, đóng) chứ không chỉ chữ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/data/wr_ai_consent_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_ai_disclosure.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_ai_consent_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

class _Repo implements WrAiConsentRepository {
  _Repo([this.current = WrAiConsent.unknown]);

  WrAiConsent current;
  final List<String> calls = [];
  bool failWrites = false;

  @override
  Future<WrAiConsent> fetch() async => current;

  @override
  Future<void> grant() async {
    calls.add('grant');
    if (failWrites) throw Exception('mạng hỏng');
    current = WrAiConsent(
      version: kWrAiDisclosureVersion,
      grantedAt: DateTime.now(),
    );
  }

  @override
  Future<void> revoke() async {
    calls.add('revoke');
    if (failWrites) throw Exception('mạng hỏng');
    current = WrAiConsent(
      version: kWrAiDisclosureVersion,
      grantedAt: current.grantedAt,
      revokedAt: DateTime.now(),
    );
  }
}

Widget _app(_Repo repo) => ProviderScope(
  overrides: [
    wrAiConsentRepositoryProvider.overrideWithValue(repo),
    currentUserIdProvider.overrideWithValue('user-1'),
  ],
  child: MaterialApp(
    builder: wrTextScaleBuilder,
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            key: const Key('open'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const WrAiConsentScreen(),
              ),
            ),
            child: const Text('mở'),
          ),
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester t, _Repo repo) async {
  t.view.physicalSize = const Size(430, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(repo));
  await t.tap(find.byKey(const Key('open')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('bố cục v568: nhãn, tiêu đề, ba thẻ, nút chính', (t) async {
    await _open(t, _Repo());
    expect(find.text('Người đồng hành chiêm nghiệm · AI'), findsOneWidget);
    expect(find.text('Một trợ lý AI để nghĩ cùng bạn'), findsOneWidget);
    expect(find.text('Có thể làm'), findsOneWidget);
    expect(find.text('Không làm'), findsOneWidget);
    expect(find.text('Dữ liệu của bạn'), findsOneWidget);
    expect(find.text('Hiểu rồi, bắt đầu'), findsOneWidget);
    // Bản công bố đầy đủ vẫn nằm trong màn.
    expect(find.byKey(const Key('wr_ai_consent_title')), findsOneWidget);
    expect(find.byKey(const Key('wr_ai_consent_revoke_note')), findsOneWidget);
  });

  testWidgets('thẻ Dữ liệu của bạn nêu đích danh bên nhận, không hứa '
      'chọn từng ghi nhận', (t) async {
    await _open(t, _Repo());
    final card = find.byKey(const Key('wr_ai_consent_data_card'));
    final texts = t
        .widgetList<RichText>(
          find.descendant(of: card, matching: find.byType(RichText)),
        )
        .map((r) => r.text.toPlainText())
        .join(' ');
    for (final r in kWrAiRecipients) {
      expect(texts, contains(r.name));
    }
    expect(texts, contains('email'));
    expect(texts, isNot(contains('từng ghi nhận')));
    expect(texts, isNot(contains('Mặc định không đọc')));
  });

  testWidgets('chưa bật: bấm Hiểu rồi, bắt đầu thì đồng ý rồi đóng', (t) async {
    final repo = _Repo();
    await _open(t, repo);
    await t.ensureVisible(find.byKey(const Key('wr_ai_consent_start')));
    await t.tap(find.byKey(const Key('wr_ai_consent_start')));
    await t.pumpAndSettle();
    expect(repo.calls, ['grant']);
    expect(repo.current.isGranted, isTrue);
    expect(find.byType(WrAiConsentScreen), findsNothing);
  });

  testWidgets('ghi hỏng thì KHÔNG đóng, vẫn ở màn xin phép', (t) async {
    final repo = _Repo()..failWrites = true;
    await _open(t, repo);
    await t.ensureVisible(find.byKey(const Key('wr_ai_consent_start')));
    await t.tap(find.byKey(const Key('wr_ai_consent_start')));
    await t.pumpAndSettle();
    expect(repo.current.isGranted, isFalse);
    expect(find.byType(WrAiConsentScreen), findsOneWidget);
  });

  testWidgets('đã bật: bấm nút chính chỉ đóng, không ghi lại', (t) async {
    final repo = _Repo(
      WrAiConsent(
        version: kWrAiDisclosureVersion,
        grantedAt: DateTime(2026, 9, 7),
      ),
    );
    await _open(t, repo);
    await t.ensureVisible(find.byKey(const Key('wr_ai_consent_start')));
    await t.tap(find.byKey(const Key('wr_ai_consent_start')));
    await t.pumpAndSettle();
    expect(repo.calls, isEmpty);
    expect(find.byType(WrAiConsentScreen), findsNothing);
  });

  testWidgets('công tắc vẫn tắt được (rút lại đồng ý)', (t) async {
    final repo = _Repo(
      WrAiConsent(
        version: kWrAiDisclosureVersion,
        grantedAt: DateTime(2026, 9, 7),
      ),
    );
    await _open(t, repo);
    await t.ensureVisible(find.byKey(const Key('wr_ai_consent_switch')));
    await t.tap(find.byKey(const Key('wr_ai_consent_switch')));
    await t.pumpAndSettle();
    expect(repo.calls, ['revoke']);
    expect(repo.current.isGranted, isFalse);
  });
}
