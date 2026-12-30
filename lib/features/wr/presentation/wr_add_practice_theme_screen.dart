// "Tự thêm chủ đề" (bản mẫu v586 `addTheme`): một ô đặt tên và ba nhóm. Chạm
// một nhóm là tạo chủ đề, ghi danh luôn rồi mở màn chủ đề vừa tạo.
//
// Tên do người dùng đặt nên không suy ra được tiểu cấu phần: `scaDimension` để
// trống có chủ ý. Các cách ở bước 3 lấy từ `options-cell1.json` theo nhóm đã
// chọn (`practiceOptionsFromCell1`).

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_content_repository.dart';
import '../../../core/data/wr_intelligence_repository.dart';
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
import '../../../core/widgets/wr_option_row.dart';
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
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  static String _newThemeId() {
    final r = Random();
    final tail = List.generate(
      6,
      (_) => r.nextInt(36).toRadixString(36),
    ).join();
    return 'u-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}$tail';
  }

  Future<void> _create(String pillar) async {
    if (_busy) return;
    if (_name.text.trim().isEmpty) {
      setState(
        () => _error = tr('Đặt tên chủ đề trước nhé', 'Name the theme first'),
      );
      return;
    }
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
    const intake = PracticeIntake(situation: '', goal: '');
    final title = themeName(
      chosenDirection: null,
      episodeTitle: _name.text.trim(),
    );
    final themeId = _newThemeId();
    WrPracticeOptions? practiceOptions;
    try {
      practiceOptions =
          ref.read(wrPracticeOptionsProvider).valueOrNull ??
          await ref.read(wrPracticeOptionsProvider.future);
    } catch (_) {
      practiceOptions = null;
    }
    if (!mounted) return;
    // Chưa nạp được bộ lựa chọn thì để rỗng: màn Lựa chọn tự nạp lại theo nhóm.
    final mentorOptions = practiceOptions == null
        ? const <PracticeMentorOption>[]
        : practiceOptionsFromCell1(practiceOptions, dim: null, pillar: pillar);
    final theme = PracticeTheme(
      themeId: themeId,
      title: title,
      scaDimension: null,
      pillar: pillar,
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
            steps: buildUserPracticeSteps(themeId: themeId, intake: intake),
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
        setState(() => _busy = false);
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
            Text(
              wrKeepWords(
                tr(
                  'Bạn muốn điều gì khác đi?',
                  'What do you want to be different?',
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
            const SizedBox(height: 14),
            WrVoiceField(
              fieldKey: const Key('wr_add_theme_name'),
              controller: _name,
              hintText: tr(
                'Ví dụ: Trao đổi kỳ vọng rõ hơn với sếp',
                'For example: Talk through expectations with my manager',
              ),
              minLines: 1,
              maxLines: 2,
              onChanged: () {
                if (_error != null) setState(() => _error = null);
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                wrKeepCompounds(_error!),
                key: const Key('wr_add_theme_error'),
                style: TextStyle(fontSize: 14, color: WrTokens.destructive),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              wrKeepCompounds(tr('Thuộc nhóm', 'Belongs to')),
              style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
            ),
            const SizedBox(height: 8),
            for (final entry in kWrPillarNames.entries) ...[
              WrOptionRow(
                key: Key('wr_add_theme_pillar_${entry.key}'),
                title: entry.value,
                onTap: _busy ? null : () => _create(entry.key),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
