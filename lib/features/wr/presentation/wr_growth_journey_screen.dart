// Nhật ký thực hành — ảnh 21, 22, 43 theo `rules/display.json` → `practice_log`.
//
// Khối trên: "Tâm thế đang hình thành" (cần >= 3 lần thử trên >= 2 chủ đề).
// Khối dưới: danh sách chủ đề thu gọn sẵn, mở nhiều thẻ cùng lúc được, sắp
// mới nhất trước, chủ đề đủ 4 bước xuống cuối kèm nhãn "Đã đủ 4 bước", tối đa
// 5 + `WrListMoreButton`, ô tìm chỉ hiện khi > 5 chủ đề, chưa có chủ đề hiện
// `WrEmptyCard` (ảnh 43).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_practice_v47.dart';
import '../../../core/logic/wr_skill_formation.dart'
    show kPracticeMaintainedBehavior;
import '../../../core/models/wr_content.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_small_button.dart';
import '../growth_providers.dart';
import 'wr_skill_moment.dart';

class WrGrowthJourneyScreen extends ConsumerStatefulWidget {
  const WrGrowthJourneyScreen({super.key});

  @override
  ConsumerState<WrGrowthJourneyScreen> createState() =>
      _WrGrowthJourneyScreenState();
}

class _WrGrowthJourneyScreenState extends ConsumerState<WrGrowthJourneyScreen> {
  final Set<String> _openIds = {};
  final _search = TextEditingController();
  String? _stanceFeedback;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themes = ref.watch(practiceThemesProvider).valueOrNull ?? const [];
    final enrollments =
        ref.watch(practiceEnrollmentsProvider).valueOrNull ?? const [];
    final events =
        ref.watch(practiceMemoryEventsProvider).valueOrNull ?? const [];
    final notes = ref.watch(practiceStepNotesProvider).valueOrNull ?? const {};
    final stance = buildStanceObservation(
      events: events,
      notes: notes.values.toList(),
    );

    final themeById = {for (final t in themes) t.themeId: t};
    final items = <(PracticeTheme, PracticeEnrollment)>[];
    for (final e in enrollments) {
      final t = themeById[e.themeId];
      if (t != null) items.add((t, e));
    }

    // Sắp mới nhất trước; chủ đề đã đủ 4 bước xuống cuối danh sách.
    items.sort((a, b) {
      final aDone = a.$2.completedSteps.length >= kPracticeStageCount ||
          a.$2.completedAt != null;
      final bDone = b.$2.completedSteps.length >= kPracticeStageCount ||
          b.$2.completedAt != null;
      if (aDone != bDone) return aDone ? 1 : -1;
      final sa = a.$2.startedAt;
      final sb = b.$2.startedAt;
      if (sa == null && sb == null) return 0;
      if (sa == null) return 1;
      if (sb == null) return -1;
      return sb.compareTo(sa);
    });

    final q = _search.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? items
        : items.where((x) => x.$1.title.toLowerCase().contains(q)).toList();

    return WrDetailScaffold(
      art: WrHeroArt.act,
      backLabel: tr('Phát triển', 'Develop'),
      eyebrow: tr('Nhật ký thực hành', 'Practice log'),
      title: tr('Nhật ký thực hành', 'Practice log'),
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Những lần thử trong công việc thật.',
              'Experiments in real work.',
            ),
          ),
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),
        _StanceCard(
          stance: stance,
          feedback: _stanceFeedback,
          onFeedback: (v) => setState(() => _stanceFeedback = v),
        ),
        const SizedBox(height: 20),
        if (items.isEmpty)
          WrEmptyCard(
            key: const Key('wr_growth_journey_empty'),
            body: tr(
              'Chưa có chủ đề nào để ghi nhật ký. Nhật ký thực hành mở ra khi bạn có chủ đề đang thử.',
              'No themes to log yet. The practice log opens once you have a theme you are trying.',
            ),
            motif: WrMotifKind.ring,
            subtle: true,
          )
        else ...[
          Text(
            wrKeepCompounds(
              tr('Những cách bạn đã thử', 'Ways you have tried'),
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: WrTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          if (items.length > kWrListMax) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: WrTokens.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: WrTokens.borderControl),
              ),
              child: TextField(
                key: const Key('wr_growth_journey_search'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: TextStyle(fontSize: 15, color: WrTokens.textPrimary),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: tr('Tìm chủ đề', 'Search themes'),
                  hintStyle: TextStyle(fontSize: 15, color: WrTokens.textMuted),
                  icon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: WrTokens.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (filtered.isEmpty)
            Text(
              wrKeepCompounds(
                tr(
                  'Không có chủ đề nào khớp với từ bạn tìm.',
                  'No themes match your search.',
                ),
              ),
              style: TextStyle(fontSize: 15, color: WrTokens.textSecondary),
            )
          else
            WrCappedList<(PracticeTheme, PracticeEnrollment)>(
              items: filtered,
              noun: 'chủ đề',
              nounEn: 'themes',
              itemBuilder: (context, pair, _) {
                final theme = pair.$1;
                final enrollment = pair.$2;
                final themeEvents = [
                  for (final ev in events)
                    if (ev.themeId == theme.themeId &&
                        (ev.behavior == kPracticeMaintainedBehavior ||
                            ev.behavior == 'practice_step_done'))
                      ev,
                ]..sort((a, b) {
                    final da = a.createdAt;
                    final db = b.createdAt;
                    if (da == null && db == null) return 0;
                    if (da == null) return 1;
                    if (db == null) return -1;
                    return db.compareTo(da);
                  });
                final open = _openIds.contains(theme.themeId);
                return _LogThemeCard(
                  theme: theme,
                  enrollment: enrollment,
                  tries: themeEvents,
                  expanded: open,
                  onToggle: () => setState(() {
                    if (open) {
                      _openIds.remove(theme.themeId);
                    } else {
                      _openIds.add(theme.themeId);
                    }
                  }),
                );
              },
            ),
        ],
      ],
    );
  }
}

