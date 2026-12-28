import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/stt_service.dart';
import '../../../../core/logic/wr_label_guess.dart';
import '../../../../core/logic/wr_quick_capture.dart';
import '../../../../core/logic/wr_thresholds.dart';
import '../../../../core/models/wr_content.dart';
import '../../../../core/models/wr_episode.dart';
import '../../../../core/theme/wr_text.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/wr_chip.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../../../core/widgets/wr_sheet.dart';
import '../../../../core/widgets/wr_voice_field.dart';
import '../../carry_provider.dart';
import '../../label_providers.dart';
import '../../quick_capture_service.dart';
import '../../wr_providers.dart';
import '../widgets/wr_after_save.dart';
import '../widgets/wr_label_card.dart';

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
/// Hôm nay) hoặc mở lại từ luồng sửa nhãn ("Chưa đúng lắm").
Future<void> openQuickLabelSheet(
  BuildContext context,
  ReflectionEpisode episode, {
  bool showAlternativesFirst = false,
}) {
  return showWrSheet<void>(
    context: context,
    label: tr('Gắn tình huống', 'Pick a situation'),
    closeLabel: tr('Để sau', 'Later'),
    builder: (_) => _QuickCaptureSheetBody(
      voiceFirst: false,
      existing: episode,
      showAlternativesFirst: showAlternativesFirst,
    ),
  );
}

/// Tấm trượt sau khi lưu (bản mẫu v586 `done`): ghi nhận này đi đâu, và đi
/// tiếp từ đó. Nếu rơi vào nhánh hàng chờ (`0.60..0.85`), hiện dòng thật lòng
/// chưa đủ chắc ngay trên tấm này.
void _showSaved(
  NavigatorState navigator,
  ReflectionEpisode saved, {
  List<WrLabelCandidate> candidates = const [],
  Map<String, WrSituation> situationsByCode = const {},
  WrLabelConfidenceTier? labelTier,
}) {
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
        if (labelTier == WrLabelConfidenceTier.pendingQueue) ...[
          const SizedBox(height: 14),
          WrLabelCard(
            candidates: candidates,
            situationsByCode: situationsByCode,
            overrideTier: WrLabelConfidenceTier.pendingQueue,
            onConfirm: (_) {},
            onRejectAll: () {},
          ),
        ],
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
    this.showAlternativesFirst = false,
  });

  final bool voiceFirst;

  /// Mở từ thẻ "Bạn mang theo từ Hành trình": lưu xong thì cất thẻ đó đi.
  final bool fromCarry;

  /// Ghi nhanh đã lưu, chưa gắn tình huống: mở thẳng bước xác nhận tình huống.
  final ReflectionEpisode? existing;

  /// Mở thẳng danh sách ứng viên thay thế (từ sheet "Chưa đúng lắm").
  final bool showAlternativesFirst;

  @override
  ConsumerState<_QuickCaptureSheetBody> createState() =>
      _QuickCaptureSheetBodyState();
}

