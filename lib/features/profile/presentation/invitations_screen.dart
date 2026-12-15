import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/wr_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/theme/wr_theme.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../l10n/app_localizations.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final invitationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(wrRepositoryProvider).getInvitations();
});

class InvitationActionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String> accept(String token) async {
    state = const AsyncLoading();
    try {
      final orgName = await ref
          .read(wrRepositoryProvider)
          .acceptInvitation(token);
      ref.invalidate(invitationsProvider);
      state = const AsyncData(null);
      return orgName;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> decline(String invitationId) async {
    state = const AsyncLoading();
    try {
      await ref.read(wrRepositoryProvider).declineInvitation(invitationId);
      ref.invalidate(invitationsProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final invitationActionProvider =
    AsyncNotifierProvider<InvitationActionNotifier, void>(
      InvitationActionNotifier.new,
    );

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class InvitationsScreen extends ConsumerStatefulWidget {
  const InvitationsScreen({super.key});

  @override
  ConsumerState<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState extends ConsumerState<InvitationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  String _formatDate(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _handleAccept(Map<String, dynamic> inv) async {
    final l10n = AppLocalizations.of(context)!;
    final orgName = inv['org_name'] as String? ?? '';
    final role = inv['role'] as String? ?? '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(wrKeepCompounds(l10n.invitationsAcceptTitle)),
        content: Text(wrKeepCompounds(l10n.invitationsAcceptBody(orgName, role))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(wrKeepCompounds(l10n.commonCancel)),
          ),
          TextButton(
            key: const Key('invitations_confirm_accept'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              wrKeepCompounds(l10n.invitationsAcceptBtn),
              style: TextStyle(color: WrTokens.accentCoral),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final joinedOrg = await ref
          .read(invitationActionProvider.notifier)
          .accept(inv['token'] as String);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(wrKeepCompounds(l10n.invitationsAcceptSuccess(joinedOrg)))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.invitationsAcceptError))));
      }
    }
  }

  Future<void> _handleDecline(Map<String, dynamic> inv) async {
    final l10n = AppLocalizations.of(context)!;
    final orgName = inv['org_name'] as String? ?? '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(wrKeepCompounds(l10n.invitationsDeclineTitle)),
        content: Text(wrKeepCompounds(l10n.invitationsDeclineBody(orgName))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(wrKeepCompounds(l10n.commonCancel)),
          ),
          TextButton(
            key: const Key('invitations_confirm_decline'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              wrKeepCompounds(l10n.invitationsDeclineBtn),
              style: TextStyle(color: WrTokens.destructive),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(invitationActionProvider.notifier)
          .decline(inv['id'] as String);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.invitationsDeclineSuccess))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.invitationsDeclineError))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final invAsync = ref.watch(invitationsProvider);
    final actionState = ref.watch(invitationActionProvider);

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
              label: l10n.invitationsTitle,
              closeLabel: tr('Đóng', 'Close'),
              onClose: () => Navigator.of(context).maybePop(),
              contentPadding: EdgeInsets.zero,
              child: invAsync.when(
                loading: () => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: WrTokens.ctaBg),
                  ),
                ),
                error: (_, __) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      wrKeepCompounds(l10n.invitationsEmpty),
                      style: WrTextStyles.body,
                    ),
                  ),
                ),
                data: (invitations) {
                  final now = DateTime.now();

                  final pending = invitations.where((i) {
                    final exp = DateTime.tryParse(
                      i['expires_at'] as String? ?? '',
                    );
                    return i['status'] == 'pending' &&
                        (exp == null || exp.isAfter(now));
                  }).toList();

                  final expired = invitations.where((i) {
                    final exp = DateTime.tryParse(
                      i['expires_at'] as String? ?? '',
                    );
                    return i['status'] == 'pending' &&
                        exp != null &&
                        exp.isBefore(now);
                  }).toList();

                  final processed = invitations
                      .where(
                        (i) => [
                          'accepted',
                          'declined',
                          'cancelled',
                        ].contains(i['status']),
                      )
                      .toList();

                  return SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.72,
                    child: Column(
                      children: [
                        TabBar(
                          controller: _tabs,
                          labelColor: WrTokens.accentCoral,
                          unselectedLabelColor: WrTokens.textMuted,
                          indicatorColor: WrTokens.accentCoral,
                          labelStyle: WrTextStyles.body.copyWith(fontSize: 14.5),
                          tabs: [
                            Tab(text: l10n.invitationsPending),
                            Tab(text: l10n.invitationsExpired),
                            Tab(text: l10n.invitationsProcessed),
                          ],
                        ),
                        Expanded(
                          child: Stack(
                            children: [
                              TabBarView(
                                controller: _tabs,
                                children: [
                                  _InvitationTab(
                                    key: const Key('tab_pending'),
                                    invitations: pending,
                                    emptyMessage: l10n.invitationsNoPending,
                                    showActions: true,
                                    onAccept: _handleAccept,
                                    onDecline: _handleDecline,
                                    formatDate: _formatDate,
                                    l10n: l10n,
                                  ),
                                  _InvitationTab(
                                    key: const Key('tab_expired'),
                                    invitations: expired,
                                    emptyMessage: l10n.invitationsNoExpired,
                                    showActions: false,
                                    onAccept: _handleAccept,
                                    onDecline: _handleDecline,
                                    formatDate: _formatDate,
                                    l10n: l10n,
                                  ),
                                  _InvitationTab(
                                    key: const Key('tab_processed'),
                                    invitations: processed,
                                    emptyMessage: l10n.invitationsNoProcessed,
                                    showActions: false,
                                    onAccept: _handleAccept,
                                    onDecline: _handleDecline,
                                    formatDate: _formatDate,
                                    l10n: l10n,
                                  ),
                                ],
                              ),
                              if (actionState.isLoading)
                                ColoredBox(
                                  color: Colors.black26,
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: WrTokens.ctaBg,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab content
// ---------------------------------------------------------------------------

class _InvitationTab extends StatelessWidget {
  const _InvitationTab({
    super.key,
    required this.invitations,
    required this.emptyMessage,
    required this.showActions,
    required this.onAccept,
    required this.onDecline,
    required this.formatDate,
    required this.l10n,
  });

  final List<Map<String, dynamic>> invitations;
  final String emptyMessage;
  final bool showActions;
  final Future<void> Function(Map<String, dynamic>) onAccept;
  final Future<void> Function(Map<String, dynamic>) onDecline;
  final String Function(String) formatDate;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    if (invitations.isEmpty) {
      return Center(
        child: Text(
          wrKeepCompounds(emptyMessage),
          style: WrTextStyles.body.copyWith(color: WrTokens.textMuted),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: invitations.length,
      itemBuilder: (ctx, i) => _InvitationCard(
        key: Key('invitation_${invitations[i]['id']}'),
        invitation: invitations[i],
        showActions: showActions,
        onAccept: onAccept,
        onDecline: onDecline,
        formatDate: formatDate,
        l10n: l10n,
      ),
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({
    super.key,
    required this.invitation,
    required this.showActions,
    required this.onAccept,
    required this.onDecline,
    required this.formatDate,
    required this.l10n,
  });

  final Map<String, dynamic> invitation;
  final bool showActions;
  final Future<void> Function(Map<String, dynamic>) onAccept;
  final Future<void> Function(Map<String, dynamic>) onDecline;
  final String Function(String) formatDate;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final orgName = invitation['org_name'] as String? ?? '';
    final role = invitation['role'] as String? ?? '';
    final department = invitation['department'] as String?;
    final status = invitation['status'] as String? ?? '';
    final expiresAt = invitation['expires_at'] as String? ?? '';

    final now = DateTime.now();
    final expDt = DateTime.tryParse(expiresAt);
    final isExpired = expDt != null && expDt.isBefore(now);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: WrCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Org icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: WrTokens.accentNavySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.business_outlined,
                    color: WrTokens.accentNavy,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wrKeepCompounds(orgName),
                        style: WrTextStyles.hMedium.copyWith(
                          color: WrTokens.textTitle,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _Chip(role),
                          if (department != null && department.isNotEmpty)
                            Text(
                              wrKeepCompounds('• $department'),
                              style: WrTextStyles.body.copyWith(
                                fontSize: 13.5,
                                color: WrTokens.textMuted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Icon(
                              Icons.access_time,
                              size: 12,
                              color: WrTokens.textMuted,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              wrKeepCompounds(isExpired
                                  ? l10n.invitationsExpiredAt(
                                      formatDate(expiresAt),
                                    )
                                  : l10n.invitationsExpiresAt(
                                      formatDate(expiresAt),
                                    )),
                              style: WrTextStyles.body.copyWith(
                                fontSize: 12.5,
                                color: WrTokens.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadge(status: status, isExpired: isExpired, l10n: l10n),
              ],
            ),
            if (showActions && status == 'pending' && !isExpired) ...[
              const SizedBox(height: 12),
              Divider(height: 1, color: WrTokens.divider),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      key: Key('decline_${invitation['id']}'),
                      onPressed: () => onDecline(invitation),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: WrTokens.destructive,
                        side: BorderSide(color: WrTokens.destructive),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(wrKeepCompounds(l10n.invitationsDeclineBtn)),
                    ),
                    ElevatedButton(
                      key: Key('accept_${invitation['id']}'),
                      onPressed: () => onAccept(invitation),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: WrTokens.ctaBg,
                        foregroundColor: WrTokens.ctaFg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(wrKeepCompounds(l10n.invitationsAcceptBtn)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: WrTokens.borderControl),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        wrKeepCompounds(label),
        style: WrTextStyles.body.copyWith(
          fontSize: 12.5,
          color: WrTokens.textTitle,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.status,
    required this.isExpired,
    required this.l10n,
  });

  final String status;
  final bool isExpired;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'accepted':
        bg = WrTokens.successBg;
        fg = WrTokens.success;
        label = l10n.invitationsAccepted;
      case 'declined':
        bg = WrTokens.bgSubtle;
        fg = WrTokens.textMuted;
        label = l10n.invitationsDeclined;
      case 'cancelled':
        bg = WrTokens.destructive.withValues(alpha: 0.12);
        fg = WrTokens.destructive;
        label = l10n.invitationsCancelled;
      default:
        if (isExpired) {
          bg = WrTokens.destructive.withValues(alpha: 0.12);
          fg = WrTokens.destructive;
          label = l10n.invitationsExpired;
        } else {
          bg = WrTokens.accentCoralSoft;
          fg = WrTokens.accentCoral;
          label = l10n.invitationsPending;
        }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        wrKeepCompounds(label),
        style: WrTextStyles.body.copyWith(fontSize: 12.5, color: fg),
      ),
    );
  }
}