class _StanceCard extends StatelessWidget {
  const _StanceCard({
    required this.stance,
    required this.feedback,
    required this.onFeedback,
  });

  final String? stance;
  final String? feedback;
  final ValueChanged<String> onFeedback;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(
              tr('Tâm thế đang hình thành', 'A stance taking shape'),
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: WrTokens.accentCoral,
            ),
          ),
          const SizedBox(height: 8),
          if (stance == null)
            WrParagraph(
              tr(
                'Phần này cần ít nhất ba lần thử, trải trên hai chủ đề khác nhau, mới đọc được. Chưa đủ thì để trống còn hơn đoán.',
                'This section needs at least three tries across two themes to read. Better to leave it quiet than guess.',
              ),
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            )
          else ...[
            WrParagraph(
              stance!,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textPrimary,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 12),
            if (feedback != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: WrTokens.bgSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: WrTokens.borderControl),
                ),
                child: Text(
                  wrKeepCompounds(
                    feedback == 'yes'
                        ? tr(
                            'Đã ghi nhận. Những lần thử tới sẽ được đọc tiếp từ đây.',
                            'Noted. Future tries will build from here.',
                          )
                        : tr(
                            'Đã ghi nhận. Bản đọc này được giữ nguyên và đọc lại sau vài lần nhìn lại nữa.',
                            'Noted. This reading is kept and revisited after a few more reflections.',
                          ),
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    color: WrTokens.textSecondary,
                    height: 1.5,
                  ),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: WrSmallButton(
                      kind: WrSmallButtonKind.ghost,
                      label: tr('Đúng với mình', 'Fits me'),
                      onTap: () => onFeedback('yes'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: WrSmallButton(
                      kind: WrSmallButtonKind.ghost,
                      label: tr('Chưa đúng lắm', 'Not quite'),
                      onTap: () => onFeedback('no'),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _LogThemeCard extends ConsumerWidget {
  const _LogThemeCard({
    required this.theme,
    required this.enrollment,
    required this.tries,
    required this.expanded,
    required this.onToggle,
  });

  final PracticeTheme theme;
  final PracticeEnrollment enrollment;
  final List<CareerMemoryEvent> tries;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done4 =
        enrollment.completedSteps.length >= kPracticeStageCount ||
        enrollment.completedAt != null;
    final options = step3OptionsFor(theme);
    final chosen = findPracticeOption(options, enrollment.pendingChoice);
    final subtitleParts = <String>[
      tr(
        '${tries.length} lần thử trong công việc thật',
        '${tries.length} tries in real work',
      ),
      if (chosen != null) tr('Đang chọn: ${chosen.title}', 'Chosen: ${chosen.title}'),
    ];

    return WrCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            wrKeepCompounds(theme.title),
                            style: TextStyle(
                              fontFamily: 'Lora',
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: WrTokens.textTitle,
                              height: 1.35,
                            ),
                          ),
                          if (done4)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: WrTokens.accentAquaSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                wrKeepCompounds(
                                  tr('Đã đủ 4 bước', '4 steps done'),
                                ),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: WrTokens.accentAquaText,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        wrKeepCompounds(subtitleParts.join(' · ')),
                        style: TextStyle(
                          fontSize: 13,
                          color: WrTokens.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: WrTokens.textMuted,
                ),
              ],
            ),
          ),
          if (expanded) ...[
            const SizedBox(height: 14),
            if (tries.isEmpty)
              Text(
                wrKeepCompounds(
                  tr('Chưa có lần thử nào.', 'No tries recorded yet.'),
                ),
                style: TextStyle(fontSize: 14, color: WrTokens.textSecondary),
              )
            else
              WrCappedList<CareerMemoryEvent>(
                items: tries,
                noun: 'lần thử',
                nounEn: 'tries',
                gap: 10,
                itemBuilder: (context, ev, _) => _TryTimelineItem(event: ev),
              ),
            const SizedBox(height: 12),
            WrSmallButton(
              kind: WrSmallButtonKind.ghost,
              label: tr('Ghi nhận một lần thử', 'Log a try'),
              onTap: () {
                if (enrollment.completedAt != null || done4) {
                  logPracticeMaintained(
                    context: context,
                    ref: ref,
                    theme: theme,
                  );
                } else {
                  context.push('/wr/growth/theme/${theme.themeId}');
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _TryTimelineItem extends StatelessWidget {
  const _TryTimelineItem({required this.event});

  final CareerMemoryEvent event;

  @override
  Widget build(BuildContext context) {
    final d = event.createdAt;
    final when = d == null
        ? tr('Gần đây', 'Recently')
        : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, right: 10),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: WrTokens.accentNavy,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: WrTokens.bgSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: WrTokens.borderControl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wrKeepCompounds(when),
                  style: TextStyle(fontSize: 12.5, color: WrTokens.textMuted),
                ),
                const SizedBox(height: 3),
                Text(
                  wrKeepCompounds(
                    event.reflectionText?.trim().isNotEmpty == true
                        ? event.reflectionText!
                        : tr('Đã thử trong công việc', 'Tried in real work'),
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
                    color: WrTokens.textPrimary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
