# WorkReflection · hướng dẫn cho tác tử AI

Đọc file này trước. Sau đó đọc `README.md` để biết bản đồ file.

Gói này là **logic và nội dung đã chốt** của WorkReflection tính đến 13/12/2026. Nó không mô tả lại cách code cũ đang chạy. Nó nói hệ thống phải chạy ra sao.

Mã nguồn hiện có vẫn là nền để kế thừa. Gói này chỉ ghi phần đã thống nhất lại. Ở đâu gói này và mã nguồn nói khác nhau thì **gói này đúng**, trừ những chỗ có `"status": "not_written"`.

---

## Bất biến. Không được phá, trong bất kỳ hoàn cảnh nào.

**1. AI gắn nhãn và viết chữ. Luật tính toán và kết luận.**
Xếp ô ma trận, ngưỡng lặp lại, trạng thái điều kiện, chọn phép thử, cắt chặng: tất cả chạy bằng luật trên số. Lý do: hai người dùng có cùng dữ liệu phải ra cùng kết luận, và khi khách hàng doanh nghiệp hỏi vì sao hệ thống kết luận như vậy thì phải trả lời được. Khung SCA là tài sản của sản phẩm, nên nó nằm trong luật chứ không nằm trong prompt.

**2. Không bao giờ hiện mã tiểu cấu phần ra giao diện.**
`S1` đến `A4` là metadata nội bộ. Người dùng chỉ thấy tên tiếng Việt trong `rules/sca.json` → `labels`.

**3. Không sinh phép thử mới.**
80 câu thực hành và 57 lựa chọn trong `content/` đã qua ba vòng duyệt của cố vấn. Luật chọn trong bộ có sẵn. Không viết thêm, không diễn đạt lại.

**4. Mọi ngưỡng nằm trong `rules/thresholds.json`.**
Không viết số trực tiếp ở bất kỳ chỗ nào khác. Bản cũ có hai ngưỡng lặp lại khác nhau ở hai chỗ chính vì lý do này.

**5. Mọi chuỗi hiện ra giao diện phải qua `voice/style.json`.**
Bốn nhịp văn phong là bắt buộc với câu hệ thống. Nhịp 3, kèm một cách giải thích khác, là nhịp dễ bỏ nhất và là nhịp giữ cho sản phẩm không thành thầy bói. Câu không đạt thì **không hiển thị**, hệ thống lùi về trạng thái "còn ít dữ liệu". Không hiện câu sai rồi chờ người dùng báo.

**6. Không sinh nội dung khi chưa đủ dữ liệu.**
Mỗi phép đọc có điều kiện tối thiểu riêng. Dưới ngưỡng thì để trống và nói rõ là còn ít dữ liệu. Không suy diễn từ một hai ghi nhận, và không sinh hai câu gần giống nhau chỉ để người dùng thấy nội dung được cập nhật.

**7. Chữ người dùng không rời thiết bị ở bản miễn phí.**
Gắn nhãn và đọc JD chạy trên máy. Chỉ tầng viết câu ở bản Premium mới gửi đi, và phải xin phép rõ ràng đúng lúc mua.

---

## Trước khi kết thúc bất kỳ việc gì

```
python3 checks/verify.py
```

Phải thoát mã 0. Bộ kiểm đối chiếu các file trong gói với nhau: số lượng, trùng lặp, độ phủ bảng ánh xạ, phạm vi ba chiều, tính nhất quán của ngưỡng, và quét văn phong trên toàn bộ chuỗi hiện ra giao diện.

Nếu bạn sửa nội dung hoặc luật, chạy lại. Nếu nó báo lỗi, gói đang không nhất quán và **không được dùng làm nền cho hệ thống chính thức**.

Bộ kiểm phải chạy cả trên chuỗi do code sinh ra, không chỉ chữ tĩnh trong giao diện. Lỗi văn phong dễ xảy ra nhất nằm trong các hàm ghép câu.

---

## Thứ tự nên làm

1. Đọc `rules/` hết, theo thứ tự `sca` → `thresholds` → `matrix` → `chapters` → `premium` → `ai-layers`.
2. Đọc `defects/known-defects.json`. Hai lỗi trong mục `blocking` là hành vi **không được mang sang** hệ thống chính thức. D1 chính là chỗ tầng AI thứ nhất gắn vào.
3. Đối chiếu với mã nguồn hiện có, và với `reference/mockup-v568.html`. Phần nào đã làm đúng theo gói này thì giữ. Nhưng bản mẫu chỉ đúng về giao diện: code của nó vẫn còn nguyên các lỗi ở bước 2, nên đừng đọc nó như nguồn đúng về logic.
4. Dựng theo `rules/`, lấy nội dung từ `content/`.
5. Chạy `checks/verify.py`.

---

## Những chỗ chưa chốt, đừng tự quyết

| Việc | Trạng thái |
| --- | --- |
| 22 mẫu câu Điều nhận ra | Chưa viết. Phải viết tay và duyệt, không để AI sinh. Khuôn mẫu có trong `content/insight-templates.json`. |
| Ngưỡng tin cậy gắn nhãn | 0,85 và 0,60 là giả thuyết khởi đầu, chưa đo. Giai đoạn đầu chạy ngầm, không tự tính vào phép đếm nhu cầu khi người dùng chưa xác nhận. |
| Bộ 300 mẫu kiểm chứng | Chưa có. Tầng 1 chưa được ra khỏi chế độ chạy ngầm trước khi có nó. |
| Nơi chạy phiên âm giọng nói | Ưu tiên bộ nhận dạng sẵn có trên thiết bị. Chuyển máy chủ chỉ khi chất lượng không đạt, và phải xin phép riêng. |
| Phần mã hoá trong Chính sách bảo mật | Dev viết. |
| Nền tảng, lưu trữ, offline, đăng nhập, thanh toán | Chưa bàn. Hỏi chủ sản phẩm. |

Gặp một chỗ gói này không nói tới: **hỏi, đừng suy ra**. Một quyết định suy ra sai sẽ thành nền của hệ thống chính thức và rất khó gỡ về sau.

---

## Ba nhầm lẫn hay gặp

**Ba chiều Availability, Accessibility, Usability không đọc ra từ khảo sát.** Khảo sát 20 câu có 2 câu mỗi tiểu cấu phần, không suy ra được ba giá trị độc lập. Nó chỉ cho ra dải điều kiện để xếp ô. Ba chiều lấy từ cờ JD và từ ba nhánh của câu hỏi ở ô 2. Xem `rules/matrix.json` → `aau_sources`.

**Ánh xạ tình huống sang tiểu cấu phần không phải quyết định lúc chạy.** Nó là trường `dim` trong `content/situations.json`, bảng cứng đã chốt. AI chỉ trả về mã tình huống. Đừng đo độ chính xác của bước này như một chỉ số riêng; cái cần rà là bản thân bảng, làm một lần.

**Ghi nhanh và Lưu lại khoảnh khắc là một hàm.** Trong bản cũ là `openQuick` rồi `saveQuick`. Một lần sửa phủ cả hai đường. Đừng dựng hai luồng.
