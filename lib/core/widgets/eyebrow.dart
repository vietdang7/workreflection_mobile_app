import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

class WrEyebrow extends StatelessWidget {
  const WrEyebrow(this.text, {super.key, this.color, this.center = false});

  final String text;
  final Color? color;

  /// Canh giữa — dùng cho khối mở đầu canh giữa của màn Hiểu mình.
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Text(
      wrKeepCompounds(text.toUpperCase()),
      textAlign: center ? TextAlign.center : null,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: color ?? WrTokens.textSecondary,
      ),
    );
  }
}
