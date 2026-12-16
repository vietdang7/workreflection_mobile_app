# Kế hoạch tiếp theo sau khi chị trả lời (15/12/2026)

Mốc hiện tại: nhánh `feat/spec-13-12`, commit `eafec86`, giao diện mới v568 đã xong (sáng và tối).

## Chị đã chốt (Zalo 15/12, 08:35)

| # | Câu hỏi | Chị chốt | Việc phải làm |
|---|---|---|---|
| 1 | Chatbot AI | Giữ như app hiện tại: bản miễn phí 10 lượt/ngày, gửi lên máy chủ | Không đổi. Ghi rõ đây là ngoại lệ của luật "bản miễn phí không gửi chữ lên máy chủ". |
| 2 | 3 chỗ AI khác | Đồng ý cách em đề xuất | (a) Phần đọc "Bạn đang khó ở chỗ nào" bản miễn phí: bỏ AI, tạm để "còn ít dữ liệu" tới khi có 22 mẫu câu. (b) Đọc JD: đọc ngay trên điện thoại, không gửi lên máy chủ. (c) Gợi ý khi tự thêm chủ đề: bỏ AI, chỉ lấy từ bộ lựa chọn đã duyệt (`options-cell1/2.json`). |
| 3 | Người đã làm khảo sát 15 câu | Giữ kết quả cũ | Kết quả 15 câu vẫn hiện và vẫn dùng để tính. Lần làm sau (bấm "Cập nhật khảo sát") là bản 20 câu. |
| 4 | Nhìn lại một chặng | Bật lại theo luật mới: 8 ghi nhận trong 6 tuần | Bật `kWrChaptersVisible`, đổi luật theo `rules/chapters.json`. |
| 5 | Ghi nhận, chủ đề thực hành cũ | Giữ nguyên nếu không vướng | Xem mục "Dữ liệu cũ" bên dưới. |

### Dữ liệu cũ: giữ được, có một điểm cần làm

So sơ bộ mã tình huống: app cũ có khoảng 100 mã, bộ mới có 81, trùng khoảng 60. Khoảng 40 mã cũ (nhóm `S3`, `C3`, `A2`, `A4` kiểu cũ) không còn trong bộ mới.

Cách giữ mà không rối:
- Không xoá, không đổi mã trên ghi nhận cũ.
- Giữ tên của các mã cũ trong app như một danh sách "tình huống cũ": ghi nhận cũ vẫn hiện đúng tên, nhưng người dùng không chọn được mã cũ nữa.
- Các luật mới (ma trận 4 ô, chọn phép thử) chỉ đọc mã có trong bộ 81. Mã cũ vẫn được đếm ở Hành trình và Điểm lặp lại.
- Cần trả lời lại chị một dòng: "Giữ được ạ, ghi nhận cũ vẫn hiện đúng, chỉ là các tình huống cũ không có trong bộ mới sẽ không vào phần gợi ý mới."

## Thứ tự làm

### Đợt 1: trước họp thứ Hai 21/12
1. **Việc 3, ngưỡng:** gom mọi con số vào một file theo `rules/thresholds.json`; sửa lỗi D2 (lặp từ 2 lần ở mọi chỗ); thống nhất ngưỡng điều kiện (dưới 3.4 là yếu).
2. **Việc 5, kiểm văn phong:** bộ test chặn mã `S1` đến `A4`, dấu gạch ngang dài, từ cấm; chạy `checks/verify.py`.
3. **Ba chỗ AI (câu 2):** dừng gọi `wr-experience-read` (bản miễn phí), `wr-practice-suggest`; đọc JD ngay trên máy. Chỉ đổi phía app, không xoá hàm trên máy chủ (DB và máy chủ dùng chung 3 app).
4. **Bật lại chặng (câu 4)** theo luật 8 ghi nhận / 6 tuần, có test.
5. **Nút "Mang về Hôm nay" ở Ghi nhanh lưu thật:** người dùng tự chọn tình huống (sửa lỗi D1), lưu vào bảng ghi nhận đang có.
6. **Chốt 5 màn còn khác bản mẫu** (34, 37, 38, 39, 41): Duy chọn làm theo bản mẫu hay giữ.
7. **Bản test Android** gửi chị xem trước họp.

### Đợt 2: tuần 21/12
8. **Việc 4, nội dung mới:** nạp 81 tình huống, 20 câu khảo sát, 13 câu khảo sát tổ chức, bộ lựa chọn phép thử, 4 bước thực hành.
9. **Khảo sát 20 câu (câu 3):** màn 20 câu, giữ kết quả 15 câu cũ. Cần xem bảng `wr_sca_self_check_responses` có lưu được 20 câu không; nếu cần migration thì xin duyệt riêng trước.
10. **Tình huống 81 và dữ liệu cũ (câu 5):** như mục "Dữ liệu cũ" ở trên. Thêm tình huống mới lên Supabase cần migration, xin duyệt riêng.
11. **Việc 6, luật mới:** ma trận 4 ô theo 10 tiểu cấu phần, chọn phép thử, giới hạn 2 chủ đề cho bản miễn phí; nối vào màn Phát triển.
12. **Bản test iOS** khi chị đã làm xong 2 việc trên tài khoản Apple.

### Sau cùng
13. Tracking hành vi người dùng.
14. Web App.

## Quyết định thêm (15/12 chiều)
- **Màn 38 "Người đồng hành được đọc gì":** chị chốt giữ như hiện tại. Trợ lý trò chuyện vẫn đọc như bây giờ, không làm quyền theo từng ghi nhận, không sửa cơ sở dữ liệu hay máy chủ. Màn 38 trong app (/wr/ai-consent, phần công bố AI đã sửa ở Đợt 1) giữ nguyên.

## Còn chờ
- **22 mẫu câu "Điều nhận ra":** file `content/insight-templates.json` vẫn ghi `not_written`. Chưa có thì mục này để "còn ít dữ liệu". Nên nhắc chị trong buổi họp 21/12.
- **Tài khoản Apple:** chị nâng quyền Admin cho Duy và đồng ý điều khoản mới, nếu chưa làm.
- **Mọi migration Supabase:** xin duyệt từng cái.

## Luật khi làm
- Trước khi sửa hàm hay lớp nào: chạy GitNexus `impact`; trước khi commit: chạy `detect-changes`.
- Không commit, không push khi chưa được Duy đồng ý.
- Không đụng các thay đổi dở của bản 1.1.1 (`pubspec.yaml`, `codemagic.yaml`, `.gitignore`, `AGENTS.md`, `CLAUDE.md`, file GitNexus).
