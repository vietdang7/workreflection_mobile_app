import '../../../core/l10n/wr_tr.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/analytics/wr_analytics_providers.dart';
import '../../../core/data/wr_repository.dart';
import '../../../core/logic/wr_ai_disclosure.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/models/wr_intelligence.dart' show WrPlan;
import '../../../core/theme/wr_theme.dart';
import '../../../core/theme/wr_theme_mode.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_renewal_notice_card.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../features/auth/data/auth_repository.dart';
import '../../../features/auth/guest_session.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/widgets/wr_app_background.dart';
import '../../wr/ai_consent_providers.dart';
import '../../wr/org_survey_providers.dart';
import '../../wr/presentation/wr_paywall_screen.dart'
    show kPrivacyPolicyUrl, openLegalPage;
import '../../wr/wr_providers.dart';
import '../avatar_providers.dart';
import '../profile_providers.dart';
import 'change_password_dialog.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_title_text.dart';
import '../../../core/widgets/wr_hero_header.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              label: tr('Tài khoản', 'Account'),
              closeLabel: tr('Đóng', 'Close'),
              onClose: () => Navigator.of(context).maybePop(),
              contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ProfileHeroAndAvatar(),
                  const SizedBox(height: 16),
                  const _GuestSaveCard(),
                  _StatsCard(),
                  const SizedBox(height: 12),
                  const WrRenewalNoticeCard(),
                  _PremiumCard(),
                  _SettingsSection(),
                  const SizedBox(height: 12),
                  const _AppearanceCard(),
                  const SizedBox(height: 12),
                  _OrgSurveyCard(),
                  const SizedBox(height: 12),
                  _LogoutButton(),
                  const SizedBox(height: 8),
                  _DeleteAccountButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeroAndAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 86,
            width: double.infinity,
            child: WrHeroBackdrop(
              asset: WrHeroArt.grow.asset,
              compact: true,
              overlay: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  WrTokens.bgCard.withValues(alpha: 0.05),
                  WrTokens.bgCard.withValues(alpha: 0.65),
                  WrTokens.bgCard,
                ],
                stops: const [0, 0.6, 1],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 38),
          child: _AvatarSection(),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Avatar + email + badge
// ---------------------------------------------------------------------------

/// Chọn ảnh từ thư viện rồi tải lên, dùng chung cho vòng tròn ảnh và dòng
/// "Đổi ảnh đại diện" trong danh sách thiết lập.
///
/// Trước 2026-08-27 màn Hồ sơ **không có lối nào tới đây**: ô đổi ảnh chỉ nằm
/// trong `ProfileEditScreen`, mà màn đó chỉ mở ra qua `/profile/setup` (ngay sau
/// khi đăng ký). Route `/profile/edit` có khai trong `app_router.dart` nhưng
/// không widget nào gọi tới — nên người đã có tài khoản không đổi được ảnh.
///
/// Ở đây gọi thẳng `avatarUploadProvider` chứ không mở lại `ProfileEditScreen`:
/// các trường hồ sơ của màn đó đã dời sang "Thông tin của bạn" (xem ghi chú
/// trong [_SettingsSection]), mở lại là có hai màn sửa cùng một dữ liệu.
Future<void> _pickAvatar(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  // Giữ sẵn service trước khi `await`. SnackBar sống lâu hơn màn hình: rời màn
  // rồi mới chạm "Mở Cài đặt" thì `ref` đã bị huỷ và `ref.read` ném lỗi.
  final permission = ref.read(photoPermissionServiceProvider);
  final url = await ref.read(avatarUploadProvider.notifier).pickAndUpload();
  if (!context.mounted) return;
  // `null` cũng là kết quả của việc người dùng bấm huỷ trong bộ chọn ảnh —
  // im lặng trong trường hợp đó, chỉ báo khi provider thật sự lỗi.
  if (url != null) {
    messenger.showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.avatarUploadSuccess))));
    return;
  }
  final error = ref.read(avatarUploadProvider).error;
  if (error is AvatarPermissionDeniedException) {
    // Từ chối quyền không phải sự cố — người dùng chỉ không đổi được ảnh cho
    // tới khi bật lại, mà bật lại thì phải sang Cài đặt vì iOS chỉ hỏi một lần.
    messenger.showSnackBar(
      SnackBar(
        content: Text(wrKeepCompounds(l10n.avatarPermissionDenied)),
        action: SnackBarAction(
          label: l10n.avatarPermissionOpenSettings,
          onPressed: permission.openSettings,
        ),
      ),
    );
  } else if (error != null) {
    messenger.showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.avatarUploadError))));
  }
}

class _AvatarSection extends ConsumerWidget {
  /// Extract initials from a full name (up to 2 chars).
  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ccAsync = ref.watch(ccProfileProvider);

    final ccData = ccAsync.valueOrNull ?? {};

