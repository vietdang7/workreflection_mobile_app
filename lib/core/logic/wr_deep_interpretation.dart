// Thư viện nội dung "Diễn giải sâu & xu hướng" — Premium.
//
// Nguồn: `WorkReflection_DienGiaiSau_NoiDung.docx` (khách gửi 10/09/2026).
//
// ---------------------------------------------------------------------------
// Kiến trúc ba lớp, và vì sao thứ tự không được đảo
// ---------------------------------------------------------------------------
//
//   Lớp 1 · Tính dữ kiện    Đếm, so sánh, xác định nhánh nào được kích hoạt.
//                           Đầu ra là một tập dữ kiện đã chốt.        → code
//   Lớp 2 · Ghép câu        Chọn câu mẫu đúng nhánh, chèn dữ kiện.
//                           Đầu ra đã là câu hoàn chỉnh, đọc được ngay. → code
//   Lớp 3 · Diễn đạt lại    Nhận câu đã hoàn chỉnh, viết cho mượt hơn.  → AI
//
// Nguyên tắc nền: **sự thật do hệ thống tính, câu chữ do người viết trước, AI
// chỉ được phép diễn đạt lại.** AI không bao giờ được tự suy ra con số hay tự
// kết luận. §1: "Nếu để AI nhận dữ liệu thô rồi tự phân tích, mọi con số trong
// sản phẩm sẽ mất tính bảo đảm, và một sai lệch nhỏ về số liệu trong sản phẩm
// nói về chính cuộc sống người dùng sẽ làm mất niềm tin rất nhanh."
//
// File này là TRỌN VẸN lớp 1 và lớp 2. Bỏ hẳn lớp 3 thì sản phẩm vẫn chạy đầy
// đủ và đúng — đó là lý do lớp 3 nằm ở một hạng mục riêng.
//
// ---------------------------------------------------------------------------
// Ba tầng nội dung, ba điều kiện mở khác nhau
// ---------------------------------------------------------------------------
//
//   Tầng 1 · Khoảng lệch          1 Self-Check + 15 Reflection
//   Tầng 2 · Xu hướng Reflection  2 cửa sổ liền kề, mỗi cửa sổ ≥ 10 lần
//   Tầng 3 · Xu hướng Self-Check  2 lần Self-Check cách nhau ≥ 6 tuần
//
// Điều kiện tầng 1 đúng BẰNG điều kiện người dùng đã thoả khi nhìn thấy nút mở
// khoá, nên không ai trả tiền xong lại gặp màn hình trống.
//
// Pure Dart, không phụ thuộc Flutter → test được trực tiếp.

import '../l10n/wr_tr.dart';
import 'wr_thresholds.dart';
import '../models/wr_content.dart';
import '../models/wr_episode.dart';
import '../models/wr_intelligence.dart';
import 'wr_career_health.dart';
import 'wr_sca_deep_dive.dart';
import 'wr_self_check_questions.dart';

// ---------------------------------------------------------------------------
// Ngưỡng
// ---------------------------------------------------------------------------

/// Số lần Reflection tối thiểu để mở tầng 1. Đúng ngưỡng của Career Snapshot.
const int kDeepTier1MinReflections = kCareerHealthThreshold;

/// Mỗi cửa sổ của tầng 2 phải có ít nhất bấy nhiêu lần Reflection (§4).
const int kDeepTrendMinPerWindow = 10;

/// Chênh lệch tỉ trọng dưới mức này thì coi như không đổi.
///
/// 8 điểm phần trăm. Dưới mức đó, với cửa sổ 10–30 lượt, một hai lượt lệch đã
/// đủ làm tỉ trọng nhúc nhích — gọi đó là "đang tăng lên" là đọc ra xu hướng từ
/// nhiễu.
const double kDeepTrendEpsilon = 0.08;

/// Hai lần Self-Check phải cách nhau ít nhất bấy nhiêu ngày mới sinh câu xu
/// hướng (§5, "6 tuần").
///
/// §5 nói rõ đây là ràng buộc BẮT BUỘC: "Hai lần Self-Check cách nhau vài ngày
/// chỉ phản ánh dao động tâm trạng, không phải thay đổi điều kiện làm việc."
/// Làm lại quá sớm thì kết quả mới vẫn hiện bình thường, chỉ là không có câu
/// xu hướng.
const int kDeepSelfCheckMinGapDays = 42;

// --- Ngưỡng của thang ưu tiên năm bậc (v2 §4, bảng 2) ----------------------
//
// CẢNH BÁO VỀ HIỆU CHỈNH. Đặc tả v2 tính trên một thư viện 46 tình huống (36
// thách thức + 10 tích cực), vì nó đọc mảng `SITUATIONS` của bản mockup HTML.
// App thì có 110 tình huống đang hoạt động: 100 mục Career Situation Library
// cộng 10 mục P. Với 110 lựa chọn, cùng một người sẽ trải mỏng hơn nhiều, nên
// R1 hiếm khi chạm tới — trên tài khoản khách báo lỗi ngày 11/09/2026, tình
// huống lặp nhiều nhất chỉ 3 lần và hạng nhì cũng 3.
//
// Vẫn giữ đúng ngưỡng của đặc tả thay vì tự nới. Nới xuống là tuyên bố "một
// điều đang lặp lại với bạn" từ hai lần trùng ngẫu nhiên, mà R5 vốn đã lo đúng
// trường hợp đó bằng một giọng nhẹ hơn nhiều.

/// R1: tình huống nhiều nhất phải đạt bấy nhiêu lần.
const int kDeepR1MinCount = 3;

/// R1: và phải hơn tình huống đứng thứ hai bấy nhiêu lần.
const int kDeepR1MinLead = 2;

/// R2: một cụm gồm nhiều nhất bấy nhiêu tình huống.
const int kDeepR2MaxMembers = 3;

/// R2: tổng số lần của cụm phải đạt bấy nhiêu.
const int kDeepR2MinTotal = 5;

/// R4: từ tỉ lệ này trở lên là "tích cực cao".
const double kDeepR4HighShare = 0.60;

/// R4: từ tỉ lệ này trở xuống là "tích cực thấp".
const double kDeepR4LowShare = 0.20;

/// Số lần tối thiểu để được phép nói một tình huống "quay lại" / "lặp lại".
///
/// HAI. Một lần không phải là lặp, và câu "quay lại với bạn nhiều nhất, 1 lần"
/// là câu tự mâu thuẫn. Ca này KHÔNG hiếm: bể chọn tình huống cố tình tránh
/// nhắc lại mã đã chọn trong 10 lượt gần nhất (`pickSituationChoices`), nên một
/// người dùng đều đặn rất dễ đủ 15 lượt mở Diễn giải sâu mà chưa mã nào sang
/// lần thứ hai. Khi đó R3 và R5 vẫn phải gọi tên một tình huống cụ thể — §8 cấm
/// im lặng — nhưng phải gọi đúng tên sự việc: chưa có gì lặp lại.
const int kDeepRepeatMinCount = kWrNeedMin;

// ---------------------------------------------------------------------------
// LỚP 1 — dữ kiện
// ---------------------------------------------------------------------------

/// Một trụ đang tăng lên, lùi lại, hay giữ nguyên giữa hai cửa sổ.
enum DeepTrend { rising, falling, steady }

/// Một tình huống trong cửa sổ, kèm số lần và mọi thứ cần để gọi tên nó.
///
/// `DienGiaiSau v2` §3 gọi đây là thay đổi cốt lõi của cả bản đặc tả: "tình
/// huống là đơn vị chính, trụ là đơn vị phụ". Lý do ở §1.2 — với chỉ ba trụ và
/// người dùng tích luỹ đủ nhiều, phân bố tự nhiên tiến về cân bằng, nên "càng
/// dùng lâu càng khó có trụ nào nổi trội". Tính năng được thiết kế để toả sáng
/// khi có một trụ chiếm ưu thế, mà cấu trúc dữ liệu lại đẩy mọi người về phía
/// cân bằng.
class DeepSituation {
  const DeepSituation({
    required this.code,
    required this.label,
    required this.pillar,
    this.subgroup,
    required this.valence,
    required this.count,
  });

  final String code;

  /// Chữ đem hiện, đã chọn theo ngôn ngữ đang bật.
  final String label;

  /// Null khi thư viện chưa gán trụ cho mã này.
  final SelfCheckPillar? pillar;

  /// Nhóm của tình huống theo bảng 13/12/2026 ([WrSituation.groupCode]):
  /// `S1`…`A4` hoặc `P`. Là khoá gom cụm R2. Tên trường giữ như cũ.
  final String? subgroup;

  final WrValence valence;
  final int count;
}

/// Xếp hạng tình huống trong cửa sổ, nhiều nhất đứng đầu.
///
/// PHÁ HOÀ, và vì sao lại theo thứ tự này. Trên dữ liệu thật ngày 11/09/2026 có
/// ngay một ca hoà: một tình huống thách thức và một tình huống tích cực cùng 3
/// lần. Ai đứng trước quyết định câu R5 gọi tên điều gì, nên luật phải cố định
/// chứ không được để tuỳ thứ tự Map trả về.
///
///   1. Nhiều lần hơn đứng trước.
///   2. Hoà thì THÁCH THỨC đứng trước. Người mở màn Diễn giải sâu đang đi tìm
///      điều gì đang vướng; hoà nhau mà đẩy điều vui lên trước là trả lời lệch
///      câu hỏi họ mang tới.
///   3. Vẫn hoà thì theo mã, để hai lần mở app không ra hai kết quả.
List<DeepSituation> rankDeepSituations(
  List<ReflectionEpisode> window,
  List<WrSituation> situations,
) {
  final byCode = {for (final s in situations) s.code: s};
  final counts = <String, int>{};
  for (final e in window) {
    final code = e.situationCode;
    if (code == null || code.isEmpty) continue;
    final situation = byCode[code];
    if (situation == null ||
        !situation.hasV2Classification ||
        situation.isRetired ||
        pillarOfSituation(situation) == null) {
      continue;
    }
    counts[code] = (counts[code] ?? 0) + 1;
  }

  final out = [
    for (final entry in counts.entries)
      if (byCode[entry.key] case final WrSituation s)
        DeepSituation(
          code: s.code,
          label: s.text,
          pillar: pillarOfSituation(s),
          subgroup: s.groupCode,
          valence: s.valence,
          count: entry.value,
        ),
  ];

  out.sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    if (byCount != 0) return byCount;
    final byValence = (a.valence.isPositive ? 1 : 0).compareTo(
      b.valence.isPositive ? 1 : 0,
    );
    if (byValence != 0) return byValence;
    return a.code.compareTo(b.code);
  });
  return out;
}

