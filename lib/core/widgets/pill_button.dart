import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

enum WrPillVariant { navy, coral, teal }

class WrPillButton extends StatelessWidget {
  const WrPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = WrPillVariant.navy,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final WrPillVariant variant;
  final bool isLoading;

  Color get _bgColor => switch (variant) {
    WrPillVariant.navy => WrTokens.accentNavy,
    WrPillVariant.coral => WrTokens.ctaBg,
    WrPillVariant.teal => WrTokens.accentAquaText,
  };

  Color get _fgColor => switch (variant) {
    WrPillVariant.coral => WrTokens.ctaFg,
    WrPillVariant.navy || WrPillVariant.teal =>
      WrTokens.isDark ? WrTokens.bgApp : WrTokens.onDark,
  };

  @override
  Widget build(BuildContext context) {
    final side = variant == WrPillVariant.coral
        ? BorderSide(color: WrTokens.accentCoralMotif)
        : BorderSide.none;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _bgColor,
          foregroundColor: _fgColor,
          minimumSize: const Size(double.infinity, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: side,
          ),
          elevation: 0,
        ),
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: _fgColor,
                  strokeWidth: 2,
                ),
              )
            : Text(
                wrKeepCompounds(label),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}
