// Tấm dùng chung "Chưa đúng lắm" — sửa ĐẦU VÀO, KHÔNG sửa thẳng câu chữ của
// hệ thống (`docs/spec-13-12-2026/rules/ai-layers.json > correction_path`,
// `mockup-v588.html > FIXWHAT / openFix / drawFix`).
//
// Ba đường sửa lấy nguyên văn từ `kWrFixWhat` (`wr_ui_copy.dart`):
//   - label   : mở lại luồng xác nhận nhãn Tầng 1 cho một ghi nhận
//   - level   : mở khảo sát điều kiện để cập nhật
//   - missing : ghi chú điều bản đọc chưa nhắc tới
//
// Khi người dùng bỏ qua mà không sửa đầu vào, mọi màn giữ cơ chế lùi
// `kWrRereadAfterDisagree` (3).
//
// Export công khai [showWrFixReadingSheet] để `task-06` gắn vào `WrStanceCard`
// và `WrChaptersScreen`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/wr_reading_feedback_repository.dart';
import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/logic/wr_thresholds.dart';
import '../../../../core/logic/wr_ui_copy.dart';
import '../../../../core/models/wr_episode.dart';
import '../../../../core/theme/wr_text.dart';
import '../../../../core/theme/wr_tokens.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/wr_list_more.dart';
import '../../../../core/widgets/wr_option_row.dart';
import '../../../../core/widgets/wr_paragraph.dart';
import '../../../../core/widgets/wr_sheet.dart';
import '../../wr_providers.dart';
import '../flow/wr_quick_capture_sheet.dart' show openQuickLabelSheet;

/// Kết quả trả về từ [showWrFixReadingSheet].
/// Null khi người dùng đóng sheet mà không sửa đầu vào (lùi về
/// `kWrRereadAfterDisagree`).
class WrFixReadingResult {
  const WrFixReadingResult({required this.path, this.note});

  /// Một trong `'label'`, `'level'`, `'missing'`.
  final String path;
  final String? note;

  String get title => kWrFixWhat[path]?.title ?? path;
}

/// Khoá `reading_kind` dùng chung khi lưu bản sửa đầu vào.
String wrFixFeedbackKind(String kind) => 'fix:$kind';

/// Mở tấm "Chưa đúng lắm" cho bất kỳ bản đọc nào (`overview`, `pattern:<code>`,
/// `insight:<id>`, `stance`, `chapter:<id>`, ...).
Future<WrFixReadingResult?> showWrFixReadingSheet(
  BuildContext context, {
  required String kind,
  VoidCallback? onInputChanged,
  VoidCallback? onOpenSurvey,
  ValueChanged<ReflectionEpisode>? onRelabelEpisode,
}) {
  return showWrSheet<WrFixReadingResult>(
    context: context,
    label: tr('Điều chỉnh bản đọc', 'Adjust the reading'),
    closeLabel: tr('Đóng', 'Close'),
    builder: (_) => _WrFixReadingBody(
      kind: kind,
      onInputChanged: onInputChanged,
      onOpenSurvey: onOpenSurvey,
      onRelabelEpisode: onRelabelEpisode,
    ),
  );
}

class _WrFixReadingBody extends ConsumerStatefulWidget {
  const _WrFixReadingBody({
    required this.kind,
    this.onInputChanged,
    this.onOpenSurvey,
    this.onRelabelEpisode,
  });

  final String kind;
  final VoidCallback? onInputChanged;
  final VoidCallback? onOpenSurvey;
  final ValueChanged<ReflectionEpisode>? onRelabelEpisode;

  @override
  ConsumerState<_WrFixReadingBody> createState() => _WrFixReadingBodyState();
}

