// "Thông tin của bạn": bản mẫu v568, `openInfo()` / `INFO_FIELDS`.
//
// Một chỗ để XEM và SỬA lại bảy trường người dùng đã khai rải rác. Không phải
// một biểu mẫu mới: mỗi trường ghi thẳng vào đúng cột mà màn gốc vẫn dùng
// (`wr_my_info.dart` giữ bản đồ đó), nên sửa ở đây và sửa ở Sửa hồ sơ là cùng
// một sự thật.
//
// Bố cục theo bản mẫu: đoạn giới thiệu, một thẻ chứa mọi trường, mỗi trường là
// nhãn nhỏ cùng hàng chip chọn một, dòng chú thích cuối và nút "Xong". Chạm một
// chip là ghi ngay, nút "Xong" chỉ đóng tấm.
//
// Chỉ dùng các trường app đang thực sự lưu. Bản mẫu còn có Họ và tên, Năm sinh,
// Giới tính: app không lưu ở đây nên không bày ra. Giá trị chip lấy nguyên từ
// `wr_my_info.dart` / `profile_options.dart` (mã đang nằm trong DB), không lấy
// theo chữ của bản mẫu.
//
// Mọi trường đều TUỲ CHỌN. Màn này không được ép, không được chặn, và không
// được nói "còn thiếu": dòng cuối chỉ đếm, và nói rõ là tuỳ chọn.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_my_info.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_chip.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../profile_providers.dart';
import '../../../core/widgets/wr_paragraph.dart';

/// Thứ tự hiện trong thẻ: bốn trường có trong bản mẫu đi trước, theo đúng thứ
/// tự của bản mẫu (Ngành nghề, Chức danh / cấp bậc, Quy mô công ty, Số năm đi
/// làm); ba trường app có mà bản mẫu không có đi sau, cùng kiểu.
const _kOrder = [
  'org_industry',
  'position',
  'company_size',
  'total_work_experience',
  'city',
  'org_company_type',
  'department',
];

class MyInfoScreen extends ConsumerStatefulWidget {
  const MyInfoScreen({super.key});

  @override
  ConsumerState<MyInfoScreen> createState() => _MyInfoScreenState();
}

class _MyInfoScreenState extends ConsumerState<MyInfoScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final fields = [...myInfoFields(l10n)]
      ..sort((a, b) {
        int rank(MyInfoField f) {
          final i = _kOrder.indexOf(f.column);
          return i < 0 ? _kOrder.length : i;
        }

        return rank(a).compareTo(rank(b));
      });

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
              onClose: () => Navigator.of(context).maybePop(),
              contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  WrParagraph(
                    tr(
                      'Giúp trợ lý AI hiểu đúng bối cảnh của bạn, và đặt kết quả '
                          'khảo sát tổ chức cạnh mặt bằng chung của những người '
                          'cùng ngành. Bạn có thể bỏ qua nếu chưa muốn điền, mọi '
                          'tính năng vẫn hoạt động trọn vẹn.',
                      'Helps the AI assistant understand your situation, and places '
                          'your organisation survey results next to people in the '
                          'same industry. Skip it if you like, everything still '
                          'works in full.',
                    ),
                    style: TextStyle(
                      fontSize: 14.5,
                      color: WrTokens.textSecondary,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 14),
                  WrCard(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < fields.length; i++)
                          _FieldBlock(
                            field: fields[i],
                            value: read(fields[i]),
                            showDivider: i > 0,
                            onPick: (v) => _pick(fields[i], v),
                          ),
                        _WorkInfoLine(
                          hasRoleText: (profile?.roleText ?? '').isNotEmpty,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    wrKeepCompounds(
                      tr(
                        '$filled/${fields.length} mục đã điền. Tất cả đều tuỳ chọn, '
                            'sửa lại bất cứ lúc nào.',
                        '$filled/${fields.length} filled in. All optional, editable '
                            'any time.',
                      ),
                    ),
                    key: const Key('my_info_filled_count'),
                    style: TextStyle(
                      fontSize: 13,
                      color: WrTokens.textMuted,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 14),
                  WrPillButton(
                    key: const Key('my_info_done'),
                    label: tr('Xong', 'Done'),
                    variant: WrPillVariant.coral,
                    onPressed: () => Navigator.of(context).maybePop(),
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
    await ref.read(myInfoSaveProvider.notifier).save(field, value);
    if (!mounted) return;
    final err = ref.read(myInfoSaveProvider);
    if (err.hasError) {
      // Ghi hỏng mà im lặng thì chip vẫn sáng ở giá trị cũ và người dùng tưởng
      // mình bấm trượt, bấm lại lần nữa.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wrKeepCompounds(
              tr(
                'Chưa lưu được, thử lại giúp mình nhé.',
                'Could not save, please try again.',
              ),
            ),
          ),
        ),
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Một trường: nhãn nhỏ, rồi hàng chip chọn một (`.line` + `.tag-pill`).
// ---------------------------------------------------------------------------

class _FieldBlock extends StatelessWidget {
  const _FieldBlock({
    required this.field,
    required this.value,
    required this.showDivider,
    required this.onPick,
  });

  final MyInfoField field;
  final String? value;
  final bool showDivider;
  final void Function(String value) onPick;

  @override
  Widget build(BuildContext context) {
    final raw = value?.trim();
    // Dữ liệu cũ đôi khi lưu nguyên NHÃN thay vì mã ("Công nghệ" thay vì
    // "tech"): coi đó là chip tương ứng đang chọn, không bày thêm chip trùng.
    final current =
        field.options
            .where((o) => o.value != raw && o.label == raw)
            .map((o) => o.value)
            .firstOrNull ??
        raw;
    final known = field.options.any((o) => o.value == current);
    // Giá trị lạ (mã cũ, hoặc chữ gõ tay bên web) vẫn hiện, dạng chip đang
    // chọn: người đó có khai, giấu đi là xui họ khai đè.
    final legacy = (current != null && current.isNotEmpty && !known)
        ? myInfoLabelFor(field, current)
        : null;

    return Container(
      key: Key('my_info_row_${field.column}'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: WrTokens.divider)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Eyebrow(field.label),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in field.options)
                WrChip(
                  key: Key('my_info_option_${field.column}_${o.value}'),
                  label: o.label,
                  selected: o.value == current,
                  // Chạm lại chip đang chọn không làm gì: app chưa có đường ghi
                  // "bỏ trống" cho các cột này.
                  onTap: o.value == current ? null : () => onPick(o.value),
                ),
              if (legacy != null) WrChip(label: legacy, selected: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      wrKeepCompounds(text),
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: WrTokens.textSecondary,
      ),
    );
  }
}

/// Vai trò, JD hoặc CV: sửa ở màn riêng, nên ở đây là một dòng dẫn sang đó,
/// đặt cuối thẻ.
class _WorkInfoLine extends StatelessWidget {
  const _WorkInfoLine({required this.hasRoleText});

  final bool hasRoleText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 16, bottom: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: WrTokens.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Eyebrow(tr('Vai trò, và JD hoặc CV', 'Role, and JD or CV')),
          InkWell(
            key: const Key('my_info_work_info_row'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push('/wr/work-info'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      wrKeepCompounds(
                        hasRoleText
                            ? tr(
                                'Đã có, chạm để xem hoặc sửa',
                                'Added, tap to view or edit',
                              )
                            : tr(
                                'Chưa có, chạm để thêm',
                                'Not added, tap to add',
                              ),
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        color: WrTokens.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: WrTokens.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
