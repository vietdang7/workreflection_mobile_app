// "Hướng dẫn sử dụng" (Hồ sơ, route /profile/guide), dựng theo bản mẫu v568
// (`openGuide()`, dữ liệu `GUIDE` và `GUIDE_Q`, lớp CSS `gd-*`).
//
// Bố cục: tiêu đề, đoạn dẫn, ba ô cam kết, tám mục gập mở (mục đầu mở sẵn),
// khối "Câu hỏi thường gặp" với từng câu gập mở, nút "Ghi nhận đầu tiên" về
// /home, và một dòng nhỏ "Xem video hướng dẫn" ở cuối để không mất video cũ.
//
// Chữ chép từ bản mẫu của khách. Những câu bản mẫu nói điều app chưa làm thật
// (đăng ký Apple, đăng nhập không mật khẩu, dữ liệu khách nằm trên máy, chọn
// từng ghi nhận cho AI đọc, câu trả lời kèm nguồn bấm mở được, ngưỡng nhóm
// dưới 5 người, mốc 30 ngày) được bỏ hoặc rút gọn, không đưa lên màn.
//
// Ngưỡng "tâm thế" và "đọc lại" đọc từ `wr_thresholds.dart`, để chữ không
// lệch với phần mềm khi đổi ngưỡng.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_thresholds.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../onboarding/intro_video_script.dart';
import '../../onboarding/presentation/wr_intro_video_sheet.dart';

// ---------------------------------------------------------------------------
// Dữ liệu (GUIDE, GUIDE_Q của bản mẫu)
// ---------------------------------------------------------------------------

/// Một khối trong thân mục. Chữ đánh dấu `**đậm**` như thẻ `<b>` của bản mẫu.
sealed class _Blk {
  const _Blk();
}

/// Đoạn văn (`<p>`).
class _P extends _Blk {
  const _P(this.text);
  final String text;
}

/// Hàng nền nhạt có nhãn nhỏ bên trái (`.gd-row`).
class _Row extends _Blk {
  const _Row(this.tag, this.text);
  final String tag;
  final String text;
}

/// Khối ghi chú (`.gd-note`): dòng đầu đậm, các đoạn sau chữ phụ.
class _Note extends _Blk {
  const _Note(this.title, this.paragraphs);
  final String title;
  final List<String> paragraphs;
}

class _Sec {
  const _Sec(this.id, this.title, this.summary, this.blocks);
  final String id;
  final String title;
  final String summary;
  final List<_Blk> blocks;
}

