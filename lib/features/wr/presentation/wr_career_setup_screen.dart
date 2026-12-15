// Thiết lập hồ sơ — 3 bước: vai trò · mục tiêu · trăn trở.
//
// Spec: giao-dien-ho-tro.jsx — CareerSetupScreen.
//   • 3 dot chỉ tiến độ, nền navy
//   • chọn 1 lựa chọn → tự động sang bước sau sau ~300ms
//   • mỗi bước đều bỏ qua được ("Bỏ qua bước này" / "Bỏ qua, vào app")
//   • kết thúc ghi {current_role, career_goal, current_challenge}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_career_profile.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_app_background.dart';
import '../../../core/widgets/wr_option_row.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_step_bars.dart';
import '../wr_providers.dart';

class WrCareerSetupScreen extends ConsumerStatefulWidget {
  const WrCareerSetupScreen({super.key, this.onDone});

  /// Điều hướng sau khi hoàn tất. Mặc định quay lại màn hình trước
  /// (fallback `/home` khi không pop được).
  final VoidCallback? onDone;

  @override
  ConsumerState<WrCareerSetupScreen> createState() =>
      _WrCareerSetupScreenState();
}

class _WrCareerSetupScreenState extends ConsumerState<WrCareerSetupScreen> {
  int _step = 0; // 0..2
  String? _role;
  String? _goal;
  String? _challenge;
  bool _saving = false;
  String? _errorMsg;

  static List<(String, String)> get _questions => <(String, String)>[
    (
      tr('Vai trò hiện tại của bạn là gì?', 'What is your current role?'),
      tr(
        'Điều này giúp WorkReflection hiểu rõ hơn về bối cảnh công việc của bạn.',
        'This helps WorkReflection understand the context you work in.',
      ),
    ),
    (
      tr(
        'Điều bạn đang quan tâm nhất trong sự nghiệp hiện tại?',
        'What matters most to you in your career right now?',
      ),
      tr(
        'Bạn có thể thay đổi bất cứ lúc nào.',
        'You can change this any time.',
      ),
    ),
    (
      tr(
        'Điều khiến bạn trăn trở nhất gần đây?',
        'What has been weighing on you lately?',
      ),
      tr(
        'Không có câu trả lời đúng hay sai.',
        'There is no right or wrong answer.',
      ),
    ),
  ];

  List<String> get _options => switch (_step) {
    0 => kCareerRoleOptions,
    1 => kCareerGoalOptions,
    _ => kCareerChallengeOptions,
  };

  String? get _selected => switch (_step) {
    0 => _role,
    1 => _goal,
    _ => _challenge,
  };

  void _select(String value) {
    setState(() {
      switch (_step) {
        case 0:
          _role = value;
        case 1:
          _goal = value;
        default:
          _challenge = value;
      }
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _advance();
    });
  }

  void _advance() {
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _errorMsg = null;
    });
    final snapshot = CareerSnapshot(
      currentRole: _role,
      careerGoal: _goal,
      currentChallenge: _challenge,
    );
    try {
      if (!snapshot.isEmpty) {
        await ref.read(wrRepositoryProvider).saveCareerSnapshot(snapshot);
        ref.invalidate(wrCareerSnapshotProvider);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = tr(
          'Chưa lưu được hồ sơ. Bạn có thể thử lại sau.',
          'Could not save your profile. You can try again later.',
        );
      });
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (widget.onDone != null) {
      widget.onDone!();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (question, subtitle) = _questions[_step];
    return WrAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: WrStepBars(
                  completedCount: _step + 1,
                  totalSteps: 3,
                  activeColor: WrTokens.ctaBg,
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WrEyebrow(
                      tr(
                        'Thiết lập hồ sơ · ${_step + 1}/3',
                        'Setting up · ${_step + 1}/3',
                      ),
                    ),
                    const SizedBox(height: 8),
                    WrParagraph(
                      question,
                      style: TextStyle(
                        fontFamily: 'Lora',
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: WrTokens.textTitle,
                      ),
                      textAlign: TextAlign.start,
                    ),
                    const SizedBox(height: 6),
                    WrParagraph(
                      subtitle,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.55,
                        color: WrTokens.textSecondary,
                      ),
                    ),
                    if (_errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        wrKeepCompounds(_errorMsg!),
                        style: TextStyle(
                          fontSize: 13,
                          color: WrTokens.destructive,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Options
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  itemCount: _options.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final opt = _options[i];
                    final selected = _selected == opt;
                    return WrOptionRow(
                      title: opt,
                      selected: selected,
                      onTap: _saving ? null : () => _select(opt),
                      trailing: selected
                          ? Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: WrTokens.accentAquaText,
                            )
                          : null,
                    );
                  },
                ),
              ),

              // Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _saving ? null : _advance,
                    child: Text(
                      wrKeepCompounds(
                        _step < 2
                            ? tr('Bỏ qua bước này', 'Skip this step')
                            : tr('Bỏ qua, vào app', 'Skip, go to the app'),
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
