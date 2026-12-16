// Thư viện học tập — video, tài liệu online của web, xem ngay trong app.
//
//   /wr/learning-library        danh sách, mỗi tài liệu một thẻ có ảnh bìa
//   /wr/learning-library/:id    một video: trình phát YouTube + mô tả
//
// Lối vào: thẻ ngay dưới Trà Chiều ở tab Phát triển. Bối cảnh và các quyết định
// của khách nằm ở `wr_learning_resource.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../core/data/wr_learning_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/models/wr_learning_resource.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_link_row.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../workshops/workshops_providers.dart' show activeWorkshopsProvider;
import '../../../core/logic/wr_tra_chieu.dart' show upcomingTraChieu;

/// Nhãn chương trình — dùng chung cho thẻ ở tab Phát triển và màn danh sách.
String get kLearningLibraryLabel => tr(
  'Tâm thế người đi làm',
  'Workplace Mindset',
);

/// Câu giới thiệu chuỗi — dùng ở thẻ tab Phát triển.
String get kLearningLibraryIntro => tr(
  'Các góc nhìn, tâm thế và cách ứng xử trước những tình huống thực tế nơi công sở.',
  'Perspectives, mindset, and practical responses in the workplace.',
);

/// Dòng thông tin phụ của thẻ Tâm thế người đi làm.
String get kLearningLibraryMeta => tr(
  '1 tập đã đăng · mỗi tập khoảng 9\u00A0phút',
  '1 episode published · about 9\u00A0minutes each',
);

/// Giới thiệu đầu màn hình chi tiết Tâm thế người đi làm (script `screenTamThe`).
String get kTamTheScreenIntro => tr(
  'Mỗi tập là một tình huống có thật ở nơi làm việc, nhìn từ phía bạn và từ phía những người còn lại.',
  'Each episode is a real workplace situation, seen from your perspective and from those around you.',
);

/// Mở một tài liệu: video YouTube thì phát trong app, còn lại mở link ngoài.
void openLearningResource(BuildContext context, LearningResource resource) {
  if (resource.youtubeId != null) {
    context.push('/wr/learning-library/${resource.id}');
    return;
  }
  final url = resource.url;
  if (url != null) {
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
}

// ---------------------------------------------------------------------------

/// Màn Mở rộng (ảnh 23): hai lối đi — Khoá học (`/wr/learning-library`) và
/// Workshop (`/wr/tra-chieu`).
class WrExpandScreen extends ConsumerWidget {
  const WrExpandScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resources = ref.watch(wrLearningResourcesProvider).valueOrNull ?? const [];
    final workshops = ref.watch(activeWorkshopsProvider).valueOrNull ?? const [];
    final teaCount = upcomingTraChieu(workshops, now: DateTime.now()).length;
    final epCount = resources.isNotEmpty ? resources.length : 4;
    final sessionCount = teaCount > 0 ? teaCount : 7;

    return WrDetailScaffold(
      art: WrHeroArt.act,
      backLabel: tr('Phát triển', 'Develop'),
      eyebrow: tr('Mở rộng', 'Expand'),
      title: tr('Mở rộng', 'Expand'),
      children: [
        Text(
          wrKeepWords(
            tr(
              'Chương trình Đào tạo & Workshop thực chiến để giúp bạn phát triển bền vững.',
              'Practical training & workshop programmes to help you grow sustainably.',
            ),
          ),
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),
        _ExpandMenuCard(
          key: const Key('wr_expand_course_card'),
          isVideo: true,
          tag: tr('Khoá học', 'Course'),
          eyebrow: tr('Khoá học', 'Course'),
          title: tr('Đi làm, mình có lựa chọn', 'At work, we have choices'),
          meta: tr(
            '$epCount tập · khoảng 9 phút mỗi tập',
            '$epCount episodes · about 9 min each',
          ),
          onTap: () => context.push('/wr/learning-library'),
        ),
        const SizedBox(height: 12),
        _ExpandMenuCard(
          key: const Key('wr_expand_workshop_card'),
          isVideo: false,
          tag: tr('Workshop', 'Workshop'),
          eyebrow: tr('Workshop', 'Workshop'),
          title: tr('Trà chiều nghề nghiệp', 'Career Tea Time'),
          meta: tr(
            'Nơi gặp gỡ và trò chuyện về nghề nghiệp · $sessionCount buổi',
            'A place to meet and talk about career · $sessionCount sessions',
          ),
          onTap: () => context.push('/wr/tra-chieu'),
        ),
      ],
    );
  }
}

