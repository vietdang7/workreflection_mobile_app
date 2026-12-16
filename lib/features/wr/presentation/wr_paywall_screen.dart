import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/data/wr_iap_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_iap_catalog.dart' show WrIapStore;
import '../../../core/logic/wr_pricing.dart';
import '../../../core/logic/wr_store_policy.dart';
import '../../../core/logic/wr_tra_chieu.dart' show kWebAppBaseUrl;
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_renewal_notice_card.dart'
    show openWrManageSubscriptions;
import '../../../core/widgets/wr_sheet.dart';
import '../iap_providers.dart';
import '../wr_providers.dart';

/// Trigger cho các headline khác nhau của Paywall.
enum PaywallTrigger {
  defaultTrigger,
  aiInsight,
  trialEnd,
  benchmark,

  /// Hai Lớp v1.6 §11.4 — Cơ hội phát triển thuộc lớp Paid.
  growthOpportunity,

  /// Đọc vị nhu cầu ở tab Hiểu mình (khách chốt 2026-07-29).
  needReading,

  /// Toàn bộ Career Memory ở tab Hành trình (khách chốt 2026-07-29).
  careerMemory,

  /// Diễn giải sâu + theo dõi xu hướng của Self-Check (mockup Sprint 2,
  /// trigger `sca_deep`).
  selfCheckDeep,

  /// Đã đủ số chủ đề Thực hành của bản miễn phí (script `practice_limit`).
  practiceLimit,

  /// Bước cuối của một chủ đề Thực hành (script `practice_step`).
  practiceStep,
}

/// Mở màn thanh toán, và tự đóng Paywall nếu người dùng quay lại sau khi đã mua.
///
/// Đường thường thì màn thanh toán tự `go('/home')` khi bấm nút trên màn thành
/// công, nên hàm này không phải làm gì. Nhưng người dùng có thể bấm nút quay
/// lại thay vì bấm nút đó — tiền đã trả rồi mà lại rơi về trang mời mua thì vô
/// lý, nên hỏi lại quyền một lần trước khi quyết định.
///
/// Ngược lại, người CHƯA mua quay lại thì Paywall phải ở nguyên đó: đóng nhầm
/// là cướp mất lối vào duy nhất.
/// Cả router lẫn container đều lấy TRƯỚC khi đi, và không đụng lại `context`
/// sau đó. Lý do: trả tiền xong thì quyền đổi, mà quyền đổi thì chính cái nút
/// gọi hàm này bị gỡ khỏi cây (Paywall chuyển sang dáng "đã có bản đầy đủ").
/// Bám vào `context` của nút là bám vào thứ vừa chết — người dùng bấm quay lại
/// sẽ kẹt ở Paywall đúng như lúc chưa sửa.
Future<void> _openPayment(
  BuildContext context,
  WidgetRef ref,
  WrPremiumPricing plan,
) async {
  final router = GoRouter.of(context);
  final container = ProviderScope.containerOf(context, listen: false);

  await router.push('/wr/payment', extra: plan);

  var premium = false;
  try {
    premium = (await container.read(wrEntitlementProvider.future)).isPremium;
  } catch (_) {
    /* không đọc được thì cứ để nguyên Paywall, không đoán bừa */
  }

  if (premium && router.canPop()) router.pop();
}

/// Có hiện khối giá lấy từ `cc_products` không.
///
/// Giấu ở ba trường hợp:
///
///   • Bản im lặng. (Bản dẫn-sang-web thì vẫn phải cho biết giá, không thì
///     người dùng bấm sang trình duyệt trong tình trạng mù thông tin.)
///   • Người đã có quyền — chào giá cho người vừa trả tiền là vô duyên, và với
///     người duyệt app của Apple (dùng tài khoản demo Premium) thì cái nút dẫn
///     ra web nằm ngay đó chính là thứ Guideline 3.1.3 cấm.
///   • Bản bán bằng IAP. Giá phải là giá StoreKit trả về cho đúng kho của người
///     dùng, không phải con số VND trong `cc_products` — hai số này khác nhau
///     và Apple bắt hiện đúng số của họ. Khối giá riêng của IAP nằm trong
///     [_NativeIapCta].
bool _showsPrice(WrStorePolicy policy, {required bool alreadyPremium}) =>
    !alreadyPremium &&
    !policy.allowsNativeIap &&
    (policy.allowsVietQrCheckout || policy.allowsWebPurchaseLink);

