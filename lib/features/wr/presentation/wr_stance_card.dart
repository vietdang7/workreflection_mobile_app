// Khối "Tâm thế đang hình thành" ở đầu Nhật ký thực hành.
//
// Trước 22/12/2026 khối này nằm ở màn riêng "Tâm thế & duy trì", còn Nhật ký có
// một bản khác không nhớ câu trả lời. Khách chốt gộp về Nhật ký (CT-2, L-37,
// L-38 của bản chỉnh sửa 18/12/2026), nên chỉ còn khối này.
//
// Câu tâm thế dựng từ dữ liệu thật bằng [buildStanceObservation], chưa đủ dữ
// liệu thì nói rõ. "Đúng với mình" và "Ghi lại" (tự gọi tên) ghi một Cột mốc vào
// Career Memory. "Chưa đúng lắm" giữ nguyên bản đọc đang hiện và đọc lại sau
// [kWrRereadAfterDisagree] lần nhìn lại (`rules/thresholds.json`).
//
// Khối này sinh bằng luật và mẫu câu nên thuộc tầng Điều nhận ra, miễn phí cho
// mọi người (CT-2). "Câu tâm thế" Premium trong `rules/premium.json` là bản do
// AI viết, app chưa có.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/wr_content_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_career_memory_rules.dart'
    show kMilestoneBehavior;
import '../../../core/logic/wr_practice_v47.dart';
import '../../../core/logic/wr_thresholds.dart';
import '../../../core/models/wr_content.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_small_button.dart';
import '../growth_providers.dart';
import '../wr_providers.dart';

class WrStanceCard extends ConsumerStatefulWidget {
  const WrStanceCard({super.key, this.onFixRequested});

  /// Mở tấm sửa đầu vào ("Chưa đúng lắm", `task-06` gắn `showWrFixReadingSheet`).
  final VoidCallback? onFixRequested;

  @override
  ConsumerState<WrStanceCard> createState() => _WrStanceCardState();
}

class _WrStanceCardState extends ConsumerState<WrStanceCard> {
  String? _feedback; // 'yes', 'no', 'own', null

  /// Bản đọc đang giữ sau "Chưa đúng lắm" và số lần nhìn lại lúc bấm.
  String? _keptText;
  int? _keptAt;
  String? _ownText;
  bool _writing = false;
  bool _busy = false;
  final _ownController = TextEditingController();

