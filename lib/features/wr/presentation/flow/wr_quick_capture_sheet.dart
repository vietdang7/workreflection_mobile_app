import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/stt_service.dart';
import '../../../../core/theme/wr_text.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/wr_chip.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../../../core/widgets/wr_sheet.dart';
import '../../../../core/logic/wr_quick_capture.dart';
import '../../../../core/models/wr_content.dart';
import '../../../../core/models/wr_episode.dart';
import '../../../../core/widgets/wr_option_row.dart';
import '../../../../core/widgets/wr_voice_field.dart';
import '../../carry_provider.dart';
import '../../quick_capture_service.dart';
import '../../wr_providers.dart';
import '../widgets/wr_after_save.dart';

/// Mở tấm trượt Lưu lại khoảnh khắc (`04`) hoặc Ghi nhanh (`05`).
Future<void> openQuickCaptureSheet(
  BuildContext context, {
  bool voiceFirst = false,
  bool fromCarry = false,
}) {
  return showWrSheet<void>(
    context: context,
    label: voiceFirst
        ? tr('Ghi nhanh', 'Quick note')
        : tr('Lưu lại khoảnh khắc', 'Save a moment'),
    closeLabel: tr('Để sau', 'Later'),
    builder: (_) =>
        _QuickCaptureSheetBody(voiceFirst: voiceFirst, fromCarry: fromCarry),
  );
}

/// Mở tấm trượt gắn tình huống cho một ghi nhanh đang ở hàng chờ (thẻ trên
/// Hôm nay). Đi thẳng vào bước chọn tình huống.
Future<void> openQuickLabelSheet(
  BuildContext context,
  ReflectionEpisode episode,
) {
  return showWrSheet<void>(
    context: context,
    label: tr('Gắn tình huống', 'Pick a situation'),
    closeLabel: tr('Để sau', 'Later'),
    builder: (_) =>
        _QuickCaptureSheetBody(voiceFirst: false, existing: episode),
  );
}

/// Tấm trượt sau khi lưu (bản mẫu v574 `done`): ghi nhận này đi đâu, và đi
/// tiếp từ đó.
void _showSaved(NavigatorState navigator, ReflectionEpisode saved) {
  showWrSheet<void>(
    context: navigator.context,
    closeLabel: tr('Đóng', 'Close'),
    builder: (sheetContext) => Column(
      key: const Key('wr_quick_capture_saved'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wrKeepCompounds(tr('Đã mang về Hôm nay', 'Brought back to Today')),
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
          tr(
            'Chỉ cần dừng lại và gọi tên được như vậy cũng đã đủ cho hôm nay rồi.',
            'Pausing and naming it like this is already enough for today.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 14),
        WrAfterSave(
          episode: saved,
          quick: true,
          onLeave: () => Navigator.of(sheetContext).pop(),
        ),
        const SizedBox(height: 4),
        TextButton(
          key: const Key('wr_quick_capture_finish'),
          onPressed: () => Navigator.of(sheetContext).pop(),
          child: Text(
            wrKeepCompounds(tr('Xong cho hôm nay', 'Done for today')),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: WrTokens.accentNavy,
            ),
          ),
        ),
      ],
    ),
  );
}

class _QuickCaptureSheetBody extends ConsumerStatefulWidget {
  const _QuickCaptureSheetBody({
    required this.voiceFirst,
    this.existing,
    this.fromCarry = false,
  });

  final bool voiceFirst;

  /// Mở từ thẻ "Bạn mang theo từ Hành trình": lưu xong thì cất thẻ đó đi.
  final bool fromCarry;

  /// Ghi nhanh đã lưu, chưa gắn tình huống: mở thẳng bước chọn tình huống.
  final ReflectionEpisode? existing;

  @override
  ConsumerState<_QuickCaptureSheetBody> createState() =>
      _QuickCaptureSheetBodyState();
}

