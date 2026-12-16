// Lời dặn cho model đọc tài liệu, và bộ chuẩn hoá kết quả nó trả về.
//
// Tách khỏi `index.ts` để test được không cần mạng: `analysis_test.ts` bơm thẳng
// JSON model từng trả để kiểm tra bộ chuẩn hoá.

import { stripMarkdown } from '../_shared/strip_markdown.ts';

/// Ba trụ SCA, dùng chung tên với Self-Check trong app.
///   S = Sự rõ ràng · C = Mối quan hệ · A = Cách làm việc
export type Pillar = 'S' | 'C' | 'A';

/// Cờ JD cho một tiểu cấu phần (spec 13/12, rules/ai-layers.json → tầng 2).
export type JdFlag = 'co_trong_jd' | 'khong_co_trong_jd' | 'chua_du_du_lieu';

/// 7 tiểu cấu phần có nghĩa với JD (sca.json → aau_scope), kèm câu hỏi của
/// từng mảng để model biết đang dò điều gì.
export const JD_SCOPE_DIMS: ReadonlyArray<readonly [string, string]> = [
  ['S1', 'Ai làm gì, đến đâu thì xong? (vai trò, phạm vi trách nhiệm, quyền hạn, kết quả mong đợi)'],
  ['S2', 'Chúng ta phối hợp với nhau theo cách nào? (quy trình, phối hợp, bàn giao giữa các bên)'],
  ['S3', 'Thông tin đến đúng người, đúng lúc không? (kênh thông tin, họp, báo cáo, cập nhật tiến độ)'],
  ['A1', 'Tôi có đang đi đúng hướng không? (mục tiêu, ưu tiên, định hướng công việc)'],
  ['A2', 'Nhịp làm việc của tôi có ổn định không? (giờ làm, khối lượng, hạn chót, cách sắp lịch)'],
  ['A3', 'Tôi có đang học từ những gì mình trải qua không? (đào tạo, kèm cặp, phản hồi, rút kinh nghiệm)'],
  ['A4', 'Tôi có đang ngày càng làm tốt hơn không? (lộ trình phát triển, đánh giá năng lực, thăng tiến)'],
];

/// 3 tiểu cấu phần Văn hoá: tài liệu không nói được, luôn "chưa đủ dữ liệu".
export const JD_CULTURE_DIMS = ['C1', 'C2', 'C3'] as const;

export interface DocAnalysis {
  doc_type: string;
  title: string | null;
  summary: string;
  responsibilities: string[];
  requirements: string[];
  skills: string[];
  keywords: string[];
  pillars: Record<Pillar, number>;
  /// Cờ JD cho cả 10 tiểu cấu phần. Chỉ JD mới có cờ thật; CV và tài liệu
  /// khác nhận "chua_du_du_lieu" ở mọi mảng. Cờ KHÔNG đổi ô ma trận, chỉ
  /// tinh chỉnh phép thử được gợi ý (rules/matrix.json → context_flag).
  dim_flags: Record<string, JdFlag>;
  language: string | null;
}