/// Mở trang mua Premium trên web (bản iOS).
///
/// Mở bằng trình duyệt ngoài chứ không WebView trong app: Apple coi WebView
/// bọc trang thanh toán là "mua trong app trá hình". Ra hẳn Safari thì rành
/// mạch là giao dịch xảy ra ngoài app.
///
/// Không mở được thì nói ra — người dùng vừa bấm một nút, im lặng là tệ nhất.
Future<void> _openWebPurchase(
  BuildContext context,
  WrPremiumPricing plan,
) async {
  final url = wrWebPremiumUrl(
    baseUrl: kWebAppBaseUrl,
    planProductId: plan.productId,
    source: switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios_app',
      TargetPlatform.android => 'android_app',
      _ => 'app',
    },
  );
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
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
              'Không mở được trang nâng cấp.',
              'Could not open the upgrade page.',
            ),
          ),
        ),
      ),
    );
  }
}

/// Nút cuối paywall. Ba dáng ứng với ba chính sách bán hàng.
class _PaywallCta extends ConsumerWidget {
  const _PaywallCta({
    required this.policy,
    required this.pricing,
    required this.alreadyPremium,
  });

  final WrStorePolicy policy;
  final WrPremiumPricing pricing;

  /// Tài khoản đã có quyền đầy đủ. Khi đó màn này không còn là trang bán hàng
  /// mà là trang xác nhận — không nút mua, không nút dẫn sang web.
  final bool alreadyPremium;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (alreadyPremium) {
      // Gói mua qua kho ứng dụng thì phải chỉ được chỗ tắt gia hạn ngay tại
      // đây — đây là trang người dùng mở khi muốn xem gói của mình. Gói cấp từ
      // web (role) không có gì để tắt, nên không hiện.
      final sub = ref.watch(wrIapSubscriptionProvider).valueOrNull;
      final storeManaged = sub != null && sub.revokedAt == null;
      final owned = Container(
        key: const Key('wr_paywall_cta_owned'),
        decoration: BoxDecoration(
          color: WrTokens.accentAquaSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: WrTokens.accentAquaText),
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.check_circle_outlined,
              color: WrTokens.accentAquaText,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: WrParagraph(
                tr(
                  'Tài khoản của bạn đang dùng bản đầy đủ. Mọi phần ở trên đã mở '
                      'sẵn, không cần làm gì thêm.',
                  'Your account is on the full version. Everything above is already '
                      'unlocked, nothing more to do.',
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  color: WrTokens.textPrimary,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      );
      if (!storeManaged) return owned;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          owned,
          GestureDetector(
            key: const Key('wr_paywall_manage_subscription'),
            behavior: HitTestBehavior.opaque,
            onTap: () => openWrManageSubscriptions(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                tr(
                  'Quản lý gói đăng ký (tắt gia hạn)',
                  'Manage subscription (turn off renewal)',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.accentAquaText,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Bán bằng IAP của kho ứng dụng — đặt TRƯỚC nhánh QR: hai nhánh loại trừ
    // nhau theo chính sách, nhưng thứ tự này nói rõ nhánh nào là đường phát
    // hành thật.
    if (policy.allowsNativeIap) {
      return const _NativeIapCta();
    }

    if (policy.allowsVietQrCheckout) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          key: const Key('wr_paywall_cta'),
          onPressed: () => _openPayment(context, ref, pricing),
          style: _ctaStyle(),
          // Bản mẫu v568: "Mở khoá Premium". Giá của gói đang chọn nằm ngay
          // trên nút, trong hộp giá ([_PriceBox]).
          child: Text(
            wrKeepCompounds(tr('Mở khoá Premium', 'Unlock Premium')),
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    if (policy.allowsWebPurchaseLink) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton(
            key: const Key('wr_paywall_cta_web'),
            onPressed: () => _openWebPurchase(context, pricing),
            style: _ctaStyle(),
            child: Text(
              wrKeepCompounds(
                tr('Nâng cấp trên web →', 'Upgrade on the web →'),
              ),
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          WrParagraph(
            tr(
              'Bạn sẽ được đưa sang trang WorkReflection để đăng nhập và hoàn '
                  'tất. Xong quay lại app là bản đầy đủ đã mở.',
              'We will take you to the WorkReflection site to sign in and finish '
                  'up. Come back to the app and the full version is open.',
            ),
            style: TextStyle(
              fontSize: 11.5,
              color: WrTokens.textMuted,
              height: 1.6,
            ),
          ),
        ],
      );
    }

    // Bản im lặng: không nút, không giá, chỉ nói cho người dùng biết bản đầy đủ
    // đến từ tài khoản của họ chứ không phải thứ mua trong app.
    return Container(
      key: const Key('wr_paywall_cta_silent'),
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      padding: const EdgeInsets.all(14),
      child: WrParagraph(
        tr(
          'Bản đầy đủ đi theo tài khoản WorkReflection của bạn. Khi tài khoản đã '
              'có quyền, những phần trên tự mở trong app.',
          'The full version follows your WorkReflection account. Once the account '
              'has access, everything above opens inside the app.',
        ),
        style: TextStyle(
          fontSize: 12.5,
          color: WrTokens.textMuted,
          height: 1.6,
        ),
      ),
    );
  }

  static ButtonStyle _ctaStyle() => ElevatedButton.styleFrom(
    backgroundColor: WrTokens.ctaBg,
    foregroundColor: WrTokens.ctaFg,
    minimumSize: const Size(double.infinity, 48),
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
    side: BorderSide(color: WrTokens.accentCoralMotif),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    elevation: 0,
  );
}

/// Trang Điều khoản sử dụng.
///
/// Dùng EULA mẫu của Apple vì WorkReflection chưa có trang điều khoản riêng
/// trên web. Apple chấp nhận đường dẫn này, và nó CÓ BẮT BUỘC phải nằm trong
/// app khi bán gói đăng ký — thiếu là một lý do từ chối riêng.
const String kAppleStandardEulaUrl =
    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

/// Trang Chính sách quyền riêng tư, đúng đường dẫn đã khai với App Store.
const String kPrivacyPolicyUrl =
    'https://www.workreflection.app/privacy-policy';

/// Mở một trang pháp lý bằng trình duyệt ngoài.
Future<void> _openLegal(BuildContext context, String url) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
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
            tr('Không mở được trang này.', 'Could not open this page.'),
          ),
        ),
      ),
    );
  }
}

