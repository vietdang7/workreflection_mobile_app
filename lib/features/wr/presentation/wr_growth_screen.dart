import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_content_repository.dart';
import '../../../core/data/wr_intelligence_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_gap_matrix.dart';
import '../../../core/logic/wr_gap_practice.dart';
import '../../../core/logic/wr_practice_theme_grant.dart';
import '../../../core/logic/wr_practice_v47.dart';
import '../../../core/logic/wr_skill_formation.dart'
    show kPracticeMaintainedBehavior;
import '../../../core/models/wr_content.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/models/wr_jd_flag.dart';
import '../../../core/theme/wr_text_scale.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/tab_back_link.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_option_row.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../../../core/widgets/wr_step_bars.dart';
import '../../../core/widgets/wr_tile.dart';
import '../growth_providers.dart';
import '../story_practice_service.dart' show newUserThemeId;
import '../owned_skill_providers.dart';
import '../wr_providers.dart';
import 'wr_skill_moment.dart';

/// Số thẻ chủ đề hiện sẵn ở màn danh sách khi phân trang.
const kGrowthThemesPreview = 3;

/// Số dòng "Đang duy trì" xem trước.
const kGrowthKeepPreview = 3;

class WrGrowthScreen extends ConsumerStatefulWidget {
  const WrGrowthScreen({super.key});

  @override
  ConsumerState<WrGrowthScreen> createState() => _WrGrowthScreenState();
}

