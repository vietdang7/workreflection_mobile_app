// Đọc JD ngay trên máy: tầng 2 trong rules/ai-layers.json của gói spec 13/12.
//
// Đầu vào là chữ đã tách từ tệp JD (xem wr_jd_text.dart). Đầu ra cho mỗi tiểu
// cấu phần là MỘT trong ba cờ: có trong JD, không có trong JD, chưa đủ dữ liệu.
//   • Chỉ 7 tiểu cấu phần thuộc Cấu trúc và Hoạt động được xét (sca.json →
//     aau_scope). Ba tiểu cấu phần Văn hoá luôn nhận "chưa đủ dữ liệu".
//   • Cờ KHÔNG đổi ô ma trận, chỉ tinh chỉnh phép thử được gợi ý (matrix.json).
//   • Chữ của người dùng không rời máy và cũng KHÔNG được lưu: chỉ lưu cờ.
//
// Spec ghi tầng này dùng chung mô hình của tầng 1 (vector 81 tình huống). App
// chưa có mô hình đó, nên tạm dò từ khoá bằng luật: cùng một JD luôn ra cùng
// kết quả, đúng bất biến "hai người cùng dữ liệu ra cùng kết luận".
//
// BẢN NHÁP chờ khách duyệt: danh sách từ khoá, nhãn ngắn của 7 mảng và
// ngưỡng độ dài tối thiểu (kJdMinChars) đều chưa có trong spec.

import '../l10n/wr_tr.dart';
import '../models/wr_content.dart';

/// Trạng thái nội dung: đổi thành 'approved' khi khách duyệt.
const String kJdKeywordsStatus = 'draft';

/// Cờ cho một tiểu cấu phần. Giá trị lưu trùng tên trong ai-layers.json.
enum JdFlag {
  coTrongJd('co_trong_jd'),
  khongCoTrongJd('khong_co_trong_jd'),
  chuaDuDuLieu('chua_du_du_lieu');

  const JdFlag(this.dbValue);
  final String dbValue;

  static JdFlag fromDb(String? v) => JdFlag.values.firstWhere(
    (f) => f.dbValue == v,
    orElse: () => JdFlag.chuaDuDuLieu,
  );
}

/// 7 tiểu cấu phần có nghĩa với JD (sca.json → aau_scope.dimensions).
const List<ScaDimension> kJdScopeDims = [
  ScaDimension.s1,
  ScaDimension.s2,
  ScaDimension.s3,
  ScaDimension.a1,
  ScaDimension.a2,
  ScaDimension.a3,
  ScaDimension.a4,
];

/// 3 tiểu cấu phần Văn hoá: luôn "chưa đủ dữ liệu".
const List<ScaDimension> kJdCultureDims = [
  ScaDimension.c1,
  ScaDimension.c2,
  ScaDimension.c3,
];

/// Ít hơn ngần này ký tự (sau khi xoá thông tin cá nhân) thì JD quá ngắn để
/// nói "không có": mọi mảng nhận "chưa đủ dữ liệu". NHÁP.
const int kJdMinChars = 300;

