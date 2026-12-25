// Màn hình Lựa chọn — ảnh 18, 19, 42 (khi mở từ tab Phát triển với themeId rỗng)
// và chọn cách ở Bước 3 (khi mở từ WrPracticeThemeScreen với themeId cụ thể).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_intelligence_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_practice_v47.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../growth_providers.dart';
import '../wr_providers.dart';

class WrStepOptionsScreen extends ConsumerStatefulWidget {
  const WrStepOptionsScreen({super.key, this.themeId = ''});

  final String themeId;

  @override
  ConsumerState<WrStepOptionsScreen> createState() =>
      _WrStepOptionsScreenState();
}

class _WrStepOptionsScreenState extends ConsumerState<WrStepOptionsScreen> {
  bool _saving = false;
  String? _openThemeId;
  String? _pickedThemeId;
  PracticeMentorOption? _pickedOption;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickOption(PracticeMentorOption option) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || _saving) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(wrIntelligenceRepositoryProvider)
          .setPendingChoice(
            userId: userId,
            themeId: widget.themeId,
            choice: option.id,
          );
      ref.invalidate(practiceEnrollmentsProvider);
    } catch (_) {
      // Lưu hỏng thì ở lại và nói rõ, không quay về như thể đã chọn xong.
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(
                tr('Chưa lưu được. Thử lại.', 'Could not save. Try again.'),
              ),
            ),
          ),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted) context.pop(option.id);
  }

  Future<void> _commitAccordionPick() async {
    final userId = ref.read(currentUserIdProvider);
    final themeId = _pickedThemeId;
    final option = _pickedOption;
    if (userId == null || themeId == null || option == null || _saving) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(wrIntelligenceRepositoryProvider)
          .setPendingChoice(
            userId: userId,
            themeId: themeId,
            choice: option.id,
          );
      ref.invalidate(practiceEnrollmentsProvider);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(
                tr(
                  'Đã đưa “${option.title}” vào thực hành',
                  'Added “${option.title}” to practice',
                ),
              ),
            ),
          ),
        );
        context.push('/wr/growth/theme/$themeId');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(
                tr('Chưa lưu được. Thử lại.', 'Could not save. Try again.'),
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themes = ref.watch(practiceThemesProvider).valueOrNull ?? const [];
    final enrollments =
        ref.watch(practiceEnrollmentsProvider).valueOrNull ?? const [];

    // Chế độ Bước 3 của một chủ đề cụ thể
    if (widget.themeId.isNotEmpty) {
      return _buildSingleTheme(context, themes, enrollments);
    }

    // Chế độ Lựa chọn từ tab Phát triển (ảnh 18, 19, 42)
    final themeById = {for (final t in themes) t.themeId: t};
    final mine = <(PracticeTheme, PracticeEnrollment)>[];
    for (final e in enrollments) {
      final t = themeById[e.themeId];
      if (t != null) mine.add((t, e));
    }

    // Sắp mới nhất trước; chủ đề đủ 4 bước xuống cuối danh sách.
    mine.sort((a, b) {
      final aDone =
          a.$2.completedSteps.length >= kPracticeStageCount ||
          a.$2.completedAt != null;
      final bDone =
          b.$2.completedSteps.length >= kPracticeStageCount ||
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
        ? mine
        : mine.where((x) => x.$1.title.toLowerCase().contains(q)).toList();

    final hasPick = _pickedThemeId != null && _pickedOption != null;
    final pickedThemeTitle = _pickedThemeId == null
        ? null
        : themeById[_pickedThemeId!]?.title;

    return WrDetailScaffold(
      art: WrHeroArt.act,
      backLabel: tr('Phát triển', 'Develop'),
      eyebrow: tr('Lựa chọn', 'Choices'),
      title: tr('Lựa chọn', 'Choices'),
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Không có lựa chọn nào đúng tuyệt đối. Mỗi hướng đi đều hợp với '
                  'một chặng đường và đi kèm những điều cần cân nhắc.',
              'No choice is universally right. Each direction fits a stage of '
                  'the path and comes with trade-offs to weigh.',
            ),
          ),
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),
        if (mine.isEmpty)
          WrEmptyCard(
            key: const Key('wr_choices_empty'),
            eyebrow: tr('Chưa có chủ đề nào', 'No themes yet'),
            body: tr(
              'Chủ đề thực hành hình thành từ chính ghi nhận của bạn: một chuyện '
                  'quay lại đủ số lần, hoặc một khoảng trống hệ thống đọc ra từ '
                  'điều kiện làm việc. Khi đã có chủ đề, phần này mở ra các hướng '
                  'đi kèm điều cần cân nhắc.',
              'Practice themes grow out of your own reflections: something that '
                  'keeps coming back, or a gap read from your working conditions. '
                  'Once you have a theme, this section opens directions with what '
                  'to weigh.',
            ),
            motif: WrMotifKind.ring,
            primaryLabel: tr('Ghi lại một điều hôm nay', 'Log something today'),
            onPrimary: () => context.go('/home'),
            secondaryLabel: tr(
              '+ Tự thêm chủ đề để theo dõi',
              '+ Add a theme to follow',
            ),
            onSecondary: () => context.push('/wr/growth/add-theme'),
          )
        else ...[
          if (mine.length > kWrListMax) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: WrTokens.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: WrTokens.borderControl),
              ),
              child: TextField(
                key: const Key('wr_choices_search'),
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
              gap: 0,
              itemBuilder: (context, pair, index) {
                final theme = pair.$1;
                final enrollment = pair.$2;
                final done4 =
                    enrollment.completedSteps.length >= kPracticeStageCount ||
                    enrollment.completedAt != null;
                final open = _openThemeId == theme.themeId;
                final options = step3OptionsFor(theme);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (index > 0)
                      Divider(height: 1, thickness: 1, color: WrTokens.divider),
                    _AccordionThemeRow(
                      theme: theme,
                      done4: done4,
                      open: open,
                      options: options,
                      selectedOptionId: _pickedThemeId == theme.themeId
                          ? _pickedOption?.id
                          : null,
                      onToggle: () => setState(() {
                        if (open) {
                          _openThemeId = null;
                        } else {
                          _openThemeId = theme.themeId;
                        }
                      }),
                      onSelectOption: (opt) => setState(() {
                        if (_pickedThemeId == theme.themeId &&
                            _pickedOption?.id == opt.id) {
                          _pickedThemeId = null;
                          _pickedOption = null;
                        } else {
                          _pickedThemeId = theme.themeId;
                          _pickedOption = opt;
                        }
                      }),
                    ),
                  ],
                );
              },
            ),
          const SizedBox(height: 18),
          Divider(height: 1, thickness: 1, color: WrTokens.divider),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wrKeepCompounds(
                        hasPick
                            ? _pickedOption!.title
                            : tr(
                                'Mở một chủ đề để chọn hướng',
                                'Open a theme to pick a direction',
                              ),
                      ),
                      style: TextStyle(
                        fontSize: hasPick ? 14.5 : 13.5,
                        fontWeight: hasPick ? FontWeight.w600 : FontWeight.w400,
                        color: hasPick
                            ? WrTokens.textTitle
                            : WrTokens.textMuted,
                      ),
                    ),
                    if (hasPick && pickedThemeTitle != null)
                      Text(
                        wrKeepCompounds(pickedThemeTitle),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: WrTokens.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _saving
                    ? null
                    : hasPick
                    ? _commitAccordionPick
                    : () => ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                        SnackBar(
                          content: Text(
                            wrKeepCompounds(
                              tr(
                                'Mở một chủ đề rồi chọn một hướng',
                                'Open a theme and pick a direction',
                              ),
                            ),
                          ),
                        ),
                      ),
                style: FilledButton.styleFrom(
                  backgroundColor: hasPick
                      ? WrTokens.ctaBg
                      : WrTokens.ctaBg.withValues(alpha: 0.45),
                  foregroundColor: hasPick
                      ? WrTokens.ctaFg
                      : WrTokens.ctaFg.withValues(alpha: 0.65),
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  wrKeepCompounds(tr('Đưa vào thực hành', 'Put into practice')),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSingleTheme(
    BuildContext context,
    List<PracticeTheme> themes,
    List<PracticeEnrollment> enrollments,
  ) {
    final theme = themes.where((t) => t.themeId == widget.themeId).firstOrNull;
    final enrollment = enrollments
        .where((e) => e.themeId == widget.themeId)
        .firstOrNull;

    if (theme == null) {
      return Scaffold(
        backgroundColor: WrTokens.bgApp,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: Center(
          child: Text(
            wrKeepCompounds(tr('Không tìm thấy chủ đề', 'Theme not found')),
            style: TextStyle(fontSize: 16, color: WrTokens.textMuted),
          ),
        ),
      );
    }

    final options = step3OptionsFor(theme);
    final chosen = findPracticeOption(options, enrollment?.pendingChoice);
    final steps =
        ref.watch(practiceStepsProvider(widget.themeId)).valueOrNull ??
        const <PracticeStep>[];
    final step3 = steps.where((s) => s.stepOrder == 3).firstOrNull;
    final footer = step3?.content?.trim();

    return WrDetailScaffold(
      art: WrHeroArt.act,
      backLabel: tr('Thực hành', 'Practice'),
      eyebrow: tr('BƯỚC 3 · ${theme.title}', 'STEP 3 · ${theme.title}'),
      title: tr('Bạn muốn thử cách nào?', 'Which way do you want to try?'),
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Không có cách đúng nhất. Mỗi cách hợp với một hoàn cảnh khác nhau. Chọn một cách để mang ra thử, đổi lại lúc nào cũng được.',
              'There is no single right way. Each fits a different context. Pick one way to try out. You can change it anytime.',
            ),
          ),
          style: TextStyle(
            fontSize: 14.5,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(height: 11),
          _OptionCard(
            key: Key('wr_step_option_${options[i].id}'),
            index: i + 1,
            option: options[i],
            isChosen: chosen?.id == options[i].id,
            busy: _saving,
            onTap: () => _pickOption(options[i]),
          ),
        ],
        if (footer != null && footer.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            wrKeepCompounds(footer),
            key: const Key('wr_step_options_footer'),
            style: TextStyle(
              fontSize: 13,
              color: WrTokens.textMuted,
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }
}

class _AccordionThemeRow extends StatelessWidget {
  const _AccordionThemeRow({
    required this.theme,
    required this.done4,
    required this.open,
    required this.options,
    required this.selectedOptionId,
    required this.onToggle,
    required this.onSelectOption,
  });

  final PracticeTheme theme;
  final bool done4;
  final bool open;
  final List<PracticeMentorOption> options;
  final String? selectedOptionId;
  final VoidCallback onToggle;
  final ValueChanged<PracticeMentorOption> onSelectOption;

  @override
  Widget build(BuildContext context) {
    final header = InkWell(
      onTap: onToggle,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: open ? 0 : 4, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                wrKeepCompounds(theme.title),
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.textTitle,
                ),
              ),
            ),
            if (done4) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: WrTokens.accentAquaSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  wrKeepCompounds(tr('Đã đủ 4 bước', '4 steps done')),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentAquaText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ] else if (!open) ...[
              Text(
                wrKeepCompounds(
                  tr('${options.length} lựa chọn', '${options.length} choices'),
                ),
                style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              open
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: WrTokens.textMuted,
            ),
          ],
        ),
      ),
    );

    if (!open) return header;

    return WrCard(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 4),
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _AccordionOptionTile(
              option: options[i],
              selected: selectedOptionId == options[i].id,
              onTap: () => onSelectOption(options[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccordionOptionTile extends StatelessWidget {
  const _AccordionOptionTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final PracticeMentorOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? WrTokens.accentAquaSoft : WrTokens.bgSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? WrTokens.accentAquaText : WrTokens.borderControl,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(option.title),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.35,
                    ),
                  ),
                  if (option.fit.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      wrKeepCompounds(
                        tr(
                          'Hợp khi ${_lcFirst(option.fit.trim())}',
                          'Fits when ${_lcFirst(option.fit.trim())}',
                        ),
                      ),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: WrTokens.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                  if (option.tradeoff.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      wrKeepCompounds(
                        tr(
                          'Đánh đổi: ${option.tradeoff.trim()}',
                          'Trade-off: ${option.tradeoff.trim()}',
                        ),
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        color: WrTokens.textMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 24,
              height: 24,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? WrTokens.accentAquaText : Colors.transparent,
                border: Border.all(
                  color: selected
                      ? WrTokens.accentAquaText
                      : WrTokens.borderControl,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: WrTokens.isDark ? WrTokens.bgApp : WrTokens.onDark,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

String _lcFirst(String s) =>
    s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

/// Một cách ở Bước 3.
class _OptionCard extends StatelessWidget {
  const _OptionCard({
    super.key,
    required this.index,
    required this.option,
    required this.isChosen,
    required this.busy,
    required this.onTap,
  });

  final int index;
  final PracticeMentorOption option;
  final bool isChosen;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: busy ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
        decoration: BoxDecoration(
          color: isChosen ? WrTokens.accentCoralSoft : WrTokens.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isChosen
                ? WrTokens.accentCoralMotif
                : WrTokens.borderControl,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              wrKeepCompounds(tr('CÁCH $index', 'WAY $index')),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: WrTokens.textMuted,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              wrKeepCompounds(option.title),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.35,
              ),
            ),
            if (option.fit.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                wrKeepCompounds(option.fit),
                style: TextStyle(
                  fontSize: 14.5,
                  color: WrTokens.textSecondary,
                  height: 1.55,
                ),
              ),
            ],
            SizedBox(height: isChosen ? 9 : 10),
            Text(
              wrKeepCompounds(
                isChosen
                    ? tr('✓ Cách bạn đang thử', '✓ The way you are trying')
                    : tr('Chọn cách này ›', 'Pick this way ›'),
              ),
              style: TextStyle(
                fontSize: isChosen ? 13 : 12.5,
                fontWeight: FontWeight.w700,
                color: isChosen
                    ? WrTokens.accentCoral
                    : WrTokens.accentAquaText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
