# Quyết định đã chốt

Chỉ ghi quyết định và ngày. Không ghi lịch sử tranh luận.

## 30/12/2026 · chốt sáu câu hỏi đối chiếu app và bản mẫu

Bản app và bản mẫu lệch nhau ở sáu chỗ, bạn dev lập bảng hỏi chốt từng cái. Kết quả ghi vào `display.json > profile_fields`.

**Thông tin của bạn** còn 6 trường. Bỏ Năm sinh và Giới tính: màn này tự ghi mục đích là đặt kết quả cạnh mặt bằng chung theo ngành và cấp bậc, hai trường đó không phải trục so sánh nào. Thêm Thành phố, vì Trà chiều là buổi gặp ngoài đời thật. Ngành nghề đổi từ tự gõ sang chọn danh sách 12 mục, vì gõ tự do thì "IT", "CNTT" và "Công nghệ thông tin" thành ba ngành.

**Tải JD giữ cách của app, không theo bản mẫu.** Bản mẫu chỉ nhắc người dùng tự xoá tên công ty; app làm hẳn ô gõ tên công ty để hệ thống tự xoá trước khi AI đọc. Cách của app an toàn hơn. Đây là chỗ bên dựng làm tốt hơn thiết kế.

**Ba thứ bắt buộc của kho ứng dụng** mà bản mẫu không vẽ nhưng phải có: Chính sách bảo mật (app đang thiếu, là blocker duyệt), Xoá tài khoản, và Khôi phục giao dịch đã mua kèm thông tin tự động gia hạn.

**Góc nhìn tổng thể không có cặp nút phản hồi**, dù các màn khác có. Cặp nút đó dành cho bản đọc, là chỗ hệ thống diễn giải. Góc nhìn tổng thể là dữ liệu. Hỏi người dùng có khớp không về một con số là hỏi sai chỗ.

Chốt ngày 05/10 về ô "Đã thử" ở Tự thêm chủ đề đã bị thay thế, không còn hiệu lực.

## 30/12/2026 · mười thẻ Điều nhận ra giống hệt nhau, và đăng ký Trà chiều

**Lỗi của bản mẫu, không phải của app.** Ô 3 và ô 4 dùng chung một mẫu câu, đúng theo thiết kế 10+10+1+1. Nhưng `genInsights()` vẫn sinh mỗi tiểu cấu phần một thẻ, nên khi nhiều tiểu cấu phần cùng rơi vào ô 3 hoặc ô 4 thì màn hình ra **mười thẻ chữ nghĩa giống hệt nhau**. Tái hiện được: người dùng có khảo sát nhưng chưa có ghi nhận nào thì cả 10 rơi vào ô 4.

Đã sửa: ô 1 và ô 2 giữ mỗi tiểu cấu phần một thẻ vì mẫu của chúng là riêng; ô 3 và ô 4 **gộp lại một thẻ mỗi ô**, kể tên các tiểu cấu phần nó bao gồm ("sự rõ ràng của vai trò và phạm vi, cách công việc được phối hợp và 8 chỗ khác"). Lịch sử nhận định vẫn ghi cho từng tiểu cấu phần bên trong thẻ gộp, nếu không thì lần sau không biết cái nào đã đọc rồi. Thêm cổng **INS-1**.

**Đăng ký Trà chiều.** Thêm nút "Đăng ký buổi này" dưới nút Zalo. `rules/tra-chieu-dang-ky.json` ghi cách nối tài khoản không bắt đăng nhập lại: mã chuyển phiên dùng một lần, hạn 30 đến 60 giây, gắn với cả người dùng và buổi, đổi bằng gọi server-to-server, rồi chuyển tiếp và gỡ mã khỏi thanh địa chỉ. Mở bằng trình duyệt hệ thống hoặc tab trong app, không dùng WebView trần vì không dùng chung cookie.

Ghi chú kho ứng dụng: Trà chiều là buổi gặp ngoài đời thật nên không thuộc diện phải thanh toán qua IAP. Thu tiền trên web là hợp lệ, khác với Premium của app.

## 25/12/2026 · rà dữ liệu viết tay, và nguyên tắc động lực

**Rà toàn bộ mockup tìm dữ liệu viết tay.** Không còn mảng mã tình huống viết cứng nào. Đối chiếu nội dung nhúng trong mockup với các tệp content: tình huống 90/90 khớp cả tiêu đề lẫn dim, 13 bộ lựa chọn khớp, 6 cảm xúc khớp, 20 câu khảo sát khớp. Không có trôi.

