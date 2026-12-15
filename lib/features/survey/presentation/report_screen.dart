import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../core/logic/sca_chart_data.dart';
import '../../../core/logic/survey_scoring.dart';
import '../../../core/models/ai_personalization_models.dart';
import '../../../core/models/survey_models.dart';
import '../../../core/pdf/report_pdf_builder.dart';
import '../../../core/theme/wr_theme.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/progress_track.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../profile/profile_providers.dart';
import '../survey_providers.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';
import 'package:workreflection_mobile/core/widgets/wr_back_circle.dart';

// Provider family for a specific report
final _reportProvider = FutureProvider.family<CcReportFull?, String>((
  ref,
  reportId,
) async {
  final repo = ref.watch(surveyRepositoryProvider);
  return repo.getReport(reportId);
});

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, required this.reportId});
  final String reportId;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  bool _isExporting = false;

  Future<void> _exportPdf(
    CcReportFull report,
    List<CcNarrative> narratives,
  ) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    final l10n = AppLocalizations.of(context)!;
    final localeCode = ref.read(appLocaleProvider);
    final ccProfile = ref.read(ccProfileProvider).valueOrNull;
    final userName = (ccProfile?['full_name'] as String?)?.isNotEmpty == true
        ? ccProfile!['full_name'] as String
        : (ccProfile?['email'] as String?) ?? '';

    String? narrativeText(CcNarrative? n) {
      if (n == null) return null;
      if (localeCode == 'en' && n.narrativeTextEn != null) {
        return n.narrativeTextEn;
      }
      return n.narrativeText;
    }

    CcNarrative? narrative(String type, {String? layer}) {
      final score = type == 'TOTAL'
          ? report.scoreTotal
          : type == 'BOTTLENECK'
          ? _layerScore(report, report.bottleneckLayer)
          : _layerScore(
              report,
              layer != null
                  ? SurveyLayer.fromJson(layer)
                  : SurveyLayer.structure,
            );
      return selectNarrative(
        narratives,
        type: type,
        layer: layer,
        score: score,
        language: localeCode,
      );
    }

    final data = ReportPdfData(
      userName: userName,
      reportDate: report.createdAt,
      totalScore: report.scoreTotal,
      scoreLevel: report.scoreLevel,
      scoreStructure: report.scoreStructure,
      scoreCulture: report.scoreCulture,
      scoreActivity: report.scoreActivity,
      bottleneckLayer: _bottleneckLayerLabel(report.bottleneckLayer, l10n),
      bottleneckNarrative: narrativeText(
        narrative('BOTTLENECK', layer: report.bottleneckLayer.toJson()),
      ),
      structureNarrative: narrativeText(narrative('LAYER', layer: 'STRUCTURE')),
      cultureNarrative: narrativeText(narrative('LAYER', layer: 'CULTURE')),
      activityNarrative: narrativeText(narrative('LAYER', layer: 'ACTIVITY')),
      scoreEsi: report.scoreEsi,
      scoreEnps: report.scoreEnps,
      locale: localeCode,
    );

    try {
      final bytes = await ReportPdfBuilder.build(data);
      final safeDate = report.createdAt.toIso8601String().substring(0, 10);
      await Printing.sharePdf(bytes: bytes, filename: 'report-$safeDate.pdf');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.reportPdfError))));
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  String _bottleneckLayerLabel(SurveyLayer layer, AppLocalizations l10n) =>
      switch (layer) {
        SurveyLayer.structure => l10n.reportLayerStructure,
        SurveyLayer.culture => l10n.reportLayerCulture,
        SurveyLayer.activity => l10n.reportLayerActivity,
        _ => '',
      };

  double _layerScore(CcReportFull report, SurveyLayer layer) => switch (layer) {
    SurveyLayer.structure => report.scoreStructure,
    SurveyLayer.culture => report.scoreCulture,
    SurveyLayer.activity => report.scoreActivity,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reportAsync = ref.watch(_reportProvider(widget.reportId));
    final narrativesAsync = ref.watch(narrativesProvider);

    // Determine if export is possible (both report and narratives loaded).
    final canExport =
        reportAsync.valueOrNull != null && narrativesAsync.valueOrNull != null;

    return Scaffold(
      backgroundColor: WrTokens.bgApp,
      appBar: AppBar(
        backgroundColor: WrTokens.bgApp,
        elevation: 0,
        leading: IconButton(
          icon: const WrNavCircle.close(),
          onPressed: () => context.go('/understand'),
        ),
        title: Text(wrKeepCompounds(l10n.reportTitle), style: WrTextStyles.hMedium),
        actions: [
          if (canExport)
            _isExporting
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WrTokens.accentCoral,
                      ),
                    ),
                  )
                : IconButton(
                    key: const Key('report_pdf_export'),
                    icon: Icon(
                      Icons.share_outlined,
                      color: WrTokens.accentNavy,
                    ),
                    tooltip: l10n.reportPdfExport,
                    onPressed: () =>
                        _exportPdf(reportAsync.value!, narrativesAsync.value!),
                  ),
        ],
      ),
      body: reportAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(wrKeepCompounds(AppLocalizations.of(context)!.surveyProcessingError)),
        ),
        data: (report) {
          if (report == null) {
            return Center(
              child: Text(wrKeepCompounds(l10n.surveyProcessingError), style: WrTextStyles.body),
            );
          }
          return narrativesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  wrKeepCompounds(l10n.surveyProcessingError),
                  style: WrTextStyles.body,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            data: (narratives) =>
                _ReportBody(report: report, narratives: narratives),
          );
        },
      ),
    );
  }
}

