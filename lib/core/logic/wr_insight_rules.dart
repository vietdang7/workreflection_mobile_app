// Bộ máy luật Tầng 2 "Điều nhận ra" (`docs/spec-13-12-2026/content/
// insight-templates.json`).
//
// Miễn phí, 100% luật tất định + mẫu viết tay, KHÔNG bao giờ gọi AI.
// Hai người dùng có cùng dữ liệu phải ra cùng kết luận.
//
// Pure Dart, không phụ thuộc Flutter.

import '../models/wr_content.dart';
import '../models/wr_episode.dart';
import 'wr_gap_matrix.dart';
import 'wr_thresholds.dart';
import 'wr_ui_copy.dart';
import 'wr_voice_check.dart';

/// Phiên bản luật của Tầng 2 (`mockup-v588.html > INS_RULE_VER`).
const String kWrInsightRuleVersion = '2026-12-24';

/// Ngưỡng tuổi khảo sát (ngày) chặn khẳng định điều kiện hiện tại ở Tầng 2.
const int kWrInsightSurveyMaxAgeDays = 92;

/// Chuỗi lùi khi không đủ dữ liệu hoặc câu ghép ra không đạt kiểm văn phong.
const String kWrInsightFallbackText = 'còn ít dữ liệu';

/// Bốn dải điều kiện chuẩn xác theo `insight-templates.json >
/// _bien_trang_thai_dieu_kien.cum_tu`.
/// TUYỆT ĐỐI KHÔNG dùng cụm cũ "nâng đỡ chưa đều" (chứa từ cấm "đều").
enum WrConditionBand {
  nangDo('nang_do', 'đang hỗ trợ khá tốt'),
  nangDoChuaDeu('nang_do_chua_deu', 'chưa hỗ trợ nhất quán'),
  thatThuong('that_thuong', 'còn thất thường'),
  canTro('can_tro', 'đang gây trở ngại');

  const WrConditionBand(this.key, this.defaultPhrase);

  final String key;
  final String defaultPhrase;

  static WrConditionBand? fromKey(String? key) {
    for (final b in WrConditionBand.values) {
      if (b.key == key) return b;
    }
    return null;
  }

  /// Xếp dải từ trung bình 2 câu khảo sát của một tiểu cấu phần (thang 1..5).
  static WrConditionBand? fromScore(double? avg) {
    if (avg == null) return null;
    if (avg >= kWrBandNangDo) return WrConditionBand.nangDo;
    if (avg >= kWrBandChuaDeu) return WrConditionBand.nangDoChuaDeu;
    if (avg >= kWrBandThatThuong) return WrConditionBand.thatThuong;
    return WrConditionBand.canTro;
  }
}

/// Một mẫu câu trong `assets/spec/insight-templates.json`.
class WrInsightTemplate {
  const WrInsightTemplate({
    required this.cell,
    required this.dim,
    required this.template,
    required this.status,
  });

  final int cell;

  /// Mã tiểu cấu phần (`S1`..`A4`) cho Ô 1/2, hoặc `*` cho Ô 3/4.
  final String dim;
  final String template;
  final String status;

  String get templateId => 'o$cell/${dim == '*' ? 'chung' : dim}';

  factory WrInsightTemplate.fromJson(Map<String, dynamic> json) =>
      WrInsightTemplate(
        cell: (json['cell'] as num).toInt(),
        dim: json['dim'] as String,
        template: json['template'] as String,
        status: json['status'] as String? ?? 'written',
      );
}

/// Bộ 22 mẫu câu (10 Ô 1 + 10 Ô 2 + 1 Ô 3 + 1 Ô 4) và cụm 4 dải điều kiện.
class WrInsightTemplateSet {
  const WrInsightTemplateSet({
    required this.slots,
    required this.conditionPhrases,
  });

  final List<WrInsightTemplate> slots;
  final Map<String, String> conditionPhrases;

  factory WrInsightTemplateSet.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    if (rawSlots is! List) {
      throw const FormatException('insight-templates.json missing slots list');
    }
    final slots = [
      for (final item in rawSlots)
        WrInsightTemplate.fromJson(
          item is Map<String, dynamic>
              ? item
              : Map<String, dynamic>.from(item as Map),
        ),
    ];
    final condMeta = json['_bien_trang_thai_dieu_kien'];
    final rawPhrases = condMeta is Map ? condMeta['cum_tu'] : null;
    final phrases = <String, String>{
      for (final b in WrConditionBand.values) b.key: b.defaultPhrase,
      if (rawPhrases is Map)
        for (final e in rawPhrases.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
    };
    return WrInsightTemplateSet(slots: slots, conditionPhrases: phrases);
  }

