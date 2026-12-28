// lib/features/wr/wr_providers.dart

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/data/wr_content_repository.dart';
import '../../core/data/wr_episode_repository.dart';
import '../../core/data/wr_intelligence_repository.dart';
import '../../core/data/wr_experience_read_repository.dart';
import '../../core/data/wr_reading_feedback_repository.dart';
import '../../core/data/wr_repository.dart';
import '../../core/logic/wr_career_profile.dart';
import '../../core/logic/wr_entitlement.dart';
import '../../core/logic/wr_experience_reading.dart';
import '../../core/logic/wr_self_check_questions.dart';
import '../../core/models/checkin.dart';
import '../../core/models/wr_content.dart';
import '../../core/models/wr_episode.dart';
import '../../core/models/wr_intelligence.dart';
import '../../core/logic/wr_growth_opportunity.dart';
import '../../core/logic/wr_polish_guard.dart';
import '../../core/logic/wr_premium_override.dart';
import '../../core/logic/wr_pricing.dart';
import '../../core/logic/wr_repeated_situations.dart';
import '../../core/logic/wr_situation_picker.dart';
import '../../core/logic/wr_store_policy.dart';
import '../../core/models/wr_mood_content.dart';
import '../profile/profile_providers.dart';
import 'ai_consent_providers.dart';
import 'episode_flow_controller.dart';
// Nhập ngược từ growth_providers (file kia cũng nhập file này). Dart cho phép
// nhập vòng; giữ như vậy vì Cơ hội phát triển cần khoảng trống kỹ năng, mà
// nguồn của nó là ghi danh + Career Memory đã gom sẵn ở growth_providers.
import 'growth_providers.dart';

/// Provides the current authenticated user's id.
/// Override in tests with a fixed userId string.
/// Returns null when no user is logged in.
final currentUserIdProvider = Provider<String?>((ref) {
  try {
    return Supabase.instance.client.auth.currentUser?.id;
  } catch (_) {
    return null;
  }
});

/// Email của người đang đăng nhập. Override trong test.
///
/// Chỉ dùng để quyết định ai thấy công tắc Premium thử nghiệm — mọi thứ khác
/// định danh bằng [currentUserIdProvider].
final currentUserEmailProvider = Provider<String?>((ref) {
  try {
    return Supabase.instance.client.auth.currentUser?.email;
  } catch (_) {
    return null;
  }
});

/// Metadata của tài khoản đang đăng nhập. Override trong test.
///
/// Nguồn thứ ba của cái tên, sau `cc_profiles.full_name` và
/// `wr_mobile_profiles.display_name`: đăng nhập bằng Google thì tên chỉ có ở
/// đây, và hồ sơ trong hai bảng kia có thể chưa kịp dựng.
final currentUserMetadataProvider = Provider<Map<String, dynamic>?>((ref) {
  try {
    return Supabase.instance.client.auth.currentUser?.userMetadata;
  } catch (_) {
    return null;
  }
});

/// Email đọc THẲNG từ phiên Supabase ngay lúc gọi, không qua provider nào.
///
/// [currentUserEmailProvider] là `Provider` thuần: nó chụp email đúng một lần
/// rồi giữ cho tới khi bị `invalidate`. Nếu vì bất cứ lý do gì việc xoá cache
/// lúc đổi tài khoản không chạy (listener chưa gắn, sự kiện đến trước khi
/// widget dựng…), giá trị cũ sẽ còn nguyên — và với công tắc Premium thì cái
/// giá của một lần sót là người khác được Premium. Nên chỗ nhạy cảm hỏi lại
/// nguồn gốc.
///
/// Trả null khi Supabase chưa khởi tạo (đúng trong test thuần) — chỗ gọi coi
/// null là "không biết" và rơi về giá trị của provider.
String? liveAuthEmail() {
  try {
    return Supabase.instance.client.auth.currentUser?.email;
  } catch (_) {
    return null;
  }
}

/// True khi người đang đăng nhập được phép bật/tắt gói ngay trong app.
///
/// Hỏi hai nguồn và CẢ HAI phải đồng ý: giá trị của provider (test override
/// được) và phiên Supabase thật. Chỉ cần phiên thật nói "không phải tài khoản
/// nội bộ" là tắt, kể cả provider còn nhớ email của người trước.
final canTogglePremiumProvider = Provider<bool>((ref) {
  final live = liveAuthEmail();
  if (live != null && !canTogglePremium(live)) return false;
  return canTogglePremium(ref.watch(currentUserEmailProvider));
});