class _ReportBody extends ConsumerWidget {
  const _ReportBody({required this.report, required this.narratives});

  final CcReportFull report;
  final List<CcNarrative> narratives;

  CcNarrative? _narrative(
    String type, {
    String? layer,
    required String language,
  }) {
    return selectNarrative(
      narratives,
      type: type,
      layer: layer,
      score: type == 'TOTAL'
          ? report.scoreTotal
          : type == 'BOTTLENECK'
          ? _layerScore(report.bottleneckLayer)
          : _layerScore(
              layer != null
                  ? SurveyLayer.fromJson(layer)
                  : SurveyLayer.structure,
            ),
      language: language,
    );
  }

  double _layerScore(SurveyLayer layer) => switch (layer) {
    SurveyLayer.structure => report.scoreStructure,
    SurveyLayer.culture => report.scoreCulture,
    SurveyLayer.activity => report.scoreActivity,
    _ => 0,
  };

  String _narrativeText(CcNarrative n, String language) {
    if (language == 'en' && n.narrativeTextEn != null) {
      return n.narrativeTextEn!;
    }
    return n.narrativeText;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final localeCode = ref.watch(appLocaleProvider);
    final totalNarrative = _narrative('TOTAL', language: localeCode);
    final isPremium = report.scoreEsi != null || report.scoreEnps != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),