    // Cùng một nguồn tên với màn Hôm nay, và cùng một luật loại email ra khỏi ô
    // tên — xem `wr_display_name.dart`. Email vẫn hiện, nhưng ở dòng email ngay
    // bên dưới, đúng chỗ của nó.
    final name = ref.watch(greetingNameProvider) ?? tr('bạn', 'you');
    final email = ccData['email'] as String? ?? '';
    // Nhãn gói đọc thẳng từ `wrEntitlementProvider` — đúng cái quyết định mọi
    // cổng Premium trong app, nên nhãn và khoá không bao giờ nói hai điều khác
    // nhau (kể cả khi bật công tắc thử nghiệm, vốn đã được áp bên trong
    // provider đó).
    //
    // Trước đây màn này tự suy ra gói từ `cc_profiles.subscription_expires_at`.
    // Bỏ đi từ 2026-08-01, khi khách chốt Premium web và app là một: nguồn thật
    // là `cc_profiles.role`, và cột hạn dùng kia không phải thứ web dùng để
    // quyết định ai là Premium.
    final isPremium =
        ref.watch(wrEntitlementProvider).valueOrNull?.isPremium ?? false;

    final avatarUrl = ccData['avatar_url'] as String?;
    final isUploadingAvatar = ref.watch(avatarUploadProvider).isLoading;