**Nhưng năm bộ câu chữ chỉ sống trong file HTML**, không tệp đặc tả nào đỡ: `PILLAR_DIFFICULTY`, `COND_SHAPE`, `DIMNOUN`, `GRP_LEAD`, `FIXWHAT`, cộng nhãn ba trụ. Đây chính là nguyên nhân chung của ba chỗ lệch trong ngày: bên dựng phải đọc ngược từ HTML. Đã đưa cả sáu ra `content/ui-copy.json` và thêm cổng **COPY-1** đối chiếu từng câu với bản mẫu, **COPY-2** kiểm DIMNOUN không lệch danh sách tiểu cấu phần so với `sca.json`.

Hai số viết cứng còn sót: `ago<=30` trong `repeats()` là bản sao thứ hai của cửa sổ 30 ngày, nay dùng `REPEAT_WINDOW`; ngưỡng hiện hình dạng của trụ nay có tên `PILLAR_SHAPE_MIN`.

**`rules/motivation.json`** ghi nguyên tắc về cơ chế khuyến khích, sau khi đề xuất cấp chứng nhận đổi quà bị bỏ. Câu hỏi để đối chiếu về sau: người dùng có thể làm gì để được nó nhanh hơn, và việc đó có làm bẩn dữ liệu chẩn đoán không. Cấm chuỗi ngày liên tục và huy hiệu đếm số ghi nhận.

## 25/12/2026 · nhãn loại thừa ở Hành trình, và ba điểm đối chiếu với app

**Nhãn loại trên từng thẻ.** Màn đã lọc theo một loại thì không nhắc lại tên loại trên mỗi thẻ nữa, vì tiêu đề màn đã mang đúng tên đó. Chỉ giữ ngày. Danh sách trộn nhiều loại (Ký ức nghề nghiệp, mục trong một chặng) thì vẫn hiện nhãn, vì không có cách nào khác để biết mỗi thẻ thuộc loại gì. Thêm cổng **JRN-1**.

**Tiền tố trong tiêu đề mục.** App đang thêm "Lần nhìn lại: " và "Lần đầu thử một cách khác: " vào tiêu đề. Hai tiền tố đó **không tồn tại ở bất kỳ đâu** trong mockup. Cùng loại lỗi với tiền tố tên chủ đề đã gỡ ở `theme_name_rule`. Thêm cổng **JRN-2** chặn cả hai.

**"Đang duy trì" là có chủ đích.** Mockup cũng hiện đúng như app: chủ đề đủ 4 bước mang nhãn trạng thái "Đang duy trì" trên thẻ ở màn Chủ đề thực hành, và xuất hiện trong khối "Đang duy trì" ở Nhật ký thực hành. Hai chỗ phục vụ hai việc khác nhau. Đã ghi vào `display.json > journey_lists` để lần sau không phải hỏi lại.

## 25/12/2026 · vì sao màn Lựa chọn trong app hiện cùng một bộ cho mọi chủ đề

Nguyên nhân chính nằm ở phía dev, nhưng gói đặc tả có phần tiếp tay.

**Phía dev.** Ba lựa chọn app đang hiện là "Thử một thay đổi nhỏ nhất", "Quan sát thêm một lần", "Đưa người khác vào cuộc". Hai trong ba nhãn đó **không tồn tại ở bất kỳ đâu** trong mockup hay trong nội dung đã duyệt. Nghĩa là app không dùng `options-cell1.json`, mà tự viết một bộ ba chung rồi hiện giống nhau cho mọi chủ đề. 36 lựa chọn ô 1 và 21 lựa chọn ô 2 đã duyệt từng câu đang nằm không. App cũng ghép thêm tiền tố "Hợp khi " vào trường `f`, trong khi trường đó đã là câu hoàn chỉnh, nên ra "Hợp khi hợp khi bạn đã biết…".

**Phía đặc tả.** Mục `display.json > choices_screen` mô tả rất kỹ màn này (chủ đề nào hiện ra, sinh từ đâu, chủ đề đã xong, ô tìm kiếm, quy tắc đặt tên) nhưng **chưa bao giờ nói lựa chọn bên trong mỗi chủ đề lấy từ đâu**. Nơi duy nhất nhắc tới là `matrix.json > cells.1.practice_source`, mà chỗ đó đọc như nguồn của ma trận chứ không phải của màn Lựa chọn. Đã bổ sung `choices_screen.option_source`: khoá theo tiểu cấu phần, thứ tự lùi, dim lấy từ đâu theo từng đường sinh chủ đề, và hai điều cấm.

