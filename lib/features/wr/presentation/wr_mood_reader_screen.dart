// Thư viện Nội dung Cảm xúc — màn đọc / nghe (mockup v47 `screenContentReader`).
// Kiến trúc Dữ liệu Hai Lớp v1.6 §8.1, §8.2 + họp khách 2026-07-29.
//
// Bố cục v47: dải phong cảnh theo cảm xúc của bài · chip cảm xúc + "Đọc · 5
// phút" · tiêu đề · (bài nghe: khối phát) · lời dẫn · thân bài · "Câu hỏi để
// mang theo" · nút "Xong, đọc bài khác".
//
// Giữ từ buổi họp 2026-07-29:
//   1. HEADER GIỮ NGUYÊN KHI CUỘN: nút lùi luôn ở đỉnh, cuộn qua tiêu đề thì
//      thanh phủ nền và hiện tên bài thu nhỏ.
//   2. CHỮ GIÃN RA ("đọc bị tức mắt"): cỡ chữ lớn hơn mockup một bậc.
//   3. NGHE ĐƯỢC THẬT: có bản thu thì phát bằng just_audio. Chưa có thì trước
//      đây dựng bằng giọng AI tại chỗ; từ v47 việc đó đi theo `kAiVoiceEnabled`
//      (mặc định tắt).
//
// ⚠ §XII.3: màn này KHÔNG hiển thị `script` (kịch bản lồng tiếng) dù mockup có
//   khối "Kịch bản lồng tiếng (nội bộ)". Trường đó không tồn tại trong
//   [MoodContent] vì repository đọc qua view `wr_mood_content_public`.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/data/ausynclab_tts_service.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_ai_voice.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_ai_consent_sheet.dart';
import '../../../core/models/checkin.dart' show Mood;
import '../../../core/models/wr_mood_content.dart';
import '../../../core/theme/wr_text.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_pill_back.dart';
import '../mood_content_providers.dart';
import 'wr_mood_library_screen.dart' show kWrBandContentGap, moodContentMeta;
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

class WrMoodReaderScreen extends ConsumerWidget {
  const WrMoodReaderScreen({
    super.key,
    required this.contentId,
    this.fromLibrary = false,
  });

  final String contentId;

  /// Mở từ màn Thư viện: "Xong, đọc bài khác" chỉ cần lùi về đó. Mở từ Home
  /// thì nút đó thay màn này bằng Thư viện.
  final bool fromLibrary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(wrMoodLibraryProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: library.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const _ReaderMissing(),
        data: (grouped) {
          final item = grouped.values
              .expand((items) => items)
              .where((c) => c.id == contentId)
              .firstOrNull;
          if (item == null) return const _ReaderMissing();
          return _ReaderBody(item: item, fromLibrary: fromLibrary);
        },
      ),
    );
  }
}

/// Tách bài thành ba phần như mockup (`screenContentReader`): đoạn đầu là lời
/// dẫn, đoạn cuối là "Câu hỏi để mang theo" nếu bài có từ ba đoạn trở lên và
/// đoạn cuối kết bằng dấu hỏi, còn lại là thân bài.
({String? lead, List<String> body, String? ask}) splitMoodArticle(
  List<String> paragraphs,
) {
  if (paragraphs.isEmpty) return (lead: null, body: const [], ask: null);
  final hasAsk =
      paragraphs.length > 2 && RegExp(r'\?\s*$').hasMatch(paragraphs.last);
  return (
    lead: paragraphs.first,
    body: paragraphs.sublist(
      1,
      hasAsk ? paragraphs.length - 1 : paragraphs.length,
    ),
    ask: hasAsk ? paragraphs.last : null,
  );
}

class _ReaderBody extends StatefulWidget {
  const _ReaderBody({required this.item, required this.fromLibrary});

  final MoodContent item;
  final bool fromLibrary;

  @override
  State<_ReaderBody> createState() => _ReaderBodyState();
}

class _ReaderBodyState extends State<_ReaderBody> {
  final _scroll = ScrollController();

