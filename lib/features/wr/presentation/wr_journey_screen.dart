// Hành trình — Memory Surface (WXS §8.4).
//
// Nguồn chính của dòng thời gian là Reflection Episode: mỗi Episode đã khép
// lại là một đơn vị ý nghĩa hoàn chỉnh (WXS §1.6), có khoảnh khắc, có điều
// nhận ra, có bước nhỏ. Các sự kiện Career Memory khác (thực hành, kỹ năng,
// insight rời) được trộn vào theo thời gian.
//
// Episode đã tự ghi một memory event `reflection_episode` khi khép lại, nên
// khi đọc được Episode thì loại các event đó ra để không đếm hai lần.
//
// Màn này chỉ liệt kê. Bấm vào một lần nhìn lại mới mở màn đọc riêng.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_career_memory_rules.dart';
import '../../../core/logic/wr_chapters.dart';
import '../../../core/logic/wr_dominant_need.dart';
import '../../../core/logic/wr_gap_matrix.dart' show kWrDimensionQuestion;
import '../../../core/logic/wr_reflect_flow.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_practice_v47.dart';
import '../../../core/logic/wr_reflect_v47.dart' show rebuildEpisodeInsight;
import '../../../core/logic/wr_quick_capture.dart';
import '../../../core/logic/wr_repeated_situations.dart'
    show episodesInRepeatWindow;
import '../../../core/logic/wr_skill_formation.dart'
    show kPracticeMaintainedBehavior, splitPracticeTry;
import '../../../core/logic/wr_story_practice.dart' show themeIsAbout;
import '../../../core/logic/wr_thresholds.dart'
    show kWrRepeatWindowDays, kWrThemeNameMin;
import '../../../core/logic/wr_ui_copy.dart' show kWrDimNoun;
import '../../../core/models/wr_content.dart';
import '../../../core/models/wr_episode.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/models/wr_mood_content.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/tab_back_link.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_chip.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_option_row.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_pill_back.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_tile.dart';
import '../growth_providers.dart';
import '../carry_provider.dart';
import '../label_providers.dart';
import '../wr_providers.dart';

/// Số dòng mặc định khi thu gọn bản kể
const int kNarrativeCollapsedLines = 4;

/// Loại mục của "Những gì bạn đã học" (mockup v47): Cột mốc hay Điều đã thử.
enum JourneyLearnedKind { milestone, tried }

/// Loại mảnh ký ức theo bốn loại của script (`TYPE_META`), cộng một loại "khác"
/// cho các mảnh thực hành / ghi chú.
///
/// Nhãn hiển thị ([JourneyEntry.label]) không đủ để phân loại: STORY mang nhãn
/// "Câu chuyện" ở Career Memory nhưng "Phản chiếu" ở phần xem trước của tab
/// Hành trình, và INSIGHT phải khoá với bản miễn phí ở mọi nơi hiện nó.
///
/// [chapter]: chặng đã khép. Chỉ nằm trong Ký ức nghề nghiệp, không cộng vào ô
/// Cột mốc và không mời "Mang về Hôm nay".
enum JourneyEntryKind { story, milestone, theme, insight, chapter, other }

/// Bản ghi hiển thị trên dòng thời gian — Episode hoặc Career Memory event.
class JourneyEntry {
  const JourneyEntry({
    required this.at,
    required this.label,
    required this.title,
    required this.color,
    this.subtitle,
    this.detail,
    this.episodeId,
    this.learned,
    this.kind = JourneyEntryKind.other,
  });

  /// Loại của mảnh, xem [JourneyEntryKind].
  final JourneyEntryKind kind;

  /// INSIGHT chỉ dành cho Premium (script: "INSIGHT … luôn gắn nhãn Premium",
  /// "chỉ hiển thị cho người dùng Premium").
  bool get premiumOnly => kind == JourneyEntryKind.insight;

  final DateTime? at;
  final String label;

  /// Tên gọi ngắn của mảnh — mockup v16 gọi là `title`. Luôn hiện.
  final String title;

  /// Nội dung của mảnh — mockup v16 gọi là `excerpt`. Luôn hiện.
  final String? subtitle;

  /// VÌ SAO mảnh này có mặt ở đây — mockup v16 gọi là `detail`.
  ///
  /// Chỉ hiện khi người dùng bấm mở. Ba loại được sinh THÊM (Cột mốc · Chủ đề ·
  /// Insight) đều do hệ thống tự gắn, nên không nói ra luật thì người dùng mở
  /// Career Memory và thấy những dòng không rõ từ đâu ra.
  final String? detail;

  final Color color;

  /// Có id nghĩa là bấm vào mở được màn đọc riêng.
  final String? episodeId;

  /// Khác null nghĩa là mục này là một điều đã thật sự xảy ra (một bài học,
  /// một lần thử) và hiện cả ở "Những gì bạn đã học" (mockup v47).
  final JourneyLearnedKind? learned;
}

// Free tier KHÔNG xem được mục ký ức nào — quyết định của khách 2026-07-29:
// "Career Memory đầy đủ bị khoá hoàn toàn với tài khoản Free".
//
// Bản trước cho Free xem 10 mục gần nhất rồi mới cắt; giờ dòng thời gian chỉ
// hiện với Premium. Con số tổng vẫn nói ra, vì đó là việc của chính người dùng
// đã làm (cùng loại với "Bạn đã nhìn lại N lần" ở Hiểu mình) — cái bị khoá là
// nội dung từng mảnh ký ức.

/// Mã behavior mà Episode ghi vào Career Memory khi khép lại.
const String kEpisodeBehavior = 'reflection_episode';

/// Câu người dùng viết ở một ghi nhanh chưa đào sâu, null với ghi nhận khác.
String? _quickText(ReflectionEpisode e) {
  if (!isQuickCapture(e) || (e.draftMeaning?.trim().isNotEmpty ?? false)) {
    return null;
  }
  final text = quickCaptureText(e);
  return text.isEmpty ? null : text;
}

/// Câu trích của một Episode trên dòng thời gian, dựng lại theo ngôn ngữ đang
/// bật. Null khi Episode không có gì để trích.
///
/// Ưu tiên bản dựng lại; chỉ khi Episode không có ghi chú `reframe` NÀO và cũng
/// không tra được câu aha thì mới đọc `draft_meaning` — những Episode ghi từ
/// trước lúc tách `notes` ra khỏi bản gộp.
String? _ownInsight(ReflectionEpisode e) {
  if (e.notes[ReflectionPattern.reframe.dbValue]?.trim().isNotEmpty == true) {
    return null;
  }
  final own = e.draftMeaning?.trim();
  return own == null || own.isEmpty ? null : own;
}

String? _episodeExcerpt(ReflectionEpisode e, String? aha) {
  final hasNote =
      e.notes[ReflectionPattern.reframe.dbValue]?.trim().isNotEmpty == true;
  if (hasNote || aha != null) {
    final live = liveMeaning(notes: e.notes, storyAha: aha).trim();
    if (live.isNotEmpty) return live;
  }
  final frozen = e.draftMeaning?.trim();
  return frozen == null || frozen.isEmpty ? null : frozen;
}

/// Dựng dòng thời gian từ Episode + Career Memory event, mới nhất trước.
///
/// Chỉ Episode đã khép lại mới vào Hành trình — WDA Inv.6: chưa có ý nghĩa
/// thì chưa phải ký ức nghề nghiệp.
/// Đọc lại một dòng chữ đã ĐÓNG BĂNG theo ngôn ngữ đang bật.
///
/// [frozen] là `reflection_text` của mảnh ký ức thực hành, ghép sẵn lúc người
/// dùng bấm xong bước. Ba dạng nó có thể mang:
///
///   "‹chủ đề› · ‹bước›"      — xong một bước
///   "‹chủ đề›"                — xong cả chủ đề
///   "‹bước›: ‹lời người dùng›" — điều mình ghi lại
///
/// Chỉ phần TÊN được tra lại; lời người dùng viết giữ nguyên văn.
///
/// Dạng thứ ba không tách được bằng cách cắt ở dấu hai chấm ĐẦU TIÊN: chính tên
/// bước đã chứa dấu hai chấm ("Thử nghiệm: Chủ động hỏi lý do thay đổi"). Nên
/// đi theo chiều ngược lại — thử khớp tên DÀI NHẤT mà đoạn chữ mở đầu bằng nó.
String localizeFrozenPracticeText(String frozen, Map<String, String> labels) {
  if (labels.isEmpty) return frozen;

  String segment(String raw) {
    final s = raw.trim();
    final exact = labels[s];
    if (exact != null) return exact;

    String? bestKey;
    for (final key in labels.keys) {
      if (!s.startsWith('$key: ')) continue;
      if (bestKey == null || key.length > bestKey.length) bestKey = key;
    }
    if (bestKey == null) {
      // Bản ghi trước 05/08: "‹chủ đề› — ‹giai đoạn›" ("Dám lên tiếng — Nhận
      // diện"). Chỉ đổi khi CẢ HAI vế đều là tên — tên bước cũ cũng chứa " — ".
      final dash = s.indexOf(' — ');
      if (dash > 0) {
        final head = labels[s.substring(0, dash)];
        final tail = labels[s.substring(dash + 3)];
        if (head != null && tail != null) return '$head — $tail';
      }
      return raw;
    }
    // Phần sau dấu hai chấm cũng có thể là một TÊN: mảnh duy trì ghi
    // "Duy trì: ‹chủ đề›". Chỉ đổi khi khớp trọn một tên — lời người dùng tự
    // viết thì giữ nguyên.
    final rest = s.substring(bestKey.length + 2);
    return '${labels[bestKey]}: ${labels[rest.trim()] ?? rest}';
  }

  return frozen.split(' · ').map(segment).join(' · ');
}

/// Câu Cột mốc do app tự viết rồi lưu vào `reflection_text` — đóng băng theo
/// ngôn ngữ lúc GHI. Mỗi cặp là (bản Việt, bản Anh) đúng như chỗ ghi.
const _kFrozenMilestoneSentences = [
  // `wr_stance_card.dart` — `_confirmStance`.
  (
    'Bạn xác nhận một tâm thế đang hình thành',
    'You confirmed a stance that is taking shape',
  ),
];

