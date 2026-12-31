-- Quyền đọc theo từng ghi nhận cho Người đồng hành (AI chat).
-- CHƯA chạy trên production — chỉ thêm cột và chỉ mục để chuẩn bị triển khai.
-- Các ghi nhận cũ mặc định có ai_shared = false (chưa chia sẻ cho Người đồng hành).

ALTER TABLE public.wr_reflection_episodes
  ADD COLUMN IF NOT EXISTS ai_shared boolean NOT NULL DEFAULT false;

CREATE INDEX IF NOT EXISTS wr_reflection_episodes_user_ai_shared_idx
  ON public.wr_reflection_episodes (user_id, opened_at DESC)
  WHERE ai_shared = true;