**Trong mockup** cũng có một chỗ hụt nhỏ: hai chủ đề mẫu thiếu `dim` nên rơi về bộ của tiểu cấu phần đầu tiên trong trụ, và chốt lùi cuối cùng của `optsFor` là `S1` thay vì `GEN`. Đã sửa cả hai. Chủ đề người dùng tự đặt tên thì không suy ra được tiểu cấu phần, nay để `dim: null` có chủ đích và ghi rõ trong spec.

Thêm cổng **OPT-1** (màn Lựa chọn phải khoá theo tiểu cấu phần), **OPT-2** (đủ bộ cho cả 10 tiểu cấu phần), **OPT-3** (trường `f` không được mở bằng "Hợp khi", để tiền tố của app không gây lặp). Đã thử phá từng cổng.

## 25/12/2026 · chọn tình huống theo cảm xúc check-in (đảo lại quyết định sáng nay)

Sáng nay tôi viết vào `rules/deep-reflection.json` rằng **không được lọc theo tâm trạng**. Quyết định đó sai và đã được chủ sản phẩm đảo lại trong cùng ngày. Lý do: người dùng chọn "Đang vui" rồi mở Chiêm nghiệm sâu ra thấy toàn chuyện khó (bị ngắt lời, vai trò thay đổi, ý tưởng biến mất) thì lạc hẳn khỏi trạng thái của họ. Bản năng của dev khi thêm check-in năng lượng là đúng hướng; cái sai của họ chỉ là hỏi lại lần hai thay vì đọc giá trị màn Hôm nay đã có.

Quy tắc mới trong `rules/mood-situations.json`: 4 tình huống hợp với cảm xúc vừa check-in, 1 tình huống người dùng hay chọn gần đây. Chưa có cái hay chọn thì lấy đủ 5 theo cảm xúc. Chưa check-in thì quay về theo lịch sử ghi nhận. "Xem tình huống khác" vẫn ưu tiên nhóm của cảm xúc.

**Không gắn nhãn cảm xúc cho từng tình huống.** Mỗi cảm xúc trỏ tới một danh sách nhóm, nên tình huống mới thêm vào tự thừa hưởng theo `dim` của nó.

**Hai lần thử hỏng trước khi ra bản đúng.** Lần đầu cho "Đang vui" lấy P cộng C1, A4, A3: ba trong năm gợi ý hoá ra là chuyện khó, vì các tiểu cấu phần đó chứa chủ yếu tình huống vấn đề. Lần hai cho "Khá ổn" xen nhóm N: hiện ra "Tôi muốn nghỉ việc" và "Tôi không còn thấy mình thuộc về nơi này" cho người vừa nói họ thấy ổn. Kết luận ghi vào spec: **dim không mang dấu hiệu tích cực hay tiêu cực, chỉ nhóm P mang**. Hai cảm xúc không tiêu cực chỉ lấy nhóm P.

Cổng **DEEP-2** bị đảo lại cho đúng (trước đây nó cấm đúng cái bây giờ bắt buộc), thêm **DEEP-3** chặn việc độn nhóm khác vào cảm xúc không tiêu cực.

## 25/12/2026 · Chiêm nghiệm sâu, ngắt dòng tiếng Việt, và Góc nhìn tổng thể

**Vì sao bản app lệch ở Chiêm nghiệm sâu.** Hai nguyên nhân, cả hai thuộc về phía gói đặc tả chứ không phải phía dev. Thứ nhất, đặc tả không có mục nào mô tả luồng này. Thứ hai, mockup viết cứng một danh sách 5 mã tình huống ở bước 1, nên nhìn vào không đọc ra được quy tắc gì điều khiển danh sách đó; dev phải đoán và đã đoán là tâm trạng, rồi thêm một bước check-in năng lượng không có trong thiết kế.

Đã viết `rules/deep-reflection.json`: bốn bước, quy tắc chọn 5 tình huống, và những điều cấm. Đã thay danh sách viết cứng bằng quy tắc: 3 tình huống gần với những gì người dùng đang ghi, lấy luân phiên giữa các tiểu cấu phần, bỏ qua cái họ đã kể; 2 tình huống ở tiểu cấu phần khác để còn đường mở rộng. Người dùng mới hoàn toàn thì lấy ngẫu nhiên. Thêm cổng **DEEP-1** và **DEEP-2** chặn việc viết cứng danh sách trở lại và chặn việc lọc theo tâm trạng.

