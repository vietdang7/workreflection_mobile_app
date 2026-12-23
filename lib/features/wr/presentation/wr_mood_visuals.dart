// Biểu tượng, màu và câu chữ của sáu cảm xúc, dùng chung cho lưới ở Hôm nay và
// Thư viện cảm xúc. Câu chữ theo `content/moods.json` và mockup v574.

import 'package:flutter/material.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/models/checkin.dart';
import '../../../core/theme/wr_tokens.dart';

IconData wrMoodIcon(String id) => switch (id) {
  'stress' => Icons.air_rounded,
  'tired' => Icons.dark_mode_outlined,
  'foggy' => Icons.waves_rounded,
  'outofsync' => Icons.short_text_rounded,
  'ok' => Icons.eco_outlined,
  'happy' => Icons.wb_sunny_outlined,
  _ => Icons.circle_outlined,
};

Color wrMoodAccent(String id) => switch (id) {
  'stress' || 'outofsync' => WrTokens.accentCoral,
  'tired' || 'foggy' => WrTokens.accentNavy,
  'ok' || 'happy' => WrTokens.accentAquaText,
  _ => WrTokens.accentNavy,
};

/// Câu dẫn ở khối "Ghi lại" (`promptSub`).
String wrMoodPrompt(Mood mood) => switch (mood) {
  Mood.stressed => tr(
    'Không cần phân tích đúng sai lúc này. Chỉ cần xả bớt điều đang làm bạn nặng đầu.',
    'No need to work out right or wrong now. Just let out some of what weighs on you.',
  ),
  Mood.tired => tr(
    'Ngày cạn năng lượng chỉ cần 1 dòng ngắn hoặc 30 giây nói ra là đủ rồi.',
    'On a low-energy day, one short line or 30 seconds speaking is enough.',
  ),
  Mood.foggy => tr(
    'Cảm giác mơ hồ cũng là một dữ liệu quan trọng. Cứ ghi lại những gì còn lửng lơ.',
    'Feeling unclear is useful information too. Note down whatever is still up in the air.',
  ),
  Mood.outofsync => tr(
    'Khi điều bạn coi trọng và cách công việc vận hành không khớp nhau, hãy ghi lại đúng chỗ lệch.',
    'When what you value and how work runs do not match, note exactly where they part.',
  ),
  Mood.okay => tr(
    'Một ngày bình ổn rất dễ trôi qua. Thử giữ lại 1 chi tiết nhỏ đang vận hành tốt.',
    'A steady day slips by easily. Try keeping one small thing that is working well.',
  ),
  Mood.happy => tr(
    'Lưu lại tia sáng vừa chạm đúng mạch năng lượng của bạn trước khi quên nhé.',
    'Save the spark that just gave you energy before you forget it.',
  ),
};

/// Điều một cảm xúc có thể đang nói (`SIGNAL` của mockup).
String wrMoodSignal(Mood mood) => switch (mood) {
  Mood.stressed => tr(
    'Có thể một áp lực, kỳ vọng hay thời hạn đang vượt quá sức bạn lúc này.',
    'Perhaps a pressure, expectation or deadline is more than you can carry right now.',
  ),
  Mood.tired => tr(
    'Có thể bạn đang quá tải, hoặc đã cố quá lâu mà chưa được hồi lại.',
    'Perhaps you are overloaded, or have pushed for too long without recovering.',
  ),
  Mood.foggy => tr(
    'Có thể vai trò, kỳ vọng hoặc hướng đi của bạn chưa được nói rõ.',
    'Perhaps your role, expectations or direction have not been made clear.',
  ),
  Mood.outofsync => tr(
    'Có thể điều bạn coi trọng và cách công việc vận hành không còn khớp nhau.',
    'Perhaps what you value and how work runs no longer match.',
  ),
  Mood.okay => tr(
    'Một ngày bình ổn, lúc tốt để quan sát điều gì đang vận hành trơn tru.',
    'A steady day, a good time to notice what is running smoothly.',
  ),
  Mood.happy => tr(
    'Một tia sáng đáng giữ lại trước khi nó trôi qua.',
    'A spark worth keeping before it fades.',
  ),
};