/// Tiền tố của câu Cột mốc ghép với một tên (chủ đề / việc thực hành).
const _kFrozenMilestonePrefixes = [
  // `wr_practice_step_completion.dart` — hết bốn bước của chủ đề.
  ('Hết một vòng: ', 'One full round: '),
  // `wr_user_actions_section.dart` — đủ 5 ngày một việc tự đặt.
  ('Đã hoàn thành 5 ngày thực hành: ', 'Completed 5-day practice: '),
];

/// Câu trả lời cuối chặng (`wr_chapter_read_screen.dart`).
const _kFrozenChapterExcerpts = [
  ('Chuyện đó đã nhẹ đi thật.', 'It really has eased.'),
  ('Mình chỉ thôi để ý tới nó.', 'I just stopped noticing it.'),
];

final _frozenChapterLine = RegExp(
  r'^(?:Chặng|Chapter) (\d+): (?:bạn trả lời câu hỏi cuối chặng|you answered the end-of-chapter question)\. ?(.*)$',
  dotAll: true,
);

/// Đọc lại câu Cột mốc đã ĐÓNG BĂNG theo ngôn ngữ đang bật.
///
/// Cùng bệnh với [localizeFrozenPracticeText]: câu được ghép bằng `tr()` lúc
/// GHI rồi lưu nguyên vào DB, nên ghi lúc đang tiếng Việt thì bật tiếng Anh vẫn
/// đọc ra tiếng Việt (máy thật 16/10: "Bạn xác nhận một tâm thế đang hình
/// thành"). Chỉ nhận đúng những câu app tự viết; Cột mốc người dùng tự viết
/// (màn Tâm thế, "Ghi lại") không khớp mẫu nào nên giữ nguyên văn.
String localizeFrozenMilestoneText(String frozen, Map<String, String> labels) {
  final s = frozen.trim();
  for (final (vi, en) in _kFrozenMilestoneSentences) {
    if (s == vi || s == en) return tr(vi, en);
  }
  for (final (vi, en) in _kFrozenMilestonePrefixes) {
    final prefix = s.startsWith(vi) ? vi : (s.startsWith(en) ? en : null);
    if (prefix == null) continue;
    final name = s.substring(prefix.length);
    return '${tr(vi, en)}${labels[name.trim()] ?? name}';
  }
  final chapter = _frozenChapterLine.firstMatch(s);
  if (chapter != null) {
    final n = chapter.group(1)!;
    var excerpt = chapter.group(2)!.trim();
    for (final (vi, en) in _kFrozenChapterExcerpts) {
      if (excerpt == vi || excerpt == en) excerpt = tr(vi, en);
    }
    return tr(
      'Chặng $n: bạn trả lời câu hỏi cuối chặng. $excerpt',
      'Chapter $n: you answered the end-of-chapter question. $excerpt',
    ).trim();
  }
  return frozen;
}

/// Loại bỏ mọi tiền tố bị cấm trong tiêu đề mục Hành trình (`rules/display.json`
/// → `journey_lists.tieu_de_muc` / JRN-2).
const List<String> _kForbiddenJourneyTitlePrefixes = [
  'Lần nhìn lại: ',
  'Look-back: ',
  'Lần đầu thử một cách khác: ',
  'First time trying a different way: ',
  'Bắt đầu thực hành: ',
  'Start practicing: ',
  'Thử khác đi: ',
  'Try it differently: ',
];

String cleanJourneyTitle(String raw) {
  var result = raw.trim();
  var stripped = true;
  while (stripped) {
    stripped = false;
    for (final prefix in _kForbiddenJourneyTitlePrefixes) {
      if (result.startsWith(prefix)) {
        result = result.substring(prefix.length).trim();
        stripped = true;
      }
    }
  }
  return result;
}

String _themeBirthSubtitle(
  PracticeTheme theme,
  List<WrSituation> situations,
) {
  final sitText = theme.intake?.situation.trim() ?? '';
  if (sitText.isNotEmpty) {
    for (final s in situations) {
      if (themeIsAbout(theme, s)) {
        return tr(
          'Bắt đầu thực hành · Từ ghi nhận của bạn',
          'Start practicing · From your entry',
        );
      }
    }
  }
  final dim = theme.scaDimension;
  if (dim != null && dim.isSca) {
    final noun = kWrDimNoun[dim.dbValue];
    if (noun != null && noun.isNotEmpty) {
      return tr(
        'Bắt đầu thực hành · Từ khoảng trống · $noun',
        'Start practicing · From a gap · $noun',
      );
    }
    return tr(
      'Bắt đầu thực hành · Từ khoảng trống',
      'Start practicing · From a gap',
    );
  }
  if (sitText.isNotEmpty &&
      kWrDimensionQuestion.values.any((q) => q.trim() == sitText)) {
    return tr(
      'Bắt đầu thực hành · Từ khoảng trống',
      'Start practicing · From a gap',
    );
  }
  return tr(
    'Bắt đầu thực hành · Chủ đề bạn tự thêm',
    'Start practicing · Theme you added',
  );
}

