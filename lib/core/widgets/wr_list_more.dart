import 'package:flutter/material.dart';

import '../l10n/wr_tr.dart';
import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Số mục tối đa hiển thị mặc định cho mọi danh sách thẻ (`rules/display.json` → `list_max`).
const int kWrListMax = 5;

/// Nút "Xem thêm N danh từ nữa" / "Thu gọn" theo `rules/display.json` → `list_rule`.
///
/// Tự ẩn khi [totalCount] <= [maxVisible] (mặc định 5).
class WrListMoreButton extends StatelessWidget {
  const WrListMoreButton({
    super.key,
    required this.totalCount,
    required this.expanded,
    required this.onToggle,
    required this.noun,
    this.nounEn,
    this.maxVisible = kWrListMax,
  });

  final int totalCount;
  final bool expanded;
  final VoidCallback onToggle;
  final String noun;
  final String? nounEn;
  final int maxVisible;

  @override
  Widget build(BuildContext context) {
    final remaining = totalCount - maxVisible;
    if (remaining <= 0) return const SizedBox.shrink();

    final label = expanded
        ? tr('Thu gọn', 'Show less')
        : tr(
            'Xem thêm $remaining $noun nữa',
            'Show $remaining more ${nounEn ?? noun}',
          );

    return Material(
      color: WrTokens.bgSubtle,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onToggle,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                wrKeepCompounds(label),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: WrTokens.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Danh sách tự cắt tối đa [maxVisible] (5) mục và giữ trạng thái mở rộng riêng
/// theo từng danh sách (`list_rule.state_key`).
class WrCappedList<T> extends StatefulWidget {
  const WrCappedList({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.noun,
    this.nounEn,
    this.maxVisible = kWrListMax,
    this.gap = 12,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final String noun;
  final String? nounEn;
  final int maxVisible;
  final double gap;

  @override
  State<WrCappedList<T>> createState() => _WrCappedListState<T>();
}

class _WrCappedListState<T> extends State<WrCappedList<T>> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final shown = _expanded || widget.items.length <= widget.maxVisible
        ? widget.items
        : widget.items.take(widget.maxVisible).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0) SizedBox(height: widget.gap),
          widget.itemBuilder(context, shown[i], i),
        ],
        if (widget.items.length > widget.maxVisible) ...[
          const SizedBox(height: 8),
          WrListMoreButton(
            totalCount: widget.items.length,
            expanded: _expanded,
            onToggle: () => setState(() => _expanded = !_expanded),
            noun: widget.noun,
            nounEn: widget.nounEn,
            maxVisible: widget.maxVisible,
          ),
        ],
      ],
    );
  }
}
