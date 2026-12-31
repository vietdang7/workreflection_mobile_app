// Chọn tình huống để gợi ý + xoay vòng chống lặp lại.
//
// Theo `docs/spec-13-12-2026/rules/mood-situations.json` (chốt 25/12/2026) và
// `mockup-v588.html` (`deepPool`, `layLuanPhien`):
//   - Có cảm xúc check-in hôm nay: 4 ô đầu luân phiên giữa các nhóm ưu tiên của
//     cảm xúc đó, ô thứ 5 là tình huống người dùng hay chọn nhất trong cửa sổ
//     30 ngày (`kWrRepeatWindowDays`, bỏ nhãn đã bị từ chối). Chưa có thì cả 5 ô
//     lấy từ nhóm ưu tiên của cảm xúc đó.
//   - Riêng `on_ap` và `hao_hung`: CHỈ nhóm `P`, tuyệt đối không trộn tiểu cấu
//     phần vấn đề hay `N`.
//   - Không có cảm xúc hôm nay: 3 ô gần các nhóm người dùng ghi gần đây (luân
//     phiên, tránh trùng đã kể) + 2 ô từ các nhóm khác; người mới thì ngẫu
//     nhiên 5 ô.
//   - "Xem tình huống khác" chạy lại đúng quy tắc này, giữ ưu tiên cảm xúc.
//
// Pure Dart, không phụ thuộc Flutter → test được trực tiếp.

import 'dart:math';

import '../models/checkin.dart';
import '../models/wr_content.dart';
import '../models/wr_episode.dart';
import 'wr_career_memory_rules.dart' show isRejectedLabelEpisode;
import 'wr_thresholds.dart';

/// Số tình huống hiện mỗi lần ở bước 1 (`DEEP_POOL_N`).
const int kSituationChoiceCount = 5;

/// Số ô lấy từ nhóm ưu tiên của cảm xúc khi có thêm 1 ô quen (`DEEP_MOOD_N`).
const int kMoodPrioritySlotCount = 4;

/// Số ô lấy từ nhóm gần đây của người dùng khi chưa check-in cảm xúc hôm nay.
const int kNoMoodRecentDimSlotCount = 3;

/// Sức chứa lịch sử chống lặp (§4.1).
const int kRecentSituationCapacity = 30;

/// Số câu lấy từ bể Lựa chọn khi tình huống CÓ Practice riêng (§VI).
const int kChoicePoolSampleWithPractice = 3;

/// Số câu lấy từ bể Lựa chọn khi KHÔNG có Practice riêng, tức "Điều khác" (§VI).
const int kChoicePoolSampleWithoutPractice = 4;

/// Toàn bộ 12 nhóm trong bộ tình huống (`S1..A4`, `P`, `N`).
const List<String> kAllSpecGroupCodes = [
  'S1',
  'S2',
  'S3',
  'C1',
  'C2',
  'C3',
  'A1',
  'A2',
  'A3',
  'A4',
  'P',
  'N',
];

/// Ánh xạ cảm xúc check-in → danh sách nhóm ưu tiên theo thứ tự, nguyên văn
/// `docs/spec-13-12-2026/rules/mood-situations.json` (chốt 25/12/2026).
const Map<String, List<String>> kMoodPriorityDims = {
  'cang_thang': ['C2', 'C3', 'C1', 'S1'],
  'can_pin': ['A2', 'A4', 'A3', 'S2'],
  'chenh_venh': ['S1', 'A1', 'S3', 'N'],
  'lech_nhip': ['A2', 'S2', 'S3', 'C1'],
  'on_ap': ['P'],
  'hao_hung': ['P'],
};

/// Hai cảm xúc không tiêu cực: CHỈ được gợi ý nhóm `P`, tuyệt đối không trộn
/// tiểu cấu phần vấn đề hay `N`.
const Set<String> kPositiveOnlyMoodCodes = {'on_ap', 'hao_hung'};

