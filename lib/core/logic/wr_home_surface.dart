// Nội dung của màn Hôm nay — dựng từ dữ liệu thật, không có chuỗi minh hoạ.
// Pure Dart, no Flutter dependencies.
//
// Bố cục lấy theo giao diện chính (`giao-dien-chinh.html` §screen-home):
//   check-in → "Hệ thống nhận ra" → "Gợi ý khi …" → "Insight gần nhất".
//
// Ba khối sau đều là GHI NHẬN, không phải diễn giải (WDA Inv.5, ranh giới
// free/premium ở [kInsightThreshold] nằm tại màn chi tiết):
//   • "Hệ thống nhận ra" chỉ đọc lại con số lặp lại của chính người dùng.
//   • "Gợi ý" chọn từ thư viện story theo trụ SCA / nhu cầu đang nổi.
//   • "Insight gần nhất" là câu chính người dùng đã xác nhận.
//
// WXS Orch. Inv.5 — Silence là lựa chọn hợp lệ: chưa đủ dữ liệu thì khối
// tương ứng biến mất hẳn, không hiện chỗ trống hay câu mời chào rỗng.

import '../l10n/wr_tr.dart';
import '../models/checkin.dart';
import '../models/wr_content.dart';
import '../models/wr_episode.dart';
import 'wr_dominant_need.dart';
import 'wr_repeated_situations.dart';
import 'wr_situation_picker.dart';

/// Số lần lặp tối thiểu để hệ thống dám nói "đây là lần thứ N".
/// Một lần chưa phải mẫu hình (WXS §3.12 Inv.6).
///
/// Trước 2026-08-04 hằng này lấy theo `kDevelopmentFlowThreshold` — cổng mở chủ
/// đề thực hành. Hai việc khác nhau, chỉ tình cờ cùng con số: đây là ngưỡng để
/// NÓI một điều đã lặp, còn kia là ngưỡng để GIAO một chủ đề (giờ là 15 lần
/// nhìn lại, xem `wr_practice_theme_grant.dart`). Buộc chúng vào nhau thì đổi
/// ngưỡng bên kia là câu "lần thứ N" ở Hôm nay im lặng theo.
const int kSystemNoticeThreshold = 2;

/// Tốc độ đọc tiếng Việt dùng để ước lượng thời lượng story.
const int kWordsPerMinute = 180;

// ---------------------------------------------------------------------------
// "Hệ thống nhận ra"
// ---------------------------------------------------------------------------

class SystemNotice {
  const SystemNotice({
    required this.situationCode,
    required this.situationText,
    required this.count,
  });

  final String situationCode;
  final String situationText;
  final int count;

  /// Câu hiển thị trên thẻ navy — đúng một sự kiện, không kết luận gì thêm.
  String get sentence => tr(
    'Bạn đã gặp tình huống "$situationText" $count lần',
    'You have met "$situationText" $count times',
  );
}

