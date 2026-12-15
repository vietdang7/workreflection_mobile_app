// "Thông tin của bạn" — mockup Sprint 2 bản (4), `screenMyInfo`.
//
// Một chỗ để XEM và SỬA lại bảy trường người dùng đã khai rải rác. Không phải
// một biểu mẫu mới: mỗi dòng ghi thẳng vào đúng cột mà màn gốc vẫn dùng
// (`wr_my_info.dart` giữ bản đồ đó), nên sửa ở đây và sửa ở Sửa hồ sơ là cùng
// một sự thật.
//
// Cách dùng đúng như mockup: chạm một dòng để mở danh sách lựa chọn ngay dưới
// nó, chạm một lựa chọn là ghi và đóng lại. Không có nút Lưu — mỗi lần chỉ đổi
// một trường, giữ thêm một nút xác nhận chỉ tạo chỗ để bỏ dở.
//
// Mọi trường đều TUỲ CHỌN. Màn này không được ép, không được chặn, và không
// được nói "còn thiếu" — dòng cuối chỉ đếm, và nói rõ là tuỳ chọn.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_my_info.dart';
import '../../../core/logic/profile_options.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../profile_providers.dart';
import '../../../core/widgets/wr_paragraph.dart';

class MyInfoScreen extends ConsumerStatefulWidget {
  const MyInfoScreen({super.key});

  @override
  ConsumerState<MyInfoScreen> createState() => _MyInfoScreenState();
}

class _MyInfoScreenState extends ConsumerState<MyInfoScreen> {
  /// Cột đang mở danh sách lựa chọn. Chỉ một cột mở tại một thời điểm — đúng
  /// `state.myInfoExpanded` của mockup, và cũng để màn không dài ra thành một
  /// bảng bảy danh sách bung hết.
  String? _expanded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final fields = myInfoFields(l10n);

    final cc = ref.watch(ccProfileProvider).valueOrNull ?? const {};
    final profile = ref.watch(mobileProfileProvider).valueOrNull;

    String? read(MyInfoField f) => switch (f.store) {
      MyInfoStore.ccProfile => cc[f.column] as String?,
      MyInfoStore.mobileProfile => switch (f.column) {
        'city' => profile?.city,
        'org_industry' => profile?.orgIndustry,
        'org_company_type' => profile?.orgCompanyType,
        _ => null,
      },
    };

