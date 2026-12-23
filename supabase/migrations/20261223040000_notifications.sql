-- 가족에게 보낼 휴대폰 알림. 규칙은 docs/HANDOFF.md 14번을 따른다.
-- 여기서는 누구에게 무엇을 알릴지만 적어 두고, 보내는 일은 functions/send-notifications가 한다.

-- 표 ------------------------------------------------------------------------
-- private에 두고 권한을 주지 않는다. 앱은 아래 함수로만 쓴다.

-- 알림을 받을 휴대폰. 아이폰은 무료 Apple 계정이라 들어오지 않는다.
create table private.push_tokens (
  token text primary key check (char_length(token) between 1 and 4096),
  auth_user_id uuid not null references auth.users on delete cascade,
  updated_at timestamptz not null default now()
);
create index on private.push_tokens (auth_user_id);

-- 아직 보내지 않은 알림. 같은 사람이 같은 일정을 여러 번 바꾸면 한 줄로 합친다.
create table private.notifications (
  id uuid not null unique default gen_random_uuid(),
  member_id uuid not null references public.members on delete cascade,
  actor_id uuid not null references public.members on delete cascade,
  -- 일정 id. 반복 일정의 공유, 수정, 삭제는 회차마다 알리지 않게 묶음 id를 쓴다.
  topic uuid not null,
  event_id uuid not null,
  kind text not null
    check (kind in ('shared', 'confirm', 'changed', 'cancelled', 'confirmed', 'declined')),
  -- 일정이 지워져도 알릴 수 있게 옮겨 적는다.
  title text not null,
  start_at timestamptz,
  start_date date,
  recurring boolean not null,
  created_at timestamptz not null default now(),
  -- 보내려고 가져간 묶음. 2분 안에 끝났다는 답이 없으면 다시 보낸다.
  batch uuid,
  taken_at timestamptz,
  primary key (member_id, actor_id, topic)
);

-- 알릴 일 적기 ----------------------------------------------------------------

create function private.notify(member uuid, kind text, event public.events) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := private.my_member_id();
  -- 확인 요청과 답은 회차마다 따로다.
  about uuid := case when kind in ('shared', 'changed', 'cancelled')
    then coalesce(event.series_id, event.id) else event.id end;
begin
  if me is null or member = me then return; end if;
  if not exists (
    select 1 from private.push_tokens t
    join public.member_logins l using (auth_user_id) where l.member_id = member
  ) then return; end if;
  -- 지난 일정은 알리지 않는다. 반복 일정을 새로 공유할 때는 보낼 때 다음 회차를 고른다.
  if (event.series_id is null or kind <> 'shared')
    and coalesce(event.end_at, (event.end_date + 1)::timestamp at time zone 'Asia/Seoul') < now()
  then return; end if;

  -- 공유했다는 알림이 나가기 전에 지웠으면 둘 다 알리지 않는다.
  if kind = 'cancelled' then
    delete from private.notifications n
      where n.member_id = member and n.actor_id = me and n.topic = about
        and n.batch is null and n.kind in ('shared', 'confirm');
    if found then return; end if;
  end if;

  insert into private.notifications as n
    (member_id, actor_id, topic, event_id, kind, title, start_at, start_date, recurring)
    values (member, me, about, event.id, kind, event.title, event.start_at, event.start_date,
      event.series_id is not null)
  on conflict on constraint notifications_pkey do update set
    event_id = excluded.event_id, title = excluded.title,
    start_at = excluded.start_at, start_date = excluded.start_date,
    -- 아직 공유 알림도 못 받은 사람에게 수정했다고 하지 않는다.
    kind = case when excluded.kind = 'changed' and n.kind in ('shared', 'confirm')
      then n.kind else excluded.kind end,
    created_at = now(), batch = null, taken_at = null;
end
$$;