List<_Sec> _guideSections() => [
  _Sec(
    'helps',
    tr('App này giúp gì cho bạn', 'What this app does for you'),
    tr(
      'Gọi tên điều đang xảy ra, thấy điều lặp lại, thử một bước nhỏ',
      'Name what is happening, see what repeats, try a small step',
    ),
    [
      _P(
        tr(
          'Mỗi ngày đi làm có nhiều chuyện trôi qua trước khi bạn kịp hiểu nó đang ảnh hưởng tới bạn thế nào. WorkReflection giữ lại những lát cắt đó.',
          'Every working day, things slip by before you understand how they affect you. WorkReflection keeps those slices.',
        ),
      ),
      _Row(
        '1',
        tr(
          '**Gọi tên điều đang xảy ra**, thay vì chỉ mang một cảm giác lấn cấn.',
          '**Name what is happening**, instead of carrying a vague unease.',
        ),
      ),
      _Row(
        '2',
        tr(
          '**Chỉ ra tình huống đang lặp lại** qua những lần bạn ghi nhận.',
          '**Point out situations that repeat** across your entries.',
        ),
      ),
      _Row(
        '3',
        tr(
          '**Đề xuất một phép thử nhỏ** cho tuần tới, đủ nhẹ để bạn làm được thật.',
          '**Suggest one small experiment** for next week, light enough to actually do.',
        ),
      ),
      _Note(tr('Ba việc app không làm', 'Three things the app does not do'), [
        tr(
          'Không chấm điểm, không xếp hạng bạn với ai. Không chia sẻ ghi chép của bạn với bất kỳ ai. Không thay thế bác sĩ hay chuyên gia tâm lý.',
          'No scores, no ranking you against anyone. No sharing your notes with anyone. No replacing a doctor or a psychologist.',
        ),
        tr(
          'Nếu bạn đang tìm một bài trắc nghiệm xem bạn thuộc nhóm tính cách nào, app này không đi theo hướng đó.',
          'If you are looking for a quiz that tells you your personality type, this app does not go that way.',
        ),
      ]),
    ],
  ),
  _Sec(
    'start',
    tr('Bắt đầu', 'Getting started'),
    tr(
      'Màn chào, rồi ba bước khởi đầu khoảng 10 phút',
      'A welcome screen, then three first steps of about 10 minutes',
    ),
    [
      _P(
        tr(
          '**Ba bước khởi đầu.** Làm dần từng phần cũng được, app vẫn chạy.',
          '**Three first steps.** You can do them bit by bit, the app still works.',
        ),
      ),
      _Row(
        tr('2 phút', '2 min'),
        tr(
          '**Bối cảnh công việc.** Bạn đang làm nghề gì, vị trí nào, phụ trách việc gì, để app đọc trải nghiệm của bạn đúng ngữ cảnh.',
          '**Work context.** What you do, your role, what you are responsible for, so the app reads your experience in the right context.',
        ),
      ),
      _Row(
        tr('5 phút', '5 min'),
        tr(
          '**Khảo sát điều kiện làm việc.** Bạn đánh giá môi trường quanh mình: thông tin có đến đúng lúc không, vai trò có rõ không, phản hồi có đủ cụ thể không.',
          '**Working conditions survey.** You rate your surroundings: does information arrive on time, is your role clear, is feedback specific enough.',
        ),
      ),
      _Row(
        tr('2 phút', '2 min'),
        tr(
          '**Ghi nhận đầu tiên.** Chọn một chuyện trong ngày hôm nay, viết một hai câu.',
          '**First entry.** Pick one thing from today and write a sentence or two.',
        ),
      ),
      _P(
        tr(
          'Xong bước ba là app đã sẵn sàng. Những phần đọc sâu cần thêm vài lần ghi nữa mới hiện ra, và khi chưa đủ dữ liệu thì app nói rõ là chưa đủ.',
          'After step three the app is ready. Deeper readings need a few more entries before they appear, and when there is not enough data the app says so.',
        ),
      ),
    ],
  ),
  _Sec(
    'tabs',
    tr('Bốn tab', 'Four tabs'),
    tr(
      'Ghi ở Hôm nay, đọc ở Hiểu mình, thử ở Phát triển',
      'Write in Today, read in Understand, try in Grow',
    ),
    [
      _Row(
        tr('Hôm nay', 'Today'),
        tr(
          'Chọn trạng thái đang có, viết một ghi nhận ngắn hoặc một bản chiêm nghiệm dài hơn. Vào cuối ngày, hoặc ngay sau một chuyện đáng nhớ.',
          'Pick how you feel, write a short entry or a longer reflection. At the end of the day, or right after something memorable.',
        ),
      ),
      _Row(
        tr('Hiểu mình', 'Understand'),
        tr(
          'Đọc lại điều app thấy đang lặp lại, đặt cạnh kết quả khảo sát điều kiện làm việc. Vào khi bạn muốn hiểu vì sao một chuyện cứ xảy ra mãi.',
          'Read what the app sees repeating, next to your working conditions survey. When you want to understand why something keeps happening.',
        ),
      ),
      _Row(
        tr('Phát triển', 'Grow'),
        tr(
          'Chọn một chủ đề, xem ba cách làm khác nhau, chọn một cách để thử trong tuần. Vào đầu tuần.',
          'Pick a theme, see three different approaches, choose one to try this week. At the start of the week.',
        ),
      ),
      _Row(
        tr('Hành trình', 'Journey'),
        tr(
          'Xem lại theo từng chặng và theo dõi diễn biến của những điều bạn chú ý. Mỗi tháng một lần.',
          'Look back stage by stage and follow how the things you watch evolve. Once a month.',
        ),
      ),
      _P(
        tr(
          'Nút **Hồ sơ** giữ bối cảnh công việc, quyền dữ liệu và khảo sát tổ chức. Nút **Người đồng hành** ở giữa thanh dưới, mở được từ bất cứ tab nào.',
          'The **Profile** button holds your work context, data permissions and the organisation survey. The **Companion** button sits in the middle of the bottom bar, reachable from any tab.',
        ),
      ),
    ],
  ),
  _Sec(
    'rhythm',
    tr('Nhịp dùng', 'Rhythm'),
    tr('Gợi ý, không phải yêu cầu', 'A suggestion, not a requirement'),
    [
      _P(
        tr(
          'App không tính chuỗi ngày liên tục, nên bận quá bỏ vài ngày cũng không mất gì. Hai lần thực hành trong cùng một ngày tính là một ngày có thực hành.',
          'The app does not count streaks, so skipping a few busy days costs nothing. Two practices on the same day count as one practice day.',
        ),
      ),
      _Row(
        tr('2 phút', '2 min'),
        tr(
          '**Vài lần một tuần.** Một ghi nhận ngắn ở Hôm nay.',
          '**A few times a week.** A short entry in Today.',
        ),
      ),
      _Row(
        tr('3 phút', '3 min'),
        tr(
          '**Đầu tuần.** Chọn một cách để thử ở Phát triển.',
          '**Start of the week.** Pick one approach to try in Grow.',
        ),
      ),
      _Row(
        tr('2 phút', '2 min'),
        tr(
          '**Cuối tuần.** Ghi lại bạn đã thử như thế nào.',
          '**End of the week.** Note how your try went.',
        ),
      ),
      _Row(
        tr('5 phút', '5 min'),
        tr(
          '**Mỗi tháng.** Đọc lại ở Hành trình.',
          '**Every month.** Read back in Journey.',
        ),
      ),
      _Row(
        tr('5 phút', '5 min'),
        tr(
          '**Mỗi ba tháng, hoặc khi công việc đổi rõ.** Cập nhật khảo sát điều kiện làm việc. Kết quả cũ không bị xoá.',
          '**Every three months, or when your work clearly changes.** Update the working conditions survey. Old results are not deleted.',
        ),
      ),
    ],
  ),
  _Sec(
    'companion',
    tr('Người đồng hành', 'Companion'),
    tr(
      'Mặc định không đọc ghi chép nào của bạn',
      'By default it reads none of your notes',
    ),
    [
      _P(
        tr(
          'Một trợ lý AI để nghĩ cùng bạn, không phải người thật. Nó xưng **mình** và gọi bạn là **bạn**.',
          'An AI assistant to think with you, not a real person. It speaks to you as a friend would.',
        ),
      ),
      _P(
        tr(
          'Mặc định nó **không đọc ghi chép nào**. Bạn thu hồi quyền đọc bất cứ lúc nào trong Hồ sơ.',
          'By default it **reads none of your notes**. You can revoke its access at any time in Profile.',
        ),
      ),
      _P(
        tr(
          'Nó không nhận xét con người bạn và không chẩn đoán. Với những chuyện cần người thật như sức khoẻ, pháp lý lao động, hay khi bạn đang rất nặng, nó nói rõ điều đó cần ai.',
          'It does not judge who you are and does not diagnose. For things that need a real person, like health, employment law, or when you are carrying a lot, it says clearly who that needs.',
        ),
      ),
    ],
  ),
  _Sec(
    'stance',
    tr('Tâm thế', 'Stance'),
    tr(
      'Hiện ra sau $kWrStanceMinPractices lần thực hành trên $kWrStanceMinThemes chủ đề',
      'Appears after $kWrStanceMinPractices practices across $kWrStanceMinThemes themes',
    ),
    [
      _P(
        tr(
          'Ở tab Phát triển sẽ hiện ra một câu về **tâm thế đang hình thành**. Đây là quan sát về thứ đang tích luỹ thêm trong cách bạn làm, không phải nhận xét về con người bạn.',
          'In the Grow tab a sentence about your **forming stance** appears. It is an observation of what is building up in how you work, not a judgement of who you are.',
        ),
      ),
      _P(
        tr(
          'Một lần đọc chỉ có một câu, không đi kèm điểm số hay mức độ. Những thứ đếm được nằm riêng bên dưới, trong phần **những cách bạn đã thử**.',
          'Each reading is a single sentence, with no score or level. The countable things sit separately below, under **the approaches you have tried**.',
        ),
      ),
      _P(
        tr(
          'Dưới câu đó có hai nút: **Đúng với mình** và **Chưa đúng lắm**. Bấm Chưa đúng lắm không phải báo lỗi. Đó là dữ liệu để lần sau app đọc khác đi, và nó sẽ đọc lại sau $kWrRereadAfterDisagree lần bạn nhìn lại nữa.',
          'Below it are two buttons: **Fits me** and **Not quite**. Tapping Not quite is not reporting a bug. It is data so the app reads differently next time, and it will read again after $kWrRereadAfterDisagree more reflections.',
        ),
      ),
    ],
  ),
  _Sec(
    'premium',
    tr('Miễn phí và Premium', 'Free and Premium'),
    tr('Dữ liệu của bạn luôn miễn phí', 'Your data is always free'),
    [
      _P(
        tr(
          'Ranh giới rất gọn: **những gì bạn viết ra luôn miễn phí. Phần tính phí là diễn giải của hệ thống.**',
          'The line is simple: **what you write is always free. What is paid is the system\'s interpretation.**',
        ),
      ),
      _Row(
        tr('Miễn phí', 'Free'),
        tr(
          'Mọi ghi nhận và bản chiêm nghiệm bạn viết. Những điều đang lặp lại từ các lần nhìn lại. Kết quả khảo sát điều kiện làm việc. Thư viện tình huống và gợi ý thực hành. Trò chuyện với Người đồng hành.',
          'Every entry and reflection you write. What repeats across your reflections. Your working conditions survey results. The situation library and practice suggestions. Chatting with the Companion.',
        ),
      ),
      _Row(
        'Premium',
        tr(
          'Phần tổng quan đặt hai nguồn đọc cạnh nhau. Theo dõi điều gì đang đổi theo thời gian.',
          'The overview that puts both readings side by side. Following what changes over time.',
        ),
      ),
      _P(
        tr(
          'Nghĩa là nếu bạn chỉ dùng bản miễn phí, bạn vẫn giữ được toàn bộ những gì mình viết và đọc được điều đang lặp lại.',
          'So if you only use the free version, you still keep everything you wrote and can read what repeats.',
        ),
      ),
    ],
  ),
  _Sec(
    'privacy',
    tr('Dữ liệu và quyền riêng tư', 'Data and privacy'),
    tr('Bốn điều app cam kết', 'Four commitments'),
    [
      _Row(
        '1',
        tr(
          '**Ghi chép là của bạn.** Không bán dữ liệu, không dùng để quảng cáo, không chia sẻ với bất kỳ ai.',
          '**Your notes are yours.** No selling data, no advertising, no sharing with anyone.',
        ),
      ),
      _Row(
        '2',
        tr(
          '**Bạn kiểm soát phần AI đọc được.** Người đồng hành chỉ đọc ghi chép khi bạn bật quyền, và dừng ngay khi bạn tắt.',
          '**You control what the AI can read.** The Companion only reads your notes when you allow it, and stops as soon as you turn it off.',
        ),
      ),
      _Row(
        '3',
        tr(
          '**Khảo sát tổ chức tách riêng.** Kết quả về công ty chỉ ở dạng tổng hợp toàn nhóm, không kèm tên.',
          '**The organisation survey is separate.** Company results are only shown as a group summary, without names.',
        ),
      ),
      _Row(
        '4',
        tr(
          '**Tải về hoặc xoá hẳn.** Bạn xuất toàn bộ dữ liệu về máy được, hoặc xoá tài khoản cùng mọi dữ liệu.',
          '**Download or delete.** You can export all your data to your device, or delete your account with all its data.',
        ),
      ),
      _P(
        tr(
          'Bản đầy đủ nằm ở Hồ sơ, mục Chính sách bảo mật.',
          'The full version is in Profile, under Privacy policy.',
        ),
      ),
    ],
  ),
];

