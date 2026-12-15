import 'package:flutter/material.dart';

import '../theme/wr_palette.dart';
import '../theme/wr_tokens.dart';
import 'wr_app_background.dart';
import 'wr_paragraph.dart';

/// Ảnh hero của bốn tab và màn đăng nhập (`assets/images/hero/`).
enum WrHeroArt {
  home('homnay'),
  understand('hieu'),
  act('phat'),
  grow('hanh');

  const WrHeroArt(this._file);

  final String _file;

  /// Ảnh đầu màn đăng nhập / tạo tài khoản.
  static const authAsset = 'assets/images/hero/auth.webp';

  String get asset => 'assets/images/hero/hero_$_file.webp';

  /// Bản cho dải đầu các màn con.
  String get bgAsset => 'assets/images/hero/bg_$_file.webp';

  String get bandMood => switch (this) {
    WrHeroArt.understand => 'tired',
    WrHeroArt.act => 'ok',
    WrHeroArt.grow || WrHeroArt.home => 'happy',
  };
}

/// Neo ảnh đầu trang phía trên (`object-position: center top`).
const kWrHeroPhotoAlignment = Alignment(0, -1);

const kWrOnboardingPhotoAlignment = Alignment(-0.64, 0.16);

/// Lớp phủ mờ dần theo chế độ sáng/tối (`heroOverlay`).
LinearGradient get kWrHeroScrim => WrTokens.heroOverlay;

/// Lớp phủ mờ dần cho đầu trang màn con (`heroOverlayC`).
LinearGradient get kWrHeroScrimCompact => WrTokens.heroOverlayC;

LinearGradient get kWrOnboardingFade => LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [
    WrTokens.bgApp.withValues(alpha: 0.34),
    WrTokens.bgApp.withValues(alpha: 0.10),
    WrTokens.bgApp.withValues(alpha: 0.62),
    WrTokens.bgApp,
  ],
  stops: const [0, 0.34, 0.80, 1],
);

/// Ảnh hero kèm lớp phủ theo chế độ sáng/tối.
class WrHeroBackdrop extends StatelessWidget {
  const WrHeroBackdrop({
    super.key,
    required this.asset,
    this.alignment = kWrHeroPhotoAlignment,
    this.overlay,
    this.landscapeTint = false,
    this.compact = false,
  });

  final String asset;
  final Alignment alignment;
  final Gradient? overlay;
  final bool landscapeTint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final effectiveOverlay =
        overlay ?? (compact ? WrTokens.heroOverlayC : WrTokens.heroOverlay);

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: alignment,
            width: double.infinity,
            height: double.infinity,
            excludeFromSemantics: true,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.expand(),
          ),
          DecoratedBox(decoration: BoxDecoration(gradient: effectiveOverlay)),
          if (landscapeTint) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.52, -0.34),
                  radius: 0.75,
                  colors: [
                    WrTokens.accentCoralMotif.withValues(alpha: 0.12),
                    WrTokens.accentCoralMotif.withValues(alpha: 0.03),
                    WrTokens.accentCoralMotif.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.52, 1],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.64, 0.44),
                  radius: 0.78,
                  colors: [
                    WrTokens.accentAqua.withValues(alpha: 0.10),
                    WrTokens.accentAqua.withValues(alpha: 0.03),
                    WrTokens.accentAqua.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.54, 1],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Đầu màn của bốn tab và màn con (`224 + safeArea` cho tab, `184 + safeArea` cho màn con).
class WrHeroHeader extends StatelessWidget {
  const WrHeroHeader({
    super.key,
    required this.asset,
    required this.title,
    this.eyebrow,
    this.overline,
    this.subtitle,
    this.trailing,
    this.landscape = true,
    this.compact = false,
    this.height = kHeight,
  });

  factory WrHeroHeader.home({
    Key? key,
    required String title,
    String? overline,
    String? subtitle,
    Widget? trailing,
  }) => WrHeroHeader(
    key: key,
    asset: WrHeroArt.home.asset,
    title: title,
    overline: overline,
    subtitle: subtitle,
    trailing: trailing,
    landscape: false,
    height: kHeight,
  );

  factory WrHeroHeader.inner({
    Key? key,
    required WrHeroArt art,
    required String eyebrow,
    required String title,
    String? subtitle,
    Widget? trailing,
    double height = kHeight,
  }) => WrHeroHeader(
    key: key,
    asset: art.asset,
    eyebrow: eyebrow,
    title: title,
    subtitle: subtitle,
    trailing: trailing,
    height: height,
  );

  factory WrHeroHeader.compact({
    Key? key,
    required WrHeroArt art,
    required String title,
    String? eyebrow,
    String? subtitle,
    Widget? trailing,
    double height = kCompactHeight,
  }) => WrHeroHeader(
    key: key,
    asset: art.asset,
    eyebrow: eyebrow,
    title: title,
    subtitle: subtitle,
    trailing: trailing,
    compact: true,
    height: height,
  );