/// Phần mua Premium bằng In-App Purchase.
///
/// Ba thứ Apple BẮT BUỘC phải có khi bán gói đăng ký, thiếu thứ nào cũng là một
/// lý do từ chối riêng biệt:
///   • Giá và thời hạn từng gói, lấy từ StoreKit chứ không phải từ `cc_products`.
///   • Nút khôi phục giao dịch đã mua.
///   • Đường dẫn tới Điều khoản sử dụng và Chính sách quyền riêng tư.
class _NativeIapCta extends ConsumerWidget {
  const _NativeIapCta();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wrIapControllerProvider);

    // Lỗi và tin báo hiện bằng SnackBar rồi xoá ngay, để nó không dính lại khi
    // người dùng thử tiếp lần nữa.
    ref.listen<WrIapState>(wrIapControllerProvider, (prev, next) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger == null) return;
      if (next.error != null && next.error != prev?.error) {
        messenger.showSnackBar(
          SnackBar(content: Text(wrKeepCompounds(next.error!))),
        );
        ref.read(wrIapControllerProvider.notifier).clearMessages();
      } else if (next.restoredNothing && !(prev?.restoredNothing ?? false)) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(
                tr(
                  'Không tìm thấy gói nào đã mua trên tài khoản '
                      '${WrIapStore.current.accountName} này.',
                  'No purchases found on this '
                      '${WrIapStore.current.accountName} account.',
                ),
              ),
            ),
          ),
        );
        ref.read(wrIapControllerProvider.notifier).clearMessages();
      }
    });

    return ref
        .watch(wrIapOffersProvider)
        .when(
          loading: () => const Padding(
            key: Key('wr_paywall_iap_loading'),
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          // Provider này đã nuốt mọi lỗi và trả danh sách rỗng, nên nhánh error
          // gần như không xảy ra. Vẫn vẽ đúng như nhánh rỗng thay vì để màn hình
          // đỏ: người dùng không sửa được gì từ một thông báo lỗi ở đây.
          error: (_, __) => const _IapUnavailable(),
          data: (offers) => offers.isEmpty
              ? const _IapUnavailable()
              : _IapOfferList(offers: offers, state: state),
        );
  }
}