/// Chuẩn hoá mã cảm xúc từ đặc tả (`cang_thang`…), `Mood.dbValue` (`stressed`…)
/// hoặc mã bảng màu (`stress`, `ok`) về khoá của [kMoodPriorityDims].
String? normalizeMoodCode(String? moodCode) {
  final raw = moodCode?.trim().toLowerCase();
  if (raw == null || raw.isEmpty) return null;
  return switch (raw) {
    'cang_thang' || 'stressed' || 'stress' => 'cang_thang',
    'can_pin' || 'tired' => 'can_pin',
    'chenh_venh' || 'foggy' => 'chenh_venh',
    'lech_nhip' || 'outofsync' => 'lech_nhip',
    'on_ap' || 'okay' || 'ok' => 'on_ap',
    'hao_hung' || 'happy' => 'hao_hung',
    _ => null,
  };
}

/// Mã cảm xúc đặc tả tương ứng với [Mood].
String? specMoodCodeFor(Mood? mood) => normalizeMoodCode(mood?.dbValue);

// ---------------------------------------------------------------------------
// §IV.1 — Chọn tình huống
// ---------------------------------------------------------------------------

/// Tình huống được người dùng chọn nhiều lần nhất trong cửa sổ
/// [kWrRepeatWindowDays] ngày (bỏ qua các nhãn bị từ chối).
///
/// [allowedDims] khác null thì chỉ xét tình huống có `groupCode` nằm trong tập
/// đó (dùng cho `on_ap` / `hao_hung` để đảm bảo tuyệt đối chỉ nhóm `P`).
WrSituation? mostChosenRecentSituation({
  required List<WrSituation> all,
  required List<ReflectionEpisode> recentEpisodes,
  Set<String> rejectedSituationCodes = const {},
  Set<String> rejectedIds = const {},
  Set<String>? allowedDims,
  DateTime? now,
  int windowDays = kWrRepeatWindowDays,
}) {
  if (all.isEmpty || recentEpisodes.isEmpty) return null;
  final byCode = <String, WrSituation>{
    for (final s in all)
      if (_isPickerEligible(s) &&
          !rejectedSituationCodes.contains(s.code) &&
          (allowedDims == null ||
              (s.groupCode != null && allowedDims.contains(s.groupCode))))
        s.code: s,
  };
  if (byCode.isEmpty) return null;

  final refNow = now ?? DateTime.now();
  final cutoff = DateTime(
    refNow.year,
    refNow.month,
    refNow.day,
  ).subtract(Duration(days: windowDays - 1));

  final counts = <String, int>{};
  final latestAt = <String, DateTime>{};
  for (final ep in recentEpisodes) {
    if (ep.state != ExperienceState.integrated) continue;
    if (isRejectedLabelEpisode(ep, rejectedIds: rejectedIds)) continue;
    final code = ep.situationCode;
    if (code == null || !byCode.containsKey(code)) continue;
    final at = _episodeAt(ep);
    if (at == null || at.isBefore(cutoff)) continue;
    counts[code] = (counts[code] ?? 0) + 1;
    final prev = latestAt[code];
    if (prev == null || at.isAfter(prev)) latestAt[code] = at;
  }
  if (counts.isEmpty) return null;

  final ranked = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      if (byCount != 0) return byCount;
      final atA = latestAt[a];
      final atB = latestAt[b];
      if (atA == null && atB == null) return 0;
      if (atA == null) return 1;
      if (atB == null) return -1;
      return atB.compareTo(atA);
    });
  return byCode[ranked.first];
}

