// Ngày của một ghi nhận, viết như bản mẫu v586 (`when`).

import '../l10n/wr_tr.dart';

/// Số ngày lịch từ [at] tới [now], theo giờ máy.
int wrDaysAgo(DateTime at, {DateTime? now}) {
  final n = (now ?? DateTime.now()).toLocal();
  final l = at.toLocal();
  // Dựng ở UTC để ngày đổi giờ mùa hè không làm lệch phép trừ.
  return DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime.utc(l.year, l.month, l.day)).inDays;
}

/// "Hôm nay" · "Hôm qua" · "3 ngày trước"; từ 30 ngày trở đi là "05/11", khác
/// năm thì kèm năm.
String wrRelativeDay(DateTime at, {DateTime? now}) {
  final days = wrDaysAgo(at, now: now);
  if (days == 0) return tr('Hôm nay', 'Today');
  if (days == 1) return tr('Hôm qua', 'Yesterday');
  if (days > 1 && days < 30) return tr('$days ngày trước', '$days days ago');
  final l = at.toLocal();
  final ddmm =
      '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}';
  return l.year == (now ?? DateTime.now()).toLocal().year
      ? ddmm
      : '$ddmm/${l.year}';
}