**Ngắt dòng tiếng Việt.** Tiếng Việt viết rời từng âm tiết nên trình duyệt ngắt được ở giữa một từ ghép: "Hôm nay không có gì đặc / biệt". `text-wrap: balance` không chữa được, vì với trình duyệt thì mỗi âm tiết là một từ. Lập `voice/no-break-pairs.json` với 75 từ ghép có trong chính nội dung của chúng ta, và hàm `nb()` dán chúng bằng khoảng trắng không ngắt lúc hiển thị. Đo trên 90 nút: 42 nút có từ ghép được dán, 0 cặp còn dấu cách thường.

**Góc nhìn tổng thể.** Các nhãn điều kiện là cụm danh từ theo quy tắc NT-7, đọc trần không khung dẫn thì từng cái như mảnh câu rơi. Thêm câu dẫn cho mỗi nhóm. Thêm khối **"Đọc hai phía lại thành một"**: nói rõ phía nào đang nặng hơn, bắt đầu từ tiểu cấu phần nào, và một nút đi tiếp. Ba trường hợp: hai phía cùng chỉ một chỗ, nặng về phía ghi nhận, nặng về phía điều kiện.

## 25/12/2026 · bộ sinh Điều nhận ra chạy được (D3 đóng)

Nạp 22 mẫu câu đã duyệt vào `content/insight-templates.json` và 9 tình huống vào `content/situations.json`, thư viện lên 90. Dựng bộ sinh trong mockup v581: `condBand`, `insBlock`, `insFill`, `genInsights`, `saveInsights`, `refreshInsights`. Sinh bằng luật, không gọi AI. Mã JS sinh thẳng từ nguồn soạn thảo để hai bên không lệch nhau.

**Một lỗi bản chất bắt được lúc chạy thử.** Lần đầu tôi cài "không sinh lại khi dữ liệu không đổi" thành "không trả về gì", nên xem lần thứ hai là màn hình rỗng. Đúng ra phải giữ nguyên bản đã tạo. Nay bước 3 có hai kết cục khác nhau và không được dùng lẫn: một chuỗi lý do thì chặn hẳn, còn `KEEP` thì không viết lại nhưng vẫn hiện bản cũ. Khảo sát thiếu hoặc quá hạn phải chặn hẳn và **gỡ bản cũ xuống**, vì bản cũ đang khẳng định về điều kiện.

Hai chuỗi lý do lọt ra màn hình mà không dấu, đã sửa.

**Đã bay đủ các nhánh gãy** như cố vấn yêu cầu: khảo sát thiếu, khảo sát quá 92 ngày, còn tình huống trong hàng chờ xác nhận (chỉ chặn ô 3), dữ liệu không đổi, dữ liệu đổi thật, nhãn bị từ chối, và ô ma trận lật 3 sang 1 khi nhu cầu chạm `need_min`. Nhãn bị từ chối thì ghi nhận vẫn được giữ nhưng không vào nhu cầu, không vào điểm lặp lại, không vào hàng chờ.

`.lchev` để ở 12px, ngoài thang chữ. Chỉ hiện khi danh sách quá 5 mục nên lần quét trước không chạm tới; nay quét có bung hết danh sách. Đã về 13px.

## 24/12/2026 · vòng cố vấn thứ ba

Ba chỗ trong mẫu câu: Ô1-C1 bỏ suy đoán trạng thái người kia, Ô3 và Ô4 tách hai nguồn dữ liệu thành hai câu để bỏ đại từ không rõ đối tượng. Cố vấn chỉ nêu Ô4, nhưng Ô3 có y hệt cấu trúc nên sửa luôn. Sửa Ô1-C1 xong thì lòi ra nhịp 2 lặp cùng một cụm ba lần trong một mẫu, đã viết lại.

Hai câu thực hành không được vượt quyền quyết định của người dùng: S2-N3 đổi từ "đề nghị chọn một nơi làm nơi ghi chính" sang hỏi nhóm có thống nhất được không; A4-N4 đổi sang trao đổi về cơ hội thay vì hỏi có hay không.

**Trường `boundary`**, nội bộ, cho mỗi tình huống mới: ranh giới phân biệt với tiểu cấu phần gần nhất. Khai báo trong `_voice` là `internal` nên cổng văn phong bỏ qua, vì trường này được phép nhắc mã tình huống. Cố vấn nêu ví dụ cho 3 tình huống, viết cho cả 9.

