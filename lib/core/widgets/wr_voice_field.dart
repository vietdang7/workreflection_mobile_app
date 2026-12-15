import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/wr_tr.dart';
import '../logic/stt_service.dart';
import '../theme/wr_tokens.dart';

/// Ô nhập có nút thu âm (`.field-input` trong `design-tokens.md` §5):
/// nền `bgSubtle`, viền `borderControl`, bo 14, đệm 12 × 14, chữ 15.
class WrVoiceField extends ConsumerStatefulWidget {
  const WrVoiceField({
    super.key,
    required this.controller,
    required this.hintText,
    this.fieldKey,
    this.minLines = 4,
    this.maxLines = 6,
    this.italic = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final Key? fieldKey;
  final int minLines;
  final int maxLines;
  final bool italic;
  final VoidCallback? onChanged;

  @override
  ConsumerState<WrVoiceField> createState() => _WrVoiceFieldState();
}

class _WrVoiceFieldState extends ConsumerState<WrVoiceField> {
  bool _listening = false;
  String _base = '';
  bool? _available;

  @override
  void initState() {
    super.initState();
    _probe();
  }

  Future<void> _probe() async {
    try {
      final ok = await ref.read(sttServiceProvider).isAvailable;
      if (mounted) setState(() => _available = ok);
    } catch (_) {
      if (mounted) setState(() => _available = false);
    }
  }

  Future<void> _toggle() async {
    final stt = ref.read(sttServiceProvider);
    if (_listening) {
      await stt.stopListening();
      if (mounted) setState(() => _listening = false);
      return;
    }

    _base = widget.controller.text.trimRight();
    setState(() => _listening = true);
    try {
      await stt.startListening(
        localeId: 'vi-VN',
        listenFor: const Duration(seconds: 60),
        onResult: (transcript, {required bool isFinal}) {
          if (!mounted) return;
          final spoken = transcript.trim();
          widget.controller.text = _base.isEmpty ? spoken : '$_base $spoken';
          widget.controller.selection = TextSelection.collapsed(
            offset: widget.controller.text.length,
          );
          widget.onChanged?.call();
          if (isFinal) setState(() => _listening = false);
        },
      );
    } catch (_) {
      if (mounted) setState(() => _listening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: WrTokens.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              key: widget.fieldKey,
              controller: widget.controller,
              minLines: widget.minLines,
              maxLines: widget.maxLines,
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textPrimary,
                height: 1.55,
                fontStyle: widget.italic ? FontStyle.italic : FontStyle.normal,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: widget.hintText,
                hintStyle: TextStyle(
                  fontSize: 15,
                  color: WrTokens.textMuted,
                ),
              ),
              onChanged: (_) => widget.onChanged?.call(),
            ),
          ),
          if (_available == true) ...[
            const SizedBox(width: 4),
            _MicButton(listening: _listening, onTap: _toggle),
          ],
        ],
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({required this.listening, required this.onTap});

  final bool listening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: listening
          ? tr('Dừng thu âm', 'Stop recording')
          : tr('Nói thay vì gõ', 'Speak instead of typing'),
      child: GestureDetector(
        key: const Key('wr_voice_mic'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: listening ? WrTokens.ctaBg : WrTokens.accentNavySoft,
          ),
          child: Icon(
            listening ? Icons.stop_rounded : Icons.mic_none_rounded,
            size: 20,
            color: listening ? WrTokens.ctaFg : WrTokens.accentNavy,
          ),
        ),
      ),
    );
  }
}
