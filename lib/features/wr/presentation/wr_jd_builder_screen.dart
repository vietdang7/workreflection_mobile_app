// "Cùng tạo JD của bạn" — 5 bước ngắn.
//
// Nguồn: WorkReflection_Changelog_20260824.docx §6, mockup v16 `screenJdBuilder`.
//
// Lối vào: thẻ "Nếu chưa có sẵn JD, bạn có thể tự phác thảo nhanh theo 5 bước
// hướng dẫn" ở màn Thông tin công việc (`wr_work_info_screen.dart`).
//
// ---------------------------------------------------------------------------
// Ba chỗ bản thật KHÁC mockup, đúng ba ghi chú cho dev ở §6
// ---------------------------------------------------------------------------
//
//   1. KHÔNG có dãy nút "Bước 1–5" ở cuối màn. Đó là công cụ xem trước cho
//      demo. Ở đây thanh tiến trình trên đầu bấm được, nhưng chỉ những bước
//      [canOpenJdDay] cho phép — không nhảy cóc.
//
//   2. "Dừng ở đây, làm tiếp sau" LƯU THẬT nội dung đang gõ, không đánh dấu
//      bước là xong. Ở mockup nút này vứt hết chữ vừa viết.
//
//   3. Dữ liệu vào bảng `wr_jd_drafts`, không phải local state — để Career
//      Memory, gợi ý Reflection và Cơ hội phát triển đọc lại được.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_jd_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_jd_builder.dart';
import '../../../core/models/wr_jd_draft.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../wr_providers.dart';

/// Bản JD đang có. Null = chưa từng mở màn này.
final wrJdDraftProvider = FutureProvider<WrJdDraft?>((ref) async {
  ref.watch(currentUserIdProvider);
  try {
    return await ref.watch(wrJdRepositoryProvider).fetch();
  } catch (_) {
    // Chưa chạy migration, hoặc mất mạng. Trả null để màn mở ở bước 1 với ô
    // trống, thay vì chặn người dùng bằng một màn lỗi.
    return null;
  }
});

class WrJdBuilderScreen extends ConsumerStatefulWidget {
  const WrJdBuilderScreen({super.key});

  @override
  ConsumerState<WrJdBuilderScreen> createState() => _WrJdBuilderScreenState();
}

class _WrJdBuilderScreenState extends ConsumerState<WrJdBuilderScreen> {
  /// Một controller cho mỗi cột, dựng theo nhu cầu.
  final _controllers = <String, TextEditingController>{};