    final filled = myInfoFilledCount(fields, read);
    final groups = myInfoGroups(fields);

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: WrSheetFrame(
              avoidKeyboard: true,
              label: tr('Thông tin của bạn', 'Your details'),
              closeLabel: tr('Xong', 'Done'),
              onClose: () => Navigator.of(context).maybePop(),
              contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  WrParagraph(
                    tr(
                      'Tổng hợp toàn bộ bối cảnh cá nhân, môi trường và công việc của '
                          'bạn. Bạn có thể kiểm tra hoặc cập nhật lại bất cứ lúc nào tại đây.',
                      'Everything about you, your environment and your work in one place. '
                          'Check or update it here any time.',
                    ),
                    style: TextStyle(
                      fontSize: 14.5,
                      color: WrTokens.textSecondary,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: WrTokens.accentAquaSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: WrParagraph(
                            tr(
                              'Thông tin càng sát thực tế, trợ lý AI càng đưa ra những '
                                  'tư vấn "may đo" chính xác cho bối cảnh của bạn',
                              'The closer this is to reality, the more the AI assistant can '
                                  'tailor what it says to your situation',
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                              color: WrTokens.accentAquaText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (final group in groups) ...[
                    const SizedBox(height: 20),
                    Text(
                      wrKeepCompounds(group),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: WrTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _GroupCard(
                      fields: fields.where((f) => f.group == group).toList(),
                      read: read,
                      expanded: _expanded,
                      onToggle: (column) => setState(
                        () => _expanded = _expanded == column ? null : column,
                      ),
                      onPick: _pick,
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    wrKeepCompounds(
                      tr('Công việc hiện tại (chi tiết)', 'Current role (details)'),
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: WrTokens.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _WorkInfoRow(
                    hasRoleText: (profile?.roleText ?? '').isNotEmpty,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    wrKeepCompounds(tr(
                      '$filled/${fields.length} mục đã điền. Tất cả đều tuỳ chọn, sửa '
                          'lại bất cứ lúc nào.',
                      '$filled/${fields.length} filled in. All optional, editable any '
                          'time.',
                    )),
                    key: const Key('my_info_filled_count'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: WrTokens.textMuted,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pick(MyInfoField field, String value) async {
    setState(() => _expanded = null);
    await ref.read(myInfoSaveProvider.notifier).save(field, value);
    if (!mounted) return;
    final err = ref.read(myInfoSaveProvider);
    if (err.hasError) {
      // Ghi hỏng mà im lặng thì dòng vẫn hiện giá trị cũ và người dùng tưởng
      // mình bấm trượt, bấm lại lần nữa.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wrKeepCompounds(tr(
              'Chưa lưu được, thử lại giúp mình nhé.',
              'Could not save, please try again.',
            )),
          ),
        ),
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Một nhóm — thẻ trắng, các dòng ngăn nhau bằng vạch mảnh.
// ---------------------------------------------------------------------------

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.fields,
    required this.read,
    required this.expanded,
    required this.onToggle,
    required this.onPick,
  });

  final List<MyInfoField> fields;
  final String? Function(MyInfoField) read;
  final String? expanded;
  final void Function(String column) onToggle;
  final void Function(MyInfoField field, String value) onPick;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < fields.length; i++)
            _FieldRow(
              field: fields[i],
              value: read(fields[i]),
              open: expanded == fields[i].column,
              showDivider: i < fields.length - 1,
              onToggle: () => onToggle(fields[i].column),
              onPick: (v) => onPick(fields[i], v),
            ),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.field,
    required this.value,
    required this.open,
    required this.showDivider,
    required this.onToggle,
    required this.onPick,
  });

  final MyInfoField field;
  final String? value;
  final bool open;
  final bool showDivider;
  final VoidCallback onToggle;
  final void Function(String value) onPick;

  @override
  Widget build(BuildContext context) {
    final label = myInfoLabelFor(field, value);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: WrTokens.divider)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            key: Key('my_info_row_${field.column}'),
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    wrKeepCompounds(field.label),
                    style: TextStyle(
                      fontSize: 14.5,
                      color: WrTokens.textTitle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    wrKeepCompounds(label ?? tr('Chưa có', 'Not set')),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: label == null
                          ? FontWeight.w400
                          : FontWeight.w600,
                      color: label == null
                          ? WrTokens.textMuted
                          : WrTokens.textTitle,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  open ? Icons.expand_less : Icons.chevron_right,
                  size: 18,
                  color: WrTokens.textMuted,
                ),
              ],
            ),
          ),
          if (open) ...[
            const SizedBox(height: 12),
            for (final o in field.options) ...[
              _OptionTile(
                option: o,
                selected: o.value == value,
                onTap: () => onPick(o.value),
              ),
              if (o != field.options.last) const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final ProfileOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('my_info_option_${option.value}'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? WrTokens.ctaBg : WrTokens.bgSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? WrTokens.accentCoralMotif
                : WrTokens.borderControl,
          ),
        ),
        child: Text(
          wrKeepCompounds(option.label),
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? WrTokens.ctaFg : WrTokens.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _WorkInfoRow extends StatelessWidget {
  const _WorkInfoRow({required this.hasRoleText});

  final bool hasRoleText;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      key: const Key('my_info_work_info_row'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => context.push('/wr/work-info'),
      child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(tr('Vai trò, và JD hoặc CV', 'Role, and JD or CV')),
                    style: TextStyle(fontSize: 14.5, color: WrTokens.textTitle),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    wrKeepCompounds(hasRoleText
                        ? tr(
                            'Đã có, chạm để xem hoặc sửa',
                            'Added, tap to view or edit',
                          )
                        : tr('Chưa có, chạm để thêm', 'Not added, tap to add')),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: WrTokens.textMuted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: WrTokens.textMuted),
          ],
        ),
      );
  }
}
