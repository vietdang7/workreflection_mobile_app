// Khung chung cho mọi màn trong luồng phản tư.
//
// WXS §8.7 Focused Surface: một Meaning, một nhiệm vụ trên một màn.
// Khung này cố tình chỉ có ba chỗ: một câu hỏi, một khối nội dung, một nút.
// Không có chỗ cho thanh bên, thẻ phụ hay danh sách gợi ý.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/wr_reflect_flow.dart' show moodCheckinLabel;
import '../../../../core/logic/wr_reflect_v47.dart';
import '../../../../core/models/checkin.dart';
import '../../../../core/theme/wr_text.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/wr_card.dart' show WrDashedRRectPainter;
import '../../../../core/widgets/wr_hero_header.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../../../core/widgets/wr_sheet.dart';
import '../../../../core/widgets/wr_step_bars.dart';
import '../../episode_flow_controller.dart' show pendingMoodProvider;
import '../../wr_providers.dart' show todayCheckinProvider;

/// Dáng chữ của câu hỏi lớn trong luồng (`Lora` 19px).
TextStyle get wrFlowTitleStyle => TextStyle(
  fontFamily: WrText.serifFamily,
  fontSize: 19,
  fontWeight: FontWeight.w600,
  color: WrTokens.textTitle,
  height: 1.4,
);

/// Khung một bước của luồng Chiêm nghiệm sâu (`06_sheet_chiem-nghiem-sau.webp`):
/// tấm trượt chuẩn (`WrSheetFrame`), thanh tiến độ 4 vạch (`WrStepBars`),
/// nút "Lưu nháp" ở góc phải và hàng nút đáy.
class WrFlowScaffold extends ConsumerWidget {
  const WrFlowScaffold({
    super.key,
    this.title,
    this.titleScale = 1.0,
    required this.child,
    this.eyebrow,
    this.eyebrowNote,
    this.eyebrowTrailing,
    this.subtitle,
    this.progress,
    this.step,
    this.onBack,
    this.onClose,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.aboveActions,
    this.busy = false,
    this.centerContent = false,
  });

  final String? title;

  /// Hệ số cỡ chữ của [title].
  final double titleScale;

  final String? eyebrow;

  /// Một đoạn chữ nhỏ ngay dưới nhãn bước.
  final String? eyebrowNote;

  /// Thứ đứng cạnh nhãn bước (bước 1: chip cảm xúc vừa chọn).
  final Widget? eyebrowTrailing;

  final String? subtitle;

  final Widget child;

  /// Cách cũ: tiến trình 0–1. Đổi ra số vạch khi không truyền [step].
  final double? progress;

  /// Bước hiện tại 0–3 — bốn vạch tiến độ.
  final int? step;

  final VoidCallback? onBack;
  final VoidCallback? onClose;

  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// Khối nằm ngay trên nút chính (bước 1: hai lối "Xem tình huống khác").
  final Widget? aboveActions;

  final bool busy;
  final bool centerContent;