/// Từ khoá theo tiểu cấu phần, viết thường. So khớp bỏ dấu tiếng Việt và tính
/// từ đầu một từ, nên "responsibilit" khớp cả "responsibility" lẫn
/// "responsibilities". NHÁP chờ khách duyệt.
const Map<ScaDimension, List<String>> kJdKeywords = {
  // Ai làm gì, đến đâu thì xong?
  ScaDimension.s1: [
    'trách nhiệm',
    'phạm vi công việc',
    'báo cáo cho',
    'báo cáo trực tiếp',
    'quyền hạn',
    'vai trò',
    'kết quả mong đợi',
    'tiêu chí đánh giá',
    'chỉ tiêu',
    'kpi',
    'okr',
    'responsibilit',
    'accountab',
    'reports to',
    'reporting to',
    'scope of',
    'deliverable',
  ],
  // Chúng ta phối hợp với nhau theo cách nào?
  ScaDimension.s2: [
    'quy trình',
    'phối hợp',
    'bàn giao',
    'liên phòng ban',
    'làm việc nhóm',
    'sop',
    'process',
    'workflow',
    'collaborat',
    'coordinat',
    'cross-functional',
    'handover',
    'hand-off',
  ],
  // Thông tin đến đúng người, đúng lúc không?
  ScaDimension.s3: [
    'họp định kỳ',
    'báo cáo định kỳ',
    'cập nhật tiến độ',
    'trao đổi thông tin',
    'truyền đạt',
    'kênh thông tin',
    'giao tiếp',
    'communicat',
    'status update',
    'weekly meeting',
    'stand-up',
    'standup',
  ],
  // Tôi có đang đi đúng hướng không?
  ScaDimension.a1: [
    'mục tiêu',
    'định hướng',
    'chiến lược',
    'ưu tiên',
    'tầm nhìn',
    'goal',
    'objective',
    'strateg',
    'roadmap',
    'priorit',
    'vision',
  ],
  // Nhịp làm việc của tôi có ổn định không?
  ScaDimension.a2: [
    'thời gian làm việc',
    'giờ làm việc',
    'ca làm',
    'làm thêm giờ',
    'khối lượng công việc',
    'hạn chót',
    'lịch làm việc',
    'làm việc từ xa',
    'deadline',
    'hybrid',
    'working hours',
    'workload',
    'overtime',
    'shift',
    'remote',
    'flexible',
  ],
  // Tôi có đang học từ những gì mình trải qua không?
  ScaDimension.a3: [
    'đào tạo',
    'huấn luyện',
    'học hỏi',
    'kèm cặp',
    'rút kinh nghiệm',
    'phản hồi',
    'mentor',
    'coaching',
    'onboarding',
    'training',
    'learning',
    'feedback',
    'retrospective',
  ],
  // Tôi có đang ngày càng làm tốt hơn không?
  ScaDimension.a4: [
    'thăng tiến',
    'lộ trình phát triển',
    'phát triển nghề nghiệp',
    'đánh giá hiệu suất',
    'đánh giá năng lực',
    'nâng cao kỹ năng',
    'career path',
    'career development',
    'promotion',
    'performance review',
    'upskill',
    'professional development',
  ],
};

/// Nhãn ngắn hiện ra giao diện thay cho mã tiểu cấu phần. NHÁP.
String jdDimLabel(ScaDimension d) => switch (d) {
  ScaDimension.s1 => tr('Vai trò và phạm vi trách nhiệm', 'Role and scope'),
  ScaDimension.s2 => tr(
    'Cách phối hợp và quy trình',
    'Coordination and process',
  ),
  ScaDimension.s3 => tr('Luồng thông tin', 'Information flow'),
  ScaDimension.a1 => tr('Mục tiêu và hướng đi', 'Goals and direction'),
  ScaDimension.a2 => tr('Nhịp và khối lượng công việc', 'Pace and workload'),
  ScaDimension.a3 => tr('Học hỏi từ trải nghiệm', 'Learning from experience'),
  ScaDimension.a4 => tr('Phát triển nghề nghiệp', 'Career growth'),
  _ => tr('Văn hoá làm việc', 'Work culture'),
};

const String _kRedacted = '[đã xoá]';

final RegExp _emailRe = RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+');

/// Số điện thoại: +84 hoặc 0 rồi 8–10 chữ số, cho phép cách bằng dấu cách,
/// chấm, gạch. Cũng bắt dạng quốc tế chung (+ rồi 9–13 chữ số).
final RegExp _phoneRe = RegExp(
  r'(?:\+?84|0)(?:[\s.\-]?\d){8,10}\b|\+\d(?:[\s.\-]?\d){8,12}\b',
);