/// Năm tình huống cho bước 1 Chiêm nghiệm sâu (`rules/mood-situations.json`).
///
/// Tham số cũ (`all`, `recentIds`, `count`, `random`) giữ nguyên tương thích
/// ngược; truyền thêm [moodCode] và [recentEpisodes] để chạy đầy đủ quy tắc
/// ưu tiên theo cảm xúc hôm nay và lịch sử 30 ngày.
///
/// Mục "Điều khác, để tôi tự mô tả" do tầng UI tự thêm vào cuối.
List<WrSituation> pickSituationChoices({
  required List<WrSituation> all,
  List<String> recentIds = const [],
  int count = kSituationChoiceCount,
  Random? random,
  String? moodCode,
  List<ReflectionEpisode>? recentEpisodes,
  Set<String> rejectedSituationCodes = const {},
  Set<String> rejectedIds = const {},
  DateTime? now,
}) {
  final real = <WrSituation>[];
  final codes = <String>{};
  for (final s in all) {
    // Bỏ trùng mã phòng khi người gọi truyền hàng lặp.
    if (_isPickerEligible(s) && codes.add(s.code)) real.add(s);
  }
  final wanted = count < 0 ? 0 : count;
  if (real.isEmpty || wanted == 0) return const [];

  final rng = random ?? Random();
  final seen = recentIds.toSet();
  final normMood = normalizeMoodCode(moodCode);
  final priorityDims = normMood == null ? null : kMoodPriorityDims[normMood];

  if (priorityDims != null) {
    final positiveOnly = kPositiveOnlyMoodCodes.contains(normMood);
    final allowedForFav = positiveOnly ? const {'P'} : null;
    final fav = (recentEpisodes != null && recentEpisodes.isNotEmpty)
        ? mostChosenRecentSituation(
            all: real,
            recentEpisodes: recentEpisodes,
            rejectedSituationCodes: rejectedSituationCodes,
            rejectedIds: rejectedIds,
            allowedDims: allowedForFav,
            now: now,
          )
        : null;

    final out = <WrSituation>[];
    final moodTarget = fav != null
        ? (wanted <= kMoodPrioritySlotCount
              ? (wanted - 1).clamp(0, wanted)
              : kMoodPrioritySlotCount)
        : wanted;
    final excludeCodes = <String>{if (fav != null) fav.code};

    // Ưu tiên tình huống chưa nằm trong recentIds trước khi lặp lại.
    out.addAll(
      _roundRobinPick(
        pool: real,
        dims: priorityDims,
        needed: moodTarget,
        excludedCodes: {...excludeCodes, ...seen},
        random: rng,
      ),
    );
    if (out.length < moodTarget) {
      out.addAll(
        _roundRobinPick(
          pool: real,
          dims: priorityDims,
          needed: moodTarget - out.length,
          excludedCodes: {...excludeCodes, for (final s in out) s.code},
          random: rng,
        ),
      );
    }

    if (fav != null &&
        out.length < wanted &&
        out.every((s) => s.code != fav.code)) {
      out.add(fav);
    }

    // `on_ap` và `hao_hung`: TUYỆT ĐỐI chỉ lấy nhóm P, không trộn tiểu cấu phần
    // vấn đề hay N ngay cả khi thiếu tình huống P.
    if (positiveOnly) return out.take(wanted).toList();

    if (out.length < wanted) {
      final used = {for (final s in out) s.code};
      final restUnseen = real
          .where((s) => !used.contains(s.code) && !seen.contains(s.code))
          .toList();
      final restPool = restUnseen.length >= (wanted - out.length)
          ? restUnseen
          : real.where((s) => !used.contains(s.code)).toList();
      out.addAll(_shuffle(restPool, rng).take(wanted - out.length));
    }
    return out.take(wanted).toList();
  }

  // Không có cảm xúc hôm nay: nếu có lịch sử 30 ngày thì 3 gần + 2 mở rộng.
  if (recentEpisodes != null && recentEpisodes.isNotEmpty) {
    final refNow = now ?? DateTime.now();
    final cutoff = DateTime(
      refNow.year,
      refNow.month,
      refNow.day,
    ).subtract(const Duration(days: kWrRepeatWindowDays - 1));
    final byCode = {for (final s in real) s.code: s};
    final dimCounts = <String, int>{};
    final toldCodes = <String>{...seen};
    for (final ep in recentEpisodes) {
      if (ep.state != ExperienceState.integrated) continue;
      if (isRejectedLabelEpisode(ep, rejectedIds: rejectedIds)) continue;
      final code = ep.situationCode;
      if (code == null || rejectedSituationCodes.contains(code)) continue;
      final sit = byCode[code];
      if (sit == null) continue;
      final at = _episodeAt(ep);
      if (at == null || at.isBefore(cutoff)) continue;
      toldCodes.add(code);
      final dim = sit.groupCode;
      if (dim != null) dimCounts[dim] = (dimCounts[dim] ?? 0) + 1;
    }

    if (dimCounts.isNotEmpty) {
      final rankedDims = dimCounts.keys.toList()
        ..sort((a, b) => dimCounts[b]!.compareTo(dimCounts[a]!));
      final otherDims = kAllSpecGroupCodes
          .where((d) => !rankedDims.contains(d))
          .toList();

      final out = <WrSituation>[];
      final closeTarget = wanted < kNoMoodRecentDimSlotCount
          ? wanted
          : kNoMoodRecentDimSlotCount;
      // 3 ô gần các nhóm vừa ghi, bỏ qua tình huống đã kể.
      out.addAll(
        _roundRobinPick(
          pool: real,
          dims: rankedDims,
          needed: closeTarget,
          excludedCodes: toldCodes,
          random: rng,
        ),
      );
      if (out.length < closeTarget) {
        out.addAll(
          _roundRobinPick(
            pool: real,
            dims: rankedDims,
            needed: closeTarget - out.length,
            excludedCodes: {for (final s in out) s.code},
            random: rng,
          ),
        );
      }

      // 2 ô mở rộng từ các nhóm khác.
      if (out.length < wanted) {
        out.addAll(
          _roundRobinPick(
            pool: real,
            dims: otherDims,
            needed: wanted - out.length,
            excludedCodes: {...toldCodes, for (final s in out) s.code},
            random: rng,
          ),
        );
      }
      if (out.length < wanted) {
        out.addAll(
          _roundRobinPick(
            pool: real,
            dims: otherDims,
            needed: wanted - out.length,
            excludedCodes: {for (final s in out) s.code},
            random: rng,
          ),
        );
      }

      if (out.length < wanted) {
        final used = {for (final s in out) s.code};
        out.addAll(
          _shuffle(
            real.where((s) => !used.contains(s.code)).toList(),
            rng,
          ).take(wanted - out.length),
        );
      }
      return out.take(wanted).toList();
    }
  }

  // Người mới hoặc chưa truyền lịch sử: bỏ recentIds khi đủ bể, xáo lấy 5.
  final unseen = real.where((s) => !seen.contains(s.code)).toList();
  final pool = unseen.length >= wanted ? unseen : real;
  return _shuffle(pool, rng).take(wanted).toList();
}

