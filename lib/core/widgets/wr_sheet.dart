import 'dart:ui';

import 'package:flutter/material.dart';

import '../l10n/wr_tr.dart';
import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Mở tấm trượt chuẩn WorkReflection (bo trên 26, nền sau tối 45% + blur 3,
/// trượt lên trong 0,28s, cao tối đa 90% màn, tránh bàn phím).
Future<T?> showWrSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? label,
  String? closeLabel,
  VoidCallback? onClose,
  bool showCloseButton = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool scrollable = true,
  EdgeInsetsGeometry contentPadding = const EdgeInsets.fromLTRB(20, 4, 20, 24),
  Widget? footer,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: isDismissible,
    barrierLabel: closeLabel ?? tr('Đóng', 'Close'),
    barrierColor: WrTokens.sheetBarrier,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (dialogContext, _, _) {
      return _WrSheetDialogHost(
        isDismissible: isDismissible,
        enableDrag: enableDrag,
        child: WrSheetFrame(
          label: label,
          closeLabel: closeLabel,
          onClose: onClose ?? () => Navigator.of(dialogContext).maybePop(),
          showCloseButton: showCloseButton,
          scrollable: scrollable,
          contentPadding: contentPadding,
          footer: footer,
          child: Builder(builder: builder),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: const Cubic(0.22, 1, 0.36, 1),
        reverseCurve: Curves.easeIn,
      );
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: FadeTransition(
                opacity: animation,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        ],
      );
    },
  );
}

class _WrSheetDialogHost extends StatefulWidget {
  const _WrSheetDialogHost({
    required this.isDismissible,
    required this.enableDrag,
    required this.child,
  });

  final bool isDismissible;
  final bool enableDrag;
  final Widget child;

  @override
  State<_WrSheetDialogHost> createState() => _WrSheetDialogHostState();
}

class _WrSheetDialogHostState extends State<_WrSheetDialogHost> {
  double _dragOffset = 0;

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!widget.enableDrag) return;
    setState(() {
      _dragOffset = (_dragOffset + details.delta.dy).clamp(0.0, 400.0);
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!widget.enableDrag) return;
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffset > 90 || velocity > 650) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _dragOffset = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Material(
      type: MaterialType.transparency,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Transform.translate(
            offset: Offset(0, _dragOffset),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragUpdate: widget.enableDrag
                  ? _handleDragUpdate
                  : null,
              onVerticalDragEnd: widget.enableDrag ? _handleDragEnd : null,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Khung tấm trượt chuẩn: bo trên 26, thanh kéo, hàng đầu (nhãn trái + nút
/// chữ phải), nội dung cuộn được, cao tối đa 90% màn hình.
class WrSheetFrame extends StatelessWidget {
  const WrSheetFrame({
    super.key,
    required this.child,
    this.label,
    this.closeLabel,
    this.onClose,
    this.showCloseButton = true,
    this.scrollable = true,
    this.contentPadding = const EdgeInsets.fromLTRB(20, 4, 20, 24),
    this.footer,
    this.maxHeightFactor = 0.9,
    this.avoidKeyboard = false,
    this.action,
  });

  /// Nút phụ đứng ngay trước "Đóng", ví dụ "•••".
  final Widget? action;

  final Widget child;
  final String? label;
  final String? closeLabel;
  final VoidCallback? onClose;
  final bool showCloseButton;
  final bool scrollable;
  final EdgeInsetsGeometry contentPadding;
  final Widget? footer;
  final double maxHeightFactor;

  /// Đặt `true` khi dùng `WrSheetFrame` trực tiếp trong route tấm trượt
  /// (`wrRoute(..., sheet: true)`) để tự tránh bàn phím.
  final bool avoidKeyboard;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    final keyboardBottom = avoidKeyboard
        ? MediaQuery.viewInsetsOf(context).bottom
        : 0.0;
    final resolvedClose = closeLabel ?? tr('Đóng', 'Close');

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardBottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 430,
          maxHeight: screenHeight * maxHeightFactor,
        ),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: WrTokens.bgCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: WrTokens.borderControl,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      if (label != null || showCloseButton) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: label != null
                                  ? Text(
                                      wrKeepCompounds(label!),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: WrTokens.textSecondary,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            ?action,
                            if (showCloseButton)
                              GestureDetector(
                                key: const Key('wr_sheet_close'),
                                behavior: HitTestBehavior.opaque,
                                onTap:
                                    onClose ??
                                    () => Navigator.of(context).maybePop(),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    wrKeepCompounds(resolvedClose),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: WrTokens.accentNavy,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (scrollable)
                  Flexible(
                    child: SingleChildScrollView(
                      padding: contentPadding.add(
                        EdgeInsets.only(
                          bottom: footer == null ? safeBottom : 0,
                        ),
                      ),
                      child: child,
                    ),
                  )
                else
                  Flexible(
                    child: Padding(
                      padding: contentPadding.add(
                        EdgeInsets.only(
                          bottom: footer == null ? safeBottom : 0,
                        ),
                      ),
                      child: child,
                    ),
                  ),
                if (footer != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + safeBottom),
                    child: footer!,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
