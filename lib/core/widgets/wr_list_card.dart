import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';

/// Bo góc thẻ chuẩn dùng chung toàn app (`design-tokens.md` §5): `18`.
const double kWrCardRadius = 18;

class WrListCard extends StatelessWidget {
  const WrListCard({
    super.key,
    required this.children,
    this.rowPadding = const EdgeInsets.fromLTRB(14, 12, 14, 12),
  });

  final List<Widget> children;

  /// Đệm của mỗi dòng.
  final EdgeInsets rowPadding;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        border: Border.all(color: WrTokens.borderControl),
        borderRadius: BorderRadius.circular(kWrCardRadius),
        boxShadow: WrTokens.shadowCard,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < children.length; i++)
            Container(
              width: double.infinity,
              padding: rowPadding,
              decoration: i == children.length - 1
                  ? null
                  : BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: WrTokens.divider),
                      ),
                    ),
              child: children[i],
            ),
        ],
      ),
    );
  }
}
