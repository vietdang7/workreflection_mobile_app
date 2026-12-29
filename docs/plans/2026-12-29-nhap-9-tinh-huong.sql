-- CHƯA CHẠY. Cần Duy duyệt trước khi chạy trên database thật (dùng chung 3 app).
-- Không đặt trong supabase/migrations để không ai lỡ đẩy lên.
-- Nguồn: assets/seed/wr_situations.json và wr_stories.json (bộ 90 tình huống, 25/12/2026).
--
-- Vì sao cần: wr_career_memory_events.situation_code và wr_pattern_counts.situation_code
-- tham chiếu wr_situations(code). 9 mã này có trong app nhưng file SQL 16/12 chưa có, nên
-- khi người dùng chọn chúng, bản ghi ký ức và chủ đề tự tạo sẽ không lưu được.
-- Chỉ thêm khi chưa có, chạy lại vô hại, không sửa hay xoá dòng nào.
--
-- Kiểm trước khi chạy (ra 9 dòng nghĩa là đã có đủ, không cần chạy):
--   select code from public.wr_situations where code in ('S2-N2', 'S2-N3', 'S2-N4', 'C3-N3', 'C3-N4', 'C3-N5', 'A4-N1', 'A4-N2', 'A4-N4');

begin;

insert into public.wr_situations
  (code, text, text_en, sca_dimension, human_need, pillar, subgroup, mood, valence)
