// Màn quản lý quyền đọc theo từng ghi nhận của Người đồng hành (AI chat).
//
// Chốt 2A + Điểm bổ sung #4:
// - Lựa chọn từng ghi nhận ở đây CHỈ áp dụng cho Người đồng hành (trò chuyện AI).
// - Mục Diễn biến vẫn hoạt động theo công tắc AI chung ở trên.
// - Ghi nhận mới luôn ở trạng thái chưa chia sẻ (`ai_shared = false`).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_ai_consent_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_ai_disclosure.dart';
import '../../../core/logic/wr_relative_day.dart';
import '../../../core/models/wr_episode.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_ai_consent_sheet.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../ai_consent_providers.dart';
import '../wr_providers.dart';

class WrAiPermissionsScreen extends ConsumerStatefulWidget {
  const WrAiPermissionsScreen({super.key});

  @override
  ConsumerState<WrAiPermissionsScreen> createState() =>
      _WrAiPermissionsScreenState();
}

class _WrAiPermissionsScreenState extends ConsumerState<WrAiPermissionsScreen> {
  bool _saving = false;

  Future<void> _toggleMaster(bool turnOn) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      if (turnOn) {
        await _askConsent();
      } else {
        final ok = await ref.read(wrAiConsentControllerProvider).revoke();
        if (!mounted) return;
        if (!ok) _showSaveError();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Tách khỏi `_toggleMaster`: trong khối try/finally, bộ kiểm tra không nhận ra
  // `if (!mounted) return`, báo nhắc nhở và làm bước analyze của Codemagic dừng.
  Future<void> _askConsent() async {
    final current = await ref.read(wrAiConsentProvider.future);
    if (current.isGranted || !mounted) return;
    if (current.hasAnswered) {
      await showWrAiConsentSheet(context, companion: true);
    } else {
      await ensureAiConsent(context, ref, companion: true);
    }
  }

  Future<void> _setEpisodes(List<String> ids, bool shared) async {
    if (_saving || ids.isEmpty) return;
    setState(() => _saving = true);
    final ok = await ref
        .read(wrAiConsentControllerProvider)
        .setEpisodesShared(ids, shared);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) _showSaveError();
  }

