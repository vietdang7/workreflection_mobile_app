// Khảo sát 20 câu báo đúng "đã trả lời mấy câu" và "làm hết", không lộ đáp án.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_model.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_providers.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_service.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_self_check_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../../support/fake_wr_content_repository.dart';
import '../../support/fake_wr_intelligence_repository.dart';

class _Sink implements WrAnalyticsSink {
  final rows = <Map<String, Object?>>[];
  @override
  Future<void> insert(List<Map<String, Object?>> r) async => rows.addAll(r);
}

void main() {
  testWidgets('khảo sát ghi số câu đã trả lời và lúc làm hết', (tester) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    wrAnalyticsRuntimeEnabled = true;
    addTearDown(() => wrAnalyticsRuntimeEnabled = false);

    final sink = _Sink();
    final service = WrAnalyticsService(
      sink: sink,
      platform: 'ios',
      locale: () => 'vi',
      flushThreshold: 1000,
    )..deviceId = 'dev';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wrAnalyticsServiceProvider.overrideWithValue(service),
          wrIntelligenceRepositoryProvider.overrideWithValue(
            FakeWrIntelligenceRepository(),
          ),
          wrContentRepositoryProvider.overrideWithValue(
            FakeWrContentRepository(),
          ),
          currentUserIdProvider.overrideWithValue('u1'),
        ],
        child: const MaterialApp(home: Scaffold(body: WrSelfCheckScreen())),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < kSelfCheckQuestions.length; i++) {
      await tester.tap(find.text('Đôi khi'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }
    await service.flush();
    service.dispose();

    final answers = sink.rows
        .where((r) => r['event_name'] == 'survey_answer')
        .toList();
    expect(answers.map((r) => r['props']), [
      for (var i = 1; i <= kSelfCheckQuestions.length; i++) {'answered': i},
    ]);
    expect(
      sink.rows.where((r) => r['event_name'] == 'survey_complete'),
      hasLength(1),
    );
    expect(sink.rows.last['event_name'], 'survey_complete');
  });
}