  String phraseFor(WrConditionBand band) =>
      conditionPhrases[band.key] ?? band.defaultPhrase;

  WrInsightTemplate? templateFor(int cell, ScaDimension dim) {
    if (cell <= 2) {
      final code = dim.dbValue;
      return slots
          .where((s) => s.cell == cell && s.dim == code)
          .firstOrNull;
    }
    return slots.where((s) => s.cell == cell && s.dim == '*').firstOrNull;
  }
}

/// Một dòng lịch sử nhận định đã lưu (`insight-templates.json > _luu_lich_su`).
class WrInsightLogEntry {
  const WrInsightLogEntry({
    required this.templateId,
    required this.cell,
    required this.dim,
    required this.conditionBand,
    required this.validEntriesCount,
    required this.ruleVersion,
    required this.generatedAt,
  });

  final String templateId;
  final int cell;
  final String dim;
  final String conditionBand;
  final int validEntriesCount;
  final String ruleVersion;
  final DateTime generatedAt;

  Map<String, dynamic> toJson() => {
    'templateId': templateId,
    'cell': cell,
    'dim': dim,
    'conditionBand': conditionBand,
    'validEntriesCount': validEntriesCount,
    'ruleVersion': ruleVersion,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
  };

  static WrInsightLogEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final tpl = raw['templateId'];
    final cell = raw['cell'];
    final dim = raw['dim'];
    final band = raw['conditionBand'];
    final count = raw['validEntriesCount'];
    final rule = raw['ruleVersion'];
    final at = raw['generatedAt'];
    if (tpl is! String ||
        cell is! num ||
        dim is! String ||
        band is! String ||
        count is! num ||
        rule is! String ||
        at is! String) {
      return null;
    }
    final parsedAt = DateTime.tryParse(at);
    if (parsedAt == null) return null;
    return WrInsightLogEntry(
      templateId: tpl,
      cell: cell.toInt(),
      dim: dim,
      conditionBand: band,
      validEntriesCount: count.toInt(),
      ruleVersion: rule,
      generatedAt: parsedAt,
    );
  }
}

/// Một "Điều nhận ra" hiển thị cho người dùng.
class WrInsightItem {
  const WrInsightItem({
    required this.id,
    required this.dim,
    required this.cell,
    required this.band,
    required this.templateId,
    required this.title,
    required this.body,
    required this.evidenceEpisodeIds,
    required this.ruleVersion,
    required this.generatedAt,
    this.reused = false,
    this.groupedDims = const [],
  });

  final String id;

  /// Tiểu cấu phần của thẻ. Thẻ gộp thì là cái đứng đầu nhóm.
  final ScaDimension dim;

  /// Các tiểu cấu phần thẻ này bao gồm khi là thẻ gộp của ô 3 hoặc ô 4
  /// (`insight-templates.json > _gop_o3_o4`). Rỗng với ô 1 và ô 2.
  final List<ScaDimension> groupedDims;
  final GapCell cell;
  final WrConditionBand band;
  final String templateId;
  final String title;
  final String body;
  final List<String> evidenceEpisodeIds;
  final String ruleVersion;
  final DateTime generatedAt;

  /// True khi dữ liệu chưa đủ đổi (`< kWrInsightRefreshMin` ghi nhận mới) nên
  /// dùng lại nhận định trước đó.
  final bool reused;

  String get fullText => body.isEmpty ? title : '$title $body';
}

/// Lý do một tiểu cấu phần bị chặn ở bước 3 (`_khong_sinh_khi`).
class WrInsightSkip {
  const WrInsightSkip({
    required this.dim,
    required this.reason,
    this.isStaleSurvey = false,
    this.isMissingSurvey = false,
    this.isCell3PendingBlocked = false,
  });

  final ScaDimension dim;
  final String reason;
  final bool isStaleSurvey;
  final bool isMissingSurvey;
  final bool isCell3PendingBlocked;
}

class WrInsightGenerationResult {
  const WrInsightGenerationResult({
    required this.insights,
    required this.skipped,
    required this.newLogEntries,
    this.surveyStale = false,
    this.surveyMissing = false,
  });

  final List<WrInsightItem> insights;
  final List<WrInsightSkip> skipped;
  final List<WrInsightLogEntry> newLogEntries;
  final bool surveyStale;
  final bool surveyMissing;

  String get emptyStateReason => skipped.isNotEmpty
      ? skipped.first.reason
      : kWrInsightFallbackText;
}

