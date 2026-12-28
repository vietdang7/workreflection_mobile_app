#!/usr/bin/env node
/*
 * Sinh assets/seed/wr_situations.json và wr_stories.json từ bộ 90 tình huống
 * của khách (docs/spec-13-12-2026/content/situations.json).
 *
 * Bảng tình huống → tiểu cấu phần là bảng cứng của khách (trường `dim`).
 * Script này không tự xếp lại gì, chỉ chuyển định dạng.
 *
 * Trường cũ mà bộ mới không còn (pillar, subgroup, mood, valence, wave) lấy từ
 * asset hiện tại để bộ chọn tình huống và các phép tính cũ chạy tiếp tới khi
 * Bước 2–3 của docs/plans/2026-12-16-ke-hoach-viec-6-tinh-huong-va-luat.md
 * chuyển sang đọc `dim`. Chạy lại script trên chính đầu ra sẽ cho cùng kết quả.
 *
 * Tiếng Anh: chỉ giữ bản dịch cũ của trường nào mà câu tiếng Việt không đổi.
 * Câu đã đổi thì để null (app hiện tiếng Việt), chờ dịch lại.
 *
 * Usage: node scripts/import_situations_spec_13_12.js [--check]
 *   --check: không ghi file, chỉ báo khác biệt (exit 1 nếu asset lệch).
 */

'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..');
const SOURCE = path.join(ROOT, 'docs/spec-13-12-2026/content/situations.json');
const SITUATIONS_OUT = path.join(ROOT, 'assets/seed/wr_situations.json');
const STORIES_OUT = path.join(ROOT, 'assets/seed/wr_stories.json');

// Bộ mới dùng lại 3 mã đã nghỉ cho câu KHÁC NGHĨA. Giữ mã cũ cho câu cũ (ghi
// nhận cũ không đổi nghĩa), câu mới nhận mã mới. Chốt với Duy ngày 16/12/2026.
// Cập nhật 25/12/2026: khách thêm tình huống mới mã S2-N1 (dim S2), nên câu
// S2-09 (dim A4) đổi từ mã tạm S2-N1 sang S2-N4 để không đè nhau.
const RENAMED_CODES = Object.freeze({
  'S1-06': 'S1-N1',
  'S1-09': 'S1-N2',
  'S2-09': 'S2-N4',
});

// Ánh xạ mã tạm cũ (trước 25/12/2026) để kế thừa wave/tag khi chạy lại lần đầu.
const LEGACY_LOCAL_ALIAS = Object.freeze({
  'S2-N4': 'S2-N1',
});

const SCA_DIMS = new Set(['S1', 'S2', 'S3', 'C1', 'C2', 'C3', 'A1', 'A2', 'A3', 'A4']);
const OUTSIDE_SCA = new Set(['P', 'N']);
// Nhóm con cũ còn được ràng buộc wr_situations_subgroup_check chấp nhận.
const LEGACY_SUBGROUPS = new Set(['S1', 'S2', 'C1', 'C2', 'A1', 'A3']);
const NEEDS = new Map([
  ['Structure', 'ro_rang'],
  ['Connection', 'ket_noi'],
  ['Adaptability', 'thich_nghi'],
  ['Phát triển', 'phat_trien'],
]);

function readJson(file) {
  return JSON.parse(fs.readFileSync(file, 'utf8'));
}

function byId(rows) {
  const map = new Map();
  for (const row of rows) map.set(row.id ?? row.code ?? row.story_id, row);
  return map;
}

function keepEn(prevVi, nextVi, prevEn) {
  return prevVi != null && prevVi === nextVi ? prevEn ?? null : null;
}

function legacyAxes(item, prev) {
  const dim = item.dim;
  if (dim === 'P') {
    return {
      sca_dimension:
        prev && String(prev.sca_dimension).startsWith('P-')
          ? prev.sca_dimension
          : 'P-STEADY',
      pillar: prev?.pillar ?? item.id[0],
      subgroup: prev?.subgroup ?? null,
      // S2-10 trước đây là tình huống khó (mood outofsync); nay thuộc nhóm
      // tích cực nên theo cùng cách với C1-10.
      mood: prev && prev.valence === 'tich-cuc' ? prev.mood : 'ok',
      valence: 'tich-cuc',
    };
  }
  if (dim === 'N') {
    // Ngoài khung SCA. Cột sca_dimension trong cơ sở dữ liệu không nhận 'N',
    // nên giữ giá trị tương thích cũ; phép đếm phải đọc `dim`.
    return {
      sca_dimension: prev?.sca_dimension ?? 'A1',
      pillar: prev?.pillar ?? 'A',
      subgroup: prev?.subgroup ?? null,
      mood: prev?.mood ?? null,
      valence: prev?.valence ?? 'thach-thuc',
    };
  }
  const pillar = dim[0];
  let subgroup = null;
  if (prev && prev.pillar === pillar && prev.subgroup) subgroup = prev.subgroup;
  else if (LEGACY_SUBGROUPS.has(dim)) subgroup = dim;
  return {
    sca_dimension: dim,
    pillar,
    subgroup,
    mood: subgroup ? prev?.mood ?? null : null,
    valence: prev?.valence ?? 'thach-thuc',
  };
}

