import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/wr_tokens.dart';
import 'wr_card.dart';
import 'wr_paragraph.dart';

class WrPremiumLock extends StatelessWidget {
  const WrPremiumLock({
    super.key,
    required this.description,
    required this.ctaLabel,
    this.title,
    this.paywallTrigger,
    this.onPressed,
  });

  final String? title;
  final String description;
  final String ctaLabel;
  final String? paywallTrigger;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return WrCardMinimal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline, size: 15, color: WrTokens.amber),
              const SizedBox(width: 6),
              Text(
                'Premium',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: WrTokens.amber,
                ),
              ),
            ],
          ),
          if (title != null) ...[
            const SizedBox(height: 10),
            WrParagraph(
              title!,
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.4,
              ),
              textAlign: TextAlign.start,
            ),
          ],
          const SizedBox(height: 8),
          WrParagraph(
            description,
            style: TextStyle(
              fontSize: 15,
              height: 1.55,
              color: WrTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  onPressed ??
                  () => context.push(
                    paywallTrigger == null
                        ? '/wr/paywall'
                        : '/wr/paywall?trigger=$paywallTrigger',
                  ),
              style: ElevatedButton.styleFrom(
                backgroundColor: WrTokens.ctaBg,
                foregroundColor: WrTokens.ctaFg,
                minimumSize: const Size(double.infinity, 46),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: WrTokens.accentCoralMotif),
                ),
                elevation: 0,
              ),
              child: Text(
                wrKeepCompounds(ctaLabel),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nhãn "Premium" nhỏ trên thẻ bị khoá (`.badge.pro` của bản mẫu).
class WrPremiumBadge extends StatelessWidget {
  const WrPremiumBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: WrTokens.accentCoralSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Premium',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: WrTokens.accentNavy,
        ),
      ),
    );
  }
}