/// Bước 4: điền biến vào mẫu và kiểm tra đầy đủ (không còn `{...}`, qua
/// [wrVoiceOk] trên CÂU ĐÃ ĐIỀN). Sai một luật nào đó thì trả null.
String? fillInsightTemplate({
  required WrInsightTemplateSet templates,
  required int cell,
  required ScaDimension dim,
  required WrConditionBand band,
}) {
  final tpl = templates.templateFor(cell, dim);
  if (tpl == null) return null;
  final noun = kWrDimNoun[dim.dbValue] ?? '';
  final phrase = templates.phraseFor(band);
  final filled = tpl.template
      .replaceAll('{trang_thai_dieu_kien}', phrase)
      .replaceAll('{ten_tieu_cau_phan}', noun)
      .replaceAll('{ten_nhu_cau}', noun);
  if (filled.contains('{') || filled.contains('}')) return null;
  if (!wrVoiceOk(filled)) return null;
  return filled;
}

/// Gộp mọi thẻ ô 3 thành một, mọi thẻ ô 4 thành một
/// (`insight-templates.json > _gop_o3_o4`, 30/12/2026): hai ô này dùng chung một
/// mẫu nên để riêng thì ra mười thẻ chữ giống hệt nhau. Ô 1 và ô 2 giữ nguyên.
///
/// Lịch sử nhận định KHÔNG gộp: nơi gọi vẫn ghi từng tiểu cấu phần.
List<WrInsightItem> _mergeSharedCells(
  List<WrInsightItem> items,
  WrInsightTemplateSet templates,
) {
  final out = [
    for (final i in items)
      if (i.cell.generatesPractice) i,
  ];
  for (final cell in const [GapCell.watch, GapCell.stable]) {
    final group = [
      for (final i in items)
        if (i.cell == cell) i,
    ];
    if (group.isEmpty) continue;
    final text = fillSharedInsightTemplate(
      templates: templates,
      cell: cell.number,
      parts: [for (final i in group) (dim: i.dim, band: i.band)],
    );
    if (text == null) continue;
    final (title, body) = _splitTitleBody(text);
    final lead = group.first;
    out.add(
      WrInsightItem(
        id: 'ins-o${cell.number}',
        dim: lead.dim,
        cell: cell,
        band: lead.band,
        templateId: lead.templateId,
        title: title,
        body: body,
        evidenceEpisodeIds: {
          for (final i in group) ...i.evidenceEpisodeIds,
        }.toList(),
        ruleVersion: lead.ruleVersion,
        generatedAt: lead.generatedAt,
        reused: group.every((i) => i.reused),
        groupedDims: [for (final i in group) i.dim],
      ),
    );
  }
  return out;
}

/// Điền mẫu chung của ô 3 hoặc ô 4 cho cả nhóm: kể tên hai tiểu cấu phần đầu
/// rồi đếm phần còn lại. Nhóm có hai dải điều kiện khác nhau thì nói cả hai,
/// dải nhiều hơn trước, để câu không gán một dải cho chỗ không thuộc dải đó.
String? fillSharedInsightTemplate({
  required WrInsightTemplateSet templates,
  required int cell,
  required List<({ScaDimension dim, WrConditionBand band})> parts,
}) {
  if (parts.isEmpty) return null;
  final tpl = templates.templateFor(cell, parts.first.dim);
  if (tpl == null) return null;
  final names = [
    for (final p in parts) kWrDimNoun[p.dim.dbValue] ?? '',
  ].where((n) => n.isNotEmpty).toList();
  if (names.isEmpty) return null;
  final listed = names.length <= 2
      ? names.join(' và ')
      : '${names[0]}, ${names[1]} và ${names.length - 2} chỗ khác';

  final counts = <WrConditionBand, int>{};
  for (final p in parts) {
    counts[p.band] = (counts[p.band] ?? 0) + 1;
  }
  final bands = counts.keys.toList()
    ..sort((a, b) {
      final c = counts[b]!.compareTo(counts[a]!);
      return c != 0 ? c : a.index.compareTo(b.index);
    });
  final phrase = [for (final b in bands) templates.phraseFor(b)]
      .join(', có chỗ ');

  final filled = tpl.template
      .replaceAll('{trang_thai_dieu_kien}', phrase)
      .replaceAll('{ten_tieu_cau_phan}', listed)
      .replaceAll('{ten_nhu_cau}', listed);
  if (filled.contains('{') || filled.contains('}')) return null;
  if (!wrVoiceOk(filled)) return null;
  return filled;
}