/// Trạng thái công tắc Premium thử nghiệm, lưu trên máy.
///
/// null = chưa động vào, dùng gói thật. Xem `wr_premium_override.dart`.
final premiumOverrideProvider =
    StateNotifierProvider<PremiumOverrideNotifier, bool?>(
      (ref) =>
          PremiumOverrideNotifier(email: ref.watch(currentUserEmailProvider))
            ..load(),
    );

class PremiumOverrideNotifier extends StateNotifier<bool?> {
  /// [email] là email người đang đăng nhập theo provider; notifier vẫn hỏi lại
  /// [liveAuthEmail] và ưu tiên câu trả lời của phiên thật.
  PremiumOverrideNotifier({String? email})
    : _providerEmail = email,
      super(null);

  final String? _providerEmail;

  static const String _key = 'wr_dev_premium_override';

  /// Email của người đã bật công tắc. Không có nó thì công tắc là của MÁY chứ
  /// không của TÀI KHOẢN, và người tiếp theo đăng nhập trên máy này thừa hưởng
  /// Premium của chủ sản phẩm.
  static const String _ownerKey = 'wr_dev_premium_override_owner';

  /// Email dùng để xét quyền: phiên Supabase thật nếu có, không thì giá trị
  /// provider (đường dùng trong test).
  String? get _email => liveAuthEmail() ?? _providerEmail;

  /// Đã có thao tác bật/tắt trong phiên này chưa.
  ///
  /// [load] chạy bất đồng bộ ngay lúc dựng notifier. Nếu người dùng kịp chạm
  /// công tắc trước khi nó đọc xong SharedPreferences, kết quả đọc — vốn là
  /// trạng thái CŨ — sẽ đè lên thao tác vừa rồi và nút trông như không ăn.
  bool _touched = false;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // containsKey chứ không phải getBool ?? false: "chưa động vào" và "đã ép
      // về miễn phí" là hai trạng thái khác nhau.
      final stored = prefs.containsKey(_key) ? prefs.getBool(_key) : null;
      final resolved = overrideForAccount(
        stored: stored,
        storedOwner: prefs.getString(_ownerKey),
        current: _email,
      );
      if (!_touched) state = resolved;
      // Công tắc không thuộc về người đang đăng nhập thì xoá hẳn khỏi máy, đừng
      // để nằm đó chờ chủ nó đăng nhập lại. Nghiệm thu xong là hết chuyện.
      if (!_touched && resolved == null && stored != null) {
        await prefs.remove(_key);
        await prefs.remove(_ownerKey);
      }
    } catch (_) {
      /* không đọc được thì coi như chưa động vào — dùng gói thật */
    }
  }

  /// [value] null nghĩa là trả về gói thật.
  ///
  /// Người không thuộc danh sách nội bộ gọi hàm này thì không có gì xảy ra —
  /// nút vốn đã bị ẩn, đây là chốt chặn thứ hai cho trường hợp UI hiện nhầm.
  Future<void> set(bool? value) async {
    final email = _email;
    if (value != null && !canTogglePremium(email)) return;
    _touched = true;
    state = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null) {
        await prefs.remove(_key);
        await prefs.remove(_ownerKey);
      } else {
        await prefs.setBool(_key, value);
        await prefs.setString(_ownerKey, email!.trim().toLowerCase());
      }
    } catch (_) {
      /* best-effort: đổi được trong phiên này, mở lại app thì mất */
    }
  }
}