/// Lời dặn đọc tài liệu.
///
/// Ba ràng buộc quan trọng nhất, và vì sao:
///   • CHỈ ghi điều CÓ TRONG tài liệu. Model đọc một JD thiếu phần yêu cầu sẽ
///     rất sẵn lòng "bổ sung" yêu cầu điển hình của ngành — và người dùng sẽ
///     tin đó là JD của họ.
///   • Giữ nguyên văn tiếng Việt của tài liệu, không dịch, không diễn giải lại.
///   • Trọng số ba trụ chấm theo thứ tài liệu NHẤN MẠNH, không theo cảm nhận về
///     nghề. Không thấy gì thì chấm 0, không chấm "trung bình cho an toàn".
export function buildExtractionPrompt(docType: string): string {
  const kind = docType === 'jd'
    ? 'một bản mô tả công việc (JD)'
    : docType === 'cv'
    ? 'một hồ sơ năng lực (CV)'
    : 'một tài liệu liên quan tới công việc';

  return `Bạn đang đọc ${kind} do người dùng tải lên. Hãy đọc toàn bộ chữ trong tài liệu và trả về DUY NHẤT một đối tượng JSON, không kèm lời dẫn, không bọc trong dấu \`\`\`.

Cấu trúc JSON:
{
  "doc_type": "jd" | "cv" | "other",
  "title": "chức danh hoặc tiêu đề tài liệu, null nếu không có",
  "summary": "2-3 câu tóm tắt tài liệu này nói gì",
  "responsibilities": ["từng đầu việc/trách nhiệm, mỗi mục một dòng"],
  "requirements": ["từng yêu cầu năng lực, bằng cấp, kinh nghiệm"],
  "skills": ["kỹ năng được nêu tên"],
  "keywords": ["8-15 từ khoá quan trọng nhất"],
  "pillars": { "S": 0-5, "C": 0-5, "A": 0-5 },
  "dim_flags": { "S1": "co_trong_jd" | "khong_co_trong_jd" | "chua_du_du_lieu", ... đủ 7 mã S1, S2, S3, A1, A2, A3, A4 },
  "language": "vi" | "en" | ...,
  "raw_text": "TOÀN BỘ chữ bạn đọc được trong tài liệu, giữ nguyên thứ tự"
}

Quy tắc bắt buộc:
1. CHỈ ghi những gì thật sự có trong tài liệu. Không suy đoán, không thêm điều
   "thường thấy" của ngành nghề đó. Không có thì để mảng rỗng hoặc null.
2. Giữ nguyên ngôn ngữ và cách dùng từ của tài liệu. Không dịch sang tiếng khác.
3. "raw_text" phải là chữ đọc được từ tài liệu, không phải bản tóm tắt của bạn.
4. Trọng số "pillars" chấm theo mức tài liệu NHẤN MẠNH mỗi nhóm, thang 0-5:
   - S (Sự rõ ràng): mục tiêu, kỳ vọng, trách nhiệm, quy trình, kế hoạch, báo cáo, phân tích.
   - C (Mối quan hệ): giao tiếp, phối hợp, khách hàng, đội nhóm, đàm phán, dẫn dắt người khác.
   - A (Cách làm việc): chủ động, linh hoạt, đa nhiệm, chịu áp lực, tự sắp xếp, cải tiến.
   Không thấy dấu hiệu nào thì chấm 0. Đừng chấm đều cho an toàn.
5. Nếu ảnh mờ hoặc không đọc được chữ, trả "raw_text": "" và các mảng rỗng.
6. "dim_flags": với TỪNG mảng dưới đây, xét tài liệu có NÓI RÕ về điều đó không:
${JD_SCOPE_DIMS.map(([code, q]) => `   - ${code}: ${q}`).join('\n')}
   - "co_trong_jd": tài liệu nói rõ điều này (có câu chữ cụ thể).
   - "khong_co_trong_jd": tài liệu đủ dài và đủ chi tiết, nhưng không nói gì về điều này.
   - "chua_du_du_lieu": tài liệu quá ngắn, quá sơ sài, hoặc không phải JD nên không kết luận được.
   Ba giá trị trên là MÃ cố định: chép đúng nguyên mã, không dịch, kể cả khi phần còn lại viết bằng tiếng Anh.
   Chỉ dựa vào câu chữ có thật trong tài liệu. Không đoán theo ngành nghề.
7. Không ghi tên công ty, tổ chức hay thương hiệu vào bất kỳ trường nào.
8. Thông tin cá nhân trong tài liệu đã được thay bằng nhãn như [HỌ TÊN],
   [EMAIL], [SỐ ĐIỆN THOẠI], [ĐỊA CHỈ], [NGÀY SINH], [SỐ ĐỊNH DANH],
   [LIÊN KẾT CÁ NHÂN], [TÊN CÔNG TY]. Tuyệt đối không suy đoán, trích xuất hay tái tạo thông
   tin nhận diện cá nhân, và không đưa các nhãn đó vào kết quả. "summary" nói
   về công việc, năng lực, kinh nghiệm, không gọi tên người.`;
}

function asString(v: unknown): string | null {
  if (typeof v !== 'string') return null;
  const t = v.trim();
  return t.length > 0 ? t : null;
}

/// Chữ do MODEL viết ra — lột Markdown trước khi lưu (mục 17.1, khách 09/09).
///
/// Tách riêng khỏi [asString] vì `raw_text` KHÔNG được đi qua đây: đó là chữ
/// của chính tài liệu người dùng tải lên, và một bản JD hoàn toàn có thể dùng
/// gạch đầu dòng `- ` hay dấu sao thật. Lột ở đó là âm thầm sửa tài liệu của
/// họ, chứ không phải dọn thói quen của model.
function asProse(v: unknown): string | null {
  const s = asString(v);
  return s == null ? null : (asString(stripMarkdown(s)) ?? null);
}

function asStringList(v: unknown, max = 30): string[] {
  if (!Array.isArray(v)) return [];
  const out: string[] = [];
  for (const item of v) {
    const s = asProse(item);
    // Bỏ trùng: model hay lặp lại một yêu cầu ở cả `requirements` lẫn `skills`,
    // và danh sách hiển thị lên màn hình thì lặp trông như lỗi.
    if (s && !out.includes(s)) out.push(s);
    if (out.length >= max) break;
  }
  return out;
}

const FLAG_VALUES: ReadonlyArray<JdFlag> = [
  'co_trong_jd',
  'khong_co_trong_jd',
  'chua_du_du_lieu',
];