  int? get _segment {
    if (step != null) return step;
    final p = progress;
    if (p == null) return null;
    return ((p.clamp(0.0, 1.0) * kFlowSegments).ceil() - 1).clamp(
      0,
      kFlowSegments - 1,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Theo dõi mood đã check-in hôm nay để đồng bộ với màn Hôm nay.
    ref.watch(pendingMoodProvider);
    ref.watch(todayCheckinProvider);
    final seg = _segment;
    final hasActions =
        primaryLabel != null ||
        secondaryLabel != null ||
        aboveActions != null ||
        onBack != null;

    final headerLabel = seg != null
        ? tr(
            'Chiêm nghiệm sâu · ${seg + 1}/$kFlowSegments',
            'Deep reflection · ${seg + 1}/$kFlowSegments',
          )
        : (eyebrow ?? tr('Chiêm nghiệm sâu', 'Deep reflection'));

    return Align(
      alignment: Alignment.bottomCenter,
      child: WrSheetFrame(
        showCloseButton: false,
        scrollable: false,
        avoidKeyboard: true,
        contentPadding: EdgeInsets.zero,
        footer: hasActions ? _buildFooter(seg) : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          wrKeepCompounds(headerLabel),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: WrTokens.textSecondary,
                          ),
                        ),
                      ),
                      if (onClose != null)
                        GestureDetector(
                          key: const Key('wr_flow_close'),
                          behavior: HitTestBehavior.opaque,
                          onTap: busy ? null : onClose,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Text(
                              wrKeepCompounds(tr('Lưu nháp', 'Save draft')),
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
                  if (seg != null) ...[
                    const SizedBox(height: 8),
                    WrStepBars(
                      key: const Key('wr_flow_segments'),
                      completedCount: seg + 1,
                      totalSteps: kFlowSegments,
                      activeColor: WrTokens.accentAquaText,
                    ),
                  ],
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (eyebrowTrailing != null) ...[
                      eyebrowTrailing!,
                      const SizedBox(height: 10),
                    ],
                    if (eyebrowNote != null) ...[
                      WrParagraph(
                        eyebrowNote!,
                        key: const Key('wr_flow_eyebrow_note'),
                        style: TextStyle(
                          fontSize: 14.5,
                          color: WrTokens.textSecondary,
                          height: 1.55,
                        ),
                        textAlign: TextAlign.start,
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (title != null)
                      WrParagraph(
                        title!,
                        style: titleScale == 1.0
                            ? wrFlowTitleStyle
                            : wrFlowTitleStyle.copyWith(
                                fontSize:
                                    wrFlowTitleStyle.fontSize! * titleScale,
                              ),
                        textAlign: TextAlign.start,
                      ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      WrParagraph(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 14.5,
                          color: WrTokens.textSecondary,
                          height: 1.55,
                        ),
                        textAlign: TextAlign.start,
                      ),
                    ],
                    if (title != null || subtitle != null)
                      const SizedBox(height: 14),
                    child,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(int? seg) {
    final primaryBtn = primaryLabel == null
        ? null
        : FilledButton(
            key: const Key('wr_flow_primary'),
            onPressed: busy ? null : onPrimary,
            style: FilledButton.styleFrom(
              backgroundColor: WrTokens.ctaBg,
              foregroundColor: WrTokens.ctaFg,
              disabledBackgroundColor: WrTokens.ctaBg.withValues(alpha: 0.45),
              disabledForegroundColor: WrTokens.ctaFg.withValues(alpha: 0.45),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: busy
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: WrTokens.ctaFg,
                    ),
                  )
                : Text(
                    wrKeepCompounds(primaryLabel!),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          );

    final backLabel = (seg == null || seg == 0)
        ? tr('Đóng', 'Close')
        : tr('Quay lại', 'Back');

    final backBtn = onBack == null
        ? null
        : OutlinedButton(
            key: const Key('wr_flow_back'),
            onPressed: busy ? null : onBack,
            style: OutlinedButton.styleFrom(
              foregroundColor: WrTokens.textTitle,
              backgroundColor: WrTokens.bgSubtle,
              minimumSize: const Size.fromHeight(48),
              side: BorderSide(color: WrTokens.borderControl),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              wrKeepCompounds(backLabel),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          );

    final secondaryBtn = secondaryLabel == null
        ? null
        : OutlinedButton(
            key: const Key('wr_flow_secondary'),
            onPressed: busy ? null : onSecondary,
            style: OutlinedButton.styleFrom(
              foregroundColor: WrTokens.textTitle,
              backgroundColor: WrTokens.bgSubtle,
              minimumSize: const Size.fromHeight(48),
              side: BorderSide(color: WrTokens.borderControl),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              wrKeepCompounds(secondaryLabel!),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (aboveActions != null) aboveActions!,
        if (secondaryBtn != null) ...[
          if (primaryBtn != null) SizedBox(width: double.infinity, child: primaryBtn),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: secondaryBtn),
          if (backBtn != null) ...[
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                key: const Key('wr_flow_back'),
                onPressed: busy ? null : onBack,
                child: Text(
                  wrKeepCompounds(backLabel),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ] else if (backBtn != null && primaryBtn != null) ...[
          Row(
            children: [
              Expanded(child: backBtn),
              const SizedBox(width: 10),
              Expanded(child: primaryBtn),
            ],
          ),
        ] else if (primaryBtn != null) ...[
          SizedBox(width: double.infinity, child: primaryBtn),
        ] else if (backBtn != null) ...[
          SizedBox(width: double.infinity, child: backBtn),
        ],
      ],
    );
  }
}

/// Số vạch tiến trình của luồng v47.
const int kFlowSegments = kReflectV47Steps;

// ---------------------------------------------------------------------------
// Không còn phiên phản tư nào đang chạy — đưa người dùng về Home nhẹ nhàng.
// ---------------------------------------------------------------------------

class WrFlowGone extends StatelessWidget {
  const WrFlowGone({super.key, required this.onHome});

  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return WrFlowScaffold(
      title: tr(
        'Phiên phản tư đã khép lại.',
        'This reflection session has closed.',
      ),
      subtitle: tr(
        'Bạn có thể bắt đầu một lần nhìn lại mới bất cứ lúc nào.',
        'You can start a new look back any time.',
      ),
      primaryLabel: tr('Về trang chủ', 'Back to home'),
      onPrimary: onHome,
      child: const SizedBox.shrink(),
    );
  }
}

// ---------------------------------------------------------------------------
// Ô chọn lớn — dùng chung cho màn năng lượng và màn Human Moment.
// ---------------------------------------------------------------------------

class WrBigChoiceTile extends StatelessWidget {
  const WrBigChoiceTile({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.height = 92,
    this.badge,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? WrTokens.ctaFg : WrTokens.textTitle;
    final text = WrParagraph(
      label,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: fg,
      ),
      textAlign: TextAlign.start,
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: selected ? WrTokens.ctaBg : WrTokens.bgCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? WrTokens.accentCoralMotif
                : WrTokens.borderControl,
          ),
        ),
        child: badge == null
            ? text
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(badge!.toUpperCase()),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: fg.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Flexible(child: text),
                ],
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dòng chọn trong tấm trượt Chiêm nghiệm sâu (`06_sheet_chiem-nghiem-sau.webp`)
// ---------------------------------------------------------------------------

/// Một lựa chọn dạng hàng theo `.opt` (`WrOptionRow` style). Giữ tên lớp
/// [WrRadioOption] và các thuộc tính công khai để tương thích với các màn
/// và kiểm thử hiện có.
class WrRadioOption extends StatelessWidget {
  const WrRadioOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.custom = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool custom;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(14));
    final Color bg = selected ? WrTokens.accentAquaSoft : WrTokens.bgCard;
    final Color borderColor = selected
        ? WrTokens.accentAquaText
        : WrTokens.borderControl;

    Widget body = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          if (custom) ...[
            Icon(
              Icons.edit_outlined,
              size: 18,
              color: selected
                  ? WrTokens.accentAquaText
                  : WrTokens.textSecondary,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: WrParagraph(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                height: 1.45,
                color: WrTokens.textPrimary,
              ),
              textAlign: TextAlign.start,
            ),
          ),
        ],
      ),
    );

    body = Material(
      type: MaterialType.transparency,
      child: InkWell(borderRadius: radius, onTap: onTap, child: body),
    );

    return Semantics(
      selected: selected,
      button: true,
      child: custom && !selected
          ? CustomPaint(
              foregroundPainter: WrDashedRRectPainter(
                color: WrTokens.borderControl,
                radius: 14,
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: ColoredBox(color: bg, child: body),
              ),
            )
          : AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: radius,
                border: Border.all(
                  color: borderColor,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: body,
            ),
    );
  }
}

/// Chip cảm xúc vừa chọn (`.mood-chip`): chấm màu theo `RF_PAL` + tên.
class WrMoodChip extends StatelessWidget {
  const WrMoodChip({super.key, required this.mood});

  final Mood mood;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: WrTokens.bgSubtle,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: WrTokens.borderControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: WrMoodPalette.dot(moodBandId(mood)),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              wrKeepCompounds(moodCheckinLabel(mood)),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
