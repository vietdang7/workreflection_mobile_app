import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Một dòng dẫn sang màn khác.
class WrLinkRow extends StatelessWidget {
  const WrLinkRow({
    super.key,
    required this.label,
    required this.onTap,
    this.hint,
  });

  final String label;
  final String? hint;
  final VoidCallback onTap;

  static TextStyle get labelStyle => TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: WrTokens.textTitle,
    height: 1.4,
  );

  static TextStyle get _hintStyle => TextStyle(
    fontSize: 14,
    color: WrTokens.textSecondary,
  );

  static const double _gap = 12;
  static const double _trailing = 8 + 13;

  @override
  Widget build(BuildContext context) {
    final hintText = hint;
    final resolvedLabelStyle = labelStyle;
    final resolvedHintStyle = _hintStyle;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final chevron = Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.arrow_forward_ios,
                size: 13,
                color: WrTokens.textMuted,
              ),
            );

            if (hintText == null) {
              return Row(
                children: [
                  Expanded(child: _label(resolvedLabelStyle)),
                  const SizedBox(width: 8),
                  chevron,
                ],
              );
            }

            final scaler = MediaQuery.textScalerOf(context);
            final direction = Directionality.of(context);

            double widthOf(String text, TextStyle style) {
              final painter = TextPainter(
                text: TextSpan(text: text, style: style),
                textDirection: direction,
                textScaler: scaler,
                maxLines: 1,
              )..layout();
              return painter.width;
            }

            final needed =
                widthOf(label, resolvedLabelStyle) +
                _gap +
                widthOf(hintText, resolvedHintStyle) +
                _trailing;

            if (needed <= constraints.maxWidth) {
              return Row(
                children: [
                  Expanded(child: _label(resolvedLabelStyle)),
                  const SizedBox(width: _gap),
                  Text(wrKeepCompounds(hintText), style: resolvedHintStyle),
                  const SizedBox(width: 8),
                  chevron,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(resolvedLabelStyle),
                      const SizedBox(height: 4),
                      Text(wrKeepCompounds(hintText), style: resolvedHintStyle),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                chevron,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _label(TextStyle style) =>
      WrParagraph(label, style: style, textAlign: TextAlign.start);
}