    // Giao diện mẫu Sprint 2 (screenProfile): khối nhận diện căn giữa —
    // ảnh, tên, email, rồi mới tới nhãn gói. Bố cục hàng ngang cũ đẩy email
    // lên ngang hàng avatar và không có chỗ cho tên, nên màn "Tôi" mở ra mà
    // không nói ngay được đây là ai.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar circle — network image when available, else initials.
          // Chạm vào là đổi ảnh: đây là cử chỉ ai cũng thử trước tiên. Huy hiệu
          // máy ảnh ở góc để người dùng biết nó bấm được, vì một vòng tròn
          // trơn không tự nói lên điều đó.
          GestureDetector(
            key: const Key('profile_avatar_tap'),
            behavior: HitTestBehavior.opaque,
            onTap: isUploadingAvatar ? null : () => _pickAvatar(context, ref),
            child: Stack(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: WrTokens.ctaBg,
                    shape: BoxShape.circle,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: isUploadingAvatar
                      ? Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: WrTokens.ctaFg,
                            ),
                          ),
                        )
                      : avatarUrl != null && avatarUrl.isNotEmpty
                      ? Image.network(
                          avatarUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                              wrKeepCompounds(_initials(name)),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: WrTokens.ctaFg,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            wrKeepCompounds(_initials(name)),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: WrTokens.ctaFg,
                            ),
                          ),
                        ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: WrTokens.bgCard,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: WrTokens.borderControl,
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.photo_camera_outlined,
                      size: 11,
                      color: WrTokens.textTitle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          WrParagraph(
            name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.25,
            ),
          ),
          if (email.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              wrKeepCompounds(email),
              textAlign: TextAlign.center,
              style: WrTextStyles.body.copyWith(fontSize: 14.5),
            ),
          ],
          const SizedBox(height: 10),
          // Nhãn gói dạng viên thuốc — người dùng biết ngay mình đang ở bản nào.
          Container(
            key: const Key('profile_plan_pill'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: isPremium
                  ? WrTokens.accentCoralSoft
                  : WrTokens.bgSubtle,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              wrKeepCompounds(
                isPremium
                    ? tr('Bản Premium', 'Premium')
                    : tr('Bản miễn phí', 'Free plan'),
              ),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: isPremium
                    ? WrTokens.accentCoral
                    : WrTokens.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Thẻ mời nâng cấp — chỉ hiện với bản miễn phí (giao diện mẫu Sprint 2)
// ---------------------------------------------------------------------------

class _PremiumCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Cùng nguồn với nhãn gói và mọi cổng Premium khác — mời nâng cấp một
    // người đã là Premium bên web là lỗi dễ thấy nhất của việc để hai nguồn.
    final isPremium =
        ref.watch(wrEntitlementProvider).valueOrNull?.isPremium ?? false;
    if (isPremium) return const SizedBox.shrink();

    // Bản dựng "silent" (`--dart-define=HIDE_WEB_PURCHASE_LINK=true`) không
    // được nhắc tới chuyện mua ở bất kỳ đâu — kể cả một con số.
    //
    // Trước 27/08 thẻ này không đọc `WrStorePolicy`, nên cờ đó chỉ bịt giá ở
    // màn Paywall (xem `_showsPrice`) còn màn Tài khoản vẫn dán "499.000đ/năm"
    // ngay đầu trang. Hai chỗ nói hai đằng, và chính con số đó lọt vào video
    // demo gửi App Review trong khi hồ sơ khai là app không bán gì.
    final policy = ref.watch(wrStorePolicyProvider);
    if (!policy.allowsVietQrCheckout &&
        !policy.allowsWebPurchaseLink &&
        !policy.allowsNativeIap) {
      return const SizedBox.shrink();
    }

    // Giá đọc từ `cc_products` chứ không ghi cứng "499.000đ/năm" như mockup:
    // khách bán hai gói (năm / tháng) và đổi giá ở trang quản trị của web. Một
    // con số ghi cứng ở đây sẽ nói khác Paywall ngay lần đầu khách đổi giá.
    //
    // Bản bán bằng IAP thì KHÔNG hiện giá ở đây. Giá thật là giá StoreKit trả
    // về cho kho của người dùng, mà con số đó chỉ có sau khi hỏi kho — hỏi kho
    // ngay tại màn Tài khoản là bắt mọi người chờ một lượt gọi mạng chỉ để đọc
    // một dòng mời. Dán số VND của `cc_products` vào đây thì thẻ này lại nói
    // một giá, Paywall nói một giá khác.
    final plan = policy.allowsNativeIap
        ? null
        : ref.watch(wrPremiumPricingProvider).valueOrNull;
    final price = plan == null
        ? ''
        : '${plan.currentLabel}/${plan.durationSuffix}, ';

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GestureDetector(
        key: const Key('profile_premium_card'),
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/wr/paywall'),
        // Nền CORAL ĐẶC, chữ navy — mockup bản (4) `background:var(--coral)`.
        // Đây là chỗ duy nhất trên màn được dùng coral đặc, đúng spec §01: một
        // CTA chính mỗi màn. Bản trước tô coral 12% nên nó chìm ngang hàng với
        // mọi thẻ trắng khác và không còn đọc ra là lời mời.
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: WrTokens.ctaBg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WrTitleText(
                tr('Mở khoá Premium', 'Unlock Premium'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: WrTokens.ctaFg,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                wrKeepCompounds(tr(
                  '${price}Tổng quan hai nguồn, diễn biến theo chặng và toàn bộ Ký ức nghề nghiệp.',
                  '${price}Both sources side by side, chapter-by-chapter timeline, and full Career memory.',
                )),
                style: TextStyle(
                  fontSize: 13.5,
                  color: WrTokens.ctaFg.withValues(alpha: 0.8),
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                key: const Key('profile_premium_cta'),
                onPressed: () => context.push('/wr/paywall'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: WrTokens.ctaFg,
                  foregroundColor: WrTokens.onDark,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  wrKeepCompounds(tr('Xem chi tiết', 'See details')),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stats row
// ---------------------------------------------------------------------------

/// Ba con số trong MỘT thẻ trắng (mockup v588): "Lần nhìn lại · Phần đọc đã lưu
/// · Thực hành".
///
/// Số thật cả ba. Ô thứ ba là số chủ đề Thực hành được theo đuổi: "∞" với
/// Premium, bản miễn phí là giới hạn của luật gói đang chạy
/// ([WrEntitlement.maxActivePracticeThemes]).
class _StatsCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lookBacks = ref.watch(lookBackCountProvider).valueOrNull ?? 0;
    final insights = ref.watch(insightCountProvider).valueOrNull ?? 0;
    // Chưa đọc xong quyền thì coi như bản miễn phí — cùng quy ước với nhãn gói.
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final practiceLimit = entitlement.maxActivePracticeThemes;
    final practice = practiceLimit == null ? '∞' : '$practiceLimit';

    return WrCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(
            child: _StatBlock(
              key: const Key('profile_stat_look_backs'),
              number: '$lookBacks',
              label: tr('Lần nhìn lại', 'Look-backs'),
            ),
          ),
          Expanded(
            child: _StatBlock(
              key: const Key('profile_stat_insights'),
              number: '$insights',
              label: tr('Phần đọc đã lưu', 'Saved readings'),
            ),
          ),
          Expanded(
            child: _StatBlock(
              key: const Key('profile_stat_practice'),
              number: practice,
              label: tr('Thực hành', 'Practice'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBlock extends StatelessWidget {
  const _StatBlock({super.key, required this.number, required this.label});
  final String number;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          wrKeepCompounds(number),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: WrTokens.textTitle,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        // Nhãn ngắn: không dùng WrParagraph, nó nối từ bằng U+00A0 nên ô hẹp
        // + chữ lớn là vỡ giữa từ ("Refle/ct", "insi/ghts").
        Text(
          wrKeepCompounds(label),
          style: TextStyle(
            fontSize: 12.5,
            color: WrTokens.textMuted,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Giao diện (Sáng / Tối / Theo máy) & Nền ứng dụng — ảnh 36
// ---------------------------------------------------------------------------

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bgMode = ref.watch(appBackgroundModeProvider);
    final themeMode = ref.watch(appThemeModeProvider);

    return WrCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.palette_outlined, size: 18, color: WrTokens.textTitle),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  wrKeepCompounds(
                    tr('Giao diện và nền ứng dụng', 'Appearance and background'),
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: WrTokens.textTitle,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(tr(
              'Chọn chế độ sáng/tối và hiển thị vân giấy vẽ màu nước hoặc nền trơn.',
              'Choose light or dark mode and watercolor paper texture or plain background.',
            )),
            style: TextStyle(
              fontSize: 13,
              color: WrTokens.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _BgOptionButton(
                  key: const Key('profile_theme_light'),
                  label: tr('Sáng', 'Light'),
                  selected: themeMode == ThemeMode.light,
                  onTap: () => ref
                      .read(appThemeModeProvider.notifier)
                      .setMode(ThemeMode.light),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BgOptionButton(
                  key: const Key('profile_theme_dark'),
                  label: tr('Tối', 'Dark'),
                  selected: themeMode == ThemeMode.dark,
                  onTap: () => ref
                      .read(appThemeModeProvider.notifier)
                      .setMode(ThemeMode.dark),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BgOptionButton(
                  key: const Key('profile_theme_system'),
                  label: tr('Theo máy', 'System'),
                  selected: themeMode == ThemeMode.system,
                  onTap: () => ref
                      .read(appThemeModeProvider.notifier)
                      .setMode(ThemeMode.system),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _BgOptionButton(
                  label: tr('Nền giấy trơn', 'Plain Paper'),
                  selected: bgMode == AppBackgroundMode.plain,
                  onTap: () => ref
                      .read(appBackgroundModeProvider.notifier)
                      .setMode(AppBackgroundMode.plain),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BgOptionButton(
                  label: tr('Nền màu nước', 'Watercolor'),
                  selected: bgMode == AppBackgroundMode.watercolor,
                  onTap: () => ref
                      .read(appBackgroundModeProvider.notifier)
                      .setMode(AppBackgroundMode.watercolor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BgOptionButton extends StatelessWidget {
  const _BgOptionButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selectedFg = WrTokens.isDark ? WrTokens.bgApp : WrTokens.onDark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? WrTokens.accentNavy : WrTokens.bgSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? WrTokens.accentNavy : WrTokens.borderControl,
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            wrKeepCompounds(label),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? selectedFg : WrTokens.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrgSurveyCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Đã làm rồi thì đổi chữ nút. Mời "tham gia" một người vừa trả lời xong 13
    // câu là cho thấy app không nhớ gì về họ.
    final done = ref.watch(wrOrgSurveyLatestProvider).valueOrNull != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: WrCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.apartment_outlined,
                  size: 16,
                  color: WrTokens.textTitle,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    wrKeepCompounds(tr(
                      'Khảo sát tổ chức (tuỳ chọn)',
                      'Organisation survey (optional)',
                    )),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: WrTokens.textTitle,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            WrParagraph(
              tr(
                'Đánh giá đãi ngộ, phát triển và mức sẵn lòng giới thiệu nơi bạn '
                    'làm việc.',
                'Rate the pay, the growth and how likely you are to recommend where '
                    'you work.',
              ),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.6,
                color: WrTokens.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const Key('profile_org_survey_btn'),
                onPressed: () => context.push(
                  done ? '/wr/org-survey/result' : '/wr/org-survey',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: WrTokens.textPrimary,
                  backgroundColor: WrTokens.bgSubtle,
                  side: BorderSide(color: WrTokens.borderControl),
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  wrKeepCompounds(done
                      ? tr('Xem lại bản so sánh', 'See your comparison')
                      : tr('Tìm hiểu và tham gia', 'Find out and take part')),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Settings section
// ---------------------------------------------------------------------------

class _SettingsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final reminderAsync = ref.watch(reminderProvider);
    final reminderEnabled = reminderAsync.valueOrNull ?? true;
    final isPremium =
        ref.watch(wrEntitlementProvider).valueOrNull?.isPremium ?? false;
    final policy = ref.watch(wrStorePolicyProvider);
    final canBuy =
        policy.allowsVietQrCheckout ||
        policy.allowsWebPurchaseLink ||
        policy.allowsNativeIap;

    // Cả danh sách nằm trong MỘT thẻ trắng, mỗi dòng có icon bên trái và ngăn
    // nhau bằng vạch `--line-soft` — `<div class="card">` của mockup bản (4).
    //
    // Bản trước là các dòng trần trên nền màn, không icon. Trên nền TRẮNG cũ nó
    // còn đọc được; từ khi nền màn thành xám (brand identity 04/8) thì danh sách
    // này là mảng duy nhất của màn không có mặt phẳng, nằm lọt thỏm giữa ba thẻ
    // trắng — đúng chỗ khách nói "nhìn chưa giống".
    //
    // Nhãn mục "CÀI ĐẶT" bỏ đi theo mockup: thẻ đã tự tách khối, thêm một dòng
    // chữ hoa nữa chỉ là nói lại điều mắt đã thấy.
    //
    // Ảnh khách gửi 04/8 chỉ có bốn dòng, nhưng khách chốt lại ngay sau đó là
    // GIỮ đủ mục: đổi mật khẩu, sửa hồ sơ, thông tin công việc, bản Premium đều
    // là lối vào duy nhất của chúng — cắt đi là mất hẳn đường tới.
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: WrCard(
        padding: EdgeInsets.zero,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // "Thông tin của bạn" — mockup Sprint 2 bản (4). Đứng ĐẦU danh sách,
          // trên cả nhắc nhở hằng ngày: đây là thứ duy nhất trong danh sách này
          // nói về người dùng, phần còn lại là thiết lập của app.
          //
          // Con số n/6 không phải để giục. Nó trả lời câu người dùng thật sự hỏi
          // khi nhìn một dòng như thế này — "trong đó có gì, mình khai tới đâu
          // rồi" — mà không bắt mở màn ra mới biết.
          _SettingRow(
            key: const Key('profile_my_info_btn'),
            icon: Icons.badge_outlined,
            label: tr('Thông tin của bạn', 'Your details'),
            onTap: () => context.push('/profile/my-info'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Builder(
                  builder: (context) {
                    final status = ref.watch(myInfoStatusProvider(l10n));
                    return Text(
                      wrKeepCompounds('${status.filled}/${status.total}'),
                      key: const Key('profile_my_info_count'),
                      style: WrTextStyles.body.copyWith(fontSize: 14.5),
                    );
                  },
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right,
                  color: WrTokens.textMuted,
                  size: 16,
                ),
              ],
            ),
          ),

          // Đổi ảnh đại diện. Vòng tròn ảnh phía trên cũng bấm được, nhưng một
          // dòng chữ rõ ràng ở đây mới là thứ người dùng tìm thấy khi họ đi dò
          // danh sách thiết lập — và trước 27/08 màn này không có lối nào tới ô
          // đổi ảnh cả (xem ghi chú ở [_pickAvatar]).
          _SettingRow(
            key: const Key('profile_change_avatar_btn'),
            icon: Icons.photo_camera_outlined,
            label: tr('Đổi ảnh đại diện', 'Change profile photo'),
            onTap: ref.watch(avatarUploadProvider).isLoading
                ? null
                : () => _pickAvatar(context, ref),
            trailing: ref.watch(avatarUploadProvider).isLoading
                ? Text(
                    wrKeepCompounds(l10n.avatarUploading),
                    key: const Key('profile_avatar_uploading_label'),
                    style: WrTextStyles.body.copyWith(fontSize: 14.5),
                  )
                : Icon(
                    Icons.chevron_right,
                    color: WrTokens.textMuted,
                    size: 16,
                  ),
          ),

          // Reminder toggle — bấm đâu trên dòng cũng bật/tắt được.
          _SettingRow(
            icon: Icons.notifications_none_outlined,
            label: l10n.profileSettingReminder,
            onTap: () => ref.read(reminderProvider.notifier).toggle(),
            trailing: AnimatedContainer(
              key: const Key('profile_reminder_toggle'),
              duration: const Duration(milliseconds: 200),
              width: 40,
              height: 22,
              decoration: BoxDecoration(
                color: reminderEnabled
                    ? WrTokens.accentAquaText
                    : WrTokens.textMuted,
                borderRadius: BorderRadius.circular(11),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: reminderEnabled
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: 16,
                  height: 16,
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: WrTokens.bgCard,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),

          // Language
          _SettingRow(
            key: const Key('profile_language_row'),
            icon: Icons.language_outlined,
            label: l10n.profileSettingLanguage,
            onTap: () => _showLanguageDialog(context, ref),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  wrKeepCompounds(l10n.profileLanguageValue),
                  style: WrTextStyles.body.copyWith(fontSize: 14.5),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right,
                  color: WrTokens.textMuted,
                  size: 16,
                ),
              ],
            ),
          ),

          // Bản Premium. Với người đã có quyền, dòng này là chỗ tra trạng thái
          // chứ không phải lối vào trang bán hàng — nói luôn "Đang dùng" ở đây
          // để không ai phải bấm vào mới biết mình đang có gì.
          _SettingRow(
            key: const Key('profile_paywall_btn'),
            icon: isPremium
                ? Icons.workspace_premium_outlined
                : Icons.star_outline,
            label: tr('Bản Premium', 'Premium'),
            onTap: () => context.push('/wr/paywall'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Bản không bán gói trong app thì không rủ nâng cấp.
                if (!isPremium && canBuy)
                  Text(
                    wrKeepCompounds(tr('Nâng cấp', 'Upgrade')),
                    key: const Key('profile_premium_upgrade_label'),
                    style: WrTextStyles.body.copyWith(fontSize: 14.5),
                  ),
                if (isPremium)
                  Text(
                    wrKeepCompounds(tr('Đang dùng', 'Active')),
                    key: const Key('profile_premium_active_label'),
                    style: WrTextStyles.body.copyWith(
                      fontSize: 14.5,
                      color: WrTokens.accentAquaText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (isPremium || canBuy) const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right,
                  color: WrTokens.textMuted,
                  size: 16,
                ),
              ],
            ),
          ),

          // Đổi mật khẩu — khách chưa có mật khẩu để đổi.
          if (!ref.watch(isGuestProvider))
            _SettingRow(
              key: const Key('profile_change_password_btn'),
              icon: Icons.lock_outline,
              label: l10n.profileSettingChangePassword,
              onTap: () => showChangePasswordDialog(context, ref),
              trailing: Icon(
                Icons.chevron_right,
                color: WrTokens.textMuted,
                size: 16,
              ),
            ),

          // Bối cảnh công việc: màn riêng, không gộp vào "Thông tin của bạn"
          // (`rules/display.json > profile_fields`).
          _SettingRow(
            key: const Key('profile_work_context_btn'),
            icon: Icons.work_outline,
            label: tr('Bối cảnh công việc', 'Work context'),
            onTap: () => context.push('/wr/work-info'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if ((ref.watch(wrRoleTextProvider).valueOrNull ?? '')
                    .trim()
                    .isNotEmpty) ...[
                  Text(
                    wrKeepCompounds(tr('Đã điền', 'Filled in')),
                    key: const Key('profile_work_context_filled'),
                    style: WrTextStyles.body.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(width: 4),
                ],
                Icon(
                  Icons.chevron_right,
                  color: WrTokens.textMuted,
                  size: 16,
                ),
              ],
            ),
          ),

          _SettingRow(
            key: const Key('profile_export_btn'),
            icon: Icons.download_outlined,
            label: tr('Xuất dữ liệu của mình', 'Export my data'),
            onTap: () => _exportData(context, ref),
            trailing: Icon(
              Icons.chevron_right,
              color: WrTokens.textMuted,
              size: 16,
            ),
          ),

          // Quyền đọc của Người đồng hành (chọn từng ghi nhận cho AI chat).
          Builder(
            builder: (context) {
              final aiGranted = ref.watch(wrAiConsentGrantedProvider);
              return _SettingRow(
                key: const Key('profile_ai_permissions_btn'),
                icon: Icons.fact_check_outlined,
                label: tr(
                  'Quyền đọc của Người đồng hành',
                  'Companion reading permissions',
                ),
                onTap: () => context.push('/wr/ai-permissions'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      wrKeepCompounds(
                        aiGranted
                            ? tr('Đang bật', 'On')
                            : tr('Đang tắt', 'Off'),
                      ),
                      key: const Key('profile_ai_permissions_status'),
                      style: WrTextStyles.body.copyWith(
                        fontSize: 14.5,
                        color: aiGranted
                            ? WrTokens.accentAquaText
                            : WrTokens.textMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      color: WrTokens.textMuted,
                      size: 16,
                    ),
                  ],
                ),
              );
            },
          ),

          // Xử lý dữ liệu bằng AI.
          _SettingRow(
            key: const Key('profile_ai_consent_btn'),
            icon: Icons.privacy_tip_outlined,
            label: tr('Xử lý dữ liệu bằng AI', 'AI data processing'),
            onTap: () => context.push(kWrAiRevokePath),
            trailing: Icon(
              Icons.chevron_right,
              color: WrTokens.textMuted,
              size: 16,
            ),
          ),

          // Chia sẻ dữ liệu sử dụng — app tự ghi màn nào, bao lâu để cải thiện
          // app; không ghi nội dung người dùng viết. Xem lib/core/analytics/.
          _SettingRow(
            key: const Key('profile_usage_analytics_btn'),
            icon: Icons.insights_outlined,
            label: tr('Chia sẻ dữ liệu sử dụng', 'Share usage data'),
            onTap: () => ref
                .read(wrUsageAnalyticsEnabledProvider.notifier)
                .set(!ref.read(wrUsageAnalyticsEnabledProvider)),
            trailing: Switch(
              key: const Key('profile_usage_analytics_switch'),
              value: ref.watch(wrUsageAnalyticsEnabledProvider),
              onChanged: (v) =>
                  ref.read(wrUsageAnalyticsEnabledProvider.notifier).set(v),
              activeThumbColor: WrTokens.accentAquaText,
            ),
          ),

          // Hướng dẫn sử dụng
          _SettingRow(
            key: const Key('profile_guide_btn'),
            icon: Icons.help_outline,
            label: tr('Hướng dẫn sử dụng', 'User guide'),
            onTap: () => context.push('/profile/guide'),
            trailing: Icon(
              Icons.chevron_right,
              color: WrTokens.textMuted,
              size: 16,
            ),
          ),

          // Chính sách bảo mật. App Store và Google Play đều BẮT BUỘC có, đừng
          // gỡ. Mở đúng trang đã khai với kho ứng dụng.
          _SettingRow(
            key: const Key('profile_privacy_policy_btn'),
            icon: Icons.shield_outlined,
            label: tr('Chính sách bảo mật', 'Privacy policy'),
            onTap: () => openLegalPage(context, kPrivacyPolicyUrl),
            trailing: Icon(
              Icons.chevron_right,
              color: WrTokens.textMuted,
              size: 16,
            ),
          ),

          _SettingRow(
            key: const Key('profile_replay_welcome_btn'),
            icon: Icons.visibility_outlined,
            label: tr('Xem lại màn chào', 'See the welcome again'),
            showBorder: false,
            onTap: () => context.push('/profile/welcome'),
            trailing: Icon(
              Icons.chevron_right,
              color: WrTokens.textMuted,
              size: 16,
            ),
          ),
        ],
      ),
    ),
    );
  }

  /// Đổi ngôn ngữ. Đổi màn hình TRƯỚC, ghi xuống server SAU.
  ///
  /// Bản trước `await` lượt ghi `cc_profiles.language` rồi mới đặt
  /// `appLocaleProvider`. Nghĩa là từ lúc bấm đến lúc chữ đổi, người dùng phải
  /// chờ trọn một vòng gọi Supabase — trên mạng 4G chập chờn là vài giây nhìn
  /// vào một màn hình không phản ứng gì. Khách gọi đúng tên nó: "chuyển đổi
  /// ngôn ngữ rất chậm".
  ///
  /// Không có gì bắt phải chờ: ngôn ngữ là lựa chọn hiển thị, nguồn sự thật của
  /// nó nằm ở máy (`SharedPreferences`, chỗ `main()` đọc lúc khởi động). Dòng
  /// trên server chỉ để máy khác của cùng người đó biết theo.
  ///
  /// Nên thứ tự là: đổi state (màn hình đổi ngay trong khung hình kế tiếp) → ghi
  /// vào máy → gửi lên server không chờ. Ghi hỏng thì lần đăng nhập sau đồng bộ
  /// lại; nuốt lỗi ở đây là có chủ đích, đổi ngôn ngữ hỏng không đáng để ném một
  /// thông báo lỗi chắn ngang màn Tài khoản.
  Future<void> _applyLanguage(WidgetRef ref, String code) async {
    // Giữ repository TRƯỚC khi đổi state: đổi xong là `localeScopedProviders`
    // xoá `wrRepositoryProvider`, `ref.read` sau đó sẽ dựng một cái mới cho một
    // lượt ghi vốn đã sẵn sàng đi.
    final repo = ref.read(wrRepositoryProvider);

    ref.read(appLocaleProvider.notifier).state = code;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', code);

    try {
      await repo.updateLanguage(code);
    } catch (_) {
      // Máy đã nhớ lựa chọn rồi. Server bắt kịp ở lần đổi sau.
    }
  }

  void _showLanguageDialog(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(wrKeepCompounds(l10n.languageDialogTitle)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(wrKeepCompounds(l10n.languageOptionVietnamese)),
              onTap: () {
                Navigator.of(ctx).pop();
                _applyLanguage(ref, 'vi');
              },
            ),
            ListTile(
              title: Text(wrKeepCompounds(l10n.languageOptionEnglish)),
              onTap: () {
                Navigator.of(ctx).pop();
                _applyLanguage(ref, 'en');
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    try {
      final data = await ref.read(wrRepositoryProvider).exportUserData();
      final json = const JsonEncoder.withIndent('  ').convert(data);

      // Trên web không có thư mục tài liệu để ghi — path_provider ném lỗi và
      // nút này im lặng không làm gì. Chép vào clipboard là đường dùng được.
      if (kIsWeb) {
        await Clipboard.setData(ClipboardData(text: json));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                wrKeepCompounds(tr(
                  'Đã chép dữ liệu vào clipboard.',
                  'Copied your data to the clipboard.',
                )),
              ),
            ),
          );
        }
        return;
      }

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/workreflection_export.json');
      await file.writeAsString(json);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(tr(
                'Đã xuất dữ liệu: ${file.path}',
                'Data exported: ${file.path}',
              )),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              wrKeepCompounds(tr('Không thể xuất dữ liệu.', 'Could not export your data.')),
            ),
          ),
        );
      }
    }
  }
}

/// Một dòng cài đặt.
///
/// Cả dòng là vùng bấm, không phải riêng mũi tên bên phải: một icon 16px là
/// đích quá nhỏ để trúng, nên trước đây các mục ở đây gần như không bấm được.
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    super.key,
    required this.label,
    required this.trailing,
    this.icon,
    this.onTap,
    this.showBorder = true,
  });

  final String label;
  final Widget trailing;

  /// Icon bên trái, đúng mockup. Mỗi dòng một hình để mắt bắt được dòng cần tìm
  /// mà không phải đọc hết bảy nhãn.
  final IconData? icon;
  final VoidCallback? onTap;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: showBorder
            ? BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: WrTokens.divider, width: 1),
                ),
              )
            : null,
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: WrTokens.textTitle),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(wrKeepCompounds(label), style: WrTextStyles.hMedium),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// Đăng xuất — NÚT viền riêng dưới cùng, ngoài thẻ cài đặt.
class _LogoutButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        key: const Key('profile_logout_btn'),
        onPressed: () => _logout(context, ref),
        style: OutlinedButton.styleFrom(
          foregroundColor: WrTokens.textTitle,
          backgroundColor: WrTokens.bgCard,
          side: BorderSide(color: WrTokens.borderControl),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          wrKeepCompounds(l10n.profileSettingLogout),
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    // Khách đăng xuất là mất phiên ẩn danh, không có cách nào vào lại.
    if (ref.read(isGuestProvider)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            wrKeepCompounds(tr('Hành trình chưa được lưu', 'Your journey is not saved')),
          ),
          content: Text(
            wrKeepCompounds(tr(
              'Bạn chưa tạo tài khoản. Đăng xuất bây giờ thì những gì bạn đã '
                  'ghi lại sẽ không mở lại được nữa.',
              'You have not created an account. If you sign out now, what you '
                  'have recorded cannot be opened again.',
            )),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(wrKeepCompounds(tr('Ở lại', 'Stay'))),
            ),
            TextButton(
              key: const Key('profile_guest_logout_confirm'),
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: WrTokens.destructive,
              ),
              child: Text(wrKeepCompounds(tr('Vẫn đăng xuất', 'Sign out anyway'))),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await ref.read(authRepositoryProvider).signOut();
      // Router redirect handles navigation to /auth
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(wrKeepCompounds(tr('Không thể đăng xuất.', 'Could not sign out.'))),
          ),
        );
      }
    }
  }
}