          // Total score header
          Center(
            child: Column(
              children: [
                Text(
                  wrKeepCompounds(report.scoreTotal.toStringAsFixed(1)),
                  style: WrTextStyles.dateTitle.copyWith(fontSize: 48),
                ),
                const SizedBox(height: 8),
                _ScoreLevelBadge(level: report.scoreLevel),
                if (totalNarrative != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    wrKeepCompounds(_narrativeText(totalNarrative, localeCode)),
                    textAlign: TextAlign.center,
                    style: WrTextStyles.body,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),

          // SCA Radar Chart (above per-layer cards)
          ScaRadarChart(
            structure: report.scoreStructure,
            culture: report.scoreCulture,
            activity: report.scoreActivity,
            l10n: l10n,
          ),
          const SizedBox(height: 16),

          // S / C / A layer cards
          _LayerCard(
            label: l10n.reportLayerStructure,
            score: report.scoreStructure,
            layer: 'STRUCTURE',
            reportId: report.id,
            narrative: _narrative(
              'LAYER',
              layer: 'STRUCTURE',
              language: localeCode,
            ),
            localeCode: localeCode,
          ),
          const SizedBox(height: 16),
          _LayerCard(
            label: l10n.reportLayerCulture,
            score: report.scoreCulture,
            layer: 'CULTURE',
            reportId: report.id,
            narrative: _narrative(
              'LAYER',
              layer: 'CULTURE',
              language: localeCode,
            ),
            localeCode: localeCode,
          ),
          const SizedBox(height: 16),
          _LayerCard(
            label: l10n.reportLayerActivity,
            score: report.scoreActivity,
            layer: 'ACTIVITY',
            reportId: report.id,
            narrative: _narrative(
              'LAYER',
              layer: 'ACTIVITY',
              language: localeCode,
            ),
            localeCode: localeCode,
          ),
          const SizedBox(height: 16),

          // Bottleneck card
          _BottleneckCard(
            report: report,
            narrative: _narrative(
              'BOTTLENECK',
              layer: report.bottleneckLayer.toJson(),
              language: localeCode,
            ),
            l10n: l10n,
            localeCode: localeCode,
          ),
          const SizedBox(height: 16),

          // Premium / Free sections
          if (isPremium) ...[
            _EsiCard(report: report, l10n: l10n),
            const SizedBox(height: 16),
            _EnpsCard(report: report, l10n: l10n),
            const SizedBox(height: 16),
            // AI-personalized narratives (VI only; static fallback on any error)
            _AiPersonalizedPremiumSection(
              report: report,
              localeCode: localeCode,
            ),
          ] else
            _PremiumUpsellCard(l10n: l10n),

          const SizedBox(height: 28),

          // CTA
          WrPillButton(
            label: l10n.reportActionPlanCta,
            onPressed: () => context.push('/survey/action-plan/${report.id}'),
            variant: WrPillVariant.coral,
          ),

          // Video report (available for all reports)
          const SizedBox(height: 12),
          WrPillButton(
            label: l10n.videoReportButton,
            onPressed: () => context.push('/survey/report/${report.id}/video'),
            variant: WrPillVariant.navy,
          ),

          // Roadmap link (premium reports only)
          if (isPremium) ...[
            const SizedBox(height: 12),
            WrPillButton(
              label: l10n.roadmapEntryLink,
              onPressed: () => context.push('/roadmap?report=${report.id}'),
              variant: WrPillVariant.navy,
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Score level badge
// ---------------------------------------------------------------------------

class _ScoreLevelBadge extends StatelessWidget {
  const _ScoreLevelBadge({required this.level});
  final ScoreLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (label, bg, fg) = switch (level) {
      ScoreLevel.high => (
        l10n.reportScoreLevelHigh,
        WrTokens.accentAquaSoft,
        WrTokens.accentAquaText,
      ),
      ScoreLevel.good => (
        l10n.reportScoreLevelGood,
        WrTokens.accentNavySoft,
        WrTokens.accentNavy,
      ),
      ScoreLevel.warning => (
        l10n.reportScoreLevelWarning,
        WrTokens.accentCoralSoft,
        WrTokens.accentCoral,
      ),
      ScoreLevel.critical => (
        l10n.reportScoreLevelCritical,
        WrTokens.destructive.withValues(alpha: 0.12),
        WrTokens.destructive,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        wrKeepCompounds(label),
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Layer card
// ---------------------------------------------------------------------------

class _LayerCard extends StatelessWidget {
  const _LayerCard({
    required this.label,
    required this.score,
    required this.layer,
    required this.reportId,
    this.narrative,
    required this.localeCode,
  });
  final String label;
  final double score;
  final String layer; // 'STRUCTURE' | 'CULTURE' | 'ACTIVITY'
  final String reportId;
  final CcNarrative? narrative;
  final String localeCode;

  String? get _narrativeText {
    if (narrative == null) return null;
    if (localeCode == 'en' && narrative!.narrativeTextEn != null) {
      return narrative!.narrativeTextEn;
    }
    return narrative!.narrativeText;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(wrKeepCompounds(label), style: WrTextStyles.hMedium),
              Text(wrKeepCompounds(score.toStringAsFixed(1)), style: WrTextStyles.hLarge),
            ],
          ),
          const SizedBox(height: 10),
          WrProgressTrack(value: score / 5.0, color: WrTokens.accentNavy),
          if (_narrativeText != null) ...[
            const SizedBox(height: 10),
            Text(wrKeepCompounds(_narrativeText!), style: WrTextStyles.body),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () =>
                  context.push('/survey/report/$reportId/layer/$layer'),
              child: Text(wrKeepCompounds(l10n.layerDetailViewDetail)),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottleneck card (WrCardDark)
// ---------------------------------------------------------------------------

class _BottleneckCard extends StatelessWidget {
  const _BottleneckCard({
    required this.report,
    required this.l10n,
    this.narrative,
    required this.localeCode,
  });
  final CcReportFull report;
  final AppLocalizations l10n;
  final CcNarrative? narrative;
  final String localeCode;

  String _layerLabel(SurveyLayer layer) => switch (layer) {
    SurveyLayer.structure => l10n.reportLayerStructure,
    SurveyLayer.culture => l10n.reportLayerCulture,
    SurveyLayer.activity => l10n.reportLayerActivity,
    _ => '',
  };

  String? get _narrativeText {
    if (narrative == null) return null;
    if (localeCode == 'en' && narrative!.narrativeTextEn != null) {
      return narrative!.narrativeTextEn;
    }
    return narrative!.narrativeText;
  }

  @override
  Widget build(BuildContext context) {
    return WrCardDark(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(l10n.reportBottleneckTitle.toUpperCase()),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.55,
              color: WrTokens.onDark.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            wrKeepCompounds(_layerLabel(report.bottleneckLayer)),
            style: WrTextStyles.hLarge.copyWith(color: WrTokens.onDark),
          ),
          if (_narrativeText != null) ...[
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(_narrativeText!),
              style: WrTextStyles.body.copyWith(
                color: WrTokens.onDark.withValues(alpha: 0.85),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ESI card (Premium)
// ---------------------------------------------------------------------------

class _EsiCard extends StatelessWidget {
  const _EsiCard({required this.report, required this.l10n});
  final CcReportFull report;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final esi = report.scoreEsi;
    if (esi == null) return const SizedBox.shrink();
    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrEyebrow(l10n.reportEsiTitle),
          const SizedBox(height: 12),
          Text(wrKeepCompounds(esi.toStringAsFixed(1)), style: WrTextStyles.hLarge),
          const SizedBox(height: 8),
          WrProgressTrack(value: esi / 5.0, color: WrTokens.accentAqua),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.push('/survey/report/${report.id}/esi'),
              child: Text(wrKeepCompounds(l10n.layerDetailViewDetail)),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// eNPS card (Premium)
// ---------------------------------------------------------------------------

class _EnpsCard extends ConsumerWidget {
  const _EnpsCard({required this.report, required this.l10n});
  final CcReportFull report;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enps = report.scoreEnps;
    if (enps == null) return const SizedBox.shrink();
    // Compute breakdown from responses at render time (web-canonical approach).
    final breakdownAsync = ref.watch(enpsBreakdownProvider(report.surveyId));
    final breakdown = breakdownAsync.valueOrNull;
    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrEyebrow(l10n.reportEnpsTitle),
          const SizedBox(height: 12),
          Text(wrKeepCompounds('$enps'), style: WrTextStyles.hLarge),
          const SizedBox(height: 8),
          if (breakdown != null)
            Text(
              wrKeepCompounds('${l10n.reportEnpsPromoter}: ${breakdown.promoters} · '
              '${l10n.reportEnpsPassive}: ${breakdown.passives} · '
              '${l10n.reportEnpsDetractor}: ${breakdown.detractors}'),
              style: WrTextStyles.body,
            )
          else
            Text(
              wrKeepCompounds('${l10n.reportEnpsPromoter} · ${l10n.reportEnpsPassive} · ${l10n.reportEnpsDetractor}'),
              style: WrTextStyles.body,
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Premium upsell card (Free)
// ---------------------------------------------------------------------------

class _PremiumUpsellCard extends StatelessWidget {
  const _PremiumUpsellCard({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: WrCard(
        padding: const EdgeInsets.all(20),
        child: Text(wrKeepCompounds(l10n.reportPremiumUpsell), style: WrTextStyles.body),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SCA Radar Chart
// ---------------------------------------------------------------------------

/// CustomPainter that draws a 3-axis triangular radar chart for S-C-A scores.
/// Matches the web Premium.tsx radar geometry: Structure=top, Culture=bottom-right,
/// Activity=bottom-left. Scale 0–5. Grid at levels 1–5.
class _ScaRadarPainter extends CustomPainter {
  const _ScaRadarPainter({required this.data});

  final ScaChartData data;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    // maxR: 40% of the shorter dimension, leaving room for labels.
    final maxR = math.min(size.width, size.height) * 0.40;

    // Axis angles: Structure=top (-π/2), Culture=bottom-right, Activity=bottom-left
    const angles = [
      -math.pi / 2,
      -math.pi / 2 + 2 * math.pi / 3,
      -math.pi / 2 + 4 * math.pi / 3,
    ];

    Offset axisPoint(int axis, double ratio) => Offset(
      cx + math.cos(angles[axis]) * maxR * ratio,
      cy + math.sin(angles[axis]) * maxR * ratio,
    );

    // --- Grid triangles (5 levels) ---
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = WrTokens.borderControl;

    for (int level = 1; level <= 5; level++) {
      final r = level / 5.0;
      final p0 = axisPoint(0, r);
      final p1 = axisPoint(1, r);
      final p2 = axisPoint(2, r);
      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();
      gridPaint.strokeWidth = level == 5 ? 1.5 : 0.8;
      canvas.drawPath(path, gridPaint);
    }

    // --- Axis lines ---
    final axisPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = WrTokens.borderControl;

    for (int i = 0; i < 3; i++) {
      final tip = axisPoint(i, 1.0);
      canvas.drawLine(Offset(cx, cy), tip, axisPaint);
    }

    // --- Data polygon ---
    final sP = axisPoint(0, data.structureRatio);
    final cP = axisPoint(1, data.cultureRatio);
    final aP = axisPoint(2, data.activityRatio);

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = WrTokens.accentCoralMotif.withValues(alpha: 0.18);

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..color = WrTokens.accentCoralMotif;

    final dataPath = Path()
      ..moveTo(sP.dx, sP.dy)
      ..lineTo(cP.dx, cP.dy)
      ..lineTo(aP.dx, aP.dy)
      ..close();

    canvas.drawPath(dataPath, fillPaint);
    canvas.drawPath(dataPath, strokePaint);

    // --- Data point circles ---
    final dotPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = WrTokens.accentCoralMotif;

    for (final pt in [sP, cP, aP]) {
      canvas.drawCircle(pt, 5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_ScaRadarPainter old) => old.data != data;
}

// ---------------------------------------------------------------------------
// AI-personalized premium narrative section (Phase 5 Task 4)
// ---------------------------------------------------------------------------
// Mirrors web's usePersonalizedContent pattern:
//   1. Read cc_ai_personalization_cache (via provider).
//   2. On cache miss, call ai-personalize edge function.
//   3. On ANY error / EN locale → show static default narratives silently.
// All three sections (model, reflection, relationship) are fetched in parallel.
// ---------------------------------------------------------------------------

class _AiPersonalizedPremiumSection extends ConsumerWidget {
  const _AiPersonalizedPremiumSection({
    required this.report,
    required this.localeCode,
  });

  final CcReportFull report;
  final String localeCode;

  AiPersonalizationScoreContext _scoreContext() {
    final bottleneck = switch (report.bottleneckLayer) {
      SurveyLayer.structure => 'STRUCTURE',
      SurveyLayer.culture => 'CULTURE',
      SurveyLayer.activity => 'ACTIVITY',
      _ => 'STRUCTURE',
    };
    final scoreLevel = switch (report.scoreLevel) {
      ScoreLevel.high => 'HIGH',
      ScoreLevel.good => 'GOOD',
      ScoreLevel.warning => 'WARNING',
      ScoreLevel.critical => 'CRITICAL',
    };
    return AiPersonalizationScoreContext(
      structure: report.scoreStructure,
      culture: report.scoreCulture,
      activity: report.scoreActivity,
      total: report.scoreTotal,
      esi: report.scoreEsi ?? 0,
      bottleneck: bottleneck,
      scoreLevel: scoreLevel,
    );
  }

  // Minimal static defaults (plain strings — not localized here because the
  // AI section is VI-only; EN locale skips this widget entirely via provider).
  static const _defaultModel = <String, String>{
    'quote': '',
    'intro': '',
    'structure_desc': '',
    'culture_desc': '',
    'activity_desc': '',
  };

  static const _defaultReflection = <String, String>{
    'intro': '',
    'item1_desc': '',
    'item2_desc': '',
    'item3_desc': '',
    'pauses_intro': '',
    'pause1': '',
    'pause2': '',
    'pause3': '',
  };

  static const _defaultRelationship = <String, String>{
    'header_quote': '',
    'misconception_text': '',
    'misconception_quote': '',
    'asset1_desc': '',
    'asset2_desc': '',
    'asset3_desc': '',
    'asset4_desc': '',
    'asset5_desc': '',
    'closing_quote': '',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    // EN locale → skip AI section entirely (matches web behavior).
    if (localeCode != 'vi') return const SizedBox.shrink();

    // Gate on cc_profiles settling before invoking AI.
    // The ai-personalize edge function caches its result server-side keyed by
    // (report_id, section). Invoking while the profile is still loading would
    // cache an all-null userContext permanently for this report.
    // Wait for data OR error before watching aiPersonalizationProvider.
    // Raw DB enum values are sent as-is (e.g. "staff", "less_6m") — same as web.
    final profileAsync = ref.watch(ccProfileProvider);
    if (profileAsync.isLoading) {
      // Profile not settled yet — show the same "personalizing" indicator and
      // do NOT watch aiPersonalizationProvider (avoids premature invocation).
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: WrTokens.accentCoral,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              wrKeepCompounds(l10n.reportAiPersonalizingLabel),
              style: WrTextStyles.body.copyWith(
                color: WrTokens.textSecondary,
              ),
            ),
          ],
        ),
      );
    }
    // Profile settled (data or error) — build userCtx. On error, all fields are
    // null; the AI section still runs but without personalisation context.
    final ccProfile = profileAsync.valueOrNull;
    final userCtx = AiPersonalizationUserContext(
      position: ccProfile?['position'] as String?,
      tenure: ccProfile?['company_tenure'] as String?,
      department: ccProfile?['department'] as String?,
    );
    final scoreCtx = _scoreContext();

    final modelArgs = (
      reportId: report.id,
      section: 'model',
      userContext: userCtx,
      scoreContext: scoreCtx,
      defaultContent: _defaultModel,
      locale: localeCode,
    );
    final reflectionArgs = (
      reportId: report.id,
      section: 'reflection',
      userContext: userCtx,
      scoreContext: scoreCtx,
      defaultContent: _defaultReflection,
      locale: localeCode,
    );
    final relationshipArgs = (
      reportId: report.id,
      section: 'relationship',
      userContext: userCtx,
      scoreContext: scoreCtx,
      defaultContent: _defaultRelationship,
      locale: localeCode,
    );

    final modelAsync = ref.watch(aiPersonalizationProvider(modelArgs));
    final reflectionAsync = ref.watch(
      aiPersonalizationProvider(reflectionArgs),
    );
    final relationshipAsync = ref.watch(
      aiPersonalizationProvider(relationshipArgs),
    );

    // Show a single loading indicator while any section is still resolving.
    final anyLoading =
        modelAsync.isLoading ||
        reflectionAsync.isLoading ||
        relationshipAsync.isLoading;

    if (anyLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: WrTokens.accentCoral,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              wrKeepCompounds(l10n.reportAiPersonalizingLabel),
              style: WrTextStyles.body.copyWith(
                color: WrTokens.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    // Extract data — null on error or EN locale (already guarded above).
    final modelData = modelAsync.valueOrNull;
    final reflectionData = reflectionAsync.valueOrNull;
    final relationshipData = relationshipAsync.valueOrNull;

    // If all three returned null (AI unavailable / all errors) → nothing to show.
    if (modelData == null &&
        reflectionData == null &&
        relationshipData == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (modelData != null) ...[
          _AiSectionCard(
            title: l10n.reportAiModelSectionTitle,
            content: _buildModelContent(modelData),
          ),
          const SizedBox(height: 16),
        ],
        if (reflectionData != null) ...[
          _AiSectionCard(
            title: l10n.reportAiReflectionSectionTitle,
            content: _buildReflectionContent(reflectionData),
          ),
          const SizedBox(height: 16),
        ],
        if (relationshipData != null) ...[
          _AiSectionCard(
            title: l10n.reportAiRelationshipSectionTitle,
            content: _buildRelationshipContent(relationshipData),
          ),
        ],
      ],
    );
  }

  List<String> _buildModelContent(Map<String, dynamic> data) {
    final c = AiModelContent.fromJson(data);
    return [
      if (c.quote.isNotEmpty) c.quote,
      if (c.intro.isNotEmpty) c.intro,
      if (c.structureDesc.isNotEmpty) c.structureDesc,
      if (c.cultureDesc.isNotEmpty) c.cultureDesc,
      if (c.activityDesc.isNotEmpty) c.activityDesc,
    ];
  }

  List<String> _buildReflectionContent(Map<String, dynamic> data) {
    final c = AiReflectionContent.fromJson(data);
    return [
      if (c.intro.isNotEmpty) c.intro,
      if (c.item1Desc.isNotEmpty) c.item1Desc,
      if (c.item2Desc.isNotEmpty) c.item2Desc,
      if (c.item3Desc.isNotEmpty) c.item3Desc,
      if (c.pausesIntro.isNotEmpty) c.pausesIntro,
      if (c.pause1.isNotEmpty) c.pause1,
      if (c.pause2.isNotEmpty) c.pause2,
      if (c.pause3.isNotEmpty) c.pause3,
    ];
  }

  List<String> _buildRelationshipContent(Map<String, dynamic> data) {
    final c = AiRelationshipContent.fromJson(data);
    return [
      if (c.headerQuote.isNotEmpty) c.headerQuote,
      if (c.misconceptionText.isNotEmpty) c.misconceptionText,
      if (c.misconceptionQuote.isNotEmpty) c.misconceptionQuote,
      if (c.asset1Desc.isNotEmpty) c.asset1Desc,
      if (c.asset2Desc.isNotEmpty) c.asset2Desc,
      if (c.asset3Desc.isNotEmpty) c.asset3Desc,
      if (c.asset4Desc.isNotEmpty) c.asset4Desc,
      if (c.asset5Desc.isNotEmpty) c.asset5Desc,
      if (c.closingQuote.isNotEmpty) c.closingQuote,
    ];
  }
}

/// Simple card that renders an AI section title + a list of text paragraphs.
class _AiSectionCard extends StatelessWidget {
  const _AiSectionCard({required this.title, required this.content});

  final String title;
  final List<String> content;

  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) return const SizedBox.shrink();
    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrEyebrow(title),
          const SizedBox(height: 12),
          ...content.map(
            (text) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(wrKeepCompounds(text), style: WrTextStyles.body),
            ),
          ),
        ],
      ),
    );
  }
}

/// Radar chart CustomPainter — draws a 3-axis triangular radar chart for S-C-A scores.
class ScaRadarChart extends StatelessWidget {
  const ScaRadarChart({
    super.key,
    required this.structure,
    required this.culture,
    required this.activity,
    required this.l10n,
  });

  final double structure;
  final double culture;
  final double activity;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final data = ScaChartData.fromScores(
      structure: structure,
      culture: culture,
      activity: activity,
    );

    if (!data.hasData) return const SizedBox.shrink();

    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrEyebrow(l10n.reportScaChartTitle),
          const SizedBox(height: 16),
          SizedBox(
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  painter: _ScaRadarPainter(data: data),
                  size: const Size(double.infinity, 260),
                  child: const SizedBox.expand(),
                ),
                // Structure label: top center
                Positioned(
                  top: 4,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      Text(
                        wrKeepCompounds(l10n.reportLayerStructure),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: WrTokens.textPrimary,
                        ),
                      ),
                      Text(
                        wrKeepCompounds(structure.toStringAsFixed(1)),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: WrTokens.accentCoral,
                        ),
                      ),
                    ],
                  ),
                ),
                // Culture label: bottom-right
                Positioned(
                  bottom: 4,
                  right: 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        wrKeepCompounds(l10n.reportLayerCulture),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: WrTokens.textPrimary,
                        ),
                      ),
                      Text(
                        wrKeepCompounds(culture.toStringAsFixed(1)),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: WrTokens.accentCoral,
                        ),
                      ),
                    ],
                  ),
                ),
                // Activity label: bottom-left
                Positioned(
                  bottom: 4,
                  left: 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wrKeepCompounds(l10n.reportLayerActivity),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: WrTokens.textPrimary,
                        ),
                      ),
                      Text(
                        wrKeepCompounds(activity.toStringAsFixed(1)),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: WrTokens.accentCoral,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
