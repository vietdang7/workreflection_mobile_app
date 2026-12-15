// Người đồng hành chiêm nghiệm · AI: màn giới thiệu, xin phép và đổi ý.
//
// Bố cục theo bản mẫu v568 (`aiIntro()`): nhãn, tiêu đề, đoạn dẫn, ba thẻ nền
// phụ "Có thể làm" / "Không làm" / "Dữ liệu của bạn", nút chính "Hiểu rồi, bắt
// đầu". Bên dưới vẫn giữ nguyên bản công bố đầy đủ (`WrAiDisclosureBody`).
//
// Bản công bố (`wr_ai_disclosure.dart`) hứa với người dùng rằng "bạn tắt lại
// bất cứ lúc nào trong Tài khoản → Xử lý dữ liệu bằng AI". Đây là chỗ đó. Hứa
// mà không có chỗ thực hiện thì lời hứa ấy là một câu nói dối nằm ngay trong
// màn xin phép.
//
// Apple cũng đọc kỹ phần này: Guideline 5.1.1(i) đòi người dùng kiểm soát được
// dữ liệu của họ, không chỉ được hỏi một lần rồi thôi.
//
// Thẻ "Dữ liệu của bạn" KHÔNG dùng câu của bản mẫu ("mặc định không đọc ghi
// chép nào, tự chọn từng ghi nhận"): app chưa có quyền đọc theo từng ghi nhận.
// Câu ở đây tóm đúng bản công bố: gửi gì, gửi cho ai, không gửi gì, tắt ở đâu.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/wr_ai_consent_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_ai_consent_sheet.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../ai_consent_providers.dart';

class WrAiConsentScreen extends ConsumerStatefulWidget {
  const WrAiConsentScreen({super.key});

  @override
  ConsumerState<WrAiConsentScreen> createState() => _WrAiConsentScreenState();
}

class _WrAiConsentScreenState extends ConsumerState<WrAiConsentScreen> {
  bool _saving = false;

  Future<bool> _toggle(bool turnOn) async {
    setState(() => _saving = true);
    final controller = ref.read(wrAiConsentControllerProvider);
    final ok = turnOn ? await controller.grant() : await controller.revoke();
    if (!mounted) return ok;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wrKeepCompounds(
            ok
                ? (turnOn
                      ? tr(
                          'Đã bật. Những phần cần AI dùng được rồi.',
                          'On. The AI features are ready to use.',
                        )
                      : tr(
                          'Đã tắt. App sẽ không gửi dữ liệu của bạn đi nữa.',
                          'Off. The app will no longer send your data anywhere.',
                        ))
                : tr(
                    'Chưa lưu được. Bạn kiểm tra mạng rồi thử lại.',
                    'Not saved. Check your connection and try again.',
                  ),
          ),
        ),
      ),
    );
    return ok;
  }

  /// "Hiểu rồi, bắt đầu": chưa bật thì bật (cùng hành động với công tắc), lưu
  /// được thì đóng; đã bật thì chỉ đóng.
  Future<void> _start(bool alreadyOn) async {
    if (!alreadyOn) {
      final ok = await _toggle(true);
      if (!ok || !mounted) return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final consent =
        ref.watch(wrAiConsentProvider).valueOrNull ?? WrAiConsent.unknown;
    final on = consent.isGranted;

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
              label: tr(
                'Người đồng hành chiêm nghiệm · AI',
                'Reflection companion · AI',
              ),
              closeLabel: tr('Đóng', 'Close'),
              onClose: () => Navigator.of(context).maybePop(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const WrCompanionIntro(),
                  const SizedBox(height: 18),
                  WrPillButton(
                    key: const Key('wr_ai_consent_start'),
                    variant: WrPillVariant.coral,
                    isLoading: _saving,
                    label: tr('Hiểu rồi, bắt đầu', "Got it, let's start"),
                    onPressed: _saving ? null : () => _start(on),
                  ),
                  const SizedBox(height: 12),
                  _StatusCard(on: on, saving: _saving, onChanged: _toggle),
                  const SizedBox(height: 24),
                  Divider(height: 1, color: WrTokens.divider),
                  const SizedBox(height: 20),
                  const WrAiDisclosureBody(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// Trạng thái hiện tại + công tắc bật/tắt (giữ nguyên hành vi cũ).
class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.on,
    required this.saving,
    required this.onChanged,
  });

  final bool on;
  final bool saving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('wr_ai_consent_status'),
      decoration: BoxDecoration(
        color: on ? WrTokens.accentAquaSoft : WrTokens.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: on ? WrTokens.accentAquaText : WrTokens.borderControl,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wrKeepCompounds(
                    tr('Xử lý dữ liệu bằng AI', 'AI data processing'),
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: WrTokens.textTitle,
                  ),
                ),
                const SizedBox(height: 2),
                WrParagraph(
                  on
                      ? tr(
                          'Đang bật. App được phép gửi dữ liệu nêu trên sang '
                              'các dịch vụ AI để xử lý.',
                          'On. The app may send the data above to AI services '
                              'for processing.',
                        )
                      : tr(
                          'Đang tắt. App không gửi dữ liệu của bạn đi đâu cả; '
                              'những phần cần AI đang ngừng hoạt động.',
                          'Off. The app does not send your data anywhere; the '
                              'AI features are switched off.',
                        ),
                  style: TextStyle(
                    fontSize: 13,
                    color: on
                        ? WrTokens.accentAquaText
                        : WrTokens.textSecondary,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            key: const Key('wr_ai_consent_switch'),
            value: on,
            onChanged: saving ? null : onChanged,
            activeThumbColor: WrTokens.accentAquaText,
          ),
        ],
      ),
    );
  }
}
