import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/profile_options.dart';
import '../../../core/theme/wr_theme.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_app_background.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../avatar_providers.dart';
import '../profile_providers.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

/// Navigated to via context.push('/profile/edit').
/// Loads current cc_profiles + mobileProfile, lets user edit,
/// and calls ProfileEditNotifier.save() on submit.
class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key, this.setupMode = false});
  final bool setupMode;

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text controllers
  final _displayNameCtrl = TextEditingController();
  final _fullNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _companyNameCtrl = TextEditingController();

  // Dropdown values — nullable until loaded
  String? _position;
  String? _companySize;
  String? _workExperience;
  String? _tenure;
  String? _department;

  bool _loaded = false;

  @override
  void dispose() {
    _displayNameCtrl.dispose();
    _fullNameCtrl.dispose();
    _phoneCtrl.dispose();
    _companyNameCtrl.dispose();
    super.dispose();
  }

  void _initFromProviders(Map<String, dynamic> ccData, String? displayName) {
    if (_loaded) return;
    _loaded = true;
    _displayNameCtrl.text = displayName ?? '';
    _fullNameCtrl.text = (ccData['full_name'] as String?) ?? '';
    _phoneCtrl.text = (ccData['phone'] as String?) ?? '';
    _companyNameCtrl.text = (ccData['company_name'] as String?) ?? '';
    _position = ccData['position'] as String?;
    _companySize = ccData['company_size'] as String?;
    _workExperience = ccData['total_work_experience'] as String?;
    _tenure = ccData['company_tenure'] as String?;
    _department = ccData['department'] as String?;
  }

  Future<void> _pickAvatar(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    // Giữ sẵn trước khi `await`: SnackBar sống lâu hơn màn hình, rời màn rồi
    // mới chạm "Mở Cài đặt" thì `ref` đã bị huỷ.
    final permission = ref.read(photoPermissionServiceProvider);
    final url = await ref.read(avatarUploadProvider.notifier).pickAndUpload();
    if (!context.mounted) return;
    if (url != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.avatarUploadSuccess))));
      return;
    }
    // Cùng cách xử lý với màn Hồ sơ: từ chối quyền thì mời sang Cài đặt, vì
    // iOS chỉ hỏi đúng một lần cho mỗi lần cài app.
    final error = ref.read(avatarUploadProvider).error;
    if (error is AvatarPermissionDeniedException) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(wrKeepCompounds(l10n.avatarPermissionDenied)),
          action: SnackBarAction(
            label: l10n.avatarPermissionOpenSettings,
            onPressed: permission.openSettings,
          ),
        ),
      );
    } else if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.avatarUploadError))));
    }
  }

  Future<void> _save(BuildContext context) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref
          .read(profileEditProvider.notifier)
          .save(
            displayName: _displayNameCtrl.text.trim(),
            ccFields: {
              'full_name': _fullNameCtrl.text.trim(),
              'phone': _phoneCtrl.text.trim(),
              'company_name': _companyNameCtrl.text.trim(),
              if (_position != null) 'position': _position,
              if (_companySize != null) 'company_size': _companySize,
              if (_workExperience != null)
                'total_work_experience': _workExperience,
              if (_tenure != null) 'company_tenure': _tenure,
              if (_department != null) 'department': _department,
            },
          );
      if (context.mounted) {
        if (widget.setupMode) {
          context.go('/home');
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.profileEditSaveSuccess))));
        }
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.profileEditSaveError))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ccAsync = ref.watch(ccProfileProvider);
    final profileAsync = ref.watch(mobileProfileProvider);
    final saveState = ref.watch(profileEditProvider);

    // Populate controllers once data arrives
    if (ccAsync.hasValue && profileAsync.hasValue) {
      _initFromProviders(ccAsync.value ?? {}, profileAsync.value?.displayName);
    }

    final ccData = ccAsync.valueOrNull ?? {};
    final name =
        (ccData['full_name'] as String?) ??
        profileAsync.valueOrNull?.displayName ??
        tr('bạn', 'you');
    final initials = _computeInitials(name);
    final avatarUrl = ccData['avatar_url'] as String?;

    final avatarState = ref.watch(avatarUploadProvider);
    final isUploadingAvatar = avatarState.isLoading;

    final bodyContent = ccAsync.isLoading || profileAsync.isLoading
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: CircularProgressIndicator(color: WrTokens.ctaBg),
            ),
          )
        : Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.setupMode) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      key: const Key('profile_edit_save_btn'),
                      onPressed:
                          saveState.isLoading ? null : () => _save(context),
                      child: saveState.isLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: WrTokens.accentCoral,
                              ),
                            )
                          : Text(
                              wrKeepCompounds(l10n.profileEditSave),
                              style: TextStyle(
                                color: WrTokens.accentCoral,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ] else
                  const SizedBox(height: 24),

                // Avatar (tappable — pick from gallery)
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        key: const Key('profile_edit_avatar_tap'),
                        onTap: isUploadingAvatar
                            ? null
                            : () => _pickAvatar(context),
                        child: Stack(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: WrTokens.accentNavySoft,
                                shape: BoxShape.circle,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: avatarUrl != null && avatarUrl.isNotEmpty
                                  ? Image.network(
                                      avatarUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          _InitialsCircle(initials: initials),
                                    )
                                  : _InitialsCircle(initials: initials),
                            ),
                            // Camera overlay
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: WrTokens.ctaBg,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: WrTokens.bgCard,
                                    width: 2,
                                  ),
                                ),
                                child: isUploadingAvatar
                                    ? Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: WrTokens.ctaFg,
                                        ),
                                      )
                                    : Icon(
                                        Icons.camera_alt_outlined,
                                        size: 14,
                                        color: WrTokens.ctaFg,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        wrKeepCompounds(isUploadingAvatar
                            ? l10n.avatarUploading
                            : l10n.avatarChangeBtn),
                        style: WrTextStyles.body.copyWith(
                          fontSize: 13.5,
                          color: WrTokens.accentCoral,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),
                WrEyebrow(l10n.profileEditEyebrow),
                const SizedBox(height: 16),

                // Display name
                _EditField(
                  key: const Key('profile_edit_display_name'),
                  controller: _displayNameCtrl,
                  label: l10n.profileEditFieldDisplayName,
                ),
                const SizedBox(height: 16),

                // Full name
                _EditField(
                  key: const Key('profile_edit_full_name'),
                  controller: _fullNameCtrl,
                  label: l10n.profileEditFieldFullName,
                ),
                const SizedBox(height: 16),

                // Phone
                _EditField(
                  key: const Key('profile_edit_phone'),
                  controller: _phoneCtrl,
                  label: l10n.profileEditFieldPhone,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),

                // Company name
                _EditField(
                  key: const Key('profile_edit_company_name'),
                  controller: _companyNameCtrl,
                  label: l10n.profileEditFieldCompanyName,
                ),
                const SizedBox(height: 16),

                // Position dropdown
                _SelectField<String>(
                  key: const Key('profile_edit_position'),
                  label: l10n.profileEditFieldPosition,
                  value: _position,
                  hint: l10n.profileEditSelectHint,
                  items: _optionsWithLegacy(
                    'position',
                    positionOptions(l10n),
                    _position,
                    l10n,
                  ).map((o) => _opt(o.value, o.label)).toList(),
                  onChanged: (v) => setState(() => _position = v),
                ),
                const SizedBox(height: 16),

                // Company size dropdown
                _SelectField<String>(
                  key: const Key('profile_edit_company_size'),
                  label: l10n.profileEditFieldCompanySize,
                  value: _companySize,
                  hint: l10n.profileEditSelectHint,
                  items: _optionsWithLegacy(
                    'company_size',
                    companySizeOptions(l10n),
                    _companySize,
                    l10n,
                  ).map((o) => _opt(o.value, o.label)).toList(),
                  onChanged: (v) => setState(() => _companySize = v),
                ),
                const SizedBox(height: 16),

                // Work experience dropdown
                _SelectField<String>(
                  key: const Key('profile_edit_work_experience'),
                  label: l10n.profileEditFieldExperience,
                  value: _workExperience,
                  hint: l10n.profileEditSelectHint,
                  items: _optionsWithLegacy(
                    'total_work_experience',
                    workExperienceOptions(l10n),
                    _workExperience,
                    l10n,
                  ).map((o) => _opt(o.value, o.label)).toList(),
                  onChanged: (v) => setState(() => _workExperience = v),
                ),
                const SizedBox(height: 16),

                // Company tenure dropdown
                _SelectField<String>(
                  key: const Key('profile_edit_tenure'),
                  label: l10n.profileEditFieldTenure,
                  value: _tenure,
                  hint: l10n.profileEditSelectHint,
                  items: [
                    ...companyTenureOptions(
                      l10n,
                    ).map((o) => _opt(o.value, o.label)),
                  ],
                  onChanged: (v) => setState(() => _tenure = v),
                ),
                const SizedBox(height: 16),

                // Department dropdown
                _SelectField<String>(
                  key: const Key('profile_edit_department'),
                  label: l10n.profileEditFieldDepartment,
                  value: _department,
                  hint: l10n.profileEditSelectHint,
                  items: [
                    ...departmentOptions(
                      l10n,
                    ).map((o) => _opt(o.value, o.label)),
                  ],
                  onChanged: (v) => setState(() => _department = v),
                ),

                const SizedBox(height: 32),
              ],
            ),
          );

    if (!widget.setupMode) {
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
                label: l10n.profileEditTitle,
                closeLabel: tr('Đóng', 'Close'),
                onClose: () => Navigator.of(context).maybePop(),
                contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: bodyContent,
              ),
            ),
          ],
        ),
      );
    }

    return WrAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Text(
            wrKeepCompounds(l10n.profileSetupTitle),
            style: WrTextStyles.hMedium,
          ),
          centerTitle: false,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: TextButton(
                key: const Key('profile_setup_skip_btn'),
                onPressed: () => context.go('/home'),
                child: Text(
                  wrKeepCompounds(l10n.profileSetupSkip),
                  style: TextStyle(color: WrTokens.textMuted),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: TextButton(
                key: const Key('profile_edit_save_btn'),
                onPressed: saveState.isLoading ? null : () => _save(context),
                child: saveState.isLoading
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: WrTokens.accentCoral,
                        ),
                      )
                    : Text(
                        wrKeepCompounds(l10n.profileSetupComplete),
                        style: TextStyle(
                          color: WrTokens.accentCoral,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
        body: ccAsync.isLoading || profileAsync.isLoading
            ? Center(
                child: CircularProgressIndicator(color: WrTokens.ctaBg),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: bodyContent,
              ),
      ),
    );
  }

  List<ProfileOption> _optionsWithLegacy(
    String column,
    List<ProfileOption> options,
    String? current,
    AppLocalizations l10n,
  ) {
    final trimmed = current?.trim();
    if (trimmed == null || trimmed.isEmpty) return options;
    if (options.any((o) => o.value == current)) return options;
    final label = legacyProfileOptionLabel(column, trimmed, l10n) ?? trimmed;
    return [...options, (value: current!, label: label)];
  }

  DropdownMenuItem<String> _opt(String value, String label) => DropdownMenuItem(
    value: value,
    child: Text(wrKeepCompounds(label), style: WrTextStyles.body),
  );

  static String _computeInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

