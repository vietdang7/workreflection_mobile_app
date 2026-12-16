import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Liên kết chữ (`.link` trong `design-tokens.md` §4): 15, đậm 600, màu `accentNavy`.
class WrActionLink extends StatelessWidget {
  const WrActionLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              wrKeepCompounds(label),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: WrTokens.accentNavy,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.arrow_forward, size: 15, color: WrTokens.accentNavy),
        ],
      ),
    );
  }
}