/// Khoảng lệch giữa tự đánh giá và tần suất đang đi về đâu.
enum DeepGapStatus { narrowing, unchanged, widening }

/// Toàn bộ dữ kiện đã chốt của một lần dựng nội dung.
///
/// Mọi câu ở lớp 2 chỉ được đọc từ đây. Không hàm nào ở lớp 2 được nhận
/// `episodes` hay `history` thô — nhận thô là mở đường cho hai chỗ đếm theo hai
/// luật rồi nói hai con số khác nhau về cùng một người.
class DeepFacts {
  const DeepFacts({
    required this.pillarStatus,
    required this.pillarCount,
    required this.totalReflection,
    required this.situations,
    required this.challengeTotal,
    required this.positiveTotal,
    required this.classifiedTotal,
    required this.dominant,
    required this.selfCheckDate,
    required this.previousSelfCheckDate,
    required this.pillarTrend,
    required this.reflectionTrend,
    required this.situationTrend,
    required this.gapStatus,
    required this.hasScoredSelfCheck,
    required this.hasTwoWindows,
    required this.variantSeed,
  });

  /// Mức tự đánh giá từng trụ ở lần Self-Check gần nhất. Rỗng khi chưa làm.
  final Map<SelfCheckPillar, ScaPillarStatus> pillarStatus;

  /// Số lần mỗi trụ THÁCH THỨC xuất hiện trong cửa sổ hiện tại.
  ///
  /// Chỉ valence thách thức (§2.2): trộn cả tình huống tích cực vào rồi kết
  /// luận "nhóm này đang là chỗ vướng" là nói ngược lại điều dữ liệu nói.
  final Map<SelfCheckPillar, int> pillarCount;

  /// Tổng số lượt Reflection trong cửa sổ, kể cả lượt tự viết không có mã.
  ///
  /// Chỉ dùng cho ngưỡng mở tầng 1 và tầng 2 — đó là câu hỏi về công sức người
  /// dùng bỏ ra. KHÔNG dùng làm mẫu số của câu nào; xem [classifiedTotal].
  final int totalReflection;

  /// Tình huống trong cửa sổ, nhiều lần nhất đứng đầu (§3).
  final List<DeepSituation> situations;

  /// Mẫu số của mọi phép tính trụ nổi trội và khoảng lệch.
  final int challengeTotal;

  /// Số lượt ghi nhận điều đang diễn ra tốt. Nuôi bậc R4.
  final int positiveTotal;

  /// Mẫu số của mọi câu "{count} trong {total} lần".
  ///
  /// Số lượt GẮN ĐƯỢC vào một trụ, không phải tổng số lần nhìn lại — §1.1 gọi
  /// việc lẫn hai con số này là nguyên nhân "làm mọi con số trông nhỏ hơn thực
  /// tế gấp đôi".
  final int classifiedTotal;

  /// Tỉ lệ lượt tích cực trên tổng số lượt phân loại được, trong khoảng 0–1.
  double get positiveShare =>
      classifiedTotal == 0 ? 0 : positiveTotal / classifiedTotal;

  /// Tình huống quay lại nhiều nhất, hoặc null khi cửa sổ chưa có mã nào.
  DeepSituation? get topSituation =>
      situations.isEmpty ? null : situations.first;

  /// Tình huống thuộc một trụ, nhiều lần nhất đứng đầu.
  ///
  /// Nuôi khối "Xem chi tiết theo nhóm" — §7 yêu cầu khối ấy phải mang thông
  /// tin MỚI so với Career Snapshot, và danh sách tình huống cụ thể là thứ
  /// Career Snapshot không có.
  List<DeepSituation> situationsOf(SelfCheckPillar pillar) => [
    for (final s in situations)
      if (s.pillar == pillar) s,
  ];

  /// Concrete rows in one v2 subgroup, for the optional collapsed detail.
  List<DeepSituation> situationsInSubgroup(String subgroup) => [
    for (final s in situations)
      if (s.subgroup == subgroup) s,
  ];

  /// Trụ nổi trội, hoặc null khi phân bố tương đối đều.
  final SelfCheckPillar? dominant;

  final DateTime? selfCheckDate;
  final DateTime? previousSelfCheckDate;

  /// So điểm Self-Check gần nhất với lần trước đó. Rỗng khi chưa đủ hai lần.
  final Map<SelfCheckPillar, DeepTrend> pillarTrend;

  /// So tỉ trọng từng trụ ở cửa sổ hiện tại với cửa sổ liền trước.
  final Map<SelfCheckPillar, DeepTrend> reflectionTrend;

  /// Tình huống đổi nhiều nhất giữa hai cửa sổ, dày lên đứng trước (§6).
  final List<DeepSituationShift> situationTrend;

  /// Null khi chưa đủ hai lần Self-Check để so khoảng lệch.
  final DeepGapStatus? gapStatus;

  final bool hasScoredSelfCheck;

  /// Hai cửa sổ liền kề đều đủ [kDeepTrendMinPerWindow] lượt.
  final bool hasTwoWindows;

  /// Chỉ số xoay vòng biến thể câu.
  final int variantSeed;

  /// Đủ dữ liệu để dựng khối chính chưa (v2 §4).
  ///
  /// CHỈ CẦN SỐ LẦN NHÌN LẠI, không cần Self-Check. Bốn trong năm bậc của thang
  /// ưu tiên đọc từ tình huống chứ không đọc từ điểm tự đánh giá, và §4 nói
  /// thẳng: "Miễn là người dùng có từ 15 lần nhìn lại, luôn tồn tại một tình
  /// huống xuất hiện nhiều nhất, kể cả khi chỉ 2 lần."
  ///
  /// Bản v1 buộc phải có Self-Check vì cả tầng 1 của nó là phép đối chiếu tự
  /// đánh giá với tần suất — không có vế đầu thì không có gì để so. Nay vế đầu
  /// chỉ còn cần cho một bậc duy nhất, xem [tier1Unlocked].
  bool get leadUnlocked => totalReflection >= kDeepTier1MinReflections;

  /// Bậc R3 mở được chưa — cần cả hai nguồn (§3 của bản v1).
  bool get tier1Unlocked => hasScoredSelfCheck && leadUnlocked;

  /// Tầng 2 mở được chưa (§4).
  bool get tier2Unlocked => hasTwoWindows;

  /// Tầng 3 mở được chưa (§5).
  bool get tier3Unlocked {
    final a = selfCheckDate;
    final b = previousSelfCheckDate;
    if (a == null || b == null) return false;
    return a.difference(b).inDays.abs() >= kDeepSelfCheckMinGapDays;
  }

  /// Trụ tự đánh giá thấp nhất. Null khi chưa tự đánh giá.
  ///
  /// "Thấp nhất" theo MỨC, không theo điểm thô: nhánh D nói về "phần bạn thấy
  /// khó nhất", và người đọc hiểu điều đó theo nhãn họ nhìn thấy chứ không theo
  /// số thập phân họ chưa từng thấy.
  SelfCheckPillar? get weakestPillar {
    SelfCheckPillar? worst;
    for (final e in pillarStatus.entries) {
      if (worst == null || e.value.index > pillarStatus[worst]!.index) {
        worst = e.key;
      }
    }
    return worst;
  }
}

/// Dựng dữ kiện lớp 1 từ dữ liệu thô. Đây là chỗ DUY NHẤT đọc dữ liệu thô.
DeepFacts buildDeepFacts({
  required List<ScaSelfCheckResponse> history,
  required List<ReflectionEpisode> episodes,
  required List<WrSituation> situations,
  required DateTime now,
  int windowDays = kScaPatternWindowDays,
}) {
  final scored = scoredSelfChecks(history);
  final latest = scored.isEmpty ? null : scored.first;
  final previous = scored.length > 1 ? scored[1] : null;

  final status = <SelfCheckPillar, ScaPillarStatus>{};
  if (latest != null) {
    for (final p in SelfCheckPillar.values) {
      final s = scaScoreOf(latest, p);
      if (s != null) status[p] = scaPillarStatus(s);
    }
  }

  final window = episodesWithinDays(episodes, now: now, days: windowDays);
  final tally = pillarTally(window, situations);
  final counts = tally.challenge;
  final total = window.length;

  // Cửa sổ liền trước: cùng độ dài, dịch lùi đúng một cửa sổ.
  final previousWindowEnd = now.subtract(Duration(days: windowDays));
  final prevWindow = episodesWithinDays(
    episodes,
    now: previousWindowEnd,
    days: windowDays,
  );
  final prevTally = pillarTally(prevWindow, situations);
  final prevCounts = prevTally.challenge;
  final prevTotal = prevWindow.length;

  return DeepFacts(
    pillarStatus: status,
    pillarCount: counts,
    totalReflection: total,
    situations: rankDeepSituations(window, situations),
    challengeTotal: tally.challengeTotal,
    positiveTotal: tally.positiveTotal,
    classifiedTotal: tally.classified,
    // Mẫu số là số lượt THÁCH THỨC, không phải tổng số lượt trong cửa sổ (§2.2
    // và §2.3). Đây là một dòng đổi, và nó là dòng làm màn hình của khách đi từ
    // "chưa có nhóm nào nổi trội" sang có: 7/31 = 22% không chạm ngưỡng 40%,
    // còn 7/17 = 41% thì chạm.
    dominant: dominantPillar(counts, tally.challengeTotal),
    selfCheckDate: latest?.takenAt,
    previousSelfCheckDate: previous?.takenAt,
    pillarTrend: _scoreTrends(latest, previous),
    // Tỉ trọng và khoảng lệch chia cho số lượt THÁCH THỨC ở cùng cửa sổ, không
    // chia cho tổng số lượt: tử số là bảng đếm thách thức, nên mẫu số phải cùng
    // một tập, nếu không tỉ trọng của một trụ tụt xuống mỗi lần người dùng ghi
    // lại một điều vui.
    reflectionTrend: _shareTrends(
      counts,
      tally.challengeTotal,
      prevCounts,
      prevTally.challengeTotal,
    ),
    gapStatus: _gapStatus(
      latest: latest,
      previous: previous,
      counts: counts,
      total: tally.challengeTotal,
      prevCounts: prevCounts,
      prevTotal: prevTally.challengeTotal,
    ),
    situationTrend: _situationTrends(window, prevWindow, situations),
    hasScoredSelfCheck: latest != null,
    hasTwoWindows:
        total >= kDeepTrendMinPerWindow && prevTotal >= kDeepTrendMinPerWindow,
    // Xoay vòng theo tổng số lần nhìn lại: người dùng quay lại sau vài lần nữa
    // thì đọc được một cách nói khác, mà vẫn thuần tuý tính ra được nên test
    // không phải đoán.
    variantSeed: total,
  );
}