class _ExpandMenuCard extends StatelessWidget {
  const _ExpandMenuCard({
    super.key,
    required this.isVideo,
    required this.tag,
    required this.eyebrow,
    required this.title,
    required this.meta,
    required this.onTap,
  });

  final bool isVideo;
  final String tag;
  final String eyebrow;
  final String title;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final thumbBg = isVideo
        ? (WrTokens.isDark ? WrTokens.bgSubtle : WrTokens.textTitle)
        : WrTokens.bgSubtle;
    return WrCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 104,
              height: 78,
              color: thumbBg,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  WrMotif(
                    kind: isVideo ? WrMotifKind.arcs : WrMotifKind.halfs,
                    small: true,
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: WrTokens.bgCard.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        wrKeepCompounds(tag),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: WrTokens.textTitle,
                        ),
                      ),
                    ),
                  ),
                  if (isVideo)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: WrTokens.ctaBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: WrTokens.ctaFg,
                          size: 18,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wrKeepCompounds(eyebrow),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  wrKeepCompounds(title),
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  wrKeepCompounds(meta),
                  style: TextStyle(
                    fontSize: 13,
                    color: WrTokens.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WrLearningLibraryScreen extends ConsumerWidget {
  const WrLearningLibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(wrLearningResourcesProvider);

    return WrDetailScaffold(
      art: WrHeroArt.understand,
      backLabel: tr('Mở rộng', 'Expand'),
      eyebrow: tr('Mở rộng · YouTube', 'Expand · YouTube'),
      title: kLearningLibraryLabel,
      children: [
        Text(
          wrKeepWords(kTamTheScreenIntro),
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 16),
        ...async.when(
          loading: () => const [
            Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (_, _) => [
            _Notice(
              key: const Key('wr_learning_library_error'),
              text: tr(
                'Chưa tải được thư viện. Kiểm tra kết nối rồi thử lại.',
                'Could not load the library. Check your connection and try again.',
              ),
              action: tr('Thử lại', 'Try again'),
              onAction: () => ref.invalidate(wrLearningResourcesProvider),
            ),
          ],
          data: (items) => items.isEmpty
              ? [
                  _Notice(
                    key: const Key('wr_learning_library_empty'),
                    text: tr(
                      'Thư viện chưa có tài liệu nào.',
                      'The library has no materials yet.',
                    ),
                  ),
                ]
              : [
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TamTheEpisodeCard(
                        key: Key('wr_learning_resource_${items[i].id}'),
                        episodeNumber: i + 1,
                        duration: items[i].durationLabel ?? tr('9 phút', '9 min'),
                        title: items[i].title,
                        imageUrl: items[i].displayImageUrl,
                        onTap: () => openLearningResource(context, items[i]),
                      ),
                    ),
                ],
        ),
      ],
    );
  }
}

String cleanEpisodeTitle(String raw) {
  if (raw.contains('||')) {
    final parts = raw.split('||');
    if (parts.length > 1) {
      var right = parts[1].trim();
      right = right
          .replaceAll(RegExp(r'^Chủ đề\s*[:\s]*', caseSensitive: false), '')
          .trim();
      right = right.replaceAll(RegExp(r'^"|"$'), '').trim();
      if (right.isNotEmpty) return right;
    }
  }
  return raw.replaceAll(RegExp(r'^"|"$'), '').trim();
}

class _TamTheEpisodeCard extends StatelessWidget {
  const _TamTheEpisodeCard({
    super.key,
    required this.episodeNumber,
    required this.duration,
    required this.title,
    this.imageUrl,
    required this.onTap,
  });