List<(String, String)> _guideQuestions() => [
  (
    tr(
      'Bỏ mấy tuần không ghi thì có mất gì không?',
      'Do I lose anything if I skip a few weeks?',
    ),
    tr(
      'Không. App không tính chuỗi ngày liên tục và không có điểm để mất.',
      'No. The app does not count streaks and there are no points to lose.',
    ),
  ),
  (
    tr(
      'Tôi viết không hay, không tròn câu thì sao?',
      'What if my writing is not good or not complete?',
    ),
    tr(
      'Không sao. Một hai câu là đủ. App đọc điều lặp lại giữa các lần ghi, không đánh giá cách bạn viết.',
      'That is fine. A sentence or two is enough. The app reads what repeats across entries, not how well you write.',
    ),
  ),
  (
    tr(
      'App đọc chưa đúng về tôi thì làm gì?',
      'What if the app reads me wrong?',
    ),
    tr(
      'Bấm Chưa đúng lắm. App ghi nhận và đọc lại sau $kWrRereadAfterDisagree lần bạn nhìn lại nữa, với một góc khác.',
      'Tap Not quite. The app notes it and reads again after $kWrRereadAfterDisagree more reflections, from a different angle.',
    ),
  ),
  (
    tr(
      'Vì sao không có điểm số hay xếp loại?',
      'Why are there no scores or rankings?',
    ),
    tr(
      'Vì một con điểm biến trải nghiệm của bạn thành thứ để so sánh, và điều đó làm bạn viết khác đi, dễ hơn thì đẹp hơn. App này cần bạn viết thật.',
      'Because a score turns your experience into something to compare, and that makes you write differently, prettier rather than truer. This app needs you to write honestly.',
    ),
  ),
  (
    tr('Có cần làm hết khảo sát không?', 'Do I have to finish the survey?'),
    tr(
      'Bạn làm khi nào thấy tiện. Chỉ là phần đọc từ điều kiện làm việc cần nó mới hoạt động được.',
      'Do it when convenient. Only the reading based on working conditions needs it to work.',
    ),
  ),
  (
    tr('Tôi muốn xoá dữ liệu thì làm sao?', 'How do I delete my data?'),
    tr(
      'Trong Hồ sơ, phần quyền dữ liệu, bạn thu hồi được quyền đọc của Người đồng hành, xoá từng ghi nhận, hoặc xoá toàn bộ tài khoản.',
      'In Profile, under data permissions, you can revoke the Companion\'s access, delete individual entries, or delete your whole account.',
    ),
  ),
  (
    tr('Đổi tên hiển thị ở đâu?', 'Where do I change my display name?'),
    tr('Hồ sơ, mục Thông tin của bạn.', 'Profile, under Your details.'),
  ),
];

