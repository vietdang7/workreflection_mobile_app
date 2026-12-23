// Chủ đề thực hành — màn phụ, mở khi cần xem chủ đề ngoài cái được đề xuất.
//
// Chủ đề KHÔNG phải một thực đơn để người dùng tự chọn: phần mềm chuẩn bị nó từ
// những tình huống họ gặp lại nhiều lần và từ bộ tự đánh giá (khách 2026-08-04).
// Vì vậy màn này dẫn bằng ĐÚNG MỘT chủ đề kèm lý do; cả thư viện nằm sau một
// dòng "Xem tất cả chủ đề" cho ai muốn tự đi đường khác.
//
// Trước 04/8 màn này đổ thẳng 7 đến 10 chủ đề với 7 đến 10 nút "Bắt đầu" giống
// hệt nhau, không một dòng nào nói vì sao lại là những chủ đề đó.
//
// Bản miễn phí mở tối đa 2 chủ đề cùng lúc (yêu cầu khách 2026-07-27) —
// vượt quota thì dòng chủ đề dẫn sang paywall thay vì nút bắt đầu.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_intelligence_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_practice_match.dart';
import '../../../core/logic/wr_practice_v47.dart';
import '../../../core/logic/wr_tra_chieu.dart';
import '../../../core/models/wr_content.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/action_link.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_step_bars.dart';
import '../growth_providers.dart';
import '../wr_providers.dart';

class WrGrowthThemesScreen extends ConsumerStatefulWidget {
  const WrGrowthThemesScreen({super.key});

  @override
  ConsumerState<WrGrowthThemesScreen> createState() =>
      _WrGrowthThemesScreenState();
}

class _WrGrowthThemesScreenState extends ConsumerState<WrGrowthThemesScreen> {
  final Set<String> _enrolling = {};

  /// Đã bấm "Xem tất cả chủ đề" chưa. Trạng thái của một lần xem màn.
  bool _showAll = false;

