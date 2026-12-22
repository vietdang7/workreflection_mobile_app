-- Thống kê hành vi người dùng app (màn nào, bao lâu, thoát ở đâu, kẹt ở bước nào).
--
-- App tự ghi sự kiện vào bảng này — KHÔNG dùng SDK thống kê của bên thứ ba,
-- đúng cam kết trong chính sách quyền riêng tư. Xem lib/core/analytics/ và
-- kế hoạch docs/plans/2026-12-15-app-usage-analytics-plan.md (repo web).
--
-- Chỉ lưu: tên màn (MẪU đường dẫn như /survey/report/:id, không chứa mã thật),
-- tên việc, thời gian, phiên bản app, nền tảng. KHÔNG lưu nội dung người dùng
-- viết (ghi chép, đáp án khảo sát, tin nhắn AI).
--
-- Quyền:
--   • Ai cũng chỉ GHI được, và chỉ ghi dưới tên mình: user_id mặc định là
--     auth.uid(); người chưa đăng nhập ghi với user_id rỗng. Đếm người theo
--     device_id (mã ngẫu nhiên app tự sinh) để thấy cả người bỏ app ở màn giới
--     thiệu, trước khi có tài khoản.
--   • Không ai SELECT trực tiếp được. Admin đọc qua các hàm wr_analytics_*,
--     mỗi hàm tự kiểm tra quyền admin trước khi chạy.
--   • Dữ liệu thô giữ 180 ngày rồi tự xoá (pg_cron).

create table if not exists public.wr_app_events (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid default auth.uid() references auth.users(id) on delete cascade,
  device_id    uuid not null,
  session_id   uuid not null,
  event_name   text not null check (event_name in (
                 'screen_view', 'app_open', 'app_background',
                 'survey_answer', 'survey_complete', 'purchase_start', 'purchase_result')),
  screen       text check (screen is null or char_length(screen) <= 120),
  props        jsonb not null default '{}'::jsonb
                 check (jsonb_typeof(props) = 'object' and pg_column_size(props) <= 2048),
  app_version  text check (app_version is null or char_length(app_version) <= 20),
  platform     text check (platform is null or platform in ('ios', 'android', 'web', 'other')),
  locale       text check (locale is null or locale in ('vi', 'en')),
  occurred_at  timestamptz not null,
  created_at   timestamptz not null default now(),
  -- Giờ trên máy lệch quá xa giờ máy chủ thì không tin được.
  constraint wr_app_events_occurred_at_sane check (
    occurred_at > created_at - interval '7 days'
    and occurred_at < created_at + interval '1 day')
);

comment on table public.wr_app_events is
  'Nhật ký hành vi trong app (màn hình, phiên, khảo sát, mua). Chỉ ghi; admin đọc qua hàm wr_analytics_*.';

create index if not exists wr_app_events_occurred_idx
  on public.wr_app_events (occurred_at);
create index if not exists wr_app_events_session_idx
  on public.wr_app_events (session_id, occurred_at);
create index if not exists wr_app_events_device_idx
  on public.wr_app_events (device_id, occurred_at);

alter table public.wr_app_events enable row level security;

revoke all on table public.wr_app_events from anon, authenticated;
grant insert on table public.wr_app_events to anon, authenticated;

drop policy if exists "wr_app_events_insert_own" on public.wr_app_events;
create policy "wr_app_events_insert_own"
  on public.wr_app_events for insert
  to anon, authenticated
  with check (user_id is not distinct from auth.uid());

-- ---------------------------------------------------------------------------
-- Kiểm tra admin: giống web (src/contexts/AuthContext.tsx) — user_roles trước,
-- rồi cc_profiles.role.
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select auth.uid() is not null and (
    coalesce(public.has_role(auth.uid(), 'admin'), false)
    or exists (
      select 1 from public.cc_profiles p
      where p.id::text = auth.uid()::text and p.role = 'admin'
    )
  );
$$;

