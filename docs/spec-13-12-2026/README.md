# WorkReflection · gói đặc tả

Bản 13/12/2026. Nội dung trong `content/` được **trích thẳng từ bản dựng UX**, không gõ lại, nên không lệch được so với bản mẫu.

Nếu bạn là tác tử AI: đọc `AGENTS.md` trước.
Nếu bạn là người: đọc `AGENTS.md` để nắm các bất biến, rồi xem bản đồ dưới đây.

## Bản đồ

```
AGENTS.md                      các bất biến, thứ tự làm, những chỗ chưa chốt
CHANGELOG.md                   quyết định nào chốt ngày nào

rules/                         luật. Không có luật nào ở nơi khác.
  sca.json                     khung SCA, 10 tiểu cấu phần, hai nhóm ngoài khung, phạm vi ba chiều
  thresholds.json              MỌI ngưỡng. Không viết số ở chỗ khác.
  matrix.json                  ma trận nhu cầu × điều kiện, bốn ô, nguồn của ba chiều
  chapters.json                máy trạng thái chặng ở tab Hành trình
  premium.json                 ba cấp độ hiểu, ranh giới miễn phí và tính phí
  ai-layers.json               ba tầng AI: nơi chạy, vào, ra, điều cấm

content/                       nội dung đã duyệt. Trích từ bản dựng UX.
  situations.json              81 tình huống, kèm tiểu cấu phần và câu thực hành
  survey-conditions.json       20 câu khảo sát điều kiện làm việc, 2 câu mỗi tiểu cấu phần
  survey-org.json              13 câu khảo sát tổ chức, tuỳ chọn, ngoài ma trận
  options-cell1.json           36 lựa chọn phép thử cho ô 1
  ui-copy.json                 câu chữ hệ thống sinh ra lúc chạy, trước đây chỉ nằm trong mockup
  options-cell2.json           21 lựa chọn cho ô 2, 7 tiểu cấu phần × 3 nhánh
  insight-templates.json       22 mẫu câu Điều nhận ra · CHƯA VIẾT
  practice-steps.json          bốn bước của một chủ đề thực hành
  moods.json                   sáu trạng thái và góc đọc theo cảm xúc

voice/style.json               bốn nhịp văn phong và danh sách chặn, dạng máy đọc được
defects/known-defects.json     lỗi trong bản mẫu, không được mang sang
checks/verify.py               bộ kiểm toàn vẹn gói
reference/mockup-v586.html     bản mẫu tương tác · CHỈ để nhìn giao diện
```

## Bản mẫu không phải nguồn đúng

`reference/mockup-v586.html` là để nhìn giao diện và luồng màn hình. **Code bên trong nó vẫn còn nguyên các lỗi trong `defects/known-defects.json`**, trong đó có hai lỗi chặn: ghi nhận tự do không gắn tình huống, và hai ngưỡng lặp lại khác nhau ở hai chỗ. Đọc code của bản mẫu như nguồn đúng sẽ chép luôn cả lỗi sang hệ thống chính thức.

Nội dung trong `content/` thì trích từ chính bản mẫu này nên khớp tuyệt đối. Luật trong `rules/` thì không: nó nói hệ thống phải chạy ra sao, còn bản mẫu là nơi các lỗi được tìm ra.

## Chạy bộ kiểm

```
python3 checks/verify.py
```

Không cần cài gì thêm. Thoát 0 là gói nhất quán.

Bộ kiểm hiện báo 4 cảnh báo đã biết: một là 22 mẫu câu chưa viết, ba còn lại là từ tuyệt đối trong ba chuỗi nội dung cũ, cần người đọc lại và quyết định. Cảnh báo không chặn.

## Quy ước đọc file

Khoá bắt đầu bằng `_` là ghi chú cho người và cho tác tử, không phải dữ liệu.

`_voice` nói mỗi trường thuộc giọng nào. `user` là giọng của chính người dùng, xưng "tôi", và đúng như vậy. `system` là giọng hệ thống, phải theo đủ bốn nhịp và toàn bộ danh sách chặn. Nhầm hai giọng này là nhầm nặng nhất trong sản phẩm.

Trong `content/situations.json`, `dim` là tiểu cấu phần SCA, hoặc `P` cho nhóm trạng thái tích cực và `N` cho nhóm định hướng nghề nghiệp cá nhân. Hai nhóm này đứng ngoài khung SCA, không tham gia đếm nhu cầu, không vào ma trận.
