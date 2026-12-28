// Bước 3/4 — Một góc nhìn để bạn thử soi lại (`deep-reflection.json` buoc_3).
//
// - Tiêu đề: "Một góc nhìn để bạn thử soi lại"
// - Câu aha của tình huống, đóng khung trích dẫn.
// - Hai nút chọn: "Gần với tôi" và "Chưa đúng lắm".
// - CHẶN đi tiếp cho tới khi người dùng chọn một trong hai nút (và nếu chọn
//   "Chưa đúng lắm" thì phải nhập cách hiểu riêng của mình — lưu thay cho aha
//   gốc).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/wr_commit_draft_store.dart';
import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/wr_flow_error.dart';
import '../../../../core/logic/wr_reflect_v47.dart';
import '../../../../core/logic/wr_situation_picker.dart' show specMoodCodeFor;
import '../../../../core/models/wr_episode.dart';
import '../../../../core/theme/wr_text.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../../../core/widgets/wr_voice_field.dart';
import '../../episode_flow_controller.dart';
import '../../wr_providers.dart';
import 'wr_flow_scaffold.dart';

class WrMeaningScreen extends ConsumerStatefulWidget {
  const WrMeaningScreen({super.key});

  @override
  ConsumerState<WrMeaningScreen> createState() => _WrMeaningScreenState();
}