function build() {
  const source = readJson(SOURCE);
  const prevSituations = byId(readJson(SITUATIONS_OUT));
  const prevStories = byId(readJson(STORIES_OUT));
  if (source.items.length !== source.count) {
    throw new Error(`situations.json khai báo ${source.count} mục nhưng có ${source.items.length}`);
  }

  const situations = [];
  const stories = [];
  const seen = new Set();
  for (const item of source.items) {
    if (item.custom === true) {
      const prev = prevSituations.get(item.id);
      if (!prev) throw new Error('Thiếu dòng "other" trong asset cũ');
      situations.push({ ...prev, title: item.title, text: item.title });
      continue;
    }
    if (!SCA_DIMS.has(item.dim) && !OUTSIDE_SCA.has(item.dim)) {
      throw new Error(`${item.id}: dim lạ "${item.dim}"`);
    }
    const need = NEEDS.get(item.need);
    if (!need) throw new Error(`${item.id}: need lạ "${item.need}"`);
    const code = RENAMED_CODES[item.id] ?? item.id;
    if (seen.has(code)) throw new Error(`Trùng mã ${code}`);
    seen.add(code);

    // Mã đổi tên là câu mới: không kế thừa gì từ dòng cũ cùng mã gốc.
    // Riêng S2-N1 trước 25/12/2026 từng là mã tạm của S2-09 (dim A4), nên nếu
    // asset cũ có S2-N1 mang dim A4 thì bỏ qua; còn S2-N4 kế thừa tag từ mã tạm đó.
    const lookupKey =
      !prevSituations.has(code) && LEGACY_LOCAL_ALIAS[code]
        ? LEGACY_LOCAL_ALIAS[code]
        : code;
    const rawPrev = prevSituations.get(lookupKey);
    const rawPrevStory = prevStories.get(lookupKey);
    const isOldAlias =
      rawPrev != null && item.id === code && rawPrev.dim !== item.dim;
    const prev = isOldAlias ? undefined : rawPrev;
    const prevStory = isOldAlias ? undefined : rawPrevStory;
    const axes = legacyAxes(item, prev);

    situations.push({
      id: code,
      dim: item.dim,
      pillar: axes.pillar,
      subgroup: axes.subgroup,
      mood: axes.mood,
      valence: axes.valence,
      need: item.need,
      title: item.title,
      ptitle: item.ptitle,
      ...(item.boundary ? { boundary: item.boundary } : {}),
      story: item.story,
      reflection: item.reflection,
      selfReflection: item.selfReflection,
      aha: item.aha,
      practice: item.practice,
      code,
      text: item.title,
      text_en: keepEn(prev?.text, item.title, prev?.text_en),
      sca_dimension: axes.sca_dimension,
      human_need: need,
      wave: prev?.wave ?? 1,
    });

    stories.push({
      id: code,
      dim: item.dim,
      pillar: axes.pillar,
      subgroup: axes.subgroup,
      mood: axes.mood,
      valence: axes.valence,
      need: item.need,
      story: item.story,
      reflection: item.reflection,
      selfReflection: item.selfReflection,
      aha: item.aha,
      practice: item.practice,
      ptitle: item.ptitle,
      story_id: code,
      title: item.title,
      sca_dimension: axes.sca_dimension,
      human_need: need,
      situation: item.title,
      emotion_tags: prevStory?.emotion_tags ?? [],
      behavior_tags: prevStory?.behavior_tags ?? [],
      career_stages: prevStory?.career_stages ?? [],
      difficulty_level: prevStory?.difficulty_level ?? null,
      story_content: item.story,
      reflection_question: item.reflection,
      self_reflection: item.selfReflection,
      aha_message: item.aha,
      practice_action: item.practice,
      title_en: keepEn(prevStory?.title, item.title, prevStory?.title_en),
      story_content_en: keepEn(prevStory?.story_content, item.story, prevStory?.story_content_en),
      reflection_question_en: keepEn(prevStory?.reflection_question, item.reflection, prevStory?.reflection_question_en),
      self_reflection_en: keepEn(prevStory?.self_reflection, item.selfReflection, prevStory?.self_reflection_en),
      aha_message_en: keepEn(prevStory?.aha_message, item.aha, prevStory?.aha_message_en),
      practice_action_en: keepEn(prevStory?.practice_action, item.practice, prevStory?.practice_action_en),
    });
  }
  return { situations, stories };
}

function main() {
  const { situations, stories } = build();
  const situationsText = `${JSON.stringify(situations, null, 2)}\n`;
  const storiesText = `${JSON.stringify(stories, null, 2)}\n`;
  if (process.argv.includes('--check')) {
    const same =
      fs.readFileSync(SITUATIONS_OUT, 'utf8') === situationsText &&
      fs.readFileSync(STORIES_OUT, 'utf8') === storiesText;
    process.stdout.write(same ? '[OK] asset khớp nguồn\n' : '[FAIL] asset lệch nguồn\n');
    if (!same) process.exitCode = 1;
    return;
  }
  fs.writeFileSync(SITUATIONS_OUT, situationsText);
  fs.writeFileSync(STORIES_OUT, storiesText);
  const real = situations.filter((s) => s.custom !== true);
  process.stdout.write(`[OK] ${real.length} tình huống, ${stories.length} câu chuyện\n`);
}

if (require.main === module) main();

module.exports = { RENAMED_CODES, build };