/// Một tình huống đã dày lên hay thưa đi giữa hai cửa sổ (§6).
class DeepSituationShift {
  const DeepSituationShift({
    required this.code,
    required this.label,
    required this.count,
    required this.previousCount,
  });

  final String code;
  final String label;
  final int count;
  final int previousCount;

  int get delta => count - previousCount;
}

/// Số lần thay đổi tối thiểu để gọi một tình huống là đang dày lên hay thưa đi.
///
/// HAI LẦN. Một lần chênh nhau là chuyện thường của bất kỳ cửa sổ nào — nói "X
/// đang xuất hiện dày hơn giai đoạn trước" từ 1 lần thành 2 lần là đọc ra xu
/// hướng từ nhiễu, đúng cái mà [kDeepTrendEpsilon] chặn ở tầng trụ.
const int kDeepSituationShiftMin = 2;

/// Tình huống đổi nhiều nhất giữa hai cửa sổ, dày lên đứng trước.
///
/// §6 yêu cầu chuyển tầng xu hướng xuống lớp tình huống: "Thay vì 'nhóm Mối
/// quan hệ đang tăng', nói 'tình huống X đang xuất hiện dày hơn giai đoạn
/// trước'. Cụ thể hơn và dễ nhận ra hơn nhiều."
///
/// So SỐ LẦN chứ không so tỉ trọng, khác với tầng trụ. Ở tầng trụ tỉ trọng là
/// đúng vì ba trụ chia nhau một tổng cố định; ở tầng tình huống thì con số nhỏ
/// và người đọc nhìn thấy chính con số đó trong câu, nên so cái họ đọc được.
List<DeepSituationShift> _situationTrends(
  List<ReflectionEpisode> window,
  List<ReflectionEpisode> prevWindow,
  List<WrSituation> situations,
) {
  final now = {
    for (final s in rankDeepSituations(window, situations)) s.code: s,
  };
  final before = {
    for (final s in rankDeepSituations(prevWindow, situations)) s.code: s.count,
  };

  final out = <DeepSituationShift>[
    for (final code in {...now.keys, ...before.keys})
      DeepSituationShift(
        code: code,
        // Cửa sổ trước có mà cửa sổ này không thì nhãn phải lấy từ chỗ khác;
        // `rankDeepSituations` của cửa sổ trước cũng đã tra ra đúng nhãn ấy.
        label:
            now[code]?.label ??
            situations
                .where((s) => s.code == code)
                .map((s) => s.text)
                .firstOrNull ??
            code,
        count: now[code]?.count ?? 0,
        previousCount: before[code] ?? 0,
      ),
  ]..removeWhere((s) => s.delta.abs() < kDeepSituationShiftMin);

  out.sort((a, b) {
    final byDelta = b.delta.compareTo(a.delta);
    return byDelta != 0 ? byDelta : a.code.compareTo(b.code);
  });
  return out;
}

Map<SelfCheckPillar, DeepTrend> _scoreTrends(
  ScaSelfCheckResponse? latest,
  ScaSelfCheckResponse? previous,
) {
  if (latest == null || previous == null) return const {};
  final out = <SelfCheckPillar, DeepTrend>{};
  for (final p in SelfCheckPillar.values) {
    final now = scaScoreOf(latest, p);
    final before = scaScoreOf(previous, p);
    if (now == null || before == null) continue;
    final diff = now - before;
    out[p] = diff.abs() < kScaTrendEpsilon
        ? DeepTrend.steady
        : (diff > 0 ? DeepTrend.rising : DeepTrend.falling);
  }
  return out;
}

Map<SelfCheckPillar, DeepTrend> _shareTrends(
  Map<SelfCheckPillar, int> counts,
  int total,
  Map<SelfCheckPillar, int> prevCounts,
  int prevTotal,
) {
  if (total == 0 || prevTotal == 0) return const {};
  final out = <SelfCheckPillar, DeepTrend>{};
  for (final p in SelfCheckPillar.values) {
    final diff = (counts[p] ?? 0) / total - (prevCounts[p] ?? 0) / prevTotal;
    out[p] = diff.abs() < kDeepTrendEpsilon
        ? DeepTrend.steady
        : (diff > 0 ? DeepTrend.rising : DeepTrend.falling);
  }
  return out;
}

/// Khoảng lệch lần này so với lần Self-Check trước.
///
/// "Khoảng lệch" đo bằng một thứ duy nhất: trụ quay lại nhiều nhất được người
/// dùng tự chấm cao tới đâu. Tự chấm càng cao trong khi tần suất càng dày thì
/// khoảng lệch càng rộng. Dùng CHỈ SỐ MỨC (0 tốt nhất … 2 tệ nhất) nhân với tỉ
/// trọng, nên hai lần Self-Check có thể so được với nhau bằng một con số.
DeepGapStatus? _gapStatus({
  required ScaSelfCheckResponse? latest,
  required ScaSelfCheckResponse? previous,
  required Map<SelfCheckPillar, int> counts,
  required int total,
  required Map<SelfCheckPillar, int> prevCounts,
  required int prevTotal,
}) {
  if (latest == null || previous == null) return null;
  if (total == 0 || prevTotal == 0) return null;

  double gap(ScaSelfCheckResponse check, Map<SelfCheckPillar, int> c, int t) {
    final dom = dominantPillar(c, t);
    if (dom == null) return 0;
    final score = scaScoreOf(check, dom);
    if (score == null) return 0;
    // Mức "Đang hỗ trợ tốt" (index 0) là chỗ lệch pha lớn nhất: tự chấm ổn mà
    // vẫn quay lại nhiều nhất. Đảo chỉ số để số càng lớn = lệch càng rộng.
    final reassurance = 2 - scaPillarStatus(score).index;
    return reassurance * ((c[dom] ?? 0) / t);
  }

  final diff =
      gap(latest, counts, total) - gap(previous, prevCounts, prevTotal);
  if (diff.abs() < kDeepTrendEpsilon) return DeepGapStatus.unchanged;
  return diff < 0 ? DeepGapStatus.narrowing : DeepGapStatus.widening;
}

// ---------------------------------------------------------------------------
// LỚP 2 — ghép câu
// ---------------------------------------------------------------------------

/// Nhánh nào của tầng 1 đang được kích hoạt (§3.1–3.4).
enum DeepGapBranch {
  /// A · Lệch pha: tự đánh giá ổn, nhưng là trụ quay lại nhiều nhất.
  outOfSync,

  /// B · Hai nguồn xác nhận lẫn nhau.
  aligned,

  /// C · Chưa có trụ nào nổi trội rõ.
  even,

  /// D · Trụ nổi trội không trùng với trụ tự đánh giá thấp nhất.
  mismatch,
}

/// Chọn nhánh cho tầng 1.
///
/// THỨ TỰ XÉT: A → D → B → C, không phải A → B → D → C như §8 liệt kê.
///
/// §8 xếp thứ tự đó để nói ƯU TIÊN CHỌN INSIGHT DẪN DẮT khi có nhiều thứ đáng
/// nói. Nhưng điều kiện của D ("nổi trội ở mức Ổn còn dư địa, mà có trụ khác
/// đang cản trở") nằm TRỌN trong điều kiện của B ("nổi trội ở mức Đang cản trở
/// hoặc Ổn còn dư địa"). Xét B trước thì D không bao giờ chạy tới — mà §3.4 lại
/// viết hẳn ba biến thể câu cho nó. Nên D, vốn hẹp hơn, phải đứng trước B.
DeepGapBranch deepGapBranch(DeepFacts f) {
  final dom = f.dominant;
  if (dom == null) return DeepGapBranch.even;

  final status = f.pillarStatus[dom];
  if (status == null) return DeepGapBranch.even;

  if (status.isReassuring) return DeepGapBranch.outOfSync;

  // D hẹp hơn B: nổi trội chỉ ở mức giữa, mà nơi người dùng thấy khó nhất lại
  // là một trụ khác.
  if (status == ScaPillarStatus.needsAttention) {
    final weakest = f.weakestPillar;
    if (weakest != null &&
        weakest != dom &&
        f.pillarStatus[weakest] == ScaPillarStatus.priority) {
      return DeepGapBranch.mismatch;
    }
  }
  return DeepGapBranch.aligned;
}

/// Tình huống thách thức nổi bật nhất thuộc [pillar], hoặc null.
///
/// §5.3 yêu cầu bậc R3 "gọi kèm tên tình huống cụ thể thay vì chỉ nói tên trụ".
/// Chín đoạn văn của nhánh A/B/D là nội dung khách đã duyệt ở v1 §3, nên chúng
/// giữ nguyên; câu gọi tên được đặt lên trước để bằng chứng cụ thể xuất hiện
/// trước phần diễn giải, thay vì phải viết lại cả chín đoạn để nhét tên vào
/// giữa và đánh đổi nội dung đã duyệt lấy một chi tiết.
DeepSituation? deepStandoutOf(DeepFacts f, SelfCheckPillar pillar) {
  for (final s in f.situations) {
    if (s.pillar == pillar && !s.valence.isPositive) return s;
  }
  return null;
}