class _QuickCaptureSheetBodyState
    extends ConsumerState<_QuickCaptureSheetBody> {
  final _controller = TextEditingController();
  final _selectedTags = <QuickTag>{};

  /// Ứng viên từ Layer 1 TF-IDF+margin; null = đang ở bước viết.
  List<WrLabelCandidate>? _candidates;
  Map<String, WrSituation> _situationsByCode = const {};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ep = widget.existing;
    if (ep != null) {
      _controller.text = quickCaptureText(ep);
      _selectedTags.addAll(quickCaptureTags(ep));
      WidgetsBinding.instance.addPostFrameCallback((_) => _toClassify());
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

  /// Bấm "Mang về Hôm nay": chạy Tầng 1 TF-IDF+margin trên thiết bị rồi rẽ
  /// đúng ba nhánh theo `wr_thresholds.dart`:
  ///   >= kWrLabelAutoSuggest (0.85): hỏi "Đúng rồi" / "Không phải"
  ///   >= kWrLabelQueueFrom   (0.60): lưu chưa nhãn, vào hàng chờ
  ///   <  kWrLabelQueueFrom   (0.60): lưu chưa nhãn, không làm phiền
  Future<void> _toClassify() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(
        () => _error = tr(
          'Viết một dòng ngắn là đủ.',
          'One short line is enough.',
        ),
      );
      return;
    }
    if (_listening) await _toggleVoice();

    List<WrSituation> situations = const [];
    List<WrStory> stories = const [];
    try {
      situations = await ref.read(wrSituationsProvider.future);
      stories = ref.read(wrStoriesProvider).valueOrNull ?? const [];
    } catch (_) {
      // Không tải được danh sách tình huống: vẫn lưu không nhãn.
    }
    final byCode = {
      for (final s in situations)
        if (!s.isCustom && !s.isRetired) s.code: s,
    };
    final index = WrLabelIndex.fromCatalog(
      situations: situations,
      stories: stories,
    );
    var candidates = index.guess(text);

    // Khi mở lại từ hàng chờ mà TF-IDF không cho điểm trên câu ngắn, rơi về
    // ứng viên đã lưu hoặc top 3 từ bộ xếp hạng theo chip.
    if (widget.existing != null && candidates.isEmpty) {
      final cached =
          ref.read(wrLabelStateProvider).candidatesByEpisodeId[widget
              .existing!
              .id];
      if (cached != null && cached.isNotEmpty) {
        candidates = cached;
      } else {
        final ranked = rankQuickSituations(
          text: text,
          tags: _selectedTags,
          situations: situations,
        );
        candidates = [
          for (var i = 0; i < ranked.length && i < kQuickSuggestionCount; i++)
            WrLabelCandidate(
              situationId: ranked[i].code,
              cosine: 0,
              confidence: i == 0 ? kWrLabelAutoSuggest : 0,
            ),
        ];
      }
    }

    if (!mounted) return;
    if (widget.existing != null) {
      setState(() {
        _error = null;
        _situationsByCode = byCode;
        _candidates = candidates;
      });
      return;
    }

    final top = candidates.firstOrNull;
    final tier = top == null
        ? WrLabelConfidenceTier.unlabeled
        : wrLabelConfidenceTier(top.confidence);

    if (tier == WrLabelConfidenceTier.autoSuggest &&
        byCode.containsKey(top!.situationId)) {
      setState(() {
        _error = null;
        _situationsByCode = byCode;
        _candidates = candidates;
      });
      return;
    }

    if (tier == WrLabelConfidenceTier.pendingQueue) {
      await _saveUnlabeled(
        status: QuickLabelStatus.pending,
        candidates: candidates,
        situationsByCode: byCode,
        showPendingBanner: true,
      );
      return;
    }

    // < kWrLabelQueueFrom (0.60): lưu không nhãn, không làm phiền.
    await _saveUnlabeled(
      status: QuickLabelStatus.unlabeled,
      candidates: candidates,
      situationsByCode: byCode,
      showPendingBanner: false,
    );
  }

  Future<void> _saveWithSituation(WrSituation s) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    try {
      final service = ref.read(quickCaptureServiceProvider);
      final existing = widget.existing;
      final ReflectionEpisode saved;
      if (existing != null) {
        saved = await service.label(existing, s);
      } else {
        saved = await service.save(
          text: _controller.text,
          tags: _selectedTags,
          situation: s,
          candidates: _candidates ?? const [],
        );
      }
      if (widget.fromCarry) await ref.read(wrCarryProvider.notifier).clear();
      if (!mounted) return;
      navigator.pop();
      _showSaved(navigator, saved);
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

  Future<void> _saveUnlabeled({
    required QuickLabelStatus status,
    List<WrLabelCandidate> candidates = const [],
    Map<String, WrSituation> situationsByCode = const {},
    bool showPendingBanner = false,
  }) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final service = ref.read(quickCaptureServiceProvider);
      final existing = widget.existing;
      final ReflectionEpisode? saved;
      if (existing != null) {
        if (status == QuickLabelStatus.rejected) {
          await service.rejectLabel(existing, candidates: candidates);
        }
        saved = existing;
      } else {
        saved = await service.save(
          text: _controller.text,
          tags: _selectedTags,
          situation: null,
          labelStatus: status,
          candidates: candidates,
        );
      }
      if (widget.fromCarry) await ref.read(wrCarryProvider.notifier).clear();
      if (!mounted) return;
      navigator.pop();
      if (showPendingBanner) {
        _showSaved(
          navigator,
          saved,
          candidates: candidates,
          situationsByCode: situationsByCode,
          labelTier: WrLabelConfidenceTier.pendingQueue,
        );
        return;
      }
      messenger?.showSnackBar(
        SnackBar(
          key: const Key('wr_quick_capture_saved'),
          content: Text(
            status == QuickLabelStatus.rejected
                ? tr(
                    'Đã bỏ nhãn, ghi nhận vẫn được giữ.',
                    'Label removed; your note is still kept.',
                  )
                : tr(
                    'Đã lưu ghi nhận chưa gắn tình huống.',
                    'Saved without a situation label.',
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

  Widget _buildConfirm(List<WrLabelCandidate> candidates) {
    return Column(
      key: const Key('wr_quick_capture_pick'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrLabelCard(
          candidates: candidates,
          situationsByCode: _situationsByCode,
          initialShowAlternatives: widget.showAlternativesFirst,
          overrideTier: widget.existing != null
              ? WrLabelConfidenceTier.autoSuggest
              : null,
          busy: _saving,
          onConfirm: _saveWithSituation,
          onRejectAll: () => _saveUnlabeled(
            status: QuickLabelStatus.rejected,
            candidates: candidates,
            situationsByCode: _situationsByCode,
          ),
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
    final candidates = _candidates;
    if (candidates != null) return _buildConfirm(candidates);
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
          isLoading: _saving,
          onPressed: _toClassify,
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
