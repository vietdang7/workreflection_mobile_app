import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Ô lưới hai cột (hoặc bản rộng cả hàng khi [wide] = true) của bản mẫu v568.
///
/// Số đo theo `design-tokens.md` §5: nền `bgCard`, viền 1 `borderControl`, bo 18,
/// đệm 16, cao tối thiểu 140 (bản 2 cột); biểu tượng trong ô vuông bo 14 cỡ 42×42,
/// huy hiệu số góc trên phải (thường hoặc nhấn coral).
class WrTile extends StatelessWidget {
  const WrTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.badgeCount,
    this.badgeLabel,
    this.badgeAlert = false,
    this.wide = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onTap;

  /// Số đếm hiển thị ở huy hiệu góc trên phải. Bỏ qua nếu [badgeLabel] được truyền.
  final int? badgeCount;

  /// Nhãn chữ tuỳ chỉnh cho huy hiệu góc trên phải.
  final String? badgeLabel;

  /// Huy hiệu nhấn màu coral (`ctaBg` / `ctaFg`), dùng khi có mục chờ xác nhận.
  final bool badgeAlert;

  /// Bản rộng cả hàng (icon bên trái, tiêu đề + mô tả ở giữa, huy hiệu bên phải).
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final badgeText = badgeLabel ?? badgeCount?.toString();
    final radius = BorderRadius.circular(18);

    final iconBox = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: WrTokens.accentNavySoft,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 22, color: WrTokens.accentNavy),
    );

    final badge = badgeText == null
        ? null
        : Container(
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: badgeAlert ? WrTokens.ctaBg : WrTokens.bgSubtle,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: badgeAlert ? WrTokens.ctaFg : WrTokens.textTitle,
                height: 1.1,
              ),
            ),
          );

    final titleWidget = Text(
      wrKeepCompounds(title),
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: WrTokens.textTitle,
        height: 1.3,
      ),
    );

    final descWidget = Text(
      wrKeepCompounds(description),
      style: TextStyle(
        fontSize: 13,
        color: WrTokens.textSecondary,
        height: 1.4,
      ),
    );

    final Widget content;
    if (wide) {
      content = Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            iconBox,
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: badge != null ? 10 : 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    titleWidget,
                    const SizedBox(height: 2),
                    descWidget,
                  ],
                ),
              ),
            ),
            if (badge != null) badge,
          ],
        ),
      );
    } else {
      content = ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 140),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  iconBox,
                  const SizedBox(height: 12),
                  titleWidget,
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: descWidget,
                  ),
                ],
              ),
            ),
            if (badge != null) Positioned(top: 14, right: 14, child: badge),
          ],
        ),
      );
    }

    return Semantics(
      button: onTap != null,
      child: Container(
        decoration: BoxDecoration(
          color: WrTokens.bgCard,
          borderRadius: radius,
          border: Border.all(color: WrTokens.borderControl),
          boxShadow: WrTokens.shadowCard,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(borderRadius: radius, onTap: onTap, child: content),
        ),
      ),
    );
  }
}

/// Lưới 2 cột cho [WrTile] với khoảng cách 12px; ô đánh dấu [WrTile.wide]
/// tự chiếm trọn bề ngang hàng riêng.
class WrTileGrid extends StatelessWidget {
  const WrTileGrid({super.key, required this.tiles, this.gap = 12});

  final List<WrTile> tiles;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var i = 0;
    while (i < tiles.length) {
      final current = tiles[i];
      if (current.wide) {
        rows.add(current);
        i += 1;
      } else {
        final next = (i + 1 < tiles.length && !tiles[i + 1].wide)
            ? tiles[i + 1]
            : null;
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: current),
                SizedBox(width: gap),
                Expanded(child: next ?? const SizedBox.shrink()),
              ],
            ),
          ),
        );
        i += next == null ? 1 : 2;
      }
      if (i < tiles.length) {
        rows.add(SizedBox(height: gap));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}
