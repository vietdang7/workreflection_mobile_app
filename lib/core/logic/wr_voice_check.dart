// Bộ kiểm văn phong theo `docs/spec-13-12-2026/voice/style.json`.
//
// Đặc tả: "Câu không đạt thì KHÔNG hiển thị. Hệ thống lùi về trạng thái
// 'còn ít dữ liệu'." Hàm ở đây chỉ trả danh sách lỗi; nơi gọi quyết định lùi.
//
// Pure Dart, không phụ thuộc Flutter.

/// Một luật văn phong bị vi phạm.
enum WrVoiceRule {
  /// Mã tiểu cấu phần S1..A4 lọt ra chữ hiển thị.
  scaCode,

  /// Dấu gạch ngang dài.
  emDash,

  /// Từ cấm (danh sách CCOS).
  bannedWord,

  /// Hệ thống xưng "tôi".
  systemSaysToi,

  /// Hệ thống gộp nhóm "chúng ta" với người dùng.
  chungTaGopNhom,

  /// "mình" chỉ người dùng (mình là hệ thống).
  minhChiNguoiDung,

  /// Văn nói: "vậy thì".
  spokenRegister,

  /// Từ tuyệt đối dùng làm khẳng định.
  absoluteWord,
}

final RegExp _sca = RegExp(
  r'(?<![\p{L}\d-])[SCA][1-4](?![\p{L}\d-])',
  unicode: true,
);
final RegExp _toi = RegExp(r'(^|[\s"(“])tôi(?![\p{L}])', unicode: true);
const List<String> _banned = ['mindset', 'bứt phá', 'đột phá'];
const List<String> _chungTa = [
  'chúng ta vừa',
  'chúng ta cùng',
  'chúng ta đã thấy',
  'ghi nhận của bạn, chúng ta',
];
const List<String> _minhUser = ['công việc của mình', 'phần việc của mình'];
const List<String> _absolute = [
  'đều',
  'luôn luôn',
  'tất cả',
  'chắc chắn',
  'hoàn toàn',
  'đã thành',
];
const List<String> _absoluteExempt = [
  'đều đặn',
  'không chắc chắn',
  'chưa chắc chắn',
  'sự không chắc',
  'không phải lúc nào cũng',
  'chắc chắn chưa',
];

bool _hasWord(String text, String word) => RegExp(
  '(?<![\\p{L}])${RegExp.escape(word)}(?![\\p{L}])',
  unicode: true,
).hasMatch(text);

/// Các luật mà [text] vi phạm.
///
/// [systemVoice] true: câu do hệ thống nói, áp đủ danh sách chặn.
/// false: giọng người dùng (thư viện tình huống, nút "Đúng với tôi"), chỉ áp
/// các mục chặn ở mọi nơi.
/// [checkAbsolute] false để bỏ qua từ tuyệt đối ở nhãn giao diện ("Xem tất
/// cả"), vì luật đó chỉ dành cho câu nhận định.
Set<WrVoiceRule> wrVoiceViolations(
  String text, {
  bool systemVoice = true,
  bool checkAbsolute = true,
}) {
  final out = <WrVoiceRule>{};
  final lower = text.toLowerCase();
  if (_sca.hasMatch(text)) out.add(WrVoiceRule.scaCode);
  if (text.contains('—')) out.add(WrVoiceRule.emDash);
  if (_banned.any((w) => _hasWord(lower, w))) out.add(WrVoiceRule.bannedWord);
  if (!systemVoice) return out;

  if (_toi.hasMatch(lower)) out.add(WrVoiceRule.systemSaysToi);
  if (_chungTa.any(lower.contains)) out.add(WrVoiceRule.chungTaGopNhom);
  if (_minhUser.any(lower.contains)) out.add(WrVoiceRule.minhChiNguoiDung);
  if (_hasWord(lower, 'vậy thì')) out.add(WrVoiceRule.spokenRegister);
  if (checkAbsolute) {
    var stripped = lower;
    for (final e in _absoluteExempt) {
      stripped = stripped.replaceAll(e, ' ');
    }
    if (_absolute.any((w) => _hasWord(stripped, w))) {
      out.add(WrVoiceRule.absoluteWord);
    }
  }
  return out;
}

/// Câu có được phép hiện không.
bool wrVoiceOk(String text, {bool systemVoice = true}) =>
    wrVoiceViolations(text, systemVoice: systemVoice).isEmpty;
