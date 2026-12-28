// Hoàn tất — khép Episode (mockup v47, `screenReflectFlow` sau bước 4).
//
// Đây là nơi duy nhất Meaning được đưa vào Career Memory (WDA Invariant 6:
// chỉ những trải nghiệm đã được chuyển hóa mới được lưu).
//
// Hai tiêu đề như mockup: "Đã ghi nhận một cột mốc" khi lần này là một cột
// mốc theo luật Career Memory (`milestoneTextForStory` — cột mốc là cờ trên
// STORY, không phải bản ghi riêng), còn lại "Đã lưu vào Career Memory".
//
// Script Sprint 2: tình huống hoàn thành / học được (P-11, P-08) luôn là cột
// mốc; thẻ "Career Memory · Cột mốc" khi đó hiện TÊN tình huống.
// Bên dưới là "Điều được giữ lại": Insight người dùng vừa giữ ở bước 3.
//
// Nội dung hiển thị ở đây là GHI NHẬN, không phải diễn giải — nên bản miễn phí
// vẫn thấy đủ (yêu cầu khách #4).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/router/app_router.dart';
import '../../../auth/guest_session.dart';
import '../../../auth/presentation/wr_save_journey_sheet.dart';
import '../../episode_flow_controller.dart';
import '../../wr_providers.dart';
import '../widgets/wr_after_save.dart';
import '../../../../core/logic/wr_flow_error.dart';
import '../../../../core/logic/wr_career_memory_rules.dart'
    show closedStories, milestoneTextForStory, situationMilestoneKind;
import '../../../../core/logic/wr_reflect_v47.dart';
import '../../../../core/models/wr_episode.dart';
import '../../../../core/theme/wr_text.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/eyebrow.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/wr_motif.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../../../core/widgets/wr_sheet.dart';

/// Mockup v47: sheet lưu hành trình hiện sau màn Xong 1100ms.
const kSaveSheetDelay = Duration(milliseconds: 1100);

class WrDoneScreen extends ConsumerStatefulWidget {
  const WrDoneScreen({super.key});

  @override
  ConsumerState<WrDoneScreen> createState() => _WrDoneScreenState();
}

class _WrDoneScreenState extends ConsumerState<WrDoneScreen> {
  bool _integrating = true;
  String? _meaning;
  String? _situationCode;

