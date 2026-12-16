// Nhóm N (định hướng nghề nghiệp cá nhân), `rules/sca.json` →
// outside_framework.N: "không có câu khảo sát nào đối chiếu được, không tham
// gia đọc khoảng trống; chỉ thuộc Hành trình và Chiêm nghiệm sâu".

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_home_surface.dart';
import 'package:workreflection_mobile/core/logic/wr_situation_picker.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';

void main() {
  late List<WrSituation> all;
  late List<WrSituation> groupN;

  setUpAll(() {
    all = (jsonDecode(File('assets/seed/wr_situations.json').readAsStringSync())
            as List)
        .map((r) => WrSituation.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
    groupN = all.where((s) => s.isCareerOrientation).toList();
  });

  test('bộ tình huống có nhóm N', () {
    expect(groupN, isNotEmpty);
  });

  test('Chiêm nghiệm sâu: nhóm N có trong danh sách chọn', () {
    final picked = pickSituationChoices(
      all: all,
      count: all.length,
      random: Random(1),
    ).map((s) => s.code).toSet();
    for (final s in groupN) {
      expect(picked, contains(s.code), reason: s.code);
    }
  });

  test('không tham gia đọc khoảng trống (ma trận 4 ô)', () {
    final now = DateTime(2026, 12, 16);
    final episodes = [
      for (final s in groupN)
        for (var i = 0; i < 3; i++)
          ReflectionEpisode(
            id: '${s.code}-$i',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            situationCode: s.code,
            openedAt: now.subtract(Duration(days: i + 1)),
          ),
    ];
    expect(
      needCounts(episodes: episodes, situations: all, now: now),
      isEmpty,
    );
  });

  test('không lên thẻ "Ghi nhận từ hệ thống" ở Hôm nay', () {
    expect(
      systemNotice(
        recent: List.filled(5, groupN.first.code),
        situations: all,
      ),
      isNull,
    );
  });
}