DateTime? _episodeAt(ReflectionEpisode e) =>
    e.closedAt ?? e.updatedAt ?? e.openedAt;

List<WrSituation> _roundRobinPick({
  required List<WrSituation> pool,
  required List<String> dims,
  required int needed,
  required Set<String> excludedCodes,
  required Random random,
}) {
  if (needed <= 0 || dims.isEmpty) return const [];
  final buckets = <String, List<WrSituation>>{
    for (final d in dims)
      d: _shuffle(
        pool
            .where((s) => s.groupCode == d && !excludedCodes.contains(s.code))
            .toList(),
        random,
      ),
  };
  final maxLen = buckets.values.fold<int>(
    0,
    (m, list) => list.length > m ? list.length : m,
  );
  final out = <WrSituation>[];
  final picked = <String>{};
  for (var round = 0; round < maxLen && out.length < needed; round++) {
    for (final d in dims) {
      if (out.length >= needed) break;
      final list = buckets[d]!;
      if (round < list.length && picked.add(list[round].code)) {
        out.add(list[round]);
      }
    }
  }
  return out;
}

bool _isPickerEligible(WrSituation situation) {
  return !situation.isCustom &&
      !situation.isRetired &&
      situation.hasV2Classification;
}

/// Tình huống gần đây nhất đã được chọn mà vẫn còn trong [pool].
///
/// [recentIds] có mới nhất đứng đầu (§4.1), nên duyệt xuôi là ra ngay cái gần
/// nhất. Trả về null khi chưa chọn lần nào, hoặc khi mọi mã đã chọn đều nằm
/// ngoài bể hiện tại.
///
/// Tầng UI gọi lại hàm này trên chính danh sách đang hiện để biết chip nào là ô
/// neo mà gắn nhãn "Lần trước". An toàn: mọi mã khác trong danh sách nếu có mặt
/// trong [recentIds] đều CŨ HƠN ô neo, nên phép duyệt vẫn trả về đúng nó.
WrSituation? anchorSituation(List<WrSituation> pool, List<String> recentIds) {
  for (final code in recentIds) {
    for (final s in pool) {
      if (s.code == code) return s;
    }
  }
  return null;
}

