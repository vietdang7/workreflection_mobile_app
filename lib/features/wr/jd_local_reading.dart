// Providers cho phần đọc JD trên máy. Tách khỏi wr_providers.dart để không
// phình file chung.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/wr_jd_local_store.dart';
import '../../core/logic/wr_jd_reader.dart';
import 'wr_providers.dart';

final wrJdLocalStoreProvider = Provider<WrJdLocalStore>(
  (_) => const WrJdLocalStore(),
);

/// Lần đọc JD gần nhất trên máy này của người dùng hiện tại. Null khi chưa đọc.
/// Việc 6 (ma trận, chọn phép thử) sẽ đọc cờ từ đây.
final wrJdLocalReadingProvider = FutureProvider<WrJdReading?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return ref.watch(wrJdLocalStoreProvider).load(userId);
});
