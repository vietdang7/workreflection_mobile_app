import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/vn_date.dart';
import '../../../core/logic/wr_display_name.dart';
import '../../../core/logic/wr_home_surface.dart';
import '../../../core/logic/wr_quick_capture.dart';
import '../../../core/models/wr_episode.dart';
import '../../../core/logic/wr_repeated_situations.dart';
import '../../../core/models/checkin.dart';
import '../../../core/theme/wr_text.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_app_background.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_small_button.dart';
import '../../../core/widgets/wr_step_bars.dart';
import '../../../core/widgets/wr_title_text.dart';
import '../../profile/profile_providers.dart';
import '../episode_flow_controller.dart';
import '../growth_providers.dart';
import '../mood_content_providers.dart';
import '../wr_providers.dart';
import 'flow/wr_quick_capture_sheet.dart';
import 'wr_mood_reader_screen.dart';

typedef CheckinOption = ({
  String id,
  String label,
  CheckinEnergy energy,
  Mood mood,
});

/// Sáu ô check-in theo đúng thứ tự dữ liệu (nhóm cảm xúc khó trước, tích cực sau).
List<CheckinOption> get kCheckinOptions => [
  (
    id: 'stress',
    label: tr('Tôi đang\ncăng thẳng', 'I feel\ntense'),
    energy: CheckinEnergy.low,
    mood: Mood.stressed,
  ),
  (
    id: 'tired',
    label: tr('Tôi mệt mỏi\ncần nghỉ ngơi', 'I am tired,\nneed rest'),
    energy: CheckinEnergy.low,
    mood: Mood.tired,
  ),
  (
    id: 'foggy',
    label: tr('Tôi thấy\nmơ hồ', 'I feel\nunclear'),
    energy: CheckinEnergy.ok,
    mood: Mood.foggy,
  ),
  (
    id: 'outofsync',
    label: tr('Tôi thấy\nmọi thứ lệch nhau', 'Things feel\nout of sync'),
    energy: CheckinEnergy.ok,
    mood: Mood.outofsync,
  ),
  (
    id: 'ok',
    label: tr('Tôi\nkhá ổn', 'I am\ndoing okay'),
    energy: CheckinEnergy.ok,
    mood: Mood.okay,
  ),
  (
    id: 'happy',
    label: tr('Tôi\nđang vui', 'I am\nfeeling good'),
    energy: CheckinEnergy.good,
    mood: Mood.happy,
  ),
];

/// Nhãn ngắn trên lưới 3×2 của ảnh `01_hom-nay.webp` và `02_hom-nay_da-chon-cam-xuc.webp`.
String _shortMoodTileLabel(String id) => switch (id) {
  'stress' => tr('Căng thẳng', 'Tense'),
  'tired' => tr('Mệt mỏi', 'Drained'),
  'foggy' => tr('Mơ hồ', 'Unclear'),
  'outofsync' => tr('Lệch nhịp', 'Out of sync'),
  'ok' => tr('Khá ổn', 'Doing okay'),
  'happy' => tr('Đang vui', 'Feeling good'),
  _ => '',
};

IconData _moodTileIcon(String id) => switch (id) {
  'stress' => Icons.air_rounded,
  'tired' => Icons.dark_mode_outlined,
  'foggy' => Icons.waves_rounded,
  'outofsync' => Icons.short_text_rounded,
  'ok' => Icons.eco_outlined,
  'happy' => Icons.wb_sunny_outlined,
  _ => Icons.circle_outlined,
};

Color _moodTileAccent(String id) => switch (id) {
  'stress' || 'outofsync' => WrTokens.accentCoral,
  'tired' || 'foggy' => WrTokens.accentNavy,
  'ok' || 'happy' => WrTokens.accentAquaText,
  _ => WrTokens.accentNavy,
};

