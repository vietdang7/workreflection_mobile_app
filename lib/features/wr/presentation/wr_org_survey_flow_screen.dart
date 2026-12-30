// Khảo sát tổ chức — luồng trả lời (tấm trượt, ảnh 40).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_org_survey_repository.dart';
import '../../../core/data/wr_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_my_info.dart';
import '../../../core/models/wr_org_survey.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_option_row.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_title_text.dart';
import '../../profile/profile_providers.dart';
import '../org_survey_providers.dart';

class WrOrgSurveyFlowScreen extends ConsumerStatefulWidget {
  const WrOrgSurveyFlowScreen({super.key});

  @override
  ConsumerState<WrOrgSurveyFlowScreen> createState() =>
      _WrOrgSurveyFlowScreenState();
}

class _WrOrgSurveyFlowScreenState extends ConsumerState<WrOrgSurveyFlowScreen> {
  final Map<String, int> _answers = {};
  int? _enps;
  String? _pickedIndustry;
  int _index = 0;
  bool _submitting = false;
  String? _error;

  bool get _hasAnything =>
      _answers.isNotEmpty || _enps != null || _pickedIndustry != null;

  String? get _profileIndustry {
    final v = ref.read(mobileProfileProvider).valueOrNull?.orgIndustry;
    return orgSurveyIndustryOptions().any((o) => o.value == v) ? v : null;
  }

  String? get _industry => _pickedIndustry ?? _profileIndustry;

  void _answer(String questionId, int value) {
    setState(() => _answers[questionId] = value);
    _advanceSoon();
  }

  void _answerEnps(int value) {
    setState(() => _enps = value);
    _advanceSoon();
  }

  void _advanceSoon() {
    Future.delayed(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      final total = ref.read(wrOrgSurveyQuestionsProvider).valueOrNull?.length;
      if (total == null) return;
      if (_index >= total + 1) {
        _submit();
      } else {
        setState(() => _index++);
      }
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final saved = await ref
          .read(wrOrgSurveyRepositoryProvider)
          .submit(answers: _answers, enps: _enps, industry: _industry);
      ref.invalidate(wrOrgSurveyLatestProvider);
      ref.invalidate(wrOrgSurveyBenchmarkProvider);
      await _backfillProfileIndustry();
      if (!mounted) return;
      context.pushReplacement('/wr/org-survey/result', extra: saved);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = tr(
          'Chưa gửi được câu trả lời. Bạn thử lại nhé.',
          'Could not send your answers. Please try again.',
        );
      });
    }
  }

  Future<void> _backfillProfileIndustry() async {
    final industry = _industry;
    if (industry == null) return;
    try {
      final profile = await ref.read(mobileProfileProvider.future);
      if (profile == null) return;
      if ((profile.orgIndustry ?? '').trim().isNotEmpty) return;
      await ref.read(wrRepositoryProvider).saveMyInfo({
        'org_industry': industry,
      });
      ref.invalidate(mobileProfileProvider);
    } catch (_) {
      /* best-effort */
    }
  }

  Future<void> _close() async {
    if (_hasAnything) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            wrKeepCompounds(tr('Thoát khảo sát?', 'Leave the survey?')),
          ),
          content: Text(
            wrKeepCompounds(
              tr(
                'Câu trả lời chưa được gửi đi. Thoát bây giờ là mất hết.',
                'Your answers have not been sent. Leaving now loses them all.',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(wrKeepCompounds(tr('Ở lại', 'Stay'))),
            ),
            TextButton(
              key: const Key('wr_org_survey_leave_confirm'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(wrKeepCompounds(tr('Thoát', 'Leave'))),
            ),
          ],
        ),
      );
      if (leave != true) return;
    }
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (router != null) {
      router.go('/profile');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _back() {
    if (_index == 0) {
      _close();
    } else {
      setState(() => _index--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions =
        ref.watch(wrOrgSurveyQuestionsProvider).valueOrNull ?? const [];
    ref.watch(mobileProfileProvider);

    if (questions.isEmpty) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: WrSheetFrame(
          label: tr('Khảo sát tổ chức', 'Organisation survey'),
          closeLabel: tr('Đóng', 'Close'),
          onClose: _close,
          avoidKeyboard: true,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      );
    }

    final total = questions.length + 2; // +1 Lĩnh vực, +1 câu eNPS
    final isIndustry = _index == 0;
    final isEnps = _index >= questions.length + 1;
    final stepLabel = isEnps
        ? tr(
            'CÂU $total / $total, CÂU CUỐI',
            'QUESTION $total / $total, THE LAST ONE',
          )
        : tr('CÂU ${_index + 1} / $total', 'QUESTION ${_index + 1} / $total');

    return Align(
      alignment: Alignment.bottomCenter,
      child: WrSheetFrame(
        showCloseButton: false,
        avoidKeyboard: true,
        scrollable: true,
        contentPadding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _TopBar(
              stepLabel: stepLabel,
              progress: (_index + 1) / total,
              onClose: _submitting ? null : _close,
            ),
            const SizedBox(height: 18),
            if (isIndustry)
              _IndustryStep(
                selected: _industry,
                onChanged: (v) => setState(() => _pickedIndustry = v),
                onNext: () => setState(() => _index++),
              )
            else if (isEnps)
              _EnpsStep(
                selected: _enps,
                onSelect: _submitting ? null : _answerEnps,
              )
            else
              _ScaleStep(
                question: questions[_index - 1],
                selected: _answers[questions[_index - 1].id],
                onSelect: _submitting
                    ? null
                    : (v) => _answer(questions[_index - 1].id, v),
              ),
            if (_index > 0 && !_submitting) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('wr_org_survey_back'),
                  onPressed: _back,
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    size: 18,
                    color: WrTokens.accentNavy,
                  ),
                  label: Text(
                    wrKeepCompounds(tr('Câu trước', 'Previous')),
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.accentNavy,
                    ),
                  ),
                ),
              ),
            ] else
              // Giữ Key('wr_org_survey_back') khi ở bước 0 nếu caller cần hoặc ẩn nhẹ.
              const SizedBox.shrink(),
            if (_submitting)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: Text(
                    wrKeepCompounds(tr('Đang gửi…', 'Sending…')),
                    style: TextStyle(
                      fontSize: 14,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    Text(
                      wrKeepCompounds(_error!),
                      key: const Key('wr_org_survey_submit_error'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: WrTokens.destructive,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      key: const Key('wr_org_survey_retry'),
                      onPressed: _submit,
                      child: Text(
                        wrKeepCompounds(tr('Gửi lại', 'Send again')),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: WrTokens.accentNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.stepLabel,
    required this.progress,
    required this.onClose,
  });

  final String stepLabel;
  final double progress;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                wrKeepCompounds(stepLabel),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.textSecondary,
                ),
              ),
            ),
            GestureDetector(
              key: const Key('wr_org_survey_close'),
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text(
                  wrKeepCompounds(tr('Đóng', 'Close')),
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
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            key: const Key('wr_org_survey_progress'),
            value: progress.clamp(0.0, 1.0),
            minHeight: 4,
            backgroundColor: WrTokens.bgSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(WrTokens.ctaBg),
          ),
        ),
      ],
    );
  }
}