/// Fetches WrEntitlement for current user.
/// Returns WrEntitlement(plan: WrPlan.free) on null/error (safe default).
///
/// HAI NGUỒN, HOẶC BÊN NÀO CŨNG ĐƯỢC (khách chốt 2026-08-01: "nếu trên web
/// role Premium thì trên app cũng Premium luôn"):
///   • `cc_profiles.role` ∈ {premium, admin} — gói mua trên web;
///   • `wr_entitlements` — gói mua trong app, khi nào mở thanh toán thì tới.
/// Không đồng bộ dữ liệu giữa hai bảng, chỉ HỢP hai câu trả lời lúc đọc. Đồng
/// bộ bằng migration là cách đã làm hỏng một lần rồi (xem migration
/// `20260731160000` và bản lùi `20260731170000`): nó chép trạng thái tại một
/// thời điểm, rồi trạng thái đó mốc đi. Hợp lúc đọc thì không bao giờ mốc.
///
/// `premiumOverrideProvider` vẫn tồn tại để giữ public/test APIs và đường chat
/// nội bộ tương thích, nhưng không còn là nguồn entitlement runtime. Quyền
/// production phải đến từ web role hoặc bản ghi mua trong app, nên một giá trị
/// demo đã lưu trước khi bỏ công tắc khỏi Profile không thể cấp hoặc thu hồi
/// quyền thật.
final wrEntitlementProvider = FutureProvider<WrEntitlement>((ref) async {
  // Nguồn 1 — vai trò trên web.
  //
  // `await ... .future` chứ không phải `.valueOrNull`: chờ hồ sơ tải xong rồi
  // hẵng trả lời. Đọc giá trị hiện có sẽ trả "miễn phí" trong khoảnh khắc đầu
  // và người Premium thấy paywall nháy lên rồi mới biến mất.
  var webPremium = false;
  try {
    final cc = await ref.watch(ccProfileProvider.future);
    webPremium = isWebPremiumRole(cc['role'] as String?);
  } catch (_) {
    /* không đọc được hồ sơ web thì còn nguồn 2 bên dưới */
  }
  // validUntil null: vai trò web không mang hạn dùng, hết hạn là trang quản trị
  // hạ role xuống. Bịa một ngày ở đây sẽ tự khoá app trong khi web vẫn mở.
  if (webPremium) return WrEntitlement(plan: WrPlan.premium);

  // Nguồn 2 — gói mua trong app.
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  try {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return WrEntitlement(plan: WrPlan.free);
    final record = await repo.fetchEntitlement(userId);
    if (record == null) return WrEntitlement(plan: WrPlan.free);
    _scheduleEntitlementRecheck(ref, record.validUntil);
    return WrEntitlement.fromRecord(record);
  } catch (_) {
    return WrEntitlement(plan: WrPlan.free);
  }
});

/// Hỏi lại server ngay sau mốc hết kỳ thay vì tin con số đọc lúc mở app.
///
/// [WrEntitlement.isPremium] so hạn với giờ hiện tại mỗi lần đọc, nên app đang
/// mở qua mốc chuyển kỳ sẽ tự hạ về bản miễn phí — trong khi kho ứng dụng vừa
/// gia hạn và `wr-google-notifications` / `wr-apple-notifications` đã nới hạn
/// trên server vài giây sau đó. Gặp trên máy thật 20/10/2026 với gói thử 5 phút.
///
/// Chỉ hẹn khi mốc nằm trong 24 giờ tới: hạn xa hơn thì lần mở app sau (và lần
/// app quay lại từ nền — xem `WrIapController`) đã đủ đọc lại. Hẹn 30 giây sau
/// mốc cho thông báo gia hạn kịp về; vừa qua mốc chưa tới 5 phút mà vẫn chưa
/// thấy hạn mới thì hỏi thêm mỗi phút một lần.
void _scheduleEntitlementRecheck(Ref ref, DateTime? validUntil) {
  if (validUntil == null) return;
  final now = DateTime.now();
  final Duration wait;
  if (validUntil.isAfter(now)) {
    final untilEnd = validUntil.difference(now);
    if (untilEnd > const Duration(hours: 24)) return;
    wait = untilEnd + const Duration(seconds: 30);
  } else if (now.difference(validUntil) < const Duration(minutes: 5)) {
    wait = const Duration(minutes: 1);
  } else {
    return;
  }
  final timer = Timer(wait, ref.invalidateSelf);
  ref.onDispose(timer.cancel);
}

/// Các gói Premium bán trong app (năm / tháng), xếp theo `display_order`.
///
/// Không bao giờ ném và không bao giờ rỗng: hỏng mạng hoặc bảng chưa có gói nào
/// thì trả đúng một [WrPremiumPricing.fallback] — Paywall vẫn có con số để
/// hiển thị, còn nút mua tự khoá vì gói mặc định thiếu `productId`.
final wrPremiumPlansProvider = FutureProvider<List<WrPremiumPricing>>((
  ref,
) async {
  try {
    final plans = await ref.watch(wrRepositoryProvider).getPremiumPlans();
    return plans.isEmpty ? const [WrPremiumPricing.fallback] : plans;
  } catch (_) {
    return const [WrPremiumPricing.fallback];
  }
});

/// Gói chọn sẵn — phần tử đầu của [wrPremiumPlansProvider], tức gói có
/// `display_order` nhỏ nhất (hiện là gói năm).
///
/// Dùng cho những chỗ chỉ cần MỘT con số: màn thanh toán khi mở thẳng không
/// kèm gói đã chọn. Suy ra từ danh sách nên không tốn thêm một lượt gọi mạng.
final wrPremiumPricingProvider = FutureProvider<WrPremiumPricing>((ref) async {
  final plans = await ref.watch(wrPremiumPlansProvider.future);
  return plans.first;
});