  final int episodeNumber;
  final String duration;
  final String title;
  final String? imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 120,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (imageUrl != null && imageUrl!.isNotEmpty)
                  Image.network(
                    imageUrl!,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => Image.asset(
                      'assets/images/hero/bg_hieu.webp',
                      fit: BoxFit.cover,
                      alignment: const Alignment(0.0, -0.16),
                      excludeFromSemantics: true,
                    ),
                  )
                else
                  Image.asset(
                    'assets/images/hero/bg_hieu.webp',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.0, -0.16),
                    excludeFromSemantics: true,
                  ),
                Positioned(
                  left: 12,
                  top: 11,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: WrTokens.bgCard.withValues(alpha: 0.93),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      wrKeepCompounds(
                        tr(
                          'TẬP $episodeNumber · $duration',
                          'EPISODE $episodeNumber · $duration',
                        ).toUpperCase(),
                      ),
                      style: TextStyle(
                        color: WrTokens.textTitle,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 11,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: WrTokens.ctaBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: WrTokens.ctaFg,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
            child: Text(
              wrKeepCompounds(title),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({super.key, required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(text),
            style: TextStyle(
              fontSize: 15.5,
              color: WrTokens.textPrimary,
              height: 1.6,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onAction, child: Text(wrKeepCompounds(action!))),
          ],
        ],
      ),
    );
  }
}

/// Tông màu của một tài liệu, chọn theo danh mục.
typedef LearningTone = ({
  Color tile,
  Color markBg,
  Color markIcon,
  Color onTile,
  Color chipBg,
  Color chipFg,
});

LearningTone learningTone(String? category) {
  final key = (category ?? '').trim().toLowerCase();
  final index = key.isEmpty ? 0 : key.codeUnits.fold(0, (a, c) => a + c) % 3;
  final onDark = WrTokens.isDark ? WrTokens.bgApp : WrTokens.onDark;
  return switch (index) {
    0 => (
      tile: WrTokens.accentNavy,
      markBg: WrTokens.ctaBg,
      markIcon: WrTokens.ctaFg,
      onTile: onDark,
      chipBg: WrTokens.accentNavySoft,
      chipFg: WrTokens.accentNavy,
    ),
    1 => (
      tile: WrTokens.accentAqua,
      markBg: WrTokens.bgCard,
      markIcon: WrTokens.textTitle,
      onTile: WrTokens.ctaFg,
      chipBg: WrTokens.accentAquaSoft,
      chipFg: WrTokens.accentAquaText,
    ),
    _ => (
      tile: WrTokens.ctaBg,
      markBg: WrTokens.accentNavy,
      markIcon: onDark,
      onTile: WrTokens.ctaFg,
      chipBg: WrTokens.accentCoralSoft,
      chipFg: WrTokens.accentCoral,
    ),
  };
}

/// Dấu tròn coral thay cho ảnh bìa: nút phát cho video, mũi tên ra ngoài cho
/// tài liệu khác.
class LearningPlayMark extends StatelessWidget {
  const LearningPlayMark({super.key, required this.resource, this.size = 44});

  final LearningResource resource;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: WrTokens.ctaBg,
        shape: BoxShape.circle,
      ),
      child: Icon(
        resource.isVideo ? Icons.play_arrow_rounded : Icons.open_in_new,
        size: resource.isVideo ? size * 0.6 : size * 0.45,
        color: WrTokens.ctaFg,
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: WrTokens.accentAquaSoft,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        wrKeepCompounds(label),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: WrTokens.accentAquaText,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class WrLearningVideoScreen extends ConsumerWidget {
  const WrLearningVideoScreen({super.key, required this.resourceId});

  final String resourceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(wrLearningResourceProvider(resourceId));
    final resource = async.valueOrNull;

    if (resource == null || resource.youtubeId == null) {
      return WrDetailScaffold(
        art: WrHeroArt.act,
        eyebrow: kLearningLibraryLabel.toUpperCase(),
        title: async.isLoading
            ? ''
            : tr('Không tìm thấy video', 'Video not found'),
        children: [
          if (async.isLoading)
            const Center(child: CircularProgressIndicator())
          else
            Text(
              wrKeepCompounds(
                tr(
                  'Video này có thể đã được gỡ khỏi thư viện.',
                  'This video may have been removed from the library.',
                ),
              ),
              style: TextStyle(
                fontSize: 15.5,
                color: WrTokens.textSecondary,
                height: 1.6,
              ),
            ),
        ],
      );
    }

    return WrDetailScaffold(
      art: WrHeroArt.act,
      eyebrow: [
        kLearningLibraryLabel.toUpperCase(),
        ?resource.durationLabel?.toUpperCase(),
      ].join(' · '),
      title: resource.title,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(WrCard.kRadius),
          child: _YoutubeView(videoId: resource.youtubeId!),
        ),
        if (resource.category != null) ...[
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: _CategoryPill(resource.category!),
          ),
        ],
        if (resource.description != null) ...[
          const SizedBox(height: 14),
          Text(
            wrKeepCompounds(resource.description!),
            style: TextStyle(
              fontSize: 15.5,
              color: WrTokens.textPrimary,
              height: 1.75,
            ),
          ),
        ],
      ],
    );
  }
}