/// Xoá tài khoản — App Store Review Guideline 5.1.1(v).
class _DeleteAccountButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return TextButton(
      key: const Key('profile_delete_account_btn'),
      onPressed: () => _confirmThenDelete(context, ref),
      style: TextButton.styleFrom(
        foregroundColor: WrTokens.textMuted,
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
      child: Text(
        wrKeepCompounds(l10n.profileDeleteAccount),
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    );
  }

  Future<void> _confirmThenDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(authRepositoryProvider).deleteAccount();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(wrKeepCompounds(l10n.profileDeleteAccountError))));
      }
    }
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ok =
        _controller.text.trim().toUpperCase() ==
        l10n.profileDeleteAccountConfirmWord.toUpperCase();

    return AlertDialog(
      title: Text(wrKeepCompounds(l10n.profileDeleteAccountTitle)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(l10n.profileDeleteAccountBody),
            style: const TextStyle(fontSize: 13.5, height: 1.6),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('profile_delete_confirm_field'),
            controller: _controller,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.profileDeleteAccountHint,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('profile_delete_cancel_btn'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(wrKeepCompounds(l10n.profileDeleteAccountCancel)),
        ),
        TextButton(
          key: const Key('profile_delete_confirm_btn'),
          onPressed: ok ? () => Navigator.of(context).pop(true) : null,
          style: TextButton.styleFrom(foregroundColor: WrTokens.accentCoral),
          child: Text(wrKeepCompounds(l10n.profileDeleteAccountCta)),
        ),
      ],
    );
  }
}

/// Thẻ mời khách lưu hành trình
class _GuestSaveCard extends ConsumerWidget {
  const _GuestSaveCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isGuestProvider)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: WrCard(
        key: const Key('profile_guest_save_card'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WrEyebrow(tr('Bạn đang dùng thử', 'You are trying it out')),
            const SizedBox(height: 6),
            Text(
              wrKeepCompounds(tr('Lưu lại hành trình của bạn', 'Keep your journey')),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: WrTokens.textTitle,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              wrKeepCompounds(tr(
                'Nếu chưa lưu, hành trình chỉ nằm trên thiết bị này và sẽ mất '
                    'khi bạn xóa ứng dụng.',
                'Until you save it, your journey lives only on this device and '
                    'will be lost if you delete the app.',
              )),
              style: TextStyle(
                fontSize: 14,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('profile_guest_save_btn'),
                onPressed: () => context.push('/auth/save'),
                style: FilledButton.styleFrom(
                  backgroundColor: WrTokens.accentNavy,
                  foregroundColor: WrTokens.isDark
                      ? WrTokens.bgApp
                      : WrTokens.onDark,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  wrKeepCompounds(tr(
                    'Tạo tài khoản bằng email',
                    'Create an account with email',
                  )),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
