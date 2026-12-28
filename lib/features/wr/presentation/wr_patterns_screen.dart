// Điểm lặp lại — Màn hình tầng trong của tab Hiểu mình (ảnh 08).
// Nguồn sự thật: `repeatedSituations` trên `kWrRepeatWindowDays` (30) lần
// nhìn lại gần nhất. Chạm một thẻ để mở chi tiết `/wr/pattern/:code` (ảnh 09).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_career_health.dart';
import '../../../core/logic/wr_repeated_situations.dart';
import '../../../core/logic/wr_thresholds.dart';
import '../../../core/models/wr_content.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_app_background.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_pill_back.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../label_providers.dart';
import '../wr_providers.dart';
import 'wr_discover_screen.dart' show situationLabelFor;

class WrPatternsScreen extends ConsumerWidget {
  const WrPatternsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodes = ref.watch(wrValidNeedEpisodesProvider);
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final sitMap = {for (final s in situations) s.code: s.text};
    final sitObjMap = {for (final s in situations) s.code: s};

    final repeated = repeatedInWindow(episodes, now: DateTime.now());
    final topPad = MediaQuery.paddingOf(context).top;

    return WrAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            Stack(
              children: [
                WrHeroHeader.compact(
                  art: WrHeroArt.understand,
                  title: tr('Điểm lặp lại', 'What keeps coming back'),
                  subtitle: tr(
                    'Điều đang quay lại trong $kWrRepeatWindowDays ngày qua.',
                    'What has been returning over the past '
                        '$kWrRepeatWindowDays days.',
                  ),
                ),
                Positioned(
                  top: topPad + 8,
                  left: 20,
                  right: 20,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: WrPillBack(
                          label: tr('Hiểu mình', 'Understand'),
                          onTap: () {
                            final router = GoRouter.maybeOf(context);
                            if (router != null && router.canPop()) {
                              router.pop();
                            } else if (router != null) {
                              router.go('/wr/discover');
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      const WrProfileAvatar(),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: WrHeroHeader.kContentGap),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: repeated.isEmpty
                  ? WrEmptyCard(
                      body: recentSituationIds(episodes).isEmpty
                          ? tr(
                              'Sau vài lần nhìn lại có chọn tình huống, những '
                                  'điều lặp lại sẽ hiện ra ở đây.',
                              'After a few look-backs where you pick a '
                                  'situation, the things that repeat will show '
                                  'up here.',
                            )
                          : tr(
                              'Chưa điều nào trở lại đủ '
                                  '$kRepeatedSituationsMinCount lần trong '
                                  '$kWrRepeatWindowDays ngày. Những gì '
                                  'bạn đã ghi vẫn còn nguyên trong Hành trình.',
                              'Nothing has come back '
                                  '$kRepeatedSituationsMinCount times in '
                                  '$kWrRepeatWindowDays days yet. '
                                  'Everything you recorded is still there in '
                                  'your Journey.',
                            ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        WrCappedList<RepeatedSituation>(
                          items: repeated,
                          noun: tr('điểm lặp lại', 'patterns'),
                          nounEn: 'patterns',
                          maxVisible: kWrListMax,
                          gap: 12,
                          itemBuilder: (context, item, _) {
                            final sit = sitObjMap[item.situationCode];
                            final pillarName = sit == null
                                ? null
                                : _pillarDisplay(sit);
                            final sub = tr(
                              '${item.count} lần trong $kWrRepeatWindowDays ngày',
                              '${item.count} times in $kWrRepeatWindowDays days',
                            );
                            return WrCard(
                              key: Key('wr_patterns_row_${item.situationCode}'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 16,
                              ),
                              onTap: () => context.push(
                                '/wr/pattern/${item.situationCode}',
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          wrKeepCompounds(
                                            situationLabelFor(
                                              sitMap,
                                              item.situationCode,
                                            ),
                                          ),
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w600,
                                            color: WrTokens.textTitle,
                                            height: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          wrKeepCompounds(
                                            pillarName == null
                                                ? sub
                                                : '$sub · $pillarName',
                                          ),
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            color: WrTokens.textSecondary,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: WrTokens.textMuted,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        Text(
                          wrKeepCompounds(
                            tr(
                              'Một chuyện cần quay lại từ $kRepeatedSituationsMinCount lần trở lên trong $kWrRepeatWindowDays ngày thì mới hiện ở đây. Danh sách làm mới theo từng ngày.',
                              'Something shows up here once it has come back $kRepeatedSituationsMinCount times or more in $kWrRepeatWindowDays days. The list refreshes daily.',
                            ),
                          ),
                          key: const Key('wr_patterns_threshold_note'),
                          style: TextStyle(
                            fontSize: 13,
                            color: WrTokens.textMuted,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static String? _pillarDisplay(WrSituation situation) =>
      pillarOfSituation(situation)?.displayName;
}