  static const _prefStanceFbKey = 'wr_stance_feedback';
  static const _prefStanceOwnKey = 'wr_stance_own_text';
  static const _prefStanceKeptKey = 'wr_stance_kept_text';
  static const _prefStanceKeptAtKey = 'wr_stance_kept_at';

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  @override
  void dispose() {
    _ownController.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        final fb = sp.getString(_prefStanceFbKey);
        // 'paused' là trạng thái của bản cũ, nghĩa như "Chưa đúng lắm".
        _feedback = fb == 'paused' ? 'no' : fb;
        _keptText = sp.getString(_prefStanceKeptKey);
        _keptAt = sp.getInt(_prefStanceKeptAtKey);
        _ownText = sp.getString(_prefStanceOwnKey);
      });
    } catch (_) {}
  }

  Future<void> _saveFeedback(String? fb) async {
    setState(() {
      _feedback = fb;
      _writing = false;
    });
    try {
      final sp = await SharedPreferences.getInstance();
      if (fb == null) {
        await sp.remove(_prefStanceFbKey);
      } else {
        await sp.setString(_prefStanceFbKey, fb);
      }
    } catch (_) {}
  }

  /// Ghi một Cột mốc vào Career Memory. Trả về false khi không ghi được.
  Future<bool> _writeMilestone(String text) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return false;
    try {
      await ref
          .read(wrContentRepositoryProvider)
          .insertMemoryEvent(
            CareerMemoryEvent(
              id: '${DateTime.now().millisecondsSinceEpoch}s',
              userId: userId,
              behavior: kMilestoneBehavior,
              reflectionText: text,
            ),
          );
      ref.invalidate(practiceMemoryEventsProvider);
      ref.invalidate(wrMemoryEventsProvider);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(
                tr(
                  'Chưa ghi nhận được. Thử lại.',
                  'Could not save it. Try again.',
                ),
              ),
            ),
          ),
        );
      }
      return false;
    }
  }

  /// "Đúng với tôi" (script `confirmStance`): một lần người dùng nhận ra mình,
  /// nên ghi vào hành trình.
  Future<void> _confirmStance() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await _writeMilestone(
      tr(
        'Bạn xác nhận một tâm thế đang hình thành',
        'You confirmed a stance that is taking shape',
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) await _saveFeedback('yes');
  }

  /// "Ghi lại" (script `saveStanceOwn`): cách gọi của người dùng thay cho câu
  /// của hệ thống, và được lưu như một mốc trong hành trình. Để trống thì chỉ
  /// đóng ô viết.
  Future<void> _saveOwnText(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) {
      setState(() => _writing = false);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await _writeMilestone(
      tr(
        'Bạn tự gọi tên điều đang hình thành: “$text”',
        'You named what is taking shape: “$text”',
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    setState(() {
      _ownText = text;
      _writing = false;
      _feedback = 'own';
    });
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_prefStanceOwnKey, text);
      await sp.setString(_prefStanceFbKey, 'own');
    } catch (_) {}
  }

  /// "Chưa đúng lắm": giữ nguyên bản đọc, nhớ mốc để biết khi nào đọc lại.
  Future<void> _disagree(String stance) async {
    final seen = ref.read(wrEpisodeHistoryProvider).valueOrNull?.length;
    setState(() {
      _keptText = stance;
      _keptAt = seen;
    });
    await _saveFeedback('no');
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_prefStanceKeptKey, stance);
      if (seen != null) await sp.setInt(_prefStanceKeptAtKey, seen);
    } catch (_) {}
    widget.onFixRequested?.call();
  }

  /// Đủ số lần nhìn lại sau "Chưa đúng lắm" thì bỏ bản cũ, đọc lại từ đầu. Bản
  /// cũ chưa lưu mốc thì tính từ lúc mở màn này.
  void _maybeReread(int? looked) {
    if (_feedback != 'no' || looked == null) return;
    final at = _keptAt;
    if (at == null) {
      _keptAt = looked;
      SharedPreferences.getInstance()
          .then((sp) => sp.setInt(_prefStanceKeptAtKey, looked))
          .ignore();
      return;
    }
    if (looked - at < kWrRereadAfterDisagree) return;
    _feedback = null;
    _keptText = null;
    _keptAt = null;
    SharedPreferences.getInstance().then((sp) async {
      await sp.remove(_prefStanceFbKey);
      await sp.remove(_prefStanceKeptKey);
      await sp.remove(_prefStanceKeptAtKey);
    }).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final events =
        ref.watch(practiceMemoryEventsProvider).valueOrNull ?? const [];
    final notes = ref.watch(practiceStepNotesProvider).valueOrNull ?? const {};
    final themes = ref.watch(practiceThemesProvider).valueOrNull ?? const [];
    _maybeReread(ref.watch(wrEpisodeHistoryProvider).valueOrNull?.length);
    final stance = buildStanceObservation(
      events: events,
      notes: notes.values.toList(),
      themeTitles: {for (final t in themes) t.themeId: t.title},
    );
    return _buildStanceCard(
      _feedback == 'no' ? (_keptText ?? stance) : stance,
      themeTitles: {for (final t in themes) t.title},
    );
  }

  Widget _eyebrow(String text) => WrEyebrow(text, color: WrTokens.accentCoral);

  /// Bản mẫu in đậm câu trích và tên chủ đề trong câu tâm thế.
  List<TextSpan> _boldParts(String stance, Set<String> themeTitles) {
    final names = [
      for (final t in themeTitles)
        if (t.trim().isNotEmpty) RegExp.escape(t),
    ]..sort((a, b) => b.length.compareTo(a.length));
    final parts = RegExp(['“[^”]*”', ...names].join('|'));
    final spans = <TextSpan>[];
    stance.splitMapJoin(
      parts,
      onMatch: (m) {
        spans.add(
          TextSpan(
            text: wrKeepCompounds(m[0]!),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
        return '';
      },
      onNonMatch: (s) {
        spans.add(TextSpan(text: wrKeepCompounds(s)));
        return '';
      },
    );
    return spans;
  }

  Widget _buildStanceCard(
    String? stance, {
    Set<String> themeTitles = const {},
  }) {
    if (_ownText != null) {
      return WrCard(
        key: const Key('wr_stance_own'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _eyebrow(tr('BẠN TỰ GỌI TÊN', 'YOU NAMED IT YOURSELF')),
            const SizedBox(height: 9),
            Text(
              wrKeepCompounds('“$_ownText”'),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 16,
                fontStyle: FontStyle.italic,
                height: 1.6,
                color: WrTokens.textTitle,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(
                tr(
                  'Cách gọi này là của bạn. Những lần thực hành tới sẽ được đọc lại dựa trên nó.',
                  'This wording is yours. Your next practices will be read back with it as the base.',
                ),
              ),
              style: TextStyle(
                fontSize: 13.5,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                setState(() {
                  _ownText = null;
                  _feedback = null;
                  _writing = false;
                });
                try {
                  final sp = await SharedPreferences.getInstance();
                  await sp.remove(_prefStanceOwnKey);
                  await sp.remove(_prefStanceFbKey);
                } catch (_) {}
              },
              child: Center(
                child: Text(
                  wrKeepCompounds(
                    tr(
                      'Xem lại quan sát của hệ thống',
                      'See the app’s observation again',
                    ),
                  ),
                  style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_writing) {
      return WrCard(
        key: const Key('wr_stance_writing'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _eyebrow(tr('BẠN GỌI TÊN NÓ THẾ NÀO?', 'HOW WOULD YOU NAME IT?')),
            const SizedBox(height: 7),
            Text(
              wrKeepCompounds(
                tr(
                  'Không cần đúng chữ nghĩa. Viết theo cách bạn hay nói với chính mình cũng được.',
                  'It does not have to be precise. Write it the way you talk to yourself.',
                ),
              ),
              style: TextStyle(
                fontSize: 14,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: WrTokens.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: WrTokens.borderControl),
              ),
              child: TextField(
                key: const Key('wr_stance_own_field'),
                controller: _ownController,
                minLines: 3,
                maxLines: 5,
                style: TextStyle(fontSize: 15, color: WrTokens.textPrimary),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: tr(
                    'Ví dụ: Mình không nói ra sớm hơn, mình chỉ bớt thấy ngại khi chưa biết hết.',
                    'For example: I am not speaking up sooner, I just feel less uneasy when I do not know everything.',
                  ),
                  hintStyle: TextStyle(fontSize: 14, color: WrTokens.textMuted),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                WrSmallButton(
                  key: const Key('wr_stance_own_save'),
                  kind: WrSmallButtonKind.primary,
                  label: tr('Ghi lại', 'Save'),
                  onTap: _busy ? null : () => _saveOwnText(_ownController.text),
                ),
                WrSmallButton(
                  key: const Key('wr_stance_own_skip'),
                  kind: WrSmallButtonKind.ghost,
                  label: tr('Chưa gọi tên được', 'Cannot name it yet'),
                  onTap: () => setState(() => _writing = false),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (stance == null) {
      return WrCard(
        key: const Key('wr_stance_low_data'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _eyebrow(tr('Tâm thế đang hình thành', 'A stance taking shape')),
            const SizedBox(height: 8),
            Text(
              wrKeepCompounds(
                tr(
                  'Phần này cần ít nhất ba lần thử, trải trên hai chủ đề khác nhau, mới đọc được. Chưa đủ thì để trống còn hơn đoán.',
                  'This section needs at least three tries across two themes to read. Better to leave it quiet than guess.',
                ),
              ),
              style: _body,
            ),
            const SizedBox(height: 12),
            _nameItButton(),
          ],
        ),
      );
    }

    return WrCard(
      key: const Key('wr_stance_observation'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _eyebrow(tr('Tâm thế đang hình thành', 'A stance taking shape')),
          const SizedBox(height: 9),
          Text.rich(
            TextSpan(children: _boldParts(stance, themeTitles)),
            key: const Key('wr_stance_text'),
            style: TextStyle(
              fontSize: 15,
              height: 1.6,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 14),
          if (_feedback == 'yes' || _feedback == 'no') ...[
            Container(
              key: Key('wr_stance_$_feedback'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: WrTokens.bgSubtle,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                wrKeepCompounds(
                  _feedback == 'yes'
                      ? tr(
                          'Đã ghi nhận. Những lần thử tới sẽ được đọc tiếp từ đây.',
                          'Noted. Future tries will build from here.',
                        )
                      : tr(
                          'Đã ghi nhận. Bản đọc này được giữ nguyên và đọc lại sau $kWrRereadAfterDisagree lần nhìn lại nữa, vì một bản đọc lệch thường là dấu hiệu dữ liệu còn mỏng ở một phía.',
                          'Noted. This reading is kept as is and read again after $kWrRereadAfterDisagree more look-backs, since a reading that misses is often a sign that one side has little data.',
                        ),
                ),
                style: _body,
              ),
            ),
            if (_feedback == 'no') ...[
              const SizedBox(height: 10),
              _nameItButton(),
            ],
          ] else
            // Mỗi nút rộng vừa chữ; máy hẹp thì nút sau xuống dòng, chữ
            // trong nút không bị bẻ đôi.
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                WrSmallButton(
                  key: const Key('wr_stance_agree'),
                  kind: WrSmallButtonKind.ghost,
                  label: tr('Đúng với mình', 'Fits me'),
                  onTap: _busy ? null : _confirmStance,
                ),
                WrSmallButton(
                  key: const Key('wr_stance_not_quite'),
                  kind: WrSmallButtonKind.ghost,
                  label: tr('Chưa đúng lắm', 'Not quite'),
                  onTap: () => _disagree(stance),
                ),
              ],
            ),
        ],
      ),
    );
  }

  TextStyle get _body =>
      TextStyle(fontSize: 14.5, color: WrTokens.textSecondary, height: 1.6);

  /// Nút thật, không phải dòng chữ căn giữa (L-42).
  Widget _nameItButton() => WrSmallButton(
    key: const Key('wr_stance_name_now'),
    kind: WrSmallButtonKind.ghost,
    label: tr('Tự gọi tên', 'Name it yourself'),
    onTap: () => setState(() => _writing = true),
  );
}