List<JourneyEntry> buildJourneyEntries({
  required List<ReflectionEpisode> episodes,
  required List<CareerMemoryEvent> events,
  required Map<String, String> situationLabels,
  Map<String, String> ahaByCode = const {},
  Map<String, String> practiceLabels = const {},
  // Cần CẢ HAI bản ngôn ngữ của nhãn tình huống, nên không dùng lại được
  // [situationLabels] — map đó chỉ giữ bản đang bật. Xem
  // `localizeFrozenInsightText`.
  List<WrSituation> situations = const [],
  // Tên chủ đề thực hành theo ngôn ngữ đang bật, theo `theme_id` — cho Cột mốc
  // và Chủ đề đã gọi tên, không gắn tiền tố bị cấm.
  Map<String, String> themeTitles = const {},
  // Để dựng lại câu Insight v47 đã lưu theo ngôn ngữ đang bật
  // (`rebuildEpisodeInsight`).
  List<WrStory> stories = const [],
  // Các chặng từ [buildChapters]. Chặng đã khép đi vào Ký ức nghề nghiệp
  // (rules/chapters.json → switched); chặng đang mở thì không.
  List<WrChapter> chapters = const [],
  // Các chủ đề thực hành của người dùng để bảo đảm đủ 3 đường sinh chủ đề
  // đều xuất hiện trong "Chủ đề đã gọi tên" kể cả dữ liệu cũ chưa có event.
  List<PracticeTheme> practiceThemes = const [],
  Set<String> rejectedIds = const {},
  DateTime? now,
}) {
  final entries = <JourneyEntry>[];
  final refNow = now ?? DateTime.now();

  // Ghi nhanh đang đào sâu dở vẫn là một câu chuyện đã lưu: bấm "Đào sâu thêm
  // một chút" rồi bỏ dở thì nó không được biến khỏi Hành trình.
  final closed = closedStories([
    for (final e in episodes)
      isQuickCapture(e) ? e.copyWith(state: ExperienceState.integrated) : e,
  ]);

  // Cột mốc là CỜ trên STORY, không phải một mảnh ký ức riêng (changelog 24/08
  // §8.2). Tính ở đây thay vì ghi thêm một hàng: ghi thêm hàng thì mỗi lượt
  // Reflection đầu tiên hoá thành hai mảnh, và con số "bạn đã để lại N mảnh"
  // ngay phía trên lệch khỏi số lần người dùng thật sự ngồi xuống nhìn lại.
  final milestones = milestonesByStoryId(closed);

  for (final e in closed) {
    final milestone = e.id == null ? null : milestones[e.id];
    final situation = e.situationCode != null
        ? situationLabels[e.situationCode]
        : null;
    entries.add(
      JourneyEntry(
        at: e.closedAt ?? e.updatedAt ?? e.openedAt,
        label: milestone == null ? kStoryLabel : kMilestoneLabel,
        // Mockup v16: title là TÊN GỌI của mảnh ("Reflection: Cuộc họp bị ngắt
        // lời"), excerpt mới là nội dung. Bản trước đặt điều-nhận-ra vào title
        // rồi nhét tình huống xuống dưới, nên hai mảnh cùng một tình huống trông
        // không liên quan gì tới nhau trên dòng thời gian.
        kind: milestone == null
            ? JourneyEntryKind.story
            : JourneyEntryKind.milestone,
        // JRN-2 (`rules/display.json` → `journey_lists.tieu_de_muc`): tiêu đề
        // là câu của chính nó, không gắn tiền tố "Lần nhìn lại: ".
        title: situation != null && situation.trim().isNotEmpty
            ? cleanJourneyTitle(
                situation.trim().replaceFirst(RegExp(r'^Tôi vừa '), ''),
              )
            : e.humanMoment.label,
        // Dựng LẠI câu ý nghĩa thay vì đọc `draft_meaning` đã đóng băng.
        //
        // `draft_meaning` được ghi bằng ngôn ngữ đang bật lúc bấm lưu và không bao
        // giờ đổi nữa. Tiêu đề ngay trên nó thì đọc `wr_situations.text_en` nên
        // dịch được — thành ra bật tiếng Anh lên là mỗi dòng trên Hành trình có
        // một nửa tiếng Anh, một nửa tiếng Việt. Đó là chỗ khách chỉ ra 10/09.
        //
        // [liveMeaning] ghép lại từ chữ người dùng (giữ nguyên) và câu aha của
        // story (đọc lại theo ngôn ngữ đang bật). Rơi về `draft_meaning` khi
        // Episode không có ghi chú lẫn story — dữ liệu cũ trước lúc tách notes.
        subtitle:
            // Ghi nhanh chưa đào sâu: chỉ có đúng câu người dùng viết, nên hiện
            // câu đó chứ không hiện câu mẫu của tình huống.
            _quickText(e) ??
            // Câu Insight v47 do app dựng trọn: dựng lại đúng câu người dùng
            // đã giữ, theo ngôn ngữ đang bật.
            (e.draftMeaning == null
                ? null
                : rebuildEpisodeInsight(
                    e.draftMeaning!,
                    episode: e,
                    situations: situations,
                    stories: stories,
                  )) ??
            // Lượt v47 không có ghi chú bước reframe: `draft_meaning` không
            // dựng lại được tức là câu người dùng bấm "Chưa đúng" rồi tự viết.
            // Giữ nguyên chữ của họ, đừng rơi xuống câu aha mẫu.
            _ownInsight(e) ??
            _episodeExcerpt(e, ahaByCode[e.situationCode]) ??
            situation ??
            e.humanMoment.label,
        detail: memoryDetailForStory(
          story: e,
          countThisMonth: needCountThisMonth(e, closed),
          milestoneText: milestone,
        ),
        color: milestone == null ? WrTokens.accentNavy : WrTokens.accentCoral,
        episodeId: e.id,
      ),
    );
  }

  // Theo dõi các chủ đề đã có event `career_theme` để tránh sinh trùng khi
  // bổ sung đủ 3 đường sinh chủ đề (`every_birth_writes_a_journey_entry`).
  final seenThemeIds = <String>{};
  final seenThemeSituationCodes = <String>{};

  // Khi đã đọc được Episode thì bỏ event do chính Episode sinh ra.
  final skipEpisodeEvents = closed.isNotEmpty;
  for (final ev in events) {
    if (skipEpisodeEvents && ev.behavior == kEpisodeBehavior) continue;

    final text = ev.reflectionText?.trim();
    final hasText = text != null && text.isNotEmpty;

    // Mockup v47 + JRN-2: lần đầu thử một bước của chủ đề — tiêu đề là tên
    // chủ đề, không gắn tiền tố "Lần đầu thử một cách khác: ".
    if (ev.behavior == kMilestoneBehavior && ev.themeId != null) {
      final name = cleanJourneyTitle(
        themeTitles[ev.themeId] ?? (hasText ? text : ''),
      );
      entries.add(
        JourneyEntry(
          at: ev.createdAt,
          label: kMilestoneLabel,
          title: name.isEmpty
              ? tr(
                  'Lần đầu thử một cách khác',
                  'First time trying a different way',
                )
              : name,
          subtitle: tr(
            'Bạn đã thử bước đầu tiên của chủ đề này.',
            'You tried the first step of this theme.',
          ),
          color: WrTokens.accentCoral,
          learned: JourneyLearnedKind.milestone,
          kind: JourneyEntryKind.milestone,
        ),
      );
      continue;
    }
    if (ev.behavior == kLearningBehavior) {
      entries.add(
        JourneyEntry(
          at: ev.createdAt,
          label: kMilestoneLabel,
          title: tr(
            'Bạn vừa học được điều hữu ích',
            'You just learned something useful',
          ),
          subtitle: hasText ? text : null,
          color: WrTokens.accentCoral,
          learned: JourneyLearnedKind.milestone,
          kind: JourneyEntryKind.milestone,
        ),
      );
      continue;
    }

    // Chủ đề và Insight có TÊN GỌI riêng, và nội dung do máy sinh ra thì xuống
    // làm excerpt. Mockup v16: "Chủ đề mới xuất hiện: …" / "Pattern được nhận
    // diện". Bản trước đẩy nguyên đoạn văn lên làm tiêu đề, nên thu gọn lại thì
    // dòng thời gian là một cột những đoạn dài không phân biệt được với nhau.
    if (ev.behavior == kThemeBehavior || ev.behavior == kInsightBehavior) {
      final isTheme = ev.behavior == kThemeBehavior;
      final need = ev.humanNeed;
      if (isTheme && ev.themeId != null) {
        seenThemeIds.add(ev.themeId!);
        if (ev.situationCode != null) {
          seenThemeSituationCodes.add(ev.situationCode!);
        }
        final fromReflection =
            hasText &&
                !text.startsWith('Bắt đầu thực hành · ') &&
                !text.startsWith('Start practicing · ')
            ? text
            : '';
        final themeTitle = cleanJourneyTitle(
          themeTitles[ev.themeId] ?? fromReflection,
        );
        final sub =
            hasText &&
                (text.startsWith('Bắt đầu thực hành · ') ||
                    text.startsWith('Start practicing · '))
            ? text
            : (fromReflection.isNotEmpty && fromReflection != themeTitle
                  ? fromReflection
                  : tr(
                      'Bắt đầu thực hành · Chủ đề bạn đang thực hành',
                      'Start practicing · A theme you are practicing',
                    ));
        entries.add(
          JourneyEntry(
            at: ev.createdAt,
            label: eventTypeLabel(ev),
            title: themeTitle.isNotEmpty
                ? themeTitle
                : tr('Một chủ đề mới xuất hiện', 'A new theme appeared'),
            subtitle: sub,
            detail: kNamedThemeDetail,
            color: eventColor(ev),
            kind: JourneyEntryKind.theme,
          ),
        );
        continue;
      }
      if (isTheme && ev.situationCode != null) {
        seenThemeSituationCodes.add(ev.situationCode!);
      }
      entries.add(
        JourneyEntry(
          at: ev.createdAt,
          label: eventTypeLabel(ev),
          title: isTheme
              ? (need != null
                    ? needSeekingLabel(need)
                    : tr('Một chủ đề mới xuất hiện', 'A new theme appeared'))
              // Script `CAREER_MEMORY_ENTRIES`: INSIGHT mang tên gọi cố định
              // "Pattern được nhận diện".
              : tr('Điều đang lặp lại', 'Something that keeps coming back'),
          // Câu này được GHÉP SẴN lúc khép lượt nhìn lại rồi lưu vào
          // `reflection_text`, nên nó mang ngôn ngữ của thời điểm GHI chứ không
          // phải thời điểm đọc — dựng lại theo ngôn ngữ đang bật, cùng cách đã
          // làm cho chữ thực hành ngay bên dưới.
          subtitle: hasText
              ? localizeFrozenInsightText(text, situations: situations)
              : null,
          detail: isTheme ? kThemeDetail : kInsightDetail,
          color: eventColor(ev),
          kind: isTheme ? JourneyEntryKind.theme : JourneyEntryKind.insight,
        ),
      );
      continue;
    }

    // Ba loại mảnh ký ức thực hành mang chữ GHÉP SẴN từ tên chủ đề và tên bước
    // — tra lại theo ngôn ngữ đang bật, xem `localizeFrozenPracticeText`.
    final isPracticeText =
        ev.behavior == 'practice_step_done' ||
        ev.behavior == 'practice_theme_done' ||
        ev.behavior == kPracticeMaintainedBehavior ||
        ev.behavior == kPracticeStepNoteBehavior ||
        // Kỹ năng hình thành lưu đúng TÊN chủ đề.
        ev.behavior == 'skill_certified';
    // Cột mốc không gắn chủ đề (đã xử lý ở trên) và việc tự đặt xong 5 ngày:
    // câu do app viết, xem `localizeFrozenMilestoneText`.
    final isMilestoneText =
        ev.behavior == kMilestoneBehavior ||
        ev.behavior == 'user_action_completed';
    // Lần duy trì có ghi chú: tên chủ đề làm tiêu đề, kết quả và lời kể xuống
    // dòng dưới.
    final practiceTry = ev.behavior == kPracticeMaintainedBehavior && hasText
        ? splitPracticeTry(text)
        : null;
    if (practiceTry?.result != null) {
      entries.add(
        JourneyEntry(
          at: ev.createdAt,
          label: eventTypeLabel(ev),
          title: localizeFrozenPracticeText(practiceTry!.head, practiceLabels),
          subtitle: '${practiceTry.result}: ${practiceTry.note}',
          color: eventColor(ev),
        ),
      );
      continue;
    }

    final shownText = !hasText
        ? text
        : isPracticeText
        ? localizeFrozenPracticeText(text, practiceLabels)
        : isMilestoneText
        ? localizeFrozenMilestoneText(text, practiceLabels)
        : text;

    // Một lần thử: tiêu đề là ‹việc› (bỏ tiền tố "Thực hành: "), phụ đề là
    // tên chủ đề nếu có và khác với tiêu đề — không lặp lại ‹việc›.
    if (ev.behavior == 'practice_step_done' && hasText) {
      final parts = shownText!.split(' · ');
      final action = practiceStepAction(parts.last);
      final themePart = parts.length > 1
          ? parts.sublist(0, parts.length - 1).join(' · ').trim()
          : null;
      entries.add(
        JourneyEntry(
          at: ev.createdAt,
          label: eventTypeLabel(ev),
          title: action,
          subtitle:
              (themePart != null && themePart.isNotEmpty && themePart != action)
              ? themePart
              : null,
          color: eventColor(ev),
          learned: JourneyLearnedKind.tried,
        ),
      );
      continue;
    }

    // Không rơi về chính cái mã: `C2-sit-01` là thuật ngữ nội bộ, không phải
    // thứ để người dùng đọc trên dòng thời gian của đời mình (v1.6 §XII.5).
    final title = ev.situationCode != null
        ? (situationLabels[ev.situationCode] ??
              (hasText ? shownText! : tr('Một lần nhìn lại', 'One look back')))
        : (hasText ? shownText! : emotionLabel(ev.emotion));
    final mood = ev.emotion?.isNotEmpty == true
        ? emotionLabel(ev.emotion)
        : null;
    entries.add(
      JourneyEntry(
        at: ev.createdAt,
        label: eventTypeLabel(ev),
        title: title,
        subtitle: mood == title ? null : mood,
        color: eventColor(ev),
      ),
    );
  }

  // Đường sinh chủ đề 2 & 3 (và chủ đề từ câu chuyện) khi chưa có event
  // `career_theme` riêng: bảo đảm mọi chủ đề người dùng đang thực hành đều có
  // mặt trong "Chủ đề đã gọi tên" với phụ đề "Bắt đầu thực hành · ...".
  final sitByCode = {for (final s in situations) s.code: s};
  for (final t in practiceThemes) {
    if (!t.isUserAdded || seenThemeIds.contains(t.themeId)) continue;
    seenThemeIds.add(t.themeId);
    for (final s in situations) {
      if (themeIsAbout(t, s)) {
        seenThemeSituationCodes.add(s.code);
        break;
      }
    }
    final cleanTitle = cleanJourneyTitle(t.title);
    if (cleanTitle.isEmpty) continue;
    entries.add(
      JourneyEntry(
        at: t.createdAt,
        label: kThemeLabel,
        title: cleanTitle,
        subtitle: _themeBirthSubtitle(t, situations),
        color: WrTokens.accentAquaText,
        kind: JourneyEntryKind.theme,
      ),
    );
  }

  // Đường sinh chủ đề 1: tình huống lặp lại >= kWrThemeNameMin (3) lần trong
  // kWrRepeatWindowDays (30) ngày (bỏ P, N và ghi nhận bị từ chối nhãn).
  final recentWindow = [
    for (final e in episodesInRepeatWindow(closed, now: refNow))
      if (!isRejectedLabelEpisode(e, rejectedIds: rejectedIds)) e,
  ];
  final repeatGroups = <String, List<ReflectionEpisode>>{};
  for (final e in recentWindow) {
    final code = e.situationCode;
    if (code == null || code.isEmpty) continue;
    final sit = sitByCode[code];
    if (sit != null &&
        (sit.isCareerOrientation ||
            sit.groupCode == 'P' ||
            sit.groupCode == 'N' ||
            sit.scaDimension.isPositive)) {
      continue;
    }
    if (sit == null && !situationLabels.containsKey(code)) continue;
    (repeatGroups[code] ??= []).add(e);
  }
  for (final entry in repeatGroups.entries) {
    final code = entry.key;
    final group = entry.value;
    if (group.length < kWrThemeNameMin) continue;
    if (seenThemeSituationCodes.contains(code)) continue;
    final sit = sitByCode[code];
    final rawTitle = sit?.ptitle?.trim().isNotEmpty == true
        ? sit!.ptitle!.trim()
        : (situationLabels[code] ?? code);
    final title = cleanJourneyTitle(rawTitle);
    if (title.isEmpty) continue;
    DateTime? latestAt;
    for (final e in group) {
      final at = e.closedAt ?? e.updatedAt ?? e.openedAt;
      if (at != null && (latestAt == null || at.isAfter(latestAt))) {
        latestAt = at;
      }
    }
    entries.add(
      JourneyEntry(
        at: latestAt,
        label: kThemeLabel,
        title: title,
        subtitle: tr(
          'Bắt đầu thực hành · Chuyện này đã quay lại ít nhất $kWrThemeNameMin lần trong $kWrRepeatWindowDays ngày.',
          'Start practicing · This has come back at least $kWrThemeNameMin times in $kWrRepeatWindowDays days.',
        ),
        detail: kNamedThemeDetail,
        color: WrTokens.accentAquaText,
        kind: JourneyEntryKind.theme,
      ),
    );
  }

  // Chặng đã khép: dựng lúc hiển thị từ chính các lần nhìn lại, giống Cột mốc
  // trên STORY. Không ghi thêm hàng vào `wr_career_memory_events`: chặng là
  // kết quả của luật trên dữ liệu đã có, cùng dữ liệu luôn ra cùng chặng.
  for (final c in chapters) {
    if (c.isOpen) continue;
    entries.add(
      JourneyEntry(
        at: c.end,
        label: kChapterLabel,
        title: tr('${c.label} đã khép lại', '${c.label} has closed'),
        subtitle: '${c.range}. ${c.lead}',
        detail: tr(
          'Một chặng khép lại khi một mảng mới giữ ưu thế qua '
              '$kChapterSwitchConsecutive lần ghi nhận liên tiếp. Chặng sau trở '
              'thành chặng đang mở.',
          'A chapter closes when a new area stays dominant over '
              '$kChapterSwitchConsecutive entries in a row. The next chapter '
              'becomes the open one.',
        ),
        color: WrTokens.accentNavy,
        kind: JourneyEntryKind.chapter,
      ),
    );
  }

  entries.sort((a, b) {
    final av = a.at;
    final bv = b.at;
    if (av == null && bv == null) return 0;
    if (av == null) return 1;
    if (bv == null) return -1;
    return bv.compareTo(av);
  });
  return entries;
}

