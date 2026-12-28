// "Bạn muốn thêm chủ đề nào?" (trước là "Bạn muốn tự thêm điều gì?") — mockup v47 `screenAddPracticeTheme`.
//
// Bốn câu, đúng bốn câu của mockup (khách 06/10: không hỏi thêm gì ngoài
// script). Ba câu đầu bắt buộc, "Đã thử" thì không. Bấm "Tạo chủ đề" là ghi
// chủ đề + bốn bước (`buildUserPracticeSteps`) + ba cách, ghi danh luôn rồi mở
// màn chủ đề vừa tạo.
//
// Ba cách theo mô hình Hybrid: có quyền AI và AI trả gợi ý thì đi qua
// `mergeAiMentorOptions`; chưa có AI hoặc AI không trả gì thì lấy bộ lựa chọn
// đã duyệt từ `options-cell1.json` qua `practiceOptionsFromCell1` (hoặc để rỗng
// nếu chưa nạp xong asset để `step3OptionsFor`/`choicesOptionsFor` nạp lại).
// Tạo chủ đề không bao giờ hỏng vì AI.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_content_repository.dart';
import '../../../core/data/wr_intelligence_repository.dart';
import '../../../core/data/wr_practice_suggest_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_career_memory_rules.dart' show kThemeBehavior;
import '../../../core/logic/wr_flow_error.dart';
import '../../../core/logic/wr_gap_matrix.dart' show WrPracticeOptions;
import '../../../core/logic/wr_practice_v47.dart';
import '../../../core/logic/wr_story_practice.dart' show themeName;
import '../../../core/logic/wr_ui_copy.dart' show kWrPillarNames;
import '../../../core/models/wr_content.dart' show CareerMemoryEvent;
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_ai_consent_sheet.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_voice_field.dart';
import '../growth_providers.dart';
import '../wr_providers.dart';

class WrAddPracticeThemeScreen extends ConsumerStatefulWidget {
  const WrAddPracticeThemeScreen({super.key});

  @override
  ConsumerState<WrAddPracticeThemeScreen> createState() =>
      _WrAddPracticeThemeScreenState();
}