  Future<void> _revokeAll() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await ref
        .read(wrAiConsentControllerProvider)
        .revokeAllPermissions();
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wrKeepCompounds(
              tr(
                'Đã thu hồi toàn bộ quyền đọc',
                'Revoked all reading permissions',
              ),
            ),
          ),
        ),
      );
    } else {
      _showSaveError();
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wrKeepCompounds(
            tr(
              'Chưa lưu được. Bạn kiểm tra mạng rồi thử lại.',
              'Not saved. Check your connection and try again.',
            ),
          ),
        ),
      ),
    );
  }

  String _titleFor(ReflectionEpisode ep, Map<String, String> situationLabels) {
    final code = ep.situationCode;
    if (code != null) {
      final label = situationLabels[code]?.trim();
      if (label != null && label.isNotEmpty) return label;
    }
    final meaning = ep.draftMeaning?.trim();
    if (meaning != null && meaning.isNotEmpty) return meaning;
    return ep.humanMoment.label;
  }

  bool _isLast7Days(ReflectionEpisode ep) {
    final at = ep.openedAt;
    if (at == null) return false;
    final days = wrDaysAgo(at);
    return days >= 0 && days < 7;
  }

  bool _isStory(ReflectionEpisode ep) => ep.state.meaningAlreadySettled;

  @override
  Widget build(BuildContext context) {
    final consent =
        ref.watch(wrAiConsentProvider).valueOrNull ?? WrAiConsent.unknown;
    final masterOn = consent.isGranted;
    final episodesAsync = ref.watch(wrAllEpisodesForPermissionsProvider);
    final episodes = (episodesAsync.valueOrNull ?? const <ReflectionEpisode>[])
        .where((e) => e.id != null)
        .toList(growable: false);
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final situationLabels = {
      for (final s in situations) s.code: s.text,
    };

    final counts = ref.watch(wrAiSharedCountsProvider);
    final last7d = episodes.where(_isLast7Days).toList(growable: false);
    final stories = episodes.where(_isStory).toList(growable: false);
    final allLast7dShared =
        last7d.isNotEmpty && last7d.every((e) => e.aiShared);
    final allStoriesShared =
        stories.isNotEmpty && stories.every((e) => e.aiShared);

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
              scrollable: false,
              label: tr(
                'Người đồng hành được đọc gì',
                'What the companion can read',
              ),
              closeLabel: tr('Xong', 'Done'),
              onClose: () => Navigator.of(context).maybePop(),
              contentPadding: EdgeInsets.zero,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  _MasterSwitchCard(
                    on: masterOn,
                    saving: _saving,
                    onChanged: _toggleMaster,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('wr_ai_permissions_scope_note'),
                    decoration: BoxDecoration(
                      color: WrTokens.bgSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: WrTokens.borderControl),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: WrParagraph(
                      tr(
                        'Lựa chọn từng ghi nhận ở đây chỉ áp dụng cho Người '
                            'đồng hành (trò chuyện AI). Mục Diễn biến vẫn hoạt '
                            'động theo công tắc AI chung ở trên.',
                        'Choosing individual entries here applies only to the '
                            'Reflection companion (AI chat). The Story section '
                            'still follows the main AI switch above.',
                      ),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: WrTokens.textSecondary,
                        height: 1.55,
                      ),
                      textAlign: TextAlign.start,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Đang chia sẻ ${counts.shared}/${counts.total}. '
                            'Ghi nhận mới luôn ở trạng thái chưa chia sẻ.',
                        'Sharing ${counts.shared}/${counts.total}. '
                            'New entries always start unshared.',
                      ),
                    ),
                    key: const Key('wr_ai_permissions_counter'),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textPrimary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _GroupPill(
                        key: const Key('wr_ai_permissions_group_7d'),
                        label: tr(
                          '7 ngày gần đây (${last7d.length})',
                          'Last 7 days (${last7d.length})',
                        ),
                        selected: allLast7dShared,
                        onTap: (_saving || last7d.isEmpty)
                            ? null
                            : () => _setEpisodes(
                                last7d.map((e) => e.id!).toList(),
                                !allLast7dShared,
                              ),
                      ),
                      _GroupPill(
                        key: const Key('wr_ai_permissions_group_story'),
                        label: tr(
                          'Câu chuyện (${stories.length})',
                          'Stories (${stories.length})',
                        ),
                        selected: allStoriesShared,
                        onTap: (_saving || stories.isEmpty)
                            ? null
                            : () => _setEpisodes(
                                stories.map((e) => e.id!).toList(),
                                !allStoriesShared,
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      key: const Key('wr_ai_permissions_revoke_all'),
                      onPressed: _saving ? null : _revokeAll,
                      icon: const Icon(Icons.block_outlined, size: 17),
                      label: Text(
                        wrKeepCompounds(
                          tr(
                            'Thu hồi toàn bộ quyền',
                            'Revoke all permissions',
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: WrTokens.destructive,
                        side: BorderSide(color: WrTokens.borderControl),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (episodesAsync.isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  else if (episodes.isEmpty)
                    Container(
                      key: const Key('wr_ai_permissions_empty'),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: WrTokens.bgSubtle,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        wrKeepCompounds(
                          tr(
                            'Bạn chưa có ghi nhận nào để chia sẻ.',
                            'You do not have any entries to share yet.',
                          ),
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          color: WrTokens.textSecondary,
                        ),
                      ),
                    )
                  else
                    for (final ep in episodes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _EpisodePermissionRow(
                          key: Key('wr_ai_permissions_ep_${ep.id}'),
                          title: _titleFor(ep, situationLabels),
                          subtitle: ep.openedAt != null
                              ? wrRelativeDay(ep.openedAt!)
                              : '',
                          checked: ep.aiShared,
                          enabled: !_saving,
                          onChanged: (v) =>
                              _setEpisodes([ep.id!], v ?? false),
                        ),
                      ),
                  const SizedBox(height: 12),
                  Divider(height: 1, color: WrTokens.divider),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      key: const Key('wr_ai_permissions_disclosure_link'),
                      onPressed: () => context.push(kWrAiRevokePath),
                      child: Text(
                        wrKeepCompounds(
                          tr(
                            'Xem bản công bố dữ liệu AI',
                            'View AI data disclosure',
                          ),
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: WrTokens.accentAquaText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MasterSwitchCard extends StatelessWidget {
  const _MasterSwitchCard({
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
      key: const Key('wr_ai_permissions_master_card'),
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
                    tr(
                      'Quyền đọc của Người đồng hành',
                      'Companion reading permission',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: WrTokens.textTitle,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  wrKeepCompounds(
                    on ? tr('Đang bật', 'On') : tr('Đang tắt', 'Off'),
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: on
                        ? WrTokens.accentAquaText
                        : WrTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            key: const Key('wr_ai_permissions_master_switch'),
            value: on,
            onChanged: saving ? null : onChanged,
            activeThumbColor: WrTokens.accentAquaText,
          ),
        ],
      ),
    );
  }
}

class _GroupPill extends StatelessWidget {
  const _GroupPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final activeFg = WrTokens.isDark ? WrTokens.bgApp : WrTokens.onDark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? WrTokens.accentNavy : WrTokens.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? WrTokens.accentNavy : WrTokens.borderControl,
          ),
        ),
        child: Text(
          wrKeepCompounds(label),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: onTap == null
                ? WrTokens.textMuted
                : (selected ? activeFg : WrTokens.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _EpisodePermissionRow extends StatelessWidget {
  const _EpisodePermissionRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.checked,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool checked;
  final bool enabled;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WrTokens.bgCard,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: checked ? WrTokens.accentAquaText : WrTokens.borderControl,
        ),
      ),
      child: CheckboxListTile(
        value: checked,
        onChanged: enabled ? onChanged : null,
        activeColor: WrTokens.accentAquaText,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        title: Text(
          wrKeepCompounds(title),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.4,
          ),
        ),
        subtitle: subtitle.isEmpty
            ? null
            : Text(
                wrKeepCompounds(subtitle),
                style: TextStyle(
                  fontSize: 12.5,
                  color: WrTokens.textMuted,
                ),
              ),
      ),
    );
  }
}
