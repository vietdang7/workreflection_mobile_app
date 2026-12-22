import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/wr_analytics_model.dart';
import '../../../core/analytics/wr_analytics_providers.dart';
import '../../../core/data/wr_intelligence_repository.dart';
import '../../../core/data/wr_self_check_draft_store.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_sca_deep_dive.dart';
import '../../../core/logic/wr_self_check_questions.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_option_row.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_title_text.dart';
import '../wr_providers.dart';
import 'wr_discover_screen.dart' show scaStatusColor, scriptPillarColor;
import 'wr_sca_deep_dive_screen.dart' show openScaDeepDive;

// ─────────────────────────────────────────────────────────────────────────────
// Route: /wr/self-check (tấm trượt, ảnh 13)
// ─────────────────────────────────────────────────────────────────────────────

class WrSelfCheckScreen extends ConsumerStatefulWidget {
  const WrSelfCheckScreen({super.key});

  @override
  ConsumerState<WrSelfCheckScreen> createState() => _WrSelfCheckScreenState();
}

class _WrSelfCheckScreenState extends ConsumerState<WrSelfCheckScreen> {
  // 1..n = câu hỏi (chỉ số 0-based bên trong), n + 1 = kết quả.
  int _step = 1;
  final Map<String, int> _answers = {}; // questionId → score 1-5
  bool _saving = false;
  String? _errorMsg;

  /// Lượt hẹn tự nhảy sang câu kế. Luôn nhiều nhất MỘT lượt đang chờ.
  Timer? _advanceTimer;

  // Computed scores after completion
  double _sScore = 0;
  double _cScore = 0;
  double _aScore = 0;

  /// Năm mức trả lời, nguyên văn `LIKERT` của script. Mức thứ i lưu là i + 1.
  static List<String> get _likertLabels => [
    tr('Không bao giờ', 'Never'),
    tr('Hiếm khi', 'Rarely'),
    tr('Đôi khi', 'Sometimes'),
    tr('Thường xuyên', 'Often'),
    tr('Hầu như luôn luôn', 'Almost always'),
  ];

  int get _questionIndex => _step - 1; // 0-based
  WrSelfCheckQuestion get _currentQuestion =>
      kSelfCheckQuestions[_questionIndex];

  /// Lượt nạp bài dở lúc mở màn. Mọi lần ghi bài dở chờ nó xong trước, để
  /// một lần chạm thật nhanh lúc vừa mở không ghi đè mất bài cũ.
  late final Future<void> _restoring;

  @override
  void initState() {
    super.initState();
    _restoring = _restoreDraft();
  }

