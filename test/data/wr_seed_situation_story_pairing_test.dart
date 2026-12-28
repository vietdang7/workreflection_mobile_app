// Contract tests for the generated seed assets.
//
// The importer (scripts/import_situations_spec_13_12.js) is the only place that
// maps the client's 90 situations (docs/spec-13-12-2026/content/situations.json)
// into the two checked-in assets. These tests ensure the generated situation/story pair is
// still one exact editorial entity at the repository boundary.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/data/wr_canonical_catalog.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';

const _situationsPath = 'assets/seed/wr_situations.json';
const _storiesPath = 'assets/seed/wr_stories.json';

List<Map<String, dynamic>> _readRows(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync());
  if (decoded is! List) throw FormatException('$path is not a list');
  return [
    for (final row in decoded)
      if (row is Map<String, dynamic>)
        row
      else if (row is Map)
        Map<String, dynamic>.from(row)
      else
        throw FormatException('$path contains a non-object row'),
  ];
}

List<Map<String, dynamic>> _real(List<Map<String, dynamic>> rows) =>
    rows.where((row) => row['custom'] != true).toList(growable: false);

Set<String> _codes(List<Map<String, dynamic>> rows, String field) => {
  for (final row in rows) row[field] as String,
};

Map<String, dynamic> _retirementAudit() {
  final result = Process.runSync('node', [
    'scripts/audit_retired_situation_ids.js',
    '--json',
  ]);
  if (result.exitCode != 0) {
    throw StateError('retirement audit failed: ${result.stderr}');
  }
  return Map<String, dynamic>.from(jsonDecode(result.stdout as String) as Map);
}

// Số tình huống theo từng `dim` trong file của khách (25/12/2026: 90 mục).
const _specDimCounts = {
  'S1': 5,
  'S2': 7,
  'S3': 7,
  'C1': 7,
  'C2': 9,
  'C3': 7,
  'A1': 5,
  'A2': 5,
  'A3': 10,
  'A4': 7,
  'P': 13,
  'N': 7,
};

void main() {
  late List<Map<String, dynamic>> situationRows;
  late List<Map<String, dynamic>> storyRows;
  late List<Map<String, dynamic>> realSituations;

  setUpAll(() {
    situationRows = _readRows(_situationsPath);
    storyRows = _readRows(_storiesPath);
    realSituations = _real(situationRows);
  });

  group('v2 seed shape', () {
    test('contains 89 real rows plus the client custom option', () {
      expect(situationRows, hasLength(90));
      expect(realSituations, hasLength(89));
      expect(situationRows.where((row) => row['custom'] == true), hasLength(1));
      expect(
        situationRows.singleWhere((row) => row['custom'] == true)['id'],
        'other',
      );
    });

    test('dim distribution matches the client file', () {
      final counts = <String, int>{};
      for (final row in realSituations) {
        final dim = row['dim'] as String;
        counts[dim] = (counts[dim] ?? 0) + 1;
      }
      expect(counts, _specDimCounts);
    });

    test('only the positive group P is tich-cuc', () {
      for (final row in realSituations) {
        expect(
          row['valence'],
          row['dim'] == 'P'
              ? WrValence.tichCuc.dbValue
              : WrValence.thachThuc.dbValue,
          reason: '${row['id']}',
        );
      }
    });

    test('codes reused for a different meaning are renamed', () {
      final ids = realSituations.map((row) => row['id']).toSet();
      expect(ids, containsAll(const ['S1-N1', 'S1-N2', 'S2-N4']));
      expect(
        ids,
        containsAll(const [
          'S2-N1',
          'S2-N2',
          'S2-N3',
          'C3-N3',
          'C3-N4',
          'C3-N5',
          'A4-N1',
          'A4-N2',
          'A4-N4',
        ]),
      );
      expect(ids.intersection(const {'S1-06', 'S1-09', 'S2-09'}), isEmpty);
    });

    test('every real row carries the short practice title', () {
      for (final row in realSituations) {
        expect(
          (row['ptitle'] as String?)?.trim(),
          isNotEmpty,
          reason: '${row['id']}',
        );
      }
    });

    test('assets match the generator output', () {
      final result = Process.runSync('node', [
        'scripts/import_situations_spec_13_12.js',
        '--check',
      ]);
      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    });

    test('active situation ids are unique', () {
      final ids = realSituations.map((row) => row['id']).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });
  });

  group('exact situation/story pairing', () {
    test('every real situation has exactly one story with the same id', () {
      final situationIds = _codes(realSituations, 'id');
      final storyIds = _codes(storyRows, 'story_id');

      expect(storyRows, hasLength(89));
      expect(storyIds, hasLength(storyRows.length));
      expect(storyIds, situationIds);
    });

    test('all six editorial fields stay byte-for-byte paired', () {
      final storiesById = {
        for (final row in storyRows) row['story_id'] as String: row,
      };
      for (final situation in realSituations) {
        final id = situation['id'] as String;
        final story = storiesById[id]!;
        for (final field in const [
          'title',
          'story',
          'reflection',
          'selfReflection',
          'aha',
          'practice',
        ]) {
          expect(
            story[field],
            situation[field],
            reason: '$id.$field diverged between seed entities',
          );
        }
      }
    });

    test('canonical adapter parses custom without a null dimension cast', () {
      final catalog = WrCanonicalCatalog.fromJson(
        situationsJson: situationRows,
        storiesJson: storyRows,
      );
      expect(catalog.realSituations, hasLength(89));
      expect(catalog.situationFor('other')!.isCustom, isTrue);
      expect(catalog.situationFor('other')!.hasV2Classification, isFalse);
      expect(catalog.situationFor('other')!.explicitValence, isNull);
    });
  });

  group('retirement audit', () {
    test('explicit audit passes without deleting historical rows', () {
      final audit = _retirementAudit();
      expect(audit['pass'], isTrue);
      expect(audit['retiredCount'], 15);
      expect(audit['activeRetiredCodes'], isEmpty);
      expect(audit['activeRealCount'], 89);
      expect(audit['customCount'], 1);
    });
  });
}
