import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Viên thuốc chọn được (`.tag-pill` trong `design-tokens.md` §5, ảnh 04):
/// bo tròn hẳn, nền `bgSubtle` (khi chọn: `accentAquaSoft`), viền 1 `borderControl`
/// (khi chọn: `accentAquaText`), đệm 7 × 13, chữ 13 đậm 500 (khi chọn: 600).
class WrChip extends StatelessWidget {
  const WrChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? WrTokens.accentAquaSoft : WrTokens.bgSubtle;
    final border = selected ? WrTokens.accentAquaText : WrTokens.borderControl;
    final fg = selected ? WrTokens.accentAquaText : WrTokens.textSecondary;

    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: bg,
        shape: StadiumBorder(side: BorderSide(color: border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    wrKeepCompounds(label),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