/// Bản build này có được bán Premium ngay trong app không.
///
/// Ghi đè trong test để dựng được cả hai bản mà không phải giả lập nền tảng:
/// `wrStorePolicyProvider.overrideWithValue(WrStorePolicy.webLinkOnly)`.
final wrStorePolicyProvider = Provider<WrStorePolicy>(
  (ref) => WrStorePolicy.forThisBuild(),
);

/// Fetch today's check-in (nullable). Used by WrHomeScreen to detect saved state.
final todayCheckinProvider = FutureProvider<Checkin?>((ref) async {
  final repo = ref.watch(wrRepositoryProvider);
  return repo.getTodayCheckin();
});

/// Các lần check-in gần nhất kèm cảm xúc từng ngày — để Home biết lần nhìn lại
/// nào cùng cảm xúc với hôm nay ("Lần gần nhất bạn thấy như vậy"). Lỗi thì
/// rỗng: khối đó im lặng chứ không làm hỏng Home.
final wrRecentCheckinsProvider = FutureProvider<List<Checkin>>((ref) async {
  final repo = ref.watch(wrRepositoryProvider);
  try {
    return await repo.getRecentCheckins(limit: 120);
  } catch (_) {
    return const [];
  }
});

/// Fetch pattern counts for current user, ordered by occurrence_count desc.
final wrPatternCountsProvider = FutureProvider<List<PatternCount>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchPatternCounts(userId);
});

/// Fetch self-check history for current user, newest first.
final wrSelfCheckHistoryProvider = FutureProvider<List<ScaSelfCheckResponse>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchSelfCheckHistory(userId);
});

/// Lần phản hồi gần nhất cho bản đọc Tổng quan ("Khớp với tôi" / "Chưa đúng
/// lắm"). Lỗi đọc (mất mạng, bảng chưa có) coi như chưa phản hồi: màn hình
/// hiện lại hai nút chứ không chặn bản đọc.
final wrOverviewFeedbackProvider = FutureProvider<ReadingFeedback?>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  try {
    return await ref
        .watch(wrReadingFeedbackRepositoryProvider)
        .fetchLatest(userId, kReadingKindOverview);
  } catch (_) {
    return null;
  }
});

/// Câu trả lời gần nhất cho "Điều này có đúng với bạn không?" ở một điểm lặp
/// lại. Lưu cùng nhật ký với bản đọc Tổng quan, mỗi tình huống một loại riêng.
final wrPatternFeedbackProvider =
    FutureProvider.family<ReadingFeedback?, String>((ref, code) async {
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null) return null;
      try {
        return await ref
            .watch(wrReadingFeedbackRepositoryProvider)
            .fetchLatest(userId, patternReadingKind(code));
      } catch (_) {
        return null;
      }
    });

/// Khối "Bạn đang khó ở chỗ nào" của mọi nhóm đủ ngưỡng (tài liệu §2).
///
/// Miễn phí: đây là phần đọc từ chính dữ liệu của người dùng (tài liệu §1).
/// Chạy TỰ ĐỘNG khi mở màn, nên cổng xin phép AI phải nằm ngay ở đây, như
/// [wrNarrativeRefreshProvider].
final wrExperienceAiReadingProvider = FutureProvider<ExperienceAiReading>((
  ref,
) async {
  // Chữ do model viết: đổi ngôn ngữ là phải xin viết lại.
  ref.watch(appLocaleProvider);
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const ExperienceAiReading.none();
  if (!kWrExperienceReadAiEnabled) return const ExperienceAiReading.none();

  final episodes = await ref.watch(wrEpisodeHistoryProvider.future);
  if (episodes.length < kExperienceMinReflections) {
    return const ExperienceAiReading.none();
  }
  final situations = await ref.watch(wrSituationsProvider.future);
  final request = difficultyRequest({
    for (final p in SelfCheckPillar.values)
      p: recurringStories(episodes, situations, p),
  });
  if (request.isEmpty) return const ExperienceAiReading.none();

  final consent = await ref.watch(wrAiConsentProvider.future);
  if (!consent.isGranted) return const ExperienceAiReading.none();

  return ref.watch(wrExperienceReadRepositoryProvider).read(request);
});

