// Bước 4/4 của Chiêm nghiệm sâu (mockup v586 `drawDeep`, `deep-reflection.json`
// buoc_4).
//
// "Không tạo Goal lớn. Chỉ tạo Tiny Next Step." (HXA §3.8)
//
// Hướng thực hành của chính tình huống, tối đa hai lựa chọn đã duyệt của tiểu
// cấu phần, và một đường "chỉ ghi nhận" (`reflectionNextOptions`). Chạm chỉ là
// chọn, nút Hoàn tất mới ghi.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/wr_commit_draft_store.dart';
import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/wr_flow_error.dart';
import '../../../../core/logic/wr_reflect_v47.dart';
import '../../../../core/logic/wr_situation_picker.dart' show specMoodCodeFor;
import '../../../../core/models/wr_content.dart' show WrSituation;
import '../../../../core/models/wr_episode.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/wr_card.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../episode_flow_controller.dart';
import '../../growth_providers.dart' show wrPracticeOptionsProvider;
import '../../wr_providers.dart';
import 'wr_flow_scaffold.dart';

class WrCommitScreen extends ConsumerStatefulWidget {
  const WrCommitScreen({super.key});

  @override
  ConsumerState<WrCommitScreen> createState() => _WrCommitScreenState();
}

class _WrCommitScreenState extends ConsumerState<WrCommitScreen> {
  bool _busy = false;
  String? _error;

  /// `id` của phép thử đang chọn.
  String? _picked;

  /// Đã đọc lại lựa chọn đã lưu của phiên này chưa (mở lại phiên còn dở).
  Object? _restoredFor;

  /// Đã đọc bản nháp trên máy ("Lưu nháp") của phiên này chưa.
  String? _draftLoadedFor;

  WrSituation? _situationOf(ReflectionEpisode episode) {
    final code = episode.situationCode;
    if (code == null) return null;
    final all = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    for (final s in all) {
      if (s.code == code) return s;
    }
    return null;
  }

  String? _effectiveDim(ReflectionEpisode episode, WrSituation? situation) {
    final g = situation?.groupCode;
    if (g != null && g.isNotEmpty) return g;
    final code = episode.situationCode;
    if (code != null && code.startsWith('P-')) return 'P';
    if (code != null && code.startsWith('N-')) return 'N';
    final d = episode.scaDimension;
    if (d == null) return null;
    return d.isPositive ? 'P' : d.dbValue;
  }

  List<ReflectNextOption> _options(
    ReflectionEpisode episode,
    WrSituation? situation,
    String? effectiveDim,
  ) {
    final practiceOpts = ref.watch(wrPracticeOptionsProvider).valueOrNull;
    final dimKey = effectiveDim ?? 'GEN';
    // Nhóm P và N TUYỆT ĐỐI không nhận lựa chọn của tiểu cấu phần SCA.
    final approved = practiceOpts?.cell1[dimKey];
    return reflectionNextOptions(
      code: episode.situationCode,
      practice: ref.watch(wrEpisodeStoryProvider)?.practiceAction,
      dim: effectiveDim,
      ptitle: situation?.ptitle,
      approvedDimOptions: approved,
    );
  }

  /// Mở lại phiên đã có bước nhỏ: chọn sẵn thẻ trùng tên, không trùng thì
  /// để người dùng chọn lại.
  void _restore(
    ReflectionEpisode episode,
    List<ReflectNextOption> options, {
    required bool optionsLoaded,
  }) {
    final baseKey = episode.id ?? identityHashCode(episode);
    final key = (baseKey, optionsLoaded);
    if (_restoredFor == key) return;
    final episodeChanged = _restoredFor is (Object, bool)
        ? (_restoredFor! as (Object, bool)).$1 != baseKey
        : true;
    // Khi danh sách lựa chọn từ options-cell1 vừa tải xong, chỉ chạy lại nếu
    // chưa có lựa chọn hợp lệ.
    if (!episodeChanged && _picked != null) {
      _restoredFor = key;
      return;
    }
    _restoredFor = key;
    // Đổi sang phiên khác trong cùng màn thì xoá lựa chọn của phiên trước, kẻo
    // bấm Lưu ghi chữ của phiên cũ vào phiên mới.
    _picked = null;
    final action = episode.tinyAction?.trim();
    if (action == null || action.isEmpty) return;
    for (final o in options) {
      if (o.title == action) {
        _picked = o.id;
        return;
      }
    }
  }

