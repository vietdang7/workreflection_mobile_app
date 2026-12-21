// Nối phần thống kê vào app: nghe router, vòng đời app và luồng mua.
//
// Phần này NGHE từ bên ngoài. Ngoại lệ duy nhất là khảo sát 20 câu
// (`WrSelfCheckScreen`): đáp án nằm trong State của màn nên màn phải tự báo
// "đã trả lời mấy câu". Controller không phải gọi vào đây — nhất là `WrIapController` (phạm vi ảnh hưởng rất rộng), nên
// luồng mua được suy ra từ các trạng thái nó phát ra.

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/wr/iap_providers.dart';
import '../l10n/wr_tr.dart';
import '../router/app_router.dart';
import 'wr_analytics_model.dart';
import 'wr_analytics_service.dart';

/// Khoá lưu lựa chọn "Chia sẻ dữ liệu sử dụng" trên máy.
const String kWrUsageAnalyticsPrefKey = 'wr_usage_analytics_enabled';

/// Khoá lưu mã ngẫu nhiên của lần cài app này.
///
/// Không phải mã quảng cáo (IDFA/AAID), không đọc gì từ phần cứng. Xoá app cài
/// lại là ra mã mới. Dùng để đếm cả người chưa đăng nhập — bỏ app ngay ở màn
/// giới thiệu chính là điều cần đo.
const String kWrAnalyticsDeviceIdPrefKey = 'wr_analytics_device_id';

/// Tên nền tảng ghi vào cột `platform`.
String wrAnalyticsPlatform() {
  if (kIsWeb) return 'web';
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      return 'ios';
    case TargetPlatform.android:
      return 'android';
    default:
      return 'other';
  }
}

/// Mẫu đường dẫn của màn đang hiện, ví dụ `/survey/report/:id`.
///
/// Lấy mẫu chứ không lấy đường dẫn thật để không lưu mã báo cáo, mã workshop…
/// Mọi route của app khai đường dẫn tuyệt đối nên `route.path` đã là đủ.
/// Màn đẩy bằng `push` (kể cả màn dạng tấm trượt) và màn trong 4 tab đều đi
/// qua đây: `last` tự lần vào nhánh tab đang mở.
String? wrScreenPatternOf(RouteMatchList config) {
  if (config.isEmpty || config.isError) return null;
  final path = config.last.route.path;
  return path.isEmpty ? null : path;
}

class _SupabaseAnalyticsSink implements WrAnalyticsSink {
  @override
  Future<void> insert(List<Map<String, Object?>> rows) async {
    try {
      await Supabase.instance.client.from('wr_app_events').insert(rows);
    } on PostgrestException catch (e) {
      if (wrAnalyticsIsRejection(e.code)) throw const WrAnalyticsRejected();
      rethrow;
    }
  }
}

/// Mã lỗi Postgres cho biết dữ liệu bị từ chối hẳn — gửi lại vẫn hỏng:
/// 22xxx sai dữ liệu, 23xxx vi phạm ràng buộc (vd. giờ trên máy lệch quá xa),
/// 42xxx không có quyền / sai cột. Các lỗi khác (máy chủ bận, mất mạng) thì
/// thử lại sau.
bool wrAnalyticsIsRejection(String? code) {
  if (code == null || code.length != 5) return false;
  return code.startsWith('22') ||
      code.startsWith('23') ||
      code.startsWith('42');
}

/// Lựa chọn "Chia sẻ dữ liệu sử dụng". Mặc định bật; người dùng tắt ở màn
/// Tài khoản. Lưu trên máy.
class WrUsageAnalyticsEnabledNotifier extends StateNotifier<bool> {
  WrUsageAnalyticsEnabledNotifier() : super(true) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(kWrUsageAnalyticsPrefKey);
      if (saved != null && mounted) state = saved;
    } catch (_) {
      /* đọc hỏng thì giữ mặc định */
    }
  }

  Future<void> set(bool value) async {
    state = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kWrUsageAnalyticsPrefKey, value);
    } catch (_) {
      /* ghi hỏng: lần mở app sau đọc lại giá trị cũ */
    }
  }
}

final wrUsageAnalyticsEnabledProvider =
    StateNotifierProvider<WrUsageAnalyticsEnabledNotifier, bool>(
      (ref) => WrUsageAnalyticsEnabledNotifier(),
    );

/// Dịch vụ gửi sự kiện, sống suốt đời app.
final wrAnalyticsServiceProvider = Provider<WrAnalyticsService>((ref) {
  final service = WrAnalyticsService(
    sink: _SupabaseAnalyticsSink(),
    platform: wrAnalyticsPlatform(),
    locale: () => wrLocaleCode,
  );
  ref.onDispose(service.dispose);

  ref.listen<bool>(
    wrUsageAnalyticsEnabledProvider,
    (_, next) => service.enabled = next,
    fireImmediately: true,
  );

  // Đọc lựa chọn bật/tắt TRƯỚC khi đưa mã máy: chưa có mã máy thì chưa gửi gì,
  // nên người đã tắt không bị gửi lọt mấy sự kiện lúc app vừa mở.
  () async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(kWrUsageAnalyticsPrefKey);
      if (saved != null) service.enabled = saved;
      var id = prefs.getString(kWrAnalyticsDeviceIdPrefKey);
      if (id == null || id.isEmpty) {
        id = wrRandomUuid();
        await prefs.setString(kWrAnalyticsDeviceIdPrefKey, id);
      }
      service.deviceId = id;
    } catch (_) {
      /* không có bộ nhớ máy thì thôi, không gửi */
    }
  }();

  service.appStarted();
  return service;
});

/// Bật toàn bộ phần nghe. `WrApp` watch provider này một lần.
final wrAnalyticsTrackerProvider = Provider<void>((ref) {
  if (!wrAnalyticsRuntimeEnabled) return;
  final service = ref.watch(wrAnalyticsServiceProvider);
  final router = ref.watch(appRouterProvider);

  // 1. Chuyển màn — gồm cả đổi tab và màn tấm trượt.
  void onRoute() {
    final pattern = wrScreenPatternOf(
      router.routerDelegate.currentConfiguration,
    );
    if (pattern != null) service.screen(pattern);
  }

  router.routerDelegate.addListener(onRoute);
  onRoute();

  // 2. App xuống nền / mở lại.
  final lifecycle = AppLifecycleListener(
    onHide: service.onBackground,
    onShow: service.onResume,
  );

  // 3. Mua Premium, suy ra từ trạng thái của luồng mua.
  var buyInFlight = false;
  ref.listen<WrIapState>(wrIapControllerProvider, (prev, next) {
    final outcome = wrPurchaseOutcome(
      previous: (prev?.phase ?? WrIapPhase.idle).name,
      next: next.phase.name,
      buyInFlight: buyInFlight,
      hasError: next.error != null,
    );
    if (outcome == null) return;
    if (outcome == WrPurchaseOutcome.start) {
      buyInFlight = true;
      service.track(WrAnalyticsEventName.purchaseStart);
      return;
    }
    buyInFlight = false;
    service.track(
      WrAnalyticsEventName.purchaseResult,
      props: {'status': outcome.name},
    );
  });

  ref.onDispose(() {
    router.routerDelegate.removeListener(onRoute);
    lifecycle.dispose();
  });
});
