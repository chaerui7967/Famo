-- 일정 동기화. 앱이 바뀐 일정을 보내면 저장하고, 지금 볼 수 있는 일정 전체를 돌려준다.
-- 규칙은 docs/HANDOFF.md 6번을 따른다. 두 함수 모두 부른 사람의 권한(RLS)으로 실행된다.

-- 만든 사람이 지운 일정과, 공유를 푼 가져온 일정은 서버에 남기지 않는다.
-- 앱에는 delete 권한이 없으므로 이 함수로만 지운다.
create function private.remove_event(event uuid) returns void
language sql volatile security definer set search_path = ''
as $$ delete from public.events where id = event and owner_id = private.my_member_id() $$;

-- 바뀐 일정 하나를 저장한다.
--   saved   서버에 저장됨
--   removed 서버에서 지워짐
--   gone    더는 고칠 수 없음. 만든 사람이 지웠거나 공유를 풀었다
create function private.save_change(change jsonb) returns text
language plpgsql volatile set search_path = ''
as $$
declare
  me uuid := private.my_member_id();
  event uuid := (change ->> 'id')::uuid;
  mine boolean := (change ->> 'owner_id')::uuid = me;
  shares uuid[] := array(select jsonb_array_elements_text(change -> 'shared_with')::uuid);
  old public.events;
begin
  if mine and (
    (change ->> 'deleted')::boolean
    or ((change ->> 'imported')::boolean and cardinality(shares) = 0)
  ) then
    perform private.remove_event(event);
    return 'removed';
  end if;

  select * into old from public.events where id = event;
  if old.id is null then
    if not mine then return 'gone'; end if;
    insert into public.events (
      id, owner_id, title, place, memo, all_day, start_at, end_at, start_date, end_date,
      imported, series_id, occurrence_start
    ) values (
      event, me, change ->> 'title', change ->> 'place', change ->> 'memo',
      (change ->> 'all_day')::boolean,
      (change ->> 'start_at')::timestamptz, (change ->> 'end_at')::timestamptz,
      (change ->> 'start_date')::date, (change ->> 'end_date')::date,
      (change ->> 'imported')::boolean,
      (change ->> 'series_id')::uuid, (change ->> 'occurrence_start')::timestamptz
    );
  elsif old.deleted_at is not null or (old.owner_id <> me and old.imported) then
    return 'gone';
  elsif (change ->> 'content_changed')::boolean then
    -- 공유만 바꿨을 때는 여기를 건너뛰어, 그사이 가족이 고친 내용을 되돌리지 않는다.
    update public.events set
      title = change ->> 'title', place = change ->> 'place', memo = change ->> 'memo',
      all_day = (change ->> 'all_day')::boolean,
      start_at = (change ->> 'start_at')::timestamptz, end_at = (change ->> 'end_at')::timestamptz,
      start_date = (change ->> 'start_date')::date, end_date = (change ->> 'end_date')::date
    where id = event;
  end if;

  if mine and (old.id is null or (change ->> 'shares_changed')::boolean) then
    delete from public.event_shares where event_id = event and member_id <> all (shares);
    -- 이미 있던 줄은 확인 기록이 남도록 그대로 둔다. 가족이 아닌 id는 버린다.
    insert into public.event_shares (event_id, member_id)
      select event, m.id from public.members m where m.id = any (shares) and m.id <> me
      on conflict do nothing;
  end if;
  return 'saved';
end
$$;

create function public.sync_events(changes jsonb) returns jsonb
language plpgsql volatile set search_path = ''
as $$
declare
  me uuid := private.my_member_id();
  change jsonb;
  status text;
  statuses jsonb := '{}';
begin
  -- 빈 목록을 돌려주면 앱이 받은 일정을 모두 지우므로 반드시 실패해야 한다.
  if me is null then raise exception 'not_allowed'; end if;

  for change in select value from jsonb_array_elements(changes) loop
    -- 하나가 잘못돼도 나머지는 저장한다.
    begin
      status := private.save_change(change);
    exception when others then
      raise log 'sync_events: % (%)', sqlerrm, sqlstate;
      status := 'failed';
    end;
    statuses := statuses || jsonb_build_object(change ->> 'id', status);
  end loop;

  return jsonb_build_object(
    'member_id', me,
    'statuses', statuses,
    'events', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', e.id, 'owner_id', e.owner_id,
        'title', e.title, 'place', e.place, 'memo', e.memo, 'all_day', e.all_day,
        'start_at', e.start_at, 'end_at', e.end_at,
        'start_date', e.start_date, 'end_date', e.end_date,
        'imported', e.imported, 'series_id', e.series_id,
        'occurrence_start', e.occurrence_start,
        -- 받은 사람에게는 RLS 때문에 자기 id만 나온다.
        'shared_with', (
          select coalesce(jsonb_agg(s.member_id order by s.member_id), '[]')
          from public.event_shares s where s.event_id = e.id
        )
      ) order by e.id), '[]')
      from public.events e where e.deleted_at is null
    )
  );
end
$$;

revoke execute on function
  private.remove_event(uuid), private.save_change(jsonb), public.sync_events(jsonb)
from public, anon, authenticated;
grant execute on function
  private.remove_event(uuid), private.save_change(jsonb), public.sync_events(jsonb)
to authenticated;