create function private.after_share() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  event public.events;
begin
  select * into event from public.events where id = new.event_id;
  -- 이미 공유한 반복 일정에 새 회차가 더해진 것은 알리지 않는다.
  if event.series_id is not null and exists (
    select 1 from public.event_shares s join public.events e on e.id = s.event_id
    where s.member_id = new.member_id and e.series_id = event.series_id and e.id <> event.id
  ) then return null; end if;
  perform private.notify(new.member_id, 'shared', event);
  return null;
end
$$;
create trigger notify_share after insert on public.event_shares
  for each row execute function private.after_share();

create function private.after_confirm_requested() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.notify(new.member_id, 'confirm', e) from public.events e where e.id = new.event_id;
  return null;
end
$$;
create trigger notify_confirm_requested after update on public.event_shares
  for each row
  when (new.confirm_requested_at is distinct from old.confirm_requested_at
    and new.confirm_requested_at is not null and new.confirmed_at is null)
  execute function private.after_confirm_requested();

create function private.after_answer() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.notify(e.owner_id, case when new.declined then 'declined' else 'confirmed' end, e)
    from public.events e where e.id = new.event_id;
  return null;
end
$$;
create trigger notify_answer after update on public.event_shares
  for each row
  when (new.confirmed_at is distinct from old.confirmed_at and new.confirmed_at is not null)
  execute function private.after_answer();

create function private.after_event_changed() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.notify(m, 'changed', new) from (
    select new.owner_id m union select member_id from public.event_shares where event_id = new.id
  ) people;
  return null;
end
$$;
create trigger notify_changed after update on public.events
  for each row
  when (
    (old.title, old.place, old.memo, old.all_day, old.start_at, old.end_at, old.start_date, old.end_date)
    is distinct from
    (new.title, new.place, new.memo, new.all_day, new.start_at, new.end_at, new.start_date, new.end_date)
  )
  execute function private.after_event_changed();

-- 공유를 푼 것과 지운 것을 가려야 해서 트리거 대신 apply_change가 지우기 전에 부른다.
create function private.notify_cancelled(event uuid) returns void
language sql volatile security definer set search_path = ''
as $$
  select private.notify(s.member_id, 'cancelled', e)
  from public.events e join public.event_shares s on s.event_id = e.id
  where e.id = event and e.owner_id = private.my_member_id()
$$;

-- 앞 파일의 함수에 지우기 전 알림만 더한다.
create or replace function private.apply_change(change jsonb) returns text
language plpgsql volatile set search_path = ''
as $$
declare
  event uuid := (change ->> 'id')::uuid;
  mine boolean := (change ->> 'owner_id')::uuid = private.my_member_id();
  asked uuid[] := array(select jsonb_array_elements_text(change -> 'request_confirmation')::uuid);
  status text;
begin
  if mine and (change ->> 'deleted')::boolean then
    perform private.notify_cancelled(event);
  end if;

  if mine or (change ->> 'content_changed')::boolean then
    status := private.save_change(change);
    if status <> 'saved' then return status; end if;
  end if;

  if mine and cardinality(asked) > 0 then
    perform public.request_confirmation(event, asked);
  elsif not mine and change ->> 'answer' is not null then
    if not private.is_shared_with_me(event) then return 'gone'; end if;
    -- 그사이 날짜나 시각이 바뀌었으면 답으로 치지 않는다. 앱이 새 시각을 받아 다시 묻는다.
    if exists (
      select 1 from public.events e where e.id = event
        and (e.all_day, e.start_at, e.end_at, e.start_date, e.end_date) is not distinct from (
          (change ->> 'all_day')::boolean,
          (change ->> 'start_at')::timestamptz, (change ->> 'end_at')::timestamptz,
          (change ->> 'start_date')::date, (change ->> 'end_date')::date
        )
    ) then
      perform public.answer_event(event, change ->> 'answer' = 'declined');
    end if;
  end if;
  return 'saved';
end
$$;

-- 앱이 부르는 함수 -------------------------------------------------------------