/// Cờ cho cả 10 mảng. Model trả thiếu mã, trả giá trị lạ, hay tài liệu không
/// phải JD thì mảng đó là "chưa đủ dữ liệu": thà nói chưa biết còn hơn đoán.
/// Ba mảng Văn hoá luôn "chưa đủ dữ liệu", dù model có trả gì.
export function normalizeDimFlags(
  raw: unknown,
  isJd: boolean,
): Record<string, JdFlag> {
  const src = (raw && typeof raw === 'object' && !Array.isArray(raw))
    ? raw as Record<string, unknown>
    : {};
  const out: Record<string, JdFlag> = {};
  for (const [code] of JD_SCOPE_DIMS) {
    const v = src[code] ?? src[code.toLowerCase()];
    const s = typeof v === 'string' ? v.trim().toLowerCase() : '';
    out[code] = isJd && (FLAG_VALUES as string[]).includes(s)
      ? s as JdFlag
      : 'chua_du_du_lieu';
  }
  for (const code of JD_CULTURE_DIMS) out[code] = 'chua_du_du_lieu';
  return out;
}

/// Nhãn thay cho tên công ty.
export const COMPANY_LABEL = '[TÊN CÔNG TY]';

/// Xoá tên công ty người dùng tự gõ (spec 13/12: JD được xoá tên công ty
/// trước khi đọc). Không phân biệt hoa thường.
///   • Chỉ khớp nguyên từ: tên "An" không được ăn vào "Ban" hay "bàn".
///   • Tên ngắn (tới 3 ký tự) phải khớp đúng hoa thường, để tên "An" không
///     xoá chữ "an" trong "an toàn".
///   • Chữ bóc từ PDF hay xuống dòng giữa tên và lưu dấu tiếng Việt dạng tách
///     rời, nên gộp về NFC và cho khoảng trắng bất kỳ giữa các từ.
export function redactCompanyName(text: string, company: string | null | undefined): string {
  const name = (company ?? '').normalize('NFC').trim();
  if (name.length < 2) return text;
  const pattern = name
    .split(/\s+/)
    .map((w) => w.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&'))
    .join('\\s+');
  const re = new RegExp(
    `(?<![\\p{L}\\p{N}])${pattern}(?![\\p{L}\\p{N}])`,
    name.length <= 3 ? 'gu' : 'giu',
  );
  return text.normalize('NFC').replace(re, COMPANY_LABEL);
}

function asPillar(v: unknown): number {
  const n = typeof v === 'number' ? v : Number(v);
  if (!Number.isFinite(n)) return 0;
  return Math.max(0, Math.min(5, Math.round(n)));
}

/// Chuẩn hoá thứ model trả về thành đúng hình dạng app mong đợi.
///
/// Model có thể thiếu trường, trả số dạng chuỗi, hoặc trả `null` giữa mảng.
/// Lưu thẳng vào database thì mỗi chỗ đọc lại phải tự phòng thân, và sẽ có chỗ
/// quên.
///
/// [docType] là loại người dùng chọn lúc tải lên. Cờ JD chỉ có nghĩa khi cả
/// người dùng lẫn model đều nói đây là JD.
///
/// Không còn trường `organization` (spec 13/12: tên công ty bị xoá trước khi
/// đọc, nên kết quả cũng không mang nó).
export function normalizeAnalysis(
  parsed: Record<string, unknown>,
  docType = 'jd',
): { analysis: DocAnalysis; extractedText: string } {
  const rawPillars = (parsed.pillars ?? {}) as Record<string, unknown>;
  const modelType = asString(parsed.doc_type) ?? 'other';
  const isJd = docType === 'jd' && modelType === 'jd';

  const analysis: DocAnalysis = {
    doc_type: modelType,
    title: asProse(parsed.title),
    summary: asProse(parsed.summary) ?? '',
    responsibilities: asStringList(parsed.responsibilities),
    requirements: asStringList(parsed.requirements),
    skills: asStringList(parsed.skills),
    keywords: asStringList(parsed.keywords, 20),
    pillars: {
      S: asPillar(rawPillars.S ?? rawPillars.s),
      C: asPillar(rawPillars.C ?? rawPillars.c),
      A: asPillar(rawPillars.A ?? rawPillars.a),
    },
    dim_flags: normalizeDimFlags(parsed.dim_flags, isJd),
    language: asString(parsed.language),
  };

  // `raw_text` để riêng, KHÔNG nhét vào cột `analysis`: nó là phần dài nhất và
  // là thứ duy nhất mọi tính năng khác cần đọc nguyên văn. Để lẫn trong jsonb
  // thì mỗi lần đọc ngữ cảnh phải kéo cả bản phân tích theo.
  const extractedText = asString(parsed.raw_text) ?? '';

  return { analysis, extractedText };
}

/// Trụ nổi trội nhất, dùng để nói một câu ngắn về tài liệu.
/// Null khi không trụ nào nhỉnh hơn — hoà thì im, đừng chọn bừa.
export function dominantPillar(pillars: Record<Pillar, number>): Pillar | null {
  const entries = (['S', 'C', 'A'] as Pillar[])
    .map((p) => [p, pillars[p] ?? 0] as const)
    .sort((a, b) => b[1] - a[1]);
  if (entries[0][1] === 0) return null;
  if (entries[0][1] === entries[1][1]) return null;
  return entries[0][0];
}
