// Trà Chiều Nghề Nghiệp — chương trình offline riêng của WorkReflection.
//
// Họp khách 2026-07-29:
//   • Không đẩy toàn bộ workshop của web app sang. Trà Chiều là một chương
//     trình riêng, "tới đó mọi người cũng chỉ phản chiếu trải nghiệm công việc
//     của mình", tức là chính trải nghiệm của app nhưng nói thành lời.
//   • Dùng CHUNG cơ sở dữ liệu với web app (`cc_workshops`), khách tạo buổi ở
//     web, app chỉ đọc. Không dựng màn tạo mới trong app.
//   • Hiển thị CHỮ, tuyệt đối không ảnh: "chị đang muốn nhìn chữ mà được làm
//     cho nó dễ nhìn hơn là có hình vô. Tại vì khi có hình vô là mình phải tổ
//     chức hình trong này như thế nào cho dễ nhìn, chứ không nó bị co hình lại."
//   • Bấm "Xem chi tiết" mới link sang web app.
//
// Pure Dart, không phụ thuộc Flutter → test được trực tiếp.

import '../l10n/wr_tr.dart';
import '../models/workshop_models.dart';
import 'wr_vn_time.dart';

/// Địa chỉ web app dùng cho nút "Xem chi tiết".
///
/// Đổi được lúc build mà không phải sửa code:
/// `flutter build apk --dart-define=WEB_APP_BASE_URL=https://...`
const String kWebAppBaseUrl = String.fromEnvironment(
  'WEB_APP_BASE_URL',
  defaultValue: 'https://www.workreflection.app',
);

/// Đường dẫn web của một buổi Trà Chiều.
///
/// Khuôn đúng là `/services/workshops/<slug hoặc id>` — khách 2026-07-30 gửi
/// link thật: `https://www.workreflection.app/services/workshops/test-1`.
/// Bản trước ghép `cloudandcoral.com/workshops/<id>`, sai cả tên miền lẫn
/// đường dẫn nên bấm vào ra trang 404.
///
/// Route bên web (`/services/workshops/:id`) tự phân biệt UUID với slug, nên
/// truyền slug khi có là ra đúng link người dùng chia sẻ được.
String traChieuWebUrl(String workshopIdOrSlug) =>
    '$kWebAppBaseUrl/services/workshops/$workshopIdOrSlug';

/// Đường dẫn web của một buổi Trà Chiều kèm mã chuyển phiên một lần (nếu có).
///
/// Khi [token] rỗng hoặc `null` thì trả về URL thường như [traChieuWebUrl].
String traChieuWebUrlWithToken(String workshopIdOrSlug, String? token) {
  final base = traChieuWebUrl(workshopIdOrSlug);
  final clean = token?.trim();
  if (clean == null || clean.isEmpty) return base;
  final uri = Uri.parse(base);
  return uri
      .replace(queryParameters: {...uri.queryParameters, 't': clean})
      .toString();
}

/// Tham số đường dẫn của một buổi: slug nếu web đã đặt, không thì UUID.
String traChieuUrlKey(WorkshopDetail workshop) {
  final slug = workshop.slug?.trim();
  return slug == null || slug.isEmpty ? workshop.id : slug;
}

/// Link Zalo để giữ chỗ — khách 2026-07-30: "hoặc dẫn trực tiếp đến Zalo để
/// đăng ký tham gia".
///
/// Mặc định là số Zalo 0866883047 ('https://zalo.me/0866883047').
/// Đặt lúc build nếu muốn override:
/// `flutter build apk --dart-define=TRA_CHIEU_ZALO_URL=https://zalo.me/...`
const String kTraChieuDefaultZaloUrl = 'https://zalo.me/0866883047';

const String kTraChieuZaloUrl = String.fromEnvironment(
  'TRA_CHIEU_ZALO_URL',
  defaultValue: kTraChieuDefaultZaloUrl,
);

/// Nhãn hiển thị của chương trình — dùng chung ở mọi nơi nhắc tới nó.
String get kTraChieuLabel => tr('Trà chiều nghề nghiệp', 'Career Tea Time');

