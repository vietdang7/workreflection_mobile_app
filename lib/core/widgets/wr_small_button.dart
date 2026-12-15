import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Kiểu của [WrSmallButton] — `.btn-primary` / `.btn-secondary` / `.btn-dark`.
enum WrSmallButtonKind { primary, ghost, dark }

/// Nút nhỏ/phụ chuẩn (`design-tokens.md` §5): bo 14, cao tối thiểu 44, chữ đậm 600.
class WrSmallButton extends StatelessWidget {
  const WrSmallButton({
    super.key,
    required this.label,
    required this.onTap,
    this.kind = WrSmallButtonKind.primary,
    this.arrow = false,
  });

  final String label;
  final VoidCallback? onTap;
  final WrSmallButtonKind kind;
  final bool arrow;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: 16, vertical: 11);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    const labelStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
    final Widget text = arrow
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(wrKeepCompounds(label), style: labelStyle),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_forward, size: 15),
            ],
          )
        : Text(wrKeepCompounds(label), style: labelStyle);

    return switch (kind) {
      WrSmallButtonKind.ghost => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: WrTokens.textPrimary,
          backgroundColor: WrTokens.bgSubtle,
          padding: padding,
          minimumSize: const Size(0, 44),
          side: BorderSide(color: WrTokens.borderControl),
          shape: shape,
          elevation: 0,
        ),
        child: text,
      ),
      WrSmallButtonKind.dark => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: WrTokens.accentNavy,
          foregroundColor: WrTokens.isDark ? WrTokens.bgApp : WrTokens.onDark,
          elevation: 0,
          padding: padding,
          minimumSize: const Size(0, 44),
          shape: shape,
        ),
        child: text,
      ),
      WrSmallButtonKind.primary => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: WrTokens.ctaBg,
          foregroundColor: WrTokens.ctaFg,
          elevation: 0,
          padding: padding,
          minimumSize: const Size(0, 44),
          side: BorderSide(color: WrTokens.accentCoralMotif),
          shape: shape,
        ),
        child: text,
      ),
    };
  }
}
