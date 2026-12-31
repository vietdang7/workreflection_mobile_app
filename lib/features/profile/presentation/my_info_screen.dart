// "Thông tin của bạn": bản mẫu v588, `openInfo()` / `INFO_FIELDS`.
//
// Một chỗ để XEM và SỬA sáu trường. Mỗi trường ghi thẳng vào đúng cột mà nơi
// khác vẫn dùng (`wr_my_info.dart` giữ bản đồ đó), nên không có bản sao thứ hai.
//
// Bố cục theo bản mẫu: đoạn giới thiệu, một thẻ chứa mọi trường (ô gõ tên, còn
// lại là hàng chip chọn một), câu cam kết và nút "Xong". Chạm một chip là ghi
// ngay; tên ghi khi rời ô hoặc khi đóng tấm.
//
// Câu cam kết không chia sẻ với nơi làm việc là BẮT BUỘC giữ, và Bối cảnh công
// việc là màn RIÊNG, không gộp vào đây (`rules/display.json > profile_fields`).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_my_info.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_chip.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../profile_providers.dart';

class MyInfoScreen extends ConsumerStatefulWidget {
  const MyInfoScreen({super.key});

  @override
  ConsumerState<MyInfoScreen> createState() => _MyInfoScreenState();
}

class _MyInfoScreenState extends ConsumerState<MyInfoScreen> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();

  /// Tên đang lưu. Null khi hồ sơ chưa tải xong.
  String? _savedName;

  /// Người dùng đã gõ vào ô tên: từ lúc đó dữ liệu tải về không được đè lên.
  bool _nameTouched = false;

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(() {
      if (!_nameFocus.hasFocus) _saveName();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _syncName(String? stored) {
    if (stored == null || stored == _savedName) return;
    _savedName = stored;
    if (!_nameTouched) _name.text = stored;
  }

  /// Ghi tên nếu có đổi. Ô trống thì giữ tên cũ: xoá trắng tên là app không còn
  /// biết gọi người dùng là gì.
  Future<void> _saveName() async {
    if (!mounted) return;
    final text = _name.text.trim();
    if (!_nameTouched || text.isEmpty || text == _savedName) return;
    final previous = _savedName;
    _savedName = text;
    final field = myInfoFields(
      AppLocalizations.of(context)!,
    ).firstWhere((f) => f.column == kMyInfoNameColumn);
    final ok = await _save(field, text);
    if (!ok) _savedName = previous;
  }

  Future<bool> _save(MyInfoField field, String value) async {
    // Lấy trước khi chờ: tên có thể đang ghi trong lúc tấm này đóng lại.
    final messenger = ScaffoldMessenger.maybeOf(context);
    final container = ProviderScope.containerOf(context, listen: false);
    await container.read(myInfoSaveProvider.notifier).save(field, value);
    if (!container.read(myInfoSaveProvider).hasError) return true;
    // Ghi hỏng mà im lặng thì chip vẫn sáng ở giá trị cũ và người dùng tưởng
    // bấm trượt, bấm lại lần nữa.
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          wrKeepCompounds(
            tr(
              'Chưa lưu được. Bạn thử lại nhé.',
              'Could not save, please try again.',
            ),
          ),
        ),
      ),
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final fields = myInfoFields(AppLocalizations.of(context)!);
    _syncName(ref.watch(myInfoValueProvider(kMyInfoNameColumn)));

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _saveName();
      },
      child: Scaffold(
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
                        'Dùng để đặt kết quả của bạn cạnh mặt bằng chung của '
                            'những người cùng ngành, cùng cấp bậc. Bạn có thể '
                            'bỏ qua nếu chưa muốn điền, mọi tính năng vẫn hoạt '
                            'động trọn vẹn.',
                        'Used to place your results next to people in the same '
                            'industry and at the same level. Skip it if you '
                            'like, everything still works in full.',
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
                          for (final (i, f) in fields.indexed)
                            _FieldBlock(
                              field: f,
                              showDivider: i > 0,
                              child: f.options.isEmpty
                                  ? _nameInput()
                                  : _OptionChips(
                                      field: f,
                                      value: ref.watch(
                                        myInfoValueProvider(f.column),
                                      ),
                                      onPick: (v) => _save(f, v),
                                    ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      wrKeepCompounds(
                        tr(
                          'Những thông tin này không gắn với nội dung bạn viết, '
                              'và không chia sẻ với nơi bạn làm việc.',
                          'These details are not attached to what you write, '
                              'and are not shared with your workplace.',
                        ),
                      ),
                      key: const Key('my_info_pledge'),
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
      ),
    );
  }

  Widget _nameInput() {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );
    return TextField(
      key: const Key('my_info_name_field'),
      controller: _name,
      focusNode: _nameFocus,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
      onChanged: (_) => _nameTouched = true,
      style: TextStyle(fontSize: 15, color: WrTokens.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: WrTokens.bgSubtle,
        hintText: tr('Tên bạn muốn app gọi', 'What the app should call you'),
        hintStyle: TextStyle(fontSize: 15, color: WrTokens.textMuted),
        border: border(WrTokens.borderControl),
        enabledBorder: border(WrTokens.borderControl),
        focusedBorder: border(WrTokens.accentNavy),
      ),
    );
  }
}

/// Một trường: nhãn nhỏ, rồi ô gõ hoặc hàng chip (`.line`).
class _FieldBlock extends StatelessWidget {
  const _FieldBlock({
    required this.field,
    required this.showDivider,
    required this.child,
  });

  final MyInfoField field;
  final bool showDivider;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('my_info_row_${field.column}'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: WrTokens.divider)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            wrKeepCompounds(field.label),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: WrTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// Hàng chip chọn một (`.tag-pill`).
class _OptionChips extends StatelessWidget {
  const _OptionChips({
    required this.field,
    required this.value,
    required this.onPick,
  });

  final MyInfoField field;
  final String? value;
  final void Function(String value) onPick;

  @override
  Widget build(BuildContext context) {
    final raw = value?.trim();
    // Dữ liệu cũ đôi khi lưu nguyên NHÃN thay vì mã: coi đó là chip tương ứng
    // đang chọn, không bày thêm chip trùng.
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

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in field.options)
          WrChip(
            key: Key('my_info_option_${field.column}_${o.value}'),
            label: o.label,
            selected: o.value == current,
            // Chạm lại chip đang chọn không làm gì: app chưa có đường ghi "bỏ
            // trống" cho các cột này.
            onTap: o.value == current ? null : () => onPick(o.value),
          ),
        if (legacy != null) WrChip(label: legacy, selected: true),
      ],
    );
  }
}