class _WrMeaningScreenState extends ConsumerState<WrMeaningScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  /// `'yes'` ("Gần với tôi"), `'no'` ("Chưa đúng lắm"), hoặc null (chưa chọn).
  String? _fb;

  /// Đã đọc lại câu nói lại còn dở (`notes['reframe']`) chưa.
  bool _prefilled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Câu Insight hệ thống đề xuất cho phiên này.
  String _insight(ReflectionEpisode episode) {
    final code = episode.situationCode;
    String? title;
    if (code != null) {
      final all = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
      for (final s in all) {
        if (s.code == code) title = s.text;
      }
    }
    title ??= episode.notes[ReflectionPattern.notice.dbValue];
    return reflectionAhaFor(
      code: code,
      title: title,
      detail: episode.notes[ReflectionPattern.explore.dbValue],
      situationAha: ref.watch(wrEpisodeStoryProvider)?.ahaMessage,
    );
  }

  /// Ghi phản hồi + Insight (hoặc cách hiểu tự viết) rồi sang bước 4.
  Future<void> _keep(String insight, {required bool agreed}) async {
    if (_busy) return;
    final text = insight.trim();
    if (text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final notifier = ref.read(episodeFlowProvider.notifier);
      // Quay lại bấm lần nữa sau khi đã giữ: không ghi thêm một dòng phản hồi.
      final settled =
          ref.read(episodeFlowProvider)?.state.meaningAlreadySettled ?? false;
      if (!settled) await notifier.recordInsightFeedback(agreed: agreed);
      await notifier.confirmMeaning(text);
      if (mounted) context.push('/wr/flow/commit');
    } catch (e, s) {
      logFlowError('confirmMeaning', e, s);
      if (mounted) {
        setState(
          () => _error = flowErrorMessage(
            tr('Không lưu được. Thử lại.', 'Could not save. Try again.'),
            e,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final episode = ref.watch(episodeFlowProvider);
    if (episode == null) {
      return WrFlowGone(onHome: () => context.go('/home'));
    }
    if (!_prefilled) {
      _prefilled = true;
      final reframe = episode.notes[ReflectionPattern.reframe.dbValue]?.trim();
      final saved = episode.draftMeaning?.trim();
      if (reframe != null &&
          reframe.isNotEmpty &&
          (saved == null || saved.isEmpty)) {
        _controller.text = reframe;
        _fb = 'no';
      }
    }

    final saved = episode.draftMeaning?.trim();
    final hasSaved = saved != null && saved.isNotEmpty;
    final loading =
        !hasSaved &&
        episode.situationCode != null &&
        (ref.watch(wrSituationsProvider).isLoading ||
            ref.watch(wrStoriesProvider).isLoading);
    final insight = hasSaved ? saved : _insight(episode);

    final canAdvance =
        !loading &&
        (_fb == 'yes' ||
            (_fb == 'no' && _controller.text.trim().isNotEmpty));

    return WrFlowScaffold(
      eyebrow: reflectStepEyebrow(2),
      title: kInsightTitle,
      step: 2,
      centerContent: true,
      onBack: () => context.pop(),
      onClose: _leave,
      primaryLabel: tr('Tiếp tục', 'Continue'),
      busy: _busy,
      onPrimary: canAdvance
          ? () => _fb == 'no'
                ? _keep(_controller.text, agreed: false)
                : _keep(insight, agreed: true)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (loading)
            const Padding(
              key: Key('wr_meaning_loading'),
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            Container(
              key: const Key('wr_meaning_aha'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: WrTokens.accentAquaSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: WrTokens.borderControl),
              ),
              child: WrParagraph(
                '“$insight”',
                style: WrText.serifQuote(
                  fontSize: 16.5,
                  color: WrTokens.textTitle,
                  height: 1.7,
                ),
                textAlign: TextAlign.start,
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: WrRadioOption(
                  key: const Key('wr_meaning_agree'),
                  label: kInsightAgree,
                  selected: _fb == 'yes',
                  onTap: loading || _busy
                      ? null
                      : () => setState(() {
                          _fb = 'yes';
                          _error = null;
                        }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: WrRadioOption(
                  key: const Key('wr_meaning_disagree'),
                  label: kInsightRetell,
                  selected: _fb == 'no',
                  onTap: loading || _busy
                      ? null
                      : () => setState(() {
                          _fb = 'no';
                          _error = null;
                        }),
                ),
              ),
            ],
          ),
          if (_fb == 'no') ...[
            const SizedBox(height: 12),
            WrParagraph(
              kCorrectionNote,
              key: const Key('wr_meaning_correction_note'),
              style: TextStyle(
                fontSize: 14,
                color: WrTokens.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: 8),
            WrVoiceField(
              fieldKey: const Key('wr_meaning_field'),
              controller: _controller,
              hintText: kCorrectionHint,
              italic: true,
              minLines: 4,
              maxLines: 6,
              onChanged: () => setState(() {}),
            ),
          ] else ...[
            const SizedBox(height: 14),
            WrParagraph(
              kInsightNote,
              key: const Key('wr_meaning_note'),
              style: TextStyle(
                fontSize: 14.5,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          ..._errorText(),
        ],
      ),
    );
  }

  List<Widget> _errorText() => [
    if (_error != null) ...[
      const SizedBox(height: 16),
      Text(
        wrKeepCompounds(_error!),
        style: TextStyle(fontSize: 14.5, color: WrTokens.accentCoral),
      ),
    ],
  ];

  Future<void> _leave() async {
    final text = _controller.text.trim();
    final ep = ref.read(episodeFlowProvider);
    final userId = ref.read(currentUserIdProvider);
    await WrFlowDraftStore.save(
      WrFlowDraft(
        step: 2,
        episodeId: ep?.id,
        situationCode: ep?.situationCode,
        detailText: ep?.notes[ReflectionPattern.explore.dbValue],
        ahaFeedback: _fb,
        customAha: _fb == 'no' && text.isNotEmpty ? text : null,
        moodCode: specMoodCodeFor(
          ref.read(pendingMoodProvider) ??
              ref.read(todayCheckinProvider).valueOrNull?.mood,
        ),
      ),
      userId,
    );
    if (_fb == 'no' && text.isNotEmpty) {
      try {
        await ref
            .read(episodeFlowProvider.notifier)
            .submitStep(pattern: ReflectionPattern.reframe, note: text);
      } catch (_) {
        /* best-effort */
      }
    }
    await ref.read(episodeFlowProvider.notifier).pause();
    if (mounted) context.go('/home');
  }
}
