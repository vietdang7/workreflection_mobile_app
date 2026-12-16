// Test bộ chuẩn hoá kết quả đọc tài liệu.
//
// Chạy: deno test supabase/functions/wr-doc-analyze/analysis_test.ts
//
// Vì sao đáng test: thứ model trả về không phải hợp đồng, nó là một lời hứa.
// Mọi trường ở đây đều đã có lần bị trả sai kiểu ở một model nào đó — số dạng
// chuỗi, mảng lẫn null, thiếu hẳn trường. Lưu thẳng vào database thì mỗi chỗ
// đọc lại phải tự phòng thân, và sẽ có chỗ quên.

import { assertEquals } from 'jsr:@std/assert@1';
import {
  buildExtractionPrompt,
  dominantPillar,
  normalizeAnalysis,
  redactCompanyName,
} from './analysis.ts';

Deno.test('bản trả về đầy đủ đi qua nguyên vẹn', () => {
  const { analysis, extractedText } = normalizeAnalysis({
    doc_type: 'jd',
    title: 'Chuyên viên nhân sự',
    organization: 'Công ty ABC',
    summary: 'Tuyển dụng và đào tạo.',
    responsibilities: ['Tuyển dụng', 'Đào tạo'],
    requirements: ['2 năm kinh nghiệm'],
    skills: ['Giao tiếp'],
    keywords: ['nhân sự', 'tuyển dụng'],
    pillars: { S: 2, C: 4, A: 1 },
    language: 'vi',
    raw_text: 'Chuyên viên nhân sự...',
  });

  assertEquals(analysis.title, 'Chuyên viên nhân sự');
  assertEquals(analysis.responsibilities.length, 2);
  assertEquals(analysis.pillars.C, 4);
  assertEquals(extractedText, 'Chuyên viên nhân sự...');
  // Spec 13/12: kết quả không mang tên công ty, kể cả khi model lỡ trả.
  assertEquals('organization' in (analysis as unknown as Record<string, unknown>), false);
});

Deno.test('cờ JD: giữ giá trị hợp lệ, thiếu hoặc lạ thì chưa đủ dữ liệu', () => {
  const { analysis } = normalizeAnalysis({
    doc_type: 'jd',
    dim_flags: {
      S1: 'co_trong_jd',
      s2: 'khong_co_trong_jd',
      S3: 'có',
      A1: 'CO_TRONG_JD',
      C1: 'co_trong_jd',
    },
  });
  const f = analysis.dim_flags;
  assertEquals(f.S1, 'co_trong_jd');
  assertEquals(f.S2, 'khong_co_trong_jd');
  assertEquals(f.S3, 'chua_du_du_lieu');
  assertEquals(f.A1, 'co_trong_jd');
  assertEquals(f.A4, 'chua_du_du_lieu');
  // Văn hoá luôn chưa đủ dữ liệu, dù model trả gì.
  assertEquals(f.C1, 'chua_du_du_lieu');
  assertEquals(Object.keys(f).length, 10);
});

Deno.test('cờ JD: CV hoặc model bảo không phải JD thì không có cờ thật', () => {
  const flags = { S1: 'co_trong_jd' };
  const cv = normalizeAnalysis({ doc_type: 'cv', dim_flags: flags }, 'cv');
  assertEquals(cv.analysis.dim_flags.S1, 'chua_du_du_lieu');
  const notJd = normalizeAnalysis({ doc_type: 'other', dim_flags: flags }, 'jd');
  assertEquals(notJd.analysis.dim_flags.S1, 'chua_du_du_lieu');
});

