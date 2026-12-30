// Một chủ đề thực hành: tấm "Thực hành 4 bước", bản mẫu v586 `openTheme`.
//
// Tên chủ đề → "Dựa trên N ghi chép" → bốn thẻ bước → "Bàn với Người đồng
// hành". Bước đã xong hiện chữ người dùng ghi (hoặc "Đã thử"), bước đang làm mở
// sẵn câu hỏi và ô ghi, bước chưa tới chỉ hiện tên.
//
// Đi hết bốn bước thì chủ đề tự sang "Đang duy trì" và tấm này đổi thành "Một
// cột mốc mới". Cả bốn bước miễn phí: `rules/premium.json` chỉ giới hạn số chủ
// đề đang thử cùng lúc.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_practice_v47.dart';
import '../../../core/logic/wr_relative_day.dart';
import '../../../core/logic/wr_story_practice.dart';
import '../../../core/models/wr_episode.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/models/wr_mood_content.dart' show PracticeStepNote;
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_small_button.dart';
import '../../../core/widgets/wr_voice_field.dart';
import '../growth_providers.dart';
import '../wr_providers.dart';
import 'wr_practice_note_sheet.dart';
import 'wr_practice_step_completion.dart';

class WrPracticeThemeScreen extends ConsumerStatefulWidget {
  const WrPracticeThemeScreen({super.key, required this.themeId});

  final String themeId;

  @override
  ConsumerState<WrPracticeThemeScreen> createState() =>
      _WrPracticeThemeScreenState();
}

class _WrPracticeThemeScreenState extends ConsumerState<WrPracticeThemeScreen> {
  /// Chữ đang ghi ở bước đang làm.
  final _note = TextEditingController();

