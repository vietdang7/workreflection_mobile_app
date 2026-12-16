// Khách tạo tài khoản bằng Email để giữ hành trình.
//
// Không gọi `signUp`: tạo một user MỚI thì mọi thứ khách đã ghi nằm lại ở user
// ẩn danh cũ. Ở đây gắn email + mật khẩu vào chính user khách
// (`AuthRepository.attachEmail`), nên dữ liệu ở nguyên chỗ.
//
// Dòng điều khoản nằm ngay trên nút tạo tài khoản — mockup v47 chuyển nó từ
// Onboarding sang đây ("nó thuộc về màn ĐĂNG KÝ TÀI KHOẢN").

import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_back_circle.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../onboarding/presentation/wr_logo.dart';
import '../../wr/presentation/wr_paywall_screen.dart'
    show kAppleStandardEulaUrl, kPrivacyPolicyUrl;
import '../data/auth_repository.dart';
import '../guest_session.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

class WrSaveAccountScreen extends ConsumerStatefulWidget {
  const WrSaveAccountScreen({super.key});

  @override
  ConsumerState<WrSaveAccountScreen> createState() =>
      _WrSaveAccountScreenState();
}

class _WrSaveAccountScreenState extends ConsumerState<WrSaveAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  /// Email đã gửi đi nhưng còn chờ người dùng bấm link xác nhận.
  String? _pendingEmail;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final email = _emailCtrl.text.trim();
    try {
      final active = await ref
          .read(authRepositoryProvider)
          .attachEmail(email, _passwordCtrl.text, _nameCtrl.text.trim());
      if (!mounted) return;
      markGuestSaved(ref);
      if (!active) {
        setState(() => _pendingEmail = email);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('wr_save_account_done'),
          backgroundColor: WrTokens.textPrimary,
          behavior: SnackBarBehavior.floating,
          content: Text(
            wrKeepCompounds(tr('Đã lưu hành trình của bạn', 'Your journey is saved')),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: WrTokens.bgApp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    } catch (e) {
      if (mounted) setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(Object e) {
    final raw = e.toString().toLowerCase();
    if (raw.contains('already') ||
        raw.contains('exists') ||
        raw.contains('duplicate') ||
        raw.contains('unique')) {
      return tr(
        'Email này đã có tài khoản. Bạn có thể đăng nhập bằng tài khoản đó, '
            'nhưng hành trình đang ghi ở đây sẽ không đi theo.',
        'This email already has an account. You can sign in with it, but '
            'the journey recorded here will not come along.',
      );
    }
    if (raw.contains('password')) {
      return tr(
        'Mật khẩu chưa đạt yêu cầu. Hãy dùng ít nhất 6 ký tự.',
        'The password is too weak. Use at least 6 characters.',
      );
    }
    return tr(
      'Chưa lưu được. Kiểm tra kết nối rồi thử lại.',
      'Could not save. Check your connection and try again.',
    );
  }

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: WrTokens.bgSubtle,
      prefixIcon: Icon(icon, size: 20, color: WrTokens.textMuted),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      labelStyle: TextStyle(color: WrTokens.textSecondary, fontSize: 15),
      floatingLabelStyle: TextStyle(
        color: WrTokens.accentNavy,
        fontWeight: FontWeight.w600,
      ),
      border: border(WrTokens.borderControl, 1),
      enabledBorder: border(WrTokens.borderControl, 1),
      focusedBorder: border(WrTokens.accentNavy, 1.6),
      errorBorder: border(WrTokens.destructive, 1),
      focusedErrorBorder: border(WrTokens.destructive, 1.6),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = GoRouter.maybeOf(context)?.canPop() ?? false;
    return Scaffold(
      backgroundColor: WrTokens.bgApp,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.sizeOf(context).height * 0.68,
            child: WrHeroBackdrop(
              asset: WrHeroArt.authAsset,
              alignment: const Alignment(0, -0.35),
              overlay: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  WrTokens.bgApp.withValues(alpha: 0.04),
                  WrTokens.bgApp.withValues(alpha: 0.14),
                  WrTokens.bgApp.withValues(alpha: 0.7),
                  WrTokens.bgApp,
                ],
                stops: const [0, 0.45, 0.80, 1],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 38,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const WrLogo(width: 195),
                            if (canPop)
                              GestureDetector(
                                onTap: () => context.pop(),
                                child: const WrNavCircle.close(),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: WrTokens.authGlass,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: WrTokens.borderControl,
                                ),
                                boxShadow: WrTokens.shadowCard,
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                22,
                                20,
                                22,
                              ),
                              child: _pendingEmail != null
                                  ? _pendingView()
                                  : _form(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(String eyebrow, String title, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wrKeepCompounds(eyebrow.toUpperCase()),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: WrTokens.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          wrKeepCompounds(title),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 23,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.32,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          wrKeepCompounds(body),
          style: TextStyle(
            fontSize: 14.5,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _pendingView() {
    return Column(
      key: const Key('wr_save_account_pending'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(
          tr('Gần xong', 'Almost done'),
          tr('Kiểm tra hộp thư của bạn', 'Check your inbox'),
          tr(
            'Chúng tôi đã gửi một liên kết xác nhận tới $_pendingEmail. Bấm '
                'vào đó là hành trình được lưu. Trong lúc chờ, bạn vẫn dùng '
                'app bình thường.',
            'We sent a confirmation link to $_pendingEmail. Tap it and your '
                'journey is saved. Meanwhile you can keep using the app.',
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/home'),
            style: _primaryStyle,
            child: Text(
              wrKeepCompounds(tr('Quay lại', 'Back')),
              style: _primaryLabelStyle,
            ),
          ),
        ),
      ],
    );
  }

  static const _primaryLabelStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  ButtonStyle get _primaryStyle => FilledButton.styleFrom(
    backgroundColor: WrTokens.ctaBg,
    foregroundColor: WrTokens.ctaFg,
    minimumSize: const Size(double.infinity, 48),
    padding: const EdgeInsets.symmetric(vertical: 14),
    side: BorderSide(color: WrTokens.accentCoralMotif),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );

  Widget _form() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(
            tr('Lưu hành trình', 'Save your journey'),
            tr('Tạo tài khoản bằng email', 'Create an account with email'),
            tr(
              'Mọi điều bạn đã ghi lại được giữ nguyên trong tài khoản này.',
              'Everything you have recorded stays with this account.',
            ),
          ),
          TextFormField(
            key: const Key('wr_save_name'),
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: _decoration(
              tr('Tên của bạn', 'Your name'),
              Icons.person_outline_rounded,
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? tr('Nhập tên để app gọi bạn', 'Enter a name')
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('wr_save_email'),
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: _decoration('Email', Icons.mail_outline_rounded),
            validator: (v) {
              final t = v?.trim() ?? '';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                return tr('Email chưa đúng', 'Invalid email');
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('wr_save_password'),
            controller: _passwordCtrl,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _busy ? null : _submit(),
            decoration: _decoration(
              tr('Mật khẩu', 'Password'),
              Icons.lock_outline_rounded,
              suffix: IconButton(
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: WrTokens.textMuted,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) => (v ?? '').length < 6
                ? tr('Ít nhất 6 ký tự', 'At least 6 characters')
                : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              wrKeepCompounds(_error!),
              key: const Key('wr_save_account_error'),
              style: TextStyle(
                fontSize: 13.5,
                color: WrTokens.destructive,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 16),
          const _LegalLine(key: Key('wr_save_account_legal')),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('wr_save_account_submit'),
              onPressed: _busy ? null : _submit,
              style: _primaryStyle,
              child: _busy
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WrTokens.ctaFg,
                      ),
                    )
                  : Text(
                      wrKeepCompounds(tr('Tạo tài khoản', 'Create account')),
                      style: _primaryLabelStyle,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Bằng việc tiếp tục, bạn đồng ý với Điều khoản sử dụng và Chính sách dữ
/// liệu của WorkReflection." — hai cụm gạch chân bấm mở được, như mockup.
///
/// Dùng cùng hai đường dẫn đã khai với App Store ở màn Premium.
class _LegalLine extends StatefulWidget {
  const _LegalLine({super.key});

  @override
  State<_LegalLine> createState() => _LegalLineState();
}

class _LegalLineState extends State<_LegalLine> {
  late final _terms = TapGestureRecognizer()
    ..onTap = () => _open(kAppleStandardEulaUrl);
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => _open(kPrivacyPolicyUrl);

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      // Không mở được trình duyệt thì thôi; dòng chữ vẫn đọc được.
    }
  }

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontSize: 12.5,
      color: WrTokens.textMuted,
      height: 1.5,
    );
    const link = TextStyle(decoration: TextDecoration.underline);
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(
            text: tr(
              'Bằng việc tiếp tục, bạn đồng ý với ',
              'By continuing, you agree to the ',
            ),
          ),
          TextSpan(
            text: tr('Điều khoản sử dụng', 'Terms of Use'),
            style: link,
            recognizer: _terms,
          ),
          TextSpan(text: tr(' và ', ' and ')),
          TextSpan(
            text: tr('Chính sách dữ liệu', 'Data Policy'),
            style: link,
            recognizer: _privacy,
          ),
          TextSpan(text: tr(' của WorkReflection.', ' of WorkReflection.')),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