  /// Chiều cao thanh ghim trên cùng (chưa tính thanh trạng thái).
  static const _barHeight = 56.0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Về Thư viện: mở từ Thư viện thì lùi một bước, mở từ Home thì thay màn
  /// này bằng Thư viện của đúng cảm xúc bài đang đọc.
  void _toLibrary() {
    if (widget.fromLibrary && context.canPop()) {
      context.pop();
    } else {
      context.pushReplacement(
        '/wr/mood-library?mood=${widget.item.mood.moodContentKey}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final mood = item.mood.moodContentKey;
    final top = MediaQuery.paddingOf(context).top;
    final parts = splitMoodArticle(item.paragraphs);

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              // Dải phong cảnh trôi theo nội dung, như mockup.
              AnimatedBuilder(
                animation: _scroll,
                builder: (_, child) => Positioned(
                  top: -(_scroll.hasClients ? _scroll.offset : 0.0),
                  left: 0,
                  right: 0,
                  child: child!,
                ),
                child: WrReflectBand(mood: mood),
              ),
              ListView(
                controller: _scroll,
                // Chữ bắt đầu dưới dải ảnh như màn Thư viện: 16 + nút 32 +
                // [kWrBandContentGap] + 18 = 118.
                padding: EdgeInsets.fromLTRB(
                  20,
                  top + 14 + 42 + kWrBandContentGap + 12,
                  20,
                  24,
                ),
                children: [
                  Row(
                    children: [
                      _MoodChip(mood: item.mood),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          wrKeepCompounds(moodContentMeta(item)),
                          style: TextStyle(
                            fontSize: 13,
                            color: WrTokens.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    wrKeepCompounds(item.title),
                    key: const Key('wr_mood_reader_title'),
                    style: TextStyle(
                      fontFamily: WrText.serifFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.38,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (item.type == MoodContentType.audio) ...[
                    _AudioPlayerBlock(item: item),
                    const SizedBox(height: 18),
                  ],
                  if (parts.lead != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Text(
                        wrKeepCompounds(parts.lead!),
                        key: const Key('wr_mood_reader_lead'),
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w500,
                          color: WrTokens.textTitle,
                          height: 1.65,
                        ),
                      ),
                    ),
                  for (final p in parts.body)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        wrKeepCompounds(p),
                        style: TextStyle(
                          fontSize: 16,
                          color: WrTokens.textSecondary,
                          height: 1.8,
                        ),
                      ),
                    ),
                  if (parts.ask != null) _AskBlock(question: parts.ask!),
                  if (item.placeholder) ...[
                    const SizedBox(height: 18),
                    Center(
                      child: Text(
                        wrKeepCompounds(tr(
                          'Bản nháp, chưa biên tập chính thức',
                          'Draft, not yet properly edited',
                        )),
                        key: const Key('wr_mood_draft_notice'),
                        style: TextStyle(
                          fontSize: 13,
                          color: WrTokens.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              AnimatedBuilder(
                animation: _scroll,
                builder: (context, _) {
                  final offset = _scroll.hasClients ? _scroll.offset : 0.0;
                  final t = (offset / 60).clamp(0.0, 1.0);
                  return Container(
                    key: const Key('wr_mood_reader_header'),
                    height: top + _barHeight + 8,
                    padding: EdgeInsets.fromLTRB(20, top, 20, 0),
                    decoration: BoxDecoration(
                      color: WrTokens.bgApp.withValues(alpha: t),
                      border: Border(
                        bottom: BorderSide(
                          color: WrTokens.divider.withValues(alpha: t),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        WrPillBack(
                          key: const Key('wr_mood_reader_back'),
                          label: tr('Thư viện', 'Library'),
                          onTap: _toLibrary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Opacity(
                            opacity: t,
                            child: Text(
                              wrKeepCompounds(item.title),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                  );
                },
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: WrPillButton(
              key: const Key('wr_mood_reader_done'),
              label: item.type == MoodContentType.audio
                  ? tr('Xong, nghe bài khác', 'Done, listen to another')
                  : tr('Xong, đọc bài khác', 'Done, read another'),
              variant: WrPillVariant.coral,
              onPressed: _toLibrary,
            ),
          ),
        ),
      ],
    );
  }
}

/// `.mood-chip` — chấm màu + tên cảm xúc của bài.
class _MoodChip extends StatelessWidget {
  const _MoodChip({required this.mood});

  final Mood mood;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: WrTokens.bgCard.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: WrTokens.borderControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: WrMoodPalette.dot(mood.moodContentKey),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            wrKeepCompounds(moodLabel(mood)),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
        ],
      ),
    );
  }
}

/// `.rd-ask` — "Câu hỏi để mang theo".
class _AskBlock extends StatelessWidget {
  const _AskBlock({required this.question});

  final String question;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('wr_mood_reader_ask'),
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: WrTokens.accentCoralSoft,
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(14)),
        border: Border(
          left: BorderSide(color: WrTokens.accentCoralMotif, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(
              tr('CÂU HỎI ĐỂ MANG THEO', 'A QUESTION TO TAKE WITH YOU'),
            ),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: WrTokens.accentCoral,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(question),
            style: WrText.serifQuote(fontSize: 16, color: WrTokens.textTitle),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Khối trình phát cho HEALING AUDIO.
//
// Ba trạng thái, và cả ba đều nói ra đúng điều đang xảy ra:
//   • có `audioUrl`  → phát ngay
//   • chưa có        → nút "Nghe bằng giọng đọc AI", dựng tại chỗ rồi phát
//   • dựng thất bại  → hiện nguyên văn lý do (ví dụ gói API chưa mở)
//
// Bản thu dựng ở đây KHÔNG được lưu xuống DB từ phía app: client chỉ có quyền
// đọc thư viện. Đội vận hành dựng sẵn rồi ghi vào `wr_mood_content.audio_url`;
// nút này là lối thoát cho bài chưa kịp dựng, không phải quy trình chính.
// ---------------------------------------------------------------------------

class _AudioPlayerBlock extends StatelessWidget {
  const _AudioPlayerBlock({required this.item});

  final MoodContent item;

  @override
  Widget build(BuildContext context) {
    return WrMoodAudioPlayer(item: item);
  }
}

/// Khối trình phát audio dùng chung cho màn đọc cảm xúc và thẻ nghe trên Home
/// (`02_hom-nay_da-chon-cam-xuc.webp`).
class WrMoodAudioPlayer extends ConsumerStatefulWidget {
  const WrMoodAudioPlayer({
    super.key,
    required this.item,
    this.compact = false,
    this.mood,
    this.onReadMore,
  });

  final MoodContent item;
  final bool compact;
  final Mood? mood;
  final VoidCallback? onReadMore;

  @override
  ConsumerState<WrMoodAudioPlayer> createState() => _WrMoodAudioPlayerState();
}

class _WrMoodAudioPlayerState extends ConsumerState<WrMoodAudioPlayer> {
  /// Tạo muộn: hàm dựng của [AudioPlayer] chạm platform channel, mà màn này
  /// được dựng trong widget test không có nền tảng thật.
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _playerState;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;

  String? _url;
  bool _busy = false;
  Duration _position = Duration.zero;
  Duration? _duration;

  /// Đang gọi TTS dựng bản thu, khác với đang tải một bản thu có sẵn — hai
  /// việc chờ khác nhau thì dòng trạng thái phải nói khác nhau.
  bool _synthesizing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _url = widget.item.hasAudio ? widget.item.audioUrl : null;
  }

  @override
  void didUpdateWidget(covariant WrMoodAudioPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _playerState?.cancel();
      _positionSub?.cancel();
      _durationSub?.cancel();
      _player?.dispose();
      _player = null;
      _position = Duration.zero;
      _duration = null;
      _error = null;
      _busy = false;
      _synthesizing = false;
      _url = widget.item.hasAudio ? widget.item.audioUrl : null;
    }
  }

  @override
  void dispose() {
    _playerState?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final player = _player = AudioPlayer();
    // Nghe trạng thái để nút đổi biểu tượng theo trình phát chứ không chỉ theo
    // lần bấm. Phát hết bài thì just_audio giữ `playing = true` ở trạng thái
    // `completed`: không tua về đầu thì nút kẹt ở "dừng" và bấm lại không phát.
    _playerState = player.playerStateStream.listen((state) async {
      if (state.processingState == ProcessingState.completed) {
        await player.pause();
        await player.seek(Duration.zero);
        if (mounted) setState(() => _position = Duration.zero);
      }
      if (mounted) setState(() {});
    });
    _positionSub = player.positionStream.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _durationSub = player.durationStream.listen((dur) {
      if (mounted) setState(() => _duration = dur);
    });
    return player;
  }

  Future<void> _toggle() async {
    if (_busy) return;

    // Dựng bản thu nghĩa là gửi đoạn chữ thẳng sang Ausynclab — màn này gọi
    // `AusynclabTtsService` trực tiếp, không đi qua Edge Function nào, nên
    // không có chốt chặn phía máy chủ nào đỡ cho nó. Cổng chặn ở đây là chốt
    // DUY NHẤT của luồng này.
    //
    // Hỏi trước cả `_url` đã có sẵn hay chưa: lần phát lại không gửi gì thêm,
    // nhưng lần đầu thì có, và người dùng cần biết trước lần đầu đó.
    // Giọng AI đang tắt (mockup v47, khách 06/10): bài chưa có bản thu thì
    // không dựng tại chỗ nữa.
    if (_url == null && !kAiVoiceEnabled) {
      if (widget.compact && widget.onReadMore != null) {
        widget.onReadMore!();
      }
      return;
    }
    if (_url == null && !await ensureAiConsent(context, ref)) return;

    setState(() {
      _busy = true;
      _synthesizing = _url == null;
      _error = null;
    });
    try {
      // Chưa có bản thu thì dựng trước. Chỉ dựng MỘT lần cho mỗi lần mở màn —
      // `_url` giữ lại kết quả, bấm dừng rồi phát lại không gọi TTS nữa.
      final url = _url ??= await ref
          .read(ttsServiceProvider)
          .synthesize(text: widget.item.body, name: widget.item.title);

      final player = _ensurePlayer();
      if (player.playing) {
        await player.pause();
      } else {
        if (player.audioSource == null) await player.setUrl(url);
        // KHÔNG await: Future của `play()` chỉ xong khi bài dừng hoặc phát
        // hết, nên await ở đây giữ `_busy` suốt cả bài — vòng quay không tắt
        // và nút dừng bị chặn (lộ ra trên máy thật 10/10). Biểu tượng nút đổi
        // theo `playerStateStream`.
        unawaited(player.play());
      }
    } on TtsException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            'Không phát được bản thu này.',
            'Could not play this recording.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _synthesizing = false;
        });
      }
    }
  }

  String _formatMmSs(Duration d) {
    final totalSecs = d.inSeconds;
    final mins = totalSecs ~/ 60;
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final playing = _player?.playing ?? false;
    if (widget.compact) {
      return _buildCompact(playing);
    }

    return WrCard(
      key: const Key('wr_mood_audio_player'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Column(
        children: [
          GestureDetector(
            key: const Key('wr_mood_audio_play'),
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: WrTokens.ctaBg,
                shape: BoxShape.circle,
              ),
              child: _busy
                  ? Padding(
                      padding: const EdgeInsets.all(19),
                      child: CircularProgressIndicator(
                        color: WrTokens.ctaFg,
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 32,
                      color: WrTokens.ctaFg,
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            wrKeepCompounds(
              _error ??
                  (_synthesizing
                      ? tr(
                          'Đang dựng bản thu bằng giọng đọc AI…',
                          'Building the recording with the AI voice…',
                        )
                      : _busy
                      ? tr('Đang tải bản thu…', 'Loading the recording…')
                      : _url != null
                      ? widget.item.durationLabel
                      : kAiVoiceEnabled
                      ? tr('Nghe bằng giọng đọc AI', 'Listen with the AI voice')
                      : tr(
                          'Bản thu đang được chuẩn bị.',
                          'The recording is on its way.',
                        )),
            ),
            key: const Key('wr_mood_audio_status'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: _error != null
                  ? WrTokens.accentCoral
                  : WrTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompact(bool playing) {
    final mood = widget.mood ?? widget.item.mood;
    final total = _duration;
    final progress = (total != null && total.inMilliseconds > 0)
        ? (_position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final timeText = total != null
        ? '${_formatMmSs(_position)} / ${_formatMmSs(total)}'
        : '${_formatMmSs(_position)} / ${widget.item.durationLabel}';

    final buttonLabel = _busy
        ? tr('Đang tải…', 'Loading…')
        : playing
        ? tr('Tạm dừng', 'Pause')
        : _position > Duration.zero
        ? tr('Nghe tiếp', 'Resume')
        : tr('Nghe ngay', 'Listen now');

    return WrCard(
      key: const Key('wr_home_mood_content_card'),
      padding: const EdgeInsets.all(18),
      onTap: widget.onReadMore,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.headphones_outlined,
                size: 20,
                color: WrTokens.accentNavy,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  wrKeepCompounds(
                    tr(
                      'Nghe cho lúc ${moodLabel(mood)}',
                      'Listen for ${moodLabel(mood)}',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            wrKeepCompounds(widget.item.title),
            style: TextStyle(
              fontFamily: WrText.serifFamily,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 7,
            decoration: BoxDecoration(
              color: WrTokens.bgSubtle,
              borderRadius: BorderRadius.circular(6),
            ),
            clipBehavior: Clip.antiAlias,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  decoration: BoxDecoration(
                    color: WrTokens.ctaBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  wrKeepCompounds(
                    _error ?? timeText,
                  ),
                  key: const Key('wr_home_mood_content_meta'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: _error != null
                        ? WrTokens.accentCoral
                        : WrTokens.textMuted,
                  ),
                ),
              ),
              if (widget.onReadMore != null) ...[
                const SizedBox(width: 12),
                GestureDetector(
                  key: const Key('wr_home_mood_library_link'),
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onReadMore,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      wrKeepCompounds(
                        tr('Đọc góc nhìn ›', 'Read perspective ›'),
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.accentNavy,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('wr_home_mood_listen'),
              onPressed: _toggle,
              style: FilledButton.styleFrom(
                backgroundColor: WrTokens.ctaBg,
                foregroundColor: WrTokens.ctaFg,
                minimumSize: const Size(double.infinity, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                side: BorderSide(color: WrTokens.accentCoralMotif),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 20,
                color: WrTokens.ctaFg,
              ),
              label: Text(
                wrKeepCompounds(buttonLabel),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.ctaFg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReaderMissing extends StatelessWidget {
  const _ReaderMissing();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Text(
          wrKeepCompounds(
            tr('Không mở được nội dung này.', 'Could not open this content.'),
          ),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: WrTokens.textMuted),
        ),
      ),
    );
  }
}
