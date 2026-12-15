import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/wr/ai_consent_providers.dart';
import '../l10n/wr_tr.dart';
import '../logic/wr_ai_disclosure.dart';
import '../theme/wr_tokens.dart';
import 'wr_paragraph.dart';

/// Kết quả người dùng chọn.
enum WrAiConsentChoice { granted, declined }

/// Mở màn xin phép và trả về lựa chọn.
///
/// [companion] true khi mở từ Người đồng hành (trò chuyện): đầu tấm có phần
/// giới thiệu theo bản mẫu v568 (`aiIntro()`). Các lối vào khác (đọc thành
/// tiếng, đọc JD, báo cáo khảo sát…) giữ tiêu đề chung.
Future<WrAiConsentChoice?> showWrAiConsentSheet(
  BuildContext context, {
  bool companion = false,
}) {
  return showModalBottomSheet<WrAiConsentChoice>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    barrierColor: WrTokens.sheetBarrier,
    backgroundColor: Colors.transparent,
    builder: (_) => _ConsentSheet(companion: companion),
  );
}

Future<bool> ensureAiConsent(
  BuildContext context,
  WidgetRef ref, {
  bool companion = false,
}) async {
  final consent = await ref.read(wrAiConsentProvider.future);
  if (consent.isGranted) return true;
  if (consent.hasAnswered) return false;
  if (!context.mounted) return false;

  final choice = await showWrAiConsentSheet(context, companion: companion);
  return choice == WrAiConsentChoice.granted;
}

Future<void> openAiPrivacyUrl(BuildContext context, String url) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wrKeepCompounds(
            tr('Không mở được trang này.', 'Could not open this page.'),
          ),
        ),
      ),
    );
  }
}

class _ConsentSheet extends ConsumerStatefulWidget {
  const _ConsentSheet({this.companion = false});

  final bool companion;

  @override
  ConsumerState<_ConsentSheet> createState() => _ConsentSheetState();
}

class _ConsentSheetState extends ConsumerState<_ConsentSheet> {
  bool _saving = false;

