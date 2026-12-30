import 'package:workreflection_mobile/core/models/wr_intelligence.dart';

/// Bộ ba cách chung mà bản trước lưu kèm chủ đề tự thêm. App không còn tạo ra
/// nữa, nhưng chủ đề cũ của người dùng vẫn mang nó.
const kLegacyMentorOptions = [
  PracticeMentorOption(
    id: 'small',
    title: 'Thử cách nhỏ nhất',
    fit: 'f',
    tradeoff: 't',
  ),
  PracticeMentorOption(
    id: 'reframe',
    title: 'Đổi cách tiếp cận',
    fit: 'f',
    tradeoff: 't',
  ),
  PracticeMentorOption(
    id: 'observe',
    title: 'Quan sát thêm một lần',
    fit: 'f',
    tradeoff: 't',
  ),
];