  int? _day;
  List<int> _completed = const [];
  bool _seeded = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String column, String? initial) {
    return _controllers.putIfAbsent(
      column,
      () => TextEditingController(text: initial ?? ''),
    );
  }

  WrJdDay get _current => kJdDays[(_day ?? 1) - 1];

  Map<String, String?> _fieldsOfCurrentDay() => {
    for (final f in _current.fields) f.column: _controllers[f.column]?.text,
  };

  Future<void> _save({required bool markDayDone}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await ref
          .read(wrJdRepositoryProvider)
          .save(
            day: _day ?? 1,
            fields: _fieldsOfCurrentDay(),
            markDayDone: markDayDone,
          );
      ref.invalidate(wrJdDraftProvider);
      if (!mounted) return;
      if (markDayDone && (_day ?? 1) >= kJdDayCount) {
        // Xong bước cuối: về lại màn Thông tin công việc.
        context.pop();
        return;
      }
      setState(() {
        _completed = saved.completedDays;
        if (markDayDone) _day = (_day ?? 1) + 1;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = tr(
            'Không lưu được. Thử lại.',
            'Could not save. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// "Dừng ở đây, làm tiếp sau" — lưu nháp thật rồi mới rời màn (§6).
  Future<void> _pauseAndLeave() async {
    await _save(markDayDone: false);
    if (mounted && _error == null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(wrJdDraftProvider);

    // Chốt một lần, và chỉ khi dữ liệu đã về: chốt lúc còn loading sẽ khoá màn
    // ở bước 1 với ô trống, và người dùng tưởng mình chưa từng viết gì.
    if (!_seeded && !draft.isLoading) {
      final d = draft.valueOrNull ?? WrJdDraft.empty();
      _completed = d.completedDays;
      _day = resumeJdDay(d.currentDay, d.completedDays);
      for (final c in jdColumns()) {
        _controllerFor(c, d[c]);
      }
      _seeded = true;
    }

    if (!_seeded) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: WrSheetFrame(
          label: tr('Cùng tạo JD của bạn', 'Let us build your JD'),
          closeLabel: tr('Đóng', 'Close'),
          onClose: () => Navigator.of(context).maybePop(),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      );
    }

    final day = _current;
    final isLast = day.number >= kJdDayCount;

    return Align(
      alignment: Alignment.bottomCenter,
      child: WrSheetFrame(
        avoidKeyboard: true,
        label: tr('Cùng tạo JD của bạn', 'Let us build your JD'),
        closeLabel: tr('Đóng', 'Close'),
        onClose: () => Navigator.of(context).maybePop(),
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              key: const Key('wr_jd_primary'),
              onPressed: _busy ? null : () => _save(markDayDone: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: WrTokens.ctaBg,
                foregroundColor: WrTokens.ctaFg,
                disabledBackgroundColor: WrTokens.ctaBg.withValues(alpha: 0.4),
                disabledForegroundColor: WrTokens.ctaFg.withValues(alpha: 0.55),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: WrTokens.accentCoralMotif),
                ),
                elevation: 0,
              ),
              child: Text(
                wrKeepCompounds(
                  isLast
                      ? tr(
                          'Hoàn tất, lưu vào hồ sơ',
                          'Finish and save to my profile',
                        )
                      : tr('Lưu và tiếp tục', 'Save and continue'),
                ),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              key: const Key('wr_jd_pause'),
              onPressed: _busy ? null : _pauseAndLeave,
              child: Text(
                wrKeepCompounds(
                  tr(
                    'Dừng ở đây, làm tiếp sau',
                    'Stop here, carry on later',
                  ),
                ),
                style: TextStyle(
                  fontSize: 15,
                  color: WrTokens.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            WrEyebrow(day.eyebrow.toUpperCase()),
            const SizedBox(height: 8),
            Text(
              wrKeepCompounds(day.title),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 14),
            _ProgressBar(
              current: day.number,
              completed: _completed,
              onTap: (n) => setState(() => _day = n),
            ),
            const SizedBox(height: 16),
            if (day.intro != null) ...[
              WrParagraph(
                day.intro!,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.55,
                  color: WrTokens.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
            ],
            for (final f in day.fields) ...[
              _Field(field: f, controller: _controllerFor(f.column, null)),
              const SizedBox(height: 18),
            ],
            if (isLast) _CompletionBanner(),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                wrKeepCompounds(_error!),
                key: const Key('wr_jd_error'),
                style: TextStyle(fontSize: 13.5, color: WrTokens.destructive),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Năm vạch tiến trình. Bấm được, nhưng chỉ vào bước đã mở khoá.
///
/// Thay cho dãy nút "Bước 1–5" của mockup — thứ §6 nói rõ là chỉ để demo. Ở đây
/// vạch vừa là chỉ báo vừa là lối đi, và bước bị khoá thì không nhận chạm.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.current,
    required this.completed,
    required this.onTap,
  });

  final int current;
  final List<int> completed;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var n = 1; n <= kJdDayCount; n++) ...[
          if (n > 1) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              label: canOpenJdDay(n, completed)
                  ? tr('Bước $n', 'Step $n')
                  : tr('Bước $n, chưa mở khoá', 'Step $n, not unlocked yet'),
              button: true,
              child: GestureDetector(
                key: Key('wr_jd_step_$n'),
                behavior: HitTestBehavior.opaque,
                onTap: canOpenJdDay(n, completed) ? () => onTap(n) : null,
                child: Padding(
                  // Vạch chỉ cao 4px — chạm đúng vào nó thì trượt nhiều hơn
                  // trúng. Đệm dọc để vùng chạm cao đủ ngón tay.
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: n <= current
                          ? WrTokens.accentCoralMotif
                          : WrTokens.bgSubtle,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.field, required this.controller});

  final WrJdField field;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final isLine = field.kind == WrJdFieldKind.line;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WrParagraph(
          field.label,
          style: TextStyle(
            fontSize: isLine ? 13.5 : 17,
            fontWeight: isLine ? FontWeight.w600 : FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.4,
          ),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: 8),
        if (field.guide != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: WrTokens.accentCoralSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: WrParagraph(
              field.guide!,
              style: TextStyle(
                fontSize: 13.5,
                color: WrTokens.textPrimary,
                height: 1.55,
              ),
              textAlign: TextAlign.start,
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (field.example != null) ...[
          Container(
            padding: const EdgeInsets.only(left: 10),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: WrTokens.borderControl, width: 2),
              ),
            ),
            child: WrParagraph(
              tr('VD: ${field.example!}', 'e.g. ${field.example!}'),
              style: TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                color: WrTokens.textMuted,
                height: 1.5,
              ),
              textAlign: TextAlign.start,
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: isLine ? 2 : 6,
          ),
          decoration: BoxDecoration(
            color: WrTokens.bgSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: WrTokens.borderControl),
          ),
          child: TextField(
            key: Key('wr_jd_field_${field.column}'),
            controller: controller,
            minLines: switch (field.kind) {
              WrJdFieldKind.line => 1,
              WrJdFieldKind.paragraph => 3,
              WrJdFieldKind.list => 5,
            },
            maxLines: switch (field.kind) {
              WrJdFieldKind.line => 1,
              WrJdFieldKind.paragraph => 6,
              WrJdFieldKind.list => 10,
            },
            style: TextStyle(
              fontSize: 15,
              color: WrTokens.textPrimary,
              height: 1.55,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: field.hint,
              hintStyle: TextStyle(
                fontSize: 15,
                color: WrTokens.textMuted,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Banner cuối bước 5 — §6: "kết thúc bằng banner xác nhận hoàn tất, giải thích
/// dữ liệu sẽ được dùng để cá nhân hoá gợi ý sau này".
class _CompletionBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('wr_jd_completion_note'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: WrTokens.accentAquaSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: WrTokens.borderControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(tr('HOÀN TẤT', 'DONE')),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: WrTokens.accentAquaText,
            ),
          ),
          const SizedBox(height: 8),
          WrParagraph(
            kJdCompletionNote,
            style: TextStyle(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              color: WrTokens.textPrimary,
              height: 1.6,
            ),
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }
}
