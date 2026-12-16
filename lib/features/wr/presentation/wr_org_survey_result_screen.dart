// Khảo sát tổ chức — bản so sánh (tấm trượt, ảnh 40).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_org_survey_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_org_survey_scoring.dart';
import '../../../core/models/wr_org_survey.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../org_survey_providers.dart';

class WrOrgSurveyResultScreen extends ConsumerWidget {
  const WrOrgSurveyResultScreen({super.key, this.response});

  /// Bản vừa gửi xong, truyền thẳng từ luồng trả lời.
  final OrgSurveyResponse? response;

  void _close(BuildContext context) {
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
    final AsyncValue<OrgSurveyResponse?>? latestAsync = response == null
        ? ref.watch(wrOrgSurveyLatestOrThrowProvider)
        : null;
    final data = response ?? latestAsync?.valueOrNull;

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    wrKeepCompounds(
                      tr('Khảo sát tổ chức', 'Organisation survey'),
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                ),
                GestureDetector(
                  key: const Key('wr_org_survey_result_close'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _close(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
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
            const SizedBox(height: 10),
            if (data != null)
              _Result(response: data)
            else if (latestAsync == null || latestAsync.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (latestAsync.hasError)
              _LoadError(
                message: tr(
                  'Chưa tải được kết quả của bạn.',
                  'Could not load your results.',
                ),
                onRetry: () => ref.invalidate(wrOrgSurveyLatestOrThrowProvider),
                retryKey: const Key('wr_org_survey_result_retry'),
              )
            else
              const _Empty(),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.message,
    required this.onRetry,
    required this.retryKey,
  });

  final String message;
  final VoidCallback onRetry;
  final Key retryKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            wrKeepCompounds(message),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: WrTokens.textSecondary),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: retryKey,
            onPressed: onRetry,
            child: Text(
              wrKeepCompounds(tr('Thử lại', 'Try again')),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: WrTokens.accentNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        wrKeepCompounds(
          tr(
            'Chưa có câu trả lời nào để so sánh.',
            'No answers to compare yet.',
          ),
        ),
        key: const Key('wr_org_survey_result_empty'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, color: WrTokens.textSecondary),
      ),
    );
  }
}

class _Result extends ConsumerWidget {
  const _Result({required this.response});

  final OrgSurveyResponse response;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final benchAsync = ref.watch(
      wrOrgSurveyBenchmarkProvider(response.industry),
    );
    final loadFailed = benchAsync.hasError;
    final benchmarks = loadFailed ? null : benchAsync.valueOrNull;
    final all = benchmarks?.all ?? const <OrgSurveyArea?, OrgSurveyBenchmark>{};
    final industry =
        benchmarks?.industry ?? const <OrgSurveyArea?, OrgSurveyBenchmark>{};
    final enpsBenchmark = all[null];
    final anyComparable = all.values.any((b) => b.isComparable);
    final nothingToCompare = benchmarks != null && !anyComparable;
    final people = all.values.fold<int>(
      0,
      (m, b) => b.sampleSize > m ? b.sampleSize : m,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        WrEyebrow(tr('CẢM ƠN BẠN ĐÃ THAM GIA', 'THANK YOU FOR TAKING PART')),
        const SizedBox(height: 8),
        Text(
          wrKeepCompounds(
            anyComparable
                ? tr('Bạn so với mặt bằng chung', 'You against the wider picture')
                : tr('Kết quả của bạn', 'Your results'),
          ),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            height: 1.35,
            color: WrTokens.textTitle,
          ),
        ),
        const SizedBox(height: 16),