/// Lớp 3 — bản AI viết lại của một câu Diễn giải sâu (§7).
///
/// Khoá theo CHÍNH CÂU GỐC, không theo userId: câu đổi thì khoá đổi, nên
/// `.family` tự nhớ đúng một bản cho mỗi câu và không gọi lại khi màn hình dựng
/// lại. Đây là nửa còn lại của §7.3 ("không gọi mỗi lần mở màn hình"); nửa kia
/// là bộ đệm trong `wr_polished_text` ở phía máy chủ.
///
/// `AsyncValue.loading` KHÔNG được hiện vòng xoay ở tầng UI — §7.2 rào chắn 3:
/// "Người dùng không bao giờ nhìn thấy màn hình trống hay vòng xoay chờ ở màn
/// này." Tầng UI đọc `valueOrNull` rồi lùi về câu gốc.
final wrPolishedTextProvider = FutureProvider.family<String?, String>((
  ref,
  original,
) async {
  if (!kPolishEnabled) return null;
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.polishText(original);
});

/// Fetch latest insight for current user.
final wrLatestInsightProvider = FutureProvider<WrInsight?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchLatestInsight(userId);
});

/// Fetch WR situations list (shared between home and discover screens).
final wrSituationsProvider = FutureProvider<List<WrSituation>>((ref) async {
  final repo = ref.watch(wrContentRepositoryProvider);
  return repo.fetchSituations();
});

/// Pattern Nâng cao — bản tường thuật diễn biến thay đổi qua thời gian.
/// Hai Lớp v1.2 §III: Paid.
final wrPatternNarrativesProvider = FutureProvider<List<PatternNarrative>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchPatternNarratives(userId);
});

/// Đoạn Diễn biến mới nhất ĐÚNG ngôn ngữ đang bật, hoặc `null`.
///
/// Trả `null` thay vì rơi về đoạn tiếng khác là cố ý. Hiện đoạn tiếng Việt trên
/// một màn tiếng Anh không phải "có còn hơn không": người dùng vừa chọn tiếng
/// Anh, thấy nguyên một khối tiếng Việt thì kết luận app không đổi được ngôn
/// ngữ — chính là điều khách báo 10/09. Im lặng vài chục giây rồi hiện đúng
/// tiếng thì trung thực hơn, và câu chờ nói rõ đang chờ gì.
PatternNarrative? currentLocaleNarrative(List<PatternNarrative> narratives) {
  for (final n in narratives) {
    if (n.matchesCurrentLocale) return n;
  }
  return null;
}

/// Xin máy chủ kể lại "Diễn biến theo thời gian" — chạy nền, không chặn tab.
///
/// ---------------------------------------------------------------------------
/// VÌ SAO CÓ PROVIDER NÀY
/// ---------------------------------------------------------------------------
///
/// `wr_pattern_narratives` chỉ được ghi bởi Edge Function `wr-narrative`, và
/// hàm đó phải có ai gọi. Không có provider này thì bảng vĩnh viễn rỗng và thẻ
/// navy ở tab Hành trình vĩnh viễn nói "Chưa đủ dữ liệu để kể lại diễn biến" —
/// đúng lỗi khách báo 2026-08-24 sau 21 mảnh ký ức.
///
/// TÁCH KHỎI [wrPatternNarrativesProvider] chứ không gộp vào. Gộp thì mỗi lần
/// mở tab Hành trình phải chờ một lượt gọi model (tới 60 giây) mới thấy được
/// nội dung CŨ vốn đã nằm sẵn trong database. Ở đây: nội dung hiện ra ngay, còn
/// bản kể mới tới sau và thay chữ khi có.
///
/// KHÔNG watch [wrPatternNarrativesProvider] — đó là chốt chặn vòng lặp. Provider
/// này `invalidate` provider kia; nếu nó cũng đọc provider kia thì hai bên đánh
/// thức nhau vô hạn, mỗi vòng một lượt gọi model trả tiền thật.
final wrNarrativeRefreshProvider = FutureProvider<WrNarrativeRefresh>((
  ref,
) async {
  // Đổi ngôn ngữ là phải xin viết lại. Đây là chỗ DUY NHẤT trong app mà đổi
  // ngôn ngữ kéo theo một lượt gọi server — chữ do model viết, không getter nào
  // dịch hộ được. Mọi thứ khác chỉ dựng lại widget là xong (xem
  // `user_session_scope.dart`).
  ref.watch(appLocaleProvider);

  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const WrNarrativeRefresh.unavailable();

  // Chưa được phép gửi dữ liệu sang AI thì DỪNG Ở ĐÂY.
  //
  // Provider này khác ba luồng AI kia ở một điểm quyết định: nó chạy TỰ ĐỘNG
  // khi người dùng mở mục Diễn biến, không có nút nào để đặt cổng chặn trước.
  // Nên chốt chặn phải nằm ngay trong chính provider. Thiếu dòng này là dữ liệu
  // nhìn lại của người dùng bay sang OpenRouter mà họ chưa hề được hỏi — đúng
  // thứ Guideline 5.1.1(i) cấm và là lý do bản 1.0 (6) bị từ chối.
  //
  // Lời mời bật lên nằm ở chính màn Diễn biến, xem `wr_journey_narrative_screen`.
  final consent = await ref.watch(wrAiConsentProvider.future);
  if (!consent.isGranted) return const WrNarrativeRefresh.unavailable();

  // Diễn giải qua thời gian là Premium (Hai Lớp v1.2 §III). Máy chủ cũng kiểm
  // tra lại — chặn ở đây chỉ để khỏi tốn một vòng mạng cho câu trả lời đã biết.
  final entitlement = await ref.watch(wrEntitlementProvider.future);
  if (!entitlement.isPremium) return const WrNarrativeRefresh.unavailable();

  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  final result = await repo.refreshPatternNarrative();
  if (result.generated) ref.invalidate(wrPatternNarrativesProvider);
  return result;
});

