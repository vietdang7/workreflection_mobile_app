// Thư viện cảm xúc, dựng theo mockup v574 (`library`) và mục D6 của tài liệu
// chỉnh sửa 18/12/2026: danh sách sáu cảm xúc, mỗi cảm xúc mở một màn có một bài
// đọc và một bài nghe. Các bài còn lại của nhóm nằm sau nút "Xem thêm".
//
// `/wr/mood-library` là danh sách, `?mood=stress` là màn của một cảm xúc.
//
// §8.3: MIỄN PHÍ toàn bộ, không phân lớp Free/Paid.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/models/checkin.dart';
import '../../../core/models/wr_mood_content.dart';
import '../../../core/theme/wr_text.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_pill_back.dart';
import '../mood_content_providers.dart';
import 'flow/wr_quick_capture_sheet.dart';
import 'wr_mood_visuals.dart';

/// Thứ tự cố định, khớp sáu ô check-in ở Home (`kCheckinOptions`).
const List<Mood> kMoodLibraryOrder = Mood.values;

/// Khoảng từ đáy nút quay lại tới khối chữ đầu tiên ở màn Thư viện và màn đọc:
/// chữ bắt đầu ngay dưới dải ảnh cao 112.
const double kWrBandContentGap = 52;

/// "2 phút đọc" / "3 phút nghe": chữ thời lượng đã nói rõ đọc hay nghe, không
/// lặp thêm "Nghe ·" phía trước (L-28, 18/12/2026).
String moodContentMeta(MoodContent c) => c.durationLabel;

/// Mở một bài từ Thư viện. `from=library` để nút "Xong, đọc bài khác" ở màn
/// đọc chỉ cần lùi về đây.
void openMoodContent(BuildContext context, MoodContent item) =>
    context.push('/wr/mood-content/${item.id}?from=library');

class WrMoodLibraryScreen extends StatelessWidget {
  const WrMoodLibraryScreen({
    super.key,
    this.initialMood,
    this.fromList = false,
  });

  /// Null là danh sách sáu cảm xúc, có giá trị là màn của cảm xúc đó.
  final Mood? initialMood;

  /// Mở từ danh sách thì lùi một bước; mở thẳng từ nơi khác thì nút quay lại
  /// thay màn này bằng danh sách.
  final bool fromList;

  @override
  Widget build(BuildContext context) {
    final mood = initialMood;
    return mood == null
        ? const _MoodListPage()
        : _MoodPage(mood: mood, fromList: fromList);
  }
}

/// Khung chung: dải ảnh, nút quay lại, tiêu đề, nội dung cuộn.
class _LibraryFrame extends StatelessWidget {
  const _LibraryFrame({
    required this.bandMood,
    required this.backLabel,
    required this.onBack,
    required this.title,
    required this.children,
  });

  final String bandMood;
  final String backLabel;
  final VoidCallback onBack;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: WrReflectBand(mood: bandMood),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              // Cộng phần thanh điều hướng hệ thống: thiếu nó thì mục cuối nằm
              // dưới thanh Android dù đã cuộn hết (máy thật 10/10).
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: WrPillBack(
                    key: const Key('wr_mood_library_back'),
                    label: backLabel,
                    onTap: onBack,
                  ),
                ),
                const SizedBox(height: kWrBandContentGap + 14),
                Text(
                  wrKeepCompounds(title),
                  key: const Key('wr_mood_library_title'),
                  style: TextStyle(
                    fontFamily: WrText.serifFamily,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle get _sub =>
    TextStyle(fontSize: 15, color: WrTokens.textSecondary, height: 1.55);

class _MoodListPage extends StatelessWidget {
  const _MoodListPage();

  @override
  Widget build(BuildContext context) {
    return _LibraryFrame(
      bandMood: WrHeroArt.home.bandMood,
      backLabel: tr('Hôm nay', 'Today'),
      onBack: () => context.pop(),
      title: tr('Thư viện cảm xúc', 'Feelings library'),
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Gọi tên điều đang diễn ra, để hiểu nó muốn nói gì.',
              'Name what is going on, to understand what it is telling you.',
            ),
          ),
          style: _sub,
        ),
        const SizedBox(height: 16),
        for (final mood in kMoodLibraryOrder)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _MoodRow(mood: mood),
          ),
      ],
    );
  }
}

class _MoodRow extends StatelessWidget {
  const _MoodRow({required this.mood});

  final Mood mood;

  @override
  Widget build(BuildContext context) {
    final id = mood.moodContentKey;
    return WrCard(
      key: Key('wr_mood_library_$id'),
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/wr/mood-library?mood=$id&from=list'),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: WrTokens.bgSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(wrMoodIcon(id), size: 20, color: wrMoodAccent(id)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wrKeepCompounds(moodLabel(mood)),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  wrKeepCompounds(wrMoodSignal(mood)),
                  style: TextStyle(
                    fontSize: 13,
                    color: WrTokens.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right, size: 18, color: WrTokens.textMuted),
        ],
      ),
    );
  }
}

