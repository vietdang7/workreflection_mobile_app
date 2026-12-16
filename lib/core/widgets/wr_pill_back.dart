import 'package:flutter/material.dart';

import '../l10n/wr_tr.dart';
import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Nút quay lại dạng viên thuốc (`.back` trong `design-tokens.md` §5):
/// nền `bgCard`, viền 1 `borderControl`, cao 42, mũi tên + tên màn cha cỡ 17 đậm 600.
class WrPillBack extends StatelessWidget {
  const WrPillBack({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shadowColor = WrTokens.isDark
        ? WrTokens.bgNav.withValues(alpha: 0.65)
        : WrTokens.textTitle.withValues(alpha: 0.26);

    return Semantics(
      button: true,
      label: tr('Quay lại $label', 'Back to $label'),
      child: Material(
        color: WrTokens.bgCard,
        shape: StadiumBorder(side: BorderSide(color: WrTokens.borderControl)),
        elevation: 0,
        child: Container(
          constraints: const BoxConstraints(minHeight: 42),
          decoration: ShapeDecoration(
            color: WrTokens.bgCard,
            shape: StadiumBorder(
              side: BorderSide(color: WrTokens.borderControl),
            ),
            shadows: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 14,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 16, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.chevron_left_rounded,
                    size: 22,
                    color: WrTokens.accentNavy,
                  ),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      wrKeepCompounds(label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.accentNavy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