class _WrFixReadingBodyState extends ConsumerState<_WrFixReadingBody> {
  String? _selectedPath;
  final _noteController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _recordCorrection(String path, {String? note}) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId != null) {
      try {
        await ref
            .read(wrReadingFeedbackRepositoryProvider)
            .insert(
              userId: userId,
              kind: wrFixFeedbackKind(widget.kind),
              readingKey: path,
              reading: {
                'path': path,
                if (note != null && note.isNotEmpty) 'note': note,
              },
              match: false,
            );
      } catch (_) {
        // Không chặn luồng sửa nếu chưa lưu được lên máy chủ.
      }
    }
    widget.onInputChanged?.call();
  }

  Future<void> _saveMissing() async {
    final note = _noteController.text.trim();
    if (note.isEmpty) {
      setState(
        () => _error = tr(
          'Viết một dòng ngắn là đủ.',
          'One short line is enough.',
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    await _recordCorrection('missing', note: note);
    if (!mounted) return;
    Navigator.of(context).pop(WrFixReadingResult(path: 'missing', note: note));
  }

  Future<void> _goSurvey() async {
    await _recordCorrection('level');
    if (!mounted) return;
    final openSurvey = widget.onOpenSurvey;
    Navigator.of(context).pop(const WrFixReadingResult(path: 'level'));
    if (openSurvey != null) {
      openSurvey();
    } else {
      GoRouter.maybeOf(context)?.push('/wr/self-check');
    }
  }

  Future<void> _pickEpisode(ReflectionEpisode ep) async {
    final handler = widget.onRelabelEpisode;
    final navigator = Navigator.of(context);
    await _recordCorrection('label');
    if (!mounted) return;
    navigator.pop(const WrFixReadingResult(path: 'label'));
    if (handler != null) {
      handler(ep);
    } else if (navigator.mounted) {
      await openQuickLabelSheet(
        navigator.context,
        ep,
        showAlternativesFirst: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedPath;
    if (selected == null) {
      return Column(
        key: const Key('wr_fix_sheet_menu'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            wrKeepCompounds(tr('Chỗ nào chưa đúng?', 'What felt off?')),
            style: TextStyle(
              fontFamily: WrText.serifFamily,
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          WrParagraph(
            tr(
              'Chọn một chỗ, app sẽ chạy lại phần đọc theo điều bạn sửa.',
              'Pick one place and the app will re-run the reading from your update.',
            ),
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 14.5,
              color: WrTokens.textSecondary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 14),
          for (final entry in kWrFixWhat.entries) ...[
            WrOptionRow(
              key: Key('wr_fix_path_${entry.key}'),
              title: entry.value.title,
              onTap: () => setState(() {
                _selectedPath = entry.key;
                _error = null;
              }),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          Text(
            wrKeepCompounds(
              tr(
                'Chưa nói thì bản đọc vẫn được giữ nguyên và đọc lại sau '
                    '$kWrRereadAfterDisagree lần nhìn lại nữa.',
                'If you skip this, the reading stays as is and is revisited '
                    'after $kWrRereadAfterDisagree more look-backs.',
              ),
            ),
            key: const Key('wr_fix_sheet_fallback_note'),
            style: TextStyle(
              fontSize: 12.5,
              color: WrTokens.textMuted,
              height: 1.5,
            ),
          ),
        ],
      );
    }

    final meta = kWrFixWhat[selected]!;
    if (selected == 'label') {
      final situations =
          ref.watch(wrSituationsProvider).valueOrNull ?? const [];
      final sitMap = {for (final s in situations) s.code: s};
      final episodes = [
        for (final e
            in ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [])
          if (e.situationCode != null && sitMap.containsKey(e.situationCode)) e,
      ].take(kWrListMax).toList();

      return Column(
        key: const Key('wr_fix_label_step'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            wrKeepCompounds(meta.title),
            style: TextStyle(
              fontFamily: WrText.serifFamily,
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          WrParagraph(
            meta.detail,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 14.5,
              color: WrTokens.textSecondary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 14),
          if (episodes.isEmpty)
            WrParagraph(
              tr(
                'Chưa có ghi nhận nào được gọi tên để sửa.',
                'No labeled notes to adjust yet.',
              ),
              textAlign: TextAlign.start,
              style: TextStyle(fontSize: 14.5, color: WrTokens.textMuted),
            )
          else
            for (final ep in episodes) ...[
              WrOptionRow(
                key: Key('wr_fix_label_ep_${ep.id ?? ep.situationCode}'),
                title: sitMap[ep.situationCode]!.text,
                onTap: () => _pickEpisode(ep),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 6),
          TextButton(
            key: const Key('wr_fix_back'),
            onPressed: () => setState(() => _selectedPath = null),
            child: Text(wrKeepCompounds(tr('Quay lại', 'Back'))),
          ),
        ],
      );
    }

    if (selected == 'level') {
      return Column(
        key: const Key('wr_fix_level_step'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            wrKeepCompounds(meta.title),
            style: TextStyle(
              fontFamily: WrText.serifFamily,
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          WrParagraph(
            meta.detail,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 14.5,
              color: WrTokens.textSecondary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 16),
          WrPillButton(
            key: const Key('wr_fix_update_survey'),
            variant: WrPillVariant.coral,
            label: tr('Cập nhật khảo sát', 'Update survey'),
            onPressed: _goSurvey,
          ),
          const SizedBox(height: 6),
          TextButton(
            key: const Key('wr_fix_back'),
            onPressed: () => setState(() => _selectedPath = null),
            child: Text(wrKeepCompounds(tr('Quay lại', 'Back'))),
          ),
        ],
      );
    }

    return Column(
      key: const Key('wr_fix_missing_step'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wrKeepCompounds(meta.title),
          style: TextStyle(
            fontFamily: WrText.serifFamily,
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 6),
        WrParagraph(
          meta.detail,
          textAlign: TextAlign.start,
          style: TextStyle(
            fontSize: 14.5,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('wr_fix_missing_field'),
          controller: _noteController,
          minLines: 3,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: tr('Viết 1–2 câu', 'Write 1–2 sentences'),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(_error!),
            style: TextStyle(fontSize: 13, color: WrTokens.accentCoral),
          ),
        ],
        const SizedBox(height: 14),
        WrPillButton(
          key: const Key('wr_fix_missing_save'),
          variant: WrPillVariant.coral,
          label: tr('Cập nhật bản đọc', 'Update reading'),
          isLoading: _saving,
          onPressed: _saveMissing,
        ),
        const SizedBox(height: 6),
        TextButton(
          key: const Key('wr_fix_back'),
          onPressed: () => setState(() => _selectedPath = null),
          child: Text(wrKeepCompounds(tr('Quay lại', 'Back'))),
        ),
      ],
    );
  }
}