  Future<void> _enroll(String themeId) async {
    if (_enrolling.contains(themeId)) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    setState(() => _enrolling.add(themeId));
    try {
      await ref
          .read(wrIntelligenceRepositoryProvider)
          .enrollTheme(
            PracticeEnrollment(
              userId: userId,
              themeId: themeId,
              completedSteps: const [],
            ),
          );
      ref.invalidate(practiceEnrollmentsProvider);
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(
                tr(
                  'Không bắt đầu được. Thử lại.',
                  'Could not start. Try again.',
                ),
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enrolling.remove(themeId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final themes = ref.watch(practiceThemesProvider).valueOrNull ?? const [];
    final enrollments =
        ref.watch(practiceEnrollmentsProvider).valueOrNull ?? const [];
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);

    // Chủ đề đã ngưng đề xuất không nằm trong danh sách mời — người đã ghi danh
    // vẫn thấy nó ở "CHỦ ĐỀ CỦA BẠN" bên màn Phát triển và đi tiếp bình thường.
    //
    // Lọc cả theo TÊN chứ không chỉ theo id: thư viện có hai hàng cùng tên
    // "Dám lên tiếng" (`pt-voice` đời đầu và `pt-c2`), và bộ đếm thực hành nhận
    // sự kiện theo tên. Mời một chủ đề trùng tên chủ đề đang theo là mời vào
    // đúng cái đang làm, với một bộ đếm dùng chung.
    final enrolledIds = enrollments.map((e) => e.themeId).toSet();
    final enrolledTitles = {
      for (final t in themes)
        if (enrolledIds.contains(t.themeId)) t.title,
    };
    final available = themes
        .where(
          (t) =>
              !enrolledIds.contains(t.themeId) &&
              !enrolledTitles.contains(t.title) &&
              !t.isRetired,
        )
        .toList();
    final activeCount = tryingThemeCount(enrollments);
    final canEnroll = entitlement.canEnrollPracticeTheme(activeCount);
    final quota = entitlement.maxActivePracticeThemes;

    // Chủ đề được đề xuất — cùng nguồn với tab Phát triển.
    final suggestion = ref.watch(wrPracticeSuggestionProvider);
    final suggestedId = suggestion?.theme.themeId;
    final rest = available.where((t) => t.themeId != suggestedId).toList();

    final themeById = {for (final t in themes) t.themeId: t};
    final activeThemes =
        <(PracticeTheme, PracticeEnrollment)>[
          for (final e in enrollments)
            if (themeById[e.themeId] case final t?) (t, e),
        ]..sort((a, b) {
          final sa = a.$2.startedAt;
          final sb = b.$2.startedAt;
          if (sa == null && sb == null) return 0;
          if (sa == null) return 1;
          if (sb == null) return -1;
          return sb.compareTo(sa);
        });

    return WrDetailScaffold(
      art: WrHeroArt.act,
      backLabel: tr('Phát triển', 'Develop'),
      eyebrow: tr('Chủ đề thực hành', 'Practice themes'),
      title: tr('Chủ đề thực hành', 'Practice themes'),
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Những điều bạn đang thử khác đi.',
              'Things you are trying differently.',
            ),
          ),
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),

        if (activeThemes.isNotEmpty) ...[
          WrCappedList<(PracticeTheme, PracticeEnrollment)>(
            items: activeThemes,
            noun: 'chủ đề',
            nounEn: 'themes',
            itemBuilder: (context, pair, _) =>
                _ActiveThemeCard(theme: pair.$1, enrollment: pair.$2),
          ),
          const SizedBox(height: 14),
        ],

        OutlinedButton(
          key: const Key('wr_themes_add_button'),
          onPressed: () => context.push(
            canEnroll
                ? '/wr/growth/add-theme'
                : '/wr/paywall?trigger=practice_limit',
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: WrTokens.bgSubtle,
            foregroundColor: WrTokens.textPrimary,
            minimumSize: const Size(double.infinity, 48),
            side: BorderSide(color: WrTokens.borderControl),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            wrKeepCompounds(tr('+ Tự thêm chủ đề', '+ Add a theme')),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 12),

        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: WrCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => context.push('/wr/context-docs'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.attach_file_rounded,
                            size: 16,
                            color: WrTokens.accentNavy,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              wrKeepCompounds(tr('Tải JD lên', 'Upload JD')),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: WrTokens.textTitle,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        wrKeepCompounds(
                          tr(
                            'Để phép thử bám sát công việc thật',
                            'Keep practices close to real work',
                          ),
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          color: WrTokens.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: WrCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => context.push('/wr/growth/learning'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wrKeepCompounds(tr('Vừa học được', 'Just learned')),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: WrTokens.textTitle,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        wrKeepCompounds(
                          tr('Lưu thành Cột mốc', 'Save as a Milestone'),
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          color: WrTokens.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        if (quota != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: WrParagraph(
              canEnroll
                  ? tr(
                      'Bạn đang mở $activeCount/$quota chủ đề.',
                      'You have $activeCount/$quota themes open.',
                    )
                  : tr(
                      'Bản miễn phí mở tối đa $quota chủ đề cùng lúc. '
                          'Hoàn thành một chủ đề để mở chỗ mới.',
                      'The free version opens up to $quota themes at once. '
                          'Finish one to make room.',
                    ),
              key: const Key('wr_growth_themes_quota'),
              style: TextStyle(
                fontSize: 14.5,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
          ),

        // Chủ đề được đề xuất, kèm lý do.
        if (suggestion != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: _SuggestionCard(
              suggestion: suggestion,
              situations: situations,
              need: ref.watch(wrDominantNeedProvider),
              canEnroll: canEnroll,
              isEnrolling: _enrolling.contains(suggestion.theme.themeId),
              onEnroll: () => _enroll(suggestion.theme.themeId),
              onPaywall: () => context.push('/wr/paywall'),
            ),
          )
        else if (available.isEmpty && activeThemes.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(
              wrKeepCompounds(
                tr(
                  'Bạn đã bắt đầu tất cả chủ đề hiện có.',
                  'You have started every theme available.',
                ),
              ),
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
          )
        else if (available.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: WrParagraph(
              tr(
                'Chủ đề thực hành được chọn từ những tình huống bạn gặp lại nhiều '
                    'lần. Bạn nhìn lại thêm vài lần nữa, hoặc làm bộ tự đánh giá, rồi '
                    'WorkReflection sẽ chỉ ra chủ đề hợp với bạn. Trong lúc chờ, bạn '
                    'vẫn tự chọn được ở danh sách bên dưới.',
                'Practice themes are drawn from the situations you meet again and '
                    'again. Look back a few more times, or take the conditions survey, and '
                    'WorkReflection will point out the theme that fits you. While '
                    'you wait, you can still pick from the list below.',
              ),
              style: TextStyle(
                fontSize: 14.5,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
          ),

        if (rest.isNotEmpty) ...[
          WrActionLink(
            key: const Key('wr_growth_themes_show_all'),
            label: _showAll
                ? tr('Thu gọn', 'Show less')
                : tr(
                    'Xem tất cả chủ đề (${rest.length})',
                    'See all themes (${rest.length})',
                  ),
            onTap: () => setState(() => _showAll = !_showAll),
          ),
          const SizedBox(height: 16),
        ],

        ...() {
          final rows = <Widget>[
            if (_showAll)
              for (final t in rest)
                _ThemeRow(
                  key: Key('wr_growth_theme_${t.themeId}'),
                  theme: t,
                  canEnroll: canEnroll,
                  isEnrolling: _enrolling.contains(t.themeId),
                  onEnroll: () => _enroll(t.themeId),
                  onPaywall: () => context.push('/wr/paywall'),
                ),
          ];
          if (rows.isEmpty) return const <Widget>[_TraChieuRow()];
          final at = traChieuInsertIndex([for (final t in rest) t.title]);
          return [...rows]..insert(at, const _TraChieuRow());
        }(),
      ],
    );
  }
}

class _ActiveThemeCard extends ConsumerWidget {
  const _ActiveThemeCard({required this.theme, required this.enrollment});

  final PracticeTheme theme;
  final PracticeEnrollment enrollment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final steps =
        ref.watch(practiceStepsProvider(theme.themeId)).valueOrNull ?? const [];
    final doneCount = steps.isNotEmpty
        ? steps
              .where((s) => enrollment.completedSteps.contains(s.stepId))
              .length
        : enrollment.completedSteps.length.clamp(0, 4);
    final isKeeping = doneCount >= 4 || enrollment.completedAt != null;

    return WrCard(
      onTap: () => context.push('/wr/growth/theme/${theme.themeId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  wrKeepCompounds(
                    isKeeping
                        ? tr('Đang duy trì', 'Maintaining')
                        : tr('Đang làm quen', 'Getting familiar'),
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentCoral,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: WrTokens.bgSubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  wrKeepCompounds(
                    tr('$doneCount/4 bước', '$doneCount/4 steps'),
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ),
            ],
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
          const SizedBox(height: 4),
          Text(
            wrKeepCompounds(
              practiceThemeSourceLabel(theme, enrollment.startedAt),
            ),
            style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
          ),
          const SizedBox(height: 12),
          WrStepBars(
            completedCount: doneCount,
            totalSteps: 4,
            activeColor: WrTokens.accentAquaText,
          ),
        ],
      ),
    );
  }
}

/// Thẻ chủ đề được đề xuất, kèm câu nói vì sao lại là chủ đề này.
class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.situations,
    required this.need,
    required this.canEnroll,
    required this.isEnrolling,
    required this.onEnroll,
    required this.onPaywall,
  });

  final PracticeSuggestion suggestion;
  final List<WrSituation> situations;
  final HumanNeed? need;
  final bool canEnroll;
  final bool isEnrolling;
  final VoidCallback onEnroll;
  final VoidCallback onPaywall;

  @override
  Widget build(BuildContext context) {
    final theme = suggestion.theme;
    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrEyebrow(tr('CHỦ ĐỀ ĐƯỢC ĐỀ XUẤT', 'SUGGESTED THEME')),
          const SizedBox(height: 10),
          WrParagraph(
            theme.title,
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.3,
            ),
            textAlign: TextAlign.start,
          ),
          if (theme.description != null) ...[
            const SizedBox(height: 6),
            WrParagraph(
              theme.description!,
              style: TextStyle(
                fontSize: 14.5,
                color: WrTokens.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          if (practiceSuggestionReason(suggestion, situations, need)
              case final reason?) ...[
            const SizedBox(height: 6),
            Text(
              wrKeepCompounds(reason),
              key: const Key('wr_growth_themes_reason'),
              style: TextStyle(
                fontSize: 13.5,
                color: WrTokens.textMuted,
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              key: Key('wr_growth_theme_${theme.themeId}'),
              onPressed: isEnrolling
                  ? null
                  : (canEnroll ? onEnroll : onPaywall),
              style: TextButton.styleFrom(
                backgroundColor: WrTokens.ctaBg,
                foregroundColor: WrTokens.ctaFg,
                minimumSize: const Size(double.infinity, 44),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: WrTokens.accentCoralMotif),
                ),
              ),
              child: isEnrolling
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        color: WrTokens.ctaFg,
                        strokeWidth: 1.5,
                      ),
                    )
                  : Text(
                      wrKeepCompounds(
                        canEnroll
                            ? tr('Bắt đầu', 'Start')
                            : tr('Mở với Premium', 'Open with Premium'),
                      ),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dòng Trà Chiều trong danh sách chủ đề — dẫn sang màn riêng, không ghi danh.
class _TraChieuRow extends StatelessWidget {
  const _TraChieuRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: GestureDetector(
        key: const Key('wr_growth_theme_tra_chieu'),
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/wr/tra-chieu'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    wrKeepCompounds(kTraChieuLabel),
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.35,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: WrTokens.accentAquaSoft,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    'Offline',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: WrTokens.accentAquaText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            WrParagraph(
              tr(
                'Đưa trải nghiệm “Nhìn lại” bước ra đời thực. Không chỉ là một bàn '
                    'trà, đây là không gian để bạn mượn câu chuyện của những người đi '
                    'làm khác soi chiếu lại mình, và nhận ra bản thân không hề đơn độc '
                    'trong những trăn trở hiện tại.',
                'Take the experience of looking back out into real life. This is more '
                    'than a table of tea; it is a space to borrow the stories of '
                    'other working people to see yourself, and to realise you are '
                    'not alone in what you are wrestling with.',
              ),
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  wrKeepCompounds(tr('Xem lịch các buổi', 'See the schedule')),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: WrTokens.accentCoral,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward,
                  size: 14,
                  color: WrTokens.accentCoral,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
    super.key,
    required this.theme,
    required this.canEnroll,
    required this.isEnrolling,
    required this.onEnroll,
    required this.onPaywall,
  });

  final PracticeTheme theme;
  final bool canEnroll;
  final bool isEnrolling;
  final VoidCallback onEnroll;
  final VoidCallback onPaywall;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WrParagraph(
            theme.title,
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
            textAlign: TextAlign.start,
          ),
          if (theme.description != null) ...[
            const SizedBox(height: 6),
            WrParagraph(
              theme.description!,
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textSecondary,
                height: 1.6,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (canEnroll)
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: isEnrolling ? null : onEnroll,
                style: TextButton.styleFrom(
                  backgroundColor: WrTokens.ctaBg,
                  foregroundColor: WrTokens.ctaFg,
                  minimumSize: const Size(double.infinity, 44),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: WrTokens.accentCoralMotif),
                  ),
                ),
                child: isEnrolling
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          color: WrTokens.ctaFg,
                          strokeWidth: 1.5,
                        ),
                      )
                    : Text(
                        wrKeepCompounds(tr('Bắt đầu', 'Start')),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            )
          else
            GestureDetector(
              onTap: onPaywall,
              child: Text(
                '⭐ Premium',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: WrTokens.amber,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