/// Growth Journey snapshots (Progress, Direction). Hai Lớp v1.2 §III: Paid.
final wrGrowthSnapshotsProvider = FutureProvider<List<GrowthJourneySnapshot>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchGrowthSnapshots(userId);
});

/// Context Document (JD, CV). Hai Lớp v1.2 §III: tải lên Free (giới hạn số
/// lượng), phân tích sâu Paid.
final wrContextDocumentsProvider = FutureProvider<List<WrContextDocument>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final repo = ref.watch(wrIntelligenceRepositoryProvider);
  return repo.fetchContextDocuments(userId);
});

/// Bản đọc JD gần nhất có cờ theo tiểu cấu phần (spec 13/12, tầng 2). Null khi
/// người dùng chưa tải JD, hoặc JD chưa được đọc theo luật mới. Ma trận chỉ
/// dùng cờ này để tinh chỉnh phép thử, không đổi ô.
final wrJdAnalysisProvider = Provider<WrDocAnalysis?>((ref) {
  final docs = ref.watch(wrContextDocumentsProvider).valueOrNull ?? const [];
  WrContextDocument? best;
  for (final d in docs) {
    final a = d.analysis;
    if (d.docType != 'jd' || !d.isReady || a == null || !a.hasJdFlags) {
      continue;
    }
    final at = d.analyzedAt ?? d.uploadedAt;
    final bestAt = best?.analyzedAt ?? best?.uploadedAt;
    if (best == null ||
        (at != null && (bestAt == null || at.isAfter(bestAt)))) {
      best = d;
    }
  }
  return best?.analysis;
});

/// Bối cảnh công việc dưới dạng CHỮ, gộp từ mọi nguồn đang có.
///
/// Thứ tự ưu tiên, và vì sao:
///   1. Tài liệu đã phân tích xong (JD trước CV) — đây là lời của chính công
///      việc đó, không phải trí nhớ của người dùng về nó.
///   2. `role_text` người dùng tự viết — vẫn quý, và là thứ duy nhất có trước
///      khi họ tải tài liệu lên.
/// Gộp cả hai chứ không thay thế: một người có thể tải JD của vị trí đang ứng
/// tuyển nhưng mô tả công việc hiện tại bằng chữ, và cả hai đều là bối cảnh thật.
///
/// Null khi không có gì — nơi dùng phải im lặng chứ không bịa.
final wrJobContextTextProvider = FutureProvider<String?>((ref) async {
  final parts = <String>[];

  try {
    final docs = await ref.watch(wrContextDocumentsProvider.future);
    final ready = docs.where((d) => d.isReady).toList()
      // JD nói về công việc, CV nói về người. Đối chiếu kỹ năng với công việc
      // thì JD phải đứng trước.
      ..sort((a, b) {
        int rank(String? t) => switch (t) {
          'jd' => 0,
          'cv' => 1,
          _ => 2,
        };
        return rank(a.docType).compareTo(rank(b.docType));
      });

    for (final d in ready.take(2)) {
      final a = d.analysis;
      if (a != null && !a.isEmpty) {
        parts.addAll(
          [
            if (a.title != null) a.title!,
            a.summary,
            ...a.responsibilities,
            ...a.requirements,
            ...a.skills,
            ...a.keywords,
          ].where((s) => s.trim().isNotEmpty),
        );
      }
      final raw = d.extractedText;
      if (raw != null && raw.isNotEmpty) parts.add(raw);
    }
  } catch (_) {
    /* không đọc được tài liệu thì còn `role_text` bên dưới */
  }

  final role = await ref.watch(wrRoleTextProvider.future);
  if (role != null && role.trim().isNotEmpty) parts.add(role.trim());

  if (parts.isEmpty) return null;
  return parts.join('\n');
});

