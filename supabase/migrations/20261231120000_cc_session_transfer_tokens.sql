-- Mã chuyển phiên một lần từ mobile app sang web cho trang đăng ký Trà chiều.
--
-- CHƯA CHẠY TRÊN PRODUCTION: file này chỉ mới tạo trong repo để review và
-- triển khai sau cùng với hai Edge Function `wr-session-transfer-mint` và
-- `wr-session-transfer-exchange`. Không tự chạy SQL trực tiếp trên Supabase.
--
-- Quyền truy cập: bật RLS và KHÔNG khai báo policy nào cho anon/authenticated.
-- Chỉ `service_role` (Edge Functions) được đọc/ghi bảng này.

CREATE TABLE IF NOT EXISTS public.cc_session_transfer_tokens (
  id uuid primary key default gen_random_uuid(),
  token_hash text not null unique,
  user_id uuid not null references auth.users(id) on delete cascade,
  workshop_key text not null,
  expires_at timestamptz not null,
  used_at timestamptz null,
  created_at timestamptz not null default now()
);

COMMENT ON TABLE public.cc_session_transfer_tokens IS
  'Mã chuyển phiên một lần (lưu SHA-256 hash, TTL 60 giây) để tự đăng nhập từ app sang web khi đăng ký Trà chiều.';

CREATE INDEX IF NOT EXISTS cc_session_transfer_tokens_expires_at_idx
  ON public.cc_session_transfer_tokens (expires_at);

ALTER TABLE public.cc_session_transfer_tokens ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.cc_session_transfer_tokens FROM anon, authenticated;