// ---------------------------------------------------------------------------
// Gom theo tuần trong tháng và ngày trong tuần
// ---------------------------------------------------------------------------

/// Một ngày trên dòng thời gian.
class JourneyDay {
  const JourneyDay({
    required this.date,
    required this.label,
    required this.entries,
  });

  final DateTime date;

  /// "Hôm nay", "Hôm qua", hoặc "Thứ Sáu, 01/08".
  final String label;

  final List<JourneyEntry> entries;
}

/// Một tuần trong tháng, chứa các ngày có mục.
class JourneyWeek {
  const JourneyWeek({
    required this.label,
    required this.days,
    this.isCurrent = false,
  });

  /// "TUẦN 2 · 05–11/08" — số thứ tự để định vị nhanh, khoảng ngày để khỏi
  /// phải nhẩm xem "tuần 2" là những ngày nào.
  final String label;

  final List<JourneyDay> days;

  /// Tuần chứa hôm nay — `g.current` trong mockup v16.
  ///
  /// Đây là ranh giới bản miễn phí đọc được: tuần này mở, những tuần trước khoá.
  final bool isCurrent;
}

/// Một tháng, đã chia tiếp thành tuần và ngày.
class JourneyMonthDetailed {
  const JourneyMonthDetailed({required this.label, required this.weeks});

  final String label;
  final List<JourneyWeek> weeks;
}

List<String> get _kWeekdayVi => [
  tr('Thứ Hai', 'Monday'),
  tr('Thứ Ba', 'Tuesday'),
  tr('Thứ Tư', 'Wednesday'),
  tr('Thứ Năm', 'Thursday'),
  tr('Thứ Sáu', 'Friday'),
  tr('Thứ Bảy', 'Saturday'),
  tr('Chủ Nhật', 'Sunday'),
];

String _dd(int n) => n.toString().padLeft(2, '0');