/// Trình phát YouTube nhúng (iFrame API qua WebView). Chưa tự phát: người dùng
/// bấm nút phát của YouTube, tránh bật tiếng đột ngột khi vừa mở màn.
class _YoutubeView extends StatefulWidget {
  const _YoutubeView({required this.videoId});

  final String videoId;

  @override
  State<_YoutubeView> createState() => _YoutubeViewState();
}

class _YoutubeViewState extends State<_YoutubeView> {
  late final YoutubePlayerController _controller =
      YoutubePlayerController.fromVideoId(
        videoId: widget.videoId,
        autoPlay: false,
        params: YoutubePlayerParams(
          showFullscreenButton: true,
          strictRelatedVideos: true,
          interfaceLanguage: wrEnglish ? 'en' : 'vi',
          captionLanguage: wrEnglish ? 'en' : 'vi',
        ),
      );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayer(
      key: const Key('wr_learning_player'),
      controller: _controller,
      aspectRatio: 16 / 9,
      keepAlive: true,
    );
  }
}

// ---------------------------------------------------------------------------
// Khối Thư viện học tập ở tab Phát triển
//
// Người dùng 10/10, hai vòng:
//   1. thẻ trắng một dòng "cơ bản quá, không có ấn tượng gì";
//   2. thẻ lớn dọc (ảnh bìa nửa thẻ + mô tả + nút to) "đẹp mắt hơn nhưng to và
//      chiếm chỗ quá".
//   3. bỏ luôn ảnh bìa: "mất công canh ảnh khi upload lên cho phù hợp".
// Bản này: MỘT thẻ nền kem cao cỡ một dòng chủ đề — dấu phát coral, nhãn,
// tiêu đề. Các tập khác nằm sau "Xem tất cả".
//
// Bấm thẻ là PHÁT LUÔN tập mới nhất. Kem chứ không navy: thẻ Trà Chiều navy
// nằm ngay trên, hai khối navy chồng nhau thì nặng.
// ---------------------------------------------------------------------------

class WrLearningLibrarySection extends StatelessWidget {
  const WrLearningLibrarySection({super.key, required this.items});

  /// Mới nhất trước — đúng thứ tự `fetchActive` trả về. Không được rỗng.
  final List<LearningResource> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(wrKeepCompounds(kLearningLibraryLabel), style: WrLinkRow.labelStyle),
            ),
            InkWell(
              key: const Key('wr_learning_see_all'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => context.push('/wr/learning-library'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      wrKeepCompounds(items.length > 1
                          ? tr(
                              'Xem tất cả (${items.length})',
                              'See all (${items.length})',
                            )
                          : tr('Xem tất cả', 'See all')),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.accentNavy,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: WrTokens.accentNavy,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _FeaturedCard(resource: items.first),
      ],
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.resource});

  final LearningResource resource;

  @override
  Widget build(BuildContext context) {
    final isNew =
        resource.createdAt != null &&
        DateTime.now().difference(resource.createdAt!).inDays <= 30;
    final meta = [
      resource.kindLabel.toUpperCase(),
      ?resource.durationLabel?.toUpperCase(),
    ].join(' · ');

    return Material(
      key: const Key('wr_growth_learning_library'),
      color: WrTokens.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WrCard.kRadius),
        side: BorderSide(color: WrTokens.borderControl),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openLearningResource(context, resource),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              LearningPlayMark(resource: resource, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isNew) ...[
                          _Chip(
                            label: tr('MỚI', 'NEW'),
                            background: WrTokens.ctaBg,
                            foreground: WrTokens.ctaFg,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            wrKeepCompounds(meta),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: WrTokens.accentAquaText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      wrKeepCompounds(resource.title),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textTitle,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_ios,
                size: 13,
                color: WrTokens.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        wrKeepCompounds(label),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: foreground,
        ),
      ),
    );
  }
}