**`checks/label-test-pairs.json`**: bộ kiểm thử phân loại, 9 cặp dựng từ chính các trường `boundary`, kèm nguyên tắc phân biệt C3-N4 với C2-03 theo chủ thể. Thêm cổng **BND-1** kiểm mọi mã trong `boundary` có thật; thử phá bằng một mã bịa thì nó báo lỗi.

Thêm hai điều kiện không sinh cho ô 3: còn tình huống trong hàng chờ xác nhận thì chưa được khẳng định người dùng chưa có tín hiệu nhu cầu; và "chưa chạm tới" phải nghĩa là chưa có tình huống nào ánh xạ vào, không phải hệ thống chưa kịp nhận diện.

## 24/12/2026 · soạn nội dung D3 và D6, qua hai vòng cố vấn

22 mẫu câu Điều nhận ra và 9 tình huống bổ sung cho S2, C3, A4. Cả hai qua `checks/verify.py`: 0 lỗi.

**Một lỗi thật lòi ra từ góp ý về câu chữ.** Cụm từ cũ thay vào `{trang_thai_dieu_kien}` là "nâng đỡ chưa đều", chứa từ cấm "đều", và `chưa đều` không nằm trong `exempt_phrases`. Cả bộ kiểm riêng lẫn `verify.py` đều không bắt được, vì chúng chỉ soi khuôn mẫu, nơi từ đó còn nấp sau biến. Lệch này ảnh hưởng toàn bộ 10 mẫu ô 2 và mẫu ô 4, tức là mọi Điều nhận ra rơi vào dải đó lúc chạy thật. Đã đổi bảng cụm từ và thêm cổng **TPL-3** kiểm trên câu đã điền, lần lượt với cả bốn dải. Thử phá: đặt lại cụm cũ thì TPL-3 báo lỗi.

Cổng **TPL-1** trước đây đọc cờ `_status` đặt tay nên báo sai khi slots đã đầy. Nay đọc thẳng từ slots và báo lỗi nếu cờ nói ngược với nội dung.

**A4-N3 bị loại.** Lõi trải nghiệm trùng S2-09: nêu ra, được ghi nhận, rồi không ai theo tiếp. Điểm TF-IDF chỉ 0,20 nên phép đo không bắt được, mắt người mới thấy. Thay bằng **A4-N4** mở sang khía cạnh khác, năng lực đổi mà phạm vi công việc chưa đổi theo; đo lại với S2-09 còn 0,05.

Ghi thêm vào `insight-templates.json`: luồng sinh 5 bước, yêu cầu lưu lịch sử nhận định, bảng đối chiếu năm quy tắc đã có sẵn ở chỗ khác, và cảnh báo rằng biến điều kiện **không** nối với Availability / Accessibility / Usability (ba chiều đó không đọc ra từ khảo sát, xem `AGENTS.md`).

## 24/12/2026 · hai đường sinh chủ đề còn sót

Rà lại `rules/display.json` thì thấy chủ đề có ba đường ra đời, không phải hai. Đường thứ ba, sinh từ khoảng trống ma trận, có hai nhánh trong mã (`toGapTheme` cho ô 1, `toGapTheme2` cho ô 2) và **không nhánh nào ghi mục vào Hành trình**. Nên chủ đề sinh từ khoảng trống không bao giờ xuất hiện ở "Chủ đề đã gọi tên", dù spec liệt kê nó ngang hàng hai đường kia. Đã thêm mục cho cả hai, cùng khuôn với các đường khác. Phụ đề của chúng cũng đang ghép `DIMLABEL` vào giữa câu, đã đổi sang `DIMNOUN`.

`display.json` trước đây nói chủ đề sinh khi lặp lại đủ `need_min`. Sai sau khi tách ngưỡng: phải là `theme_name_min`. Đã sửa, và ghi thêm vào đó quy tắc đặt tên chủ đề cùng yêu cầu mọi đường sinh đều phải ghi một mục Hành trình.

Con số 3 trong `content/insight-templates.json` ("chưa có thêm 3 ghi nhận hợp lệ kể từ nhận định trước") nằm trong chuỗi chữ, không có tên. Đã tách thành `insight_refresh_min` trong `thresholds.json`.

Xác nhận lại: phần **người dùng tự thêm chủ đề** đã chốt từ trước và chốt là GIỮ. `display.json` ghi rõ đó là đường thứ ba và là hành động của người dùng, không phải gợi ý của hệ thống. Thứ bị gỡ ở v568 là danh mục 21 chủ đề viết cứng (D10), một việc khác.

