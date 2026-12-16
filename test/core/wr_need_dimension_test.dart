// Bước 2, Việc 6: mọi phép đếm lấy tiểu cấu phần theo bảng cứng của khách
// (trường `dim` trong content/situations.json, 13/12/2026), qua
// [WrSituation.needDimension]. Nhóm P và N không được đếm.

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/data/wr_canonical_catalog.dart';
import 'package:workreflection_mobile/core/logic/wr_career_health.dart';
import 'package:workreflection_mobile/core/logic/wr_growth_opportunity.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_narrative.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';

void main() {
  late WrCanonicalCatalog catalog;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    catalog = await loadWrCanonicalCatalog();
  });

  WrSituation sit(String code) => catalog.situationFor(code)!;

  test('mọi tình huống thật đều mang dim của khách', () {
    for (final s in catalog.realSituations) {
      expect(s.groupCode, isNotNull, reason: s.code);
    }
  });

  test('tiểu cấu phần đếm theo bảng mới, không theo tiền tố mã', () {
    expect(sit('S1-02').needDimension, ScaDimension.s2);
    expect(sit('S1-03').needDimension, ScaDimension.s3);
    expect(sit('S2-06').needDimension, ScaDimension.a2);
    expect(sit('C1-04').needDimension, ScaDimension.s2);
  });

  test('chuyển trụ theo bảng mới: C1-04 giờ thuộc Cấu trúc', () {
    expect(pillarOfSituation(sit('C1-04')), SelfCheckPillar.s);
  });

  test('nhóm N đứng ngoài khung SCA', () {
    final n = sit('A1-01');
    expect(n.groupCode, 'N');
    expect(n.isCareerOrientation, isTrue);
    expect(n.needDimension, isNull);
    expect(pillarOfSituation(n), isNull);
    // Cột tương thích vẫn là A1 để ghi nhận lưu được vào cơ sở dữ liệu.
    expect(n.scaDimension, ScaDimension.a1);
  });

  test('nhóm P không được đếm nhu cầu', () {
    expect(sit('S2-10').groupCode, 'P');
    expect(sit('S2-10').needDimension, isNull);
    expect(sit('P-01').needDimension, isNull);
    expect(WrSituation.customOption.needDimension, isNull);
  });

  test('dòng chỉ có trên máy chủ (không có dim) vẫn đọc như cũ', () {
    final legacy = WrSituation.fromJson({
      'id': 'history-only',
      'title': 'Nhãn lịch sử',
      'sca_dimension': 'C2',
    });
    expect(legacy.groupCode, isNull);
    expect(legacy.needDimension, ScaDimension.c2);
  });

  test('đối chiếu theo trụ dùng bảng mới', () {
    final recent = ['C1-04', 'C1-04', 'A1-01', 'A1-01', 'A1-01'];
    final s = patternsForPillar(
      SelfCheckPillar.s,
      recent,
      catalog.situations,
    );
    expect(s.map((r) => r.situationCode), ['C1-04']);
    final c = patternsForPillar(
      SelfCheckPillar.c,
      recent,
      catalog.situations,
    );
    expect(c, isEmpty);
    final a = patternsForPillar(
      SelfCheckPillar.a,
      recent,
      catalog.situations,
    );
    expect(a, isEmpty, reason: 'nhóm N không được tính vào Hoạt động');
  });

  test('chỉ có ghi nhận nhóm N thì không sinh hướng phát triển', () {
    final opp = deriveGrowthOpportunity(
      userId: 'u',
      recent: const ['A1-01', 'A1-02', 'A1-04'],
      situations: catalog.situations,
      now: DateTime(2026, 12, 16),
    );
    expect(opp, isNull);
  });
}
