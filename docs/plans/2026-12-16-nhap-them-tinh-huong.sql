-- ĐÃ CHẠY trên database thật ngày 16/12/2026 (Duy duyệt). Chạy lại vô hại: chỉ thêm khi chưa có.
-- Không đặt trong supabase/migrations để không ai lỡ đẩy lên.
-- Nguồn: docs/spec-13-12-2026/content/situations.json (81 mục, bản 13/12/2026).
-- Cơ sở dữ liệu dùng chung 3 app: thêm dòng mới, và chỉ bỏ dấu "đã nghỉ" ở 7 dòng cũ.
--
-- Vì sao cần: wr_career_memory_events.situation_code tham chiếu wr_situations(code)
-- và story_id tham chiếu wr_stories(story_id). Mã chưa có trong bảng thì lưu ghi nhận hỏng.
--
-- ĐỔI MÃ 3 tình huống: bộ mới dùng lại mã cũ đã nghỉ nhưng cho câu khác nghĩa. Giữ mã
-- cũ cho câu cũ (ghi nhận cũ không đổi nghĩa), câu mới nhận mã mới:
--   S1-06 (trong file khách) -> S1-N1: Tôi phải tự nghĩ ra cách làm vì chưa ai làm việc này trước đây
--   S1-09 (trong file khách) -> S1-N2: Tôi mất nhiều thời gian tìm hiểu quy định thay vì làm việc
--   S2-09 (trong file khách) -> S2-N1: Việc cần điều chỉnh sau khi nhìn lại thường không ai theo dõi tiếp
--
-- Quy đổi need: Structure -> ro_rang, Connection -> ket_noi, Adaptability -> thich_nghi.
-- pillar lấy chữ đầu của dim. subgroup và mood để NULL (bộ mới không còn hai trường này;
-- ràng buộc subgroup cũ không có A2, C3). text_en NULL: khách chưa gửi bản tiếng Anh.
-- App đọc nội dung từ assets/seed, nên các cột này chỉ để giữ bảng khớp và đủ khoá.

begin;

-- Phần 1: 12 mã mới. "do nothing" = nếu mã đã có thì bỏ qua, không đè.
insert into public.wr_situations
  (code, text, text_en, sca_dimension, human_need, pillar, subgroup, mood, valence)
