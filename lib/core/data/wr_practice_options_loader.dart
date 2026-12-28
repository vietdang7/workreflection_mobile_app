// Nạp bộ phép thử của khách từ asset (chép nguyên văn từ
// `docs/spec-13-12-2026/content/`; test kiểm hai bản giống hệt nhau).

import 'dart:convert';

import 'package:flutter/services.dart';

import '../logic/wr_gap_matrix.dart';

export '../logic/wr_practice_v47.dart'
    show
        cell2MentorOptionsFor,
        choicesOptionsFor,
        firstDimOfPillar,
        practiceOptionSetKey,
        practiceOptionsFromCell1;

const String kWrOptionsCell1AssetPath = 'assets/spec/options-cell1.json';
const String kWrOptionsCell2AssetPath = 'assets/spec/options-cell2.json';

Future<WrPracticeOptions> loadWrPracticeOptions({AssetBundle? bundle}) async {
  final assets = bundle ?? rootBundle;
  return WrPracticeOptions.fromJson(
    cell1Json:
        jsonDecode(await assets.loadString(kWrOptionsCell1AssetPath))
            as Map<String, dynamic>,
    cell2Json:
        jsonDecode(await assets.loadString(kWrOptionsCell2AssetPath))
            as Map<String, dynamic>,
  );
}
