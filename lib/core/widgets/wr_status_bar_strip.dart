import 'package:flutter/material.dart';

import '../theme/wr_tokens.dart';

/// Dải nền cố định dưới thanh trạng thái của máy để nội dung cuộn lên không
/// lẫn vào giờ và pin.
class WrStatusBarStrip extends StatelessWidget {
  const WrStatusBarStrip({
    super.key,
    required this.child,
    required this.routeChanges,
    required this.currentPath,
    required this.isPaper,
    this.hiddenPaths = const {'/splash', '/wr/career-setup'},
  });

  final Widget child;
  final Listenable? routeChanges;
  final String Function()? currentPath;
  final bool isPaper;
  final Set<String> hiddenPaths;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    if (top <= 0) return child;

    final strip = IgnorePointer(
      child: DecoratedBox(
        key: const Key('wr_status_bar_strip'),
        decoration: BoxDecoration(color: WrTokens.bgApp),
        child: SizedBox(height: top, width: double.infinity),
      ),
    );

    return Stack(
      alignment: Alignment.topLeft,
      children: [
        child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top,
          child: routeChanges == null || currentPath == null
              ? strip
              : ListenableBuilder(
                  listenable: routeChanges!,
                  builder: (context, _) => hiddenPaths.contains(currentPath!())
                      ? const SizedBox.shrink()
                      : strip,
                ),
        ),
      ],
    );
  }
}