values
  ('S1-N1', 'Tôi phải tự nghĩ ra cách làm vì chưa ai làm việc này trước đây', NULL, 'S2', 'ro_rang', 'S', NULL, NULL, 'thach-thuc'),
  ('S1-N2', 'Tôi mất nhiều thời gian tìm hiểu quy định thay vì làm việc', NULL, 'S3', 'ro_rang', 'S', NULL, NULL, 'thach-thuc'),
  ('S2-N1', 'Việc cần điều chỉnh sau khi nhìn lại thường không ai theo dõi tiếp', NULL, 'A4', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A2-N1', 'Việc được giao dồn vào một lúc, rồi lại trống', NULL, 'A2', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A2-N2', 'Nhóm tôi chạy một nhịp, bên kia chạy nhịp khác', NULL, 'A2', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A2-N3', 'Có việc mới, mỗi người bắt đầu một lúc khác nhau', NULL, 'A2', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A1-N1', 'Không ai nói rõ tổ chức đang đi về đâu', NULL, 'A1', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A1-N2', 'Tôi không biết việc mình làm tạo ra điều gì', NULL, 'A1', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A1-N3', 'Mục tiêu đổi liên tục mà không ai giải thích vì sao', NULL, 'A1', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A1-N4', 'Trong họp, không ai nhắc tới mục tiêu chung', NULL, 'A1', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('C3-N1', 'Tôi góp ý nhưng cuộc trao đổi nhanh chóng thành tranh cãi', NULL, 'C3', 'ket_noi', 'C', NULL, NULL, 'thach-thuc'),
  ('C3-N2', 'Tôi nhận được góp ý nhưng không biết phải sửa gì', NULL, 'C3', 'ket_noi', 'C', NULL, NULL, 'thach-thuc')
on conflict (code) do nothing;

insert into public.wr_stories
  (story_id, title, sca_dimension, human_need, situation,
   pillar, subgroup, mood, valence,
   story_content, reflection_question, self_reflection, aha_message, practice_action)
values
  ('S1-N1', 'Tôi phải tự nghĩ ra cách làm vì chưa ai làm việc này trước đây', 'S2', 'ro_rang', 'Tôi phải tự nghĩ ra cách làm vì chưa ai làm việc này trước đây', 'S', NULL, NULL, 'thach-thuc', 'Lần đầu tiên có người làm việc này, chẳng có tiền lệ nào để tham khảo nên tôi phải tự mày mò cách làm từ đầu.', 'Bạn cảm thấy thế nào khi phải tự tạo ra con đường thay vì đi theo con đường có sẵn?', 'Điều gì giúp bạn tự tin hơn khi làm điều chưa có tiền lệ?', 'Không có quy trình sẵn có thể là gánh nặng, nhưng cũng là cơ hội để định hình cách làm cho những người sau.', 'Lần tới khi làm việc chưa có tiền lệ, tôi sẽ thống nhất trước với người liên quan một cách làm thử và điểm cần kiểm tra, rồi điều chỉnh sau lần thực hiện đầu tiên.'),
  ('S1-N2', 'Tôi mất nhiều thời gian tìm hiểu quy định thay vì làm việc', 'S3', 'ro_rang', 'Tôi mất nhiều thời gian tìm hiểu quy định thay vì làm việc', 'S', NULL, NULL, 'thach-thuc', 'Trước khi bắt đầu, tôi phải lục lại nhiều tài liệu rồi đi hỏi nhiều người, chỉ để biết mình được phép làm gì.', 'Thời gian đó ảnh hưởng thế nào đến cảm giác hiệu quả của bạn trong công việc?', 'Có quy định nào bạn thấy nên được ghi lại rõ ràng hơn ở một nơi dễ tìm hơn không?', 'Sự rõ ràng không chỉ giúp bạn làm đúng ngay từ đầu, mà còn tối ưu tốc độ vì loại bỏ được thời gian chờ đợi và tìm kiếm thông tin.', 'Lần tới khi cần tra cứu quy định, tôi sẽ hỏi người phụ trách hoặc tìm nguồn chính thức, rồi lưu lại đường dẫn để có thể tra cứu nhanh hơn.'),
  ('S2-N1', 'Việc cần điều chỉnh sau khi nhìn lại thường không ai theo dõi tiếp', 'A4', 'thich_nghi', 'Việc cần điều chỉnh sau khi nhìn lại thường không ai theo dõi tiếp', 'A', NULL, NULL, 'thach-thuc', 'Có lần cả nhóm họp nhìn lại và thống nhất vài điều cần thay đổi. Nhưng rồi vài tuần sau, mọi thứ vẫn y như cũ và không ai nhắc lại nữa.', 'Chuyện này ảnh hưởng thế nào đến niềm tin của bạn vào những buổi nhìn lại sau đó?', 'Theo bạn, điều gì khiến những điều chỉnh đã thống nhất không được thực hiện?', 'Một buổi nhìn lại khó tạo ra thay đổi thực chất nếu không ai nhận việc theo dõi hành động sau đó.', 'Tuần này, tôi sẽ thử chọn một điều đã thống nhất trước đây và kiểm tra xem nó đã được thực hiện chưa.'),
  ('A2-N1', 'Việc được giao dồn vào một lúc, rồi lại trống', 'A2', 'thich_nghi', 'Việc được giao dồn vào một lúc, rồi lại trống', 'A', NULL, NULL, 'thach-thuc', 'Có hôm tôi nhận ba việc cùng một buổi, có hôm lại chẳng có gì rõ ràng để làm. Tôi không đoán được tuần tới sẽ như thế nào.', 'Nhịp giao việc thất thường ảnh hưởng tới cách bạn sắp xếp công việc ra sao?', 'Bạn thường dựa vào điều gì để đoán khối lượng việc sắp tới?', 'Khi việc dồn rồi trống, phần khó nhất thường không phải khối lượng, mà là việc bạn không thể dự trù trước nên lúc nào cũng phải ở trạng thái chờ.', 'Tuần này, tôi sẽ ghi lại lượng việc nhận mỗi ngày, để có cơ sở trao đổi về nhịp giao việc.'),
  ('A2-N2', 'Nhóm tôi chạy một nhịp, bên kia chạy nhịp khác', 'A2', 'thich_nghi', 'Nhóm tôi chạy một nhịp, bên kia chạy nhịp khác', 'A', NULL, NULL, 'thach-thuc', 'Nhóm tôi chốt theo tuần, phòng ban phối hợp lại chốt theo tháng. Việc của tôi phải chờ, rồi đến lúc họ xong thì tôi lại phải làm gấp.', 'Khoảng chênh nhịp giữa hai bên khiến bạn phải xoay xở thế nào?', 'Bạn có biết vì sao bên kia đang chạy theo nhịp đó không?', 'Hai nhịp lệch nhau thường không phải vì bên nào chậm, mà vì chưa có ai đặt hai lịch cạnh nhau để tìm điểm gặp.', 'Tuần này, tôi sẽ hỏi mốc chốt của bên phối hợp, rồi đặt cạnh mốc của nhóm mình.'),
  ('A2-N3', 'Có việc mới, mỗi người bắt đầu một lúc khác nhau', 'A2', 'thich_nghi', 'Có việc mới, mỗi người bắt đầu một lúc khác nhau', 'A', NULL, NULL, 'thach-thuc', 'Việc mới được thông báo trong cuộc họp, nhưng vài ngày sau tôi mới biết người khác đã bắt tay vào từ hôm đó. Tôi thành người chạy sau.', 'Việc mọi người bắt đầu lệch nhau tạo ra khó khăn gì cho phần việc của bạn?', 'Lần gần nhất, bạn biết việc mới đã khởi động qua đâu?', 'Khi mỗi người bắt đầu một lúc, điều thiếu thường không phải thông báo, mà là một mốc chung để cả nhóm cùng khởi động.', 'Tuần này, khi có việc mới, tôi sẽ hỏi lại mốc bắt đầu chung trước khi rời cuộc họp.'),
  ('A1-N1', 'Không ai nói rõ tổ chức đang đi về đâu', 'A1', 'thich_nghi', 'Không ai nói rõ tổ chức đang đi về đâu', 'A', NULL, NULL, 'thach-thuc', 'Tôi làm đúng phần việc được giao, nhưng nếu có ai hỏi công ty đang hướng tới điều gì trong năm nay thì tôi không trả lời được.', 'Việc không thấy bức tranh lớn ảnh hưởng tới cách bạn làm việc ra sao?', 'Bạn đang hình dung mục tiêu chung qua những gì mình nghe được từ đâu?', 'Làm việc mà không thấy bức tranh lớn giống như ghép từng mảnh mà chưa ai cho xem hình mẫu. Bạn có thể làm đúng từng mảnh nhưng không biết chúng đang tạo ra gì.', 'Tuần này, tôi sẽ hỏi quản lý một câu: "Phần việc của tôi đang phục vụ mục tiêu nào của nhóm?"'),
  ('A1-N2', 'Tôi không biết việc mình làm tạo ra điều gì', 'A1', 'thich_nghi', 'Tôi không biết việc mình làm tạo ra điều gì', 'A', NULL, NULL, 'thach-thuc', 'Tôi hoàn thành việc đúng hạn, nhưng không biết sau đó nó đi đâu và có ai dùng tới không.', 'Khi không thấy việc mình làm đi tới đâu, cách bạn làm nó có khác đi không?', 'Lần gần nhất bạn biết việc mình làm đã giúp được ai, là khi nào?', 'Khi không thấy việc mình làm tạo ra điều gì, người ta dần chỉ hoàn thành nhiệm vụ chứ không còn thật sự đầu tư. Đó là dấu hiệu bình thường khi sợi dây nối với mục tiêu chung bị đứt, không phải vấn đề thái độ.', 'Tuần này, tôi sẽ hỏi một người ở khâu sau xem phần việc tôi giao cho họ được dùng vào đâu.'),
  ('A1-N3', 'Mục tiêu đổi liên tục mà không ai giải thích vì sao', 'A1', 'thich_nghi', 'Mục tiêu đổi liên tục mà không ai giải thích vì sao', 'A', NULL, NULL, 'thach-thuc', 'Đầu tháng nhóm tôi chạy theo một hướng, giữa tháng lại đổi sang hướng khác. Không ai nói vì sao đổi.', 'Việc hướng đi đổi liên tục khiến bạn phải xoay xở thế nào?', 'Bạn thường biết tin đổi hướng qua ai?', 'Khi hướng đi đổi liên tục mà không có giải thích, bạn không điều chỉnh được mà chỉ chạy theo. Cảm giác mất phương hướng đó không phải vì bạn khó thích nghi, mà vì chưa ai nói rõ hướng mới là gì và tại sao.', 'Tuần này, khi có thay đổi, tôi sẽ hỏi lại một câu: "Điều gì dẫn tới thay đổi này?"'),
  ('A1-N4', 'Trong họp, không ai nhắc tới mục tiêu chung', 'A1', 'thich_nghi', 'Trong họp, không ai nhắc tới mục tiêu chung', 'A', NULL, NULL, 'thach-thuc', 'Cuộc họp bàn rất nhiều việc cần làm, nhưng từ đầu tới cuối không ai nhắc việc đó phục vụ mục tiêu nào.', 'Khi mục tiêu chung không được nhắc tới, bạn dựa vào đâu để biết nên ưu tiên việc nào?', 'Bạn có thấy quyết định nào trong cuộc họp được gắn với mục tiêu chung không?', 'Một mục tiêu được công bố rồi không xuất hiện lại trong các quyết định hằng ngày thì khó mà dẫn đường được. Nó cần được nhắc tới đúng lúc đang chọn việc.', 'Tuần này, trong một cuộc họp, tôi sẽ thử hỏi việc đang bàn gắn với mục tiêu nào.'),
  ('C3-N1', 'Tôi góp ý nhưng cuộc trao đổi nhanh chóng thành tranh cãi', 'C3', 'ket_noi', 'Tôi góp ý nhưng cuộc trao đổi nhanh chóng thành tranh cãi', 'C', NULL, NULL, 'thach-thuc', 'Tôi muốn trao đổi về một vấn đề trong công việc vì nghĩ rằng nếu cùng nhìn lại, mọi người có thể tìm được cách làm tốt hơn. Nhưng chỉ sau vài câu, cuộc trò chuyện chuyển thành việc giải thích ai đúng, ai sai. Cuối cùng, vấn đề ban đầu vẫn chưa được giải quyết.', 'Khi có ý kiến khác nhau, cuộc trao đổi ở nơi bạn làm việc thường diễn ra như thế nào?', 'Bạn thường nhận ra cuộc trao đổi đã chuyển sang bảo vệ quan điểm từ lúc nào?', 'Một cuộc đối thoại không nhất thiết phải kết thúc bằng sự đồng thuận. Nhưng nếu mọi người chỉ tập trung bảo vệ lập trường, cơ hội hiểu vấn đề và tìm hướng xử lý chung sẽ dần biến mất.', 'Lần tới khi cuộc trao đổi chuyển sang ai đúng ai sai, tôi sẽ thử nói lại vấn đề ban đầu bằng một câu và hỏi mọi người muốn bàn tiếp phần nào; nếu không khí đang căng, tôi sẽ đề nghị quay lại chuyện này vào lúc khác.'),
  ('C3-N2', 'Tôi nhận được góp ý nhưng không biết phải sửa gì', 'C3', 'ket_noi', 'Tôi nhận được góp ý nhưng không biết phải sửa gì', 'C', NULL, NULL, 'thach-thuc', 'Tôi được nhận xét là phần việc vừa rồi chưa ổn lắm. Tôi hỏi thêm thì chỉ nhận được một câu chung chung, nên đến giờ tôi vẫn không biết lần sau nên làm khác đi ở chỗ nào.', 'Khi góp ý chỉ dừng ở mức chung chung, bạn xoay xở thế nào để biết đường làm tiếp?', 'Lần gần nhất bạn nhận được một góp ý thật sự dùng được, nó khác những lần kia ở chỗ nào?', 'Một lời nhận xét chỉ thành góp ý khi nó chỉ ra được việc cụ thể và một hướng làm khác. Thiếu hai thứ đó, người nghe chỉ biết mình chưa đạt chứ không biết nên đi đâu tiếp.', 'Lần tới khi nhận được một góp ý còn chung chung, tôi sẽ hỏi lại một ví dụ cụ thể và một điều người đó muốn thấy khác đi ở lần sau.')
on conflict (story_id) do nothing;

-- Phần 2: 7 mã ĐÃ CÓ, đang đánh dấu nghỉ, câu chữ giống hệt bộ mới:
-- C1-08, C2-08, C2-09, A1-06, A1-08, A3-07, A3-10.
-- Chỉ bỏ dấu nghỉ. Không đổi câu chữ, mảng hay nhu cầu.
update public.wr_situations
   set retired_at = null
 where code in ('C1-08', 'C2-08', 'C2-09', 'A1-06', 'A1-08', 'A3-07', 'A3-10');

commit;