/// Nửa đêm của [d] theo giờ máy — khoá gom nhóm theo ngày, bỏ phần giờ.
///
/// `created_at`/`closed_at` từ Supabase là UTC: không đổi sang giờ máy thì một
/// mục ghi lúc 5 giờ sáng Thứ Hai ở Việt Nam rơi về Chủ Nhật tuần trước.
DateTime _dayKey(DateTime d) {
  final l = d.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// Thứ Hai của tuần chứa [d]. Tuần bắt đầu từ Thứ Hai theo lịch Việt Nam.
DateTime _mondayOf(DateTime d) =>
    _dayKey(d).subtract(Duration(days: d.toLocal().weekday - DateTime.monday));

/// Gom dòng thời gian theo tháng → tuần → ngày, giữ nguyên thứ tự mới-trước.
///
/// Vì sao chia ba tầng thay vì đổ phẳng theo tháng: một tháng đủ dùng có thể
/// có ba bốn chục mảnh, và khi mọi dòng chỉ mang "01/08" thì không đọc ra được
/// nhịp — hôm nào dày, hôm nào cả tuần không ghi gì. Tách ngày ra thành tiêu đề
/// cũng bỏ được ngày lặp lại trên từng dòng.
///
/// [now] truyền vào chứ không gọi `DateTime.now()` bên trong: nhãn "Hôm nay" /
/// "Hôm qua" phải kiểm được bằng test mà không phụ thuộc lúc chạy.
///
/// Mục không có thời gian dồn vào một tháng "CHƯA RÕ THỜI GIAN" ở cuối, một
/// tuần một ngày không nhãn — vẫn đọc được, và không bịa cho chúng một ngày.
List<JourneyMonthDetailed> groupJourneyByWeekAndDay(
  List<JourneyEntry> entries, {
  required DateTime now,
}) {
  final today = _dayKey(now);
  final yesterday = today.subtract(const Duration(days: 1));

  // Gom theo tháng trước, giữ nguyên thứ tự đã sắp (mới trước).
  final monthOrder = <String>[];
  final byMonth = <String, List<JourneyEntry>>{};
  final undated = <JourneyEntry>[];

  for (final e in entries) {
    final at = e.at?.toLocal();
    if (at == null) {
      undated.add(e);
      continue;
    }
    final key = tr('THÁNG ${at.month}, ${at.year}', '${at.month}/${at.year}');
    if (!byMonth.containsKey(key)) {
      monthOrder.add(key);
      byMonth[key] = [];
    }
    byMonth[key]!.add(e);
  }

  final months = <JourneyMonthDetailed>[];

  for (final monthLabel in monthOrder) {
    final monthEntries = byMonth[monthLabel]!;

    // Trong tháng: gom theo Thứ Hai của tuần, rồi theo ngày.
    final weekOrder = <DateTime>[];
    final byWeek = <DateTime, List<JourneyEntry>>{};
    for (final e in monthEntries) {
      final monday = _mondayOf(e.at!);
      if (!byWeek.containsKey(monday)) {
        weekOrder.add(monday);
        byWeek[monday] = [];
      }
      byWeek[monday]!.add(e);
    }

    // Số thứ tự tuần đếm từ đầu tháng, nên phải xếp tăng dần rồi mới đánh số —
    // danh sách đang là mới-trước.
    final ascending = [...weekOrder]..sort();
    final weekNumber = <DateTime, int>{
      for (var i = 0; i < ascending.length; i++) ascending[i]: i + 1,
    };

    final anyDate = monthEntries.first.at!.toLocal();
    final firstOfMonth = DateTime(anyDate.year, anyDate.month, 1);
    final lastOfMonth = DateTime(anyDate.year, anyDate.month + 1, 0);

    final weeks = <JourneyWeek>[];
    for (final monday in weekOrder) {
      // Tuần đầu và tuần cuối tháng thường bị cắt — hiện khoảng ngày THẬT nằm
      // trong tháng, chứ không phải Thứ Hai của tháng trước.
      final sunday = monday.add(const Duration(days: 6));
      final from = monday.isBefore(firstOfMonth) ? firstOfMonth : monday;
      final to = sunday.isAfter(lastOfMonth) ? lastOfMonth : sunday;
      final range = '${_dd(from.day)}–${_dd(to.day)}/${_dd(from.month)}';

      final dayOrder = <DateTime>[];
      final byDay = <DateTime, List<JourneyEntry>>{};
      for (final e in byWeek[monday]!) {
        final day = _dayKey(e.at!);
        if (!byDay.containsKey(day)) {
          dayOrder.add(day);
          byDay[day] = [];
        }
        byDay[day]!.add(e);
      }

      weeks.add(
        JourneyWeek(
          label: tr(
            'TUẦN ${weekNumber[monday]} · $range',
            'WEEK ${weekNumber[monday]} · $range',
          ),
          isCurrent: monday == _mondayOf(now),
          days: [
            for (final day in dayOrder)
              JourneyDay(
                date: day,
                label: switch (day) {
                  _ when day == today => tr('Hôm nay', 'Today'),
                  _ when day == yesterday => tr('Hôm qua', 'Yesterday'),
                  _ =>
                    '${_kWeekdayVi[day.weekday - 1]}, '
                        '${_dd(day.day)}/${_dd(day.month)}',
                },
                entries: byDay[day]!,
              ),
          ],
        ),
      );
    }

    months.add(JourneyMonthDetailed(label: monthLabel, weeks: weeks));
  }

  if (undated.isNotEmpty) {
    months.add(
      JourneyMonthDetailed(
        label: tr('CHƯA RÕ THỜI GIAN', 'NO DATE'),
        weeks: [
          JourneyWeek(
            label: '',
            days: [JourneyDay(date: DateTime(0), label: '', entries: undated)],
          ),
        ],
      ),
    );
  }

  return months;
}

String emotionLabel(String? emotion) => switch (emotion) {
  'low' || 'tired' || 'can_pin' => tr('Mệt mỏi', 'Drained'),
  'ok' => tr('Ổn', 'Okay'),
  'good' => tr('Vui', 'Good'),
  'stressed' || 'cang_thang' => tr('Căng thẳng', 'Tense'),
  'foggy' || 'chenh_venh' => tr('Mơ hồ', 'Unclear'),
  'outofsync' || 'lech_nhip' => tr('Lệch nhịp', 'Out of sync'),
  'okay' || 'on_ap' => tr('Khá ổn', 'Doing okay'),
  'happy' || 'hao_hung' => tr('Đang vui', 'Feeling good'),
  _ => tr('Ghi chú', 'Note'),
};

/// Bốn nhãn của Career Memory — `TYPE_META` trong mockup v16, §8.1 changelog.
///
/// §8.1 nêu đích danh việc phải sửa: "Đồng bộ nhãn hiển thị: cả hai màn dùng
/// chung nhãn tiếng Việt (Cột mốc / Câu chuyện / Chủ đề / Insight) … thay vì
/// mỗi nơi hiển thị một kiểu".
///
/// `CÂU CHUYỆN` chứ không phải `PHẢN TƯ`: hai chữ cũ không nằm trong bộ nhãn nào
/// của tài liệu, và "phản tư" là từ chuyên môn — người dùng đọc dòng thời gian
/// của chính đời mình không nên phải tra nghĩa.
String get kStoryLabel => tr('CÂU CHUYỆN', 'STORY');
String get kMilestoneLabel => tr('CỘT MỐC', 'MILESTONE');
String get kChapterLabel => tr('CHẶNG ĐÃ KHÉP', 'CLOSED CHAPTER');
String get kThemeLabel => tr('CHỦ ĐỀ', 'THEME');
// "Insight" vào danh sách từ đã bỏ ("Logic đọc hiểu mình" §8, 15/10/2026),
// thay bằng "Phần đọc", dù mockup v77 vẫn ghi Insight.
String get kInsightLabel => tr('PHẦN ĐỌC', 'READING');

/// Nhãn loại của một mốc trên timeline Hành trình.
///
/// v1.6 §9.1 liệt kê bốn nhãn MILESTONE/STORY/THEME/INSIGHT, nhưng đó là tên
/// loại nội bộ. §XII.5 yêu cầu không phơi thuật ngữ nội bộ ra người dùng, nên ở
/// đây dùng tiếng Việt — quyết định đã chốt với owner 2026-07-28.
String eventTypeLabel(CareerMemoryEvent e) {
  if (e.behavior == kEpisodeBehavior) return kStoryLabel;
  // Ba loại được SINH THÊM từ STORY (changelog 24/08 §8.2). Nhãn tiếng Việt
  // đúng như §8.1 đòi: Cột mốc / Chủ đề / Insight, không phải mã viết hoa.
  if (e.behavior == kMilestoneBehavior || e.behavior == kLearningBehavior) {
    return kMilestoneLabel;
  }
  if (e.behavior == kThemeBehavior) return kThemeLabel;
  if (e.behavior == kInsightBehavior) return kInsightLabel;
  if (e.behavior == 'skill_certified') return tr('KỸ NĂNG', 'SKILL');
  if (e.behavior == 'user_action_completed') {
    return tr('TỰ RÈN LUYỆN', 'SELF PRACTICE');
  }
  if (e.behavior == kPracticeStepNoteBehavior) {
    return tr('ĐIỀU MÌNH GHI LẠI', 'WHAT I WROTE DOWN');
  }
  if (e.behavior == 'practice_step_done' ||
      e.behavior == 'practice_theme_done') {
    return tr('THỰC HÀNH', 'PRACTICE');
  }
  if (e.behavior == 'insight') return tr('NHẬN RA', 'NOTICED');
  if (e.behavior == 'decision') return tr('QUYẾT ĐỊNH', 'DECISION');
  if (e.storyId != null) return tr('PHẢN CHIẾU', 'LOOK-BACK');
  if (e.situationCode != null) return tr('TRẢI NGHIỆM', 'EXPERIENCE');
  return tr('GHI CHÚ', 'NOTE');
}

Color eventColor(CareerMemoryEvent e) {
  if (e.behavior == kEpisodeBehavior) return WrTokens.accentNavy;
  // Bốn màu đúng `TYPE_META` của mockup v16: Cột mốc coral · Câu chuyện navy ·
  // Chủ đề aqua · Insight coral.
  if (e.behavior == kMilestoneBehavior || e.behavior == kLearningBehavior) {
    return WrTokens.accentCoral;
  }
  if (e.behavior == kThemeBehavior) return WrTokens.accentAquaText;
  if (e.behavior == kInsightBehavior) return WrTokens.accentCoral;
  if (e.behavior == 'skill_certified') return WrTokens.accentAquaText;
  if (e.behavior == 'user_action_completed') return WrTokens.accentAquaText;
  if (e.behavior == kPracticeStepNoteBehavior) return WrTokens.success;
  if (e.behavior == 'practice_step_done' ||
      e.behavior == 'practice_theme_done') {
    return WrTokens.accentAquaText;
  }
  if (e.behavior == 'insight') return WrTokens.accentNavy;
  if (e.behavior == 'decision') return WrTokens.accentCoral;
  if (e.storyId != null) return WrTokens.success;
  return WrTokens.textMuted;
}

// ---------------------------------------------------------------------------

/// Số mảnh ký ức hiện thẳng ở tab Hành trình.
///
/// Người dùng lâu năm có hàng chục mảnh; đổ hết ra thì tab này thành một cuộn
/// dài vô tận và mọi thứ nằm dưới Career Memory (Cơ hội phát triển, ô hỏi tự
/// do) coi như không ai thấy. Phần còn lại nằm ở màn riêng.
/// BỐN, đúng mockup v16 §8.1: "thẻ xem trước lấy 4 mục gần nhất".
/// Sprint 2 chốt 3 thẻ: kJourneyPreviewCount = 3.
const int kJourneyPreviewCount = 3;

/// Dựng dòng thời gian từ các provider — dùng chung giữa tab Hành trình và màn
/// Career Memory đầy đủ, để hai nơi không bao giờ liệt kê khác nhau.
List<JourneyEntry> watchJourneyEntries(WidgetRef ref) {
  final episodes = ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
  final events = ref.watch(wrMemoryEventsProvider).valueOrNull ?? const [];
  final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
  final stories = ref.watch(wrStoriesProvider).valueOrNull ?? const [];
  final practiceThemes =
      ref.watch(practiceThemesProvider).valueOrNull ?? const <PracticeTheme>[];
  final rejectedIds = ref.watch(wrLabelStateProvider).rejectedIds;
  final validEpisodes = [
    for (final e in episodes)
      if (!isRejectedLabelEpisode(e, rejectedIds: rejectedIds)) e,
  ];
  return buildJourneyEntries(
    episodes: episodes,
    events: events,
    situationLabels: {for (final s in situations) s.code: s.text},
    // `story.ahaMessage` đi qua `trDb` nên map này tự đúng ngôn ngữ đang bật.
    ahaByCode: {
      for (final s in stories)
        if (s.ahaMessage != null) s.storyId: s.ahaMessage!,
    },
    practiceLabels: ref.watch(wrPracticeLabelMapProvider),
    situations: situations,
    stories: stories,
    themeTitles: {
      for (final t in practiceThemes) t.themeId: t.title,
    },
    practiceThemes: practiceThemes,
    rejectedIds: rejectedIds,
    chapters: buildChapters(
      validEpisodes,
      labels: {for (final s in situations) s.code: s.text},
      dimensions: chapterDimensions(situations),
      now: DateTime.now(),
    ),
  );
}

class WrJourneyScreen extends ConsumerWidget {
  const WrJourneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = watchJourneyEntries(ref);
    final storyCount = all
        .where((e) => e.kind == JourneyEntryKind.story)
        .length;
    final milestoneCount = all
        .where((e) => e.kind == JourneyEntryKind.milestone)
        .length;
    final themeCount = all
        .where((e) => e.kind == JourneyEntryKind.theme)
        .length;
    final insightCount = all
        .where((e) => e.kind == JourneyEntryKind.insight)
        .length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        // Padding tường minh: `ListView` không có padding sẽ xoá phần thanh
        // trạng thái khỏi `MediaQuery` của con, ảnh hero hết tràn lên.
        padding: const EdgeInsets.only(bottom: 34),
        children: [
          WrHeroHeader(
            key: const Key('wr_journey_hero'),
            asset: WrHeroArt.grow.asset,
            title: tr('Hành trình', 'Journey'),
            subtitle: tr(
              'Nhìn lại để thấy bạn đã thực sự đi qua những điều gì.',
              'Look back to see what you have truly been through.',
            ),
            trailing: const WrProfileAvatar(),
          ),
          const SizedBox(height: WrHeroHeader.kContentGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const WrTabBackLink(currentTab: WrTab.journey),
                WrTileGrid(
                  tiles: [
                    WrTile(
                      key: const Key('wr_journey_tile_story'),
                      icon: Icons.chat_bubble_outline_rounded,
                      title: tr('Câu chuyện', 'Stories'),
                      description: tr(
                        'Những lần bạn nhìn lại',
                        'The times you looked back',
                      ),
                      badgeCount: storyCount,
                      onTap: () => context.push('/wr/career-memory?type=story'),
                    ),
                    WrTile(
                      key: const Key('wr_journey_tile_milestone'),
                      icon: Icons.flag_outlined,
                      title: tr('Cột mốc', 'Milestones'),
                      description: tr('Điều đã khác đi', 'What has shifted'),
                      badgeCount: milestoneCount,
                      onTap: () =>
                          context.push('/wr/career-memory?type=milestone'),
                    ),
                    WrTile(
                      key: const Key('wr_journey_tile_theme'),
                      icon: Icons.spa_outlined,
                      title: tr('Chủ đề đã gọi tên', 'Named themes'),
                      description: tr(
                        'Điều lặp lại bạn đã đặt tên',
                        'Recurring things you named',
                      ),
                      badgeCount: themeCount,
                      onTap: () => context.push('/wr/career-memory?type=theme'),
                    ),
                    WrTile(
                      key: const Key('wr_journey_tile_insight'),
                      icon: Icons.auto_awesome_outlined,
                      title: tr('Điều đã giữ lại', 'Kept insights'),
                      description: tr(
                        'Giả thuyết bạn đã xác nhận',
                        'Hypotheses you confirmed',
                      ),
                      badgeCount: insightCount,
                      onTap: () =>
                          context.push('/wr/career-memory?type=insight'),
                    ),
                    WrTile(
                      key: const Key('wr_journey_tile_memory'),
                      icon: Icons.schedule_rounded,
                      title: tr('Ký ức nghề nghiệp', 'Career memory'),
                      description: tr(
                        'Toàn bộ ghi nhận nối theo thời gian',
                        'Every entry joined along time',
                      ),
                      badgeCount: all.length,
                      wide: true,
                      onTap: () => context.push('/wr/career-memory'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // ── Diễn biến: Nhìn lại dòng thời gian, theo chặng ─────────
                if (kWrChaptersVisible) ...[
                  const _ChapterJourneyCard(),
                  const SizedBox(height: 16),
                ],

                // ── Tiếp nối ──────────────────────────────────────────────
                _ContinueCard(entries: all),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiêu đề thay thế cho mục bị khoá ở bản Free — cùng chữ với màn Career
/// Memory đầy đủ.
String get kLockedEntryTitle => tr('Nội dung đã khoá', 'Locked');

/// Câu thay cho nội dung mục bị khoá — script `screenCareerMemory`.
String get kLockedEntryBody => tr(
  'Mở khoá Premium để xem toàn bộ ghi nhận này.',
  'Unlock Premium to see this whole entry.',
);

/// Nhãn STORY ở phần xem trước của tab Hành trình — script `screenGrow`.
String get kStoryPreviewLabel => tr('PHẢN CHIẾU', 'LOOK-BACK');

/// Nhãn loại của một mảnh ký ức, kèm thẻ "PREMIUM" với INSIGHT.
class _TypeLabel extends StatelessWidget {
  const _TypeLabel({
    required this.label,
    required this.color,
    required this.premium,
  });

  final String label;
  final Color color;
  final bool premium;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      wrKeepCompounds(label),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: color,
      ),
    );
    if (!premium) return text;
    return Row(
      children: [
        text,
        const SizedBox(width: 6),
        Container(
          key: const Key('wr_journey_insight_premium_tag'),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: WrTokens.ctaBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'PREMIUM',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: WrTokens.ctaFg,
            ),
          ),
        ),
      ],
    );
  }
}

TextStyle get _muted =>
    TextStyle(fontSize: 15, color: WrTokens.textSecondary, height: 1.55);

String _ddmm(DateTime d) {
  final l = d.toLocal();
  return '${_dd(l.day)}/${_dd(l.month)}';
}

String _relativeOrDdmm(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final l = d.toLocal();
  final day = DateTime(l.year, l.month, l.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return tr('Hôm nay', 'Today');
  if (diff == 1) return tr('Hôm qua', 'Yesterday');
  if (diff > 1 && diff < 30) {
    return tr('$diff ngày trước', '$diff days ago');
  }
  return _ddmm(d);
}

// ---------------------------------------------------------------------------
// Diễn biến: Nhìn lại dòng thời gian, theo chặng (gộp hai thẻ cũ, 21/12/2026)
// ---------------------------------------------------------------------------

class _ChapterJourneyCard extends ConsumerWidget {
  const _ChapterJourneyCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodes =
        ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final now = DateTime.now();
    final chapters = buildChapters(
      episodes,
      labels: {for (final s in situations) s.code: s.text},
      dimensions: chapterDimensions(situations),
      now: now,
    );
    final latest = chapters.isEmpty ? null : chapters.last;
    final progress = chapterProgress(
      episodes,
      labels: {for (final s in situations) s.code: s.text},
    );
    // Màn chặng là Premium (khách chốt 22/12/2026): chưa có Premium thì không
    // nói tên chặng hay tên nhóm. Đang tải quyền thì chưa gắn nhãn Premium.
    final entitlement = ref.watch(wrEntitlementProvider);
    final premium =
        entitlement.valueOrNull?.canUseFeature(
          WrPremiumFeature.selfCheckDeepDive,
        ) ??
        false;
    final locked = !premium && (entitlement.hasValue || entitlement.hasError);
    final hasNew = premium && latest != null && latest.isNewAt(now);

    return WrCard(
      key: const Key('wr_journey_chapters_card'),
      onTap: () => context.push('/wr/chapters'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              WrEyebrow(tr('Diễn biến', 'Timeline')),
              if (hasNew || locked)
                Container(
                  key: Key(
                    locked
                        ? 'wr_journey_chapters_premium'
                        : 'wr_journey_chapters_new',
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: WrTokens.ctaBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    locked
                        ? 'Premium'
                        : wrKeepCompounds(tr('Có chặng mới', 'New chapter')),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: WrTokens.ctaFg,
                    ),
                  ),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: WrTokens.textMuted,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(
              tr('Nhìn lại dòng thời gian', 'Looking back along the timeline'),
            ),
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(
              // Nói chặng của người dùng là gì, không giải thích cơ chế (L-44).
              !premium
                  ? tr(
                      'Những điều bạn chú ý đang dịch chuyển qua từng chặng.',
                      'How what you notice shifts from chapter to chapter.',
                    )
                  : latest != null
                  ? [
                      latest.label,
                      if (chapterGroupName(latest) case final g?) g,
                      tr(
                        '${latest.entries} ghi nhận',
                        '${latest.entries} entries',
                      ),
                    ].join(' · ')
                  : progress.entries == 0
                  ? tr(
                      'Mở ra khi bạn có đủ ghi nhận',
                      'Opens once you have enough entries',
                    )
                  : tr(
                      'Đang tích luỹ · ${progress.entries} trên $kChapterMinEntries ghi nhận',
                      'Building up · ${progress.entries} of $kChapterMinEntries entries',
                    ),
            ),
            style: _muted,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tiếp nối (ảnh 28)
// ---------------------------------------------------------------------------

class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.entries});

  final List<JourneyEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return WrCard(
      key: const Key('wr_journey_continue_card'),
      padding: EdgeInsets.zero,
      onTap: () => _openPickCarrySheet(context, ref, entries),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WrEyebrow(tr('Tiếp nối', 'Carry forward')),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(right: 48),
                  child: Text(
                    wrKeepCompounds(
                      tr(
                        'Chọn một điều từ hành trình để mang theo vào những ngày tới.',
                        'Pick one thing from your journey to carry into the days ahead.',
                      ),
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      color: WrTokens.textPrimary,
                      height: 1.55,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  wrKeepCompounds(
                    tr(
                      'Điều bạn muốn nhìn lại →',
                      'Something to carry forward →',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.accentNavy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Mang [text] về Hôm nay: thành thẻ ở "Dành cho hôm nay", rồi về tab đó.
void carryToToday(BuildContext context, WidgetRef ref, String text) {
  ref.read(wrCarryProvider.notifier).carry(text);
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text(
        wrKeepCompounds(tr('Đã mang về Hôm nay', 'Brought back to Today')),
      ),
    ),
  );
  context.go('/home');
}

void _openPickCarrySheet(
  BuildContext context,
  WidgetRef ref,
  List<JourneyEntry> entries,
) {
  final candidates = entries
      .where(
        (e) =>
            e.kind != JourneyEntryKind.story &&
            e.kind != JourneyEntryKind.chapter,
      )
      .take(5)
      .toList();
  final items = candidates.isNotEmpty ? candidates : entries.take(5).toList();

  showWrSheet<void>(
    context: context,
    label: tr('Mang về Hôm nay', 'Carry to Today'),
    closeLabel: tr('Đóng', 'Close'),
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(
              tr(
                'Điều nào bạn muốn nhớ trong tuần này?',
                'What would you like to remember this week?',
              ),
            ),
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            WrEmptyCard(
              body: tr(
                'Chưa có ghi nhận nào để mang theo. Hãy ghi lại một câu chuyện hoặc cột mốc trước nhé.',
                'No entries to carry forward yet. Log a story or milestone first.',
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              WrOptionRow(
                title: items[i].title,
                subtitle: items[i].at != null
                    ? '${items[i].label} · ${_relativeOrDdmm(items[i].at!)}'
                    : items[i].label,
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  if (!context.mounted) return;
                  carryToToday(context, ref, items[i].title);
                },
              ),
            ],
        ],
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Bộ lọc theo loại
// ---------------------------------------------------------------------------

/// Một loại mục có mặt trong danh sách, kèm số lượng.
class JourneyFacet {
  const JourneyFacet({required this.label, required this.count});

  final String label;
  final int count;
}

/// Các loại thật sự có trong [entries], nhiều trước.
///
/// Dựng từ chính dữ liệu chứ không liệt kê cứng 9 nhãn của [eventTypeLabel]:
/// một cái chip "KỸ NĂNG (0)" chỉ để đó cho người dùng bấm vào rồi thấy trang
/// trống là một lời hứa suông.
///
/// Loại bằng điểm nhau xếp theo bảng chữ cái, để thứ tự chip không nhảy giữa
/// hai lần mở màn.
List<JourneyFacet> journeyTypeFacets(List<JourneyEntry> entries) {
  final tally = <String, int>{};
  for (final e in entries) {
    tally[e.label] = (tally[e.label] ?? 0) + 1;
  }
  final facets =
      tally.entries
          .map((e) => JourneyFacet(label: e.key, count: e.value))
          .toList()
        ..sort((a, b) {
          final byCount = b.count.compareTo(a.count);
          return byCount != 0 ? byCount : a.label.compareTo(b.label);
        });
  return facets;
}

/// Lọc theo loại. [type] null nghĩa là không lọc.
List<JourneyEntry> filterJourneyByType(
  List<JourneyEntry> entries,
  String? type,
) {
  if (type == null) return entries;
  return entries.where((e) => e.label == type).toList();
}

/// Dựng danh sách Career Memory: mỗi tuần một tiêu đề, mỗi mục một thẻ riêng.
///
/// Script `screenCareerMemory`: nhãn tuần (chữ nhỏ) + nhãn ngày (h2), rồi các
/// thẻ `card card-pad` có chấm màu 8px. Không còn tầng "THÁNG X" ở trên — tuần
/// đã mang khoảng ngày kèm tháng ("TUẦN 2 · 05–11/08").
///
/// Trả về một danh sách phẳng để nhét thẳng vào `children` của WrDetailScaffold.
///
/// [lockOlderWeeks]: bản miễn phí chỉ đọc được tuần này (script: `const locked
/// = !g.current && !state.isPremium`). INSIGHT thì khoá với bản miễn phí ở MỌI
/// tuần ([JourneyEntry.premiumOnly]).
List<Widget> buildJourneyTimeline(
  BuildContext context,
  List<JourneyMonthDetailed> months, {
  bool lockOlderWeeks = false,
  bool showTypeLabel = true,
}) {
  final out = <Widget>[];
  for (final month in months) {
    for (final week in month.weeks) {
      // Mục không rõ ngày không có nhãn tuần — dùng nhãn "tháng" của nó
      // ("CHƯA RÕ THỜI GIAN") làm tiêu đề.
      final weekLabel = week.label.isNotEmpty ? week.label : month.label;
      out.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            wrKeepCompounds(weekLabel),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: WrTokens.textMuted,
            ),
          ),
        ),
      );

      final weekLocked = lockOlderWeeks && !week.isCurrent;
      for (final day in week.days) {
        if (day.label.isNotEmpty) {
          out.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                wrKeepCompounds(day.label),
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.textTitle,
                ),
              ),
            ),
          );
        }
        final cappedEntries = day.entries;
        out.add(
          _TimelineGroupList(
            key: ValueKey('wr_timeline_group_${weekLabel}_${day.date.toIso8601String()}'),
            entries: cappedEntries,
            isLocked: (e) => weekLocked || (lockOlderWeeks && e.premiumOnly),
            showDate: false,
            showTypeLabel: showTypeLabel,
          ),
        );
      }
      out.add(const SizedBox(height: 14));
    }
  }
  return out;
}

JourneyEntryKind? _parseJourneyKind(String? raw) => switch (raw) {
  'story' => JourneyEntryKind.story,
  'milestone' => JourneyEntryKind.milestone,
  'theme' => JourneyEntryKind.theme,
  'insight' => JourneyEntryKind.insight,
  _ => null,
};

({String title, String subtitle}) _categoryCopy(JourneyEntryKind? kind) =>
    switch (kind) {
      JourneyEntryKind.story => (
        title: tr('Câu chuyện', 'Stories'),
        subtitle: tr(
          'Những lần bạn đã nhìn lại.',
          'The times you have looked back.',
        ),
      ),
      JourneyEntryKind.milestone => (
        title: tr('Cột mốc', 'Milestones'),
        subtitle: tr('Những điều đã khác đi.', 'What has shifted.'),
      ),
      JourneyEntryKind.theme => (
        title: tr('Chủ đề đã gọi tên', 'Named themes'),
        subtitle: tr(
          'Những điều lặp lại bạn đã đặt tên.',
          'Recurring things you named.',
        ),
      ),
      JourneyEntryKind.insight => (
        title: tr('Điều đã giữ lại', 'Kept insights'),
        subtitle: tr(
          'Giả thuyết bạn đã xác nhận.',
          'Hypotheses you confirmed.',
        ),
      ),
      JourneyEntryKind.chapter || JourneyEntryKind.other || null => (
        title: tr('Ký ức nghề nghiệp', 'Career memory'),
        subtitle: tr(
          'Toàn bộ ghi nhận nối theo thời gian.',
          'All entries connected over time.',
        ),
      ),
    };

// ---------------------------------------------------------------------------
// Career Memory & 4 danh sách theo loại (ảnh 29, 30, 31)
// ---------------------------------------------------------------------------

class WrCareerMemoryScreen extends ConsumerStatefulWidget {
  const WrCareerMemoryScreen({super.key, this.initialType});

  /// `'story'`, `'milestone'`, `'theme'`, `'insight'`, hoặc `null` cho toàn bộ
  /// Ký ức nghề nghiệp.
  final String? initialType;

  @override
  ConsumerState<WrCareerMemoryScreen> createState() =>
      _WrCareerMemoryScreenState();
}

class _WrCareerMemoryScreenState extends ConsumerState<WrCareerMemoryScreen> {
  /// Loại đang lọc (khi xem toàn bộ Ký ức nghề nghiệp). null = xem tất cả.
  String? _type;
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<JourneyEntry> _applySearch(List<JourneyEntry> input) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return input;
    return input.where((e) {
      final hay = '${e.title} ${e.subtitle ?? ''}'.toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final all = watchJourneyEntries(ref);
    final locked = !entitlement.isPremium;
    final kind = _parseJourneyKind(widget.initialType);
    final copy = _categoryCopy(kind);
    final top = MediaQuery.paddingOf(context).top;

    // Lọc cố định theo 1 trong 4 loại từ lưới tab Hành trình (ảnh 29, 30).
    if (kind != null) {
      final ofKind = all.where((e) => e.kind == kind).toList();
      final shown = _applySearch(ofKind);
      final now = DateTime.now();
      final currentMonday = _mondayOf(now);
      bool isEntryLocked(JourneyEntry e) {
        if (!locked) return false;
        if (e.premiumOnly) return true;
        final at = e.at;
        if (at == null) return true;
        return _mondayOf(at) != currentMonday;
      }

      final visibleEntries = locked
          ? shown.where((e) => !isEntryLocked(e) || e.premiumOnly).toList()
          : shown;
      final olderCount = locked
          ? shown.where((e) => !e.premiumOnly && isEntryLocked(e)).length
          : 0;
      final hasLocked =
          locked && (olderCount > 0 || shown.any((e) => e.premiumOnly));

      return Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            _JourneyCompactHero(
              title: copy.title,
              subtitle: copy.subtitle,
              topInset: top,
            ),
            const SizedBox(height: WrHeroHeader.kContentGap),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (ofKind.isEmpty)
                    WrEmptyCard(
                      key: const Key('wr_career_memory_empty'),
                      body: tr(
                        'Chưa có gì ở mục này.',
                        'Nothing in this section yet.',
                      ),
                    )
                  else ...[
                    _JourneySearchField(
                      controller: _searchController,
                      hint: tr('Tìm theo từ khoá', 'Search by keyword'),
                      onChanged: (v) => setState(() => _query = v),
                      onClear: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
                    const SizedBox(height: 16),
                    if (shown.isEmpty)
                      WrEmptyCard(
                        key: const Key('wr_career_memory_filter_empty'),
                        body: tr(
                          'Không tìm thấy ghi nhận phù hợp.',
                          'No matching entries found.',
                        ),
                      )
                    else ...[
                      if (visibleEntries.isNotEmpty)
                        _TimelineGroupList(
                          key: ValueKey('wr_filtered_group_${kind.name}'),
                          entries: visibleEntries,
                          isLocked: isEntryLocked,
                          showDate: true,
                          showTypeLabel: false,
                        ),
                      if (hasLocked && olderCount > 0) ...[
                        const SizedBox(height: 14),
                        _OlderWeeksLockCard(olderCount: olderCount),
                      ],
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Toàn bộ Ký ức nghề nghiệp (ảnh 31).
    final facets = journeyTypeFacets(all);
    final byType = filterJourneyByType(all, _type);
    final shown = _applySearch(byType);

    final now = DateTime.now();
    final grouped = groupJourneyByWeekAndDay(shown, now: now);
    final olderCount = locked
        ? grouped
              .expand((m) => m.weeks)
              .where((w) => !w.isCurrent)
              .expand((w) => w.days)
              .expand((d) => d.entries)
              .length
        : 0;
    final currentGrouped = locked
        ? [
            for (final m in grouped)
              if (m.weeks.any((w) => w.isCurrent))
                JourneyMonthDetailed(
                  label: m.label,
                  weeks: m.weeks.where((w) => w.isCurrent).toList(),
                ),
          ]
        : grouped;
    final hasLocked =
        locked && (olderCount > 0 || shown.any((e) => e.premiumOnly));

    final summaryText = all.isEmpty
        ? null
        : _type == null
        ? tr(
            'Bạn đã để lại ${all.length} ghi nhận trên hành trình sự nghiệp.',
            'You have left ${all.length} entries on your career journey.',
          )
        : tr(
            '${shown.length} ghi nhận · ${_type!.toLowerCase()}',
            '${shown.length} entries · ${_type!.toLowerCase()}',
          );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          _JourneyCompactHero(
            title: copy.title,
            subtitle: copy.subtitle,
            topInset: top,
          ),
          const SizedBox(height: WrHeroHeader.kContentGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (all.isEmpty)
                  WrEmptyCard(
                    key: const Key('wr_career_memory_empty'),
                    body: tr(
                      'Nhật ký sự nghiệp của bạn chưa có ghi nhận nào. Hãy bắt đầu '
                          'một lần nhìn lại để lưu giữ những dấu ấn của riêng bạn.',
                      'Your career journal has nothing in it yet. Start a look back '
                          'to keep the marks that are yours.',
                    ),
                  )
                else ...[
                  _JourneySearchField(
                    controller: _searchController,
                    hint: tr('Tìm theo từ khoá', 'Search by keyword'),
                    onChanged: (v) => setState(() => _query = v),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  ),
                  if (summaryText != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      wrKeepCompounds(summaryText),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: WrTokens.textSecondary,
                      ),
                    ),
                  ],
                  // Một loại duy nhất thì không có gì để lọc.
                  if (facets.length > 1) ...[
                    const SizedBox(height: 12),
                    _TypeFilterBar(
                      facets: facets,
                      total: all.length,
                      selected: _type,
                      onSelect: (t) => setState(() => _type = t),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (shown.isEmpty)
                    WrEmptyCard(
                      key: const Key('wr_career_memory_filter_empty'),
                      body: _query.trim().isNotEmpty
                          ? tr(
                              'Không tìm thấy ghi nhận phù hợp.',
                              'No matching entries found.',
                            )
                          : tr(
                              'Không có ghi nhận nào thuộc loại này.',
                              'No entries of this type.',
                            ),
                    )
                  else ...[
                    ...buildJourneyTimeline(
                      context,
                      currentGrouped,
                      lockOlderWeeks: locked,
                      showTypeLabel: _type == null,
                    ),
                    if (hasLocked) ...[
                      if (olderCount > 0) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            wrKeepCompounds(tr('Trước đó', 'Earlier')),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: WrTokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                      _OlderWeeksLockCard(olderCount: olderCount),
                    ] else if (!locked) ...[
                      const SizedBox(height: 8),
                      Text(
                        wrKeepCompounds(
                          tr(
                            'Đã hiện ${shown.length}/${all.length} ghi nhận gần nhất.',
                            'Showing the ${shown.length} most recent of ${all.length}.',
                          ),
                        ),
                        key: const Key('wr_career_memory_shown_count'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: WrTokens.textMuted,
                        ),
                      ),
                    ],
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JourneyCompactHero extends StatelessWidget {
  const _JourneyCompactHero({
    required this.title,
    required this.subtitle,
    required this.topInset,
  });

  final String title;
  final String subtitle;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        WrHeroHeader.compact(
          art: WrHeroArt.grow,
          title: title,
          subtitle: subtitle,
        ),
        Positioned(
          top: topInset + 8,
          left: 16,
          right: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: WrPillBack(
                  key: const Key('wr_detail_back'),
                  label: tr('Hành trình', 'Journey'),
                  onTap: () => context.pop(),
                ),
              ),
              const SizedBox(width: 12),
              const WrProfileAvatar(),
            ],
          ),
        ),
      ],
    );
  }
}

class _JourneySearchField extends StatelessWidget {
  const _JourneySearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: TextStyle(fontSize: 15, color: WrTokens.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 15, color: WrTokens.textMuted),
        filled: true,
        fillColor: WrTokens.bgSubtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: WrTokens.textMuted,
                ),
                onPressed: onClear,
              )
            : null,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: WrTokens.borderControl),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: WrTokens.accentNavy, width: 1.5),
        ),
      ),
    );
  }
}