/// Điều hệ thống nhận ra, đọc từ [recent] — mới nhất đứng đầu.
///
/// Hai luật, theo đúng thứ tự:
///   1. CHỈ xét tình huống thuộc cụm chiều của [mood] — cảm xúc vừa check-in.
///   2. Trong cụm đó, ưu tiên tình huống vừa chọn (`recent.first`), chưa đủ
///      ngưỡng thì mới lấy cái lặp nhiều nhất.
/// Không có gì trong cụm đủ ngưỡng thì trả về null và thẻ im lặng.
///
/// VÌ SAO PHẢI LỌC THEO CẢM XÚC. Khách nói thẳng nguyên tắc (2026-08-22):
/// "hệ thống nhận ra là nhận diện tình huống vừa check-in". Bản trước xếp hạng
/// trên TOÀN BỘ lịch sử, nên trên tài khoản thật của khách hôm đó: check-in
/// "Tôi đang căng thẳng", mà thẻ đọc "tôi vừa học được một điều nhỏ nhưng hữu
/// ích" — một tình huống trụ P-STEADY ghi từ tuần trước, ngược hẳn cảm xúc đang
/// có. Khách đọc ra là app không ghi nhận lần check-in của mình.
///
/// Chỉ ưu tiên `recent.first` thôi thì KHÔNG chữa được ca đó: tình huống vừa
/// chọn hôm ấy (C2-03) mới một lần, dưới ngưỡng, nên vẫn rơi về đúng câu sai.
/// Bộ lọc cảm xúc mới là mắt xích thiếu.
///
/// Dùng lại `kMoodDimensions` của bước Notice (§III) chứ không tự định nghĩa
/// bảng thứ hai: hai chỗ lệch nhau thì app gợi tình huống theo một cụm rồi lại
/// nhận ra theo cụm khác.
///
/// [mood] null — vào Home mà chưa check-in hôm nay — thì không lọc. Thẻ chỉ hiện
/// sau check-in, nên nhánh này chỉ còn phục vụ test và lối vào bất thường.
///
/// Ngưỡng vẫn áp cho mọi nhánh: một lần chưa phải mẫu hình, nên tình huống vừa
/// chọn không được phép chen lên chỉ vì nó mới. Đây là điều giữ thẻ ở đúng chỗ
/// của nó — ghi nhận một điều đã lặp, không phải tường thuật thao tác vừa xong.
///
/// Đọc recentSituationIds, không đọc `wr_pattern_counts` (v2.0 §4.3). Trước bản
/// 2026-07-31, thẻ này nói "Đây là lần thứ 4 bạn gặp tình huống X" trong khi
/// người dùng chỉ mới ghi tình huống đó MỘT lần qua luồng hiện hành — ba cái
/// còn lại là số tích luỹ cũ và số cộng từ màn `/wr/situation` đã bỏ.
SystemNotice? systemNotice({
  required List<String> recent,
  required List<WrSituation> situations,
  Mood? mood,
  int threshold = kSystemNoticeThreshold,
}) {
  final labels = {for (final s in situations) s.code: s.text};

  // Lọc TRƯỚC khi đếm, không phải sau: đếm trên toàn bộ rồi mới bỏ đi những mã
  // ngoài cụm vẫn cho ra đúng con số, nhưng lọc trước giữ hàm này nói đúng một
  // điều — "trong những gì thuộc cảm xúc này, điều nào đang lặp".
  final dims = mood == null ? null : kMoodDimensions[mood];
  final inMood = dims == null
      ? recent
      : () {
          final codes = {
            for (final s in situations)
              // Cụm cảm xúc gồm cả hai nhóm tích cực (P-STEADY/P-ACHIEVE) nên đọc
              // [scaDimension], chỉ bỏ nhóm N (ngoài khung SCA, không lên Hôm nay).
              if (!s.isCareerOrientation && dims.contains(s.scaDimension))
                s.code,
          };
          return [
            for (final code in recent)
              if (codes.contains(code)) code,
          ];
        }();

  final ranked = rankSituations(inMood);

  SystemNotice? build(RepeatedSituation r) => r.count < threshold
      ? null
      : SystemNotice(
          situationCode: r.situationCode,
          situationText: midSentence(
            labels[r.situationCode] ?? r.situationCode,
          ),
          count: r.count,
        );

  if (inMood.isNotEmpty) {
    final latest = ranked.where((r) => r.situationCode == inMood.first);
    final notice = latest.isEmpty ? null : build(latest.first);
    if (notice != null) return notice;
  }

  for (final r in ranked) {
    final notice = build(r);
    if (notice != null) return notice;
  }
  return null;
}

// ---------------------------------------------------------------------------
// "Gợi ý khi …"
// ---------------------------------------------------------------------------

class StorySuggestion {
  const StorySuggestion({
    required this.story,
    required this.minutes,
    required this.alreadyRead,
  });

  final WrStory story;

  /// Ước lượng từ độ dài nội dung thật, không phải con số cố định.
  final int minutes;

  /// Đã có dấu vết đọc trong Career Memory.
  final bool alreadyRead;
}

/// Số phút đọc ước lượng của một story.
int readingMinutes(String content) {
  final words = content.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final minutes = (words.length / kWordsPerMinute).ceil();
  return minutes < 1 ? 1 : minutes;
}