class _WrGrowthScreenState extends ConsumerState<WrGrowthScreen> {
  bool _autoEnrolling = false;
  bool _addedThisVisit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAutoEnroll());
  }

  /// Tự thêm chủ đề khi người dùng đã tích đủ dữ liệu (giữ nguyên logic gốc).
  Future<void> _maybeAutoEnroll() async {
    if (_autoEnrolling || _addedThisVisit || !mounted) return;

    final userId = ref.read(currentUserIdProvider);
    final enrollments = ref.read(practiceEnrollmentsProvider).valueOrNull;
    final episodes = ref.read(wrEpisodeHistoryProvider).valueOrNull;
    final history = ref.read(wrSelfCheckHistoryProvider).valueOrNull;
    final entitlement = ref.read(wrEntitlementProvider).valueOrNull;
    if (userId == null ||
        enrollments == null ||
        episodes == null ||
        history == null ||
        entitlement == null) {
      return;
    }
    if (ref.read(wrOwnedSkillsProvider).isLoading) return;

    final earned = earnedPracticeThemes(
      reflectionCount: episodes.length,
      selfCheckCount: history.length,
    );
    final themes = ref.read(practiceThemesProvider).valueOrNull;
    if (themes == null) return;
    final userThemeIds = {
      for (final t in themes)
        if (t.isUserAdded) t.themeId,
    };
    final libraryEnrolled = enrollments
        .where((e) => !userThemeIds.contains(e.themeId))
        .length;
    if (libraryEnrolled >= earned) return;

    final activeCount = tryingThemeCount(enrollments);
    if (!entitlement.canEnrollPracticeTheme(activeCount)) return;

    final suggestion = ref.read(wrPracticeSuggestionProvider);
    if (suggestion == null) return;

    _autoEnrolling = true;
    try {
      await ref
          .read(wrIntelligenceRepositoryProvider)
          .enrollTheme(
            PracticeEnrollment(
              userId: userId,
              themeId: suggestion.theme.themeId,
              completedSteps: const [],
            ),
          );
      ref.invalidate(practiceEnrollmentsProvider);
      _addedThisVisit = true;
    } catch (_) {
      // Im lặng khi lỗi.
    } finally {
      _autoEnrolling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final themesAsync = ref.watch(practiceThemesProvider);
    final enrollmentsAsync = ref.watch(practiceEnrollmentsProvider);
    final entitlementAsync = ref.watch(wrEntitlementProvider);
    final eventsAsync = ref.watch(practiceMemoryEventsProvider);
    ref.watch(wrEpisodeHistoryProvider);
    ref.watch(wrSituationsProvider);
    ref.watch(wrSelfCheckHistoryProvider);
    ref.watch(wrOwnedSkillsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: themesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _buildContent(
          context,
          themes: const [],
          enrollments: const [],
          entitlement: WrEntitlement(plan: WrPlan.free),
          memoryEvents: const [],
        ),
        data: (themes) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _maybeAutoEnroll(),
          );
          final enrollments = enrollmentsAsync.valueOrNull ?? const [];
          final entitlement =
              entitlementAsync.valueOrNull ?? WrEntitlement(plan: WrPlan.free);
          final memoryEvents = eventsAsync.valueOrNull ?? const [];
          return _buildContent(
            context,
            themes: themes,
            enrollments: enrollments,
            entitlement: entitlement,
            memoryEvents: memoryEvents,
          );
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required List<PracticeTheme> themes,
    required List<PracticeEnrollment> enrollments,
    required WrEntitlement entitlement,
    required List<CareerMemoryEvent> memoryEvents,
  }) {
    List<(PracticeTheme, PracticeEnrollment)> cardsOf(
      Iterable<PracticeEnrollment> source,
    ) {
      final list = <(PracticeTheme, PracticeEnrollment)>[
        for (final e in source)
          if (themes.where((t) => t.themeId == e.themeId).firstOrNull
              case final t?)
            (t, e),
      ];
      list.sort((a, b) {
        final sa = a.$2.startedAt;
        final sb = b.$2.startedAt;
        if (sa == null && sb == null) return 0;
        if (sa == null) return 1;
        if (sb == null) return -1;
        return sb.compareTo(sa);
      });
      return list;
    }

    final seenTitles = <String>{};
    final activeCards = [
      for (final card in cardsOf(
        enrollments.where((e) => e.completedAt == null),
      ))
        if (card.$1.isUserAdded || seenTitles.add(card.$1.title)) card,
    ];
    final allEnrolledCount = cardsOf(enrollments).length;
    final tryCount = memoryEvents
        .where(
          (ev) =>
              ev.behavior == kPracticeMaintainedBehavior ||
              ev.behavior == 'practice_step_done',
        )
        .length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        WrHeroHeader(
          key: const Key('wr_growth_hero'),
          asset: WrHeroArt.act.asset,
          title: tr('Phát triển', 'Develop'),
          subtitle: tr(
            'Thử một cách làm, phù hợp nhịp độ của chính bạn.',
            'Try one way of working, at your own pace.',
          ),
          trailing: const WrProfileAvatar(),
        ),
        const SizedBox(height: WrHeroHeader.kContentGap),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const WrTabBackLink(currentTab: WrTab.growth),
              if (activeCards.isNotEmpty)
                _ActivePracticeCard(
                  theme: activeCards.first.$1,
                  enrollment: activeCards.first.$2,
                )
              else
                const _EmptyPracticeCard(),
              const SizedBox(height: 14),
              _GapPremiumCard(entitlement: entitlement),
              const SizedBox(height: 14),
              WrTileGrid(
                tiles: [
                  WrTile(
                    key: const Key('wr_growth_tile_themes'),
                    icon: Icons.eco_outlined,
                    title: tr('Chủ đề thực hành', 'Practice themes'),
                    description: tr('Điều bạn đang thử', 'What you are trying'),
                    // Chủ đề đã xong bốn bước vẫn hiện để bấm "Đưa vào phần duy
                    // trì", nhưng không tính là đang thử (GT-8).
                    badgeCount: activeCards
                        .where((c) => isTryingTheme(c.$2))
                        .length,
                    onTap: () => context.push('/wr/growth/themes'),
                  ),
                  WrTile(
                    key: const Key('wr_growth_tile_options'),
                    icon: Icons.alt_route_rounded,
                    title: tr('Lựa chọn', 'Choices'),
                    description: tr(
                      'Hợp khi nào, đánh đổi gì',
                      'When it fits, trade-offs',
                    ),
                    badgeCount: allEnrolledCount,
                    onTap: () => context.push('/wr/practice-options'),
                  ),
                  WrTile(
                    key: const Key('wr_growth_tile_journey'),
                    icon: Icons.trending_up_rounded,
                    title: tr('Nhật ký thực hành', 'Practice log'),
                    description: tr('Đã thử nghiệm', 'Tried in real work'),
                    badgeCount: tryCount,
                    onTap: () => context.push('/wr/growth/journey'),
                  ),
                  WrTile(
                    key: const Key('wr_growth_tile_expand'),
                    icon: Icons.smart_display_outlined,
                    title: tr('Mở rộng', 'Expand'),
                    description: tr(
                      'Khoá học và Trà chiều',
                      'Courses and Tea Time',
                    ),
                    badgeCount: 2,
                    onTap: () => context.push('/wr/growth/expand'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActivePracticeCard extends ConsumerWidget {
  const _ActivePracticeCard({required this.theme, required this.enrollment});

  final PracticeTheme theme;
  final PracticeEnrollment enrollment;

  String _stageLabel(int stepNumber) => switch (stepNumber) {
    1 => tr('Nhận diện', 'Notice'),
    2 => tr('Phần của tôi', 'My part'),
    3 => tr('Chọn hướng', 'Choose a way'),
    _ => tr('Thử và ghi', 'Try and log'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final steps =
        ref.watch(practiceStepsProvider(theme.themeId)).valueOrNull ?? const [];
    final total = steps.isNotEmpty ? steps.length : kPracticeStageCount;
    var nextIndex = steps.indexWhere(
      (s) => !enrollment.completedSteps.contains(s.stepId),
    );
    if (nextIndex < 0) {
      nextIndex = steps.isNotEmpty ? steps.length - 1 : 0;
    }
    final stepNum = nextIndex + 1;
    final nextStep = steps.isNotEmpty ? steps[nextIndex] : null;
    final subtitle = nextStep != null
        ? '${_stageLabel(stepNum)}: ${practiceStepAction(nextStep.title)}'
        : tr(
            'Bạn đã đi hết các bước hiện tại.',
            'You have gone through all the current steps.',
          );

    return WrCard(
      key: Key('wr_growth_active_${theme.themeId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrEyebrow(
            tr(
              'Đang thực hành · bước $stepNum trên $total',
              'Practising · step $stepNum of $total',
            ),
          ),
          const SizedBox(height: 6),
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
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(subtitle),
            style: TextStyle(
              fontSize: 14,
              color: WrTokens.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          WrPillButton(
            key: const Key('wr_growth_continue_step'),
            label: tr('Làm tiếp bước $stepNum', 'Continue step $stepNum'),
            variant: WrPillVariant.coral,
            onPressed: () => context.push('/wr/growth/theme/${theme.themeId}'),
          ),
        ],
      ),
    );
  }
}

class _EmptyPracticeCard extends StatelessWidget {
  const _EmptyPracticeCard();

  @override
  Widget build(BuildContext context) {
    return WrCard(
      key: const Key('wr_growth_empty_active'),
      child: Stack(
        children: [
          const WrMotif(kind: WrMotifKind.arcs, small: true),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 56),
                child: Text(
                  wrKeepCompounds(
                    tr(
                      'Chưa có chủ đề đang thực hành',
                      'No active practice theme yet',
                    ),
                  ),
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                wrKeepCompounds(
                  tr(
                    'Chọn một điều đang lặp lại để thử cách khác.',
                    'Pick something recurring to try a different way.',
                  ),
                ),
                style: TextStyle(
                  fontSize: 14,
                  color: WrTokens.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              _SubtleActionButton(
                key: const Key('wr_growth_see_patterns'),
                label: tr('Xem điểm lặp lại', 'View recurring points'),
                onPressed: () => context.push('/wr/patterns'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Thẻ "Từ khoảng trống" (bản mẫu v568, Premium): chỗ đáng thử trước theo ma
/// trận 4 ô (`rules/matrix.json`) và phép thử của đúng ô đó. Ô 2 của Cấu trúc
/// và Hoạt động hỏi ba nhánh trước khi gợi ý.
class _GapPremiumCard extends ConsumerStatefulWidget {
  const _GapPremiumCard({required this.entitlement});

  final WrEntitlement entitlement;

  @override
  ConsumerState<_GapPremiumCard> createState() => _GapPremiumCardState();
}

class _GapPremiumCardState extends ConsumerState<_GapPremiumCard> {
  GapBranch? _branch;
  bool _busy = false;
  String? _error;

  Future<void> _start(
    GapReading reading,
    PracticeOption chosen,
    List<PracticeOption> choices,
  ) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final enrollments = await ref.read(practiceEnrollmentsProvider.future);
      final themes = await ref.read(practiceThemesProvider.future);
      // Đã có chủ đề đang mở cùng phép thử thì mở lại, không tạo trùng.
      final open = {
        for (final e in enrollments)
          if (e.completedAt == null) e.themeId,
      };
      final existing = themes
          .where(
            (t) =>
                t.isUserAdded &&
                open.contains(t.themeId) &&
                t.scaDimension == reading.dimension &&
                t.titleVi == chosen.title,
          )
          .firstOrNull;
      if (existing != null) {
        if (mounted) context.push('/wr/growth/theme/${existing.themeId}');
        return;
      }
      if (!widget.entitlement.canEnrollPracticeTheme(
        tryingThemeCount(enrollments),
      )) {
        if (mounted) context.push('/wr/paywall?trigger=practice_limit');
        return;
      }
      final built = buildGapPracticeTheme(
        themeId: newUserThemeId(),
        userId: userId,
        reading: reading,
        chosen: chosen,
        choices: choices,
      );
      final repo = ref.read(wrIntelligenceRepositoryProvider);
      await repo.createUserTheme(
        userId: userId,
        theme: built.theme,
        steps: built.steps,
      );
      try {
        await ref
            .read(wrContentRepositoryProvider)
            .insertMemoryEvent(
              buildGapThemeMemoryEvent(
                userId: userId,
                theme: built.theme,
                reading: reading,
              ),
            );
      } catch (_) {
        // Chủ đề đã tạo; ghi Hành trình hỏng không được nuốt chủ đề vừa tạo.
      }
      try {
        await repo.setPendingChoice(
          userId: userId,
          themeId: built.theme.themeId,
          choice: chosen.title,
        );
      } catch (_) {
        // Chủ đề đã tạo; chưa ghi được cách đã chọn thì người dùng chọn lại ở
        // bước 3.
      }
      ref.invalidate(practiceThemesProvider);
      ref.invalidate(practiceEnrollmentsProvider);
      ref.invalidate(allPracticeStepsProvider);
      ref.invalidate(practiceMemoryEventsProvider);
      ref.invalidate(wrMemoryEventsProvider);
      if (mounted) context.push('/wr/growth/theme/${built.theme.themeId}');
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            'Chưa đưa được vào thực hành. Bạn thử lại nhé.',
            'Could not add it to practice. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = widget.entitlement.isPremium;
    final readings = isPremium
        ? ref.watch(wrGapMatrixProvider)
        : const <GapReading>[];
    final options = isPremium
        ? ref.watch(wrPracticeOptionsProvider).valueOrNull
        : null;
    final top = practiceGaps(readings).firstOrNull;
    final hasSurvey = readings.any((r) => r.condition != null);

    final body = TextStyle(
      fontSize: 14,
      color: WrTokens.textSecondary,
      height: 1.5,
    );

    List<Widget> premiumBody() {
      if (top == null || options == null) return const [];
      final question = kWrDimensionQuestion[top.dimension] ?? '';
      final out = <Widget>[
        Text(
          wrKeepCompounds(question),
          key: const Key('wr_growth_gap_title'),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 6),
        Text(wrKeepCompounds(top.cell!.blurb), style: body),
        // Cờ JD: chỉ nói JD có thiết kế điều kiện này hay chưa, không đổi ô.
        if (top.jdFlag != JdFlag.chuaDuDuLieu) ...[
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(
              top.jdFlag == JdFlag.coTrongJd
                  ? tr(
                      'JD của bạn có nói rõ điều này.',
                      'Your JD spells this out.',
                    )
                  : tr(
                      'JD của bạn chưa nói tới điều này.',
                      'Your JD does not mention this.',
                    ),
            ),
            key: const Key('wr_growth_gap_jd'),
            style: body,
          ),
        ],
      ];
      if (top.needsBranchQuestion) {
        out.addAll([
          const SizedBox(height: 12),
          Text(
            wrKeepCompounds(
              tr(
                'Trước khi thử, điều nào đúng với bạn hơn?',
                'Before trying, which is closer to you?',
              ),
            ),
            style: body,
          ),
          const SizedBox(height: 8),
          for (final b in GapBranch.values) ...[
            WrOptionRow(
              key: Key('wr_growth_gap_branch_${b.name}'),
              title: options.branchLabels[b] ?? b.name,
              selected: _branch == b,
              onTap: () => setState(() => _branch = b),
            ),
            const SizedBox(height: 8),
          ],
        ]);
        final o = options.optionsFor(top, branch: _branch);
        if (o.isNotEmpty) {
          out.addAll([
            const SizedBox(height: 4),
            _GapOptionBox(option: o.single),
            const SizedBox(height: 10),
            _SubtleActionButton(
              key: const Key('wr_growth_gap_start'),
              label: tr('Đưa vào thực hành', 'Add to practice'),
              onPressed: () => _start(top, o.single, o),
            ),
          ]);
        }
      } else {
        final o = options.optionsFor(top).take(2).toList();
        out.add(const SizedBox(height: 12));
        for (var i = 0; i < o.length; i++) {
          out.addAll([
            WrOptionRow(
              key: Key('wr_growth_gap_option_$i'),
              title: o[i].title,
              subtitle:
                  '${o[i].lead}\n${tr('Đánh đổi', 'Trade-off')}: '
                  '${o[i].tradeoff}',
              onTap: () => _start(top, o[i], o),
            ),
            const SizedBox(height: 8),
          ]);
        }
      }
      if (_error != null) {
        out.addAll([
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(_error!),
            style: TextStyle(fontSize: 13.5, color: WrTokens.destructive),
          ),
        ]);
      }
      return out;
    }

    // Chưa đủ dữ liệu thì chỉ còn một dòng nhắc, không chiếm một thẻ lớn (L-35).
    if (isPremium && (top == null || options == null)) {
      return WrCard(
        key: const Key('wr_growth_gap_card'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        onTap: hasSurvey ? null : () => context.push('/wr/self-check'),
        child: Row(
          key: hasSurvey ? null : const Key('wr_growth_gap_survey'),
          children: [
            Expanded(
              child: Text(
                wrKeepCompounds(
                  hasSurvey
                      ? tr(
                          'Từ khoảng trống: ghi thêm vài lần nhìn lại để mở phần đọc.',
                          'From gaps: a few more look-backs open this reading.',
                        )
                      : tr(
                          'Từ khoảng trống: làm khảo sát điều kiện làm việc để mở phần đọc.',
                          'From gaps: take the conditions survey to open this reading.',
                        ),
                ),
                key: const Key('wr_growth_gap_empty'),
                style: TextStyle(
                  fontSize: 13.5,
                  color: WrTokens.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
            if (!hasSurvey) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: WrTokens.textMuted,
              ),
            ],
          ],
        ),
      );
    }

    return WrCard(
      key: const Key('wr_growth_gap_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: WrEyebrow(
                  top != null && isPremium
                      ? '${tr('Từ khoảng trống', 'From gaps')} · '
                            '${top.cell!.label}'
                      : tr('Từ khoảng trống', 'From gaps'),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: WrTokens.accentCoralSoft,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  'Premium',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentCoral,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!isPremium) ...[
            Text(
              wrKeepCompounds(
                tr(
                  'Hệ thống đặt những lần bạn nhìn lại cạnh điều kiện làm việc và chỉ ra chỗ đáng thử trước.',
                  'The system places your reflections alongside your work context and shows where to try first.',
                ),
              ),
              style: body,
            ),
            const SizedBox(height: 14),
            _SubtleActionButton(
              key: const Key('wr_growth_gap_paywall'),
              label: tr('Mở phần đọc', 'Open reading'),
              onPressed: () =>
                  context.push('/wr/paywall?trigger=growth_opportunity'),
            ),
          ] else
            ...premiumBody(),
        ],
      ),
    );
  }
}

/// Ô "Hướng có thể thử" của ô 2: tên, câu dẫn, đánh đổi.
class _GapOptionBox extends StatelessWidget {
  const _GapOptionBox({required this.option});

  final PracticeOption option;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('wr_growth_gap_option_box'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WrTokens.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(tr('Hướng có thể thử', 'A way to try')),
            style: TextStyle(fontSize: 12.5, color: WrTokens.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            wrKeepCompounds(option.title),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            wrKeepCompounds(option.lead),
            style: TextStyle(
              fontSize: 14,
              color: WrTokens.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            wrKeepCompounds(
              '${tr('Đánh đổi', 'Trade-off')}: ${option.tradeoff}',
            ),
            style: TextStyle(fontSize: 12.5, color: WrTokens.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SubtleActionButton extends StatelessWidget {
  const _SubtleActionButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: WrTokens.bgSubtle,
          foregroundColor: WrTokens.textTitle,
          minimumSize: const Size(double.infinity, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: WrTokens.borderControl),
          ),
          elevation: 0,
        ),
        child: Text(
          wrKeepCompounds(label),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Thẻ một chủ đề đang thực hành dùng chung cho các màn phụ / test cũ.
class WrPracticeThemeCard extends ConsumerWidget {
  const WrPracticeThemeCard({
    super.key,
    required this.theme,
    required this.enrollment,
  });

  final PracticeTheme theme;
  final PracticeEnrollment enrollment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final steps =
        ref.watch(practiceStepsProvider(theme.themeId)).valueOrNull ?? const [];
    final doneCount = steps
        .where((s) => enrollment.completedSteps.contains(s.stepId))
        .length;
    final next = steps
        .where((s) => !enrollment.completedSteps.contains(s.stepId))
        .firstOrNull;
    final accent = theme.isUserAdded
        ? WrTokens.accentNavy
        : WrTokens.accentAquaText;

    return Padding(
      padding: const EdgeInsets.only(bottom: WrCard.kGap),
      child: WrCard(
        onTap: () => context.push('/wr/growth/theme/${theme.themeId}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    wrKeepCompounds(
                      practiceThemeSourceLabel(theme, enrollment.startedAt),
                    ),
                    style: TextStyle(fontSize: 12.5, color: WrTokens.textMuted),
                  ),
                ),
                _Pill(
                  label: doneCount > 0
                      ? tr('Đang thực hành', 'Practising')
                      : tr('Có thể bắt đầu', 'Ready to start'),
                  teal: doneCount > 0,
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              wrKeepCompounds(theme.title),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: WrTokens.textTitle,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              wrKeepCompounds(
                next != null
                    ? tr(
                        'Tiếp theo: ${practiceStepAction(next.title)}',
                        'Next: ${practiceStepAction(next.title)}',
                      )
                    : tr(
                        'Bạn đã đi hết các bước hiện tại.',
                        'You have gone through all the current steps.',
                      ),
              ),
              style: TextStyle(
                fontSize: 13,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
            if (steps.isNotEmpty) ...[
              const SizedBox(height: 8),
              WrStepBars(
                totalSteps: steps.length,
                completedCount: doneCount,
                activeColor: accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.teal = false});

  final String label;
  final bool teal;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: teal ? WrTokens.accentAquaSoft : WrTokens.accentNavySoft,
      borderRadius: BorderRadius.circular(100),
    ),
    child: Text(
      wrKeepCompounds(label),
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: teal ? WrTokens.accentAquaText : WrTokens.accentNavy,
      ),
    ),
  );
}

/// Một dòng `.keep`: tên chủ đề, "n lần · gần nhất …", nút Ghi nhận.
class WrKeepRow extends StatelessWidget {
  const WrKeepRow({
    super.key,
    required this.item,
    required this.now,
    required this.doneLabel,
  });

  final KeepingTheme item;
  final DateTime now;
  final String doneLabel;

  @override
  Widget build(BuildContext context) {
    final last = item.lastAt;
    final meta = last == null
        ? tr('${item.count} lần', '${item.count} times')
        : tr(
            '${item.count} lần · gần nhất ${keepLastLabel(last, now)}',
            '${item.count} times · last ${keepLastLabel(last, now)}',
          );
    return WrScriptTextScale(
      child: Padding(
        key: Key('wr_keep_row_${item.theme.themeId}'),
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(item.theme.title),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    wrKeepCompounds(meta),
                    style: TextStyle(fontSize: 11, color: WrTokens.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            WrKeepMarkButton(
              theme: item.theme,
              markedToday: item.markedToday,
              doneLabel: doneLabel,
            ),
          ],
        ),
      ),
    );
  }
}