/// Career Snapshot của người dùng hiện tại (vai trò · mục tiêu · trăn trở).
/// Trả về snapshot rỗng khi chưa đăng nhập hoặc chưa thiết lập.
/// Episode phản tư đang mở của người dùng — WXS §4.5 (pause/resume).
/// Home dùng provider này để mời tiếp tục thay vì bắt đầu lại từ đầu.
/// Trả về null khi bảng chưa tồn tại hoặc chưa có Episode nào đang mở.
final wrOpenEpisodeProvider = FutureProvider<ReflectionEpisode?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  final repo = ref.watch(wrEpisodeRepositoryProvider);
  try {
    return await repo.fetchOpenEpisode(userId);
  } catch (_) {
    return null;
  }
});

/// Thư viện story — nguồn cho khối "Gợi ý khi …" trên màn Hôm nay.
final wrStoriesProvider = FutureProvider<List<WrStory>>((ref) async {
  final repo = ref.watch(wrContentRepositoryProvider);
  try {
    return await repo.fetchStories();
  } catch (_) {
    return const [];
  }
});

/// Career Memory events của người dùng — nguồn phụ cho tab Hành trình
/// (thực hành, kỹ năng, insight rời). Rỗng khi chưa đăng nhập hoặc lỗi đọc.
final wrMemoryEventsProvider = FutureProvider<List<CareerMemoryEvent>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final repo = ref.watch(wrContentRepositoryProvider);
  try {
    return await repo.fetchMemoryEventsForUser(userId);
  } catch (_) {
    return const [];
  }
});

/// Một Episode cụ thể — nguồn cho màn đọc chi tiết mở từ Hành trình.
final wrEpisodeByIdProvider = FutureProvider.family<ReflectionEpisode?, String>(
  (ref, id) async {
    final repo = ref.watch(wrEpisodeRepositoryProvider);
    try {
      return await repo.fetchEpisode(id);
    } catch (_) {
      return null;
    }
  },
);

/// Trần số Episode tải về một lần.
///
/// 500, không phải 50. Con số cũ đủ cho tab Hành trình — chỗ nó sinh ra — nhưng
/// từ khi Career Snapshot lấy `episodes.length` làm MẪU SỐ của cột "Xuất hiện"
/// thì nó thành một cái trần đội lốt sự thật: người đã nhìn lại 200 lần đọc
/// được "14 / 50 lần". `Changelog_CareerSnapshot.docx` §8 đòi con số thật.
///
/// Vẫn giữ một trần thay vì bỏ hẳn: không có trần thì một tài khoản dùng nhiều
/// năm kéo về một danh sách không giới hạn ngay lúc mở app. 500 lượt nhìn lại
/// là quãng vài năm dùng đều đặn, và mỗi hàng Episode rất nhẹ.
const int kEpisodeHistoryLimit = 500;

/// Lịch sử Episode, mới nhất trước — nguồn cho tab Hành trình.
final wrEpisodeHistoryProvider = FutureProvider<List<ReflectionEpisode>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  final repo = ref.watch(wrEpisodeRepositoryProvider);
  try {
    return await repo.fetchEpisodes(userId, limit: kEpisodeHistoryLimit);
  } catch (_) {
    return const [];
  }
});

final wrCareerSnapshotProvider = FutureProvider<CareerSnapshot>((ref) async {
  final repo = ref.watch(wrRepositoryProvider);
  try {
    final profile = await repo.getMobileProfile();
    return profile?.careerSnapshot ?? const CareerSnapshot();
  } catch (_) {
    return const CareerSnapshot();
  }
});

/// Lịch sử tình huống đã chọn gần đây (Hai Lớp v1.6 §4.1).
///
/// Nguồn cho cơ chế xoay vòng chống lặp ở bước chọn tình huống. Lưu theo Person
/// trên `wr_mobile_profiles` chứ không theo phiên (§XII.2), nên vẫn còn hiệu lực
/// sau khi đóng app hoặc đổi thiết bị.
final wrRecentSituationIdsProvider = FutureProvider<List<String>>((ref) async {
  final repo = ref.watch(wrRepositoryProvider);
  try {
    final profile = await repo.getMobileProfile();
    return profile?.recentSituationIds ?? const [];
  } catch (_) {
    // Không đọc được lịch sử thì coi như chưa xem gì — xoay vòng kém đi một
    // nhịp, nhưng danh sách gợi ý vẫn hiện đủ.
    return const [];
  }
});