class _OlderWeeksLockCard extends StatelessWidget {
  const _OlderWeeksLockCard({required this.olderCount});

  final int olderCount;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      key: const Key('wr_career_memory_lock'),
      onTap: () => context.push('/wr/paywall?trigger=career_memory'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  wrKeepCompounds(
                    olderCount > 0
                        ? tr(
                            'Còn $olderCount ghi nhận trước đó trong hành trình của bạn.',
                            '$olderCount earlier entries in your journey.',
                          )
                        : tr(
                            'Mở toàn bộ Ký ức nghề nghiệp.',
                            'Open all of your Career memory.',
                          ),
                  ),
                  style: _muted,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: WrTokens.bgSubtle,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Premium',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            key: const Key('wr_career_memory_unlock'),
            behavior: HitTestBehavior.opaque,
            onTap: () => context.push('/wr/paywall?trigger=career_memory'),
            child: Text(
              wrKeepCompounds(
                tr(
                  'Mở toàn bộ Ký ức nghề nghiệp →',
                  'Open all of your Career memory →',
                ),
              ),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: WrTokens.accentNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Danh sách dòng thời gian có chấm màu + đường kẻ dọc, giới hạn 5 mục với
/// [WrCappedList] theo `rules/display.json` → `list_rule`.
class _TimelineGroupList extends StatefulWidget {
  const _TimelineGroupList({
    super.key,
    required this.entries,
    required this.isLocked,
    required this.showDate,
    this.showTypeLabel = true,
  });

  final List<JourneyEntry> entries;
  final bool Function(JourneyEntry) isLocked;
  final bool showDate;
  final bool showTypeLabel;

  @override
  State<_TimelineGroupList> createState() => _TimelineGroupListState();
}

class _TimelineGroupListState extends State<_TimelineGroupList> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final shown = _expanded || widget.entries.length <= kWrListMax
        ? widget.entries
        : widget.entries.take(kWrListMax).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            if (shown.length > 1)
              Positioned(
                left: 4.5,
                top: 24,
                bottom: 28,
                child: Container(width: 1.5, color: WrTokens.divider),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in shown)
                  _TimelineEntryItem(
                    entry: entry,
                    locked: widget.isLocked(entry),
                    showDate: widget.showDate,
                    showTypeLabel: widget.showTypeLabel,
                  ),
              ],
            ),
          ],
        ),
        if (widget.entries.length > kWrListMax) ...[
          const SizedBox(height: 4),
          WrListMoreButton(
            totalCount: widget.entries.length,
            expanded: _expanded,
            onToggle: () => setState(() => _expanded = !_expanded),
            noun: 'ghi nhận',
            nounEn: 'entries',
          ),
        ],
      ],
    );
  }
}

