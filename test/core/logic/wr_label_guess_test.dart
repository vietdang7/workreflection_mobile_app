import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/data/wr_canonical_catalog.dart';
import 'package:workreflection_mobile/core/logic/wr_label_guess.dart';
import 'package:workreflection_mobile/core/logic/wr_quick_capture.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late WrCanonicalCatalog catalog;
  late WrLabelIndex index;
  late Map<String, Map<String, dynamic>> specById;
  late List<Map<String, dynamic>> pairs;

  setUpAll(() async {
    catalog = await loadWrCanonicalCatalog();
    index = WrLabelIndex.fromCatalog(
      situations: catalog.situations,
      stories: catalog.stories,
    );
    final specJson =
        jsonDecode(
              File('docs/spec-13-12-2026/content/situations.json')
                  .readAsStringSync(),
            )
            as Map<String, dynamic>;
    specById = {
      for (final raw in specJson['items'] as List)
        (raw as Map)['id'] as String: Map<String, dynamic>.from(raw),
    };
    final pairsJson =
        jsonDecode(
              File('docs/spec-13-12-2026/checks/label-test-pairs.json')
                  .readAsStringSync(),
            )
            as Map<String, dynamic>;
    pairs = [
      for (final p in pairsJson['pairs'] as List)
        Map<String, dynamic>.from(p as Map),
    ];
  });

  test('phân biệt đủ 9 cặp dễ nhầm trong checks/label-test-pairs.json', () {
    // 3 mã trong spec gốc được đặt mã mới trong assets/seed (cùng nguyên văn):
    const specToSeedCode = {
      'S1-06': 'S1-N1',
      'S1-09': 'S1-N2',
      'S2-09': 'S2-N4',
    };
    expect(pairs, hasLength(9));
    expect(index.documentCount, greaterThanOrEqualTo(89));
    for (final p in pairs) {
      final a = p['situation'] as String;
      final b = p['near'] as String;
      for (final id in [a, b]) {
        final expectedCode = specToSeedCode[id] ?? id;
        final storyText = specById[id]!['story'] as String;
        final result = index.guess(storyText);
        expect(result, isNotEmpty, reason: 'Không có ứng viên cho $id');
        expect(
          result.first.situationId,
          expectedCode,
          reason:
              'Cặp ($a, $b) input=$id trả về ${result.first.situationId} (mong đợi $expectedCode)',
        );
      }
    }
  });

  test('ngưỡng phân loại khớp wr_thresholds.dart', () {
    expect(
      wrLabelConfidenceTier(kWrLabelAutoSuggest),
      WrLabelConfidenceTier.autoSuggest,
    );
    expect(wrLabelConfidenceTier(0.92), WrLabelConfidenceTier.autoSuggest);
    expect(
      wrLabelConfidenceTier(kWrLabelQueueFrom),
      WrLabelConfidenceTier.pendingQueue,
    );
    expect(wrLabelConfidenceTier(0.849), WrLabelConfidenceTier.pendingQueue);
    expect(wrLabelConfidenceTier(0.599), WrLabelConfidenceTier.unlabeled);
    expect(wrLabelConfidenceTier(0.0), WrLabelConfidenceTier.unlabeled);
  });

  test('câu rỗng hoặc toàn từ dừng trả về rỗng', () {
    expect(index.guess(''), isEmpty);
    expect(index.guess('tôi là và của có không'), isEmpty);
  });

  test('cùng dữ liệu luôn ra cùng thứ tự ứng viên', () {
    final text = specById['S2-N1']!['story'] as String;
    final a = index.guess(text);
    final b = index.guess(text);
    expect(
      a.map((c) => c.situationId).toList(),
      b.map((c) => c.situationId).toList(),
    );
    expect(a.first.confidence, b.first.confidence);
    expect(a.length, lessThanOrEqualTo(3));
    if (a.length > 1) {
      expect(a[1].confidence, 0.0);
    }
  });

  test('tình huống đã bị từ chối nhãn bị loại khỏi hàng chờ và đếm nhu cầu', () {
    final rejectedEp = ReflectionEpisode(
      id: 'ep-rej',
      userId: 'u1',
      humanMoment: HumanMoment.arrival,
      notes: quickCaptureNotes(
        'Một chuyện nào đó',
        const [],
        labelStatus: QuickLabelStatus.rejected,
      ),
      openedAt: DateTime(2026, 12, 20),
    );
    final pendingEp = ReflectionEpisode(
      id: 'ep-pend',
      userId: 'u1',
      humanMoment: HumanMoment.arrival,
      notes: quickCaptureNotes(
        'Một chuyện khác',
        const [],
        labelStatus: QuickLabelStatus.pending,
      ),
      openedAt: DateTime(2026, 12, 21),
    );
    final unlabeledEp = ReflectionEpisode(
      id: 'ep-un',
      userId: 'u1',
      humanMoment: HumanMoment.arrival,
      notes: quickCaptureNotes(
        'Không khớp',
        const [],
        labelStatus: QuickLabelStatus.unlabeled,
      ),
      openedAt: DateTime(2026, 12, 22),
    );

    expect(isLabelRejected(rejectedEp), isTrue);
    expect(isLabelPending(rejectedEp), isFalse);
    expect(isEpisodeValidForNeed(rejectedEp), isFalse);
    expect(isLabelPending(pendingEp), isTrue);
    expect(isLabelPending(unlabeledEp), isFalse);

    expect(unlabeledQuickCaptures([rejectedEp, pendingEp]), [pendingEp]);
    expect(hasPendingLabelQueue([rejectedEp]), isFalse);
    expect(hasPendingLabelQueue([rejectedEp, pendingEp]), isTrue);

    // Từ chối qua tập ID lưu trên máy cũng có cùng hiệu lực.
    final epById = ReflectionEpisode(
      id: 'ep-by-id',
      userId: 'u1',
      humanMoment: HumanMoment.arrival,
      situationCode: 'S1-01',
      notes: quickCaptureNotes('ABC', const []),
    );
    expect(isLabelRejected(epById, rejectedIds: {'ep-by-id'}), isTrue);
    expect(isEpisodeValidForNeed(epById, rejectedIds: {'ep-by-id'}), isFalse);
  });
}