Deno.test('xoá tên công ty người dùng gõ, không phân biệt hoa thường', () => {
  assertEquals(
    redactCompanyName('Gia nhập ABC Corp. abc corp đang tuyển.', 'ABC Corp'),
    'Gia nhập [TÊN CÔNG TY]. [TÊN CÔNG TY] đang tuyển.',
  );
  // Nguyên từ; tên ngắn phải đúng hoa thường.
  assertEquals(
    redactCompanyName('Làm ở An: Ban quản lý lo an toàn', 'An'),
    'Làm ở [TÊN CÔNG TY]: Ban quản lý lo an toàn',
  );
  // PDF: dấu tách rời (NFD) và xuống dòng giữa tên vẫn xoá được.
  assertEquals(
    redactCompanyName('Tại Công ty\nÁnh Dương.'.normalize('NFD'), 'công ty Ánh Dương'),
    'Tại [TÊN CÔNG TY].'.normalize('NFC'),
  );
  // Tên quá ngắn thì bỏ qua: xoá "A" là xoá nát cả tài liệu.
  assertEquals(redactCompanyName('A và B', 'A'), 'A và B');
  assertEquals(redactCompanyName('Không đổi', null), 'Không đổi');
  // Ký tự đặc biệt trong tên không làm vỡ biểu thức.
  assertEquals(redactCompanyName('Cty (VN)+ tuyển', 'Cty (VN)+'), '[TÊN CÔNG TY] tuyển');
});

Deno.test('thiếu trường thì về rỗng, không văng', () => {
  const { analysis, extractedText } = normalizeAnalysis({});
  assertEquals(analysis.doc_type, 'other');
  assertEquals(analysis.title, null);
  assertEquals(analysis.summary, '');
  assertEquals(analysis.responsibilities, []);
  assertEquals(analysis.pillars, { S: 0, C: 0, A: 0 });
  assertEquals(extractedText, '');
});

Deno.test('trọng số trả về dạng chuỗi hoặc ngoài thang vẫn nắn được', () => {
  const { analysis } = normalizeAnalysis({
    pillars: { S: '3', C: 9, A: -2 },
  });
  assertEquals(analysis.pillars.S, 3);
  assertEquals(analysis.pillars.C, 5);
  assertEquals(analysis.pillars.A, 0);
});

Deno.test('trụ viết thường vẫn nhận', () => {
  const { analysis } = normalizeAnalysis({ pillars: { s: 4, c: 1, a: 0 } });
  assertEquals(analysis.pillars.S, 4);
});

Deno.test('mảng lẫn null, chuỗi rỗng và mục trùng đều bị loại', () => {
  const { analysis } = normalizeAnalysis({
    responsibilities: ['Tuyển dụng', null, '  ', 'Tuyển dụng', 'Đào tạo'],
  });
  assertEquals(analysis.responsibilities, ['Tuyển dụng', 'Đào tạo']);
});

Deno.test('raw_text KHÔNG nằm trong cột analysis', () => {
  // Nó là phần dài nhất và là thứ duy nhất mọi tính năng khác cần nguyên văn.
  // Để lẫn trong jsonb thì mỗi lần dựng ngữ cảnh phải kéo cả bản phân tích theo.
  const { analysis } = normalizeAnalysis({ raw_text: 'dài dòng…' });
  assertEquals('raw_text' in (analysis as unknown as Record<string, unknown>), false);
});

Deno.test('trụ nổi trội: hoà thì im, không chọn bừa', () => {
  assertEquals(dominantPillar({ S: 3, C: 3, A: 1 }), null);
  assertEquals(dominantPillar({ S: 0, C: 0, A: 0 }), null);
  assertEquals(dominantPillar({ S: 1, C: 4, A: 2 }), 'C');
});

Deno.test('lời dặn cấm suy đoán và nói rõ loại tài liệu', () => {
  const jd = buildExtractionPrompt('jd');
  assertEquals(jd.includes('mô tả công việc (JD)'), true);
  assertEquals(jd.includes('CHỈ ghi những gì thật sự có trong tài liệu'), true);
  assertEquals(buildExtractionPrompt('cv').includes('hồ sơ năng lực (CV)'), true);
  // Không còn xin tên công ty, và hỏi đủ 7 mảng.
  assertEquals(jd.includes('"organization"'), false);
  for (const code of ['S1', 'S2', 'S3', 'A1', 'A2', 'A3', 'A4']) {
    assertEquals(jd.includes(`- ${code}:`), true);
  }
});
