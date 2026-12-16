# Bản dịch NHÁP tiếng Anh: 21 tình huống mới (16/12/2026)

Trạng thái: **NHÁP, chờ chị Yumi duyệt.** Chưa đưa vào `assets/seed/wr_situations.json` và chưa đưa vào file SQL nhập tình huống (`2026-12-16-nhap-them-tinh-huong.sql`, cột `text_en` đang để NULL).

Phạm vi:
- 21 tình huống trong bộ 81 của gói đặc tả 13/12 chưa có bản tiếng Anh (bản seed đang thiếu `text_en`).
- 20 câu khảo sát mới (`cs-01` … `cs-20`) đã có bản tiếng Anh trong `lib/core/logic/wr_self_check_questions.dart`, không cần dịch thêm.
- Phần câu chuyện đi kèm 21 tình huống (tiêu đề, nội dung, câu hỏi, aha, thực hành) cũng chưa có tiếng Anh; chưa dịch ở đây vì dài, chờ chị chốt bản tiếng Việt trước.

Cách dịch: giữ ngôi "I" như câu gốc, câu ngắn, không thêm ý. Ba mã đã đổi tên (S1-N1, S1-N2, S2-N1) dùng mã mới.

| Mã | Tiếng Việt (của khách) | Tiếng Anh (nháp) |
|---|---|---|
| S1-N1 | Tôi phải tự nghĩ ra cách làm vì chưa ai làm việc này trước đây | I have to work out how to do this myself, because no one has done it before |
| S1-N2 | Tôi mất nhiều thời gian tìm hiểu quy định thay vì làm việc | I spend a lot of time figuring out the rules instead of doing the work |
| S2-N1 | Việc cần điều chỉnh sau khi nhìn lại thường không ai theo dõi tiếp | Changes agreed after a review are usually not followed up by anyone |
| C1-08 | Tôi không biết người khác đang nghĩ gì | I don't know what other people are thinking |
| C2-08 | Tôi được mời góp ý nhưng không tin rằng điều đó tạo ra thay đổi | I'm asked for input, but I don't believe it changes anything |
| C2-09 | Tôi luôn là người cuối cùng phát biểu | I am always the last one to speak |
| A1-04 | Điều tôi từng rất muốn, giờ có còn là điều tôi muốn? | Is what I once really wanted still what I want now? |
| A1-06 | Tôi đang phát triển hay chỉ đang bận? | Am I growing, or just busy? |
| A1-08 | Tôi muốn nhiều hơn, nhưng không biết là gì | I want more, but I don't know what |
| A1-09 | Tôi đang sống theo thước đo của ai? | Whose yardstick am I living by? |
| A3-07 | Tôi cảm thấy bị mắc kẹt | I feel stuck |
| A3-10 | Nếu dừng lại 10 phút để nhìn lại thì sao? | What if I stopped for 10 minutes to look back? |
| A2-N1 | Việc được giao dồn vào một lúc, rồi lại trống | Work lands all at once, then goes quiet |
| A2-N2 | Nhóm tôi chạy một nhịp, bên kia chạy nhịp khác | My team runs at one pace, the other side at another |
| A2-N3 | Có việc mới, mỗi người bắt đầu một lúc khác nhau | When new work comes in, everyone starts at a different time |
| A1-N1 | Không ai nói rõ tổ chức đang đi về đâu | No one says clearly where the organisation is heading |
| A1-N2 | Tôi không biết việc mình làm tạo ra điều gì | I don't know what my work actually creates |
| A1-N3 | Mục tiêu đổi liên tục mà không ai giải thích vì sao | Goals keep changing and no one explains why |
| A1-N4 | Trong họp, không ai nhắc tới mục tiêu chung | In meetings, no one mentions the shared goal |
| C3-N1 | Tôi góp ý nhưng cuộc trao đổi nhanh chóng thành tranh cãi | I give feedback, but the conversation quickly turns into an argument |
| C3-N2 | Tôi nhận được góp ý nhưng không biết phải sửa gì | I get feedback, but I don't know what to fix |

Khi chị duyệt: chép cột tiếng Anh vào `text_en` của seed và của file SQL, rồi chạy lại toàn bộ test.