class _WrAddPracticeThemeScreenState
    extends ConsumerState<WrAddPracticeThemeScreen> {
  final _name = TextEditingController();
  final _situation = TextEditingController();
  final _goal = TextEditingController();
  final _tried = TextEditingController();
  bool _busy = false;
  String? _pillar;

  /// Đang chờ AI gợi ý — nút đổi sang "Đang phân tích tình huống của bạn...".
  bool _thinking = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _situation.dispose();
    _goal.dispose();
    _tried.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      _situation.text.trim().isNotEmpty &&
      _goal.text.trim().isNotEmpty;

  static String _newThemeId() {
    final r = Random();
    final tail = List.generate(
      6,
      (_) => r.nextInt(36).toRadixString(36),
    ).join();
    return 'u-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}$tail';
  }

  Future<void> _create() async {
    if (_busy || !_valid) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    // Thẻ "Tự thêm" ở tab đã chặn khi hết quota, nhưng màn này vào thẳng được
    // bằng đường dẫn: kiểm lại ở đây.
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final entitlement = await ref.read(wrEntitlementProvider.future);
      final enrollments = await ref.read(practiceEnrollmentsProvider.future);
      final active = tryingThemeCount(enrollments);
      if (!entitlement.canEnrollPracticeTheme(active)) {
        if (!mounted) return;
        setState(() => _busy = false);
        context.push('/wr/paywall?trigger=practice_limit');
        return;
      }
    } catch (_) {
      // Đọc quota hỏng thì vẫn cho tạo: chặn nhầm người dùng tệ hơn lố một
      // chủ đề.
    }
    if (!mounted) return;
    final intake = PracticeIntake(
      situation: _situation.text.trim(),
      goal: _goal.text.trim(),
      tried: _tried.text.trim().isEmpty ? null : _tried.text.trim(),
    );
    final title = themeName(
      chosenDirection: null,
      episodeTitle: _name.text.trim(),
    );
    // Đã từ chối AI thì `ensureAiConsent` trả false mà không hỏi lại; chủ đề
    // vẫn tạo bằng bộ luật.
    var ai = const PracticeAiSuggestion.none();
    var allowAi = false;
    try {
      // Tắt AI (kWrPracticeSuggestAiEnabled) thì không hỏi quyền AI nữa.
      if (kWrPracticeSuggestAiEnabled) {
        allowAi = await ensureAiConsent(context, ref);
      }
    } catch (_) {
      // Đọc quyền AI hỏng = coi như chưa cho phép (quy ước 07/09); không được
      // để nút kẹt ở trạng thái đang chạy.
    }
    if (allowAi) {
      if (!mounted) return;
      setState(() => _thinking = true);
      ai = await ref
          .read(wrPracticeSuggestRepositoryProvider)
          .suggest(title: title, intake: intake);
      if (!mounted) return;
      setState(() => _thinking = false);
    }
    if (!mounted) return;
    final themeId = _newThemeId();
    // Chủ đề người dùng tự đặt tên: để `scaDimension: null` có chủ đích, lưu
    // trụ tuỳ chọn để màn Lựa chọn lùi về tiểu cấu phần đầu tiên của trụ rồi
    // mới tới GEN (`display.json > choices_screen.option_source.dim_tu_dau`).
    WrPracticeOptions? practiceOptions;
    try {
      practiceOptions =
          ref.read(wrPracticeOptionsProvider).valueOrNull ??
          await ref.read(wrPracticeOptionsProvider.future);
    } catch (_) {
      practiceOptions = null;
    }
    if (!mounted) return;
    final mentorOptions = ai.options.isNotEmpty
        ? mergeAiMentorOptions(
            ai: ai.options,
            goal: intake.goal,
            tried: intake.tried,
          )
        : (practiceOptions == null
              ? const <PracticeMentorOption>[]
              : practiceOptionsFromCell1(
                  practiceOptions,
                  dim: null,
                  pillar: _pillar,
                ));
    final theme = PracticeTheme(
      themeId: themeId,
      title: title,
      scaDimension: null,
      pillar: _pillar,
      source: PracticeThemeSource.user,
      ownerId: userId,
      intake: intake,
      mentorOptions: mentorOptions,
    );
    try {
      await ref
          .read(wrIntelligenceRepositoryProvider)
          .createUserTheme(
            userId: userId,
            theme: theme,
            steps: buildUserPracticeSteps(
              themeId: themeId,
              intake: intake,
              aiQuestion: ai.question,
            ),
          );
      try {
        await ref
            .read(wrContentRepositoryProvider)
            .insertMemoryEvent(
              CareerMemoryEvent(
                id: '${DateTime.now().millisecondsSinceEpoch}t',
                userId: userId,
                behavior: kThemeBehavior,
                themeId: themeId,
                reflectionText: tr(
                  'Bắt đầu thực hành · Chủ đề bạn tự thêm',
                  'Started practising · Theme you added',
                ),
              ),
            );
      } catch (_) {
        // Chủ đề đã tạo; ghi Hành trình hỏng không được nuốt chủ đề vừa tạo.
      }
      ref.invalidate(practiceThemesProvider);
      ref.invalidate(practiceEnrollmentsProvider);
      ref.invalidate(allPracticeStepsProvider);
      ref.invalidate(practiceMemoryEventsProvider);
      ref.invalidate(wrMemoryEventsProvider);
      if (mounted) context.pushReplacement('/wr/growth/theme/$themeId');
    } catch (e, s) {
      logFlowError('createUserTheme', e, s);
      if (mounted) {
        setState(
          () => _error = flowErrorMessage(
            tr(
              'Không tạo được chủ đề. Thử lại.',
              'Could not create it. Try again.',
            ),
            e,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _thinking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: WrSheetFrame(
        avoidKeyboard: true,
        label: tr('Tự thêm chủ đề', 'Add a theme'),
        closeLabel: tr('Đóng', 'Close'),
        onClose: () => Navigator.of(context).maybePop(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            WrEyebrow(tr('Chủ đề của bạn', 'Your theme')),
            const SizedBox(height: 6),
            Text(
              wrKeepWords(
                tr(
                  'Bạn muốn thêm chủ đề nào?',
                  'Which theme would you like to add?',
                ),
              ),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 21,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              wrKeepCompounds(
                tr(
                  'Không cần gọi tên thật chính xác. Chỉ cần kể đủ để hệ '
                      'thống hiểu bạn đang gặp chuyện gì và muốn điều gì '
                      'khác đi.',
                  'No need to name it exactly. Just say enough for the app '
                      'to understand what is happening and what you want '
                      'to change.',
                ),
              ),
              style: TextStyle(
                fontSize: 14.5,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 16),
            _Question(
              eyebrow: tr('01 · CHỦ ĐỀ', '01 · THEME'),
              label: tr('Bạn gọi chuyện này là gì?', 'What do you call this?'),
              field: WrVoiceField(
                fieldKey: const Key('wr_add_theme_name'),
                controller: _name,
                hintText: tr(
                  'Ví dụ: Phản hồi hiệu quả',
                  'For example: Giving useful feedback',
                ),
                minLines: 1,
                maxLines: 2,
                onChanged: () => setState(() {}),
              ),
            ),
            const SizedBox(height: 10),
            _Question(
              eyebrow: tr('02 · TÌNH HUỐNG', '02 · SITUATION'),
              label: tr('Điều gì đang xảy ra?', 'What is happening?'),
              hint: tr(
                'Một tình huống thật gần đây sẽ giúp gợi ý bám sát hơn.',
                'A real recent situation helps the suggestions fit.',
              ),
              field: WrVoiceField(
                fieldKey: const Key('wr_add_theme_situation'),
                controller: _situation,
                hintText: tr(
                  'Ví dụ: Mỗi khi cần góp ý cho đồng nghiệp, tôi thường '
                      'vòng vo...',
                  'For example: Whenever I need to give a colleague '
                      'feedback, I beat around the bush...',
                ),
                minLines: 3,
                maxLines: 6,
                onChanged: () => setState(() {}),
              ),
            ),
            const SizedBox(height: 10),
            _Question(
              eyebrow: tr('03 · ĐIỀU BẠN MUỐN', '03 · WHAT YOU WANT'),
              label: tr(
                'Bạn muốn điều gì khác đi?',
                'What do you want to be different?',
              ),
              hint: tr(
                'Viết về thay đổi bạn muốn thấy ở cách mình hành động, '
                    'không cần đặt thành mục tiêu lớn.',
                'Write about the change you want in how you act. It '
                    'does not need to be a big goal.',
              ),
              field: WrVoiceField(
                fieldKey: const Key('wr_add_theme_goal'),
                controller: _goal,
                hintText: tr(
                  'Ví dụ: Tôi muốn nói rõ hơn mà không làm người kia '
                      'phòng thủ...',
                  'For example: I want to be clearer without making the '
                      'other person defensive...',
                ),
                minLines: 3,
                maxLines: 6,
                onChanged: () => setState(() {}),
              ),
            ),
            const SizedBox(height: 10),
            _Question(
              eyebrow: tr('04 · ĐÃ THỬ', '04 · ALREADY TRIED'),
              label: tr('Bạn đã thử gì rồi?', 'What have you tried?'),
              hint: tr(
                'Không bắt buộc. Thông tin này giúp gợi ý không lặp lại '
                    'đúng cách bạn đã thử trước đó.',
                'Optional. It helps the suggestions avoid repeating what '
                    'you already tried.',
              ),
              field: WrVoiceField(
                fieldKey: const Key('wr_add_theme_tried'),
                controller: _tried,
                hintText: tr(
                  'Ví dụ: Tôi đã thử góp ý ngay trong cuộc họp nhưng...',
                  'For example: I tried giving feedback right in the '
                      'meeting but...',
                ),
                minLines: 3,
                maxLines: 5,
                onChanged: () => setState(() {}),
              ),
            ),
            const SizedBox(height: 10),
            WrCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WrEyebrow(tr('TUỲ CHỌN · NHÓM', 'OPTIONAL · GROUP')),
                  const SizedBox(height: 6),
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Thuộc nhóm nào? (Không bắt buộc)',
                        'Which group does this belong to? (Optional)',
                      ),
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in kWrPillarNames.entries)
                        ChoiceChip(
                          key: Key('wr_add_theme_pillar_${entry.key}'),
                          label: Text(wrKeepCompounds(entry.value)),
                          selected: _pillar == entry.key,
                          onSelected: (selected) => setState(
                            () => _pillar = selected ? entry.key : null,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(
                wrKeepCompounds(_error!),
                key: const Key('wr_add_theme_error'),
                style: TextStyle(fontSize: 14.5, color: WrTokens.destructive),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              key: const Key('wr_add_theme_create'),
              onPressed: _valid && !_busy ? _create : null,
              style: FilledButton.styleFrom(
                backgroundColor: WrTokens.ctaBg,
                foregroundColor: WrTokens.ctaFg,
                disabledBackgroundColor: WrTokens.ctaBg.withValues(alpha: 0.4),
                disabledForegroundColor: WrTokens.ctaFg.withValues(alpha: 0.55),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: _valid && !_busy
                        ? WrTokens.accentCoralMotif
                        : WrTokens.accentCoralMotif.withValues(alpha: 0.4),
                  ),
                ),
              ),
              child: _busy
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: WrTokens.ctaFg,
                          ),
                        ),
                        if (_thinking) ...[
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              wrKeepCompounds(
                                tr(
                                  'Đang phân tích tình huống của bạn...',
                                  'Reading your situation...',
                                ),
                              ),
                              key: const Key('wr_add_theme_thinking'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: WrTokens.ctaFg,
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          wrKeepCompounds(tr('Tạo chủ đề', 'Create theme')),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward, size: 16),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Một câu hỏi trong thẻ.
class _Question extends StatelessWidget {
  const _Question({
    required this.eyebrow,
    required this.label,
    required this.field,
    this.hint,
  });

  final String eyebrow;
  final String label;
  final String? hint;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WrEyebrow(eyebrow),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(label),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
          SizedBox(height: hint == null ? 6 : 3),
          if (hint != null) ...[
            Text(
              wrKeepCompounds(hint!),
              style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
            ),
            const SizedBox(height: 7),
          ],
          field,
        ],
      ),
    );
  }
}