String _moodPromptSubtitle(Mood mood) => switch (mood) {
  Mood.stressed => tr(
    'Đừng cố sắp xếp cho gọn, chỉ cần viết 1–2 câu điều làm bạn căng nhất.',
    'No need to organize it, just jot 1–2 lines about what feels heaviest.',
  ),
  Mood.tired => tr(
    'Ngày cạn năng lượng chỉ cần 1 dòng ngắn hoặc 30 giây nói ra là đủ rồi.',
    'On a low-energy day, one short line or 30 seconds speaking is enough.',
  ),
  Mood.foggy => tr(
    'Khi mọi thứ còn mơ hồ, đặt thành vài chữ ngắn cũng đã giúp nhẹ đầu hơn.',
    'When things feel unclear, putting a few words down can lighten the load.',
  ),
  Mood.outofsync => tr(
    'Ghi lại một khoảnh khắc làm bạn thấy lệch nhịp, không cần giải thích dài.',
    'Note one moment that felt out of sync, no long explanation needed.',
  ),
  Mood.okay => tr(
    'Một ngày bình ổn, ghi nhanh một điều bạn muốn nhớ lại sau này.',
    'A steady day, capture one short thing worth remembering later.',
  ),
  Mood.happy => tr(
    'Giữ lại điều vừa làm bạn có năng lượng hôm nay trước khi nó trôi qua.',
    'Hold on to what gave you energy today before it slips away.',
  ),
};

class WrHomeScreen extends ConsumerWidget {
  const WrHomeScreen({super.key});

  static List<String> get _weekdays => [
    tr('Thứ Hai', 'Monday'),
    tr('Thứ Ba', 'Tuesday'),
    tr('Thứ Tư', 'Wednesday'),
    tr('Thứ Năm', 'Thursday'),
    tr('Thứ Sáu', 'Friday'),
    tr('Thứ Bảy', 'Saturday'),
    tr('Chủ Nhật', 'Sunday'),
  ];

