// Câu chữ hệ thống sinh ra lúc chạy, chép đúng từ
// `docs/spec-13-12-2026/content/ui-copy.json` (bản 25/12/2026).
//
// Giọng hệ thống: không xưng "tôi", không "chúng ta" gộp nhóm, không mã tiểu
// cấu phần (S1..A4) trong chữ người dùng đọc.

/// `PILLAR_DIFFICULTY`: hiện ở Góc nhìn tổng thể > Phía 1, khi có từ
/// `kWrPillarShapeMin` câu chuyện trở lên thuộc trụ đó.
const Map<String, ({String shape, String detail})> kWrPillarDifficulty = {
  'S': (
    shape:
        'Phần lớn chuyện quay lại ở nhóm này rơi vào cùng một lúc: khi bạn nhận một việc mới.',
    detail:
        'Phần khó không nằm ở việc làm, mà nằm trước đó. Ranh giới trách nhiệm và cách làm chưa được nói ra, nên bạn vừa làm vừa đoán.',
  ),
  'C': (
    shape:
        'Phần lớn chuyện quay lại ở nhóm này rơi vào cùng một chỗ: lúc cần lên tiếng.',
    detail:
        'Điều bạn ghi lại không phải việc thiếu ý. Bạn có ý và đã chuẩn bị. Phần khó là ý nói ra mà không đến nơi, hoặc chưa kịp nói ra.',
  ),
  'A': (
    shape:
        'Chuyện quay lại trong nhóm này không phải khối lượng việc, mà là năng lượng.',
    detail:
        'Bạn thường ghi lại cảm giác cạn sức vào những ngày không có việc gì gấp. Khi mệt không đến từ việc nhiều, nó thường đến từ việc kéo dài mà chưa thấy dẫn tới đâu.',
  ),
};

/// `COND_SHAPE`: hiện ở Góc nhìn tổng thể > Phía 2, khi trụ đó có phần đang
/// cản trở.
const Map<String, String> kWrCondShape = {
  'S':
      'Phần đang cản trở ở nhóm này nghiêng về lúc bắt đầu một việc: ranh giới và cách làm chưa được nói ra trước khi bạn bắt tay vào.',
  'C':
      'Phần đang cản trở ở nhóm này nghiêng về lúc cần nói ra một điều khác với số đông.',
  'A':
      'Phần đang cản trở ở nhóm này nối thành một chuỗi: việc của bạn chưa được nối với mục tiêu chung, mục tiêu đổi thì bạn biết muộn, và sau đó không có lúc nào để nhìn lại.',
};

/// `DIMNOUN`: cụm danh từ nhét vào giữa câu trần thuật (Góc nhìn tổng thể và
/// Điều nhận ra). Khác `rules/sca.json > labels` vốn là câu hỏi làm tiêu đề.
const Map<String, String> kWrDimNoun = {
  'S1': 'sự rõ ràng của vai trò và phạm vi',
  'S2': 'cách công việc được phối hợp',
  'S3': 'đường đi của thông tin',
  'C1': 'mức tin cậy với người làm cùng',
  'C2': 'chỗ để bạn là chính mình',
  'C3': 'cách mọi người nói chuyện với nhau',
  'A1': 'hướng đi trong công việc của bạn',
  'A2': 'nhịp làm việc của bạn',
  'A3': 'việc học từ những gì đã trải qua',
  'A4': 'sự tiến bộ theo thời gian',
};

/// `GRP_LEAD`: câu dẫn trước mỗi nhóm nhãn điều kiện ở Phía 2.
const Map<String, String> kWrGrpLead = {
  'Đang nâng đỡ': 'Những điều dưới đây đang đỡ cho bạn:',
  'Thất thường': 'Những điều dưới đây lúc có lúc không:',
  'Đang cản trở': 'Những điều dưới đây đang cản bạn:',
};

/// `FIXWHAT`: tấm "Chưa đúng lắm" — ba đường sửa đầu vào.
const Map<String, ({String title, String detail})> kWrFixWhat = {
  'label': (
    title: 'Chuyện được gọi tên chưa đúng',
    detail:
        'Bản đọc dựa trên những chuyện đã được gọi tên. Sửa tên chuyện thì bản đọc chạy lại theo.',
  ),
  'level': (
    title: 'Mức độ điều kiện chưa đúng',
    detail:
        'Trục điều kiện lấy từ khảo sát. Cập nhật khảo sát thì bản đọc chạy lại theo.',
  ),
  'missing': (
    title: 'Thiếu một điều gì đó',
    detail:
        'Viết ra điều bản đọc chưa nhắc tới. Điều này được giữ lại cho lần đọc tới.',
  ),
};

/// `PILLARS`: tên ba trụ hiển thị cho người dùng.
const Map<String, String> kWrPillarNames = {
  'S': 'Sự rõ ràng',
  'C': 'Mối quan hệ',
  'A': 'Cách làm việc',
};