/// Câu tầng 1 — Khoảng lệch. Luôn có chữ khi [DeepFacts.tier1Unlocked].
String deepGapText(DeepFacts f) {
  final body = _deepGapBody(f);
  final dom = f.dominant;
  if (dom == null) return body;

  final standout = deepStandoutOf(f, dom);
  if (standout == null) return body;

  final concrete = standout.count < kDeepRepeatMinCount
      ? tr(
          'Trong nhóm này, mỗi lần bạn gặp một tình huống khác nhau, chưa cái '
              'nào lặp lại, chẳng hạn "${standout.label}".',
          'Within this group, each time was a different situation and none has '
              'repeated yet, for example "${standout.label}".',
        )
      : tr(
          'Trong nhóm này, điều quay lại với bạn nhiều nhất là '
              '"${standout.label}", ${standout.count} lần.',
          'Within this group, the one that returns most is '
              '"${standout.label}", ${standout.count} times.',
        );
  return '$concrete $body';
}

String _deepGapBody(DeepFacts f) {
  final branch = deepGapBranch(f);
  final total = f.challengeTotal;
  final v = f.variantSeed % 3;

  if (branch == DeepGapBranch.even) {
    return switch (v) {
      0 => tr(
        'Trong $total lần nhìn lại gần đây, những điều bạn ghi nhận trải khá '
            'đều giữa ba nhóm, chưa nhóm nào nổi lên rõ hơn hẳn. Điều này không '
            'có gì bất thường. Nó thường xuất hiện khi công việc đang có nhiều '
            'thứ diễn ra cùng lúc, hoặc khi bạn mới bắt đầu thói quen nhìn lại. '
            'Sau một thời gian nữa, bức tranh sẽ dần rõ hơn.',
        'Across your last $total look-backs, what you recorded is spread '
            'fairly evenly across the three groups, with none standing out. '
            'There is nothing odd about that. It usually shows up when a lot is '
            'happening at work at once, or when you have only just started the '
            'habit of looking back. Give it a while and the picture will sharpen.',
      ),
      1 => tr(
        'Chưa có nhóm nào chiếm ưu thế rõ rệt trong $total lần ghi nhận gần '
            'đây của bạn. Có thể mọi thứ đang khá cân bằng, cũng có thể bức '
            'tranh cần thêm thời gian để hiện ra. Bạn cứ tiếp tục nhìn lại đều '
            'đặn nhé, hệ thống sẽ báo cho bạn khi có điều gì đó lặp lại đủ nhiều.',
        'No group stands out clearly across your last $total entries. Things '
            'may be fairly balanced, or the picture may just need more time to '
            'appear. Keep looking back regularly and the app will tell you when '
            'something repeats often enough to mean anything.',
      ),
      _ => tr(
        'Ba nhóm trải nghiệm của bạn đang khá cân nhau trong thời gian qua. '
            'Điều đáng chú ý ở đây không nằm ở một nhóm cụ thể, mà ở chính sự cân '
            'bằng đó. Bạn có thấy điều này giống với cảm nhận của mình về công '
            'việc hiện tại không?',
        'Your three groups have been fairly even lately. What is worth '
            'noticing here is not any one group but that evenness itself. Does '
            'it match how your work actually feels to you right now?',
      ),
    };
  }

  final dom = f.dominant!;
  final name = dom.displayName.toLowerCase();
  final count = f.pillarCount[dom] ?? 0;

  return switch (branch) {
    DeepGapBranch.outOfSync => switch (v) {
      0 => tr(
        'Trong lần khảo sát điều kiện làm việc gần nhất, bạn đánh giá $name '
            'đang ở mức khá '
            'ổn. Nhưng khi nhìn lại, $count trong $total lượt thách thức gần đây '
            'của bạn lại xoay quanh chính nhóm này. Khoảng cách giữa hai điều '
            'đó thường đáng để dừng lại một chút. Có thể đây là điều bạn đã '
            'quen đến mức không còn thấy nó ảnh hưởng nữa. Bạn thử nghĩ xem sao '
            'nhé.',
        'In your last conditions survey you rated $name as fairly okay. Yet '
            'looking back, $count of your last $total challenge look-backs circle around '
            'this very group. That distance is usually worth pausing on. It may '
            'be something you have grown so used to that you no longer see it '
            'affecting you. Worth a thought.',
      ),
      1 => tr(
        'Bạn từng đánh giá $name là phần đang ổn trong công việc của bạn. '
            'Tuy nhiên, $count trong $total lượt thách thức gần đây đều liên quan '
            'đến nhóm này. Hai điều đó chưa hẳn mâu thuẫn, nhưng chúng đang kể '
            'hai câu chuyện khác nhau. Điều gì có thể giải thích cho khoảng '
            'cách này?',
        'You once rated $name as a part of work that was fine. But $count '
            'of your last $total challenge look-backs relate to this group. The two are '
            'not necessarily in conflict, yet they are telling different '
            'stories. What might explain the gap?',
      ),
      _ => tr(
        'Có một chi tiết đáng chú ý. ${dom.displayName} là nhóm bạn tự '
            'đánh giá không đáng lo, nhưng cũng là nhóm xuất hiện nhiều nhất '
            'trong những lần bạn dừng lại để nhìn lại, $count trên $total lượt '
            'thách thức. '
            'Đôi khi những điều ta cho là bình thường lại chính là thứ chiếm '
            'nhiều tâm trí nhất.',
        'Here is something worth noticing. ${dom.displayName} is the group '
            'you rate as no cause for concern, and also the one that comes up '
            'most when you stop to look back, $count out of your $total challenge '
            'reflections. Sometimes '
            'what we call normal is exactly what occupies most of our mind.',
      ),
    },
    DeepGapBranch.aligned => switch (v) {
      0 => tr(
        '${dom.displayName} vừa là phần bạn tự đánh giá cần được chú ý, '
            'vừa là nhóm tình huống quay lại nhiều nhất trong $total lượt thách thức '
            'gần đây, $count lần. Cảm nhận của bạn và những gì đang thực '
            'sự diễn ra đang khớp với nhau. Đây thường là dấu hiệu cho thấy bạn '
            'đã nhìn khá rõ điều đang xảy ra với mình.',
        '${dom.displayName} is both the part you rate as needing '
            'attention and the group of situations that returns most across '
            'your last $total challenge look-backs, $count times. What you sense '
            'and what is '
            'actually happening line up. That usually means you are seeing your '
            'own situation fairly clearly.',
      ),
      1 => tr(
        'Cả hai nguồn đang chỉ về cùng một hướng. Bạn tự đánh giá $name là '
            'phần cần cải thiện, và trong $total lượt thách thức gần đây thì có '
            '$count lần thuộc về nhóm này. Khi cảm nhận và trải nghiệm thật '
            'khớp nhau như vậy, đây thường là chỗ đáng để bắt đầu.',
        'Both sources point the same way. You rate $name as the part to '
            'improve, and $count of your last $total challenge look-backs belong to this '
            'group. When feeling and lived experience match like this, it is '
            'usually the place to start.',
      ),
      _ => tr(
        '${dom.displayName} đang là điều rõ ràng nhất trong bức tranh hiện '
            'tại của bạn. Bạn đã tự nhận ra nó qua khảo sát điều kiện làm việc, '
            'và nó cũng chiếm '
            '$count trong $total lượt thách thức bạn đã ghi nhận. Bạn muốn thử một '
            'bước nhỏ nào cho phần này trong tuần tới không?',
        '${dom.displayName} is the clearest thing in your picture right '
            'now. You spotted it yourself in the conditions survey, and it '
            'accounts '
            'for $count of the $total challenge look-backs you recorded. Fancy '
            'trying one small step on it this coming week?',
      ),
    },
    DeepGapBranch.mismatch => () {
      final weak = f.weakestPillar!.displayName.toLowerCase();
      return switch (v) {
        0 => tr(
          'Bạn tự đánh giá $weak là phần khó khăn nhất hiện tại. Nhưng '
              'trong $total lượt thách thức gần đây, nhóm quay lại nhiều nhất lại '
              'là $name, với $count lần. Đôi khi điều làm ta bận tâm mỗi ngày '
              'không trùng với điều ta nghĩ là vấn đề lớn nhất.',
          'You rate $weak as the hardest part right now. But across your '
              'last $total challenge look-backs, the group that returns most is '
              '$name, '
              'with $count. Sometimes what occupies us daily is not what we '
              'think of as the biggest problem.',
        ),
        1 => tr(
          'Có hai điều đang cùng nổi lên. Khảo sát điều kiện làm việc cho thấy '
              '$weak là '
              'phần bạn thấy khó nhất, còn các lần nhìn lại của bạn lại tập '
              'trung nhiều vào $name, $count trên $total lượt thách thức. Cả hai đều là dữ '
              'liệu thật về bạn, chỉ là chúng đang nói về hai lớp khác nhau.',
          'Two things are surfacing together. The conditions survey says $weak is '
              'what you find hardest, while your look-backs cluster around '
              '$name, $count out of $total challenge look-backs. Both are real data about you; they '
              'are just speaking about different layers.',
        ),
        _ => tr(
          '${dom.displayName} đang là nhóm chiếm nhiều lần nhìn lại nhất '
              'của bạn, $count trên $total lượt thách thức, dù đây không phải phần bạn tự '
              'đánh giá thấp nhất. Điều gì khiến nhóm này thường xuyên quay lại '
              'như vậy?',
          '${dom.displayName} takes up more of your look-backs than any '
              'other, $count out of $total challenge look-backs, even though it is not the part you '
              'rate lowest. What keeps bringing this group back?',
        ),
      };
    }(),
    DeepGapBranch.even => '',
  };
}

// ---------------------------------------------------------------------------
// Thang ưu tiên năm bậc (v2 §4)
// ---------------------------------------------------------------------------
//
// Năm quy tắc chạy từ trên xuống, dùng quy tắc ĐẦU TIÊN khớp làm nội dung chính
// của màn. R5 không có điều kiện nên luôn chạy được.
//
// VÌ SAO PHẢI CÓ BẬC R5. Bản v1 kết thúc nhánh "phân bố đều" bằng một câu đại ý
// "chưa có gì nổi bật" rồi dừng. §8 của v2 nâng điều đó thành nguyên tắc bất
// biến: "Không tầng nào được kết thúc bằng sự im lặng. Nếu một lớp phân tích
// không có gì để nói, phải có lớp khác lên tiếng. Người dùng đã trả tiền cho
// tính năng này."
//
// R5 làm được điều đó nhờ đổi đơn vị: hết trụ nào nổi trội thì vẫn còn một tình
// huống lặp nhiều nhất, kể cả khi chỉ 2 lần. Miễn là người dùng đã nhìn lại đủ
// [kDeepTier1MinReflections] lần thì luôn tồn tại một cái tên để gọi.

