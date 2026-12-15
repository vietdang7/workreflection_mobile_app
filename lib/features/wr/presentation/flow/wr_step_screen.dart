// Bước 0 — Notice: CHỌN một tình huống (Kiến trúc Dữ liệu v2.0 §V).
//
// Đây là màn đầu tiên sau khi chạm một ô cảm xúc ở Home. Người dùng chọn một
// trong năm tình huống (đã lọc theo cảm xúc, §III; xoay vòng chống lặp, §IV)
// hoặc "Điều khác, để tôi tự mô tả", rồi bấm Tiếp tục (mockup v47, bước 1/4
// "Chọn chuyện").
//
// ---------------------------------------------------------------------------
// Vì sao màn này thay hẳn chuỗi câu hỏi cũ
// ---------------------------------------------------------------------------
//
// Bản trước: màn này chạy hết chuỗi Pattern của archetype, mỗi Pattern một câu
// hỏi. Bước ĐẦU là `notice` — một ô chữ trống; chip tình huống nằm ở `name`, mà
// `name` chỉ có trong 4 trên 6 archetype. Người check-in "mệt mỏi" (→ Recovery)
// hay chọn "muốn tiến bộ" (→ Growth) đi hết phiên mà không được đưa ra một lựa
// chọn nào, và Episode khép lại với `situation_code = NULL`.
//
// Mà `situation_code` chính là nguyên liệu của recentSituationIds — nguồn duy
// nhất của "Tình huống lặp lại", "Nhu cầu chủ đạo" và gợi ý Practice Theme
// (§4.3). Mất nó là mất cả ba. Xem ghi chú đầy đủ ở `wr_reflect_flow.dart`.
//
// §V chỉ giữ MỘT chỗ được phép viết tay: ô chi tiết không bắt buộc ở bước sau
// (`wr_detail_screen.dart`). Ở đây thì không có ô chữ nào.
//
// ---------------------------------------------------------------------------
// Episode được mở Ở ĐÂY, không phải ở Home
// ---------------------------------------------------------------------------
//
// Home chỉ ghi check-in rồi đẩy sang màn này. Episode chỉ sinh ra khi người
// dùng thật sự chạm một tình huống — ai mở lên rồi thoát ngay không để lại một
// phiên rỗng nào trong `wr_reflection_episodes`, và con số Career Health Check
// (đếm Episode) không bị thổi phồng bởi những lần chỉ ghé qua.
//
// Đi kèm điều đó là một luật ở đầu kia (khách 2026-08-24): mỗi lần chạm ô cảm
// xúc ở Home đều gọi `leave()`, nên màn này LUÔN bắt đầu với controller rỗng và
// luôn mở một Episode mới. Trước đó, một phiên bỏ dở còn nằm trong controller
// sẽ hút lần check-in kế tiếp về bước dở của nó (khối chuyển tiếp cuối
// `build`), và lần ấy không được đếm. Từ nay chỉ hai đường được phép nạp sẵn
// một phiên vào controller: thẻ "Còn dở" ở Home và nút "Hiểu lại chuyện này" ở
// chi tiết Episode — cả hai đều là lời mời quay lại có chủ đích của người dùng.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/wr_repository.dart';
import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/wr_flow_error.dart';
import '../../../../core/logic/wr_reflect_flow.dart';
import '../../../../core/logic/wr_reflect_v47.dart';
import '../../../../core/logic/wr_situation_picker.dart';
import '../../../../core/models/checkin.dart';
import '../../../../core/models/wr_content.dart';
import '../../../../core/models/wr_episode.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../episode_flow_controller.dart';
import '../../wr_providers.dart';
import '../../../auth/guest_session.dart';
import 'wr_flow_scaffold.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

class WrStepScreen extends ConsumerStatefulWidget {
  const WrStepScreen({super.key});

  @override
  ConsumerState<WrStepScreen> createState() => _WrStepScreenState();
}

class _WrStepScreenState extends ConsumerState<WrStepScreen> {
  /// Chip đang sáng. Null cho tới khi người dùng chạm.
  String? _selectedCode;
  bool _busy = false;
  String? _error;

  /// Danh sách tình huống đang hiện. Giữ ở state để "Xem tình huống khác" đổi
  /// được, và để danh sách không bị trộn lại mỗi lần widget dựng lại.
  List<WrSituation>? _choices;

  /// true khi người dùng đã bấm "Xem tất cả, không chỉ theo cảm xúc" (§III).
  /// "Xem tình huống khác" bật lại bộ lọc (script Sprint 2).
  bool _ignoreMoodFilter = false;

  /// Đã chọn xong ở CHÍNH màn này và đi tiếp sang bước 2. Khi người dùng bấm
  /// lùi từ bước 2 về (script Sprint 2: lùi về bước 1 giữ nguyên lựa chọn), màn
  /// này phải hiện lại danh sách để đổi tình huống, không tự chuyển tiếp nữa.
  bool _pickedHere = false;