class _QuickCaptureSheetBodyState
    extends ConsumerState<_QuickCaptureSheetBody> {
  final _controller = TextEditingController();
  final _selectedTags = <QuickTag>{};

  /// Bước 2: danh sách tình huống đã xếp; null = đang ở bước viết.
  List<WrSituation>? _ranked;
  int _offset = 0;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ep = widget.existing;
    if (ep != null) {
      _controller.text = quickCaptureText(ep);
      _selectedTags.addAll(quickCaptureTags(ep));
      WidgetsBinding.instance.addPostFrameCallback((_) => _toPick());
    }
  }

  bool _listening = false;
  String _voiceBase = '';
  String? _voiceError;

  static String _chipLabel(QuickTag t) => switch (t) {
    QuickTag.meeting => tr('Họp', 'Meetings'),
    QuickTag.deadline => tr('Thời hạn', 'Deadlines'),
    QuickTag.people => tr('Đồng nghiệp / Sếp', 'Colleagues / Manager'),
    QuickTag.goal => tr('Mục tiêu mơ hồ', 'Unclear goals'),
    QuickTag.win => tr('Việc làm được', 'Things going well'),
  };

  /// Bấm "Mang về Hôm nay": cần ít nhất một dòng, rồi sang bước chọn tình
  /// huống.
  Future<void> _toPick() async {
    if (_controller.text.trim().isEmpty) {
      setState(
        () => _error = tr(
          'Viết một dòng ngắn là đủ.',
          'One short line is enough.',
        ),
      );
      return;
    }
    if (_listening) await _toggleVoice();
    try {
      final situations = await ref.read(wrSituationsProvider.future);
      final episodes =
          ref.read(wrEpisodeHistoryProvider).valueOrNull ?? const [];
      final recent = <String, int>{};
      for (final e in episodes) {
        final c = e.situationCode;
        if (c != null && c.isNotEmpty) recent[c] = (recent[c] ?? 0) + 1;
      }
      if (!mounted) return;
      setState(() {
        _error = null;
        _offset = 0;
        _ranked = rankQuickSituations(
          text: _controller.text,
          tags: _selectedTags,
          situations: situations,
          recentCounts: recent,
        );
      });
    } catch (_) {
      // Không tải được danh sách tình huống: vẫn lưu được, chưa gắn tình huống.
      if (mounted) setState(() => _ranked = const []);
    }
  }

  /// Lưu với tình huống [s], hoặc chưa gắn khi [s] null ("Để sau").
  Future<void> _save(WrSituation? s) async {
    if (_saving) return;
    final existing = widget.existing;
    if (existing != null && s == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);
    try {
      final service = ref.read(quickCaptureServiceProvider);
      final ReflectionEpisode saved;
      if (existing != null) {
        saved = await service.label(existing, s!);
      } else {
        saved = await service.save(
          text: _controller.text,
          tags: _selectedTags,
          situation: s,
        );
      }
      if (widget.fromCarry) await ref.read(wrCarryProvider.notifier).clear();
      if (!mounted) return;
      navigator.pop();
      if (s != null) {
        _showSaved(navigator, saved);
        return;
      }
      messenger?.showSnackBar(
        SnackBar(
          key: const Key('wr_quick_capture_saved'),
          content: Text(
            tr(
              'Đã lưu. Bạn gắn tình huống sau ở Hôm nay.',
              'Saved. You can pick a situation later on Today.',
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr(
          'Chưa lưu được. Bạn thử lại nhé.',
          'Could not save yet. Please try again.',
        );
      });
    }
  }

  Widget _buildPick(List<WrSituation> ranked) {
    final page = ranked.skip(_offset).take(kQuickSuggestionCount).toList();
    final hasMore = ranked.length > kQuickSuggestionCount;
    return Column(
      key: const Key('wr_quick_capture_pick'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Chuyện này gần với điều nào nhất?',
              'Which of these is it closest to?',
            ),
          ),
          style: TextStyle(
            fontFamily: WrText.serifFamily,
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '“${_controller.text.trim()}”',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: WrTokens.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        for (final s in page) ...[
          WrOptionRow(
            key: Key('wr_quick_pick_${s.code}'),
            title: s.text,
            onTap: _saving ? null : () => _save(s),
          ),
          const SizedBox(height: 10),
        ],
        if (hasMore)
          TextButton(
            key: const Key('wr_quick_capture_more'),
            onPressed: _saving
                ? null
                : () => setState(() {
                    _offset += kQuickSuggestionCount;
                    if (_offset >= ranked.length) _offset = 0;
                  }),
            child: Text(
              wrKeepCompounds(
                tr('Xem tình huống khác →', 'Other situations →'),
              ),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: WrTokens.accentNavy,
              ),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(_error!),
            style: TextStyle(fontSize: 13, color: WrTokens.accentCoral),
          ),
        ],
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('wr_quick_capture_later'),
          onPressed: _saving ? null : () => _save(null),
          style: OutlinedButton.styleFrom(
            backgroundColor: WrTokens.bgSubtle,
            foregroundColor: WrTokens.textTitle,
            minimumSize: const Size(double.infinity, 48),
            side: BorderSide(color: WrTokens.borderControl),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            wrKeepCompounds(
              widget.existing != null
                  ? tr('Để sau', 'Later')
                  : tr(
                      'Để sau, lưu chưa gắn tình huống',
                      'Later, save without one',
                    ),
            ),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    if (_listening) {
      ref.read(sttServiceProvider).stopListening();
    }
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    final stt = ref.read(sttServiceProvider);
    if (_listening) {
      await stt.stopListening();
      if (mounted) setState(() => _listening = false);
      return;
    }

    setState(() {
      _voiceError = null;
      _voiceBase = _controller.text.trimRight();
    });

    try {
      final available = await stt.isAvailable;
      if (!available) {
        if (mounted) {
          setState(
            () => _voiceError = tr(
              'Thiết bị chưa hỗ trợ nhận diện giọng nói lúc này.',
              'Speech recognition is unavailable on this device right now.',
            ),
          );
        }
        return;
      }

      if (mounted) setState(() => _listening = true);
      await stt.startListening(
        localeId: tr('vi-VN', 'en-US'),
        listenFor: const Duration(seconds: 60),
        onResult: (transcript, {required bool isFinal}) {
          if (!mounted) return;
          final spoken = transcript.trim();
          _controller.text = _voiceBase.isEmpty
              ? spoken
              : '$_voiceBase $spoken';
          _controller.selection = TextSelection.collapsed(
            offset: _controller.text.length,
          );
          if (isFinal) setState(() => _listening = false);
        },
      );
    } catch (_) {
      if (mounted) setState(() => _listening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ranked = _ranked;
    if (ranked != null) return _buildPick(ranked);
    if (widget.existing != null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wrKeepCompounds(
            widget.fromCarry
                ? tr('Chuyện đó diễn ra thế nào?', 'How did it go?')
                : tr(
                    'Điều gì chiếm tâm trí bạn nhất hôm nay?',
                    'What is on your mind most today?',
                  ),
          ),
          style: TextStyle(
            fontFamily: WrText.serifFamily,
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.4,
          ),
        ),
        if (widget.voiceFirst) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('wr_quick_capture_voice'),
              onPressed: _toggleVoice,
              style: OutlinedButton.styleFrom(
                backgroundColor: _listening
                    ? WrTokens.accentAquaSoft
                    : WrTokens.bgSubtle,
                foregroundColor: _listening
                    ? WrTokens.accentAquaText
                    : WrTokens.textTitle,
                minimumSize: const Size(double.infinity, 48),
                side: BorderSide(
                  color: _listening
                      ? WrTokens.accentAquaText
                      : WrTokens.borderControl,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                _listening ? Icons.mic : Icons.mic_none_rounded,
                size: 20,
              ),
              label: Text(
                wrKeepCompounds(
                  _listening
                      ? tr('Đang nghe… chạm để dừng', 'Listening… tap to stop')
                      : tr('Chạm để nói', 'Tap to speak'),
                ),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (_voiceError != null) ...[
            const SizedBox(height: 6),
            Text(
              wrKeepCompounds(_voiceError!),
              style: TextStyle(fontSize: 13, color: WrTokens.accentCoral),
            ),
          ],
        ],
        const SizedBox(height: 14),
        WrVoiceField(
          fieldKey: const Key('wr_quick_capture_field'),
          controller: _controller,
          hintText: tr(
            'Viết 1–2 câu, không cần tròn trịa',
            'Write 1–2 short lines, no need to polish',
          ),
          minLines: 4,
          maxLines: 6,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tag in QuickTag.values)
              WrChip(
                label: _chipLabel(tag),
                selected: _selectedTags.contains(tag),
                onTap: () => setState(() {
                  if (!_selectedTags.remove(tag)) _selectedTags.add(tag);
                }),
              ),
          ],
        ),
        const SizedBox(height: 18),
        WrPillButton(
          key: const Key('wr_quick_capture_submit'),
          label: tr('Mang về Hôm nay', 'Bring back to Today'),
          variant: WrPillVariant.coral,
          onPressed: _toPick,
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            wrKeepCompounds(_error!),
            key: const Key('wr_quick_capture_error'),
            style: TextStyle(fontSize: 13, color: WrTokens.accentCoral),
          ),
        ],
      ],
    );
  }
}