/// Bậc nào của thang đang được dùng làm nội dung chính.
enum DeepRung {
  /// R1 · Một tình huống nổi bật hẳn.
  standoutSituation,

  /// R2 · Một cụm tình huống cùng trụ, cùng valence.
  situationCluster,

  /// R3 · Khoảng lệch nhận thức — chính là tầng 1 của bản v1.
  awarenessGap,

  /// R4 · Cán cân tích cực và thách thức.
  positiveBalance,

  /// R5 · Phân bố đều. Lưới an toàn, luôn chạy được.
  evenSpread,
}

/// Một cụm tình huống cùng subgroup và cùng valence (R2).
class DeepCluster {
  const DeepCluster({
    required this.members,
    required this.pillar,
    this.subgroup,
  });

  /// Từ 2 đến [kDeepR2MaxMembers] tình huống, nhiều lần nhất đứng đầu.
  final List<DeepSituation> members;

  final SelfCheckPillar pillar;

  /// The v2 grouping key. Null means this row cannot participate in R2.
  final String? subgroup;

  int get total => members.fold(0, (s, m) => s + m.count);

  bool get isPositive => members.first.valence.isPositive;

  /// Cụm này có mạnh hơn [other] không.
  ///
  /// PHÁ HOÀ. Trên dữ liệu thật ngày 11/09/2026 có tới BA cụm cùng tổng 5 lần,
  /// nên luật phải cố định chứ không được để tuỳ thứ tự Map trả về:
  ///
  ///   1. Tổng lớn hơn thắng.
  ///   2. Hoà thì cụm THÁCH THỨC thắng, cùng lý do với [rankDeepSituations].
  ///   3. Vẫn hoà thì cụm nhiều thành viên hơn thắng — ba chuyện khác nhau cùng
  ///      kể một câu chuyện thì thuyết phục hơn một chuyện lặp kèm hai chuyện
  ///      xảy ra đúng một lần.
  ///   4. Cuối cùng theo thứ tự trụ, để hai lần mở app ra cùng một kết quả.
  bool beats(DeepCluster other) {
    if (total != other.total) return total > other.total;
    if (isPositive != other.isPositive) return !isPositive;
    if (members.length != other.members.length) {
      return members.length > other.members.length;
    }
    final byPillar = pillar.index.compareTo(other.pillar.index);
    if (byPillar != 0) return byPillar < 0;
    return (subgroup ?? '').compareTo(other.subgroup ?? '') < 0;
  }
}

/// Cụm mạnh nhất thoả điều kiện R2, hoặc null.
///
/// Gom theo (trụ, nhóm của bảng 13/12, valence), rồi lấy tối đa
/// [kDeepR2MaxMembers] tình huống nhiều lần nhất của mỗi nhóm. Dòng cũ không có
/// nhóm vẫn đọc được trong lịch sử nhưng không vào R2.
///
/// CÓ CHO PHÉP THÀNH VIÊN CHỈ 1 LẦN, và đây là một lựa chọn có hệ quả thật.
/// Đặc tả chỉ nói "từ 2 đến 3 tình huống cùng pillar và cùng valence, tổng từ 5
/// lần trở lên", không đặt sàn cho từng thành viên. Trên tài khoản khách báo
/// lỗi ngày 11/09/2026, cụm trụ Sự rõ ràng là 2 + 2 + 1: cho phép thì màn hình
/// ra R2 và gọi tên ba tình huống, cấm thì tụt xuống R3. Cả hai đều đọc được,
/// nhưng R2 cụ thể hơn, mà "cụ thể hơn luôn tốt hơn trừu tượng" là nguyên tắc
/// bất biến thứ hai ở §8.
DeepCluster? deepCluster(DeepFacts f) {
  final groups = <String, List<DeepSituation>>{};
  for (final s in f.situations) {
    final pillar = s.pillar;
    if (pillar == null) continue;
    final subgroup = s.subgroup;
    if (subgroup == null) continue;
    final groupingKey = 'subgroup:${pillar.name}:$subgroup';
    groups.putIfAbsent('$groupingKey:${s.valence.name}', () => []).add(s);
  }

  DeepCluster? best;
  for (final members in groups.values) {
    if (members.length < 2) continue;
    // `f.situations` đã sắp giảm dần nên phần đầu của mỗi nhóm cũng vậy.
    final top = members.take(kDeepR2MaxMembers).toList();
    final cluster = DeepCluster(
      members: top,
      pillar: top.first.pillar!,
      subgroup: top.first.subgroup,
    );
    if (cluster.total < kDeepR2MinTotal) continue;
    if (best == null || cluster.beats(best)) best = cluster;
  }
  return best;
}

/// Bậc đầu tiên khớp điều kiện. Không bao giờ trả về null.
DeepRung deepRung(DeepFacts f) {
  final top = f.topSituation;

  // R1 — một tình huống bỏ xa phần còn lại.
  if (top != null && top.count >= kDeepR1MinCount) {
    final second = f.situations.length > 1 ? f.situations[1].count : 0;
    if (top.count - second >= kDeepR1MinLead) {
      return DeepRung.standoutSituation;
    }
  }

  // R2 — một cụm cùng kể một câu chuyện.
  if (deepCluster(f) != null) return DeepRung.situationCluster;

  // R3 — khoảng lệch. Cần có trụ nổi trội VÀ có Self-Check để đối chiếu.
  //
  // `deepGapBranch` trả về `even` đúng khi không có trụ nổi trội, và nhánh ấy
  // giờ không còn sinh chữ nữa: đó chính là nhánh "không có gì nổi bật rồi
  // dừng" mà §5.5 loại bỏ. Rơi xuống R4 hoặc R5.
  if (f.dominant != null &&
      f.tier1Unlocked &&
      deepGapBranch(f) != DeepGapBranch.even) {
    return DeepRung.awarenessGap;
  }

  // R4 — cán cân lệch hẳn về một phía.
  //
  // R4 follows the ladder literally: positive share >=60% OR <=20%.
  // With usable classified data, zero positive rows are a valid 0% low-share
  // result and must not be forced into R5.
  if (f.classifiedTotal > 0) {
    final share = f.positiveShare;
    if (share >= kDeepR4HighShare || share <= kDeepR4LowShare) {
      return DeepRung.positiveBalance;
    }
  }

  return DeepRung.evenSpread;
}

/// Nội dung chính của màn — một đoạn hoàn chỉnh, luôn có chữ.
///
/// Điều kiện nghiệm thu của §9 việc 4: bốn bộ dữ liệu khác nhau, không bộ nào
/// được trả về rỗng.
String deepLeadText(DeepFacts f) => switch (deepRung(f)) {
  DeepRung.standoutSituation => _deepR1Text(f),
  DeepRung.situationCluster => _deepR2Text(f),
  DeepRung.awarenessGap => deepGapText(f),
  DeepRung.positiveBalance => _deepR4Text(f),
  DeepRung.evenSpread => _deepR5Text(f),
};

// --- R1 · Một tình huống nổi bật (§5.1) ------------------------------------

String _deepR1Text(DeepFacts f) {
  final s = f.topSituation!;
  final total = f.classifiedTotal;
  final count = s.count;
  final name = s.label;

  return switch (f.variantSeed % 3) {
    0 => tr(
      'Có một tình huống quay lại với bạn nhiều hơn hẳn những tình huống '
          'khác: "$name", $count lần trong $total lần nhìn lại gần đây. Khi một '
          'điều lặp lại với tần suất như vậy, nó thường không còn là chuyện ngẫu '
          'nhiên nữa. Bạn có nhận ra điều gì chung giữa những lần đó không?',
      'One situation returns to you far more than the rest: "$name", '
          '$count times out of your last $total look-backs. When something '
          'repeats at that rate, it has usually stopped being a coincidence. Can '
          'you see what those times had in common?',
    ),
    1 => tr(
      '"$name" là điều bạn quay lại nhiều nhất trong thời gian qua, $count '
          'lần. Đây là tình huống đang chiếm nhiều tâm trí của bạn hơn cả. Nếu có '
          'một điều đáng để nhìn kỹ hơn lúc này, nhiều khả năng là nó.',
      '"$name" is what you have returned to most lately, $count times. '
          'This is the situation taking up more of your mind than any other. If '
          'there is one thing worth a closer look right now, it is most likely '
          'this.',
    ),
    _ => tr(
      'Trong $total lần bạn dừng lại nhìn lại, có $count lần xoay quanh '
          'cùng một chuyện: "$name". Những điều lặp lại thường khó nhận ra khi '
          'đang ở trong đó, nhưng nhìn từ ngoài vào thì khá rõ. Bạn thấy sao về '
          'điều này?',
      'Of the $total times you stopped to look back, $count circled the '
          'same thing: "$name". What repeats is hard to see from the inside, but '
          'from the outside it stands out. How does that sit with you?',
    ),
  };
}

// --- R2 · Một cụm cùng chủ đề (§5.2) ---------------------------------------

String _deepR2Text(DeepFacts f) {
  final c = deepCluster(f)!;
  final theme = _deepSubgroupLabel(c.subgroup, c.pillar);
  final names = [for (final m in c.members) '"${m.label}"'];
  final variant = f.variantSeed % 2;

  if (c.members.length >= 3) {
    return switch (variant) {
      0 => tr(
        'Có ba chuyện khác nhau nhưng đang cùng kể một câu chuyện: '
            '${names[0]}, ${names[1]} và ${names[2]}, tổng cộng ${c.total} lần. '
            'Nhìn riêng từng cái thì rời rạc, nhưng đặt cạnh nhau thì chúng đều '
            'liên quan đến $theme.',
        'Three different things are telling one story: ${names[0]}, '
            '${names[1]} and ${names[2]}, ${c.total} times in all. Each on its own '
            'looks unrelated, but side by side they all come back to $theme.',
      ),
      _ => tr(
        'Nhìn riêng từng cái thì rời rạc, nhưng đặt cạnh nhau thì chúng đều '
            'liên quan đến $theme. Có ba chuyện khác nhau nhưng đang cùng kể '
            'một câu chuyện: ${names[0]}, ${names[1]} và ${names[2]}, tổng cộng '
            '${c.total} lần.',
        'Each on its own looks unrelated, but side by side they all come back '
            'to $theme. Three different things are telling one story: '
            '${names[0]}, ${names[1]} and ${names[2]}, ${c.total} times in all.',
      ),
    };
  }

  return switch (variant) {
    0 => tr(
      'Những điều bạn nhìn lại gần đây tập trung khá rõ vào một hướng: '
          '$theme. Cụ thể là ${names[0]} và ${names[1]}, cộng lại ${c.total} lần. '
          'Đây có thể là chỗ đáng để bạn dành thêm chú ý.',
      'What you have looked back on lately points fairly clearly one way: '
          '$theme. Specifically ${names[0]} and ${names[1]}, ${c.total} times '
          'between them. This may be where a little more attention is worth it.',
    ),
    _ => tr(
      'Cụ thể là ${names[0]} và ${names[1]}, cộng lại ${c.total} lần. Những điều '
          'bạn nhìn lại gần đây tập trung khá rõ vào một hướng: $theme. Đây có thể '
          'là chỗ đáng để bạn dành thêm chú ý.',
      'Specifically ${names[0]} and ${names[1]}, ${c.total} times between them. '
          'What you have looked back on lately points fairly clearly one way: '
          '$theme. This may be where a little more attention is worth it.',
    ),
  };
}

