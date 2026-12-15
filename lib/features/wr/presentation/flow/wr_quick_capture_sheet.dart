import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/stt_service.dart';
import '../../../../core/theme/wr_text.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/wr_chip.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../../../core/widgets/wr_sheet.dart';
import '../../../../core/widgets/wr_voice_field.dart';
import '../../episode_flow_controller.dart';
import '../../wr_providers.dart';

/// Mở tấm trượt Lưu lại khoảnh khắc (`04`) hoặc Ghi nhanh (`05`).
Future<void> openQuickCaptureSheet(
  BuildContext context, {
  bool voiceFirst = false,
}) {
  return showWrSheet<void>(
    context: context,
    label: voiceFirst
        ? tr('Ghi nhanh', 'Quick note')
        : tr('Lưu lại khoảnh khắc', 'Save a moment'),
    closeLabel: tr('Để sau', 'Later'),
    builder: (_) => _QuickCaptureSheetBody(voiceFirst: voiceFirst),
  );
}

/// Hàm duy nhất cho nút chính "Mang về Hôm nay" của tấm trượt Ghi nhanh / Lưu
/// lại khoảnh khắc (mục 8.4).
///
/// Chưa tự viết đường lưu mới xuống DB (đợt sau sẽ nối tầng AI gắn nhãn D1):
/// hiện chỉ đóng tấm trượt và mở luồng nhìn lại sẵn có.
void openReflectionFromQuickCapture(
  BuildContext context,
  WidgetRef ref, {
  required String note,
  required List<String> tags,
}) {
  final checkin = ref.read(todayCheckinProvider).valueOrNull;
  final router = GoRouter.of(context);
  Navigator.of(context).pop();

  ref.read(episodeFlowProvider.notifier).leave();
  if (checkin != null) {
    ref.read(pendingEnergyProvider.notifier).state = checkin.energy;
    ref.read(pendingMoodProvider.notifier).state = checkin.mood;
    router.push('/wr/flow/step');
  } else {
    router.push('/wr/flow/energy');
  }
}

class _QuickCaptureSheetBody extends ConsumerStatefulWidget {
  const _QuickCaptureSheetBody({required this.voiceFirst});

  final bool voiceFirst;

  @override
  ConsumerState<_QuickCaptureSheetBody> createState() =>
      _QuickCaptureSheetBodyState();
}

class _QuickCaptureSheetBodyState
    extends ConsumerState<_QuickCaptureSheetBody> {
  final _controller = TextEditingController();
  final _selectedTags = <String>{};
  bool _listening = false;
  String _voiceBase = '';
  String? _voiceError;

  List<String> get _chips => [
    tr('Họp', 'Meetings'),
    tr('Thời hạn', 'Deadlines'),
    tr('Đồng nghiệp / Sếp', 'Colleagues / Manager'),
    tr('Mục tiêu mơ hồ', 'Unclear goals'),
    tr('Việc làm được', 'Things going well'),
  ];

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
          _controller.text = _voiceBase.isEmpty ? spoken : '$_voiceBase $spoken';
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wrKeepCompounds(
            tr(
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
            for (final tag in _chips)
              WrChip(
                label: tag,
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
          onPressed: () => openReflectionFromQuickCapture(
            context,
            ref,
            note: _controller.text.trim(),
            tags: _selectedTags.toList(),
          ),
        ),
      ],
    );
  }
}
