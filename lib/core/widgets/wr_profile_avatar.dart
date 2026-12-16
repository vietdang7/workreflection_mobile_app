import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/profile/profile_providers.dart';
import '../../features/wr/wr_providers.dart' show wrEntitlementProvider;
import '../l10n/wr_tr.dart';
import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Chữ cái đầu của tên, tối đa hai ký tự. Rỗng thì trả 'WR'.
String profileInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'))
    ..removeWhere((p) => p.isEmpty);
  if (parts.isEmpty) return 'WR';
  if (parts.length == 1) return parts.first.characters.first.toUpperCase();
  return (parts.first.characters.first + parts.last.characters.first)
      .toUpperCase();
}

class WrProfileAvatar extends ConsumerWidget {
  const WrProfileAvatar({super.key, this.displayName, this.size = 42});

  final String? displayName;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = displayName ?? ref.watch(greetingNameProvider) ?? '';
    final premium =
        ref.watch(wrEntitlementProvider).valueOrNull?.isPremium ?? false;
    final avatarUrl =
        ref.watch(ccProfileProvider).valueOrNull?['avatar_url'] as String?;
    final hasPhoto = avatarUrl != null && avatarUrl.trim().isNotEmpty;

    final fg = WrTokens.isDark ? WrTokens.bgApp : WrTokens.onDark;
    final fallback = Text(
      wrKeepCompounds(premium ? '★' : profileInitials(name)),
      key: premium ? const Key('wr_avatar_premium') : null,
      style: TextStyle(
        fontSize: size * 0.36,
        fontWeight: FontWeight.w700,
        color: fg,
      ),
    );

    return Semantics(
      label: tr('Tôi', 'Me'),
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/profile'),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: WrTokens.accentNavy,
            gradient: premium
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [WrTokens.accentNavy, WrTokens.accentAqua],
                  )
                : null,
            shape: BoxShape.circle,
          ),
          clipBehavior: hasPhoto ? Clip.antiAlias : Clip.none,
          child: hasPhoto
              ? Image.network(
                  avatarUrl.trim(),
                  key: const Key('wr_avatar_photo'),
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(child: fallback),
                )
              : fallback,
        ),
      ),
    );
  }
}