bool isInsightSurveyStale(DateTime takenAt, DateTime now) =>
    now.difference(takenAt).inDays > kWrInsightSurveyMaxAgeDays;

/// Chạy trọn 5 bước sinh "Điều nhận ra":
///   1. Xác định ô ma trận (1..4)
///   2. Chọn mẫu từ [templates]
///   3. Kiểm toàn bộ cổng `_khong_sinh_khi` (thiếu/quá hạn 92 ngày khảo sát,
///      chưa đủ nhu cầu, Ô 3 khi còn hàng chờ nhãn / check-in chưa phân loại,
///      và cổng giữ nguyên khi chưa đủ [kWrInsightRefreshMin] ghi nhận mới)
///   4. Điền biến + kiểm văn phong trên câu hoàn chỉnh (lùi `"còn ít dữ liệu"`)
///   5. Gộp ô 3 và ô 4 thành một thẻ mỗi ô, xuất [newLogEntries] (vẫn từng
///      tiểu cấu phần) để nơi gọi lưu bền vững trước khi hiển thị.
WrInsightGenerationResult generateWrInsights({
  required List<GapReading> matrix,
  required WrInsightTemplateSet templates,
  required bool hasCompleteSurvey,
  required DateTime? surveyTakenAt,
  required DateTime now,
  required int validEntriesCount,
  required bool hasPendingLabelQueue,
  bool hasUnclassifiedCheckin = false,
  List<WrInsightLogEntry> historyLog = const [],
  List<WrInsightItem> previousInsights = const [],
  List<ReflectionEpisode> validEpisodes = const [],
  List<WrSituation> situations = const [],
  String ruleVersion = kWrInsightRuleVersion,
}) {
  final insights = <WrInsightItem>[];
  final skipped = <WrInsightSkip>[];
  final newLogs = <WrInsightLogEntry>[];

  if (!hasCompleteSurvey || surveyTakenAt == null) {
    for (final r in matrix) {
      skipped.add(
        WrInsightSkip(
          dim: r.dimension,
          reason: 'chưa có kết quả khảo sát điều kiện',
          isMissingSurvey: true,
        ),
      );
    }
    return WrInsightGenerationResult(
      insights: const [],
      skipped: skipped,
      newLogEntries: const [],
      surveyMissing: true,
    );
  }

  if (isInsightSurveyStale(surveyTakenAt, now)) {
    for (final r in matrix) {
      skipped.add(
        WrInsightSkip(
          dim: r.dimension,
          reason: 'khảo sát đã quá $kWrInsightSurveyMaxAgeDays ngày',
          isStaleSurvey: true,
        ),
      );
    }
    return WrInsightGenerationResult(
      insights: const [],
      skipped: skipped,
      newLogEntries: const [],
      surveyStale: true,
    );
  }

  // Nhóm ID các ghi nhận hợp lệ theo tiểu cấu phần để làm bằng chứng.
  final sitByCode = {for (final s in situations) s.code: s};
  final fromByDim = <ScaDimension, List<String>>{};
  final fromTime = now.subtract(const Duration(days: kWrRepeatWindowDays));
  for (final e in validEpisodes) {
    final id = e.id;
    final at = e.openedAt ?? e.updatedAt ?? e.closedAt;
    if (id == null || at == null || at.isBefore(fromTime) || at.isAfter(now)) {
      continue;
    }
    final s = sitByCode[e.situationCode];
    final dim = s?.needDimension;
    if (dim == null) continue;
    (fromByDim[dim] ??= []).add(id);
  }

  final prevItemByDim = {for (final p in previousInsights) p.dim: p};

  for (final reading in matrix) {
    final dim = reading.dimension;
    final band = WrConditionBand.fromScore(reading.condition);
    final cell = reading.cell;

    if (band == null || cell == null) {
      skipped.add(
        WrInsightSkip(
          dim: dim,
          reason: 'tiểu cấu phần này chưa đủ câu trả lời',
          isMissingSurvey: true,
        ),
      );
      continue;
    }

    // Chưa đủ dữ liệu để khẳng định nhu cầu cao/thấp khi chưa có bản ghi nào
    // và không phải ô 3/4. (Ở ô 1/2, matrix đã bảo đảm need >= kWrNeedMin.)
    if (cell.generatesPractice && reading.need < kWrNeedMin) {
      skipped.add(
        WrInsightSkip(
          dim: dim,
          reason: 'chưa đủ dữ liệu để xác định nhu cầu',
        ),
      );
      continue;
    }

    // Cổng riêng của Ô 3: còn ghi nhận chờ xác nhận nhãn hoặc check-in chưa
    // qua bước phân loại thì TUYỆT ĐỐI chưa được sinh Ô 3.
    if (cell == GapCell.watch &&
        (hasPendingLabelQueue || hasUnclassifiedCheckin)) {
      skipped.add(
        WrInsightSkip(
          dim: dim,
          reason: hasPendingLabelQueue
              ? 'còn ghi nhận đang chờ xác nhận tình huống'
              : 'dữ liệu check-in chưa qua bước phân loại',
          isCell3PendingBlocked: true,
        ),
      );
      continue;
    }

    final tpl = templates.templateFor(cell.number, dim);
    if (tpl == null) {
      skipped.add(
        WrInsightSkip(dim: dim, reason: kWrInsightFallbackText),
      );
      continue;
    }

    // Cổng chống lặp câu: (cell, dim) không đổi VÀ chưa thêm đủ
    // kWrInsightRefreshMin (3) ghi nhận hợp lệ kể từ nhận định trước -> dùng
    // lại nhận định cũ (không sinh mới, không ghi log trùng).
    final prevLog = historyLog
        .where((l) => l.dim == dim.dbValue)
        .lastOrNull;
    if (prevLog != null &&
        prevLog.cell == cell.number &&
        prevLog.conditionBand == band.key &&
        (validEntriesCount - prevLog.validEntriesCount) <
            kWrInsightRefreshMin) {
      // Thẻ gộp cũ không dùng lại được cho riêng một tiểu cấu phần.
      final prevItem = prevItemByDim[dim];
      final cached = (prevItem?.groupedDims.isEmpty ?? true) ? prevItem : null;
      if (cached != null) {
        insights.add(cached);
        continue;
      }
      final reusedText = fillInsightTemplate(
        templates: templates,
        cell: cell.number,
        dim: dim,
        band: band,
      );
      if (reusedText != null) {
        final (title, body) = _splitTitleBody(reusedText);
        insights.add(
          WrInsightItem(
            id: 'ins-${dim.dbValue}',
            dim: dim,
            cell: cell,
            band: band,
            templateId: prevLog.templateId,
            title: title,
            body: body,
            evidenceEpisodeIds: fromByDim[dim] ?? const [],
            ruleVersion: prevLog.ruleVersion,
            generatedAt: prevLog.generatedAt,
            reused: true,
          ),
        );
        continue;
      }
    }

    final text = fillInsightTemplate(
      templates: templates,
      cell: cell.number,
      dim: dim,
      band: band,
    );
    if (text == null) {
      skipped.add(
        WrInsightSkip(dim: dim, reason: kWrInsightFallbackText),
      );
      continue;
    }

    final (title, body) = _splitTitleBody(text);
    final item = WrInsightItem(
      id: 'ins-${dim.dbValue}',
      dim: dim,
      cell: cell,
      band: band,
      templateId: tpl.templateId,
      title: title,
      body: body,
      evidenceEpisodeIds: fromByDim[dim] ?? const [],
      ruleVersion: ruleVersion,
      generatedAt: now,
    );
    insights.add(item);
    newLogs.add(
      WrInsightLogEntry(
        templateId: tpl.templateId,
        cell: cell.number,
        dim: dim.dbValue,
        conditionBand: band.key,
        validEntriesCount: validEntriesCount,
        ruleVersion: ruleVersion,
        generatedAt: now,
      ),
    );
  }

  final needByDim = {for (final r in matrix) r.dimension: r.need};
  final condByDim = {for (final r in matrix) r.dimension: r.condition ?? 99.0};
  insights.sort((a, b) {
    final byCell = a.cell.number.compareTo(b.cell.number);
    if (byCell != 0) return byCell;
    final byNeed = (needByDim[b.dim] ?? 0).compareTo(needByDim[a.dim] ?? 0);
    if (byNeed != 0) return byNeed;
    final byCond = (condByDim[a.dim] ?? 99.0).compareTo(
      condByDim[b.dim] ?? 99.0,
    );
    if (byCond != 0) return byCond;
    return a.dim.index.compareTo(b.dim.index);
  });

  return WrInsightGenerationResult(
    insights: _mergeSharedCells(insights, templates),
    skipped: skipped,
    newLogEntries: newLogs,
  );
}

(String, String) _splitTitleBody(String text) {
  final idx = text.indexOf('. ');
  if (idx <= 0) return (text.trim(), '');
  return (text.substring(0, idx + 1).trim(), text.substring(idx + 2).trim());
}
