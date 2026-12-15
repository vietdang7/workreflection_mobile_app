// Khảo sát tổ chức — màn giới thiệu (tấm trượt, ảnh 40).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_title_text.dart';
import '../org_survey_providers.dart';

class WrOrgSurveyIntroScreen extends ConsumerWidget {
  const WrOrgSurveyIntroScreen({super.key});

  static List<String> get _guarantees => [
    tr(
      'Dữ liệu chỉ được dùng ở dạng tổng hợp, ẩn danh, không truy ngược về từng '
          'cá nhân.',
      'The data is only ever used pooled and anonymous, never traced back to '
          'an individual.',
    ),
    tr(
      'Hoàn toàn không ảnh hưởng đến những lần nhìn lại, phần đọc hay Dấu '
          'ấn hành trình cá nhân của bạn.',
      'It has no effect at all on your own look-backs, readings or Journey '
          'marks.',
    ),
    tr(
      'Không bắt buộc, không đổi lấy quyền lợi hay tính năng nào trong ứng dụng.',
      'Not required, and it does not buy you any benefit or feature in the app.',
    ),
    tr(
      'Có thể ngừng tham gia và xoá câu trả lời bất kỳ lúc nào, ngay ở màn kết '
          'quả.',
      'You can stop taking part and delete your answers at any time, right on '
          'the results screen.',
    ),
  ];

  void _dismiss(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (router != null) {
      router.go('/profile');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questionsAsync = ref.watch(wrOrgSurveyQuestionsProvider);
    final latest = ref.watch(wrOrgSurveyLatestProvider).valueOrNull;
    final questions = questionsAsync.valueOrNull ?? const [];

    // Số câu đọc từ bảng (+ Lĩnh vực + eNPS).
    final total = questions.isEmpty ? null : questions.length + 2;
    final bodyStyle = TextStyle(
      fontSize: 14.5,
      height: 1.6,
      color: WrTokens.textSecondary,
    );

    return Align(
      alignment: Alignment.bottomCenter,
      child: WrSheetFrame(
        label: tr('Khảo sát tổ chức', 'Organisation survey'),
        closeLabel: tr('Đóng', 'Close'),
        onClose: () => _dismiss(context),
        avoidKeyboard: true,
        scrollable: true,
        contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            WrTitleText(
              tr(
                'Bạn đang ở đâu so với mặt bằng chung?',
                'Where do you sit against the wider picture?',
              ),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 22,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: WrTokens.textTitle,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(
                '${total == null ? tr('Vài câu ngắn về đãi ngộ, phát triển, sự công bằng và mức hỗ trợ nơi bạn làm việc.', 'A few short questions about pay, growth, fairness and support where you work.') : tr('Trả lời $total câu ngắn về đãi ngộ, phát triển, sự công bằng và mức hỗ trợ nơi bạn làm việc.', 'Answer $total short questions about pay, growth, fairness and support where you work.')} '
                '${tr('Xong ngay, bạn sẽ thấy kết quả của mình so với mặt bằng chung ẩn danh của những người khác, trước khi bất kỳ ai khác thấy được điều đó.', 'As soon as you finish, you see your results against the anonymous picture of everyone else, before anyone else sees them.')}',
              ),
              key: const Key('wr_org_survey_intro_lead'),
              style: bodyStyle,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: WrTokens.accentAquaSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 16,
                    color: WrTokens.accentAquaText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      wrKeepCompounds(
                        tr(
                          'Nhận ngay: bản so sánh cá nhân sau khi hoàn tất, '
                              'khoảng 5 phút',
                          'Right away: your personal comparison once you '
                              'finish, about 5 minutes',
                        ),
                      ),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: WrTokens.accentAquaText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // --- Cam kết ẩn danh & bảo mật dữ liệu ---
            WrCard(
              color: WrTokens.bgSubtle,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Cam kết ẩn danh & bảo mật dữ liệu',
                        'Anonymity & data protection commitment',
                      ),
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final g in _guarantees)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Icon(
                              Icons.check,
                              size: 14,
                              color: WrTokens.accentAquaText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(wrKeepCompounds(g), style: bodyStyle),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Ngoài bản so sánh riêng cho bạn, câu trả lời khi gộp '
                            'cùng nhiều người khác ở dạng ẩn danh còn giúp xây '
                            'dựng dữ liệu benchmark ngành cho nghiên cứu.',
                        'Beyond your own comparison, answers pooled anonymously '
                            'help build industry benchmark data for research.',
                      ),
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.55,
                      color: WrTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (questionsAsync.hasError ||
                (questionsAsync.hasValue && questions.isEmpty))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  wrKeepCompounds(
                    tr(
                      'Chưa tải được bộ câu hỏi. Bạn thử lại sau nhé.',
                      'Could not load the questions. Please try again later.',
                    ),
                  ),
                  key: const Key('wr_org_survey_questions_error'),
                  style: TextStyle(fontSize: 14, color: WrTokens.destructive),
                ),
              ),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('wr_org_survey_start'),
                onPressed: questions.isEmpty
                    ? null
                    : () => context.push('/wr/org-survey/flow'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: WrTokens.ctaBg,
                  foregroundColor: WrTokens.ctaFg,
                  disabledBackgroundColor: WrTokens.bgSubtle,
                  disabledForegroundColor: WrTokens.textMuted,
                  minimumSize: const Size(double.infinity, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: questions.isEmpty
                          ? WrTokens.borderControl
                          : WrTokens.accentCoralMotif,
                    ),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  wrKeepCompounds(
                    questionsAsync.isLoading
                        ? tr('Đang tải…', 'Loading…')
                        : tr(
                            'Bắt đầu, khoảng 5 phút',
                            'Start, about 5 minutes',
                          ),
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const Key('wr_org_survey_later'),
                onPressed: () => _dismiss(context),
                style: OutlinedButton.styleFrom(
                  backgroundColor: WrTokens.bgSubtle,
                  foregroundColor: WrTokens.textPrimary,
                  minimumSize: const Size(double.infinity, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  side: BorderSide(color: WrTokens.borderControl),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  wrKeepCompounds(tr('Để sau', 'Maybe later')),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (latest != null) ...[
              const SizedBox(height: 8),
              TextButton(
                key: const Key('wr_org_survey_view_result'),
                onPressed: () => context.push('/wr/org-survey/result'),
                child: Text(
                  wrKeepCompounds(
                    tr(
                      'Xem lại kết quả lần trước',
                      'See your previous results',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentNavy,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