        // --- Bốn mảng ---
        WrCard(
          child: Column(
            children: [
              for (final (i, area) in OrgSurveyArea.values.indexed)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i < OrgSurveyArea.values.length - 1 ? 16 : 0,
                  ),
                  child: _AreaBar(
                    area: area,
                    mine: response.areaAverages[area],
                    benchmark: all[area],
                    industryBenchmark: industry[area],
                  ),
                ),
              if (anyComparable) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: WrTokens.divider),
                const SizedBox(height: 12),
                const _Legend(),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // --- eNPS ---
        WrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WrEyebrow(tr('ENPS CỦA BẠN', 'YOUR ENPS')),
              const SizedBox(height: 6),
              Text(
                wrKeepCompounds(
                  response.enps == null
                      ? '– / $kEnpsMaxScore'
                      : '${response.enps} / $kEnpsMaxScore',
                ),
                key: const Key('wr_org_survey_result_enps'),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: WrTokens.textTitle,
                ),
              ),
              const SizedBox(height: 4),
              if (enpsBenchmark != null && enpsBenchmark.isComparable) ...[
                const SizedBox(height: 4),
                Text(
                  wrKeepCompounds(
                    tr(
                      'Mặt bằng chung ẩn danh: '
                          '${_fmt(enpsBenchmark.value!)} / $kEnpsMaxScore',
                      'Anonymous wider picture: '
                          '${_fmt(enpsBenchmark.value!)} / $kEnpsMaxScore',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ] else if (anyComparable) ...[
                const SizedBox(height: 4),
                Text(
                  wrKeepCompounds(
                    tr(
                      'Chưa đủ dữ liệu để so sánh phần này.',
                      'Not enough data to compare this part yet.',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ],
              if (industry[null] case final ib?
                  when ib.source == BenchmarkSource.live && ib.value != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    wrKeepCompounds(
                      '${tr('Cùng lĩnh vực', 'Same field')}: '
                      '${_fmt(ib.value!)} / $kEnpsMaxScore',
                    ),
                    key: const Key('wr_org_survey_industry_row_enps'),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (loadFailed)
          _LoadError(
            message: tr(
              'Chưa tải được phần so sánh.',
              'Could not load the comparison.',
            ),
            onRetry: () =>
                ref.invalidate(wrOrgSurveyBenchmarkProvider(response.industry)),
            retryKey: const Key('wr_org_survey_benchmark_retry'),
          )
        else if (nothingToCompare)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              wrKeepCompounds(
                tr(
                  'Mặt bằng chung sẽ hiện khi có đủ $kOrgSurveyMinSample người '
                      'tham gia. Hiện đã có $people người.',
                  'The overall comparison appears once $kOrgSurveyMinSample '
                      'people have taken part. So far: $people.',
                ),
              ),
              key: const Key('wr_org_survey_no_benchmark'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: WrTokens.textSecondary,
              ),
            ),
          ),
        const SizedBox(height: 4),

        Text(
          wrKeepCompounds(
            tr(
              'Cảm ơn bạn đã đóng góp. Câu trả lời của bạn đã được gộp vào dữ '
                  'liệu benchmark ẩn danh, không ảnh hưởng đến những lần nhìn '
                  'lại hay Dấu ấn hành trình cá nhân.',
              'Thank you for contributing. Your answers have been pooled into '
                  'anonymous benchmark data. They do not affect your own '
                  'look-backs or Journey marks.',
            ),
          ),
          key: const Key('wr_org_survey_result_thanks'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            height: 1.6,
            color: WrTokens.textMuted,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            key: const Key('wr_org_survey_back_to_profile'),
            onPressed: () => _backToProfile(context),
            style: OutlinedButton.styleFrom(
              backgroundColor: WrTokens.bgSubtle,
              foregroundColor: WrTokens.textPrimary,
              minimumSize: const Size(double.infinity, 48),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              side: BorderSide(color: WrTokens.borderControl),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              wrKeepCompounds(tr('Về Hồ sơ', 'Back to Profile')),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const _WithdrawButton(),
      ],
    );
  }
}

String _fmt(double v) => v.toStringAsFixed(1);

void _backToProfile(BuildContext context) {
  final router = GoRouter.of(context);
  String path() => router.routerDelegate.currentConfiguration.uri.path;
  while (router.canPop() && path() != '/profile') {
    final before = path();
    router.pop();
    if (path() == before) break;
  }
  if (path() != '/profile') router.go('/profile');
}

// ---------------------------------------------------------------------------

class _AreaBar extends StatelessWidget {
  const _AreaBar({
    required this.area,
    required this.mine,
    required this.benchmark,
    this.industryBenchmark,
  });

  final OrgSurveyArea area;
  final double? mine;
  final OrgSurveyBenchmark? benchmark;
  final OrgSurveyBenchmark? industryBenchmark;

  @override
  Widget build(BuildContext context) {
    final benchValue = benchmark?.isComparable == true
        ? benchmark!.value
        : null;
    final standing = orgSurveyStanding(mine: mine, benchmark: benchValue);
    final industryValue = industryBenchmark?.source == BenchmarkSource.live
        ? industryBenchmark!.value
        : null;
    final standingText = benchValue == null && mine != null
        ? '${_fmt(mine!)} / $kOrgSurveyMaxScore'
        : standing.label;
    final minePct = mine == null ? 0 : orgSurveyPercent(mine!);
    final benchPct = benchValue == null ? 0 : orgSurveyPercent(benchValue);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                wrKeepCompounds(area.label),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.textTitle,
                ),
              ),
            ),
            Text(
              wrKeepCompounds(standingText),
              key: Key('wr_org_survey_standing_${area.code}'),
              style: TextStyle(fontSize: 12.5, color: WrTokens.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, c) => SizedBox(
            height: 7,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: WrTokens.bgSubtle,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                if (benchValue != null)
                  Container(
                    width: c.maxWidth * benchPct / 100,
                    decoration: BoxDecoration(
                      color: WrTokens.benchBar,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                if (mine != null)
                  Container(
                    width: c.maxWidth * minePct / 100,
                    decoration: BoxDecoration(
                      color: WrTokens.accentAqua,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (industryValue != null) ...[
          const SizedBox(height: 6),
          Row(
            key: Key('wr_org_survey_industry_row_${area.code}'),
            children: [
              Expanded(
                child: Text(
                  wrKeepCompounds(tr('Cùng lĩnh vực', 'Same field')),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ),
              Text(
                wrKeepCompounds('${_fmt(industryValue)} / $kOrgSurveyMaxScore'),
                style: TextStyle(fontSize: 12.5, color: WrTokens.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, c) => Stack(
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: WrTokens.bgSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Container(
                  height: 4,
                  width: c.maxWidth * orgSurveyPercent(industryValue) / 100,
                  decoration: BoxDecoration(
                    color: WrTokens.accentNavy.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _dot(WrTokens.accentAqua),
        const SizedBox(width: 6),
        Text(
          wrKeepCompounds(tr('Bạn', 'You')),
          style: TextStyle(fontSize: 12.5, color: WrTokens.textSecondary),
        ),
        const SizedBox(width: 16),
        _dot(WrTokens.benchBar),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            wrKeepCompounds(
              tr('Mặt bằng chung (ẩn danh)', 'Wider picture (anonymous)'),
            ),
            style: TextStyle(fontSize: 12.5, color: WrTokens.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _dot(Color color) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

// ---------------------------------------------------------------------------

class _WithdrawButton extends ConsumerStatefulWidget {
  const _WithdrawButton();

  @override
  ConsumerState<_WithdrawButton> createState() => _WithdrawButtonState();
}

class _WithdrawButtonState extends ConsumerState<_WithdrawButton> {
  bool _busy = false;

  Future<void> _withdraw() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(wrKeepCompounds(tr('Ngừng tham gia?', 'Stop taking part?'))),
        content: Text(
          wrKeepCompounds(
            tr(
              'Mọi câu trả lời khảo sát tổ chức của bạn sẽ bị xoá và không còn '
                  'được tính vào dữ liệu tổng hợp. Những lần nhìn lại của bạn '
                  'không bị ảnh hưởng.',
              'All your organisation survey answers will be deleted and no '
                  'longer counted in the pooled data. Your look-backs are '
                  'unaffected.',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(wrKeepCompounds(tr('Giữ lại', 'Keep them'))),
          ),
          TextButton(
            key: const Key('wr_org_survey_withdraw_confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(wrKeepCompounds(tr('Xoá', 'Delete'))),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(wrOrgSurveyRepositoryProvider).withdraw();
      ref.invalidate(wrOrgSurveyLatestProvider);
      ref.invalidate(wrOrgSurveyBenchmarkProvider);
      if (!mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router != null && router.canPop()) {
        router.pop();
      } else if (router != null) {
        router.go('/profile');
      } else {
        Navigator.of(context).maybePop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wrKeepCompounds(
              tr(
                'Chưa xoá được. Bạn thử lại sau nhé.',
                'Could not delete. Please try again later.',
              ),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: const Key('wr_org_survey_withdraw'),
      onPressed: _busy ? null : _withdraw,
      child: Text(
        wrKeepCompounds(
          _busy
              ? tr('Đang xoá…', 'Deleting…')
              : tr(
                  'Ngừng tham gia và xoá câu trả lời',
                  'Stop taking part and delete my answers',
                ),
        ),
        style: TextStyle(fontSize: 14, color: WrTokens.destructive),
      ),
    );
  }
}