/// Story gợi ý cho hôm nay.
///
/// Thứ tự ưu tiên — mọi bước đều dựa trên dữ liệu của chính người dùng:
///   1. cùng trụ SCA với tình huống đang lặp nhiều nhất
///   2. cùng nhu cầu chủ đạo suy ra từ hành vi
///   3. story đầu tiên chưa đọc
/// Đọc hết rồi thì vẫn gợi lại story hợp nhất, kèm dấu "đã đọc".
StorySuggestion? suggestStory({
  required List<WrStory> stories,
  required List<String> recent,
  required List<WrSituation> situations,
  required List<CareerMemoryEvent> events,
}) {
  if (stories.isEmpty) return null;

  final readIds = <String>{
    for (final e in events)
      if (e.storyId != null) e.storyId!,
  };
  bool unread(WrStory s) => !readIds.contains(s.storyId);

  final notice = systemNotice(
    recent: recent,
    situations: situations,
    threshold: 1,
  );
  final topDimension = notice == null
      ? null
      : situations
            .where((s) => s.code == notice.situationCode)
            .where((s) => !s.isCareerOrientation)
            .map((s) => s.scaDimension)
            .firstOrNull;
  final need = dominantNeedFromBehaviour(recent, situations);

  WrStory? pick;
  if (topDimension != null) {
    pick = stories
        .where((s) => s.scaDimension == topDimension && unread(s))
        .firstOrNull;
  }
  if (pick == null && need != null) {
    pick = stories.where((s) => s.humanNeed == need && unread(s)).firstOrNull;
  }
  pick ??= stories.where(unread).firstOrNull;
  pick ??= stories.first;

  return StorySuggestion(
    story: pick,
    minutes: readingMinutes(pick.storyContent),
    alreadyRead: readIds.contains(pick.storyId),
  );
}

// ---------------------------------------------------------------------------
// "Lần gần nhất bạn thấy như vậy"
// ---------------------------------------------------------------------------

/// Một dòng người dùng tự viết, kèm ngày (giờ Việt Nam, chỉ phần ngày).
typedef LastWrittenLine = ({String text, DateTime date});

/// Dòng chính người dùng đã viết ở lần nhìn lại gần nhất mà hôm đó họ check-in
/// CÙNG cảm xúc [mood] (mockup Sprint 2 `lastEntryForMood`).
///
/// Không phải số liệu hệ thống đếm được: là chữ của chính họ, ở bước kể lại
/// khoảnh khắc (`notes['explore']`). Chip tình huống ở bước 0 là chữ của app,
/// nên không lấy.
///
/// Episode không lưu cảm xúc, nên cảm xúc của một lần nhìn lại là cảm xúc của
/// lần check-in CÙNG NGÀY (giờ Việt Nam). `wr_checkins` mỗi ngày một dòng, đổi
/// cảm xúc trong ngày là ghi đè, nên đây là cảm xúc chốt cuối của ngày đó.
///
/// Bỏ qua các lần nhìn lại của chính hôm nay: khối này nói về "một ngày giống
/// hôm nay", không phải đọc lại điều người dùng vừa viết xong.
///
/// Không có thì trả null — khối biến mất (WXS Orch. Inv.5), không bịa câu mẫu.
LastWrittenLine? lastWrittenForMood({
  required List<ReflectionEpisode> episodes,
  required List<Checkin> checkins,
  required Mood mood,
  required DateTime todayVn,
}) {
  String key(int y, int m, int d) => '$y-$m-$d';
  final moodByDay = <String, Mood>{
    for (final c in checkins)
      key(c.checkinDate.year, c.checkinDate.month, c.checkinDate.day): c.mood,
  };

  final dated = <(DateTime, ReflectionEpisode)>[
    for (final e in episodes)
      if (e.openedAt case final at?)
        (at.toUtc().add(const Duration(hours: 7)), e),
  ]..sort((a, b) => b.$1.compareTo(a.$1));

  for (final (vn, e) in dated) {
    final day = DateTime(vn.year, vn.month, vn.day);
    if (!day.isBefore(todayVn)) continue;
    if (moodByDay[key(day.year, day.month, day.day)] != mood) continue;
    final text = e.notes[ReflectionPattern.explore.dbValue]?.trim();
    if (text == null || text.isEmpty) continue;
    return (text: text, date: day);
  }
  return null;
}
