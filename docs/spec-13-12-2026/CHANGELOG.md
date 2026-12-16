# Quyết định đã chốt

Chỉ ghi quyết định và ngày. Không ghi lịch sử tranh luận.

## 13/12/2026 · chuẩn hiển thị

- Màn Lựa chọn hiển thị đúng những chủ đề người dùng đã và đang thực hành, không dư không thiếu. Gỡ bỏ danh mục 21 chủ đề viết cứng. Chủ đề chỉ sinh từ ghi nhận lặp lại, từ khoảng trống đọc ra từ ma trận, hoặc do người dùng tự thêm để theo dõi.
- Chủ đề đã đủ 4 bước không bị ẩn khỏi Lựa chọn. Nó xuống cuối danh sách kèm nhãn, để đọc lại được.
- Mọi danh sách thẻ trong app chỉ hiện tối đa 5 thẻ mới nhất, phần còn lại thu gọn sau một nút.
- Thẻ ở Nhật ký thực hành thu gọn mặc định, mở rộng khi cần, mở nhiều thẻ cùng lúc được.
- Khi chưa có dữ liệu, không đổ danh mục mẫu ra lấp chỗ trống và không hiện cùng một nội dung cho mọi người dùng. Hiện trạng thái khởi đầu nói rõ dữ liệu sinh từ đâu.
- Chi tiết ở `rules/display.json`. Bản mẫu `reference/mockup-v568.html` đã làm đúng các quy tắc này và bộ kiểm chặn nếu bản mẫu lệch.

## 13/12/2026 · vòng rà logic toàn hệ thống trước bàn giao

- Ranh giới tầng AI: AI chỉ gắn nhãn tình huống và viết câu. Mọi phép tính và kết luận chạy bằng luật cứng. AI không sinh phép thử mới.
- Gắn nhãn tình huống chạy **trên máy**, nhúng sẵn vector của 81 tình huống. Tầng viết câu tổng hợp chạy **trên máy chủ**, chỉ ở bản Premium, xin phép rõ ràng khi mua.
- Ghi nhanh và Lưu lại khoảnh khắc đều phải đi qua gắn nhãn. Hai đường này là một hàm trong bản cũ.
- Tải JD đẩy về ma trận để xét bối cảnh đã được thiết kế chưa. Cờ JD không đổi ô, chỉ tinh chỉnh phép thử được gợi ý.
- Ba chiều Availability, Accessibility, Usability **không** đọc ra từ khảo sát. Availability mặt khách quan lấy từ cờ JD; mặt nhận biết cùng Accessibility và Usability lấy từ ba nhánh của câu hỏi ô 2. Khảo sát 20 câu chỉ cho ra dải điều kiện để xếp ô. Ba chiều chỉ có nghĩa ở 7 tiểu cấu phần thuộc Cấu trúc và Hoạt động.
- Điều nhận ra giữ ở bản miễn phí, sinh bằng luật và mẫu câu, không gọi AI. Ba cấp độ hiểu: kết quả dữ liệu, Điều nhận ra, viết câu tổng hợp.
- Chặng: điều kiện tạo tách khỏi điều kiện chuyển. Tạo khi đủ 8 ghi nhận hợp lệ trải trong tối thiểu 6 tuần, chặng đầu tiên tạo ngay khi đạt ngưỡng. Chuyển khi tiểu cấu phần chiếm ưu thế mới giữ ổn định qua 3 ghi nhận hợp lệ liên tiếp. Không sinh chặng khi chưa có dữ liệu.
- Bỏ quy tắc "12 ghi nhận trải trên 8 tuần" cho dòng thời gian.
- Khảo sát tổ chức giữ bộ 13 câu đang có trong app. Ngân hàng câu hỏi phải cập nhật theo bộ này.
- Bản miễn phí thực hành tối đa 2 chủ đề cùng lúc. Ký ức nghề nghiệp tính phí.
- Ngưỡng tin cậy gắn nhãn khởi đầu 0,85 và 0,60, là giả thuyết chưa đo. Chỉ số chặn phát hành đo ở mức tiểu cấu phần, không ở mức tình huống.
- Phiên âm giọng nói ưu tiên bộ nhận dạng sẵn có trên thiết bị.

## 12/12/2026

- Phép đọc khoảng trống chạy ở mức 10 tiểu cấu phần, theo ma trận bốn ô. Hai ô nhu cầu thấp không sinh đề xuất thực hành.
- Khảo sát điều kiện làm việc chốt bộ 20 câu, 2 câu mỗi tiểu cấu phần.
- A1 xây lại về đúng trục gắn kết với mục tiêu tổ chức. Các tình huống về định hướng nghề nghiệp cá nhân tách thành nhóm riêng ngoài khung SCA.
- Tình huống trạng thái tích cực chỉ cần ghi nhận, không đưa ra giải pháp, và đứng ngoài ma trận.
- Gỡ mọi câu trấn an có nhắc tới công ty khỏi giao diện app.

## 11/12/2026

- Người đồng hành xưng "mình", ngôi thứ nhất số ít. Vẫn cấm hệ thống xưng "tôi". Trong câu hệ thống, "mình" không bao giờ chỉ người dùng.

## 15/10/2026 · bốn ngưỡng

- Sau khi người dùng bấm "Chưa đúng lắm", hệ thống đọc lại sau 3 lần nhìn lại nữa.
- Một tình huống cần lặp từ 2 lần trở lên mới vào danh sách đang quay lại.
- Khảo sát quá 3 tháng thì coi là cũ: thêm dòng nhắc cập nhật, không xoá kết quả, không khoá phần đọc.
