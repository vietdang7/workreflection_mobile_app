import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/wr/iap_providers.dart';
import '../l10n/wr_tr.dart';
import '../logic/wr_iap_catalog.dart';
import '../logic/wr_iap_renewal.dart';
import '../theme/wr_tokens.dart';
import 'wr_list_card.dart';
import 'wr_paragraph.dart';

class WrRenewalNoticeCard extends ConsumerWidget {
  const WrRenewalNoticeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(wrRenewalNoticeProvider);
    if (notice == null) return const SizedBox.shrink();

    final urgent = notice.kind == WrRenewalKind.willEnd;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: WrTokens.bgCard,
          borderRadius: BorderRadius.circular(kWrCardRadius),
          border: Border.all(
            color: urgent ? WrTokens.accentCoralMotif : WrTokens.borderControl,
            width: urgent ? 1.4 : 1,
          ),
          boxShadow: WrTokens.shadowCard,
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              wrKeepCompounds(notice.title),
              key: const Key('wr_renewal_notice_title'),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              wrKeepCompounds(notice.body),
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              key: const Key('wr_renewal_notice_manage'),
              onTap: () => openWrManageSubscriptions(context),
              child: Text(
                wrKeepCompounds(
                  tr('Quản lý gói đăng ký', 'Manage subscription'),
                ),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.accentNavy,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mở trang quản lý thuê bao của kho đang bán (App Store hoặc Google Play).
Future<void> openWrManageSubscriptions(BuildContext context) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(WrIapStore.current.manageSubscriptionsUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wrKeepCompounds(
            tr(
              'Không mở được trang quản lý gói. Bạn vào '
                  '${WrIapStore.current.manageHint} nhé.',
              'Could not open subscription management. Go to '
                  '${WrIapStore.current.manageHint}.',
            ),
          ),
        ),
      ),
    );
  }
}
