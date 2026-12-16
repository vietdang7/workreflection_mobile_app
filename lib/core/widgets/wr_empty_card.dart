import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';
import 'wr_motif.dart';
import 'wr_paragraph.dart';

/// Thẻ trạng thái trống chuẩn (ảnh 42, 43): nhãn nhỏ, tiêu đề tuỳ chọn, đoạn
/// chữ giải thích nguồn dữ liệu, hình trang trí góc, và tối đa hai nút hành động.
class WrEmptyCard extends StatelessWidget {
  const WrEmptyCard({
    super.key,
    required this.body,
    this.eyebrow,
    this.title,
    this.motif = WrMotifKind.ring,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.subtle = true,
  });

  final String? eyebrow;
  final String? title;
  final String body;
  final WrMotifKind motif;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(subtle ? 14 : 18);
    return Container(
      decoration: BoxDecoration(
        color: subtle ? WrTokens.bgSubtle : WrTokens.bgCard,
        borderRadius: radius,
        border: Border.all(color: WrTokens.borderControl),
        boxShadow: subtle ? null : WrTokens.shadowCard,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          WrMotif(kind: motif, small: motif == WrMotifKind.arcs),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null) ...[
                  Text(
                    wrKeepCompounds(eyebrow!),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (title != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 56),
                    child: Text(
                      wrKeepCompounds(title!),
                      style: TextStyle(
                        fontFamily: 'Lora',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textTitle,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Padding(
                  padding: const EdgeInsets.only(right: 56),
                  child: WrParagraph(
                    body,
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: 15,
                      color: WrTokens.textSecondary,
                      height: 1.55,
                    ),
                  ),
                ),
                if (primaryLabel != null || secondaryLabel != null) ...[
                  const SizedBox(height: 14),
                  if (primaryLabel != null)
                    FilledButton(
                      onPressed: onPrimary,
                      style: FilledButton.styleFrom(
                        backgroundColor: WrTokens.ctaBg,
                        foregroundColor: WrTokens.ctaFg,
                        minimumSize: const Size(double.infinity, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: WrTokens.accentCoralMotif),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        wrKeepCompounds(primaryLabel!),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (primaryLabel != null && secondaryLabel != null)
                    const SizedBox(height: 10),
                  if (secondaryLabel != null)
                    OutlinedButton(
                      onPressed: onSecondary,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: WrTokens.bgSubtle,
                        foregroundColor: WrTokens.textPrimary,
                        minimumSize: const Size(double.infinity, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        side: BorderSide(color: WrTokens.borderControl),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        wrKeepCompounds(secondaryLabel!),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