## 24/12/2026 · năm việc chốt sau buổi rà logic

**Tách hai ngưỡng.** `need_min` trước đây gánh hai việc. Nay `need_min = 2` cho ô ma trận và danh sách đang quay lại, `theme_name_min = 3` cho việc hệ thống gọi tên một chuyện đang quay lại. Lý do giữ 2 cho ma trận ghi trong `thresholds.json`: mô phỏng cho thấy với ngưỡng 3 thì người dùng cần 6 đến 10 ghi nhận trong cùng một cửa sổ 30 ngày mới có một tiểu cấu phần chạm ô 1 hay ô 2, trong khi người ghi đều đặn chỉ khoảng 4 đến 6. Không còn số nào viết cứng trong mã. Trục nhu cầu cũng được đưa về đúng cửa sổ 30 ngày, trước đây đếm cả lịch sử nên chỉ đi một chiều.

**Ghi nhanh gắn được tình huống.** `saveQuick()` gọi bộ gán nhãn rồi hỏi xác nhận trước khi gắn. Trên ngưỡng tự động thì hiện tên tình huống với hai nút Đúng rồi và Không phải; Không phải mở hai lựa chọn gần nhất. Giữa hai ngưỡng thì nói rõ là chưa đủ chắc. Dưới ngưỡng thì lưu không nhãn. Bộ đo trong bản mẫu là TF-IDF nhân thêm biên độ giữa ứng viên nhất và nhì, ghi rõ là phép quy đổi tạm trong `ai-layers.json`.

**Góc nhìn tổng thể kết luận ở mức tiểu cấu phần.** Trước đây so sánh ở mức ba trụ, trái với `matrix.json`. Thêm bộ `DIMNOUN` vì `DIMLABEL` là câu hỏi, nhét vào giữa câu trần thuật thì vỡ ngữ pháp.

**Nút Chưa đúng lắm mở đường sửa.** Một tấm dùng chung cho câu tâm thế, dòng thời gian và điểm lặp lại: hỏi chỗ nào chưa đúng, người dùng sửa nhãn tình huống, mức điều kiện, hoặc bổ sung điều còn thiếu. Luật chạy lại trên đầu vào mới. Không cho sửa thẳng câu chữ, để hai người có cùng dữ liệu vẫn ra cùng kết luận.

**Gộp bốn đường sinh tên chủ đề.** Một hàm `themeName()`: tên chủ đề là hướng thực hành, không phải câu mô tả vấn đề, và không tiền tố. Bỏ `Bắt đầu thực hành: ` và `Thử khác đi: `; chữ Bắt đầu thực hành xuống phụ đề. Tiêu đề mục trong Hành trình dùng đúng tên chủ đề.

Bỏ ba hàm chết: `choose`, `setSub`, và `gapOf` được giữ lại vì thực ra có dùng qua `DIMS.map(gapOf)`. Thêm cổng DSP-8 đến DSP-12 và THR-1 vào `checks/verify.py`, mỗi cổng đã thử phá để chắc là nó báo lỗi thật.

## 24/12/2026 · khoá cỡ chữ về đúng thang

- Các nút không đặt cỡ chữ rơi về mặc định trình duyệt 13.333px, lệch khỏi thang 11.5, 13, 15, 17, 20, 24. Thấy rõ nhất ở sáu thẻ cảm xúc. Đặt cỡ cho `.mood-tile`, `.icon-btn`, và một dòng nền cho mọi nút, ô nhập.
- Thêm `text-size-adjust: 100%`. Thiếu dòng này thì iOS tự phóng chữ lên, và đó là một lý do bản app trông chữ to hơn mockup.
- Đo lại trên 10 màn: không còn cỡ chữ nào ngoài thang.

## 24/12/2026 · khoá cả màn Nhìn lại dòng thời gian

- Cả màn thuộc Premium, không tách tầng nữa. Khi chưa mở khoá, màn chỉ có thẻ mời mở khoá, không lộ số liệu chặng nào. Đã kiểm tự động: chưa mở khoá thì không có chuỗi "Chặng N" nào trên màn.
- Thẻ vào ở tab Hành trình ghi rõ Premium khi chưa mở khoá, để người dùng biết trước thay vì bấm vào gặp tường.
- Mở khoá rồi thì chữ Premium biến mất khỏi cả thẻ vào lẫn màn. Đã kiểm: số lần xuất hiện bằng 0.

## 24/12/2026 · lỗi khảo sát dừng ở câu 15