// ---------------------------------------------------------------------------
// Reusable private widgets
// ---------------------------------------------------------------------------

class _EditField extends StatelessWidget {
  const _EditField({
    super.key,
    required this.controller,
    required this.label,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: WrTextStyles.body,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: WrTextStyles.body.copyWith(color: WrTokens.textMuted),
        filled: true,
        fillColor: WrTokens.bgSubtle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: WrTokens.borderControl),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: WrTokens.borderControl),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: WrTokens.accentCoralMotif),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}

class _SelectField<T> extends StatelessWidget {
  const _SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final String hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final safeValue = items.where((i) => i.value == value).length == 1
        ? value
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wrKeepCompounds(label),
          style: WrTextStyles.body.copyWith(
            color: WrTokens.textMuted,
            fontSize: 13.5,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: WrTokens.bgSubtle,
            border: Border.all(color: WrTokens.borderControl),
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              isExpanded: true,
              value: safeValue,
              hint: Text(
                wrKeepCompounds(hint),
                style: WrTextStyles.body.copyWith(color: WrTokens.textMuted),
              ),
              items: items,
              onChanged: onChanged,
              style: WrTextStyles.body,
              icon: Icon(
                Icons.keyboard_arrow_down,
                color: WrTokens.textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Helper widget — initials fallback inside avatar circle
// ---------------------------------------------------------------------------

class _InitialsCircle extends StatelessWidget {
  const _InitialsCircle({required this.initials});
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: WrTokens.accentNavySoft,
      alignment: Alignment.center,
      child: Text(
        wrKeepCompounds(initials),
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: WrTokens.textTitle,
        ),
      ),
    );
  }
}
