import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';

class WrSectionDivider extends StatelessWidget {
  const WrSectionDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Divider(thickness: 1, color: WrTokens.divider);
  }
}