/// Xoá email, số điện thoại và tên công ty (nếu người dùng gõ vào).
String redactJdText(String text, {String? companyName}) {
  var out = text
      .replaceAll(_emailRe, _kRedacted)
      .replaceAll(_phoneRe, _kRedacted);
  final company = companyName?.trim() ?? '';
  if (company.length >= 2) {
    out = out.replaceAll(
      RegExp(RegExp.escape(company), caseSensitive: false),
      _kRedacted,
    );
  }
  return out;
}

const Map<String, String> _viFold = {
  'àáạảãâầấậẩẫăằắặẳẵ': 'a',
  'èéẹẻẽêềếệểễ': 'e',
  'ìíịỉĩ': 'i',
  'òóọỏõôồốộổỗơờớợởỡ': 'o',
  'ùúụủũưừứựửữ': 'u',
  'ỳýỵỷỹ': 'y',
  'đ': 'd',
};

final Map<String, String> _foldMap = {
  for (final e in _viFold.entries)
    for (final ch in e.key.split('')) ch: e.value,
};

/// Viết thường, bỏ dấu, gộp mọi khoảng trắng và dấu câu thành một dấu cách.
String jdFold(String s) {
  final lower = s.toLowerCase();
  final b = StringBuffer();
  for (final ch in lower.split('')) {
    b.write(_foldMap[ch] ?? ch);
  }
  return ' ${b.toString().replaceAll(RegExp(r'[^a-z0-9+\-]+'), ' ').trim()} ';
}

/// Cờ cho cả 10 tiểu cấu phần. JD ngắn hơn [kJdMinChars] thì mọi mảng là
/// "chưa đủ dữ liệu"; dài đủ thì mảng có ít nhất một từ khoá là "có trong JD",
/// không có là "không có trong JD".
Map<ScaDimension, JdFlag> readJdFlags(
  String text, {
  Map<ScaDimension, List<String>> keywords = kJdKeywords,
}) {
  final enough = text.trim().length >= kJdMinChars;
  final folded = jdFold(text);
  return {
    for (final d in kJdScopeDims)
      d: !enough
          ? JdFlag.chuaDuDuLieu
          : (keywords[d] ?? const []).any(
              (k) => folded.contains(' ${jdFold(k).trim()}'),
            )
          ? JdFlag.coTrongJd
          : JdFlag.khongCoTrongJd,
    for (final d in kJdCultureDims) d: JdFlag.chuaDuDuLieu,
  };
}

/// Kết quả một lần đọc JD, lưu trên máy. Không chứa chữ của JD.
class WrJdReading {
  const WrJdReading({
    required this.fileName,
    required this.readAt,
    required this.flags,
  });

  final String fileName;
  final DateTime readAt;
  final Map<ScaDimension, JdFlag> flags;

  JdFlag flagOf(ScaDimension d) => flags[d] ?? JdFlag.chuaDuDuLieu;

  List<ScaDimension> dimsWith(JdFlag f) =>
      kJdScopeDims.where((d) => flagOf(d) == f).toList();

  /// True khi JD quá ngắn nên cả 7 mảng đều "chưa đủ dữ liệu".
  bool get tooShort =>
      kJdScopeDims.every((d) => flagOf(d) == JdFlag.chuaDuDuLieu);

  Map<String, dynamic> toJson() => {
    'file_name': fileName,
    'read_at': readAt.toIso8601String(),
    'flags': {for (final e in flags.entries) e.key.dbValue: e.value.dbValue},
  };

  static WrJdReading? fromJson(Map<String, dynamic> j) {
    final at = DateTime.tryParse(j['read_at'] as String? ?? '');
    final raw = j['flags'];
    if (at == null || raw is! Map) return null;
    final flags = <ScaDimension, JdFlag>{};
    raw.forEach((k, v) {
      try {
        flags[ScaDimension.fromDb(k as String)] = JdFlag.fromDb(v as String?);
      } catch (_) {
        /* mã lạ thì bỏ qua */
      }
    });
    return WrJdReading(
      fileName: j['file_name'] as String? ?? '',
      readAt: at,
      flags: flags,
    );
  }
}