- Sửa lỗi khảo sát chỉ chạy 15 câu rồi tự đóng. Hàm `answerSca` có số 14 viết cứng từ hồi bộ còn 15 câu, nay đổi thành `SCA_N-1` nên bộ nào cũng chạy hết. Đã chạy thử đủ 20 câu.
- Thêm tầng ba "Viết câu tổng hợp" vào màn Nhìn lại dòng thời gian, khoá Premium. Tầng một là số liệu chặng và tầng hai là ba dòng mới nổi lên, thôi quay lại, vẫn giữ, cả hai vẫn miễn phí theo cấu trúc phân tầng đã chốt.
- Khi đã mở khoá thì không hiện chữ Premium ở đâu trên màn. Premium là thông tin phía sau, không phải nhãn dán lên nội dung. Chữ đó chỉ xuất hiện trên thẻ mời mở khoá.
- Sửa hai câu hệ thống tự xưng "mình" ở phần phản hồi Điểm lặp lại.

## 22/12/2026 · NT-7, chuẩn hoá bộ nhãn điều kiện

- Viết lại cả 60 nhãn điều kiện về một dạng: mệnh đề trần thuật ngắn, mở đầu bằng danh từ làm chủ ngữ, không mở đầu bằng động từ trần. Trước đây cột giữa là cụm danh từ với bảy đầu từ khác nhau, đứng cạnh hai cột kia vốn là câu, nên ba nhóm trên màn điều kiện đọc thấy lệch.
- Cột giữa nay diễn đạt đúng nghĩa thất thường: "lúc có, lúc không", thay cho cụm danh từ trung tính.
- Sửa 8 câu vừa gọi người đọc là "bạn" vừa dùng "mình" cho chính họ. Đây là lỗi trộn ngôi, gồm cả GT-1.
- Đồng bộ `rules/sca.json` với bản mẫu: bộ nhãn tiểu cấu phần ở đặc tả vẫn là bản cũ có "tôi" và "chúng ta", lệch với bản mẫu đã sửa từ 18/12.
- Sửa hai câu hệ thống tự xưng "mình" ở trạng thái rỗng, trong mã nguồn nên bộ kiểm chưa soi được.
- Mở rộng VOI-6: bắt mọi câu hệ thống vừa gọi "bạn" vừa dùng "mình" cho chính người đọc, tha cho thành ngữ một mình, chính mình, bản thân mình, thu mình. Bản cũ chỉ bắt hai cụm cố định nên để lọt GT-1.

## 21/12/2026 · chữ không còn rớt dòng

- Thẻ nghe ở màn Hôm nay đổi từ "Nghe 2 phút cho lúc …" thành "Dành cho lúc …". Thời lượng đã có ngay dưới ở đồng hồ 0:00 / 2:00 nên câu cũ nói thừa.
- Thêm quy tắc cân dòng cho toàn app. Tiêu đề và nhãn nút dùng `text-wrap: balance`, đoạn văn dùng `text-wrap: pretty`. Tiếng Việt nhiều từ ghép nên rất dễ rớt một tiếng xuống dòng cuối, đọc thành hai mảnh rời.
- Đo trên 19 màn: số khối chữ có dòng cuối ngắn hơn 42% chiều rộng giảm từ 41 xuống 18, và chỗ tệ nhất từ 6% lên 20%. Dưới 42% là mức bình thường của chữ xếp dòng.
- Dấu › không còn đứng một mình ở dòng dưới. Ba chỗ nối với chữ đứng trước bằng khoảng trắng không ngắt.
- Hàng hai nút ở khối Ghi lại nay co theo nội dung, nhãn "Chiêm nghiệm sâu" gọn một dòng. Lớp `.two.tight`, ba hàng `.two` còn lại giữ nguyên.
- Rút gọn chữ gợi ý ở thanh chọn chủ đề cho vừa khung, không còn bị cắt bằng dấu ba chấm.

## 21/12/2026 · giá Premium

- Màn mở khoá nay hiện hai gói chọn được: 70.000đ mỗi tháng và 499.000đ mỗi năm. Mặc định chọn gói năm. Nhãn nút đổi theo gói đang chọn.
- Gói năm ghi kèm mức quy đổi khoảng 41.600đ một tháng và khoản tiết kiệm 341.000đ so với trả theo tháng. Hai con số này tính từ giá, không gõ tay.
- Bỏ dòng cũ "khoảng 42.000đ / tháng", vì nó là mức quy đổi của gói năm nhưng đặt như một mức giá riêng nên dễ hiểu nhầm.
- Nền hộp giá chuyển từ mã màu cứng `#F8F5F1` sang token `--bg-subtle`.
- Lớp CSS của hai gói đặt tên `.payopt`. Tên `.prow` đã dùng cho dòng hồ sơ, đặt trùng sẽ hỏng toàn bộ màn hồ sơ.

