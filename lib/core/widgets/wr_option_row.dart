import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Lựa chọn dạng hàng (`.opt` trong `design-tokens.md` §5, ảnh 06, 13):
/// nền `bgCard` (chọn: `accentAquaSoft`), viền 1 `borderControl` (chọn:
/// `accentAquaText`), bo 14, đệm 13 × 16, chữ 15.
class WrOptionRow extends StatelessWidget {
  const WrOptionRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.selected = false,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final bg = selected ? WrTokens.accentAquaSoft : WrTokens.bgCard;
    final border = selected ? WrTokens.accentAquaText : WrTokens.borderControl;

    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: Border.all(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          wrKeepCompounds(title),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: (selected || subtitle != null)
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: WrTokens.textPrimary,
                            height: 1.45,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            wrKeepCompounds(subtitle!),
                            style: TextStyle(
                              fontSize: 13,
                              color: WrTokens.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 10),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