class _TimelineEntryItem extends StatelessWidget {
  const _TimelineEntryItem({
    required this.entry,
    required this.locked,
    required this.showDate,
    this.showTypeLabel = true,
  });

  final JourneyEntry entry;
  final bool locked;
  final bool showDate;
  final bool showTypeLabel;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 1,
          top: 20,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: entry.color,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: _EntryRow(
            entry: entry,
            locked: locked,
            showDate: showDate,
            showTypeLabel: showTypeLabel,
            onTap: entry.episodeId == null
                ? null
                : () => context.push('/wr/episode/${entry.episodeId}'),
          ),
        ),
      ],
    );
  }
}

/// Hàng chip lọc theo loại, cuộn ngang.
class _TypeFilterBar extends StatelessWidget {
  const _TypeFilterBar({
    required this.facets,
    required this.total,
    required this.selected,
    required this.onSelect,
  });

  final List<JourneyFacet> facets;
  final int total;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        key: const Key('wr_career_memory_filter_bar'),
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: WrChip(
              key: Key('wr_career_memory_filter_${tr('Tất cả', 'All')}'),
              label: '${tr('Tất cả', 'All')} $total',
              selected: selected == null,
              onTap: () => onSelect(null),
            ),
          ),
          for (final f in facets)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: WrChip(
                key: Key('wr_career_memory_filter_${f.label}'),
                // Nhãn loại viết hoa trên thẻ; trong hàng lọc thì viết như "Tất cả".
                label:
                    '${f.label[0]}${f.label.substring(1).toLowerCase()} ${f.count}',
                selected: selected == f.label,
                onTap: () => onSelect(selected == f.label ? null : f.label),
              ),
            ),
        ],
      ),
    );
  }
}

