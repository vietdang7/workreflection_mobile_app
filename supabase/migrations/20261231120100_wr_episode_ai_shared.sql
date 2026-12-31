-- Quyền đọc theo từng ghi nhận cho Người đồng hành (AI chat).
-- CHƯA chạy trên production — chỉ thêm cột và chỉ mục để chuẩn bị triển khai.
-- Các ghi nhận cũ mặc định có ai_shared = false (chưa chia sẻ cho Người đồng hành).

ALTER TABLE public.wr_reflection_episodes
  ADD COLUMN IF NOT EXISTS ai_shared boolean NOT NULL DEFAULT false;

CREATE INDEX IF NOT EXISTS wr_reflection_episodes_user_ai_shared_idx
  ON public.wr_reflection_episodes (user_id, opened_at DESC)
  WHERE ai_shared = true;

-- ---------------------------------------------------------------------------
-- Mốc cắt lịch sử trò chuyện khi thu hồi quyền đọc.
--
-- Các câu trả lời cũ có thể nhắc lại ghi nhận vừa bị thu hồi. `wr-chat` chỉ nạp
-- cho AI những lượt SAU mốc này. Lưu theo người dùng chứ không theo ghi nhận:
-- xoá ghi nhận sau khi thu hồi thì mốc vẫn còn.
--
-- Đặt bằng trigger để dùng đồng hồ máy chủ, không phụ thuộc giờ trên điện thoại.

ALTER TABLE public.wr_ai_consent
  ADD COLUMN IF NOT EXISTS chat_history_cutoff_at timestamptz;

-- Tắt chia sẻ một hoặc nhiều ghi nhận.
CREATE OR REPLACE FUNCTION public.wr_episode_unshared_cut_chat()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.wr_ai_consent (user_id, chat_history_cutoff_at)
  VALUES (NEW.user_id, now())
  ON CONFLICT (user_id)
  DO UPDATE SET chat_history_cutoff_at = excluded.chat_history_cutoff_at;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS wr_episode_unshared_cut_chat ON public.wr_reflection_episodes;
CREATE TRIGGER wr_episode_unshared_cut_chat
  AFTER UPDATE OF ai_shared ON public.wr_reflection_episodes
  FOR EACH ROW
  WHEN (OLD.ai_shared AND NOT NEW.ai_shared)
  EXECUTE FUNCTION public.wr_episode_unshared_cut_chat();

-- Rút lại đồng ý AI chung ("Thu hồi toàn bộ quyền"), kể cả khi chưa chia sẻ ghi
-- nhận nào. Phải ghi riêng vì `revoked_at` bị xoá khi người dùng đồng ý lại.
CREATE OR REPLACE FUNCTION public.wr_ai_consent_revoked_cut_chat()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.revoked_at IS NOT NULL
    AND (TG_OP = 'INSERT' OR NEW.revoked_at IS DISTINCT FROM OLD.revoked_at)
  THEN
    NEW.chat_history_cutoff_at := now();
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS wr_ai_consent_revoked_cut_chat ON public.wr_ai_consent;
CREATE TRIGGER wr_ai_consent_revoked_cut_chat
  BEFORE INSERT OR UPDATE ON public.wr_ai_consent
  FOR EACH ROW
  EXECUTE FUNCTION public.wr_ai_consent_revoked_cut_chat();
