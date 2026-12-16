import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/survey_models.dart';
import '../../../core/theme/wr_theme.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../l10n/app_localizations.dart';
import '../survey_providers.dart';
import '../../../core/l10n/wr_tr.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

class ActionPlanScreen extends ConsumerWidget {
  const ActionPlanScreen({super.key, required this.reportId});
  final String reportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final typeAsync = ref.watch(surveyTypeProvider);

    return Scaffold(
      backgroundColor: WrTokens.bgApp,
      appBar: AppBar(
        backgroundColor: WrTokens.bgApp,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: WrTokens.accentNavy),
          onPressed: () => context.pop(),
        ),
        title: Text(wrKeepCompounds(l10n.actionPlanTitle), style: WrTextStyles.hMedium),
      ),
      body: typeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(wrKeepCompounds(AppLocalizations.of(context)!.surveyProcessingError)),
        ),
        data: (type) => _ActionPlanBody(reportId: reportId, surveyType: type),
      ),
    );
  }
}

class _ActionPlanBody extends ConsumerWidget {
  const _ActionPlanBody({required this.reportId, required this.surveyType});
  final String reportId;
  final SurveyType surveyType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final planAsync = ref.watch(actionPlanProvider(surveyType));
    final progressAsync = ref.watch(actionProgressProvider);

    return planAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(wrKeepCompounds(l10n.surveyProcessingError))),
      data: (phases) => progressAsync.when(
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
        data: (progress) {
          // Init the optimistic notifier with fetched progress
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref
                .read(actionProgressNotifierProvider(reportId).notifier)
                .init(progress);
          });
          return _PlanList(phases: phases, reportId: reportId, l10n: l10n);
        },
      ),
    );
  }
}

class _PlanList extends ConsumerWidget {
  const _PlanList({
    required this.phases,
    required this.reportId,
    required this.l10n,
  });
  final List<ActionPlanPhase> phases;
  final String reportId;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(actionProgressNotifierProvider(reportId));

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 80),
      itemCount: phases.length,
      separatorBuilder: (_, __) => const SizedBox(height: 24),
      itemBuilder: (context, i) {
        final phase = phases[i];
        return _PhaseCard(
          phase: phase,
          progress: progress,
          reportId: reportId,
          l10n: l10n,
          ref: ref,
        );
      },
    );
  }
}

class _PhaseCard extends StatelessWidget {
  const _PhaseCard({
    required this.phase,
    required this.progress,
    required this.reportId,
    required this.l10n,
    required this.ref,
  });

  final ActionPlanPhase phase;
  final Map<String, bool> progress;
  final String reportId;
  final AppLocalizations l10n;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WrEyebrow(l10n.actionPlanDay(phase.day)),
        const SizedBox(height: 8),
        Text(wrKeepCompounds(trDb(phase.titleVi, phase.titleEn)), style: WrTextStyles.hMedium),
        if (phase.reflectionQuestion != null) ...[
          const SizedBox(height: 8),
          Text(
            wrKeepCompounds('${l10n.actionPlanReflection}: ${phase.reflectionQuestion}'),
            style: WrTextStyles.body,
          ),
        ],
        const SizedBox(height: 12),
        ...phase.tasks.map((task) {
          final completed = progress[task.id] ?? false;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () {
                ref
                    .read(actionProgressNotifierProvider(reportId).notifier)
                    .toggle(task.id, !completed);
              },
              child: Row(
                children: [
                  Icon(
                    completed
                        ? Icons.check_circle_outlined
                        : Icons.radio_button_unchecked,
                    color: completed ? WrTokens.accentAquaText : WrTokens.textMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      wrKeepCompounds(task.label),
                      // Xong rồi thì dấu tick nói đủ, không gạch ngang chữ
                      // (yêu cầu 05/08).
                      style: WrTextStyles.body.copyWith(
                        color: completed ? WrTokens.textMuted : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
