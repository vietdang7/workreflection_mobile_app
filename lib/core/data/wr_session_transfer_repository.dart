// Mã chuyển phiên một lần từ app sang web cho trang đăng ký Trà chiều.
//
// Gọi Edge Function `wr-session-transfer-mint` (TTL 60s). Khi khách ẩn danh,
// chưa đăng nhập, lỗi mạng hoặc quá hạn chờ, trả về `null` để app mở thẳng
// URL thường mà không chặn người dùng.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String kWrSessionTransferMintFunction = 'wr-session-transfer-mint';
const Duration kWrSessionTransferTimeout = Duration(seconds: 5);

abstract class WrSessionTransferRepository {
  /// Xin mã chuyển phiên một lần cho buổi [workshopKey].
  ///
  /// KHÔNG BAO GIỜ NÉM: guest, lỗi mạng, 403 `guest_fallback` hay timeout đều
  /// trả `null` để màn hình lùi về URL thường.
  Future<String?> mintTraChieuToken(String workshopKey);
}

class SupabaseWrSessionTransferRepository
    implements WrSessionTransferRepository {
  const SupabaseWrSessionTransferRepository(
    this._client, {
    Duration timeout = kWrSessionTransferTimeout,
  }) : _timeout = timeout;

  final SupabaseClient _client;
  final Duration _timeout;

  @override
  Future<String?> mintTraChieuToken(String workshopKey) async {
    final key = workshopKey.trim();
    if (key.isEmpty) return null;
    try {
      final user = _client.auth.currentUser;
      if (user == null || user.isAnonymous) return null;

      final res = await _client.functions
          .invoke(kWrSessionTransferMintFunction, body: {'workshopKey': key})
          .timeout(_timeout);
      final data = res.data;
      if (data is! Map) return null;
      final token = data['token'];
      if (token is! String) return null;
      final trimmed = token.trim();
      return trimmed.isEmpty ? null : trimmed;
    } catch (_) {
      return null;
    }
  }
}

final wrSessionTransferRepositoryProvider =
    Provider<WrSessionTransferRepository>(
      (ref) => SupabaseWrSessionTransferRepository(Supabase.instance.client),
    );