  /// Cảm xúc dùng để lọc chip.
  ///
  /// Ưu tiên cảm xúc vừa chạm ở Home; chưa có thì đọc check-in hôm nay. Đọc
  /// check-in chứ không suy từ `energy` của Episode: "căng thẳng" và "mệt mỏi"
  /// cùng là năng lượng thấp nhưng §III lọc theo hai cụm chiều khác nhau.
  Mood? get _mood =>
      ref.read(pendingMoodProvider) ??
      ref.read(todayCheckinProvider).valueOrNull?.mood;

  List<String> get _recentIds =>
      ref.read(wrRecentSituationIdsProvider).valueOrNull ?? const [];

  /// Năm tình huống cho bước Notice, đã lọc theo cảm xúc và tránh lặp (§III, §IV).
  List<WrSituation> _situationChoices() {
    // Đã chốt danh sách thì giữ nguyên, kể cả khi lịch sử xoay vòng đang tải
    // lại sau một lần chọn (lùi từ bước 2 về phải thấy đúng danh sách cũ).
    final cached = _choices;
    if (cached != null) return cached;
    final all = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    if (all.isEmpty) return const [];

    // Phải ĐỢI lịch sử xoay vòng tải xong mới chốt danh sách. `_choices` chỉ
    // tính đúng một lần (`??=`), nên nếu khung hình đầu chạy khi provider còn
    // đang tải thì `recentIds` là rỗng và danh sách sai đó nằm lại vĩnh viễn:
    // mất ô neo, mất luôn cả cơ chế chống lặp. Chờ một khung hình rẻ hơn nhiều
    // so với việc người dùng không bao giờ chạm lại được điều mình đang gặp.
    final recent = ref.watch(wrRecentSituationIdsProvider);
    if (recent.isLoading) return const [];

    return _choices ??= pickSituationChoices(
      all: all,
      mood: _ignoreMoodFilter ? null : _mood,
      recentIds: recent.valueOrNull ?? const [],
    );
  }

  /// Trộn lại danh sách. "Xem tình huống khác" lọc lại theo cảm xúc, "Xem tất
  /// cả" bỏ lọc (script Sprint 2, `getSituationChoices(state.homeMoodDims)` /
  /// `getSituationChoices(null)`).
  void _reshuffle({required bool dropMoodFilter}) {
    setState(() {
      _ignoreMoodFilter = dropMoodFilter;
      _choices = null;
      _selectedCode = null;
    });
  }

  /// Ghi mã tình huống vừa chọn vào lịch sử chống lặp (§4.1).
  Future<void> _rememberChosen(String code) async {
    try {
      final updated = rememberSituation(code, _recentIds);
      await ref.read(wrRepositoryProvider).saveRecentSituationIds(updated);
      ref.invalidate(wrRecentSituationIdsProvider);
    } catch (_) {
      /* best-effort: xoay vòng kém đi một nhịp, không mất dữ liệu phản tư */
    }
  }

  /// Phiên đang thật sự chạy, không phải xác một phiên đã khép.
  ///
  /// `integrated` nghĩa là phiên đã vào Career Memory. Nó vẫn nằm trong
  /// controller khi người dùng rời màn Đóng bằng thanh tab hoặc nút Back của hệ
  /// thống thay vì nút "Xong" — nút đó mới gọi `leave()`. Không lọc ở đây thì
  /// lần check-in kế tiếp bị kéo ngược vào phiên cũ thay vì mở phiên mới.
  ReflectionEpisode? _liveEpisode(ReflectionEpisode? episode) =>
      (episode == null || episode.state == ExperienceState.integrated)
      ? null
      : episode;