  Future<void> _answer(bool grant) async {
    setState(() => _saving = true);
    final controller = ref.read(wrAiConsentControllerProvider);
    final ok = grant ? await controller.grant() : await controller.revoke();
    if (!mounted) return;
    setState(() => _saving = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wrKeepCompounds(
              tr(
                'Chưa lưu được lựa chọn. Bạn kiểm tra mạng rồi thử lại.',
                'Your choice was not saved. Check your connection and try again.',
              ),
            ),
          ),
        ),
      );
      return;
    }

    Navigator.of(
      context,
    ).pop(grant ? WrAiConsentChoice.granted : WrAiConsentChoice.declined);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: WrTokens.bgCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: WrTokens.borderControl,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  wrKeepCompounds(
                    widget.companion
                        ? tr(
                            'Người đồng hành chiêm nghiệm · AI',
                            'Reflection companion · AI',
                          )
                        : tr('Xử lý dữ liệu bằng AI', 'AI data processing'),
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                children: [
                  if (widget.companion) ...[
                    const WrCompanionIntro(),
                    const SizedBox(height: 22),
                    Divider(height: 1, color: WrTokens.divider),
                    const SizedBox(height: 20),
                  ],
                  const WrAiDisclosureBody(),
                ],
              ),
            ),
            _Actions(
              saving: _saving,
              onAnswer: _answer,
              acceptLabel: widget.companion
                  ? tr('Hiểu rồi, bắt đầu', "Got it, let's start")
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.saving,
    required this.onAnswer,
    this.acceptLabel,
  });

  final bool saving;
  final String? acceptLabel;
  final Future<void> Function(bool grant) onAnswer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        border: Border(top: BorderSide(color: WrTokens.divider)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('wr_ai_consent_accept'),
              onPressed: saving ? null : () => onAnswer(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: WrTokens.ctaBg,
                foregroundColor: WrTokens.ctaFg,
                minimumSize: const Size(double.infinity, 48),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: WrTokens.accentCoralMotif),
                ),
                elevation: 0,
              ),
              child: Text(
                wrKeepCompounds(
                  saving
                      ? tr('Đang lưu…', 'Saving…')
                      : acceptLabel ??
                            tr(
                              'Bật phần đọc hiểu bằng AI',
                              'Turn on AI understanding',
                            ),
                ),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const Key('wr_ai_consent_decline'),
              onPressed: saving ? null : () => onAnswer(false),
              style: OutlinedButton.styleFrom(
                backgroundColor: WrTokens.bgSubtle,
                foregroundColor: WrTokens.textPrimary,
                minimumSize: const Size(double.infinity, 48),
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: BorderSide(color: WrTokens.borderControl),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                wrKeepCompounds(tr('Để sau', 'Not now')),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Phần nội dung công bố, tách riêng để màn Tài khoản dùng lại nguyên văn.
class WrAiDisclosureBody extends StatelessWidget {
  const WrAiDisclosureBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Phần đọc hiểu bằng AI hoạt động như thế nào',
              'How AI understanding works in WorkReflection',
            ),
          ),
          key: const Key('wr_ai_consent_title'),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          wrKeepCompounds(
            tr(
              'WorkReflection dùng AI ở một vài chỗ để đồng hành cùng bạn:',
              'WorkReflection uses AI in a few places to accompany you:',
            ),
          ),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: WrTokens.textPrimary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        _OverviewFeatureCard(
          title: tr('Người đồng hành', 'Companion'),
          desc: tr(
            'Trò chuyện cùng bạn về hành trình nhìn lại.',
            'Chat with you about your reflection journey.',
          ),
        ),
        const SizedBox(height: 8),
        _OverviewFeatureCard(
          title: tr(
            'Diễn biến trong tab Hành trình',
            'Your story in Journey tab',
          ),
          desc: tr(
            'Đọc lại nhiều lần nhìn lại của bạn để viết bản tổng kết một chặng.',
            'Reflect on your look-backs to summarize a period.',
          ),
        ),
        const SizedBox(height: 8),
        _OverviewFeatureCard(
          title: tr('Bối cảnh công việc', 'Work context'),
          desc: tr(
            'Đọc bản mô tả công việc (JD) hoặc hồ sơ năng lực (CV) bạn tải lên để hiểu vai trò của bạn.',
            'Read the job description (JD) or resume (CV) you upload to understand your role.',
          ),
        ),
        const SizedBox(height: 12),
        Text(
          wrKeepCompounds(
            tr(
              'Ba phần này gửi nội dung tới DeepSeek, một mô hình ngôn ngữ của bên thứ ba.',
              'These three parts send content to DeepSeek, a third-party language model.',
            ),
          ),
          style: TextStyle(
            fontSize: 13,
            color: WrTokens.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: WrTokens.accentAquaSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: WrTokens.accentAqua.withValues(alpha: 0.35),
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                wrKeepCompounds(
                  tr('ĐIỀU BẠN NÊN BIẾT', 'WHAT YOU SHOULD KNOW'),
                ),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: WrTokens.accentAquaText,
                ),
              ),
              const SizedBox(height: 12),
              _PeaceOfMindRow(
                title: tr('Nội dung được gửi', 'What is sent'),
                desc: tr(
                  'Thông tin bạn viết trong các lần nhìn lại và JD/CV. Họ tên, email, số điện thoại, địa chỉ và các dòng liên lạc cá nhân đều được xoá tự động trước khi gửi.',
                  'Information from your look-backs, JD, or CV. Names, emails, phone numbers, addresses, and contacts are automatically removed before sending.',
                ),
              ),
              const SizedBox(height: 10),
              _PeaceOfMindRow(
                title: tr('Bạn luôn là người quyết định', 'You always decide'),
                desc: tr(
                  'Mỗi điều AI đọc ra chỉ là một gợi ý. Bạn có thể đồng ý, không đồng ý, hoặc viết lại cho đúng ý mình. Phần bạn viết lại là phần duy nhất được lưu.',
                  'Everything the AI reads is just a suggestion. You can agree, disagree, or rewrite it. Only what you rewrite is saved.',
                ),
              ),
              const SizedBox(height: 10),
              _PeaceOfMindRow(
                title: tr(
                  'Bật tắt lúc nào cũng được',
                  'Switch on or off anytime',
                ),
                desc: tr(
                  'Bạn có thể thay đổi trong Cài đặt tài khoản bất kỳ lúc nào.',
                  'You can change this in Account Settings at any time.',
                ),
              ),
              const SizedBox(height: 10),
              _PeaceOfMindRow(
                title: tr(
                  'Nếu bạn không chọn tính năng AI',
                  'If you do not choose AI',
                ),
                desc: tr(
                  'Chỉ ba phần kể trên tạm nghỉ, toàn bộ các tính năng khác của WorkReflection vẫn chạy đủ.',
                  'Only the three parts above pause; all other features of WorkReflection continue working fully.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _SectionTitle(tr('CHI TIẾT CÁC LUỒNG DỮ LIỆU', 'DETAILED DATA FLOWS')),
        const SizedBox(height: 8),
        for (final flow in kWrAiDataFlows) ...[
          _FlowRow(flow: flow),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
        _SectionTitle(tr('GỬI CHO AI', 'WHO IT GOES TO')),
        const SizedBox(height: 8),
        for (final r in kWrAiRecipients) ...[
          _RecipientRow(recipient: r),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        _SectionTitle(tr('KHÔNG BAO GIỜ GỬI', 'NEVER SENT')),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: WrTokens.accentAquaSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in kWrAiNeverSent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '·  ',
                        style: TextStyle(
                          fontSize: 13,
                          color: WrTokens.accentAquaText,
                        ),
                      ),
                      Expanded(
                        child: WrParagraph(
                          item,
                          style: TextStyle(
                            fontSize: 13,
                            color: WrTokens.textPrimary,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        WrParagraph(
          kWrAiRevokeNote,
          key: const Key('wr_ai_consent_revoke_note'),
          style: TextStyle(
            fontSize: 12.5,
            color: WrTokens.textMuted,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      wrKeepCompounds(text),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: WrTokens.textMuted,
      ),
    );
  }
}

class _FlowRow extends StatelessWidget {
  const _FlowRow({required this.flow});
  final WrAiDataFlow flow;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(flow.trigger),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: WrTokens.textTitle,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 5),
          WrParagraph(
            flow.data,
            style: TextStyle(
              fontSize: 13,
              color: WrTokens.textPrimary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds('→ ${flow.recipient}'),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: WrTokens.accentAquaText,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipientRow extends StatelessWidget {
  const _RecipientRow({required this.recipient});
  final WrAiRecipient recipient;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                wrKeepCompounds(recipient.name),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: WrTokens.textTitle,
                ),
              ),
              const SizedBox(height: 2),
              WrParagraph(
                recipient.role,
                style: TextStyle(
                  fontSize: 12.5,
                  color: WrTokens.textSecondary,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () => openAiPrivacyUrl(context, recipient.privacyUrl),
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              wrKeepCompounds(tr('Chính sách', 'Policy')),
              style: TextStyle(
                fontSize: 12,
                color: WrTokens.accentAquaText,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OverviewFeatureCard extends StatelessWidget {
  const _OverviewFeatureCard({required this.title, required this.desc});
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(title),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            wrKeepCompounds(desc),
            style: TextStyle(
              fontSize: 13,
              color: WrTokens.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _PeaceOfMindRow extends StatelessWidget {
  const _PeaceOfMindRow({required this.title, required this.desc});
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 15,
              color: WrTokens.accentAquaText,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                wrKeepCompounds(title),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: WrTokens.textTitle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.only(left: 21),
          child: Text(
            wrKeepCompounds(desc),
            style: TextStyle(
              fontSize: 13,
              color: WrTokens.textPrimary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

/// Phần giới thiệu Người đồng hành theo bản mẫu v568 (`aiIntro()`): tiêu đề,
/// đoạn dẫn, ba thẻ "Có thể làm" / "Không làm" / "Dữ liệu của bạn". Dùng ở màn
/// /wr/ai-consent và ở tấm xin phép khi mở từ Người đồng hành.
///
/// Thẻ "Dữ liệu của bạn" nói đúng cách app đang làm (một công tắc chung), không
/// dùng câu "tự chọn từng ghi nhận" của bản mẫu: tính năng đó đang chờ khách.
class WrCompanionIntro extends StatelessWidget {
  const WrCompanionIntro({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 4),
        WrParagraph(
          tr(
            'Một trợ lý AI để nghĩ cùng bạn',
            'An AI assistant to think things through with you',
          ),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.4,
          ),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: 6),
        WrParagraph(
          tr(
            'Người đồng hành là AI, không phải người thật, ở đây để '
                'cùng bạn gỡ rối một tình huống, nhìn lại điều đang '
                'lặp lại và chọn một bước nhỏ để thử.',
            'The companion is an AI, not a real person. It is here to '
                'help you untangle a situation, look back at what keeps '
                'repeating and choose one small step to try.',
          ),
          style: _subStyle,
        ),
        const SizedBox(height: 16),
        _IntroCard(
          title: tr('Có thể làm', 'What it can do'),
          body: tr(
            'Đặt câu hỏi giúp bạn nhìn rõ hơn · Chỉ ra điều đang lặp '
                'lại trong những tình huống bạn đã ghi · Gợi ý một '
                'phép thử nhỏ.',
            'Ask questions that help you see more clearly · Point out '
                'what keeps repeating in the situations you logged · '
                'Suggest one small experiment.',
          ),
        ),
        const SizedBox(height: 12),
        _IntroCard(
          title: tr('Không làm', 'What it does not do'),
          body: tr(
            'Không đánh giá con người bạn, không chẩn đoán, không '
                'thay thế chuyên gia tâm lý hay y tế.',
            'It does not judge who you are, does not diagnose, and '
                'does not replace a psychologist or a doctor.',
          ),
        ),
        const SizedBox(height: 12),
        _IntroCard(
          key: const Key('wr_ai_consent_data_card'),
          title: tr('Dữ liệu của bạn', 'Your data'),
          body: tr(
            'Khi bạn bật, những gì bạn viết và khai trong app được '
                'gửi sang DeepSeek để xử lý, đoạn chữ cần đọc thành '
                'tiếng gửi sang Ausynclab. Không gửi tên, email, mật '
                'khẩu hay thông tin thanh toán. Tắt lại bất cứ lúc nào '
                'ngay tại đây.',
            'When you switch it on, what you write and enter in the '
                'app is sent to DeepSeek for processing, and text to be '
                'read aloud goes to Ausynclab. Your name, email, '
                'password and payment details are never sent. Switch '
                'it off here at any time.',
          ),
        ),
      ],
    );
  }
}

TextStyle get _subStyle =>
    TextStyle(fontSize: 15, color: WrTokens.textSecondary, height: 1.55);

/// Thẻ nền phụ của bản mẫu (`.card-subtle.box`).
class _IntroCard extends StatelessWidget {
  const _IntroCard({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: WrTokens.bgSubtle,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: WrTokens.borderControl),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(title),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: WrTokens.textSecondary,
              height: 1.55,
            ),
          ),
          WrParagraph(body, style: _subStyle),
        ],
      ),
    );
  }
}
