import 'package:flutter/material.dart';

import '../l10n/wr_tr.dart';
import '../theme/wr_tokens.dart';

/// Nút tròn góc trên (`.icon-btn` trong `design-tokens.md` §5):
/// 42 × 42, tròn, nền `bgCard`, viền 1 `borderControl`, icon `textPrimary`.
class WrNavCircle extends StatelessWidget {
  const WrNavCircle.back({super.key}) : icon = Icons.chevron_left_rounded;

  const WrNavCircle.close({super.key}) : icon = Icons.close_rounded;

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: WrTokens.bgCard,
        border: Border.all(color: WrTokens.borderControl),
        boxShadow: WrTokens.shadowCard,
      ),
      child: Icon(
        icon,
        size: icon == Icons.close_rounded ? 20 : 22,
        color: WrTokens.textPrimary,
      ),
    );
  }
}

class WrBackCircle extends StatelessWidget {
  const WrBackCircle({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('Quay lại', 'Back'),
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: const WrNavCircle.back(),
      ),
    );
  }
}

/// Nút Đóng dạng vòng tròn ✕ — cùng kiểu với [WrBackCircle].
class WrCloseCircle extends StatelessWidget {
  const WrCloseCircle({super.key, required this.onTap});

  /// Null thì nút mờ đi và không bấm được.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: tr('Đóng', 'Close'),
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Opacity(
          opacity: onTap == null ? 0.4 : 1,
          child: const WrNavCircle.close(),
        ),
      ),
    );
  }
}