create or replace function public.wr_analytics_assert_admin()
returns void
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
begin
  if not public.wr_analytics_is_admin() then
    raise exception 'wr_analytics: admin only' using errcode = '42501';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Sự kiện trong khoảng thời gian và bộ lọc. Dùng chung cho mọi hàm bên dưới.
-- Không cấp quyền gọi trực tiếp cho người dùng.
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_events(
  p_from timestamptz,
  p_to timestamptz,
  p_platform text default null,
  p_app_version text default null
)
returns setof public.wr_app_events
language sql
stable
security definer
set search_path = public
as $$
  select e.*
  from public.wr_app_events e
  where e.occurred_at >= p_from
    and e.occurred_at < p_to
    and (p_platform is null or e.platform = p_platform)
    and (p_app_version is null or e.app_version = p_app_version);
$$;

-- ---------------------------------------------------------------------------
-- 1. Tổng quan: số máy, số tài khoản, số phiên, thời lượng phiên, theo ngày.
-- Ngày tính theo giờ Việt Nam.
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_overview(
  p_from timestamptz,
  p_to timestamptz,
  p_platform text default null,
  p_app_version text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
declare
  v jsonb;
begin
  perform public.wr_analytics_assert_admin();

  with ev as (
    select * from public.wr_analytics_events(p_from, p_to, p_platform, p_app_version)
  ),
  sessions as (
    select session_id,
           min(occurred_at) as started_at,
           max(occurred_at) as ended_at
    from ev
    group by session_id
  ),
  daily as (
    select (occurred_at at time zone 'Asia/Ho_Chi_Minh')::date as day,
           count(distinct device_id) as devices,
           count(distinct session_id) as sessions
    from ev
    group by 1
  )
  select jsonb_build_object(
    'devices',  (select count(distinct device_id) from ev),
    'users',    (select count(distinct user_id) from ev where user_id is not null),
    'sessions', (select count(*) from sessions),
    'median_session_ms', (
      select round(percentile_cont(0.5) within group (
               order by extract(epoch from (ended_at - started_at)) * 1000))
      from sessions),
    'screen_views', (
      select count(*) from ev
      where event_name = 'screen_view'
        and coalesce(props->'resumed' = 'true'::jsonb, false) = false),
    'daily', coalesce((
      select jsonb_agg(jsonb_build_object(
               'day', day, 'devices', devices, 'sessions', sessions)
             order by day)
      from daily), '[]'::jsonb)
  ) into v;

  return v;
end;
$$;

-- ---------------------------------------------------------------------------
-- 2. Từng màn hình: lượt xem, số máy, thời gian ở màn (trung vị), số lần là màn
-- cuối của phiên (thoát app ở đây), tỉ lệ thoát.
--
-- Thời gian ở màn = từ lúc vào màn tới sự kiện màn/nền kế tiếp trong cùng
-- phiên; bỏ các khoảng > 30 phút (người dùng bỏ máy để đó).
--
-- "Thoát" chỉ tính ở phiên đã kết thúc (không còn sự kiện nào trong 30 phút
-- gần nhất) — người đang dùng app không bị tính là thoát ở màn đang đứng.
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_screens(
  p_from timestamptz,
  p_to timestamptz,
  p_platform text default null,
  p_app_version text default null
)
returns table (
  screen text,
  views bigint,
  devices bigint,
  median_ms numeric,
  exits bigint,
  exit_rate numeric
)
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
begin
  perform public.wr_analytics_assert_admin();

  return query
  with ev as (
    select e.session_id, e.device_id, e.event_name, e.screen, e.props, e.occurred_at, e.created_at
    from public.wr_analytics_events(p_from, p_to, p_platform, p_app_version) e
    where e.event_name in ('screen_view', 'app_background', 'app_open')
  ),
  seq as (
    select ev.*,
           lead(ev.occurred_at) over w as next_at,
           max(ev.occurred_at) over (partition by ev.session_id) as session_last_at,
           row_number() over (
             partition by ev.session_id, (ev.event_name = 'screen_view')
             order by ev.occurred_at desc, ev.created_at desc) as rn_desc
    from ev
    window w as (partition by ev.session_id order by ev.occurred_at, ev.created_at)
  ),
  views as (
    select s.*,
           coalesce(s.props->'resumed' = 'true'::jsonb, false) as resumed,
           (s.rn_desc = 1
             and s.session_last_at < now() - interval '30 minutes') as ended,
           case when s.next_at is not null
                 and s.next_at - s.occurred_at <= interval '30 minutes'
                then extract(epoch from (s.next_at - s.occurred_at)) * 1000
           end as dur_ms
    from seq s
    where s.event_name = 'screen_view'
  )
  select v.screen,
         count(*) filter (where not v.resumed) as views,
         count(distinct v.device_id) as devices,
         round((percentile_cont(0.5) within group (order by v.dur_ms))::numeric) as median_ms,
         count(*) filter (where v.ended) as exits,
         round(
           (count(*) filter (where v.ended))::numeric
           / nullif(count(*) filter (where not v.resumed), 0), 4) as exit_rate
  from views v
  group by v.screen
  order by 2 desc;
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Phễu: trong mỗi phiên, đi qua các màn [p_steps] theo đúng thứ tự tới đâu.
-- Trả mỗi bước: số phiên và số máy đã tới bước đó.
-- Bước là mẫu đường dẫn màn, hoặc 'event:<tên sự kiện>' cho việc xảy ra ngay
-- trong một màn (khảo sát hiện kết quả mà không đổi đường dẫn).
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_funnel(
  p_steps text[],
  p_from timestamptz,
  p_to timestamptz,
  p_platform text default null,
  p_app_version text default null
)
returns table (
  step_no int,
  screen text,
  sessions bigint,
  devices bigint
)
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
begin
  perform public.wr_analytics_assert_admin();

  if p_steps is null or array_length(p_steps, 1) is null
     or array_length(p_steps, 1) > 12 then
    raise exception 'wr_analytics_funnel: cần 1–12 bước';
  end if;

  return query
  with recursive ev as (
    select k.session_id, k.device_id, k.screen, k.occurred_at
    from (
      select e.session_id, e.device_id, e.occurred_at,
             case when e.event_name = 'screen_view' then e.screen
                  else 'event:' || e.event_name end as screen
      from public.wr_analytics_events(p_from, p_to, p_platform, p_app_version) e
    ) k
    where k.screen = any (p_steps)
  ),
  f (n, session_id, device_id, reached_at) as (
    select 1, ev.session_id, min(ev.device_id::text), min(ev.occurred_at)
    from ev
    where ev.screen = p_steps[1]
    group by ev.session_id
    union all
    select f.n + 1, f.session_id, f.device_id,
           (select min(e2.occurred_at)
              from ev e2
             where e2.session_id = f.session_id
               and e2.screen = p_steps[f.n + 1]
               and e2.occurred_at >= f.reached_at)
    from f
    where f.n < array_length(p_steps, 1)
      and f.reached_at is not null
  ),
  steps as (
    select g.i as n, p_steps[g.i] as screen
    from generate_series(1, array_length(p_steps, 1)) as g(i)
  )
  select s.n,
         s.screen,
         count(f.session_id) filter (where f.reached_at is not null),
         count(distinct f.device_id) filter (where f.reached_at is not null)
  from steps s
  left join f on f.n = s.n
  group by s.n, s.screen
  order by s.n;
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. Khảo sát 20 câu (/wr/self-check): những phiên đã mở khảo sát thì trả lời
-- tới câu thứ mấy, và có làm hết không. Màn /survey/* là bản cũ, giao diện
-- hiện tại không còn lối vào.
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_survey_progress(
  p_from timestamptz,
  p_to timestamptz,
  p_platform text default null,
  p_app_version text default null
)
returns table (
  answered int,
  sessions bigint,
  completed bigint
)
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
begin
  perform public.wr_analytics_assert_admin();

  return query
  with ev as (
    select * from public.wr_analytics_events(p_from, p_to, p_platform, p_app_version)
  ),
  started as (
    select ev.session_id, min(ev.occurred_at) as started_at
    from ev
    where ev.event_name = 'screen_view' and ev.screen = '/wr/self-check'
    group by ev.session_id
  ),
  per_session as (
    select s.session_id,
           coalesce((
             -- Đọc an toàn: ai cũng ghi được bảng này, một dòng sai kiểu
             -- không được làm hỏng cả trang thống kê.
             select max(case
                          when jsonb_typeof(a.props->'answered') = 'number'
                           and (a.props->>'answered') ~ '^[0-9]{1,4}$'
                          then (a.props->>'answered')::int
                        end)
             from ev a
             where a.session_id = s.session_id
               and a.event_name = 'survey_answer'
               and a.occurred_at >= s.started_at), 0) as answered,
           exists (
             select 1 from ev d
             where d.session_id = s.session_id
               and d.event_name = 'survey_complete'
               and d.occurred_at >= s.started_at) as completed
    from started s
  )
  select p.answered,
         count(*),
         count(*) filter (where p.completed)
  from per_session p
  group by p.answered
  order by p.answered;
end;
$$;

-- ---------------------------------------------------------------------------
-- 5. Mua Premium: màn mời mua được mở từ đâu, bao nhiêu lượt bấm mua, kết quả.
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_paywall(
  p_from timestamptz,
  p_to timestamptz,
  p_platform text default null,
  p_app_version text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
declare
  v jsonb;
begin
  perform public.wr_analytics_assert_admin();

  with ev as (
    select * from public.wr_analytics_events(p_from, p_to, p_platform, p_app_version)
  ),
  views as (
    select coalesce(props->>'from', '(không rõ)') as source, count(*) as n
    from ev
    where event_name = 'screen_view' and screen = '/wr/paywall'
      and coalesce(props->'resumed' = 'true'::jsonb, false) = false
    group by 1
  ),
  results as (
    select coalesce(props->>'status', '(không rõ)') as status, count(*) as n
    from ev
    where event_name = 'purchase_result'
    group by 1
  )
  select jsonb_build_object(
    'views',   (select coalesce(sum(n), 0) from views),
    'by_source', coalesce((select jsonb_agg(jsonb_build_object('source', source, 'n', n) order by n desc) from views), '[]'::jsonb),
    'starts',  (select count(*) from ev where event_name = 'purchase_start'),
    'results', coalesce((select jsonb_object_agg(status, n) from results), '{}'::jsonb)
  ) into v;

  return v;
end;
$$;

-- ---------------------------------------------------------------------------
-- 6. Quay lại: máy lần đầu thấy trong [p_from, p_to), nhóm theo tuần (giờ VN).
-- "Còn quay lại sau N ngày" = có sự kiện từ ngày thứ N sau lần đầu trở đi.
-- Chỉ tính những máy đã đủ N ngày (eligible_dN) để tỉ lệ không bị kéo thấp.
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_retention(
  p_from timestamptz,
  p_to timestamptz,
  p_platform text default null
)
returns table (
  cohort_week date,
  devices bigint,
  eligible_d1 bigint, retained_d1 bigint,
  eligible_d7 bigint, retained_d7 bigint,
  eligible_d30 bigint, retained_d30 bigint
)
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
begin
  perform public.wr_analytics_assert_admin();

  return query
  with first_seen as (
    select e.device_id, min(e.occurred_at) as first_at
    from public.wr_app_events e
    where p_platform is null or e.platform = p_platform
    group by e.device_id
  ),
  cohort as (
    select fs.device_id, fs.first_at,
           date_trunc('week', fs.first_at at time zone 'Asia/Ho_Chi_Minh')::date as wk
    from first_seen fs
    where fs.first_at >= p_from and fs.first_at < p_to
  ),
  last_seen as (
    select c.device_id, c.first_at, c.wk, max(e.occurred_at) as last_at
    from cohort c
    join public.wr_app_events e on e.device_id = c.device_id
    group by c.device_id, c.first_at, c.wk
  )
  select l.wk,
         count(*),
         count(*) filter (where l.first_at + interval '1 day'  <= now()),
         count(*) filter (where l.last_at  >= l.first_at + interval '1 day'),
         count(*) filter (where l.first_at + interval '7 days' <= now()),
         count(*) filter (where l.last_at  >= l.first_at + interval '7 days'),
         count(*) filter (where l.first_at + interval '30 days' <= now()),
         count(*) filter (where l.last_at  >= l.first_at + interval '30 days')
  from last_seen l
  group by l.wk
  order by l.wk;
end;
$$;

-- ---------------------------------------------------------------------------
-- 7. Danh sách phiên bản app có dữ liệu (cho bộ lọc).
-- ---------------------------------------------------------------------------
create or replace function public.wr_analytics_app_versions()
returns table (app_version text, events bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
begin
  perform public.wr_analytics_assert_admin();
  return query
  select e.app_version, count(*)
  from public.wr_app_events e
  where e.app_version is not null
  group by e.app_version
  order by e.app_version desc;
end;
$$;

-- Quyền gọi hàm: chỉ người đã đăng nhập (hàm tự chặn ai không phải admin).
revoke all on function public.wr_analytics_is_admin() from public, anon;
revoke all on function public.wr_analytics_assert_admin() from public, anon, authenticated;
revoke all on function public.wr_analytics_events(timestamptz, timestamptz, text, text) from public, anon, authenticated;
revoke all on function public.wr_analytics_overview(timestamptz, timestamptz, text, text) from public, anon;
revoke all on function public.wr_analytics_screens(timestamptz, timestamptz, text, text) from public, anon;
revoke all on function public.wr_analytics_funnel(text[], timestamptz, timestamptz, text, text) from public, anon;
revoke all on function public.wr_analytics_survey_progress(timestamptz, timestamptz, text, text) from public, anon;
revoke all on function public.wr_analytics_paywall(timestamptz, timestamptz, text, text) from public, anon;
revoke all on function public.wr_analytics_retention(timestamptz, timestamptz, text) from public, anon;
revoke all on function public.wr_analytics_app_versions() from public, anon;

grant execute on function public.wr_analytics_is_admin() to authenticated;
grant execute on function public.wr_analytics_overview(timestamptz, timestamptz, text, text) to authenticated;
grant execute on function public.wr_analytics_screens(timestamptz, timestamptz, text, text) to authenticated;
grant execute on function public.wr_analytics_funnel(text[], timestamptz, timestamptz, text, text) to authenticated;
grant execute on function public.wr_analytics_survey_progress(timestamptz, timestamptz, text, text) to authenticated;
grant execute on function public.wr_analytics_paywall(timestamptz, timestamptz, text, text) to authenticated;
grant execute on function public.wr_analytics_retention(timestamptz, timestamptz, text) to authenticated;
grant execute on function public.wr_analytics_app_versions() to authenticated;

-- ---------------------------------------------------------------------------
-- Dọn dữ liệu thô quá 180 ngày, 3:17 sáng mỗi ngày (giờ máy chủ).
-- ---------------------------------------------------------------------------
-- Chính sách quyền riêng tư cam kết xoá sau 180 ngày, nên KHÔNG được lặng lẽ
-- bỏ qua bước này: bật pg_cron như migration nhắc lịch (repo web,
-- 20260409000000_reminder_system.sql) đã làm.
create extension if not exists pg_cron;

do $do$
begin
  if exists (select 1 from cron.job where jobname = 'wr-app-events-retention') then
    perform cron.unschedule('wr-app-events-retention');
  end if;
end;
$do$;

select cron.schedule(
  'wr-app-events-retention',
  '17 3 * * *',
  $cron$delete from public.wr_app_events where occurred_at < now() - interval '180 days'$cron$
);