/// Khuôn buổi dưới tên chương trình (script `screenTraChieu`): số người, thời
/// lượng, một câu hỏi. Số chỗ và giờ lấy từ buổi web đã tạo; buổi chưa có số
/// chỗ thì giữ câu chung của chương trình.
String traChieuFormatLabel(WorkshopDetail workshop) {
  final seats = workshop.maxParticipants;
  final people = seats == null || seats <= 0
      ? tr('10 đến 12 người', '10 to 12 people')
      : tr('Tối đa $seats người', 'Up to $seats people');
  final start = workshop.startsAt;
  final end = workshop.endsAt;
  final minutes = start == null || end == null
      ? 0
      : end.difference(start).inMinutes;
  // 90 phút ghi "1,5 tiếng"; tròn giờ thì bỏ phần lẻ.
  final hours = minutes <= 0
      ? '2'
      : (minutes / 60).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
  return tr(
    '$people · ${hours.replaceFirst('.', ',')} tiếng · một câu hỏi duy nhất',
    '$people · $hours hours · a single question',
  );
}

/// Mô tả trên thẻ ở tab Phát triển (script Sprint 2).
String get kTraChieuCardDescription => tr(
  'Một buổi gặp ngoài đời thật. Không hội thảo, không sân khấu, chỉ ngồi quanh một bàn trà.',
  'A real-life gathering. No seminar, no stage, just sitting around a tea table.',
);

/// Địa điểm khi buổi chưa có địa chỉ (script `screenTraChieu`).
String get kTraChieuNoVenue => tr(
  'TP.HCM, địa điểm sẽ thông báo sau',
  'Ho Chi Minh City, venue to be announced',
);

/// Các giá trị `category` được coi là Trà Chiều.
///
/// Nhiều biến thể vì web app và app mobile không cùng một người nhập liệu: dấu
/// tiếng Việt, gạch nối hay khoảng trắng đều có thể xuất hiện. Thà nhận rộng
/// còn hơn để một buổi đã tạo không bao giờ hiện ra trên điện thoại.
/// Ô "Danh mục" bên web là một Select cố định, và nhãn của nó chạy qua i18n:
/// tiếng Việt lưu xuống "Trà chiều Nghề nghiệp", tiếng Anh lưu xuống "Career
/// Afternoon Tea" (`src/i18n/translations/{vi,en}.ts` → `trChiUNghNghiP`). Ai
/// tạo buổi lúc web đang để tiếng Anh thì `category` xuống DB là bản tiếng Anh,
/// nên phải nhận cả hai — không thì buổi đó có thật mà điện thoại không thấy.
const Set<String> kTraChieuCategoryKeys = {
  'tra chieu',
  'tra chieu nghe nghiep',
  'workreflection tra chieu',
  'wr tra chieu',
  'career afternoon tea',
};

/// Bỏ dấu tiếng Việt và chuẩn hoá về chữ thường, gạch nối thành khoảng trắng.
///
/// Chỉ đủ dùng cho việc so khớp nhãn phân loại — không phải một bộ chuẩn hoá
/// Unicode đầy đủ.
String normalizeCategory(String value) {
  const marks = {
    'àáạảãâầấậẩẫăằắặẳẵ': 'a',
    'èéẹẻẽêềếệểễ': 'e',
    'ìíịỉĩ': 'i',
    'òóọỏõôồốộổỗơờớợởỡ': 'o',
    'ùúụủũưừứựửữ': 'u',
    'ỳýỵỷỹ': 'y',
    'đ': 'd',
  };
  var out = value.toLowerCase().trim();
  for (final entry in marks.entries) {
    for (final ch in entry.key.split('')) {
      out = out.replaceAll(ch, entry.value);
    }
  }
  return out.replaceAll(RegExp(r'[-_]+'), ' ').replaceAll(RegExp(r'\s+'), ' ');
}

/// True khi [workshop] thuộc chương trình Trà Chiều.
bool isTraChieu(WorkshopDetail workshop) {
  final category = workshop.category;
  if (category == null || category.isEmpty) return false;
  return kTraChieuCategoryKeys.contains(normalizeCategory(category));
}