## 21/12/2026 · gộp dòng thời gian vào chặng, xử lỗi D7

- Tab Hành trình trước đây có ba thứ cùng nói về một việc: thẻ "Hành trình theo chặng", thẻ "Nhìn lại dòng thời gian", và bên trong sheet dòng thời gian còn một danh sách chặng nữa khoá Premium. Gộp cả ba thành một màn duy nhất tên "Nhìn lại dòng thời gian".
- Đoạn diễn giải nay sinh từ ghi nhận thật. Mỗi chặng so với chặng trước để tìm điều mới nổi lên, điều thôi quay lại, điều vẫn giữ, kèm số lần của cả hai chặng. Trước đây là ba đoạn viết cứng giống nhau cho mọi người dùng.
- Gỡ `TIMELINE`, `CHAPTERS`, `openTimeline`, `openChapter`, `answerChapter`. Đây là lỗi D7, nay đã xong.
- Bỏ paywall của phần chặng. Theo cấu trúc phân tầng đã chốt, đây là tầng hai sinh bằng luật nên thuộc bản miễn phí. Tầng ba viết câu tổng hợp vẫn là Premium.
- Giữ hai nút xác nhận Đúng với mình và Chưa đúng lắm, nối vào ngưỡng đọc lại.

## 20/12/2026 · nền phụ đổi sang Soft Blue

- `--bg-subtle` đổi từ màu đào `#F4EAE0` sang Soft Blue `#DCE5EF`. Màu đào chiếm diện tích lớn và làm giao diện giống trang giấy. Token này nuôi ô tìm kiếm, chip, nút phụ và khối thông tin, nên đổi một dòng là đổi cả hệ.
- Theme tối giữ nguyên `#313961`, vốn đã là xanh navy.
- Giữ nguyên nút hành động `#EB8375`. Có đề xuất đổi sang `#FF6859` nhưng màu đó rực và tạo cảm giác gấp gáp, không hợp với người dùng đang căng thẳng. Chữ trắng trên `#FF6859` cũng chỉ đạt 2.85, không qua được ngưỡng.
- Giữ nguyên teal `#197076`. Đề xuất `#27847D` rớt ngưỡng ở ba trên bốn nền, và làm tối cho đạt thì quay về gần đúng màu đang dùng.

## 18/12/2026 · đợt hai, sửa nhãn và trạng thái rỗng

- Bỏ "Training / Workshop" ở thẻ Mở rộng, thay bằng "Khoá học và Trà chiều". App tiếng Việt không dùng nhãn tiếng Anh.
- Thẻ Chủ đề thực hành đếm lại theo số chủ đề đang thử, không đếm cả chủ đề đã đi hết bốn bước. Phụ đề thẻ ghi "Điều bạn đang thử" nên con số phải khớp, và đây cũng là con số mà giới hạn hai chủ đề của bản miễn phí dựa vào.
- Màn Điểm lặp lại thêm dòng nói rõ ngưỡng: một chuyện cần quay lại từ 2 lần trở lên trong 30 ngày mới hiện. Trạng thái rỗng viết lại cho cùng ý.

## 18/12/2026 · bổ sung màn còn thiếu và sửa giọng nhãn

- Dựng màn Hành trình theo chặng trong bản mẫu, đủ bốn trạng thái theo `rules/chapters.json`. Không sinh chặng khi chưa có dữ liệu, không dữ liệu viết cứng.
- Dựng khối Đang duy trì trong Nhật ký thực hành, dành cho chủ đề đã đi hết bốn bước. Giữ trong Nhật ký, không tách thành màn riêng.
- Viết lại cả mười nhãn tiểu cấu phần. Bản cũ để hệ thống xưng "tôi" ở sáu nhãn và dùng "chúng ta" gộp nhóm ở hai nhãn, trái quy tắc chốt ngày 11/12. Nhãn này nằm trong mã nguồn nên bộ kiểm chưa soi được, xem mục NT-8 trong bản bàn giao 18/12.
- Sửa phụ đề thẻ Ký ức nghề nghiệp cho khớp nội dung màn. Đây là lỗi D9.
- Thêm dòng quy mô buổi vào màn chi tiết Trà chiều.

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
