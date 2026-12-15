import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_app_background.dart';
import 'wr_list_card.dart';

class WrCardMinimal extends StatelessWidget {
  const WrCardMinimal({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isPaper = WrBackgroundScope.of(context) && !WrTokens.isDark;
    return Container(
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        image: isPaper
            ? const DecorationImage(
                image: AssetImage('assets/images/paper_card.webp'),
                repeat: ImageRepeat.repeat,
                scale: 2.0,
                alignment: Alignment.topLeft,
              )
            : null,
        borderRadius: BorderRadius.circular(kWrCardRadius),
        border: Border.all(color: WrTokens.borderControl),
        boxShadow: WrTokens.shadowCard,
      ),
      padding: padding ?? const EdgeInsets.all(18),
      child: child,
    );
  }
}

/// Thẻ nền đậm dùng cho câu trích / "Hệ thống nhận ra" ở các màn chưa chuyển
/// sang bố cục mới; giữ nền tối tương phản với chữ `onDark` ở cả hai chế độ.
class WrCardNavy extends StatelessWidget {
  const WrCardNavy({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: WrTokens.isDark ? WrTokens.bgCard : WrTokens.textTitle,
        borderRadius: BorderRadius.circular(kWrCardRadius),
        border: WrTokens.isDark
            ? Border.all(color: WrTokens.borderControl)
            : null,
        boxShadow: WrTokens.shadowCard,
      ),
      padding: padding ?? const EdgeInsets.all(18),
      child: child,
    );
  }
}

class WrCardDark extends StatelessWidget {
  const WrCardDark({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final bg = WrTokens.isDark ? WrTokens.bgCard : WrTokens.textTitle;
    return ClipRRect(
      borderRadius: BorderRadius.circular(kWrCardRadius),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(kWrCardRadius),
          border: WrTokens.isDark
              ? Border.all(color: WrTokens.borderControl)
              : null,
          boxShadow: WrTokens.shadowCard,
        ),
        padding: padding ?? const EdgeInsets.all(18),
        child: Stack(
          children: [
            Positioned(
              top: -30,
              right: -30,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: WrTokens.onDark.withValues(alpha: 0.05),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Thẻ chuẩn (`.card` trong `design-tokens.md` §5):
/// nền `bgCard`, viền 1 `borderControl`, bo 18, bóng `shadowCard`, đệm trong 18.
class WrCard extends StatelessWidget {
  const WrCard({
    super.key,
    required this.child,
    this.padding = kPadding,
    this.dashed = false,
    this.color,
    this.onTap,
  });

  /// `.card { border-radius: 18px }`
  static const kRadius = kWrCardRadius;

  /// `.card { padding: 18px }` (`design-tokens.md` §5)
  static const kPadding = EdgeInsets.all(18);

  /// `.card + .card { margin-top: 12px }`
  static const kGap = 12.0;

  /// `.section-gap { margin: 0 22px 14px }`
  static const kSectionPadding = EdgeInsets.fromLTRB(22, 0, 22, 14);

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Viền nét đứt: thẻ "Tự thêm", thẻ hết lượt, thẻ "Điều khác".
  final bool dashed;

  /// Màu nền tuỳ chọn; mặc định `WrTokens.bgCard`.
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? WrTokens.bgCard;
    final isPaper = WrBackgroundScope.of(context) && !WrTokens.isDark;
    final isCardSurface =
        color == null || color == WrTokens.bgCard || color == Colors.white;
    final hasPaperTexture = isPaper && isCardSurface;
    const radius = BorderRadius.all(Radius.circular(kRadius));
    Widget body = Padding(padding: padding, child: child);
    if (onTap != null) {
      body = Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: radius, onTap: onTap, child: body),
      );
    }
    if (dashed) {
      return CustomPaint(
        foregroundPainter: WrDashedRRectPainter(
          color: WrTokens.borderControl,
          radius: kRadius,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: effectiveColor,
              image: hasPaperTexture
                  ? const DecorationImage(
                      image: AssetImage('assets/images/paper_card.webp'),
                      repeat: ImageRepeat.repeat,
                      scale: 2.0,
                      alignment: Alignment.topLeft,
                    )
                  : null,
            ),
            child: body,
          ),
        ),
      );
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: effectiveColor,
        image: hasPaperTexture
            ? const DecorationImage(
                image: AssetImage('assets/images/paper_card.webp'),
                repeat: ImageRepeat.repeat,
                scale: 2.0,
                alignment: Alignment.topLeft,
              )
            : null,
        borderRadius: radius,
        border: Border.all(color: WrTokens.borderControl),
        boxShadow: WrTokens.shadowCard,
      ),
      child: body,
    );
  }
}

/// Thẻ lựa chọn: viền nhấn khi chọn, nền `accentCoralSoft` khi chọn.
class WrMentorCard extends StatelessWidget {
  const WrMentorCard({
    super.key,
    required this.child,
    this.selected = false,
    this.onTap,
  });

  final Widget child;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isPaper = WrBackgroundScope.of(context) && !WrTokens.isDark;
    const radius = BorderRadius.all(Radius.circular(kWrCardRadius));
    return Semantics(
      selected: selected,
      button: onTap != null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: selected ? WrTokens.accentCoralSoft : WrTokens.bgCard,
          image: isPaper && !selected
              ? const DecorationImage(
                  image: AssetImage('assets/images/paper_card.webp'),
                  repeat: ImageRepeat.repeat,
                  scale: 2.0,
                  alignment: Alignment.topLeft,
                )
              : null,
          borderRadius: radius,
          border: Border.all(
            color: selected
                ? WrTokens.accentCoralMotif
                : WrTokens.borderControl,
            width: 1.5,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(14), child: child),
          ),
        ),
      ),
    );
  }
}

/// Viền nét đứt bo góc (`border-style: dashed` của mockup).
class WrDashedRRectPainter extends CustomPainter {
  const WrDashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const _dash = 4.0;
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.5),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
        d += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(WrDashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}
