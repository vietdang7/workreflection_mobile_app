// "Ghi nhận này đi đâu" và các lối đi tiếp sau khi lưu một ghi nhận (bản mẫu
// v574 `done`). Dùng chung cho Ghi nhanh / Lưu lại khoảnh khắc và Chiêm nghiệm
// sâu.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/wr_career_memory_rules.dart'
    show isRejectedLabelEpisode;
import '../../../../core/logic/wr_flow_error.dart';
import '../../../../core/logic/wr_repeated_situations.dart';
import '../../../../core/logic/wr_thresholds.dart';
import '../../../../core/models/wr_episode.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../../../core/widgets/wr_small_button.dart';
import '../../carry_provider.dart';
import '../../episode_flow_controller.dart';
import '../../label_providers.dart';
import '../../story_practice_service.dart';
import '../../wr_providers.dart';

class WrAfterSave extends ConsumerStatefulWidget {
  const WrAfterSave({
    super.key,
    required this.episode,
    required this.onLeave,
    this.quick = false,
    this.clearCarry,
  });

  /// Ghi nhận vừa lưu.
  final ReflectionEpisode episode;

  /// Ghi nhanh thì có thêm lối "Đào sâu thêm một chút".
  final bool quick;

  /// Đóng tấm trượt / rời luồng, gọi ngay trước khi sang màn khác.
  final VoidCallback onLeave;

  /// Có dọn thẻ "Mang về Hôm nay" sau khi phản chiếu xong hay không.
  /// Mặc định true với Chiêm nghiệm sâu (`!quick`).
  final bool? clearCarry;

  @override
  ConsumerState<WrAfterSave> createState() => _WrAfterSaveState();
}

class _WrAfterSaveState extends ConsumerState<WrAfterSave> {
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.clearCarry ?? !widget.quick) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ref.read(wrCarryProvider).valueOrNull != null) {
          ref.read(wrCarryProvider.notifier).clear();
        }
      });
    }
  }

  Future<void> _run(Future<void> Function(GoRouter router) action) async {
    if (_busy) return;
    final router = GoRouter.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(router);
    } catch (e, s) {
      logFlowError('afterSave', e, s);
      if (mounted) {
        setState(
          () => _error = tr(
            'Chưa lưu được. Thử lại.',
            'Could not save. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toPractice(GoRouter router) async {
    final themeId = await startPracticeFromStory(ref, widget.episode);
    if (!mounted) return;
    if (themeId == null) {
      router.push('/wr/paywall?trigger=practice_limit');
      return;
    }
    widget.onLeave();
    openPracticeThemeInGrowth(router, themeId);
  }

  /// Đào sâu chính ghi nhận này, không tạo bản thứ hai: tạo thêm thì cùng một
  /// chuyện bị đếm thành hai lần ở Điểm lặp lại.
  Future<void> _deepen(GoRouter router) async {
    final reopened = await ref
        .read(episodeFlowProvider.notifier)
        .reopen(widget.episode);
    if (!mounted || reopened == null) return;
    widget.onLeave();
    router.push('/wr/flow/step');
  }

  void _go(String route) {
    final router = GoRouter.of(context);
    widget.onLeave();
    router.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.episode;
    final code = e.situationCode;
    final action = e.tinyAction?.trim() ?? '';
    final history = ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
    final rejectedIds = ref.watch(wrLabelStateProvider).rejectedIds;
    // Lịch sử có thể chưa kịp tải lại bản vừa lưu.
    final all = [
      e,
      for (final x in history)
        if (x.id != e.id) x,
    ];
    final times = code == null || code.isEmpty
        ? 0
        : episodesInRepeatWindow(all, now: DateTime.now())
              .where(
                (x) =>
                    x.situationCode == code &&
                    !isRejectedLabelEpisode(x, rejectedIds: rejectedIds),
              )
              .length;

    final lines = [
      tr('Một Câu chuyện mới trong Hành trình', 'A new Story in your Journey'),
      times >= kWrNeedMin
          ? tr(
              'Điểm lặp lại: lần thứ $times trong $kWrRepeatWindowDays ngày',
              'What keeps coming back: time $times in $kWrRepeatWindowDays days',
            )
          : tr(
              'Góp vào dữ liệu để nhận diện điểm lặp lại',
              'Adds to what helps spot what keeps coming back',
            ),
      if (action.isNotEmpty)
        tr('Phép thử đã chọn: $action', 'Chosen experiment: $action'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('wr_after_save_where'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: WrTokens.bgSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: WrTokens.borderControl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                wrKeepCompounds(
                  tr('Ghi nhận này đi đâu', 'Where this entry goes'),
                ),
                style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
              ),
              for (final line in lines) ...[
                const SizedBox(height: 4),
                Text(
                  wrKeepCompounds('• $line'),
                  style: TextStyle(
                    fontSize: 14.5,
                    color: WrTokens.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (action.isNotEmpty) ...[
          WrPillButton(
            key: const Key('wr_after_save_practice'),
            label: tr(
              'Đưa phép thử vào Phát triển',
              'Take the experiment to Develop',
            ),
            variant: WrPillVariant.coral,
            onPressed: _busy ? null : () => _run(_toPractice),
          ),
          const SizedBox(height: 10),
        ],
        if (widget.quick) ...[
          WrPillButton(
            key: const Key('wr_after_save_deepen'),
            label: tr('Đào sâu thêm một chút', 'Go a little deeper'),
            variant: WrPillVariant.coral,
            onPressed: _busy ? null : () => _run(_deepen),
          ),
          const SizedBox(height: 10),
        ],
        if (times >= kWrNeedMin) ...[
          WrSmallButton(
            key: const Key('wr_after_save_repeat'),
            kind: WrSmallButtonKind.ghost,
            label: tr('Xem điều đang lặp lại', 'See what keeps coming back'),
            onTap: _busy ? null : () => _go('/wr/patterns'),
          ),
          const SizedBox(height: 10),
        ],
        WrSmallButton(
          key: const Key('wr_after_save_insight'),
          kind: WrSmallButtonKind.ghost,
          label: tr('Xem điều nhận ra', 'See insights'),
          onTap: _busy ? null : () => _go('/wr/insights'),
        ),
        const SizedBox(height: 10),
        WrSmallButton(
          key: const Key('wr_after_save_journey'),
          kind: WrSmallButtonKind.ghost,
          label: tr('Xem trong Hành trình', 'See it in Journey'),
          onTap: _busy ? null : () => _go('/wr/career-memory'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            wrKeepCompounds(_error!),
            style: TextStyle(fontSize: 13, color: WrTokens.accentCoral),
          ),
        ],
      ],
    );
  }
}
