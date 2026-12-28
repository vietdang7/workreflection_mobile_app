// Nạp 22 mẫu "Điều nhận ra" từ asset (chép nguyên văn từ
// `docs/spec-13-12-2026/content/insight-templates.json`).

import 'dart:convert';

import 'package:flutter/services.dart';

import '../logic/wr_insight_rules.dart';

const String kWrInsightTemplatesAssetPath =
    'assets/spec/insight-templates.json';

Future<WrInsightTemplateSet> loadWrInsightTemplates({
  AssetBundle? bundle,
}) async {
  final assets = bundle ?? rootBundle;
  final raw = await assets.loadString(kWrInsightTemplatesAssetPath);
  return WrInsightTemplateSet.fromJson(
    jsonDecode(raw) as Map<String, dynamic>,
  );
}