/// Khi kho ứng dụng không trả về gói nào.
///
/// Gặp ở giả lập chưa đăng nhập Apple, ở máy bị khoá mua hàng, và ở giai đoạn
/// gói còn đang chờ duyệt bên App Store Connect. Không phải lỗi của người dùng
/// nên không báo đỏ.
class _IapUnavailable extends StatelessWidget {
  const _IapUnavailable();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('wr_paywall_iap_unavailable'),
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      padding: const EdgeInsets.all(14),
      child: WrParagraph(
        tr(
          'Chưa mở bán được trên thiết bị này. Nếu tài khoản của bạn đã có bản '
              'đầy đủ, những phần ở trên vẫn tự mở.',
          'Purchases are not available on this device yet. If your account '
              'already has the full version, the parts above unlock on their own.',
        ),
        style: TextStyle(
          fontSize: 12.5,
          color: WrTokens.textMuted,
          height: 1.6,
        ),
      ),
    );
  }
}

/// Danh sách gói bán qua kho ứng dụng, kèm nút khôi phục và liên kết pháp lý.
class _IapOfferList extends ConsumerWidget {
  const _IapOfferList({required this.offers, required this.state});

  final List<WrIapOffer> offers;
  final WrIapState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(wrIapControllerProvider.notifier);
    final busy = state.busy;
    final store = WrIapStore.current;

    final lead = offers.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hộp giá của bản mẫu v568, nói đúng giá kho ứng dụng trả về cho gói
        // đứng đầu (gói năm) — chính gói mà nút "Mở khoá Premium" mua.
        _PriceBox(
          main: '${lead.priceLabel} / ${lead.durationSuffix}',
          sub: _iapPerMonthHint(lead) ?? lead.title,
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < offers.length; i++) ...[
          if (i > 0) const SizedBox(height: 4),
          _IapOfferButton(
            offer: offers[i],
            primary: i == 0,
            enabled: !busy,
            onPressed: () => controller.buy(offers[i].id),
          ),
        ],
        const SizedBox(height: 6),
        if (busy)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        if (state.phase == WrIapPhase.awaitingApproval)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: WrParagraph(
              tr(
                'Giao dịch đang chờ được duyệt. Bạn cứ dùng app bình thường, khi '
                    'nào duyệt xong bản đầy đủ sẽ tự mở.',
                'Your purchase is waiting for approval. Keep using the app as '
                    'usual; the full version unlocks once it is approved.',
              ),
              style: TextStyle(
                fontSize: 11.5,
                color: WrTokens.textMuted,
                height: 1.6,
              ),
            ),
          ),
        TextButton(
          key: const Key('wr_paywall_iap_restore'),
          onPressed: busy ? null : controller.restore,
          child: Text(
            wrKeepCompounds(
              tr('Khôi phục giao dịch đã mua', 'Restore purchases'),
            ),
            style: TextStyle(fontSize: 13, color: WrTokens.accentAquaText),
          ),
        ),
        const SizedBox(height: 2),
        WrParagraph(
          tr(
            'Gói tự động gia hạn cho tới khi bạn tắt. Tiền được trừ vào tài khoản '
                '${store.accountName} của bạn, và kỳ tiếp theo sẽ được trừ trong '
                'vòng 24 giờ trước khi kỳ hiện tại kết thúc. Bạn tắt gia hạn bất '
                'cứ lúc nào trong ${store.manageHint}.',
            'Subscriptions renew automatically until you turn them off. Payment '
                'is charged to your ${store.accountName} account, and the next '
                'period is charged within 24 hours before the current one ends. '
                'You can turn off renewal at any time in ${store.manageHint}.',
          ),
          style: TextStyle(
            fontSize: 11,
            color: WrTokens.textMuted,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
            if (store == WrIapStore.appStore) ...[
              _LegalLink(
                key: const Key('wr_paywall_terms_link'),
                label: tr('Điều khoản sử dụng', 'Terms of Use'),
                url: kAppleStandardEulaUrl,
              ),
              Text(
                '·',
                style: TextStyle(fontSize: 11, color: WrTokens.textMuted),
              ),
            ],
            _LegalLink(
              key: const Key('wr_paywall_privacy_link'),
              label: tr('Chính sách quyền riêng tư', 'Privacy Policy'),
              url: kPrivacyPolicyUrl,
            ),
          ],
        ),
      ],
    );
  }
}

/// "khoảng 42.000đ / tháng" cho gói dài hơn một tháng, chỉ khi kho trả giá VND
/// (quy đổi tiền khác thì không đoán). null khi không có gì để quy.
String? _iapPerMonthHint(WrIapOffer offer) {
  if (offer.currencyCode.toUpperCase() != 'VND') return null;
  final months = offer.durationDays % 365 == 0
      ? (offer.durationDays ~/ 365) * 12
      : offer.durationDays / 30;
  if (months <= 1) return null;
  return _perMonthLabel(offer.rawPrice / months, 'VND');
}

