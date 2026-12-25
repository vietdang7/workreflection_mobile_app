// "Mang về Hôm nay" (bản mẫu v574 `S.carry`): một điều chọn từ Hành trình, hiện
// thành thẻ trên Hôm nay cho tới khi người dùng ghi lại hoặc cất đi.
//
// Lưu trên máy, theo từng tài khoản: đây là một lời nhắc, không phải ghi nhận.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'wr_providers.dart';

String wrCarryKey(String userId) => 'wr_carry_v1_$userId';

class WrCarryNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return null;
    try {
      final sp = await SharedPreferences.getInstance();
      final text = sp.getString(wrCarryKey(userId))?.trim();
      return text == null || text.isEmpty ? null : text;
    } catch (_) {
      return null;
    }
  }

  Future<void> carry(String text) => _set(text.trim());

  Future<void> clear() => _set(null);

  Future<void> _set(String? text) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    state = AsyncData(text);
    try {
      final sp = await SharedPreferences.getInstance();
      if (text == null) {
        await sp.remove(wrCarryKey(userId));
      } else {
        await sp.setString(wrCarryKey(userId), text);
      }
    } catch (_) {
      // Không ghi được xuống máy thì thẻ vẫn hiện trong lượt mở app này.
    }
  }
}

final wrCarryProvider = AsyncNotifierProvider<WrCarryNotifier, String?>(
  WrCarryNotifier.new,
);