  /// Chạm một chip là đã trả lời — mở Episode nếu chưa có, ghi bước Notice, đi
  /// tiếp. [situation] null nghĩa là nhánh "Điều khác".
  Future<void> _pick(WrSituation? situation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final notifier = ref.read(episodeFlowProvider.notifier);

      // Chưa có Episode nào thì mở tại đây. Archetype suy từ cảm xúc check-in
      // (§9.1: Home chỉ có bốn ô cảm xúc, không có màn chọn khoảnh khắc).
      final live = _liveEpisode(ref.read(episodeFlowProvider));
      if (live == null) {
        final mood = _mood;
        final energy =
            ref.read(pendingEnergyProvider) ??
            ref.read(todayCheckinProvider).valueOrNull?.energy;
        if (energy == null || mood == null) {
          // Vào thẳng route mà không qua check-in — không đủ dữ kiện để mở
          // phiên. Đưa về Home thay vì mở một Episode thiếu cảm xúc.
          if (mounted) context.go('/home');
          return;
        }
        await notifier.start(
          energy: energy,
          moment: momentForMood(mood),
          mood: mood,
        );
      }

      await notifier.submitStep(
        pattern: ReflectionPattern.notice,
        note: noticeNoteFor(situation),
        situation: situation,
        // Lùi về đổi từ một tình huống sang "Điều khác": gỡ tình huống cũ.
        clearSituation: situation == null && live?.situationCode != null,
      );

      if (situation != null) await _rememberChosen(situation.code);

      // push (không thay thế) để bước 2 bấm lùi về đúng màn này, còn nguyên
      // danh sách và lựa chọn.
      _pickedHere = true;
      if (mounted) context.push('/wr/flow/detail');
    } catch (e, s) {
      logFlowError('pickSituation', e, s);
      if (mounted) {
        setState(
          () => _error = flowErrorMessage(
            tr(
              'Không mở được phiên phản tư. Thử lại.',
              'Could not open the reflection session. Try again.',
            ),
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
    final episode = _liveEpisode(ref.watch(episodeFlowProvider));

    // Phiên đang dở được nạp lại (nút "Tiếp tục" ở Home, hoặc mở lại từ Hành
    // trình) mà đã qua bước Notice rồi thì không hỏi lại tình huống — đi thẳng
    // tới bước còn dở. `isCurrent` là chốt an toàn: chỉ màn đang đứng trên cùng
    // mới được điều hướng, nếu không một bản dựng lại của màn này khi nó đã nằm
    // dưới đáy stack sẽ đè mất màn người dùng đang xem.
    if (!_pickedHere &&
        episode != null &&
        (episode.situationCode != null ||
            episode.patternsDone.contains(ReflectionPattern.notice))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent != true) return;
        context.pushReplacement('/wr/flow/detail');
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    final choices = _situationChoices();
    // Script Sprint 2: chip cảm xúc và link "Xem tất cả" còn nguyên sau khi
    // bấm "Xem tất cả" (chúng chỉ phụ thuộc cảm xúc đã chọn).
    final mood = _mood;
    final filtered = mood != null;

    WrSituation? selectedSituation;
    for (final sit in choices) {
      if (sit.code == _selectedCode) selectedSituation = sit;
    }
    final canContinue = _selectedCode != null && !_busy;

    return WrFlowScaffold(
      eyebrow: reflectStepEyebrow(0),
      // Chip cảm xúc vừa chọn ở Home (`.mood-chip`).
      eyebrowTrailing: filtered
          ? WrMoodChip(key: const Key('wr_step_mood_chip'), mood: mood)
          : null,
      title: kPickStoryTitle,
      subtitle: kPickStorySubtitle,
      step: 0,
      onBack: () => context.pop(),
      onClose: _leave,
      primaryLabel: tr('Tiếp tục', 'Continue'),
      busy: _busy,
      // Mockup v47: chạm một dòng chỉ là CHỌN, bấm Tiếp tục mới đi. Bản trước
      // chạm là đi luôn — chạm nhầm thì không có đường lùi.
      onPrimary: canContinue
          ? () => _pick(_selectedCode == 'other' ? null : selectedSituation)
          : null,
      aboveActions: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              GestureDetector(
                key: const Key('wr_step_reshuffle'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _reshuffle(dropMoodFilter: false),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          wrKeepCompounds(
                            tr('Xem tình huống khác', 'See other situations'),
                          ),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: WrTokens.accentNavy,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward,
                        size: 14,
                        color: WrTokens.accentNavy,
                      ),
                    ],
                  ),
                ),
              ),
              if (filtered)
                GestureDetector(
                  key: const Key('wr_step_show_all'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _reshuffle(dropMoodFilter: true),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      wrKeepCompounds(tr('Xem tất cả', 'See all')),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: WrTokens.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Danh sách tình huống còn đang tải (khách mới vừa đăng nhập ẩn danh
          // có thể mất vài giây): báo đang tải, đừng để "Điều khác" đứng một
          // mình như thể không có gì để chọn.
          if (choices.isEmpty &&
              (ref.watch(wrSituationsProvider).isLoading ||
                  ref.watch(wrRecentSituationIdsProvider).isLoading)) ...[
            const Padding(
              key: Key('wr_situation_loading'),
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ],
          // Ô neo — điều gần nhất người dùng đã chọn trong cụm này — vẫn đứng
          // đầu (`pickSituationChoices`), nhưng v47 không còn ô cao hơn.
          for (final sit in choices) ...[
            WrRadioOption(
              key: Key('wr_situation_${sit.code}'),
              label: sit.text,
              selected: _selectedCode == sit.code,
              onTap: _busy ? null : () => _select(sit.code),
            ),
            const SizedBox(height: 8),
          ],
          // §III: "Điều khác" LUÔN có mặt, viền nét đứt + bút như mockup.
          WrRadioOption(
            key: const Key('wr_situation_other'),
            label: kOtherSituationLabel,
            selected: _selectedCode == 'other',
            custom: true,
            onTap: _busy ? null : () => _select('other'),
          ),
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

  void _select(String code) => setState(() {
    _selectedCode = code;
    _error = null;
  });

  Future<void> _leave() async {
    await ref.read(episodeFlowProvider.notifier).pause();
    if (mounted) {
      if (ref.read(isGuestProvider)) {
        context.go('/auth');
      } else {
        context.go('/home');
      }
    }
  }
}