/// Giá quy về tháng, làm tròn tới nghìn đồng như bản mẫu ("khoảng 42.000đ").
String _perMonthLabel(num perMonth, String currency) {
  final rounded = currency.toUpperCase() == 'VND'
      ? (perMonth / 1000).round() * 1000
      : perMonth;
  return tr(
    'khoảng ${formatVndPrice(rounded, currency)} / tháng',
    'about ${formatVndPrice(rounded, currency)} / month',
  );
}

/// Một nút mua, hiện giá đúng như kho ứng dụng trả về.
class _IapOfferButton extends StatelessWidget {
  const _IapOfferButton({
    required this.offer,
    required this.primary,
    required this.enabled,
    required this.onPressed,
  });

  final WrIapOffer offer;
  final bool primary;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (primary) {
      return ElevatedButton(
        key: Key('wr_paywall_iap_buy_${offer.id}'),
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: WrTokens.ctaBg,
          foregroundColor: WrTokens.ctaFg,
          minimumSize: const Size(double.infinity, 48),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          side: BorderSide(color: WrTokens.accentCoralMotif),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: Text(
          wrKeepCompounds(tr('Mở khoá Premium', 'Unlock Premium')),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
        ),
      );
    }

    // Gói phụ (gói tháng): một dòng gọn dưới nút chính, vẫn ghi đủ giá kho
    // ứng dụng trả về để người mua biết mình bấm vào gói nào.
    return TextButton(
      key: Key('wr_paywall_iap_buy_${offer.id}'),
      onPressed: enabled ? onPressed : null,
      style: TextButton.styleFrom(
        foregroundColor: WrTokens.textTitle,
        minimumSize: const Size(double.infinity, 44),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      ),
      child: Text(
        wrKeepCompounds(
          tr(
            'Hoặc gói ${offer.durationSuffix}: '
                '${offer.priceLabel} / ${offer.durationSuffix}',
            'Or the ${offer.durationSuffix} plan: '
                '${offer.priceLabel} / ${offer.durationSuffix}',
          ),
        ),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({super.key, required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openLegal(context, url),
      child: Text(
        wrKeepCompounds(label),
        style: TextStyle(
          fontSize: 11,
          color: WrTokens.accentAquaText,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}

class WrPaywallScreen extends ConsumerStatefulWidget {
  const WrPaywallScreen({
    super.key,
    this.trigger = PaywallTrigger.defaultTrigger,
  });

  final PaywallTrigger trigger;

  @override
  ConsumerState<WrPaywallScreen> createState() => _WrPaywallScreenState();
}

class _WrPaywallScreenState extends ConsumerState<WrPaywallScreen> {
  /// `cc_products.id` của gói đang chọn.
  ///
  /// Giữ theo id chứ không theo chỉ số: danh sách gói tải về sau khi màn đã
  /// dựng, mà quản trị cũng có thể đổi thứ tự — bám chỉ số là có ngày chọn nhầm
  /// gói. null nghĩa là chưa chọn tay, khi đó lấy gói đầu danh sách.
  String? _selectedProductId;

  PaywallTrigger get trigger => widget.trigger;

  // Bản mẫu v568: tiêu đề của trigger hiện thành nhãn nhỏ trên tiêu đề chung;
  // câu phụ giữ lại trong dữ liệu nhưng không hiện.
  // Tiêu đề và câu phụ của các trigger có trong script `screenPaywall` lấy
  // nguyên văn `headlines` của script. Ba trigger script không có (trial_end,
  // benchmark, need_reading) giữ câu cũ.
  ({String title, String sub}) get _headline => switch (trigger) {
    PaywallTrigger.aiInsight => (
      title: tr(
        'Đọc sâu từ Dấu ấn hành trình',
        'A deeper reading from your Journey marks',
      ),
      sub: tr(
        'Nhận ra điều đang lặp lại mà bạn khó tự thấy.',
        'Notice what keeps coming back that is hard to see alone.',
      ),
    ),
    PaywallTrigger.practiceLimit => (
      title: tr('Không giới hạn Thực hành', 'Unlimited Practice'),
      sub: tr(
        'Theo đuổi bao nhiêu chủ đề phát triển tuỳ bạn.',
        'Pursue as many growth themes as you like.',
      ),
    ),
    PaywallTrigger.practiceStep => (
      title: tr('Mở khoá bước cuối', 'Unlock the final step'),
      sub: tr(
        'Nơi giá trị luyện tập thật sự tích lũy.',
        'Where the value of practice really builds up.',
      ),
    ),
    PaywallTrigger.trialEnd => (
      title: tr(
        'Tháng trải nghiệm của bạn kết thúc',
        'Your trial month has ended',
      ),
      sub: tr('Tiếp tục hành trình với Premium.', 'Carry on with Premium.'),
    ),
    PaywallTrigger.benchmark => (
      title: tr(
        'So sánh với người đi làm cùng ngành',
        'Compare with others in your field',
      ),
      sub: tr(
        'Career Benchmark sẽ sớm ra mắt với Premium.',
        'Career Benchmark is coming soon with Premium.',
      ),
    ),
    PaywallTrigger.growthOpportunity => (
      title: tr('Cơ hội phát triển từ AI', 'Growth opportunities from AI'),
      sub: tr(
        'Tổng hợp từ toàn bộ hành trình, gợi ý hướng năng lực tiếp theo.',
        'Drawn from your whole journey, suggesting the next skill to build.',
      ),
    ),
    PaywallTrigger.needReading => (
      title: tr(
        'Điều bạn đang thật sự tìm kiếm',
        'What you are really looking for',
      ),
      sub: tr(
        'Bản đầy đủ đọc ra nhu cầu đứng sau những tình huống cứ lặp '
            'lại với bạn.',
        'The full version reads the need behind the situations that keep '
            'coming back to you.',
      ),
    ),
    PaywallTrigger.careerMemory => (
      title: tr(
        'Xem toàn bộ Dấu ấn hành trình',
        'See all of your Journey marks',
      ),
      sub: tr(
        'Mọi dòng bạn từng viết, nối lại thành một hành trình.',
        'Every line you have written, joined into one journey.',
      ),
    ),
    PaywallTrigger.selfCheckDeep => (
      title: tr(
        'Đọc sâu điều kiện làm việc',
        'A deeper reading of your working conditions',
      ),
      sub: tr(
        'Xem điều gì quanh bạn đang nâng đỡ và điều gì đang cản trở.',
        'See what around you is supporting you and what is holding you back.',
      ),
    ),
    PaywallTrigger.defaultTrigger => (
      title: tr('Mở khoá toàn bộ trí tuệ', 'Unlock all the insight'),
      sub: tr(
        'Từ chính dữ liệu bạn đã tạo ra mỗi ngày.',
        'From the very data you create every day.',
      ),
    ),
  };

  @override
  Widget build(BuildContext context) {
    // Bản iOS không được bán trong app (Guideline 3.1.1) — xem
    // `wr_store_policy.dart`.
    final policy = ref.watch(wrStorePolicyProvider);
    // Người đã có quyền vẫn vào được màn này từ dòng "Bản Premium" ở tab Tôi.
    // Chưa đọc xong quyền thì coi như chưa có: đoán nhầm theo hướng "đã mua"
    // sẽ giấu mất lối mua của người thật sự cần.
    final alreadyPremium =
        ref.watch(wrEntitlementProvider).valueOrNull?.isPremium ?? false;
    final showsPrice = _showsPrice(policy, alreadyPremium: alreadyPremium);
    // Đầu đề của các trigger đều là lời mời mua. Người đã có quyền vào đây để
    // xem mình đang có gì, nên đổi sang lời xác nhận.
    final ({String title, String? sub}) h = alreadyPremium
        ? (
            title: tr(
              'Bạn đang dùng bản đầy đủ',
              'You are on the full version',
            ),
            sub: tr(
              'Tất cả tính năng dưới đây đã mở sẵn trong tài khoản của bạn.',
              'Every feature below is already open in your account.',
            ),
          )
        // Bản mẫu v568: một tiêu đề chung cho mọi lối vào. Phần vừa bị khoá
        // hiện thành nhãn nhỏ phía trên (xem [_headline]).
        : (
            title: tr(
              'Nối các mảnh ký ức thành hiểu biết',
              'Turn the pieces of memory into understanding',
            ),
            sub: null,
          );
    // Các gói APP (`cc_products.product_type = 'premium_mobile'`) — năm 499.000đ
    // và tháng 70.000đ, KHÔNG phải gói web 249.000đ. Sửa ở trang quản trị của
    // web là app đổi theo. Trong lúc chờ tải thì dùng gói mặc định chứ không để
    // trống chỗ ghi giá.
    final plans =
        ref.watch(wrPremiumPlansProvider).valueOrNull ??
        [WrPremiumPricing.fallback];

    // Gói đang chọn. Id đã chọn mà biến mất khỏi bảng (quản trị tắt gói giữa
    // chừng) thì rơi về gói đầu chứ không kẹt ở gói không còn bán.
    final pricing = plans.firstWhere(
      (p) => p.productId != null && p.productId == _selectedProductId,
      orElse: () => plans.first,
    );

    // Gói ngắn hạn nhất làm mốc quy đổi cho nhãn tiết kiệm.
    final baseline = plans.reduce(
      (a, b) => a.durationDays <= b.durationDays ? a : b,
    );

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
              label: tr('WorkReflection Premium', 'WorkReflection Premium'),
              closeLabel: tr('Để sau', 'Maybe later'),
              onClose: () => Navigator.of(context).maybePop(),
              contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Nhãn trên: phần vừa bị khoá đưa người dùng tới đây. Mở
                  // từ lối chung (tab Tôi, thẻ Premium) thì không có nhãn.
                  if (!alreadyPremium &&
                      trigger != PaywallTrigger.defaultTrigger) ...[
                    const SizedBox(height: 12),
                    Text(
                      wrKeepCompounds(_headline.title),
                      key: const Key('wr_paywall_trigger_label'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textSecondary,
                      ),
                    ),
                  ],
                  SizedBox(
                    height:
                        !alreadyPremium &&
                            trigger != PaywallTrigger.defaultTrigger
                        ? 6
                        : 16,
                  ),
                  WrParagraph(
                    h.title,
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.start,
                  ),
                  if (h.sub != null) ...[
                    const SizedBox(height: 5),
                    WrParagraph(
                      h.sub!,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: WrTokens.textSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const _Perks(),

                  // Hộp giá (bản mẫu v568 `.pricebox`)
                  if (showsPrice) ...[
                    const SizedBox(height: 22),
                    _PriceBox(
                      main:
                          '${pricing.currentLabel} / ${pricing.durationSuffix}',
                      sub: pricing.monthsSpan > 1
                          ? _perMonthLabel(
                              pricing.pricePerMonth,
                              pricing.currency,
                            )
                          : tr(
                              'cho ${pricing.durationLabel} Premium',
                              'for ${pricing.durationLabel} of Premium',
                            ),
                      original: pricing.originalLabel,
                      discountPercent: pricing.hasDiscount
                          ? pricing.discountPercent
                          : null,
                    ),
                  ],

                  // Chọn gói: lựa chọn phụ gọn dưới hộp giá
                  if (showsPrice && plans.length > 1) ...[
                    const SizedBox(height: 10),
                    _PlanSelector(
                      plans: plans,
                      selected: pricing,
                      baseline: baseline,
                      onSelect: (p) =>
                          setState(() => _selectedProductId = p.productId),
                    ),
                  ],

                  // CTA
                  const SizedBox(height: 14),
                  _PaywallCta(
                    policy: policy,
                    pricing: pricing,
                    alreadyPremium: alreadyPremium,
                  ),

                  if (policy.allowsVietQrCheckout && !alreadyPremium) ...[
                    const SizedBox(height: 12),
                    WrParagraph(
                      tr(
                        'Không hài lòng trong 7 ngày đầu, chúng tôi hoàn tiền '
                            'toàn bộ. Không cần nêu lý do.',
                        'Not happy in the first 7 days? We refund everything. '
                            'No questions asked.',
                      ),
                      key: const Key('wr_paywall_refund_note'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: WrTokens.textMuted,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bốn lợi ích của bản mẫu v568 (`.perks`): chấm coral, chữ 15.
///
/// Mỗi dòng ứng với một phần app thật sự khoá với bản miễn phí: đọc Khảo sát
/// cạnh ghi nhận, toàn bộ Ký ức nghề nghiệp, đọc theo chặng, Thực hành không
/// giới hạn chủ đề.
class _Perks extends StatelessWidget {
  const _Perks();

  @override
  Widget build(BuildContext context) {
    final perks = [
      tr(
        'Đọc trải nghiệm của bạn cạnh điều kiện làm việc, chỉ ra chỗ đáng thử '
            'trước',
        'Read your experiences next to your working conditions, and see where '
            'to start',
      ),
      tr(
        'Toàn bộ ghi nhận nối liền theo thời gian trong Ký ức nghề nghiệp',
        'Every entry joined in time order in Career memory',
      ),
      tr(
        'Diễn biến theo từng chặng, tính từ ghi nhận đầu tiên',
        'How things change chapter by chapter, from your first entry',
      ),
      tr(
        'Thực hành không giới hạn số chủ đề cùng lúc',
        'Practice as many themes at once as you like',
      ),
    ];
    return Column(
      key: const Key('wr_paywall_perks'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in perks)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 8, right: 11),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: WrTokens.ctaBg,
                    ),
                  ),
                ),
                Expanded(
                  child: WrParagraph(
                    p,
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      color: WrTokens.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Hộp giá của bản mẫu v568 (`.pricebox`): canh giữa, motif vòng cung ở góc.
///
/// Dùng chung cho giá `cc_products` và giá kho ứng dụng; nội dung do nơi gọi
/// quyết định, hộp chỉ lo cách trình bày.
class _PriceBox extends StatelessWidget {
  const _PriceBox({
    required this.main,
    this.sub,
    this.original,
    this.discountPercent,
  });

  /// "499.000đ / năm".
  final String main;

  /// "khoảng 42.000đ / tháng".
  final String? sub;

  /// Giá gốc gạch ngang, chỉ khi quản trị điền `original_price`.
  final String? original;
  final int? discountPercent;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      key: const Key('wr_paywall_price_box'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        color: WrTokens.bgSubtle,
        child: Stack(
          children: [
            const WrMotif(kind: WrMotifKind.arcs, small: true),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (original != null) ...[
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          wrKeepCompounds(original!),
                          style: TextStyle(
                            fontSize: 13,
                            color: WrTokens.textMuted,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: WrTokens.textMuted,
                          ),
                        ),
                        if (discountPercent != null)
                          Container(
                            decoration: BoxDecoration(
                              color: WrTokens.ctaBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            child: Text(
                              wrKeepCompounds('−$discountPercent%'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: WrTokens.ctaFg,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    wrKeepCompounds(main),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: WrTokens.textTitle,
                      height: 1.3,
                    ),
                  ),
                  if (sub != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      wrKeepCompounds(sub!),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: WrTokens.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chọn gói năm hay gói tháng: hàng nút gọn dưới hộp giá.
///
/// Dựng từ danh sách `cc_products` chứ không viết cứng hai lựa chọn: quản trị
/// thêm gói 6 tháng là nó tự hiện thêm một nút.
class _PlanSelector extends StatelessWidget {
  const _PlanSelector({
    required this.plans,
    required this.selected,
    required this.baseline,
    required this.onSelect,
  });

  final List<WrPremiumPricing> plans;
  final WrPremiumPricing selected;

  /// Gói ngắn hạn nhất — mốc để tính "tiết kiệm bao nhiêu phần trăm".
  final WrPremiumPricing baseline;

  final ValueChanged<WrPremiumPricing> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final plan in plans) ...[
          Expanded(
            child: _PlanOption(
              plan: plan,
              isSelected: identical(plan, selected),
              savingsPercent: identical(plan, baseline)
                  ? null
                  : plan.savingsPercentVs(baseline),
              onTap: () => onSelect(plan),
            ),
          ),
          if (plan != plans.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _PlanOption extends StatelessWidget {
  const _PlanOption({
    required this.plan,
    required this.isSelected,
    required this.savingsPercent,
    required this.onTap,
  });

  final WrPremiumPricing plan;
  final bool isSelected;
  final int? savingsPercent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name =
        plan.durationLabel[0].toUpperCase() + plan.durationLabel.substring(1);
    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          key: Key('wr_paywall_plan_${plan.durationDays}'),
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: isSelected ? WrTokens.bgCard : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? WrTokens.accentCoralMotif
                  : WrTokens.borderControl,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: wrKeepCompounds(name),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textTitle,
                      ),
                    ),
                    TextSpan(
                      text: ' · ',
                      style: TextStyle(color: WrTokens.textMuted),
                    ),
                    TextSpan(
                      text: wrKeepCompounds(plan.currentLabel),
                      style: TextStyle(color: WrTokens.textSecondary),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, height: 1.4),
              ),
              if (savingsPercent != null)
                Text(
                  wrKeepCompounds(
                    tr('tiết kiệm $savingsPercent%', 'save $savingsPercent%'),
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentAquaText,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