/// Các buổi Trà Chiều chưa diễn ra, sắp theo ngày gần nhất trước.
///
/// [now] truyền vào để test cố định được; production truyền `DateTime.now()`.
/// So sánh theo NGÀY chứ không theo giờ: buổi diễn ra chiều nay vẫn là buổi
/// sắp tới cho tới hết ngày.
List<WorkshopDetail> upcomingTraChieu(
  List<WorkshopDetail> workshops, {
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  return workshops.where(isTraChieu).where((w) {
    final d = DateTime(w.date.year, w.date.month, w.date.day);
    return !d.isBefore(today);
  }).toList()..sort((a, b) => a.date.compareTo(b.date));
}

/// Buổi gần nhất sắp diễn ra, hoặc null khi chưa có buổi nào được mở.
WorkshopDetail? nextTraChieu(
  List<WorkshopDetail> workshops, {
  required DateTime now,
}) => upcomingTraChieu(workshops, now: now).firstOrNull;

/// Vị trí chèn mục Trà Chiều vào danh sách chủ đề thực hành.
///
/// Họp khách 2026-07-29: "em thêm cho chị một cái tab là trà chiều nghề nghiệp
/// … nó ở giữa tư duy hệ thống với AI. Nó sau tư duy hệ thống được."
///
/// [titles] là tiêu đề các chủ đề theo đúng thứ tự đang hiển thị. Trả về chỉ số
/// ngay SAU chủ đề "Tư duy hệ thống". Không tìm thấy chủ đề mỏ neo — thư viện
/// đổi, hoặc người dùng đã ghi danh nó nên nó không còn trong danh sách — thì
/// trả về cuối danh sách: chèn bừa vào giữa còn khó hiểu hơn là để cuối.
int traChieuInsertIndex(List<String> titles) {
  const anchor = 'tu duy he thong';
  for (var i = 0; i < titles.length; i++) {
    if (normalizeCategory(titles[i]).contains(anchor)) return i + 1;
  }
  return titles.length;
}

/// Giá hiển thị của một buổi — "Miễn phí" khi bằng 0.
///
/// Định dạng nghìn bằng dấu chấm theo cách viết tiếng Việt: 99000 → "99.000đ".
String traChieuPriceLabel(WorkshopDetail workshop) {
  if (workshop.price == 0) return tr('Miễn phí', 'Free');
  final amount = workshop.price.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < amount.length; i++) {
    if (i > 0 && (amount.length - i) % 3 == 0) buffer.write('.');
    buffer.write(amount[i]);
  }
  final suffix = workshop.currency.toUpperCase() == 'VND'
      ? 'đ'
      : ' ${workshop.currency}';
  return '$buffer$suffix';
}

/// Dòng giá trên thẻ buổi: "Giữ chỗ 99.000đ", hoặc chỉ "Miễn phí".
///
/// Buổi miễn phí không ghép tiền tố: "Giữ chỗ Miễn phí" là một câu không ai nói.
String traChieuSeatLabel(WorkshopDetail workshop) => workshop.price == 0
    ? traChieuPriceLabel(workshop)
    : tr(
        'Giữ chỗ ${traChieuPriceLabel(workshop)}',
        'Reserve a spot ${traChieuPriceLabel(workshop)}',
      );

/// "T7 22/08" theo giờ Việt Nam. Có `starts_at` thì lấy ngày từ đó; không thì
/// dùng cột `date`, vốn là chữ đã sẵn giờ Việt Nam nên không đổi múi giờ.
String _dayLabel(WorkshopDetail workshop) {
  const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  final start = workshop.startsAt;
  final d = start == null ? workshop.date : toVietnamTime(start);
  return '${weekdays[d.weekday - 1]} '
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}';
}

String _hhmm(DateTime instant) {
  final t = toVietnamTime(instant);
  return '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';
}

/// Ngày giờ hiển thị: "T7 22/08, 15:30 – 17:30" — bỏ phần nào không có dữ liệu.
String traChieuWhenLabel(WorkshopDetail workshop) {
  final day = _dayLabel(workshop);
  final start = workshop.startsAt;
  if (start == null) return day;
  final end = workshop.endsAt;
  return end == null
      ? '$day, ${_hhmm(start)}'
      : '$day, ${_hhmm(start)} – ${_hhmm(end)}';
}

/// Tên buổi trong ngoặc cong. Web nhập tên bằng chữ in hoa toàn bộ thì hạ về
/// viết hoa chữ đầu câu, và bỏ ngoặc sẵn có để không chồng hai lớp (L-52).
String traChieuQuotedTitle(WorkshopDetail workshop) {
  var t = workshop.title.trim().replaceAll(RegExp(r'^["“”]+|["“”]+$'), '');
  if (t.isNotEmpty && t == t.toUpperCase() && t != t.toLowerCase()) {
    t = t[0] + t.substring(1).toLowerCase();
  }
  return '“$t”';
}

/// Tiêu đề thẻ Trà Chiều ở tab Phát triển (script: `${ev.label} · 15:00`):
/// "T7 08/08 · 15:00" theo giờ bắt đầu thật của buổi; buổi chưa có giờ thì chỉ
/// ghi ngày.
String traChieuCardLabel(WorkshopDetail workshop) {
  final day = _dayLabel(workshop);
  final start = workshop.startsAt;
  return start == null ? day : '$day · ${_hhmm(start)}';
}
