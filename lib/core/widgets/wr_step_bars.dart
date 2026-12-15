import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';

/// Vạch tiến độ nhiều bước (mặc định 4 vạch ngang, ảnh 01, 06, 17).
///
/// Truyền [completedSteps] (danh sách bool theo từng bước, vd `[true, false, true, false]`)
/// hoặc [completedCount] (tô từ trái sang phải). Số đo theo `design-tokens.md` §5:
/// cao 4, bo 6, vạch chưa xong nền `bgSubtle`, vạch đã xong màu [activeColor]
/// (mặc định `accentAquaText`, có thể truyền `ctaBg`).
class WrStepBars extends StatelessWidget {
  const WrStepBars({
    super.key,
    this.completedCount = 0,
    this.totalSteps = 4,
    this.completedSteps,
    this.activeColor,
    this.inactiveColor,
    this.height = 4,
    this.gap = 5,
  });

  final int completedCount;
  final int totalSteps;
  final List<bool>? completedSteps;
  final Color? activeColor;
  final Color? inactiveColor;
  final double height;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final steps = completedSteps ??
        List<bool>.generate(totalSteps, (i) => i < completedCount);
    final onColor = activeColor ?? WrTokens.accentAquaText;
    final offColor = inactiveColor ?? WrTokens.bgSubtle;

    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: steps[i] ? onColor : offColor,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