class _MoodPage extends ConsumerWidget {
  const _MoodPage({required this.mood, required this.fromList});

  final Mood mood;
  final bool fromList;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(wrMoodLibraryProvider);
    final items = audioFirst(library.valueOrNull?[mood] ?? const []);
    final reading = items
        .where((c) => c.type == MoodContentType.reading)
        .firstOrNull;
    final audio = items
        .where((c) => c.type == MoodContentType.audio)
        .firstOrNull;
    final rest = [
      for (final c in items)
        if (c != reading && c != audio) c,
    ];

    void toList() {
      if (fromList && context.canPop()) {
        context.pop();
      } else {
        context.pushReplacement('/wr/mood-library');
      }
    }

    return _LibraryFrame(
      bandMood: mood.moodContentKey,
      backLabel: tr('Thư viện', 'Library'),
      onBack: toList,
      title: moodLabel(mood),
      children: [
        const SizedBox(height: 4),
        Text(
          wrKeepCompounds(
            tr(
              'Thay vì hỏi “Vì sao mình lại như vậy?”, hãy thử hỏi: “Trạng thái này đang muốn nói điều gì với bạn?”',
              'Instead of asking “Why am I like this?”, try asking: “What is this state trying to tell you?”',
            ),
          ),
          style: TextStyle(
            fontFamily: WrText.serifFamily,
            fontSize: 20,
            color: WrTokens.textTitle,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(wrKeepCompounds(wrMoodSignal(mood)), style: _sub),
        const SizedBox(height: 16),
        if (library.isLoading && items.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (items.isEmpty)
          Text(
            wrKeepCompounds(
              tr(
                'Chưa có bài nào cho cảm xúc này.',
                'Nothing for this feeling yet.',
              ),
            ),
            key: const Key('wr_mood_library_none'),
            style: _sub,
          )
        else ...[
          if (reading != null) _ReadingCard(item: reading),
          if (reading != null && audio != null) const SizedBox(height: 12),
          if (audio != null)
            WrCard(
              padding: EdgeInsets.zero,
              child: WrMoodContentRow(item: audio),
            ),
          if (rest.isNotEmpty) ...[
            const SizedBox(height: 12),
            WrCappedList<MoodContent>(
              items: rest,
              noun: 'bài',
              nounEn: 'pieces',
              maxVisible: 0,
              itemBuilder: (context, item, _) => WrCard(
                padding: EdgeInsets.zero,
                child: WrMoodContentRow(item: item),
              ),
            ),
          ],
        ],
        const SizedBox(height: 24),
        WrPillButton(
          key: const Key('wr_mood_library_capture'),
          label: tr('Ghi lại điều này', 'Write this down'),
          variant: WrPillVariant.coral,
          onPressed: () => openQuickCaptureSheet(context),
        ),
        TextButton(
          key: const Key('wr_mood_library_other'),
          onPressed: toList,
          child: Text(
            wrKeepCompounds(tr('Xem trạng thái khác', 'See another state')),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bài đọc của cảm xúc: thời lượng, tiêu đề, đoạn mở đầu. Chạm để đọc trọn bài.
class _ReadingCard extends StatelessWidget {
  const _ReadingCard({required this.item});

  final MoodContent item;

  @override
  Widget build(BuildContext context) {
    final lead = item.paragraphs.firstOrNull;
    return WrCard(
      key: Key('wr_mood_reading_${item.id}'),
      onTap: () => openMoodContent(context, item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(moodContentMeta(item)),
            style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
          ),
          const SizedBox(height: 5),
          Text(
            wrKeepCompounds(item.title),
            style: TextStyle(
              fontFamily: WrText.serifFamily,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.4,
            ),
          ),
          if (lead != null) ...[
            const SizedBox(height: 6),
            Text(wrKeepCompounds(lead), style: _sub),
          ],
          if (item.paragraphs.length > 1) ...[
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(tr('Đọc trọn bài →', 'Read it all →')),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Một bài trong màn của một cảm xúc.
class WrMoodContentRow extends StatelessWidget {
  const WrMoodContentRow({super.key, required this.item});

  final MoodContent item;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('wr_mood_row_${item.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => openMoodContent(context, item),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: WrTokens.accentNavySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                item.type == MoodContentType.audio
                    ? Icons.headphones_outlined
                    : Icons.menu_book_outlined,
                size: 19,
                color: WrTokens.accentNavy,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(item.title),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    wrKeepCompounds(moodContentMeta(item)),
                    style: TextStyle(
                      fontSize: 13,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: WrTokens.textMuted),
          ],
        ),
      ),
    );
  }
}
