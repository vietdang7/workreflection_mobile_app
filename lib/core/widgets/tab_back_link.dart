import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/wr_tr.dart';
import 'wr_pill_back.dart';

/// Tab identity for WrTabBackLink — which shell tab the host screen is.
enum WrTab {
  home('/home'),
  discover('/wr/discover'),
  growth('/wr/growth'),
  journey('/wr/journey');

  const WrTab(this.path);
  final String path;

  static WrTab? fromKey(String? key) => switch (key) {
    'home' => WrTab.home,
    'discover' => WrTab.discover,
    'growth' => WrTab.growth,
    'journey' => WrTab.journey,
    _ => null,
  };
}

/// "Quay lại" pill button shown on a shell tab when reached via a cross-tab
/// link carrying `?from=<tabKey>`.
class WrTabBackLink extends StatelessWidget {
  const WrTabBackLink({super.key, required this.currentTab});
  final WrTab currentTab;

  @override
  Widget build(BuildContext context) {
    if (GoRouter.maybeOf(context) == null) return const SizedBox.shrink();
    final fromKey = GoRouterState.of(context).uri.queryParameters['from'];
    final fromTab = WrTab.fromKey(fromKey);
    if (fromTab == null || fromTab == currentTab) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: WrPillBack(
        label: tr('Quay lại', 'Back'),
        onTap: () => context.go(fromTab.path),
      ),
    );
  }
}
