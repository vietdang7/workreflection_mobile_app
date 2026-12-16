// Cờ JD theo tiểu cấu phần: tầng 2 trong rules/ai-layers.json (spec 13/12).
//
// AI máy chủ (`wr-doc-analyze`) đọc JD và trả cho MỖI tiểu cấu phần một trong
// ba cờ: có trong JD, không có trong JD, chưa đủ dữ liệu. Cờ lưu trong cột
// jsonb `wr_context_documents.analysis` → `dim_flags`.
//   • Chỉ 7 tiểu cấu phần thuộc Cấu trúc và Hoạt động có cờ thật (sca.json →
//     aau_scope). Ba tiểu cấu phần Văn hoá luôn "chưa đủ dữ liệu".
//   • Cờ KHÔNG đổi ô ma trận, chỉ tinh chỉnh phép thử được gợi ý (matrix.json →
//     context_flag).
//   • Mọi phép đọc phải chạy đủ khi người dùng không tải JD.

import '../l10n/wr_tr.dart';
import 'wr_content.dart';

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

/// Đọc `dim_flags` từ jsonb. Mã lạ bị bỏ qua; mảng nằm ngoài 7 mảng trên luôn
/// về "chưa đủ dữ liệu" dù dữ liệu ghi gì.
Map<ScaDimension, JdFlag> parseJdFlags(Object? raw) {
  if (raw is! Map) return const {};
  final out = <ScaDimension, JdFlag>{};
  raw.forEach((k, v) {
    try {
      final d = ScaDimension.fromDb(k.toString().toUpperCase());
      out[d] = kJdScopeDims.contains(d)
          ? JdFlag.fromDb(v?.toString())
          : JdFlag.chuaDuDuLieu;
    } catch (_) {
      /* mã lạ thì bỏ qua */
    }
  });
  return out;
}

/// Nhãn ngắn hiện ra giao diện thay cho mã tiểu cấu phần. NHÁP: khách chưa
/// gửi tên ngắn cho 10 tiểu cấu phần.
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