  /// Nạp bản nháp của nút "Lưu nháp" (thẻ đang chọn).
  ///
  /// Chỉ khi phiên chưa có bước nhỏ đã lưu: [_restore] đã điền câu ĐÃ cam kết
  /// thì câu đó thắng. Người dùng kịp chọn gì trong lúc chờ đọc thì
  /// cũng không đè lên.
  void _loadLocalDraft(ReflectionEpisode episode) {
    final id = episode.id;
    if (id == null || _draftLoadedFor == id) return;
    _draftLoadedFor = id;
    final action = episode.tinyAction?.trim();
    if (action != null && action.isNotEmpty) return;
    WrCommitDraftStore.load(id).then((draft) {
      if (!mounted || draft == null) return;
      if (ref.read(episodeFlowProvider)?.id != id) return;
      if (_picked != null) return;
      setState(() => _picked = draft.pickedId);
    });
  }

  /// Bản nháp đang có trên màn, null khi chưa chọn.
  WrCommitDraft? _currentDraft() {
    final picked = _picked;
    return picked == null ? null : WrCommitDraft.picked(picked);
  }

  Future<void> _save(String action, {String? choice}) async {
    if (_busy) return;
    final text = action.trim();
    if (text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = ref.read(episodeFlowProvider)?.id;
      await ref.read(episodeFlowProvider.notifier).commit(text, choice: choice);
      // Đã lưu thật thì bỏ bản nháp trên máy.
      if (id != null) await WrCommitDraftStore.clear(id);
      if (mounted) context.push('/wr/flow/done');
    } catch (e, s) {
      logFlowError('commitAction', e, s);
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

    final situation = _situationOf(episode);
    final effectiveDim = _effectiveDim(episode, situation);
    final options = _options(episode, situation, effectiveDim);
    final optionsLoaded = !ref.watch(wrPracticeOptionsProvider).isLoading;
    _restore(episode, options, optionsLoaded: optionsLoaded);
    _loadLocalDraft(episode);

    ReflectNextOption? picked;
    for (final o in options) {
      if (o.id == _picked) picked = o;
    }

    return WrFlowScaffold(
      eyebrow: reflectStepEyebrow(3),
      title: takeAwayTitleForDim(effectiveDim),
      step: 3,
      onBack: () => context.pop(),
      // Script Sprint 2: "Đóng" ở bước 4 về Home và KHÔNG lưu gì vào Career
      // Memory (không khép Episode, không sinh STORY). Episode chỉ tạm dừng như
      // khi đóng ở các bước khác.
      onClose: _leave,
      primaryLabel: kTakeAwaySave,
      busy: _busy,
      onPrimary: picked == null
          ? null
          : () => _save(picked!.title, choice: picked.title),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(height: 9),
            WrMentorCard(
              key: Key('wr_choice_$i'),
              selected: _picked == options[i].id,
              onTap: _busy
                  ? null
                  : () => setState(() => _picked = options[i].id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WrParagraph(
                    options[i].title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.start,
                  ),
                  const SizedBox(height: 5),
                  // "Đánh đổi: …" đứng dòng riêng, theo v586.
                  WrParagraph(
                    options[i].desc,
                    style: TextStyle(
                      fontSize: 13,
                      color: WrTokens.textSecondary,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              wrKeepCompounds(_error!),
              style: TextStyle(fontSize: 14.5, color: WrTokens.accentCoral),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _leave() async {
    // "Lưu nháp": giữ cả thẻ đang chọn + bước hiện tại.
    final ep = ref.read(episodeFlowProvider);
    final id = ep?.id;
    if (id != null) await WrCommitDraftStore.save(id, _currentDraft());
    await WrFlowDraftStore.save(
      WrFlowDraft(
        step: 3,
        episodeId: id,
        situationCode: ep?.situationCode,
        detailText: ep?.notes[ReflectionPattern.explore.dbValue],
        moodCode: specMoodCodeFor(
          ref.read(pendingMoodProvider) ??
              ref.read(todayCheckinProvider).valueOrNull?.mood,
        ),
      ),
      ref.read(currentUserIdProvider),
    );
    try {
      await ref.read(episodeFlowProvider.notifier).pause();
    } catch (e, s) {
      logFlowError('pauseAtCommit', e, s);
    }
    if (mounted) context.go('/home');
  }
}