/// Story ứng với tình huống của Episode đang mở — nguồn cho câu Self Reflection,
/// gợi ý Aha (bước Ý nghĩa) và Practice (bước Lựa chọn).
///
/// Kiến trúc Dữ liệu v1.6 §V. Null khi Episode chưa gắn tình huống nào (người
/// dùng tự viết thay vì chọn chip) hoặc không nối được sang story cùng chiều —
/// khi đó UI phải im lặng, không bịa một câu Aha.
final wrEpisodeStoryProvider = Provider<WrStory?>((ref) {
  final episode = ref.watch(episodeFlowProvider);
  final code = episode?.situationCode;
  if (code == null) return null;

  final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
  final stories = ref.watch(wrStoriesProvider).valueOrNull ?? const [];
  if (situations.isEmpty || stories.isEmpty) return null;

  WrSituation? situation;
  for (final s in situations) {
    if (s.code == code) {
      situation = s;
      break;
    }
  }
  if (situation == null) return null;

  return resolveStoryFor(situation, stories);
});

/// Mô tả công việc hiện tại người dùng tự viết (§XI, `wr_mobile_profiles.role_text`).
final wrRoleTextProvider = FutureProvider<String?>((ref) async {
  try {
    return (await ref.watch(wrRepositoryProvider).getMobileProfile())?.roleText;
  } catch (_) {
    // Không đọc được mô tả công việc thì Cơ hội phát triển vẫn nói được ở mức
    // trụ SCA — không đáng để cả khối biến mất.
    return null;
  }
});

/// Câu hỏi nghề nghiệp người dùng đã gửi, mới nhất trước (họp khách 2026-07-29).
///
/// Rỗng khi chưa đăng nhập hoặc bảng chưa tồn tại — ô hỏi vẫn dùng được, chỉ là
/// không có lịch sử để đọc lại.
final wrCareerQuestionsProvider = FutureProvider<List<CareerQuestion>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const [];
  try {
    return await ref
        .watch(wrIntelligenceRepositoryProvider)
        .fetchCareerQuestions(userId);
  } catch (_) {
    return const [];
  }
});

/// Cơ hội phát triển hiện tại (§XI).
///
/// Ưu tiên bản đối tác đã tổng hợp sẵn trong `wr_growth_opportunities`; chưa có
/// thì suy ra bằng luật ngay trên máy. Thứ tự này để khi đối tác bật AI, app tự
/// dùng bản của họ mà không cần sửa gì thêm.
///
/// Null nghĩa là chưa đủ dữ liệu — §11.3 yêu cầu im lặng, không bịa.
final wrGrowthOpportunityProvider = FutureProvider<GrowthOpportunity?>((
  ref,
) async {
  // Câu gợi ý dựng bằng `tr()` rồi nằm trong cache — không có dòng này thì đổi
  // ngôn ngữ xong thẻ vẫn nói tiếng cũ.
  wrWatchLocale(ref);

  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;

  try {
    final stored = await ref
        .watch(wrIntelligenceRepositoryProvider)
        .fetchLatestGrowthOpportunity(userId);
    if (stored != null) return stored;
  } catch (_) {
    /* bảng chưa có hoặc mạng hỏng — rơi xuống bản suy ra bằng luật */
  }

  final episodes = await ref.watch(wrEpisodeHistoryProvider.future);
  final situations = await ref.watch(wrSituationsProvider.future);
  final roleText = await ref.watch(wrRoleTextProvider.future);

  // Khoảng trống giữa công việc đang làm và kỹ năng đã hình thành là một nguồn
  // đầu vào của Cơ hội phát triển (spec Kỹ năng đã hình thành). Chỉ Premium:
  // phép đối chiếu với JD là diễn giải, đúng trục đã định ở chương Nguyên tắc
  // Logic Dữ liệu — phần GHI NHẬN kỹ năng thì vẫn Free.
  var gapTitles = const <String>[];
  final entitlement = await ref.watch(wrEntitlementProvider.future);
  if (entitlement.isPremium) {
    final match = await ref.watch(wrSkillJdMatchProvider.future);
    if (match != null) {
      gapTitles = [for (final t in match.gapThemes) t.title];
    }
  }

  return deriveGrowthOpportunity(
    userId: userId,
    recent: recentSituationIds(episodes),
    situations: situations,
    roleText: roleText,
    skillGapTitles: gapTitles,
    now: DateTime.now(),
  );
});