/// Tên chủ đề của một cụm R2. Chỉ giữ tên cho nhóm có nghĩa không đổi ở bộ
/// 13/12 (S1, S2). Các nhóm khác đổi nghĩa hoặc mới có (ví dụ A1 nay là gắn
/// kết với mục tiêu tổ chức, A3 là học từ trải nghiệm), mà khách chỉ đặt tên
/// dạng câu hỏi (`rules/sca.json` → labels), nên tạm dùng tên trụ. Chờ khách
/// duyệt tên ngắn cho 10 tiểu cấu phần.
String _deepSubgroupLabel(
  String? subgroup,
  SelfCheckPillar pillar,
) => switch (subgroup) {
  'S1' => tr('vai trò và trách nhiệm', 'roles and responsibilities'),
  'S2' => tr('phối hợp và luồng công việc', 'coordination and workflow'),
  'P' => switch (pillar) {
    SelfCheckPillar.s => tr('sự ổn định trong công việc', 'steadiness at work'),
    SelfCheckPillar.c => tr('kết nối trong công việc', 'connection at work'),
    SelfCheckPillar.a => tr('phát triển trong công việc', 'growth at work'),
  },
  _ => pillar.displayName.toLowerCase(),
};

// --- R4 · Cán cân tích cực và thách thức (§5.4) -----------------------------

String _deepR4Text(DeepFacts f) {
  final count = f.positiveTotal;
  final total = f.classifiedTotal;

  if (f.positiveShare >= kDeepR4HighShare) {
    return tr(
      'Có một điều dễ bị bỏ qua: $count trong $total lần bạn dừng lại '
          'nhìn lại là để ghi nhận điều gì đó đang diễn ra tốt. Nhiều người chỉ '
          'nhìn lại khi gặp khó, nên tỷ lệ này ở bạn là đáng chú ý. Bạn có nhận '
          'ra điều gì đang giúp mình duy trì được nhịp đó không?',
      'Here is something easy to miss: $count of the $total times you '
          'stopped to look back were to mark something going well. Most people '
          'only look back when things are hard, so your ratio stands out. Can you '
          'tell what is helping you hold that rhythm?',
    );
  }

  return tr(
    'Phần lớn những lần bạn dừng lại nhìn lại đều xoay quanh khó khăn, '
        'chỉ $count trong $total lần là ghi nhận điều đang diễn ra tốt. Điều này '
        'không có gì bất thường, vì khó khăn thường thôi thúc ta nhìn lại nhiều '
        'hơn. Nhưng những điều đang tốt cũng đáng được ghi lại, để bức tranh đầy '
        'đủ hơn về sau.',
    'Most of the times you stop to look back are about something hard; only '
        '$count of $total mark something going well. Nothing unusual there, since '
        'difficulty prompts reflection more than ease does. But what is going '
        'well is worth recording too, so the picture fills out over time.',
  );
}

// --- R5 · Phân bố đều, lưới an toàn (§5.5) ---------------------------------

String _deepR5Text(DeepFacts f) {
  final s = f.topSituation;

  // Không một mã tình huống nào trong cửa sổ — người dùng nhìn lại toàn bằng
  // nhánh tự viết. §8 vẫn cấm im lặng, nhưng ở đây không có cái tên nào để gọi,
  // nên nói đúng thứ đang thiếu thay vì bịa ra một tình huống.
  if (s == null) return kDeepAllFreeform;

  final count = s.count;
  final name = s.label;

  // Chưa mã nào sang lần thứ hai. Vẫn gọi tên một tình huống cụ thể như §8 đòi,
  // nhưng không được nói nó "quay lại" — xem [kDeepRepeatMinCount].
  if (count < kDeepRepeatMinCount) {
    return switch (f.variantSeed % 3) {
      0 => tr(
        'Những điều bạn nhìn lại gần đây trải khá đều, chưa nhóm nào nổi lên '
            'hẳn. Thực ra chưa tình huống nào lặp lại: mỗi lần bạn dừng lại là '
            'một chuyện khác nhau, chẳng hạn "$name". Bạn thấy điều này có đúng '
            'với cảm nhận của mình không?',
        'What you have looked back on lately is spread fairly evenly, with no '
            'group standing out. In fact nothing has repeated yet: each time you '
            'stopped it was a different thing, such as "$name". Does that match '
            'how it feels to you?',
      ),
      1 => tr(
        'Bức tranh của bạn khá cân bằng giữa ba nhóm, không có chỗ nào nổi '
            'trội rõ rệt. Sự cân bằng này tự nó cũng là một thông tin. Mỗi tình '
            'huống bạn ghi lại tới giờ đều mới xuất hiện một lần, trong đó có '
            '"$name".',
        'Your picture is fairly balanced across the three groups, with nothing '
            'clearly dominant. That balance is information in itself. So far '
            'every situation you have recorded has come up just once, "$name" '
            'among them.',
      ),
      _ => tr(
        'Chưa có nhóm nào chiếm ưu thế trong thời gian qua, mọi thứ khá đều '
            'nhau. Cũng chưa tình huống nào quay lại lần thứ hai, nên tới giờ '
            'vẫn là những lần riêng lẻ như "$name". Bạn cứ tiếp tục nhìn lại đều '
            'đặn nhé, bức tranh sẽ dần rõ hơn theo thời gian.',
        'No group has taken the lead lately; things are fairly even. Nothing '
            'has come back a second time either, so for now these are separate '
            'moments such as "$name". Keep looking back regularly and the '
            'picture will sharpen.',
      ),
    };
  }

  return switch (f.variantSeed % 3) {
    0 => tr(
      'Những điều bạn nhìn lại gần đây trải khá đều, chưa nhóm nào nổi lên '
          'hẳn. Nhưng nếu nhìn vào từng tình huống cụ thể, "$name" là điều quay '
          'lại với bạn nhiều nhất, $count lần. Bạn thấy điều này có đúng với cảm '
          'nhận của mình không?',
      'What you have looked back on lately is spread fairly evenly, with no '
          'group standing out. But look at the individual situations and "$name" '
          'is the one that returns most, $count times. Does that match how it '
          'feels to you?',
    ),
    1 => tr(
      'Bức tranh của bạn khá cân bằng giữa ba nhóm, không có chỗ nào nổi '
          'trội rõ rệt. Sự cân bằng này tự nó cũng là một thông tin. Trong số các '
          'tình huống cụ thể, "$name" xuất hiện nhiều hơn cả với $count lần.',
      'Your picture is fairly balanced across the three groups, with nothing '
          'clearly dominant. That balance is information in itself. Among the '
          'individual situations, "$name" comes up most, $count times.',
    ),
    _ => tr(
      'Chưa có nhóm nào chiếm ưu thế trong thời gian qua, mọi thứ khá đều '
          'nhau. Điều gần nhất với một mẫu hình là "$name", đã quay lại $count '
          'lần. Bạn cứ tiếp tục nhìn lại đều đặn nhé, bức tranh sẽ dần rõ hơn '
          'theo thời gian.',
      'No group has taken the lead lately; things are fairly even. The '
          'closest thing to a pattern is "$name", which has come back $count '
          'times. Keep looking back regularly and the picture will sharpen.',
    ),
  };
}

/// Cửa sổ có đủ lượt nhìn lại nhưng không lượt nào gắn được một tình huống.
///
/// Xảy ra khi người dùng luôn đi nhánh "Điều khác" của luồng Reflect — nhánh đó
/// không ghi `situation_code` nào, nên cả năm bậc đều không có cái tên nào để
/// gọi. Không phải trạng thái "chưa đủ dữ liệu": họ đã nhìn lại đủ nhiều, chỉ
/// là hệ thống không đọc được nội dung tự viết.
String get kDeepAllFreeform => tr(
  'Những lần nhìn lại gần đây của bạn phần lớn là chuyện bạn tự kể chứ không '
      'chọn từ danh sách, nên phần này chưa gọi tên được điều gì đang lặp lại. '
      'Lần tới, chọn thêm một tình huống gần đúng trước khi viết cũng đủ để bức '
      'tranh bắt đầu hiện ra.',
  'Your recent look-backs are mostly in your own words rather than picked '
      'from the list, so this part cannot yet name what keeps repeating. Next '
      'time, picking the closest situation before you write is enough for the '
      'picture to start forming.',
);

// ---------------------------------------------------------------------------
// Tầng 2 — xu hướng từ Reflection (§4)
// ---------------------------------------------------------------------------
//
// Dựa vào Reflection chứ không dựa vào Self-Check, vì Reflection cập nhật liên
// tục mà không cần người dùng làm thêm việc gì. Nếu xu hướng chỉ dựa vào
// Self-Check, người vừa mua Premium mà mới làm Self-Check một lần sẽ phải chờ
// nhiều tháng mới thấy được gì.

