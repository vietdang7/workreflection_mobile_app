import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/models/wr_jd_flag.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../../support/fake_wr_intelligence_repository.dart';

void main() {
  group('parseJdFlags', () {
    test('đọc đúng cờ của 7 mảng, mã viết thường vẫn nhận', () {
      final f = parseJdFlags({
        'S1': 'co_trong_jd',
        'a2': 'khong_co_trong_jd',
        'S3': 'chua_du_du_lieu',
      });
      expect(f[ScaDimension.s1], JdFlag.coTrongJd);
      expect(f[ScaDimension.a2], JdFlag.khongCoTrongJd);
      expect(f[ScaDimension.s3], JdFlag.chuaDuDuLieu);
    });

    test('Văn hoá luôn chưa đủ dữ liệu, mã lạ bị bỏ qua', () {
      final f = parseJdFlags({'C1': 'co_trong_jd', 'X9': 'co_trong_jd'});
      expect(f[ScaDimension.c1], JdFlag.chuaDuDuLieu);
      expect(f.length, 1);
    });

    test('không phải Map thì rỗng', () {
      expect(parseJdFlags(null), isEmpty);
      expect(parseJdFlags('S1'), isEmpty);
    });
  });

  group('WrDocAnalysis', () {
    test('bản đọc cũ không có cờ: mọi mảng chưa đủ dữ liệu', () {
      final a = WrDocAnalysis.fromJson({
        'summary': 'x',
        'organization': 'Công ty ABC',
      });
      expect(a.hasJdFlags, isFalse);
      expect(a.flagOf(ScaDimension.s1), JdFlag.chuaDuDuLieu);
    });

    test('dimsWith theo thứ tự S1 → A4', () {
      final a = WrDocAnalysis.fromJson({
        'dim_flags': {'A4': 'co_trong_jd', 'S1': 'co_trong_jd'},
      });
      expect(a.dimsWith(JdFlag.coTrongJd), [ScaDimension.s1, ScaDimension.a4]);
      expect(a.hasJdFlags, isTrue);
    });
  });

  group('wrJdAnalysisProvider', () {
    WrContextDocument doc(
      String id, {
      String type = 'jd',
      DocAnalysisStatus status = DocAnalysisStatus.ready,
      Map<ScaDimension, JdFlag> flags = const {
        ScaDimension.s1: JdFlag.coTrongJd,
      },
      DateTime? at,
    }) => WrContextDocument(
      id: id,
      userId: 'u1',
      docType: type,
      filePath: 'u1/$id.pdf',
      analysisStatus: status,
      analysis: WrDocAnalysis(summary: id, dimFlags: flags),
      analyzedAt: at,
    );

    Future<WrDocAnalysis?> read(List<WrContextDocument> docs) async {
      final intel = FakeWrIntelligenceRepository()..seedContextDocuments(docs);
      final c = ProviderContainer(
        overrides: [
          currentUserIdProvider.overrideWithValue('u1'),
          wrIntelligenceRepositoryProvider.overrideWithValue(intel),
        ],
      );
      addTearDown(c.dispose);
      await c.read(wrContextDocumentsProvider.future);
      return c.read(wrJdAnalysisProvider);
    }

    test('chưa có JD thì null', () async {
      expect(await read([]), isNull);
      expect(await read([doc('cv', type: 'cv')]), isNull);
      expect(await read([doc('p', status: DocAnalysisStatus.pending)]), isNull);
      expect(await read([doc('noflag', flags: const {})]), isNull);
    });

    test('lấy JD đọc gần nhất', () async {
      final a = await read([
        doc('cu', at: DateTime(2026, 12, 1)),
        doc('moi', at: DateTime(2026, 12, 10)),
      ]);
      expect(a?.summary, 'moi');
    });
  });
}