/// Ghi nhận [code] vừa được chọn vào lịch sử chống lặp.
///
/// Mới nhất đứng đầu, tối đa [capacity] mục (§4.1). Chọn lại một tình huống đã
/// có trong danh sách thì nó được đẩy lên đầu chứ không nhân đôi — nếu không,
/// một mã chọn nhiều lần sẽ chiếm hết 30 chỗ và vô hiệu hoá cơ chế xoay vòng.
List<String> rememberSituation(
  String code,
  List<String> recentIds, {
  int capacity = kRecentSituationCapacity,
}) {
  return [code, ...recentIds.where((c) => c != code)].take(capacity).toList();
}

// ---------------------------------------------------------------------------
// §VI — Bể Lựa chọn
// ---------------------------------------------------------------------------

/// Các lựa chọn hiện ở bước Lựa chọn.
///
/// [practice] là gợi ý hành động riêng của tình huống. Có thì nó LUÔN đứng đầu
/// và được gắn nhãn "Gợi ý" ở tầng UI, cộng 3 câu ngẫu nhiên từ [pool]. Không có
/// (nhánh "Điều khác") thì lấy 4 câu ngẫu nhiên.
///
/// Vị trí đầu tiên cố định là có chủ ý: Practice bám đúng tình huống người dùng
/// vừa kể, còn 8 câu trong bể là câu chung cho mọi tình huống. Trộn lẫn thì gợi
/// ý sát nhất bị chìm.
List<String> pickChoiceOptions({
  String? practice,
  required List<String> pool,
  Random? random,
}) {
  final suggestion = practice?.trim();
  final hasPractice = suggestion != null && suggestion.isNotEmpty;

  // Không để câu chung trùng lặp gợi ý riêng của tình huống.
  final candidates = hasPractice
      ? pool.where((c) => c.trim() != suggestion).toList()
      : pool;

  final sample = _shuffle(candidates, random)
      .take(
        hasPractice
            ? kChoicePoolSampleWithPractice
            : kChoicePoolSampleWithoutPractice,
      )
      .toList();

  return hasPractice ? [suggestion, ...sample] : sample;
}

// ---------------------------------------------------------------------------
// Nối Situation (chip) với Story (nội dung 5 trường)
// ---------------------------------------------------------------------------

/// Story chứa story/reflection/selfReflection/aha/practice cho [situation].
///
/// v2.0 §2.2 mô tả Situation là MỘT thực thể có đủ chín trường. Trong app, dữ
/// liệu đó nằm ở hai bảng ra đời tách nhau — nhưng catalog v2 giữ cùng một mã
/// cho nội dung trong cả hai bảng:
///
///   wr_situations : 72 mục thư viện và một lựa chọn `other` phía client
///   wr_stories    : đúng 72 mã của các mục thư viện
///
/// Chỉ phép ghép mã tuyệt đối mới được trả về. Mã lịch sử cũ, mã không biết,
/// hoặc mã không còn Story tương ứng đều trả về null; không suy diễn theo
/// `scaDimension`, không băm mã, và không mượn Story của tình huống khác.
///
/// Trả về null khi không có Story chính xác — khi đó tầng UI phải tự lo, tuyệt
/// đối không bịa một câu Aha.
WrStory? resolveStoryFor(WrSituation situation, List<WrStory> stories) {
  if (situation.isCustom) return null;
  if (stories.isEmpty) return null;

  for (final s in stories) {
    if (s.storyId == situation.code) return s;
  }

  return null;
}

// ---------------------------------------------------------------------------

/// Trộn một bản sao, không đụng vào danh sách gốc.
List<T> _shuffle<T>(List<T> items, Random? random) {
  final copy = [...items];
  copy.shuffle(random ?? Random());
  return copy;
}