create function public.register_push_token(token text) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if private.my_member_id() is null then raise exception 'not_allowed'; end if;
  -- 앱을 다시 깔아 새로 로그인한 휴대폰이면 새 로그인으로 옮긴다.
  insert into private.push_tokens as t (token, auth_user_id)
    values (register_push_token.token, auth.uid())
    on conflict on constraint push_tokens_pkey
    do update set auth_user_id = excluded.auth_user_id, updated_at = now();
end
$$;

-- 서버 함수(send-notifications)만 부르는 함수 ------------------------------------
-- 다른 사람 휴대폰의 토큰이 들어 있어 앱에는 권한을 주지 않는다.

-- actor가 남긴 알림을 가져간다.
create function public.take_notifications(actor uuid) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  mine uuid := gen_random_uuid();
begin
  delete from private.notifications n where n.actor_id = actor and (
    n.created_at < now() - interval '1 day'
    -- 그사이 공유를 푼 사람에게는 보내지 않는다.
    or n.kind in ('shared', 'confirm', 'changed') and not exists (
      select 1 from public.events e left join public.event_shares s
        on s.event_id = e.id and s.member_id = n.member_id
      where e.id = n.event_id and (e.owner_id = n.member_id or s.member_id is not null)
    )
    -- 회차가 모두 지난 반복 일정.
    or n.recurring and n.kind = 'shared' and private.next_occurrence(n.topic) is null
  );
  update private.notifications n set batch = mine, taken_at = now()
    where n.actor_id = actor
      and (n.batch is null or n.taken_at < now() - interval '2 minutes');
  return jsonb_build_object('batch', mine, 'items', (
    select coalesce(jsonb_agg(jsonb_build_object(
      'id', n.id, 'kind', n.kind, 'actor', m.display_name, 'title', n.title,
      'event_id', case when n.kind = 'shared' and n.recurring
        then private.next_occurrence(n.topic) else n.event_id end,
      'start_at', n.start_at, 'start_date', n.start_date, 'recurring', n.recurring,
      'tokens', (
        select coalesce(jsonb_agg(t.token order by t.token), '[]')
        from private.push_tokens t join public.member_logins l using (auth_user_id)
        where l.member_id = n.member_id
      )
    ) order by n.created_at, n.id), '[]')
    from private.notifications n join public.members m on m.id = n.actor_id
    where n.batch = mine
  ));
end
$$;

create function private.next_occurrence(series uuid) returns uuid
language sql stable security definer set search_path = ''
as $$
  select id from public.events
  where series_id = series and deleted_at is null
    and coalesce(end_at, (end_date + 1)::timestamp at time zone 'Asia/Seoul') >= now()
  order by coalesce(start_at, start_date::timestamp at time zone 'Asia/Seoul') limit 1
$$;

-- 보낸 알림과 없어진 휴대폰을 지운다. 그사이 또 바뀐 일정의 알림은 batch가 비어 남는다.
create function public.finish_notifications(batch uuid, sent uuid[], dead_tokens text[]) returns void
language sql volatile security definer set search_path = ''
as $$
  delete from private.notifications n where n.batch = finish_notifications.batch and n.id = any (sent);
  delete from private.push_tokens where token = any (dead_tokens);
$$;

revoke all on private.push_tokens, private.notifications from public, anon, authenticated;
revoke execute on function
  private.notify(uuid, text, public.events), private.after_share(),
  private.after_confirm_requested(), private.after_answer(), private.after_event_changed(),
  private.notify_cancelled(uuid), private.next_occurrence(uuid),
  public.register_push_token(text), public.take_notifications(uuid),
  public.finish_notifications(uuid, uuid[], text[])
from public, anon, authenticated;
grant execute on function private.notify_cancelled(uuid), public.register_push_token(text)
  to authenticated;
grant execute on function public.take_notifications(uuid),
  public.finish_notifications(uuid, uuid[], text[]) to service_role;

-- 권한을 주지 않은 데 더해 한 겹 더 막는다. 위 함수들은 소유자 권한으로 돌아 영향을 받지 않는다.
alter table private.push_tokens enable row level security;
alter table private.notifications enable row level security;