/// Câu tầng 2, hoặc null khi chưa đủ hai cửa sổ.
///
/// BA LỚP, THỬ TỪ CỤ THỂ TỚI CHUNG CHUNG (§6 điều chỉnh 1 + §8 nguyên tắc 2).
///
///   1. Một TÌNH HUỐNG dày lên hoặc thưa đi — gọi thẳng tên nó.
///   2. Không tình huống nào đổi đủ nhiều thì xét tới lớp TRỤ, dùng nguyên
///      những câu đã có.
///   3. Cả hai lớp đều đứng yên thì nói ra chính sự đứng yên đó.
///
/// §6: "Thay vì 'nhóm Mối quan hệ đang tăng', nói 'tình huống X đang xuất hiện
/// dày hơn giai đoạn trước'. Cụ thể hơn và dễ nhận ra hơn nhiều."
String? deepReflectionTrendText(DeepFacts f) {
  if (!f.tier2Unlocked) return null;

  if (f.situationTrend.isNotEmpty) {
    final v = f.variantSeed % 2;
    final up = f.situationTrend.first;
    if (up.delta > 0) {
      return v == 0
          ? tr(
              'So với giai đoạn trước, "${up.label}" đang xuất hiện dày hơn '
                  'trong các lần bạn nhìn lại: ${up.previousCount} lần thành '
                  '${up.count} lần. Điều này có thể đến từ một thay đổi trong công '
                  'việc, hoặc đơn giản là bạn đang chú ý đến nó nhiều hơn trước. '
                  'Bạn có nhận ra điều gì đã khác đi không?',
              'Compared with the previous stretch, "${up.label}" is showing up '
                  'more densely in your look-backs: ${up.previousCount} times, now '
                  '${up.count}. That could come from a change at work, or simply '
                  'from you paying it more attention. Can you spot what has become '
                  'different?',
            )
          : tr(
              '"${up.label}" đang quay lại dày hơn giai đoạn trước, '
                  '${up.count} lần so với ${up.previousCount}. Khi một chuyện dồn '
                  'lại như vậy, thường có điều gì đó trong công việc đang chuyển '
                  'động. Bạn thử nhớ lại xem giai đoạn này có gì khác không nhé.',
              '"${up.label}" is coming back more often than in the stretch '
                  'before, ${up.count} times against ${up.previousCount}. When '
                  'something bunches up like that, usually something at work is '
                  'moving. Try to recall what has been different in this period.',
            );
    }

    final down = f.situationTrend.last;
    return v == 0
        ? tr(
            '"${down.label}" từng quay lại thường xuyên trong những lần bạn '
                'nhìn lại, ${down.previousCount} lần ở giai đoạn trước, nay còn '
                '${down.count}. Đây có thể là dấu hiệu tích cực, cho thấy điều đó '
                'đã bớt chiếm tâm trí bạn. Bạn có thấy vậy không?',
            '"${down.label}" used to come back often in your look-backs, '
                '${down.previousCount} times in the previous stretch, now '
                '${down.count}. That can be a good sign, showing it takes up less '
                'of your mind now. Does that match?',
          )
        : tr(
            'Có một điều đã lùi lại phía sau. "${down.label}" không còn quay '
                'lại thường xuyên như giai đoạn trước, ${down.count} lần so với '
                '${down.previousCount}. Những thay đổi kiểu này thường diễn ra âm '
                'thầm và dễ bị bỏ qua, nên đây là một điều đáng để ghi nhận cho '
                'chính mình.',
            'Something has stepped back. "${down.label}" no longer returns as '
                'often as before, ${down.count} times against '
                '${down.previousCount}. Changes like this happen quietly and are '
                'easy to miss, so it is worth marking for yourself.',
          );
  }

  // v2 keeps the trend concrete even when no single situation crosses the
  // shift threshold. Do not fall back to a repeated abstract pillar sentence:
  // the main Deep Reading trend is about situations, not Career Snapshot rows.
  if (f.situations.isNotEmpty) {
    final top = f.situations.first;
    final v = f.variantSeed % 2;
    return v == 0
        ? tr(
            'Các tình huống bạn nhìn lại gần đây khá ổn định so với giai đoạn '
                'trước. Trong đó, "${top.label}" vẫn là điều xuất hiện nhiều nhất, '
                '${top.count} lần. Sự ổn định này tự nó cũng là một thông tin.',
            'The situations in your recent look-backs are fairly steady compared with '
                'the previous stretch. "${top.label}" remains the most frequent, at '
                '${top.count} times. That steadiness is information in itself.',
          )
        : tr(
            'Chưa có tình huống cụ thể nào đổi đủ rõ để gọi là một xu hướng. '
                'Điều đang hiện ra lúc này là "${top.label}", với ${top.count} lần '
                'xuất hiện trong khoảng gần đây.',
            'No individual situation has changed enough to call a trend yet. What is '
                'visible right now is "${top.label}", appearing ${top.count} times in '
                'this recent stretch.',
          );
  }

  return tr(
    'Các lần nhìn lại gần đây khá ổn định so với giai đoạn trước. Khi chưa '
        'có tình huống nào đủ dữ liệu để gọi tên, sự ổn định này vẫn là một thông '
        'tin đáng ghi nhận.',
    'Your recent look-backs are fairly steady compared with the previous '
        'stretch. When no situation has enough data to name, that steadiness is '
        'still useful information.',
  );
}

// ---------------------------------------------------------------------------
// Tầng 3 — xu hướng Self-Check và khoảng lệch (§5)
// ---------------------------------------------------------------------------

/// Câu tầng 3, hoặc null khi chưa đủ hai lần Self-Check cách nhau 6 tuần.
String? deepSelfCheckTrendText(DeepFacts f) {
  if (!f.tier3Unlocked) return null;
  final date = selfCheckDateLabel(f.previousSelfCheckDate!);
  final v = f.variantSeed % 2;

  switch (f.gapStatus) {
    case DeepGapStatus.narrowing:
      final dom = f.dominant;
      final name = (dom ?? SelfCheckPillar.s).displayName.toLowerCase();
      return v == 0
          ? tr(
              'Ở lần khảo sát trước, bạn đánh giá $name khá ổn trong khi đây lại '
                  'là nhóm quay lại nhiều nhất trong các lần nhìn lại. Lần này, '
                  'đánh giá của bạn đã sát hơn với điều đang thực sự diễn ra. Việc '
                  'dừng lại nhìn lại đều đặn đang giúp bạn thấy rõ hơn chính mình.',
              'At your previous conditions survey you rated $name as fairly okay while '
                  'it was the group returning most in your look-backs. This time '
                  'your rating sits closer to what is actually happening. Stopping '
                  'to look back regularly is helping you see yourself more '
                  'clearly.',
            )
          : tr(
              'Có một thay đổi đáng ghi nhận. Khoảng cách giữa điều bạn tự đánh '
                  'giá và điều thực sự lặp lại đã thu hẹp so với lần trước. Nói '
                  'cách khác, bạn đang nhìn công việc của mình rõ hơn so với vài '
                  'tháng trước.',
              'Here is a change worth marking. The distance between what you '
                  'rate yourself and what actually repeats has narrowed since last '
                  'time. Put another way, you are seeing your own work more clearly '
                  'than you were a few months ago.',
            );

    case DeepGapStatus.unchanged:
      // Không có trụ nổi trội thì không gọi tên trụ nào — câu I1 vốn có chỗ
      // chèn tên nhóm, nhưng chèn một cái tên không có thật thì tệ hơn là bỏ.
      final dom = f.dominant;
      final tail = dom == null
          ? tr(
              'Bạn có muốn thử nhìn kỹ hơn vào những điều đang lặp lại trong thời '
                  'gian tới không?',
              'Would you like to look more closely at what keeps repeating over '
                  'the coming while?',
            )
          : tr(
              'Bạn có muốn thử nhìn kỹ hơn vào nhóm '
                  '${dom.displayName.toLowerCase()} trong thời gian tới không?',
              'Would you like to look more closely at the '
                  '${dom.displayName.toLowerCase()} group over the coming while?',
            );
      return tr(
        'Khoảng cách giữa cảm nhận của bạn và những gì đang lặp lại vẫn '
            'tương tự lần trước. Điều này khá bình thường, những mẫu hình đã hình '
            'thành lâu thường cần thời gian để nhận ra. $tail',
        'The distance between what you sense and what repeats is much as it '
            'was last time. That is quite normal; patterns formed over a long '
            'while usually take time to recognise. $tail',
      );

    case DeepGapStatus.widening:
    case null:
      // Khoảng lệch rộng ra, hoặc không tính được: rơi về câu điểm-một-trụ.
      SelfCheckPillar? changed;
      SelfCheckPillar? stable;
      for (final e in f.pillarTrend.entries) {
        if (e.value != DeepTrend.steady && changed == null) changed = e.key;
        if (e.value == DeepTrend.steady && stable == null) stable = e.key;
      }
      if (changed != null) {
        final dir = f.pillarTrend[changed] == DeepTrend.rising
            ? tr('tăng lên', 'gone up')
            : tr('giảm xuống', 'gone down');
        return tr(
          'So với lần cập nhật khảo sát trước vào $date, đánh giá của '
              'bạn về ${changed.displayName.toLowerCase()} đã $dir. Bạn có nhớ '
              'điều gì trong công việc đã thay đổi trong khoảng thời gian này '
              'không?',
          'Since your previous conditions survey on $date, your rating of '
              '${changed.displayName.toLowerCase()} has $dir. Do you remember '
              'what changed at work over that period?',
        );
      }
      if (stable != null) {
        return tr(
          '${stable.displayName} gần như giữ nguyên so với lần bạn cập '
              'nhật vào $date. Khi một phần giữ nguyên qua thời gian, đó thường '
              'là điều kiện nền của công việc chứ không phải chuyện nhất thời.',
          '${stable.displayName} is much as it was when you last updated on '
              '$date. When a part holds steady over time, it is usually a '
              'baseline condition of the job rather than a passing thing.',
        );
      }
      return null;
  }
}

// ---------------------------------------------------------------------------
// Mục 6 — chưa đủ dữ liệu: MỜI GỌI, không báo lỗi
// ---------------------------------------------------------------------------
//
// §6: "Đây là phần dễ làm hỏng trải nghiệm nhất, vì người dùng đã trả tiền.
// Tuyệt đối không dùng các câu kiểu 'Chưa đủ dữ liệu', 'Không thể tính toán',
// 'Cần thêm X lần nữa mới hiển thị được'."