  /// Chiều cao đầu trang tab (chưa tính safe area): 224 (`design-tokens.md` §5).
  static const kHeight = 224.0;

  /// Chiều cao đầu trang màn con (chưa tính safe area): 184 (`design-tokens.md` §5).
  static const kCompactHeight = 184.0;

  static const kContentGap = 16.0;

  final String asset;
  final String title;
  final String? eyebrow;
  final String? overline;
  final String? subtitle;
  final Widget? trailing;
  final bool landscape;
  final bool compact;
  final double height;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final subtitleStyle = TextStyle(
      fontSize: 15,
      color: WrTokens.textSecondary,
      height: 1.55,
    );

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (eyebrow != null) ...[
          Text(
            wrKeepCompounds(eyebrow!.toUpperCase()),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 6),
        ],
        if (overline != null) ...[
          Text(
            wrKeepCompounds(overline!),
            style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
          ),
          const SizedBox(height: 3),
        ],
        Text(
          wrKeepCompounds(title),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.3,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          if (subtitle!.contains('\n'))
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in subtitle!.split('\n'))
                    Text(
                      line,
                      maxLines: 1,
                      softWrap: false,
                      style: subtitleStyle,
                    ),
                ],
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(wrKeepWords(subtitle!), style: subtitleStyle),
            ),
        ],
      ],
    );

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height + top),
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          Positioned.fill(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black, Colors.black, Colors.transparent],
                stops: [0, 0.84, 1],
              ).createShader(rect),
              child: WrHeroBackdrop(
                asset: asset,
                landscapeTint: landscape,
                compact: compact,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, top + 8, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: copy),
                if (trailing != null) ...[const SizedBox(width: 12), trailing!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bảng màu theo cảm xúc (`RF_PAL`): [trời, mặt trời, núi xa, núi gần, chấm].
abstract final class WrMoodPalette {
  static Iterable<String> get moods => kWrMoodBandPalettes.keys;

  static String normalize(String? mood) =>
      kWrMoodBandPalettes.containsKey(mood) ? mood! : 'happy';

  static List<Color> of(String? mood) => kWrMoodBandPalettes[normalize(mood)]!;

  static Color dot(String? mood) => of(mood)[4];
}

/// Dải ảnh ở đầu các màn con.
class WrReflectBand extends StatelessWidget {
  const WrReflectBand({
    super.key,
    required this.mood,
    this.asset,
    this.height = kHeight,
  }) : art = null;

  WrReflectBand.tab(WrHeroArt this.art, {super.key, this.height = kHeight})
    : mood = art.bandMood,
      asset = null;

  static const kHeight = 112.0;

  final String? mood;
  final String? asset;
  final WrHeroArt? art;
  final double height;

  static String assetFor(String? mood) {
    final m = WrMoodPalette.normalize(mood);
    final key = const {'stress', 'foggy', 'ok'}.contains(m) ? 'a' : 'b';
    return 'assets/images/hero/band_$key.webp';
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final total = height + top;
    double at(double f) => (top + height * f) / total;
    final pal = WrMoodPalette.of(mood);
    final sky = pal[0];
    final sun = pal[1];
    return SizedBox(
      key: Key(
        art == null
            ? 'wr_reflect_band_${WrMoodPalette.normalize(mood)}'
            : 'wr_reflect_band_tab_${art!.name}',
      ),
      height: total,
      width: double.infinity,
      child: IgnorePointer(
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [
              Colors.transparent,
              Colors.black,
              Colors.black,
              Colors.transparent,
            ],
            stops: [0, at(0.10), at(0.34), 1],
          ).createShader(rect),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                asset ?? art?.bgAsset ?? assetFor(mood),
                fit: BoxFit.cover,
                alignment: asset == null
                    ? const Alignment(0, -0.16)
                    : kWrOnboardingPhotoAlignment,
                excludeFromSemantics: true,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const SizedBox.expand(),
              ),
              if (asset == null) ...[
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.56, -0.4),
                      radius: 1.1,
                      colors: [sun.withAlpha(0x4A), sun.withAlpha(0)],
                      stops: const [0, 0.62],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        sky.withAlpha(0x30),
                        sky.withAlpha(0x10),
                        WrTokens.bgApp.withValues(alpha: 0.95),
                      ],
                      stops: const [0, 0.52, 1],
                    ),
                  ),
                ),
              ] else
                DecoratedBox(
                  decoration: BoxDecoration(gradient: kWrOnboardingFade),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nền có dải ảnh tab cho các màn con dựng bằng `Scaffold`.
class WrInnerBandBackdrop extends StatelessWidget {
  const WrInnerBandBackdrop({
    super.key,
    required this.art,
    required this.child,
  });

  final WrHeroArt art;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return WrAppBackground(
      child: Stack(
        children: [
          Positioned(top: 0, left: 0, right: 0, child: WrReflectBand.tab(art)),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