/// Bước 0: lĩnh vực làm việc, 8 mã của `orgSurveyIndustryOptions()`.
class _IndustryStep extends StatelessWidget {
  const _IndustryStep({
    required this.selected,
    required this.onChanged,
    required this.onNext,
  });

  final String? selected;
  final ValueChanged<String?> onChanged;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        WrTitleText(
          tr(
            'Bạn đang làm việc trong lĩnh vực nào?',
            'Which field do you work in?',
          ),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 20,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
          ),
        ),
        const SizedBox(height: 18),
        KeyedSubtree(
          key: const Key('wr_org_survey_industry'),
          child: DropdownButtonFormField<String>(
            key: ValueKey(selected),
            initialValue: selected,
            isExpanded: true,
            dropdownColor: WrTokens.bgCard,
            style: TextStyle(fontSize: 15, color: WrTokens.textPrimary),
            hint: Text(
              wrKeepCompounds(tr('Chọn lĩnh vực', 'Choose a field')),
              style: TextStyle(color: WrTokens.textMuted),
            ),
            decoration: InputDecoration(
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
                borderSide: BorderSide(color: WrTokens.accentNavy, width: 1.5),
              ),
            ),
            items: [
              for (final o in orgSurveyIndustryOptions())
                DropdownMenuItem(
                  value: o.value,
                  child: Text(wrKeepCompounds(o.label)),
                ),
            ],
            onChanged: onChanged,
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            key: const Key('wr_org_survey_industry_next'),
            onPressed: selected == null ? null : onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: WrTokens.ctaBg,
              foregroundColor: WrTokens.ctaFg,
              disabledBackgroundColor: WrTokens.bgSubtle,
              disabledForegroundColor: WrTokens.textMuted,
              minimumSize: const Size(double.infinity, 48),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: selected == null
                      ? WrTokens.borderControl
                      : WrTokens.accentCoralMotif,
                ),
              ),
              elevation: 0,
            ),
            child: Text(
              wrKeepCompounds(tr('Tiếp tục', 'Continue')),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

/// 12 câu thang 5 mức hài lòng.
class _ScaleStep extends StatelessWidget {
  const _ScaleStep({
    required this.question,
    required this.selected,
    required this.onSelect,
  });

  final OrgSurveyQuestion question;
  final int? selected;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        WrTitleText(
          question.displayText,
          key: const Key('wr_org_survey_question_text'),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 20,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
          ),
        ),
        const SizedBox(height: 18),
        for (final (i, label) in kOrgSurveyScale.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          _Option(
            key: Key('wr_org_survey_option_$i'),
            label: label,
            selected: selected == i,
            onTap: onSelect == null ? null : () => onSelect!(i),
          ),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return WrOptionRow(
      title: label,
      selected: selected,
      onTap: onTap,
    );
  }
}

/// Câu cuối: eNPS 0..10.
class _EnpsStep extends StatelessWidget {
  const _EnpsStep({required this.selected, required this.onSelect});

  final int? selected;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        WrTitleText(
          tr(
            'Trên thang từ 0 đến 10, bạn sẽ giới thiệu nơi mình đang làm việc cho '
                'bạn bè hoặc người quen ở mức nào?',
            'On a scale of 0 to 10, how likely are you to recommend where you work '
                'to a friend or someone you know?',
          ),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 20,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          wrKeepCompounds(
            tr(
              '0 là chắc chắn không, 10 là chắc chắn có.',
              '0 is definitely not, 10 is definitely yes.',
            ),
          ),
          style: TextStyle(fontSize: 14, color: WrTokens.textSecondary),
        ),
        const SizedBox(height: 18),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 6,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (var n = 0; n <= kEnpsMaxScore; n++)
              Semantics(
                button: true,
                selected: selected == n,
                child: InkWell(
                  key: Key('wr_org_survey_enps_$n'),
                  onTap: onSelect == null ? null : () => onSelect!(n),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: selected == n
                          ? WrTokens.accentAquaSoft
                          : WrTokens.bgCard,
                      border: Border.all(
                        width: 1.2,
                        color: selected == n
                            ? WrTokens.accentAquaText
                            : WrTokens.borderControl,
                      ),
                    ),
                    child: Text(
                      wrKeepCompounds('$n'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: WrTokens.textTitle,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
