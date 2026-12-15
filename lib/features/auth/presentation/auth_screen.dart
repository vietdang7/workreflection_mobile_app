import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/data/seed_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../onboarding/onboarding_state.dart' show onboardingCheckinProvider;
import '../../onboarding/presentation/wr_logo.dart';
import '../../wr/presentation/wr_home_screen.dart'
    show startReflectionFromCheckin;
import '../data/auth_repository.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.initialIsLogin});

  final bool? initialIsLogin;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  late bool _isLogin = widget.initialIsLogin ?? true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void didUpdateWidget(covariant AuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIsLogin != null &&
        widget.initialIsLogin != oldWidget.initialIsLogin) {
      setState(() {
        _isLogin = widget.initialIsLogin!;
        _errorMessage = null;
      });
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final repo = ref.read(authRepositoryProvider);
    final l10n = context.l10n;
    try {
      if (_isLogin) {
        await repo.signIn(_emailCtrl.text.trim(), _passwordCtrl.text);
      } else {
        await repo.signUp(
          _emailCtrl.text.trim(),
          _passwordCtrl.text,
          _nameCtrl.text.trim(),
        );
      }
      // Best-effort: ensure profile row exists and sample data is seeded.
      // Note: app.dart's auth listener also calls ensureSeeded on SIGNED_IN;
      // the seed service is idempotent so double-calls are safe.
      await ref.read(seedServiceProvider).ensureSeeded();
      if (mounted) {
        final initialCheckin = ref.read(onboardingCheckinProvider);
        if (initialCheckin != null) {
          ref.read(onboardingCheckinProvider.notifier).state = null;
          startReflectionFromCheckin(ref, initialCheckin);
          context.go('/home');
          await WidgetsBinding.instance.endOfFrame;
          if (mounted) context.push('/wr/flow/step');
        } else {
          context.go(_isLogin ? '/home' : '/profile/setup');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _friendlyAuthError(e, l10n);
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Maps raw Supabase / exception messages to friendly l10n strings.
  String _friendlyAuthError(Object e, AppLocalizations l10n) {
    final raw = e.toString().toLowerCase();
    if (raw.contains('already registered') ||
        raw.contains('already in use') ||
        raw.contains('user already exists') ||
        raw.contains('duplicate') ||
        raw.contains('unique constraint')) {
      return l10n.authErrorDuplicateEmail;
    }
    if (raw.contains('invalid login') ||
        raw.contains('invalid credentials') ||
        raw.contains('wrong password') ||
        raw.contains('invalid email or password') ||
        raw.contains('email not confirmed')) {
      return l10n.authErrorInvalidCredentials;
    }
    return l10n.authErrorGeneric;
  }

  Future<void> _showForgotPasswordDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _ForgotPasswordDialog(
        onSubmit: (String email) async {
          Navigator.of(ctx).pop();
          await _sendPasswordReset(email);
        },
        onCancel: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  Future<void> _sendPasswordReset(String email) async {
    final l10n = context.l10n;
    try {
      await ref.read(authRepositoryProvider).resetPassword(email);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.authForgotPasswordSuccess))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.authForgotPasswordError))));
      }
    }
  }

  /// Khuôn ô nhập dùng chung cho cả ba trường, để bốn ô không còn mỗi ô một
  /// dáng: cùng bo góc, cùng viền `--line`, cùng nền xám nhạt trên thẻ trắng.
  /// Nhãn vẫn là `labelText` (không tách thành [Text] riêng) — cả bộ test
  /// widget tìm ô bằng `find.widgetWithText(TextFormField, 'Email')`.
  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: WrTokens.bgSubtle,
      prefixIcon: Icon(icon, size: 20, color: WrTokens.textMuted),
      suffixIcon: suffixIcon,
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
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: WrTokens.bgApp,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: WrHeroBackdrop(
              asset: WrHeroArt.authAsset,
              alignment: const Alignment(0, -0.35),
              overlay: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  WrTokens.bgApp.withValues(alpha: 0.04),
                  WrTokens.bgApp.withValues(alpha: 0.12),
                  WrTokens.bgApp.withValues(alpha: 0.65),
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
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: WrLogo(width: 205),
                              ),
                              const SizedBox(height: 28),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 12,
                                    sigmaY: 12,
                                  ),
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
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          wrKeepCompounds(
                                            _isLogin
                                                ? l10n.authLoginTitle
                                                : l10n.authRegisterTitle,
                                          ),
                                          style: TextStyle(
                                            fontFamily: 'Lora',
                                            fontSize: 24,
                                            fontWeight: FontWeight.w600,
                                            color: WrTokens.textTitle,
                                            height: 1.32,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          wrKeepCompounds(
                                            _isLogin
                                                ? l10n.authLoginSubtitle
                                                : l10n.authRegisterSubtitle,
                                          ),
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            color: WrTokens.textSecondary,
                                            height: 1.5,
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        // Name field (register only)
                                        if (!_isLogin) ...[
                                          TextFormField(
                                            controller: _nameCtrl,
                                            textInputAction:
                                                TextInputAction.next,
                                            decoration: _fieldDecoration(
                                              label: l10n.authNameLabel,
                                              icon: Icons.person_outline,
                                            ),
                                            validator: (v) =>
                                                (v == null || v.trim().isEmpty)
                                                ? l10n.authValidatorName
                                                : null,
                                          ),
                                          const SizedBox(height: 12),
                                        ],

                                        // Email field
                                        TextFormField(
                                          controller: _emailCtrl,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          decoration: _fieldDecoration(
                                            label: l10n.authEmailLabel,
                                            icon: Icons.mail_outline,
                                          ),
                                          validator: (v) {
                                            if (v == null || v.trim().isEmpty) {
                                              return l10n.authValidatorEmail;
                                            }
                                            if (!v.trim().contains('@')) {
                                              return l10n
                                                  .authValidatorEmailFormat;
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 12),

                                        // Password field
                                        TextFormField(
                                          controller: _passwordCtrl,
                                          obscureText: _obscurePassword,
                                          textInputAction: TextInputAction.done,
                                          onFieldSubmitted: (_) {
                                            if (!_isLoading) _submit();
                                          },
                                          decoration: _fieldDecoration(
                                            label: l10n.authPasswordLabel,
                                            icon: Icons.lock_outline,
                                            suffixIcon: IconButton(
                                              key: const Key(
                                                'auth_password_toggle',
                                              ),
                                              icon: Icon(
                                                _obscurePassword
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                          .visibility_off_outlined,
                                                size: 20,
                                                color: WrTokens.textMuted,
                                              ),
                                              tooltip: _obscurePassword
                                                  ? l10n.authPasswordShow
                                                  : l10n.authPasswordHide,
                                              onPressed: () => setState(
                                                () => _obscurePassword =
                                                    !_obscurePassword,
                                              ),
                                            ),
                                          ),
                                          validator: (v) {
                                            if (v == null || v.isEmpty) {
                                              return l10n.authValidatorPassword;
                                            }
                                            if (v.length < 6) {
                                              return l10n
                                                  .authValidatorPasswordMinLength;
                                            }
                                            return null;
                                          },
                                        ),

                                        // Forgot password link (login mode only)
                                        if (_isLogin)
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: TextButton(
                                              key: const Key(
                                                'auth_forgot_password_btn',
                                              ),
                                              style: TextButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 8,
                                                    ),
                                                minimumSize: const Size(0, 36),
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                              ),
                                              onPressed: () =>
                                                  _showForgotPasswordDialog(
                                                    context,
                                                  ),
                                              child: Text(
                                                wrKeepCompounds(
                                                  l10n.authForgotPassword,
                                                ),
                                                style: TextStyle(
                                                  color: WrTokens.accentCoral,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),

                                        // Inline error
                                        if (_errorMessage != null) ...[
                                          SizedBox(height: _isLogin ? 8 : 16),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: WrTokens.destructive
                                                  .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Icon(
                                                  Icons.error_outline,
                                                  size: 18,
                                                  color: WrTokens.destructive,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    wrKeepCompounds(
                                                      _errorMessage!,
                                                    ),
                                                    style: TextStyle(
                                                      color:
                                                          WrTokens.destructive,
                                                      fontSize: 14.5,
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],

                                        SizedBox(
                                          height:
                                              _isLogin && _errorMessage == null
                                              ? 12
                                              : 20,
                                        ),

                                        // Submit button
                                        WrPillButton(
                                          label: _isLogin
                                              ? l10n.authLoginBtn
                                              : l10n.authRegisterBtn,
                                          onPressed: _isLoading
                                              ? null
                                              : _submit,
                                          variant: WrPillVariant.coral,
                                          isLoading: _isLoading,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Mode switch card
                              Container(
                                decoration: BoxDecoration(
                                  color: WrTokens.authGlassSoft,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: WrTokens.borderControl,
                                  ),
                                ),
                                child: TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _isLogin = !_isLogin;
                                      _errorMessage = null;
                                    });
                                  },
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                      horizontal: 16,
                                    ),
                                  ),
                                  child: Text(
                                    wrKeepCompounds(
                                      _isLogin
                                          ? l10n.authSwitchToRegister
                                          : l10n.authSwitchToLogin,
                                    ),
                                    style: TextStyle(
                                      color: WrTokens.accentNavy,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              // Đăng nhập Google tạm gỡ khỏi UI (chưa xử lý
                              // deep-link OAuth). authRepository.signInWithGoogle()
                              // vẫn giữ nguyên để bật lại sau.
                            ],
                          ),
                        ),
                      ),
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
}

// ---------------------------------------------------------------------------
// Self-contained forgot-password dialog (owns its own controller lifecycle)
// ---------------------------------------------------------------------------

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.onSubmit, required this.onCancel});

  final void Function(String email) onSubmit;
  final VoidCallback onCancel;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onSubmit(_emailCtrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(wrKeepCompounds(l10n.authForgotPasswordDialogTitle)),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('auth_forgot_password_email_field'),
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: l10n.authEmailLabel,
            hintText: l10n.authForgotPasswordDialogHint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return l10n.authValidatorEmail;
            if (!v.contains('@')) {
              return l10n.authForgotPasswordErrorInvalidEmail;
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(onPressed: widget.onCancel, child: Text(wrKeepCompounds(l10n.commonCancel))),
        TextButton(
          key: const Key('auth_forgot_password_submit'),
          onPressed: _submit,
          child: Text(
            wrKeepCompounds(l10n.authForgotPasswordSubmit),
            style: TextStyle(color: WrTokens.accentCoral),
          ),
        ),
      ],
    );
  }
}