  static const _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String _dateLabel() {
    final now = todayVn();
    final day = _weekdays[now.weekday - 1];
    return tr(
      '$day, ${now.day} tháng ${now.month}',
      '$day, ${_monthsEn[now.month - 1]} ${now.day}',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final greetingName = ref.watch(greetingNameProvider);
    final displayName = greetingName ?? '';
    final todayCheckin = ref.watch(todayCheckinProvider).valueOrNull;
    final todayMood = todayCheckin?.mood;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 36),
        children: [
          WrHeroHeader.home(
            key: const Key('wr_home_hero'),
            overline: _dateLabel(),
            title: wrGreeting(greetingName),
            subtitle: tr(
              'Dừng lại một chút, lắng nghe trạng thái của bạn hôm nay.',
              'Pause for a moment, listen to how you feel today.',
            ),
            trailing: WrProfileAvatar(
              key: const Key('wr_home_profile_button'),
              displayName: displayName,
            ),
          ),
          const SizedBox(height: WrHeroHeader.kContentGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _CheckinQuestion(),
                if (todayMood != null) const _MoodContentSection(),
                const SizedBox(height: 20),
                _CaptureSection(todayCheckin: todayCheckin),
                const _ForTodaySection(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 1 · "Hôm nay bạn thế nào?" + lưới 3×2
// ---------------------------------------------------------------------------

String checkinTodayPhrase(String id) => switch (id) {
  'stress' => tr('căng thẳng', 'feel tense'),
  'tired' => tr('mệt mỏi cần nghỉ ngơi', 'are tired and need rest'),
  'foggy' => tr('thấy mơ hồ', 'feel unclear'),
  'outofsync' => tr('thấy mọi thứ lệch nhau', 'feel things are out of sync'),
  'ok' => tr('khá ổn', 'are doing okay'),
  'happy' => tr('vui', 'are feeling good'),
  _ => '',
};

/// Chạm một ô cảm xúc: ghi check-in và đặt mood cho phiên/nền hiện tại.
void startReflectionFromCheckin(WidgetRef ref, CheckinOption option) {
  ref.read(pendingEnergyProvider.notifier).state = option.energy;
  ref.read(pendingMoodProvider.notifier).state = option.mood;
  ref.read(wrAppMoodProvider.notifier).state = option.id;
  ref.read(episodeFlowProvider.notifier).leave();
  ref
      .read(episodeFlowProvider.notifier)
      .saveCheckin(energy: option.energy, mood: option.mood);
}

const double kCheckinLabelFontSize = 14.5;

class _CheckinQuestion extends ConsumerWidget {
  const _CheckinQuestion();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayMood = ref.watch(todayCheckinProvider).valueOrNull?.mood;
    final selectedId = todayMood == null
        ? null
        : kCheckinOptions
              .where((o) => o.mood == todayMood)
              .map((o) => o.id)
              .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WrTitleText(
          tr('Hôm nay bạn thế nào?', 'How are you today?'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        for (var row = 0; row < kCheckinOptions.length; row += 3) ...[
          if (row > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var col = 0; col < 3; col++) ...[
                  if (col > 0) const SizedBox(width: 10),
                  Expanded(
                    child: row + col < kCheckinOptions.length
                        ? _CheckinTile(
                            option: kCheckinOptions[row + col],
                            selected:
                                kCheckinOptions[row + col].id == selectedId,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CheckinTile extends ConsumerWidget {
  const _CheckinTile({required this.option, required this.selected});

  final CheckinOption option;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = _shortMoodTileLabel(option.id);
    final accent = _moodTileAccent(option.id);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        key: Key('wr_home_checkin_${option.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => startReflectionFromCheckin(ref, option),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 92),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          decoration: BoxDecoration(
            color: WrTokens.bgCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? WrTokens.textTitle : WrTokens.borderControl,
              width: selected ? 1.5 : 1,
            ),
            boxShadow: WrTokens.shadowCard,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_moodTileIcon(option.id), size: 24, color: accent),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  wrKeepCompounds(label),
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: kCheckinLabelFontSize,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: WrTokens.textTitle,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2 · Thẻ nghe audio ngay sau khi chọn cảm xúc (ảnh 02)
// ---------------------------------------------------------------------------

class _MoodContentSection extends ConsumerWidget {
  const _MoodContentSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mood = ref.watch(todayCheckinProvider).valueOrNull?.mood;
    final items = ref.watch(wrTodayMoodContentProvider).valueOrNull ?? const [];

    if (mood == null || items.isEmpty) return const SizedBox.shrink();

    final item = audioFirst(items).first;

    return Padding(
      key: const Key('wr_home_mood_content'),
      padding: const EdgeInsets.only(top: 14),
      child: WrMoodAudioPlayer(
        item: item,
        compact: true,
        mood: mood,
        onReadMore: () => context.push('/wr/mood-content/${item.id}'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3 · Khối "Ghi lại" (Lưu lại khoảnh khắc · Ghi nhanh · Chiêm nghiệm sâu)
// ---------------------------------------------------------------------------

class _CaptureSection extends ConsumerWidget {
  const _CaptureSection({required this.todayCheckin});

  final Checkin? todayCheckin;

  void _openDeepReflection(BuildContext context, WidgetRef ref) {
    final checkin = todayCheckin;
    ref.read(episodeFlowProvider.notifier).leave();
    if (checkin != null) {
      ref.read(pendingEnergyProvider.notifier).state = checkin.energy;
      ref.read(pendingMoodProvider.notifier).state = checkin.mood;
      context.push('/wr/flow/step');
    } else {
      context.push('/wr/flow/energy');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mood = todayCheckin?.mood;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wrKeepCompounds(tr('Ghi lại', 'Capture')),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        WrCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (mood != null) ...[
                Text(
                  wrKeepCompounds(_moodPromptSubtitle(mood)),
                  style: TextStyle(
                    fontSize: 15,
                    color: WrTokens.textSecondary,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              WrPillButton(
                key: const Key('wr_home_save_moment'),
                label: tr('Lưu lại khoảnh khắc', 'Save a moment'),
                variant: WrPillVariant.coral,
                onPressed: () =>
                    openQuickCaptureSheet(context, voiceFirst: false),
              ),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('wr_home_quick_note'),
                        onPressed: () =>
                            openQuickCaptureSheet(context, voiceFirst: true),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: WrTokens.bgSubtle,
                          foregroundColor: WrTokens.textTitle,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          side: BorderSide(color: WrTokens.borderControl),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: Icon(
                          Icons.mic_none_rounded,
                          size: 19,
                          color: WrTokens.textTitle,
                        ),
                        label: Text(
                          wrKeepCompounds(tr('Ghi nhanh', 'Quick note')),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: WrTokens.textTitle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('wr_home_deep_reflect'),
                        onPressed: () => _openDeepReflection(context, ref),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: WrTokens.bgSubtle,
                          foregroundColor: WrTokens.textTitle,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          side: BorderSide(color: WrTokens.borderControl),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          wrKeepCompounds(
                            tr('Chiêm nghiệm sâu', 'Deep reflection'),
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: WrTokens.textTitle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4 · Khối "Dành cho hôm nay" — chỉ dùng dữ liệu thật từ app
// ---------------------------------------------------------------------------

class _ForTodaySection extends ConsumerWidget {
  const _ForTodaySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(wrPendingPracticeStepProvider).valueOrNull;
    final todayMood = ref.watch(todayCheckinProvider).valueOrNull?.mood;
    final episodes =
        ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
    final checkins =
        ref.watch(wrRecentCheckinsProvider).valueOrNull ?? const [];

    final notices = <Widget>[];

    if (pending != null) {
      notices.add(_ContinueTodayCard(pending: pending));
    }

    // Ghi nhanh đã lưu mà chưa gắn tình huống (bấm "Để sau").
    final unlabeled = unlabeledQuickCaptures(episodes);
    if (unlabeled.isNotEmpty) {
      notices.add(_QuickLabelQueueCard(items: unlabeled));
    }

    if (_shouldShowProfileNudge(ref)) {
      notices.add(const WrProfileNudgeCard());
    }

    if (todayMood != null &&
        lastWrittenForMood(
              episodes: episodes,
              checkins: checkins,
              mood: todayMood,
              todayVn: todayVn(),
            ) !=
            null) {
      notices.add(const _LatestInsightSection());
    }

    if (notices.isEmpty) return const SizedBox.shrink();

    final remaining = notices.length - 1;

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(tr('Dành cho hôm nay', 'For today')),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          notices.first,
          if (remaining > 0) ...[
            const SizedBox(height: 12),
            GestureDetector(
              key: const Key('wr_home_more_notices'),
              behavior: HitTestBehavior.opaque,
              onTap: () => showWrSheet<void>(
                context: context,
                label: tr('Dành cho hôm nay', 'For today'),
                closeLabel: tr('Đóng', 'Close'),
                builder: (_) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 1; i < notices.length; i++) ...[
                      if (i > 1) const SizedBox(height: 12),
                      notices[i],
                    ],
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  wrKeepCompounds(
                    tr(
                      'Xem thêm $remaining điều khác →',
                      'See $remaining more →',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentNavy,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static bool _shouldShowProfileNudge(WidgetRef ref) {
    if (ref.watch(profileNudgeDismissedProvider)) return false;
    final insights = ref.watch(insightCountProvider).valueOrNull;
    final cc = ref.watch(ccProfileProvider).valueOrNull;
    if (insights == null || cc == null) return false;
    if (insights < kProfileNudgeInsightThreshold) return false;
    final experience = cc['total_work_experience'] as String?;
    return experience == null || experience.trim().isEmpty;
  }
}

/// Hàng chờ ghi nhanh chưa gắn tình huống (rules/ai-layers.json: "dưới ngưỡng
/// thì lưu không nhãn và vào hàng chờ"). Bấm là mở bước chọn tình huống cho
/// ghi nhanh mới nhất.
class _QuickLabelQueueCard extends StatelessWidget {
  const _QuickLabelQueueCard({required this.items});

  final List<ReflectionEpisode> items;

  @override
  Widget build(BuildContext context) {
    final first = items.first;
    final n = items.length;
    return WrCard(
      key: const Key('wr_home_quick_queue'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(
              tr(
                'Có $n ghi nhanh chưa gắn tình huống',
                n == 1
                    ? '1 quick note has no situation yet'
                    : '$n quick notes have no situation yet',
              ),
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: WrTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '“${quickCaptureText(first)}”',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 12),
          WrPillButton(
            key: const Key('wr_home_quick_queue_open'),
            label: tr('Gắn tình huống', 'Pick a situation'),
            variant: WrPillVariant.coral,
            onPressed: () => openQuickLabelSheet(context, first),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Các thẻ con trong "Dành cho hôm nay" (giữ nguyên tên lớp & Key cho test)
// ---------------------------------------------------------------------------

const int kProfileNudgeInsightThreshold = 3;

class WrProfileNudgeCard extends ConsumerWidget {
  const WrProfileNudgeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(profileNudgeDismissedProvider)) {
      return const SizedBox.shrink();
    }

    final insights = ref.watch(insightCountProvider).valueOrNull;
    final cc = ref.watch(ccProfileProvider).valueOrNull;
    if (insights == null || cc == null) return const SizedBox.shrink();

    if (insights < kProfileNudgeInsightThreshold) {
      return const SizedBox.shrink();
    }
    final experience = cc['total_work_experience'] as String?;
    if (experience != null && experience.trim().isNotEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      key: const Key('wr_home_profile_nudge'),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DottedBorderBox(
            child: Text(
              wrKeepCompounds(
                tr(
                  'Cho mình biết bạn đi làm được bao lâu để những gợi ý sát hơn nhé',
                  'Tell us how long you have been working so the prompts fit you better',
                ),
              ),
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  key: const Key('wr_home_profile_nudge_fill'),
                  onPressed: () => context.push('/profile/my-info'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WrTokens.ctaBg,
                    foregroundColor: WrTokens.ctaFg,
                    elevation: 0,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    wrKeepCompounds(tr('Điền ngay', 'Fill in now')),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const Key('wr_home_profile_nudge_dismiss'),
                  onPressed: () => ref
                      .read(profileNudgeDismissedProvider.notifier)
                      .dismiss(),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: WrTokens.bgSubtle,
                    foregroundColor: WrTokens.textSecondary,
                    side: BorderSide(color: WrTokens.borderControl),
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    wrKeepCompounds(tr('Bỏ qua', 'Skip')),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DottedBorderBox extends StatelessWidget {
  const DottedBorderBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(color: WrTokens.borderControl),
      child: Container(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color});

  final Color color;
  static const double _radius = 18;
  static const double _dash = 5;
  static const double _gap = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(_radius),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = (d + _dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d = end + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color;
}

const int kUnfinishedReflectionMaxDaysAgo = 1;

class WrUnfinishedReflectionCard extends ConsumerWidget {
  const WrUnfinishedReflectionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkedIn = ref.watch(todayCheckinProvider).valueOrNull != null;
    if (!checkedIn) return const SizedBox.shrink();

    final openRaw = ref.watch(wrOpenEpisodeProvider).valueOrNull;
    final touchedAt = openRaw?.updatedAt ?? openRaw?.openedAt;
    final open =
        openRaw == null ||
            (touchedAt != null &&
                daysAgoVn(touchedAt) > kUnfinishedReflectionMaxDaysAgo)
        ? null
        : openRaw;

    final episodes =
        ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];

    final today = todayVn();
    bool isToday(DateTime? at) {
      if (at == null) return false;
      final vn = at.toUtc().add(const Duration(hours: 7));
      return vn.year == today.year &&
          vn.month == today.month &&
          vn.day == today.day;
    }

    final startedToday = episodes.any((e) => isToday(e.openedAt));
    if (open == null && startedToday) return const SizedBox.shrink();

    final (eyebrow, line) = open != null
        ? (
            tr('Chiêm nghiệm đang dở', 'Reflection in progress'),
            tr(
              'Bạn đang có một câu chuyện chưa hoàn thành. Tiếp tục viết tiếp '
                  'từ chỗ dừng lại nhé!',
              'You have a story you never finished. Pick it up from where you '
                  'left off.',
            ),
          )
        : (
            tr('Còn một bước nữa', 'One step left'),
            tr(
              'Bạn đã ghi cảm xúc hôm nay, nhưng chưa chọn điều muốn nhìn lại.',
              'You logged how you feel today, but have not chosen what to look back on.',
            ),
          );

    return GestureDetector(
      key: const Key('wr_home_unfinished_reflection'),
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        if (open != null) {
          await ref.read(episodeFlowProvider.notifier).resume(open);
        }
        if (context.mounted) context.push('/wr/flow/step');
      },
      child: WrCard(
        key: const Key('wr_home_unfinished_link'),
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(WrCard.kRadius),
          child: Stack(
            children: [
              const WrMotif(kind: WrMotifKind.arcs, small: true),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wrKeepCompounds(eyebrow),
                      style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
                    ),
                    const SizedBox(height: 6),
                    WrParagraph(
                      line,
                      style: TextStyle(
                        fontFamily: WrText.serifFamily,
                        fontSize: 16.5,
                        color: WrTokens.textTitle,
                        height: 1.45,
                      ),
                      textAlign: TextAlign.start,
                    ),
                    const SizedBox(height: 12),
                    WrSmallButton(
                      label: tr('Làm tiếp', 'Continue'),
                      onTap: () async {
                        if (open != null) {
                          await ref
                              .read(episodeFlowProvider.notifier)
                              .resume(open);
                        }
                        if (context.mounted) context.push('/wr/flow/step');
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WrSystemNoticeCard extends ConsumerWidget {
  const WrSystemNoticeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkin = ref.watch(todayCheckinProvider).valueOrNull;
    if (checkin == null) return const SizedBox.shrink();

    final episodes =
        ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final notice = systemNotice(
      recent: recentSituationIds(episodes),
      situations: situations,
      mood: checkin.mood,
    );

    if (notice == null) return const SizedBox.shrink();

    return GestureDetector(
      key: const Key('wr_home_system_notice'),
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/wr/pattern/${notice.situationCode}'),
      child: WrCard(
        key: const Key('wr_home_notice_link'),
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(WrCard.kRadius),
          child: Stack(
            children: [
              const WrMotif(kind: WrMotifKind.arcs, small: true),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wrKeepCompounds(tr('Thử để ý hôm nay', 'Notice today')),
                      style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      wrKeepCompounds(notice.sentence),
                      style: TextStyle(
                        fontFamily: WrText.serifFamily,
                        fontSize: 16.5,
                        color: WrTokens.textTitle,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    WrSmallButton(
                      label: tr('Vì sao có gợi ý này', 'Why this suggestion'),
                      kind: WrSmallButtonKind.ghost,
                      onTap: () =>
                          context.push('/wr/pattern/${notice.situationCode}'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LatestInsightSection extends ConsumerWidget {
  const _LatestInsightSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayMood = ref.watch(todayCheckinProvider).valueOrNull?.mood;
    if (todayMood == null) return const SizedBox.shrink();

    final line = lastWrittenForMood(
      episodes: ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [],
      checkins: ref.watch(wrRecentCheckinsProvider).valueOrNull ?? const [],
      mood: todayMood,
      todayVn: todayVn(),
    );
    if (line == null) return const SizedBox.shrink();

    final date =
        '${line.date.day.toString().padLeft(2, '0')}/'
        '${line.date.month.toString().padLeft(2, '0')}';

    return WrCardMinimal(
      key: const Key('wr_home_latest_insight'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              wrKeepCompounds(
                tr(
                  'Lần gần nhất bạn thấy như vậy',
                  'The last time you felt this way',
                ),
              ),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: WrTokens.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            wrKeepCompounds('“${line.text}”'),
            key: const Key('wr_home_latest_insight_text'),
            style: WrText.serifQuote(
              fontSize: 16,
              color: WrTokens.textTitle,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(date),
            key: const Key('wr_home_latest_insight_date'),
            style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: WrTokens.divider)),
            ),
            child: Text(
              wrKeepCompounds(
                tr(
                  'Không cần làm gì với điều này. Chỉ là một dòng bạn từng '
                      'viết, trong một ngày giống hôm nay.',
                  'No need to do anything with this. Just a line you once '
                      'wrote, on a day like today.',
                ),
              ),
              style: TextStyle(
                fontSize: 13,
                color: WrTokens.textMuted,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueTodayCard extends StatelessWidget {
  const _ContinueTodayCard({required this.pending});

  final PendingPracticeStep pending;

  @override
  Widget build(BuildContext context) {
    final total = pending.totalSteps > 0 ? pending.totalSteps : 4;
    final d = pending.completedCount.clamp(0, total);
    final n = pending.stepNumber > 0 ? pending.stepNumber : d + 1;
    final desc = pending.step.content ?? pending.step.title;

    return WrCard(
      key: const Key('wr_home_continue_today'),
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(WrCard.kRadius),
        child: Stack(
          children: [
            const WrMotif(kind: WrMotifKind.arcs, small: true),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          wrKeepCompounds(
                            tr('Tiếp tục hôm nay', 'Continue today'),
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: WrTokens.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        wrKeepCompounds(
                          tr('Bước $n / $total', 'Step $n / $total'),
                        ),
                        key: const Key('wr_home_continue_today_step'),
                        style: TextStyle(
                          fontSize: 13,
                          color: WrTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  WrStepBars(
                    completedCount: d > 0 ? d : 1,
                    totalSteps: total,
                    activeColor: WrTokens.accentCoralMotif,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    wrKeepCompounds(pending.theme.title),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: WrTokens.accentAquaText,
                      height: 1.35,
                    ),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      wrKeepCompounds(desc),
                      style: TextStyle(
                        fontFamily: WrText.serifFamily,
                        fontSize: 17,
                        color: WrTokens.textTitle,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  WrSmallButton(
                    key: const Key('wr_home_continue_today_card'),
                    label: tr('Mở bước này', 'Open this step'),
                    onTap: () => context.push(
                      '/wr/growth/theme/${pending.theme.themeId}',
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
}