// ---------------------------------------------------------------------------
// Màn
// ---------------------------------------------------------------------------

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  late final List<_Sec> _sections = _guideSections();
  late final List<(String, String)> _questions = _guideQuestions();

  /// Mục đang mở. Bản mẫu mở sẵn mục đầu và khối câu hỏi thường gặp; mở nhiều
  /// mục cùng lúc được (`classList.toggle` từng mục, không đóng mục khác).
  final Set<String> _open = {'helps', 'faq'};
  final Set<int> _openQ = {};

  void _toggle(String id) => setState(() {
    if (!_open.remove(id)) _open.add(id);
  });

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).maybePop();

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: WrSheetFrame(
              avoidKeyboard: true,
              label: tr('Hướng dẫn sử dụng', 'User guide'),
              closeLabel: tr('Đóng', 'Close'),
              onClose: close,
              contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Chào bạn đến với WorkReflection',
                        'Welcome to WorkReflection',
                      ),
                    ),
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: WrTokens.textTitle,
                    ),
                  ),
                  const SizedBox(height: 6),
                  WrParagraph(
                    tr(
                      'Góc nhỏ để bạn ghi nhanh chuyện đang diễn ra trong công việc, nhìn ra điều gì cứ lặp lại, và chọn một bước nhỏ để thử làm khác đi.',
                      'A small corner to jot down what is happening at work, see what keeps repeating, and choose one small step to try doing differently.',
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.62,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _Vows(),
                  const SizedBox(height: 16),
                  for (final s in _sections)
                    _Section(
                      key: Key('guide_section_${s.id}'),
                      title: s.title,
                      summary: s.summary,
                      expanded: _open.contains(s.id),
                      onTap: () => _toggle(s.id),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < s.blocks.length; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == s.blocks.length - 1
                                    ? 0
                                    : switch (s.blocks[i]) {
                                        _Row() => 7,
                                        _ => 9,
                                      },
                              ),
                              child: _BlockView(block: s.blocks[i]),
                            ),
                        ],
                      ),
                    ),
                  _Section(
                    key: const Key('guide_section_faq'),
                    title: tr(
                      'Câu hỏi thường gặp',
                      'Frequently asked questions',
                    ),
                    summary: tr(
                      'Bảy thắc mắc hay gặp khi mới dùng',
                      'Seven common questions when starting out',
                    ),
                    expanded: _open.contains('faq'),
                    onTap: () => _toggle('faq'),
                    bodyTopPadding: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < _questions.length; i++)
                          _Question(
                            key: Key('guide_q_$i'),
                            question: _questions[i].$1,
                            answer: _questions[i].$2,
                            expanded: _openQ.contains(i),
                            last: i == _questions.length - 1,
                            onTap: () => setState(() {
                              if (!_openQ.remove(i)) _openQ.add(i);
                            }),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  WrPillButton(
                    key: const Key('guide_first_entry_cta'),
                    label: tr('Ghi nhận đầu tiên', 'First entry'),
                    variant: WrPillVariant.coral,
                    onPressed: () => context.go('/home'),
                  ),
                  const SizedBox(height: 10),
                  const _VideoLink(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ba ô cam kết (.gd-vow)
// ---------------------------------------------------------------------------

class _Vows extends StatelessWidget {
  const _Vows();

  @override
  Widget build(BuildContext context) {
    final vows = [
      (tr('Không chấm điểm', 'No scores'), tr('Không xếp hạng', 'No ranking')),
      (
        tr('Theo nhịp của bạn', 'At your pace'),
        tr('Không tính chuỗi ngày', 'No streaks'),
      ),
      (tr('Riêng tư', 'Private'), tr('Chỉ mình bạn đọc', 'Only you read it')),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < vows.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: WrTokens.bgSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: WrTokens.borderControl),
                ),
                child: Column(
                  children: [
                    Text(
                      wrKeepCompounds(vows[i].$1),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: WrTokens.textTitle,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      wrKeepCompounds(vows[i].$2),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: WrTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Mục gập mở (.gd-sec)
// ---------------------------------------------------------------------------

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    required this.summary,
    required this.expanded,
    required this.onTap,
    required this.child,
    this.bodyTopPadding = 13,
  });

  final String title;
  final String summary;
  final bool expanded;
  final VoidCallback onTap;
  final Widget child;
  final double bodyTopPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: WrTokens.borderControl),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wrKeepCompounds(title),
                            style: TextStyle(
                              fontFamily: 'Lora',
                              fontSize: 15,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: WrTokens.textTitle,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            wrKeepCompounds(summary),
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.4,
                              color: WrTokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 11),
                    AnimatedRotation(
                      duration: const Duration(milliseconds: 250),
                      turns: expanded ? 0.5 : 0,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: WrTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: WrTokens.borderControl)),
              ),
              padding: EdgeInsets.fromLTRB(15, bodyTopPadding, 15, 15),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// Dựng chữ có `**đậm**`: phần đậm dùng màu tiêu đề như `.gd-b b`.
TextSpan _rich(String text, TextStyle base) {
  final parts = text.split('**');
  return TextSpan(
    style: base,
    children: [
      for (var i = 0; i < parts.length; i++)
        if (parts[i].isNotEmpty)
          TextSpan(
            text: wrKeepCompounds(parts[i]),
            style: i.isOdd
                ? TextStyle(
                    fontWeight: FontWeight.w700,
                    color: WrTokens.textTitle,
                  )
                : null,
          ),
    ],
  );
}

class _BlockView extends StatelessWidget {
  const _BlockView({required this.block});

  final _Blk block;

  @override
  Widget build(BuildContext context) {
    final body = TextStyle(
      fontSize: 13,
      height: 1.65,
      color: WrTokens.textSecondary,
    );
    return switch (block) {
      _P(:final text) => Text.rich(_rich(text, body)),
      _Row(:final tag, :final text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: WrTokens.bgSubtle,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: WrTokens.bgSubtle,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                wrKeepCompounds(tag),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  height: 1.55,
                  color: WrTokens.textTitle,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(_rich(text, body.copyWith(height: 1.55))),
            ),
          ],
        ),
      ),
      _Note(:final title, :final paragraphs) => Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: WrTokens.bgSubtle,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              wrKeepCompounds(title),
              style: body.copyWith(
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
              ),
            ),
            for (final p in paragraphs) ...[
              const SizedBox(height: 9),
              WrParagraph(p, style: body),
            ],
          ],
        ),
      ),
    };
  }
}