/// Một mảnh ký ức trong Career Memory — thẻ `WrCard` chuẩn bo 18, thu gọn 2
/// dòng trích, bấm mở ra chi tiết ("vì sao mảnh này có mặt") và nút Xem chi tiết.
class _EntryRow extends StatefulWidget {
  const _EntryRow({
    required this.entry,
    this.onTap,
    this.locked = false,
    this.showDate = false,
    this.showTypeLabel = true,
  });

  final JourneyEntry entry;

  /// Mở màn đọc riêng của mốc này. Null khi mốc không có màn riêng.
  final VoidCallback? onTap;

  /// Mảnh nằm ngoài phần bản miễn phí đọc được.
  final bool locked;

  final bool showDate;
  final bool showTypeLabel;

  @override
  State<_EntryRow> createState() => _EntryRowState();
}

class _EntryRowState extends State<_EntryRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final locked = widget.locked;
    final onTap = locked ? null : widget.onTap;
    final excerpt = entry.subtitle?.trim();
    final hasExcerpt =
        excerpt != null && excerpt.isNotEmpty && excerpt != entry.title;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: locked ? 0.55 : 1,
        child: WrCard(
          onTap: locked
              ? (entry.premiumOnly
                    ? () => context.push('/wr/paywall?trigger=ai_insight')
                    : null)
              : () => setState(() => _open = !_open),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // JRN-1 (`rules/display.json` → `journey_lists.nhan_loai_tren_the`):
                // Danh sách đã lọc theo 1 loại chỉ hiện ngày, không nhắc lại tên loại.
                if (widget.showTypeLabel ||
                    (widget.showDate && entry.at != null) ||
                    (locked && entry.premiumOnly)) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (widget.showTypeLabel)
                        Expanded(
                          child: _TypeLabel(
                            label: entry.label.toUpperCase(),
                            color: entry.color,
                            premium: entry.premiumOnly,
                          ),
                        )
                      else ...[
                        if (widget.showDate && entry.at != null)
                          Text(
                            wrKeepCompounds(_relativeOrDdmm(entry.at!)),
                            style: TextStyle(
                              fontSize: 13,
                              color: WrTokens.textMuted,
                            ),
                          ),
                        const Spacer(),
                        if (locked && entry.premiumOnly)
                          Container(
                            key: const Key('wr_journey_insight_premium_tag'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: WrTokens.ctaBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'PREMIUM',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                                color: WrTokens.ctaFg,
                              ),
                            ),
                          ),
                      ],
                      if (widget.showTypeLabel &&
                          widget.showDate &&
                          entry.at != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          wrKeepCompounds(_relativeOrDdmm(entry.at!)),
                          style: TextStyle(
                            fontSize: 13,
                            color: WrTokens.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  wrKeepCompounds(locked ? kLockedEntryTitle : entry.title),
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                    height: 1.35,
                  ),
                ),
                if (locked) ...[
                  const SizedBox(height: 4),
                  WrParagraph(
                    kLockedEntryBody,
                    style: TextStyle(
                      fontSize: 14.5,
                      color: WrTokens.textSecondary,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.start,
                  ),
                ] else if (hasExcerpt) ...[
                  const SizedBox(height: 4),
                  Text(
                    wrKeepCompounds(excerpt),
                    maxLines: _open ? null : 2,
                    overflow: _open
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      color: WrTokens.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
                if (_open && !locked) ...[
                  if (entry.detail != null &&
                      entry.detail!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Divider(height: 1, color: WrTokens.divider),
                    const SizedBox(height: 10),
                    WrParagraph(
                      entry.detail!,
                      key: const Key('wr_journey_entry_detail'),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: WrTokens.textSecondary,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.start,
                    ),
                  ],
                  if (onTap != null) ...[
                    const SizedBox(height: 10),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            wrKeepCompounds(tr('Xem chi tiết', 'See details')),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: WrTokens.accentNavy,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: WrTokens.accentNavy,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