  /// Nạp bài dở (nút "Lưu & đóng") và mở ở câu đầu tiên chưa trả lời.
  Future<void> _restoreDraft() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final draft = await WrSelfCheckDraftStore.load(userId);
    if (!mounted || draft.isEmpty) return;
    if (_answers.isNotEmpty || _step != 1) {
      // Người dùng đã kịp chọn trong lúc chờ đọc: giữ câu vừa chọn, chỉ bù
      // những câu bài dở có mà lượt này chưa có. Không nhảy câu dưới tay họ.
      setState(() {
        for (final e in draft.entries) {
          _answers.putIfAbsent(e.key, () => e.value);
        }
      });
      return;
    }
    final firstOpen = kSelfCheckQuestions.indexWhere(
      (q) => !draft.containsKey(q.id),
    );
    setState(() {
      _answers.addAll(draft);
      // Đủ câu mà chưa lưu được lên máy chủ (lần trước mất mạng): mở ở câu
      // cuối, chọn lại là nộp.
      _step = firstOpen == -1 ? kSelfCheckQuestions.length : firstOpen + 1;
    });
  }

  /// Ghi bài dở xuống máy sau mỗi lần chọn.
  void _saveDraft() {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    unawaited(
      _restoring.then(
        (_) => WrSelfCheckDraftStore.save(userId, Map.of(_answers)),
      ),
    );
  }

  void _answer(int value) {
    final q = _currentQuestion;
    setState(() => _answers[q.id] = value);
    _saveDraft();
    // Thống kê: chỉ ghi ĐÃ TRẢ LỜI MẤY CÂU, không ghi đáp án.
    ref
        .read(wrAnalyticsServiceProvider)
        .track(
          WrAnalyticsEventName.surveyAnswer,
          props: {'answered': _answers.length},
        );
    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      if (_step < kSelfCheckQuestions.length) {
        setState(() => _step++);
      } else {
        _finishSurvey();
      }
    });
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    super.dispose();
  }

  /// Thoát khỏi bộ câu hỏi.
  void _close() {
    _advanceTimer?.cancel();
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (router != null) {
      router.go('/wr/discover');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _finishSurvey() async {
    ref
        .read(wrAnalyticsServiceProvider)
        .track(WrAnalyticsEventName.surveyComplete);
    final sScore = computePillarScore(SelfCheckPillar.s, _answers);
    final cScore = computePillarScore(SelfCheckPillar.c, _answers);
    final aScore = computePillarScore(SelfCheckPillar.a, _answers);

    setState(() {
      _sScore = sScore;
      _cScore = cScore;
      _aScore = aScore;
      _saving = true;
      _step = kSelfCheckQuestions.length + 1; // result view
    });

    try {
      final userId = ref.read(currentUserIdProvider);
      if (userId != null) {
        final repo = ref.read(wrIntelligenceRepositoryProvider);
        await repo.insertSelfCheckResponse(
          ScaSelfCheckResponse(
            userId: userId,
            answers: Map<String, dynamic>.fromEntries(
              _answers.entries.map((e) => MapEntry(e.key, e.value)),
            ),
            structureScore: sScore,
            cultureScore: cScore,
            activityScore: aScore,
            takenAt: DateTime.now(),
          ),
        );
        ref.invalidate(wrSelfCheckHistoryProvider);
        // Đã lưu đủ bài lên máy chủ: bỏ bài dở. Lưu hỏng thì nhảy qua dòng
        // này, bài dở còn nguyên để lần sau nộp lại. Chạy nền, xếp sau lần
        // ghi bài dở của câu cuối; màn kết quả không phải chờ.
        unawaited(
          _restoring.then((_) => WrSelfCheckDraftStore.clear(userId)),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _errorMsg = tr('Lưu không thành công: $e', 'Could not save: $e'),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: _step > kSelfCheckQuestions.length
          ? _buildResult()
          : _buildQuestion(),
    );
  }

  // ── Question (ảnh 13) ──────────────────────────────────────────────────────

  Widget _buildQuestion() {
    final q = _currentQuestion;
    final progress = (_questionIndex + 1) / kSelfCheckQuestions.length;
    final current = _answers[q.id];

    return WrSheetFrame(
      showCloseButton: false,
      avoidKeyboard: true,
      scrollable: true,
      contentPadding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  _advanceTimer?.cancel();
                  if (_step > 1) {
                    setState(() => _step--);
                  } else {
                    _close();
                  }
                },
                icon: Icon(
                  Icons.chevron_left_rounded,
                  size: 22,
                  color: WrTokens.accentNavy,
                ),
                tooltip: tr('Câu trước', 'Previous'),
                constraints: const BoxConstraints.tightFor(
                  width: 32,
                  height: 32,
                ),
                padding: EdgeInsets.zero,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      wrKeepCompounds('${q.pillar.displayName} · '),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textSecondary,
                      ),
                    ),
                    Text(
                      wrKeepCompounds(
                        tr(
                          'Câu ${_questionIndex + 1} / '
                              '${kSelfCheckQuestions.length}',
                          'Question ${_questionIndex + 1} / '
                              '${kSelfCheckQuestions.length}',
                        ),
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                key: const Key('wr_self_check_close'),
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Text(
                    wrKeepCompounds(tr('Lưu & đóng', 'Save & close')),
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
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: WrTokens.bgSubtle,
              color: WrTokens.ctaBg,
            ),
          ),
          const SizedBox(height: 12),
          WrTitleText(
            q.text,
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 18.5,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.38,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _likertLabels.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            WrOptionRow(
              title: _likertLabels[i],
              selected: current == i + 1,
              onTap: () => _answer(i + 1),
            ),
          ],
        ],
      ),
    );
  }

  // ── Result ─────────────────────────────────────────────────────────────────

  Widget _buildResult() {
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final premium = entitlement.canUseFeature(
      WrPremiumFeature.selfCheckDeepDive,
    );
    final scores = [
      (SelfCheckPillar.s, _sScore),
      (SelfCheckPillar.c, _cScore),
      (SelfCheckPillar.a, _aScore),
    ];

    return WrSheetFrame(
      label: tr('Khảo sát điều kiện', 'Conditions survey'),
      closeLabel: tr('Đóng', 'Close'),
      onClose: _close,
      avoidKeyboard: true,
      scrollable: true,
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        key: const Key('wr_self_check_result'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          WrEyebrow(tr('Kết quả khảo sát', 'Survey results')),
          const SizedBox(height: 6),
          WrTitleText(
            tr('Điều kiện xung quanh bạn', 'The conditions around you'),
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          if (_saving) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              color: WrTokens.ctaBg,
              backgroundColor: WrTokens.bgSubtle,
            ),
          ],
          if (_errorMsg != null) ...[
            const SizedBox(height: 8),
            Text(
              wrKeepCompounds(_errorMsg!),
              style: TextStyle(fontSize: 14.5, color: WrTokens.destructive),
            ),
          ],
          const SizedBox(height: 16),
          WrCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < scores.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: WrTokens.divider),
                  _PillarResultRow(pillar: scores[i].$1, score: scores[i].$2),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ResultLockCard(
            premium: premium,
            onTap: () => openScaDeepDive(context, ref),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _PillarResultRow extends StatelessWidget {
  const _PillarResultRow({required this.pillar, required this.score});

  final SelfCheckPillar pillar;
  final double score;

  @override
  Widget build(BuildContext context) {
    final rated = score > 0;
    final status = rated ? scaPillarStatus(score) : null;
    final code = switch (pillar) {
      SelfCheckPillar.s => 'S',
      SelfCheckPillar.c => 'C',
      SelfCheckPillar.a => 'A',
    };
    return Padding(
      key: Key('wr_self_check_result_${pillar.name}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scriptPillarColor(pillar),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              wrKeepCompounds(code),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: WrTokens.isDark ? WrTokens.bgApp : WrTokens.onDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              wrKeepCompounds(scaPillarFullName(pillar)),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 2,
            child: Text(
              wrKeepCompounds(
                status?.label ?? tr('Chưa đánh giá', 'Not rated yet'),
              ),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: status == null
                    ? WrTokens.textMuted
                    : scaStatusColor(status),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultLockCard extends StatelessWidget {
  const _ResultLockCard({required this.premium, required this.onTap});

  final bool premium;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WrCardNavy(
      key: const Key('wr_self_check_result_lock'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: WrTokens.onDark.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 13, color: WrTokens.onDark),
                const SizedBox(width: 4),
                Text(
                  'Premium',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: WrTokens.onDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 3.2, sigmaY: 3.2),
              child: Text(
                wrKeepCompounds(
                  tr(
                    'Cấu trúc đang hỗ trợ khá tốt, nhưng niềm tin để lên tiếng '
                        'chưa đồng đều khi áp lực tăng, đây là điểm nên chú ý '
                        'trước...',
                    'The structure is supporting you fairly well, but trust to '
                        'speak up wavers when pressure rises, and that is the '
                        'point to watch first...',
                  ),
                ),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: WrTokens.onDark,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          WrPillButton(
            key: const Key('wr_self_check_result_cta'),
            variant: WrPillVariant.coral,
            label: premium
                ? tr('Xem diễn giải sâu', 'See the deep reading')
                : tr('Xem diễn giải đầy đủ', 'See the full reading'),
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}