  /// Episode vừa khép, để xét Cột mốc.
  ReflectionEpisode? _closed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _integrate());
  }

  Future<void> _integrate() async {
    final episode = ref.read(episodeFlowProvider);
    _meaning = episode?.draftMeaning;
    _situationCode = episode?.situationCode;
    _closed = episode;
    try {
      await ref.read(episodeFlowProvider.notifier).integrate();
      await setSeenOnboarding();
      ref.invalidate(seenOnboardingProvider);
    } catch (e, s) {
      logFlowError('integrate', e, s);
      /* best-effort: nội dung đã được ghi ở từng bước */
    }
    if (mounted) setState(() => _integrating = false);
    await _inviteGuestToSave();
  }

  /// Khách vừa xong lần nhìn lại đầu tiên: mời lưu hành trình (mockup v47,
  /// `saveSheetHTML`). Trễ 1,1 giây như mockup, để người dùng kịp đọc màn
  /// Xong trước khi bị hỏi. Mỗi khách chỉ được mời tự động một lần; "Để sau"
  /// thì lối lưu vẫn nằm ở màn Tài khoản.
  Future<void> _inviteGuestToSave() async {
    if (!ref.read(isGuestProvider)) return;
    final uid = ref.read(currentUserIdProvider);
    if (uid == null || await saveSheetSeen(uid)) return;
    await Future<void>.delayed(kSaveSheetDelay);
    if (!mounted || !ref.read(isGuestProvider)) return;
    await markSaveSheetSeen(uid);
    if (!mounted) return;
    await showSaveJourneySheet(context);
  }

  /// Tên tình huống vừa nhìn lại, theo ngôn ngữ đang bật.
  String? _situationTitle() {
    final code = _situationCode;
    if (code == null) return null;
    final all = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    for (final s in all) {
      if (s.code == code) return s.text;
    }
    return null;
  }

  /// Câu Cột mốc nếu lần nhìn lại vừa khép là một "lần đầu".
  String? _milestone(List<ReflectionEpisode>? episodes) {
    final episode = _closed;
    if (episode == null || episodes == null) return null;
    final previous = closedStories([
      for (final e in episodes)
        if (e.id != episode.id) e,
    ]);
    return milestoneTextForStory(story: episode, previousStories: previous);
  }

  void _leaveFlow() {
    ref.read(episodeFlowProvider.notifier).leave();
    ref.read(pendingEnergyProvider.notifier).state = null;
  }

  void _home() {
    _leaveFlow();
    if (ref.read(isGuestProvider)) {
      context.go('/auth/save');
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = _integrating
        ? null
        : ref.watch(wrEpisodeHistoryProvider).valueOrNull;
    // Tình huống hoàn thành / học được: cột mốc ngay, không chờ lịch sử.
    final completion = situationMilestoneKind(_situationCode) != null;
    final milestone = completion
        ? (_situationTitle() ?? _milestone(history))
        : _milestone(history);

    return Align(
      alignment: Alignment.bottomCenter,
      child: WrSheetFrame(
        showCloseButton: false,
        scrollable: true,
        avoidKeyboard: true,
        contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    wrKeepCompounds(tr('Chiêm nghiệm sâu', 'Deep reflection')),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                ),
                GestureDetector(
                  key: const Key('wr_flow_close'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _integrating ? null : _home,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Text(
                      wrKeepCompounds(tr('Đóng', 'Close')),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.accentNavy,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _integrating
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          wrKeepCompounds(tr('Đang lưu lại…', 'Saving…')),
                          style: TextStyle(
                            fontSize: 15,
                            color: WrTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : _doneBody(milestone: milestone, completion: completion),
          ],
        ),
      ),
    );
  }

  Widget _doneBody({String? milestone, bool completion = false}) {
    final kept = _meaning?.trim();
    final record = ref.read(episodeFlowProvider.notifier).lastCompletion;
    return Column(
      key: const Key('wr_done_body'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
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
        const SizedBox(height: 16),
        Text(
          wrKeepCompounds(
            milestone != null ? kDoneMilestoneTitle : kDoneSavedTitle,
          ),
          key: const Key('wr_done_title'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: WrText.serifFamily,
            fontSize: 21,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 8),
        WrParagraph(
          milestone == null
              ? kDoneSavedNote
              : (completion ? kDoneCompletionNote : kDoneMilestoneNote),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        if (record != null && record.createdTheme)
          _MemoryNote(
            key: const Key('wr_done_theme'),
            eyebrow: tr(
              'Dấu ấn hành trình · Chủ đề',
              'Journey marks · Theme',
            ),
            child: WrParagraph(
              tr(
                'Chuyện này đã quay lại đủ nhiều để được gọi tên thành một chủ đề.',
                'This situation has returned often enough to be named as a theme.',
              ),
              style: TextStyle(
                fontSize: 14,
                color: WrTokens.textTitle,
                height: 1.45,
              ),
              textAlign: TextAlign.start,
            ),
          ),
        if (kept != null && kept.isNotEmpty)
          _MemoryNote(
            key: const Key('wr_done_kept'),
            eyebrow: kDoneKept,
            child: WrParagraph(
              '“$kept”',
              style: WrText.serifQuote(
                fontSize: 14.5,
                color: WrTokens.textTitle,
                height: 1.6,
              ),
              textAlign: TextAlign.start,
            ),
          ),
        if (milestone != null)
          _MemoryNote(
            key: const Key('wr_done_milestone'),
            eyebrow: tr(
              'Dấu ấn hành trình · Cột mốc',
              'Journey marks · Milestone',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WrParagraph(
                  milestone,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.start,
                ),
                const SizedBox(height: 5),
                Text(
                  wrKeepCompounds(
                    tr('Được ghi nhận hôm nay', 'Recorded today'),
                  ),
                  style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        // Khách chưa có tài khoản đi thẳng tới bước lưu hành trình.
        if (_closed case final closed? when !ref.watch(isGuestProvider)) ...[
          WrAfterSave(episode: closed, onLeave: _leaveFlow),
          const SizedBox(height: 10),
        ],
        WrPillButton(
          key: const Key('wr_flow_primary'),
          label: kDoneHome,
          variant: WrPillVariant.coral,
          onPressed: _home,
        ),
      ],
    );
  }
}

class _MemoryNote extends StatelessWidget {
  const _MemoryNote({super.key, required this.eyebrow, required this.child});

  final String eyebrow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(0, 12, 0, 4),
      decoration: BoxDecoration(
        color: WrTokens.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const WrMotif(kind: WrMotifKind.ringNavy, small: true),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WrEyebrow(eyebrow, color: WrTokens.accentCoral),
                const SizedBox(height: 5),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