  /// Vừa đi hết bốn bước ở lần mở này: hiện "Một cột mốc mới".
  bool _finished = false;

  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _complete({
    required PracticeTheme theme,
    required PracticeEnrollment enrollment,
    required PracticeStep step,
    required List<PracticeStep> steps,
    String? choice,
  }) async {
    if (_busy) return;
    final note = _note.text.trim();
    setState(() => _busy = true);
    try {
      final done = await completePracticeStep(
        context: context,
        ref: ref,
        theme: theme,
        enrollment: enrollment,
        stepId: step.stepId,
        allSteps: steps,
        presetNote: note.isEmpty
            ? const PracticeNoteResult(action: PracticeNoteAction.skip)
            : PracticeNoteResult(
                action: PracticeNoteAction.saveWithNote,
                note: note,
              ),
        choice: choice,
      );
      if (done == null || !mounted) return;
      _note.clear();
      final last = practiceAllDone(
        steps: steps,
        completed: [...enrollment.completedSteps, step.stepId],
      );
      // Đã ở phần duy trì từ trước (bản cũ khép chủ đề sau ba bước) thì không
      // ghi cột mốc lần thứ hai. Không ghi được thì thẻ "Đưa vào phần duy trì"
      // ở dưới cho thử lại.
      if (last && enrollment.completedAt == null) {
        final ok = await movePracticeThemeToKeep(
          ref: ref,
          theme: theme,
          enrollment: enrollment,
        );
        if (ok && mounted) setState(() => _finished = true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _moveToKeep(
    PracticeTheme theme,
    PracticeEnrollment enrollment,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await movePracticeThemeToKeep(
        ref: ref,
        theme: theme,
        enrollment: enrollment,
      );
      if (!mounted) return;
      if (ok) {
        setState(() => _finished = true);
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(
                tr(
                  'Chưa ghi nhận được. Thử lại.',
                  'Could not save it. Try again.',
                ),
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openOptions() => context.push('/wr/practice-options/${widget.themeId}');

  @override
  Widget build(BuildContext context) {
    final themes = ref.watch(practiceThemesProvider).valueOrNull ?? const [];
    final enrollments =
        ref.watch(practiceEnrollmentsProvider).valueOrNull ?? const [];
    final notes =
        ref.watch(practiceStepNotesProvider).valueOrNull ??
        const <String, PracticeStepNote>{};
    final stepsAsync = ref.watch(practiceStepsProvider(widget.themeId));

    final theme = themes.where((t) => t.themeId == widget.themeId).firstOrNull;
    final enrollment = enrollments
        .where((e) => e.themeId == widget.themeId)
        .firstOrNull;

    if (theme == null) {
      return _Shell(
        children: [
          Text(
            wrKeepCompounds(tr('Không tìm thấy chủ đề', 'Theme not found')),
            style: _h1Style(),
          ),
          const SizedBox(height: 8),
          Text(
            wrKeepCompounds(
              tr(
                'Chủ đề này không còn nữa. Quay lại tab Phát triển để chọn chủ đề khác.',
                'This theme is gone. Go back to the Grow tab and pick another.',
              ),
            ),
            key: const Key('wr_practice_theme_gone'),
            style: _mutedStyle(),
          ),
        ],
      );
    }

    if (_finished) return const _Shell(children: [_NewMilestone()]);

    final steps = (stepsAsync.valueOrNull ?? const <PracticeStep>[]).toList()
      ..sort((a, b) => a.stepOrder.compareTo(b.stepOrder));
    final practiceOptions = ref.watch(wrPracticeOptionsProvider).valueOrNull;
    final completed = enrollment?.completedSteps ?? const <String>[];
    final current = steps.indexWhere((s) => !completed.contains(s.stepId));
    final options = step3OptionsFor(theme, practiceOptions: practiceOptions);
    final step3 = steps.where((s) => s.stepOrder == 3).firstOrNull;
    final chosen =
        findPracticeOption(options, enrollment?.pendingChoice) ??
        findPracticeOption(options, notes[step3?.stepId]?.choice);

    final evidence = themeEvidence(
      theme: theme,
      episodes: ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [],
      situations: ref.watch(wrSituationsProvider).valueOrNull ?? const [],
    );

    return _Shell(
      children: [
        Text(wrKeepCompounds(theme.title), style: _h1Style()),
        if (evidence.isNotEmpty) _EvidenceBlock(episodes: evidence),
        const SizedBox(height: 12),
        if (steps.isEmpty)
          Text(
            wrKeepCompounds(
              tr(
                'Chủ đề này chưa có bước nào.',
                'This theme has no steps yet.',
              ),
            ),
            style: _mutedStyle(),
          )
        else
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildStep(
              theme: theme,
              enrollment: enrollment,
              steps: steps,
              index: i,
              isDone: completed.contains(steps[i].stepId),
              isCurrent: i == current,
              note: notes[steps[i].stepId]?.note.trim() ?? '',
              chosen: chosen,
            ),
          ],

        // Đi hết bốn bước mà chưa sang duy trì: lần ghi trước hỏng, hoặc chủ đề
        // làm xong ở bản cũ.
        if (enrollment != null &&
            enrollment.completedAt == null &&
            practiceAllDone(steps: steps, completed: completed)) ...[
          const SizedBox(height: 12),
          WrSmallButton(
            key: const Key('wr_practice_move_to_keep'),
            label: tr('Đưa vào phần duy trì', 'Move into upkeep'),
            onTap: _busy ? null : () => _moveToKeep(theme, enrollment),
          ),
        ],

        const SizedBox(height: 16),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          key: const Key('wr_practice_theme_ask'),
          onTap: () => context.push(
            '/wr/ask',
            extra: tr(
              'Mình muốn bàn về chủ đề “${theme.title}”.',
              'I want to talk about the theme “${theme.title}”.',
            ),
          ),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  wrKeepCompounds(
                    tr(
                      'Bàn với Người đồng hành về chủ đề này →',
                      'Talk with the Companion about this theme →',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentNavy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep({
    required PracticeTheme theme,
    required PracticeEnrollment? enrollment,
    required List<PracticeStep> steps,
    required int index,
    required bool isDone,
    required bool isCurrent,
    required String note,
    required PracticeMentorOption? chosen,
  }) {
    final step = steps[index];
    final isChoose = step.stepOrder == 3;
    final name = practiceStageLabel(step.stepOrder) ?? step.title;
    final question = practiceStepQuestion(step.stepOrder) ?? step.content;
    final canAct = enrollment != null;

    return Container(
      key: Key('wr_practice_step_${step.stepId}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WrTokens.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent ? WrTokens.accentAquaText : WrTokens.borderControl,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            wrKeepCompounds('${index + 1}. $name${isDone ? ' ✓' : ''}'),
            style: _mutedStyle().copyWith(fontWeight: FontWeight.w700),
          ),
          if (isDone) ...[
            const SizedBox(height: 4),
            Text(
              wrKeepCompounds(
                note.isNotEmpty
                    ? note
                    : isChoose && chosen != null
                    ? chosen.title
                    : tr('Đã thử', 'Tried'),
              ),
              style: _mutedStyle(),
            ),
          ] else if (isCurrent) ...[
            if (question != null) ...[
              const SizedBox(height: 4),
              Text(wrKeepCompounds(question), style: _mutedStyle()),
            ],
            if (isChoose) ...[
              const SizedBox(height: 6),
              _ChoiceLine(
                chosen: chosen?.title,
                onOpen: canAct ? _openOptions : null,
              ),
            ],
            if (canAct) ...[
              const SizedBox(height: 12),
              WrVoiceField(
                fieldKey: const Key('wr_practice_note_field'),
                controller: _note,
                hintText: tr(
                  'Ghi lại, hoặc chỉ đánh dấu đã thử',
                  'Write it down, or just mark it as tried',
                ),
                minLines: 3,
                maxLines: 6,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 12),
              WrSmallButton(
                key: Key('wr_practice_step_done_${step.stepId}'),
                kind: _note.text.trim().isEmpty
                    ? WrSmallButtonKind.ghost
                    : WrSmallButtonKind.primary,
                label: tr('Mình đã thử bước này', 'I tried this step'),
                onTap: _busy
                    ? null
                    : () => _complete(
                        theme: theme,
                        enrollment: enrollment,
                        step: step,
                        steps: steps,
                        choice: isChoose ? chosen?.title : null,
                      ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Khung tấm trượt 4 bước (ảnh 20).
class _Shell extends StatelessWidget {
  const _Shell({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: WrSheetFrame(
        avoidKeyboard: true,
        label: tr('Thực hành 4 bước', '4-step practice'),
        closeLabel: tr('Đóng', 'Close'),
        onClose: () =>
            context.canPop() ? context.pop() : context.go('/wr/growth'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [const SizedBox(height: 8), ...children],
        ),
      ),
    );
  }
}

/// "Dựa trên N ghi chép ▾" (bản mẫu v574 `openTheme`): mở ra là những ghi nhận
/// của người dùng đứng sau chủ đề, bấm vào để đọc lại.
class _EvidenceBlock extends StatefulWidget {
  const _EvidenceBlock({required this.episodes});

  final List<ReflectionEpisode> episodes;

  @override
  State<_EvidenceBlock> createState() => _EvidenceBlockState();
}

class _EvidenceBlockState extends State<_EvidenceBlock> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final n = widget.episodes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          key: const Key('wr_practice_evidence'),
          onPressed: () => setState(() => _open = !_open),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 44),
            foregroundColor: WrTokens.accentNavy,
          ),
          child: Text(
            wrKeepCompounds(
              '${tr('Dựa trên $n ghi chép', 'Based on $n entries')} '
              '${_open ? '▴' : '▾'}',
            ),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
        if (_open)
          WrCappedList<ReflectionEpisode>(
            items: widget.episodes,
            noun: 'ghi chép',
            nounEn: 'entries',
            gap: 4,
            itemBuilder: (context, e, _) {
              final text = storyText(e);
              final at = (e.closedAt ?? e.updatedAt ?? e.openedAt)?.toLocal();
              return InkWell(
                onTap: e.id == null
                    ? null
                    : () => context.push('/wr/episode/${e.id}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (at != null)
                              Text(
                                wrKeepCompounds(wrRelativeDay(at)),
                                style: _tinyStyle(),
                              ),
                            Text(
                              wrKeepCompounds(
                                text.isEmpty ? e.humanMoment.label : '“$text”',
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _mutedStyle(),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: WrTokens.textMuted,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// "Cách đã chọn: ‹cách› · Xem lựa chọn" ở bước 3.
class _ChoiceLine extends StatelessWidget {
  const _ChoiceLine({required this.chosen, required this.onOpen});

  final String? chosen;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final name = chosen ?? tr('chưa chọn', 'not chosen yet');
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          wrKeepCompounds(tr('Cách đã chọn: $name · ', 'Chosen way: $name · ')),
          key: const Key('wr_practice_choice'),
          style: _tinyStyle(),
        ),
        TextButton(
          key: const Key('wr_practice_open_options'),
          onPressed: onOpen,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 44),
            foregroundColor: WrTokens.accentNavy,
          ),
          child: Text(
            wrKeepCompounds(tr('Xem lựa chọn', 'See the options')),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// "Một cột mốc mới": chủ đề vừa đi hết bốn bước.
class _NewMilestone extends StatelessWidget {
  const _NewMilestone();

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('wr_practice_new_milestone'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: WrTokens.accentAquaSoft,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 28,
              color: WrTokens.accentAquaText,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          wrKeepCompounds(tr('Một cột mốc mới', 'A new milestone')),
          textAlign: TextAlign.center,
          style: _h1Style(),
        ),
        const SizedBox(height: 8),
        Text(
          wrKeepCompounds(
            tr(
              'Chủ đề chuyển sang “Đang duy trì” và được lưu vào Hành trình.',
              'The theme moves to “Maintaining” and is saved in your Journey.',
            ),
          ),
          textAlign: TextAlign.center,
          style: _mutedStyle(),
        ),
        const SizedBox(height: 18),
        WrSmallButton(
          key: const Key('wr_practice_open_milestone'),
          label: tr('Xem trong Hành trình', 'See it in Journey'),
          onTap: () =>
              context.pushReplacement('/wr/career-memory?type=milestone'),
        ),
      ],
    );
  }
}

TextStyle _h1Style() => TextStyle(
  fontFamily: 'Lora',
  fontSize: 21,
  fontWeight: FontWeight.w600,
  color: WrTokens.textTitle,
  height: 1.32,
);

TextStyle _mutedStyle() =>
    TextStyle(fontSize: 14, color: WrTokens.textSecondary, height: 1.55);

TextStyle _tinyStyle() => TextStyle(fontSize: 13, color: WrTokens.textMuted);
