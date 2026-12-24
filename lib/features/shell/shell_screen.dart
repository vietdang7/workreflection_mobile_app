import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/wr_tr.dart';
import '../../core/theme/wr_tokens.dart';
import '../../core/widgets/wr_app_background.dart';
import '../../core/widgets/wr_sprout_icon.dart';
import '../../l10n/app_localizations.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

// ---------------------------------------------------------------------------
// Shell — hosts the 4-tab StatefulShellRoute.indexedStack
// Kiến trúc Dữ liệu Hai Lớp v1.6 §9.1: Hôm nay / Hiểu mình / Phát triển /
// Hành trình. "Tôi" không còn là tab — nó là avatar ở góc trên mỗi màn
// (`WrProfileAvatar`), mở /profile dưới dạng màn đẩy toàn màn hình.
// v568: thanh dưới 5 cột (`1fr 1fr auto 1fr 1fr`), nút tròn coral 50×50
// ở giữa mở Người đồng hành, 4 tab có nhãn chữ.
// ---------------------------------------------------------------------------

class ShellScreen extends StatelessWidget {
  const ShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return WrAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: navigationShell,
        bottomNavigationBar: WrTabBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Nút Người đồng hành — đặt ở cột giữa của thanh dưới, nhô lên 13px.
// Chữ và icon trên nền Coral phải là `ctaFg` (#3D1814), không phải trắng.
// ---------------------------------------------------------------------------

class WrAskBubble extends StatelessWidget {
  const WrAskBubble({super.key});

  @override
  Widget build(BuildContext context) {
    final shadowColor = WrTokens.isDark
        ? WrTokens.bgNav.withValues(alpha: 0.72)
        : WrTokens.accentCoral.withValues(alpha: 0.5);

    return Semantics(
      button: true,
      label: tr(
        'Trò chuyện với trợ lý phản chiếu',
        'Chat with the reflection assistant',
      ),
      child: GestureDetector(
        key: const Key('wr_ask_bubble'),
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/wr/ask'),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: WrTokens.ctaBg,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 20,
                spreadRadius: -6,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            Icons.speaker_notes_outlined,
            size: 24,
            color: WrTokens.ctaFg,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab bar — 5 cột (1fr 1fr auto 1fr 1fr), nền `bgNav`, viền trên `divider`,
// bóng `shadowNav`, mỗi mục cao tối thiểu 58px.
// ---------------------------------------------------------------------------

class _TabDef {
  const _TabDef({required this.icon, required this.semanticsLabel});
  final Widget icon;
  final String semanticsLabel;
}

List<_TabDef> _buildTabs(AppLocalizations l10n) => [
  _TabDef(
    icon: const Icon(Icons.home_outlined),
    semanticsLabel: tr('Hôm nay', 'Today'),
  ),
  _TabDef(
    icon: const Icon(Icons.explore_outlined),
    semanticsLabel: tr('Hiểu mình', 'Understand'),
  ),
  _TabDef(icon: const WrSproutIcon(), semanticsLabel: l10n.tabDevelop),
  _TabDef(
    icon: const Icon(Icons.book_outlined),
    semanticsLabel: l10n.tabJourney,
  ),
];

class WrTabBar extends StatelessWidget {
  const WrTabBar({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const double _fabProtrusion = 13;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tabs = _buildTabs(l10n);
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    Widget tabCell(int i) => Expanded(
      child: WrTabItem(
        icon: tabs[i].icon,
        semanticsLabel: tabs[i].semanticsLabel,
        isActive: i == currentIndex,
        onTap: () => onTap(i),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: _fabProtrusion),
          child: Container(
            decoration: BoxDecoration(
              color: WrTokens.bgNav,
              border: Border(top: BorderSide(color: WrTokens.divider)),
              boxShadow: WrTokens.shadowNav,
            ),
            padding: EdgeInsets.fromLTRB(4, 8, 4, 8 + bottomPadding),
            child: Row(
              children: [
                tabCell(0),
                tabCell(1),
                const SizedBox(width: 58),
                tabCell(2),
                tabCell(3),
              ],
            ),
          ),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Center(child: WrAskBubble()),
        ),
      ],
    );
  }
}

/// Một mục trên thanh dưới: icon 23px + nhãn 11.5px (`WrTokens.accentCoral` khi
/// chọn, `WrTokens.textMuted` khi chưa chọn).
class WrTabItem extends StatelessWidget {
  const WrTabItem({
    super.key,
    required this.icon,
    required this.semanticsLabel,
    required this.isActive,
    required this.onTap,
  });

  final Widget icon;
  final String semanticsLabel;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? WrTokens.accentCoral : WrTokens.textMuted;

    return Semantics(
      label: semanticsLabel,
      selected: isActive,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTheme(
                  data: IconThemeData(color: color, size: 23),
                  child: icon,
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    wrKeepCompounds(semanticsLabel),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: -0.01,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