values
  ('S2-N2', 'Cùng một việc, mỗi lần tôi lại làm một kiểu', NULL, 'S2', 'ro_rang', 'S', NULL, NULL, 'thach-thuc'),
  ('S2-N3', 'Việc chạy ở hai nơi vì mỗi nhóm dùng một công cụ', NULL, 'S2', 'ro_rang', 'S', NULL, NULL, 'thach-thuc'),
  ('S2-N4', 'Việc cần điều chỉnh sau khi nhìn lại thường không ai theo dõi tiếp', NULL, 'A4', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('C3-N3', 'Góp ý ở chỗ tôi chỉ đi một chiều', NULL, 'C3', 'ket_noi', 'C', NULL, NULL, 'thach-thuc'),
  ('C3-N4', 'Mọi người tránh nói ra chỗ không đồng ý', NULL, 'C3', 'ket_noi', 'C', NULL, NULL, 'thach-thuc'),
  ('C3-N5', 'Tôi biết nhận xét về mình qua người thứ ba', NULL, 'C3', 'ket_noi', 'C', NULL, NULL, 'thach-thuc'),
  ('A4-N1', 'Cùng một lỗi, sửa rồi lại gặp', NULL, 'A4', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A4-N2', 'Tôi không biết lấy gì để đo là mình đã khá hơn', NULL, 'A4', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc'),
  ('A4-N4', 'Tôi làm tốt hơn nhưng công việc vẫn không thay đổi', NULL, 'A4', 'thich_nghi', 'A', NULL, NULL, 'thach-thuc')
on conflict (code) do nothing;

insert into public.wr_stories
  (story_id, title, sca_dimension, human_need, situation,
   pillar, subgroup, mood, valence,
   story_content, reflection_question, self_reflection, aha_message, practice_action)
values
  ('S2-N2', 'Cùng một việc, mỗi lần tôi lại làm một kiểu', 'S2', 'ro_rang', 'Cùng một việc, mỗi lần tôi lại làm một kiểu', 'S', NULL, NULL, 'thach-thuc', 'Việc này tôi làm vài lần rồi, nhưng lần nào cũng phải nhớ lại từ đầu. Mỗi lần ra một kết quả hơi khác nhau.', 'Lần gần nhất bạn làm việc này, bước nào khiến bạn phải dừng lại nhớ lâu nhất?', 'Bạn đang giữ cách làm đó ở đâu, trong đầu hay trên giấy?', 'Một việc lặp lại mà chưa có cách làm viết ra thì mỗi lần là một lần dựng lại. Sự khác nhau giữa các lần nhiều khi đến từ chỗ đó, chưa hẳn từ độ khó của việc.', 'Ngay sau lần làm tới, tôi sẽ ghi lại ba bước chính và một chỗ dễ sai để lần sau dùng lại.'),
  ('S2-N3', 'Việc chạy ở hai nơi vì mỗi nhóm dùng một công cụ', 'S2', 'ro_rang', 'Việc chạy ở hai nơi vì mỗi nhóm dùng một công cụ', 'S', NULL, NULL, 'thach-thuc', 'Nhóm tôi theo dõi việc ở một chỗ, nhóm phối hợp lại theo dõi ở chỗ khác. Tôi phải cập nhật hai lần và vẫn có lúc lệch.', 'Thông tin nào hay bị lệch nhất giữa hai nơi đó?', 'Khi hai nơi ghi khác nhau, bạn tin vào nơi nào?', 'Theo dõi một việc ở hai nơi có thể khiến công sức cập nhật tăng lên, trong khi thông tin vẫn dễ lệch giữa hai bên. Chỗ lệch nhiều khi xuất hiện ở phần chưa có ai nhận trách nhiệm cập nhật.', 'Với đầu việc phối hợp tới, tôi sẽ hỏi nhóm có thể thống nhất một nơi làm nguồn thông tin chính để mọi người cùng theo dõi không.'),
  ('S2-N4', 'Việc cần điều chỉnh sau khi nhìn lại thường không ai theo dõi tiếp', 'A4', 'thich_nghi', 'Việc cần điều chỉnh sau khi nhìn lại thường không ai theo dõi tiếp', 'A', NULL, NULL, 'thach-thuc', 'Có lần cả nhóm họp nhìn lại và thống nhất vài điều cần thay đổi. Nhưng rồi vài tuần sau, mọi thứ vẫn y như cũ và không ai nhắc lại nữa.', 'Chuyện này ảnh hưởng thế nào đến niềm tin của bạn vào những buổi nhìn lại sau đó?', 'Theo bạn, điều gì khiến những điều chỉnh đã thống nhất không được thực hiện?', 'Một buổi nhìn lại khó tạo ra thay đổi thực chất nếu không ai nhận việc theo dõi hành động sau đó.', 'Tuần này, tôi sẽ thử chọn một điều đã thống nhất trước đây và kiểm tra xem nó đã được thực hiện chưa.'),
  ('C3-N3', 'Góp ý ở chỗ tôi chỉ đi một chiều', 'C3', 'ket_noi', 'Góp ý ở chỗ tôi chỉ đi một chiều', 'C', NULL, NULL, 'thach-thuc', 'Cấp trên góp ý cho tôi khá thường xuyên. Nhưng khi tôi muốn nói lại một điều về cách làm việc chung thì không có dịp nào để nói.', 'Điều bạn muốn nói lại gần đây nhất là về việc gì?', 'Nếu có một dịp an toàn để nói, bạn sẽ bắt đầu từ câu nào?', 'Khi phản hồi chỉ đi một chiều, người nhận nhiều khi dần ít chia sẻ lại. Việc bạn chưa nói ra có thể liên quan tới khoảng trống trong cách trao đổi, chứ không hẳn vì bạn không có điều gì muốn nói.', 'Trong buổi trao đổi tới, tôi sẽ hỏi một câu về cách phối hợp giữa hai bên, dựa trên một việc vừa xảy ra.'),
  ('C3-N4', 'Mọi người tránh nói ra chỗ không đồng ý', 'C3', 'ket_noi', 'Mọi người tránh nói ra chỗ không đồng ý', 'C', NULL, NULL, 'thach-thuc', 'Trong họp ai cũng gật, ra khỏi phòng thì mỗi người nói một kiểu khác. Việc vẫn chạy nhưng hay vướng ở đoạn sau.', 'Lần gần nhất bạn thấy điều này, chỗ không đồng ý là chỗ nào?', 'Bạn thường nói ra chỗ chưa đồng ý ở đâu, trong phòng họp hay sau đó?', 'Một cuộc họp không có bất đồng nhiều khi là cuộc họp bất đồng chưa được nói. Chỗ vướng ở đoạn sau có thể chính là chỗ chưa ai nêu lúc đầu.', 'Nếu thấy phù hợp, tôi sẽ nêu một điểm mình còn băn khoăn trong cuộc họp, kèm lý do cụ thể.'),
  ('C3-N5', 'Tôi biết nhận xét về mình qua người thứ ba', 'C3', 'ket_noi', 'Tôi biết nhận xét về mình qua người thứ ba', 'C', NULL, NULL, 'thach-thuc', 'Một đồng nghiệp kể lại rằng có người không hài lòng về phần việc của tôi. Người đó chưa từng nói gì với tôi.', 'Bạn muốn nghe điều đó trực tiếp từ ai?', 'Khi nghe nhận xét qua người khác, bạn thường cần thêm thông tin gì trước khi tin vào điều đó?', 'Nhận xét đi vòng thường mất phần quan trọng nhất là ví dụ cụ thể. Điều bạn nghe được nhiều khi đã khác với điều người kia muốn nói.', 'Nếu thấy phù hợp, tôi sẽ tìm một cách an toàn để hỏi người liên quan về phần việc đó và xin một ví dụ cụ thể thay vì chỉ nghe nhận xét chung.'),
  ('A4-N1', 'Cùng một lỗi, sửa rồi lại gặp', 'A4', 'thich_nghi', 'Cùng một lỗi, sửa rồi lại gặp', 'A', NULL, NULL, 'thach-thuc', 'Lỗi này tôi đã xử lý vài tháng trước. Lần này gặp lại, tôi phải mò lại từ đầu vì không nhớ lần trước đã làm gì.', 'Lần trước bạn xử lý xong rồi ghi lại ở đâu?', 'Điều gì khiến bạn chưa ghi lại lúc đó?', 'Khi cách xử lý chưa được ghi lại, lần gặp lại có thể khiến bạn phải tìm lại từ đầu. Việc này nhiều khi liên quan tới chỗ lưu kinh nghiệm, chứ không hẳn vì bạn không nhớ hay chưa rút ra điều gì.', 'Ngay sau khi xử lý xong lần này, tôi sẽ ghi lại nguyên nhân và cách xử lý vào nơi nhóm tra cứu được.'),
  ('A4-N2', 'Tôi không biết lấy gì để đo là mình đã khá hơn', 'A4', 'thich_nghi', 'Tôi không biết lấy gì để đo là mình đã khá hơn', 'A', NULL, NULL, 'thach-thuc', 'Tôi làm việc này một thời gian rồi và cảm giác quen tay hơn. Nhưng nếu phải nói rõ mình khá hơn ở chỗ nào thì tôi không biết lấy gì ra nói.', 'Nếu chọn một việc để so, bạn sẽ so điều gì giữa lần đầu và bây giờ?', 'Bạn đang dựa vào điều gì để biết là có tiến bộ?', 'Khi chưa có mốc để đối chiếu, bạn có thể cảm nhận là có tiến bộ nhưng khó chỉ ra thay đổi nằm ở đâu. Một dấu hiệu nhỏ trong công việc có thể giúp bạn nhìn lại rõ hơn.', 'Tôi sẽ chọn một việc hay lặp lại và ghi lại một dấu hiệu đơn giản về nó, chẳng hạn thời gian làm xong hay số lần phải nhờ hỗ trợ, để tháng sau so lại.'),
  ('A4-N4', 'Tôi làm tốt hơn nhưng công việc vẫn không thay đổi', 'A4', 'thich_nghi', 'Tôi làm tốt hơn nhưng công việc vẫn không thay đổi', 'A', NULL, NULL, 'thach-thuc', 'Tôi đã quen hơn với công việc, xử lý nhanh hơn và ít cần hỏi lại. Nhưng phần việc tôi được giao vẫn như cũ, chưa có thêm cơ hội thử sức ở một phạm vi mới.', 'Gần đây bạn đã làm tốt hơn ở việc nào nhưng chưa có cơ hội nhận phần việc mới?', 'Bạn muốn phát triển thêm ở kỹ năng nào, hay muốn thử một phạm vi công việc khác?', 'Làm tốt hơn trong phạm vi hiện tại không phải lúc nào cũng đi kèm thêm cơ hội phát triển. Có thể năng lực của bạn đã đổi, trong khi phạm vi công việc chưa kịp đổi theo.', 'Nếu thấy phù hợp, tôi sẽ chọn một việc mình đã làm tốt hơn và trao đổi với người quản lý về cơ hội thử sức ở phạm vi công việc mới.')
on conflict (story_id) do nothing;

commit;