/// Câu thay cho tầng 2 khi chưa đủ hai cửa sổ.
String get kDeepNoTrendYet => tr(
  'Phần xu hướng sẽ mở ra khi bạn có thêm một khoảng thời gian nhìn lại nữa. '
      'Khi đó bạn sẽ thấy được điều gì đang tăng lên và điều gì đang lùi lại '
      'trong công việc của bạn.',
  'The trend part opens once you have another stretch of looking back behind '
      'you. Then you will see what is rising and what is stepping back in your '
      'work.',
);

/// Câu thay cho tầng 3 khi mới có một lần Self-Check.
String get kDeepOneSelfCheckOnly => tr(
  'Sau lần cập nhật khảo sát tiếp theo, bạn sẽ thấy được cảm nhận của mình '
      'đã thay đổi ra sao so với hôm nay. Bạn có thể cập nhật bất cứ khi nào thấy '
      'công việc có gì khác đi.',
  'After your next conditions survey update, you will see how your sense of things '
      'has shifted since today. Update it whenever work feels different.',
);

/// Câu thay cho tầng 3 khi ĐÃ có hai lần Self-Check nhưng cách nhau chưa đủ
/// [kDeepSelfCheckMinGapDays].
///
/// Phải là một câu RIÊNG. Người đã làm hai lần mà đọc [kDeepOneSelfCheckOnly]
/// sẽ hiểu là cứ làm thêm một lần nữa là mở ra, rồi làm ngay hôm sau và vẫn gặp
/// đúng câu đó — câu chữ hoá ra chỉ đường sai. Thứ còn thiếu ở đây là KHOẢNG
/// CÁCH giữa hai lần, không phải số lần.
///
/// Vẫn theo §6: nói cái sắp mở ra và lý do, không nói "chưa đủ dữ liệu" cũng
/// không đếm ngược "còn N ngày nữa".
String get kDeepSelfChecksTooClose => tr(
  'Cảm nhận về công việc thường đổi theo tháng chứ không theo tuần, nên phần '
      'so sánh này chờ hai lần khảo sát cách nhau một quãng đủ dài. Khi bạn cập '
      'nhật lại sau một thời gian nữa, bạn sẽ thấy được điều gì đã dịch chuyển so '
      'với hôm nay.',
  'How work feels tends to shift over months rather than weeks, so this '
      'comparison waits for two surveys a good stretch apart. When you update '
      'again after a while, you will see what has moved since today.',
);

/// Câu mời cập nhật khi lần Self-Check gần nhất đã quá 3 tháng.
String deepStaleSelfCheckText(DateTime takenAt) => tr(
  'Lần khảo sát gần nhất của bạn là vào ${selfCheckDateLabel(takenAt)}. '
      'Công việc có thể đã khác đi từ đó, bạn thử cập nhật lại để bức tranh sát '
      'với hiện tại hơn nhé.',
  'Your last conditions survey was on ${selfCheckDateLabel(takenAt)}. Work may have '
      'changed since, so it is worth updating to keep the picture close to now.',
);

/// Câu mời khi chưa đủ số lần nhìn lại để mở tầng 1.
///
/// Cố ý KHÔNG nói "cần thêm N lần nữa mới hiển thị được" — đó đúng là dạng câu
/// §6 cấm. Nói cái sẽ mở ra, không nói cái đang thiếu.
String get kDeepNotEnoughReflection => tr(
  'Bức tranh này rõ dần theo số lần bạn dừng lại nhìn lại. Cứ ghi lại những '
      'lúc đáng nhớ trong công việc, rồi quay lại đây để đọc điều đang lặp lại '
      'phía sau chúng.',
  'This picture sharpens with every time you stop to look back. Keep '
      'recording the moments at work that stay with you, then come back here to '
      'read what repeats behind them.',
);

// ---------------------------------------------------------------------------
// Gói cả màn
// ---------------------------------------------------------------------------

/// Nội dung đã ghép xong cho màn Diễn giải sâu.
class DeepInterpretation {
  const DeepInterpretation({
    required this.facts,
    required this.leadText,
    required this.rung,
    required this.branch,
    required this.trendText,
    required this.selfCheckTrendText,
    required this.staleSelfCheckText,
  });

  final DeepFacts facts;

  /// Một insight dẫn dắt — §8: "Một insight được đọc kỹ có giá trị hơn chín
  /// insight bị lướt qua."
  final String leadText;

  /// Bậc nào của thang sinh ra [leadText]. Null khi chưa đủ số lần nhìn lại.
  final DeepRung? rung;

  /// Nhánh khoảng lệch. Chỉ khác null khi [rung] là [DeepRung.awarenessGap].
  final DeepGapBranch? branch;

  /// Tầng 2, hoặc câu mời gọi thay thế.
  final String trendText;

  /// Tầng 3, hoặc câu mời gọi thay thế. Null khi chưa từng làm Self-Check.
  final String? selfCheckTrendText;

  /// Chỉ khác null khi lần Self-Check gần nhất đã quá 3 tháng.
  final String? staleSelfCheckText;

  /// Những câu ĐƯỢC PHÉP nhờ AI viết lại ở lớp 3 (§7.3).
  ///
  /// §7.3: "Chỉ áp dụng cho tầng 1 đến tầng 3, không áp dụng cho các câu ở mục 6
  /// (trạng thái chưa đủ dữ liệu), vì các câu đó đã ngắn và cần chính xác về mặt
  /// hướng dẫn."
  ///
  /// Đúng như vậy: câu mục 6 nói cho người dùng biết còn thiếu bao nhiêu lần và
  /// làm gì để mở khoá. Nhờ AI viết lại một chỉ dẫn là mở cửa cho nó đổi con số
  /// ngưỡng hay đổi tên việc cần làm — rào chắn 1 chặn được số, không chặn được
  /// "làm bộ 15 câu" thành "hoàn thành bài đánh giá".
  ///
  /// Câu nhắc Self-Check đã cũ cũng KHÔNG vào đây, cùng một lý do.
  List<String> get polishableTexts => [
    if (rung != null && !deepTextIsGuidance(leadText)) leadText,
    if (!deepTextIsGuidance(trendText)) trendText,
    if (selfCheckTrendText case final String t)
      if (!deepTextIsGuidance(t)) t,
  ];

  /// Câu xu hướng thật, hoặc null khi tầng 2 chưa mở.
  String? get realTrendText => deepTextIsGuidance(trendText) ? null : trendText;

  /// Câu xu hướng Self-Check thật, hoặc null khi tầng 3 chưa mở.
  String? get realSelfCheckTrendText {
    final t = selfCheckTrendText;
    if (t == null || deepTextIsGuidance(t)) return null;
    return t;
  }

  /// Khối XU HƯỚNG có gì để bày không.
  bool get hasTrendBlock =>
      realTrendText != null || realSelfCheckTrendText != null;

  /// MỘT dòng cho những tầng còn đang chờ, hoặc null khi không tầng nào chờ.
  ///
  /// §6 điều chỉnh 2: "Hiện tại hai đoạn giải thích dài về việc 'chờ thêm' đang
  /// chiếm nhiều diện tích hơn cả phần nội dung thật, khiến màn hình trông như
  /// toàn lời hẹn. Rút hai đoạn chờ hiện tại xuống còn một dòng duy nhất, đặt ở
  /// cuối màn hình."
  ///
  /// Nên đây là MỘT dòng cho cả hai tầng, không phải hai dòng ngắn. Vẫn theo
  /// luật §6 cũ: nói cái sắp mở ra, không nói "chưa đủ dữ liệu", không đếm
  /// ngược còn bao nhiêu lần nữa.
  String? get waitingLine {
    final waitingTrend = realTrendText == null;
    final waitingSelfCheck =
        selfCheckTrendText != null && realSelfCheckTrendText == null;

    if (waitingTrend && waitingSelfCheck) {
      return tr(
        'Phần so sánh theo thời gian sẽ mở ra khi bạn có thêm một khoảng '
            'nhìn lại nữa và một lần khảo sát cách lần này đủ xa.',
        'The over-time comparison opens once you have another stretch of '
            'looking back and a survey far enough from this one.',
      );
    }
    if (waitingTrend) {
      return tr(
        'Phần so sánh với giai đoạn trước sẽ mở ra khi bạn có thêm một '
            'khoảng nhìn lại nữa.',
        'The comparison with the previous stretch opens once you have '
            'another stretch of looking back.',
      );
    }
    if (waitingSelfCheck) {
      return tr(
        'Phần so với lần khảo sát trước sẽ mở ra khi hai lần cách nhau '
            'đủ xa.',
        'The comparison with your previous survey opens once the two are '
            'far enough apart.',
      );
    }
    return null;
  }
}

/// True khi [text] là một câu CHỈ DẪN của mục 6, không phải một câu diễn giải.
///
/// So sánh bằng chính hằng thay vì dò từ khoá: ba câu đó là hằng, nên so đúng
/// bằng là chính xác tuyệt đối và không lệch khi ai đó sửa câu chữ.
bool deepTextIsGuidance(String text) =>
    text == kDeepNoTrendYet ||
    text == kDeepOneSelfCheckOnly ||
    text == kDeepSelfChecksTooClose ||
    text == kDeepNotEnoughReflection ||
    text == kDeepAllFreeform;

DeepInterpretation buildDeepInterpretation({
  required List<ScaSelfCheckResponse> history,
  required List<ReflectionEpisode> episodes,
  required List<WrSituation> situations,
  required DateTime now,
}) {
  final f = buildDeepFacts(
    history: history,
    episodes: episodes,
    situations: situations,
    now: now,
  );

  final takenAt = f.selfCheckDate;
  final rung = f.leadUnlocked ? deepRung(f) : null;
  return DeepInterpretation(
    facts: f,
    leadText: rung == null ? kDeepNotEnoughReflection : deepLeadText(f),
    rung: rung,
    branch: rung == DeepRung.awarenessGap ? deepGapBranch(f) : null,
    trendText: deepReflectionTrendText(f) ?? kDeepNoTrendYet,
    selfCheckTrendText: !f.hasScoredSelfCheck
        ? null
        : (deepSelfCheckTrendText(f) ??
              (f.previousSelfCheckDate == null
                  ? kDeepOneSelfCheckOnly
                  : kDeepSelfChecksTooClose)),
    staleSelfCheckText: takenAt != null && selfCheckIsStale(takenAt, now)
        ? deepStaleSelfCheckText(takenAt)
        : null,
  );
}