// ---------------------------------------------------------------------------
// Câu hỏi thường gặp (.gd-q)
// ---------------------------------------------------------------------------

class _Question extends StatelessWidget {
  const _Question({
    super.key,
    required this.question,
    required this.answer,
    required this.expanded,
    required this.last,
    required this.onTap,
  });

  final String question;
  final String answer;
  final bool expanded;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: WrTokens.borderControl)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        wrKeepCompounds(question),
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: WrTokens.textTitle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedRotation(
                      duration: const Duration(milliseconds: 200),
                      turns: expanded ? 0.125 : 0,
                      child: Icon(
                        Icons.add_rounded,
                        size: 17,
                        color: expanded
                            ? WrTokens.accentCoral
                            : WrTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: WrParagraph(
                answer,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.62,
                  color: WrTokens.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dòng nhỏ "Xem video hướng dẫn" (giữ video hướng dẫn đã có)
// ---------------------------------------------------------------------------

class _VideoLink extends StatelessWidget {
  const _VideoLink();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        button: true,
        child: InkWell(
          key: const Key('guide_replay_video'),
          borderRadius: BorderRadius.circular(10),
          onTap: () =>
              showIntroVideo(context, startScene: IntroSceneId.welcome),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.play_circle_outline_rounded,
                  size: 16,
                  color: WrTokens.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  wrKeepCompounds(
                    tr('Xem video hướng dẫn', 'Watch the guide video'),
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
