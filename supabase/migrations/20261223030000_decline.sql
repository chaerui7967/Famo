-- 확인 요청에 "못 가요"로도 답할 수 있게 한다.

-- confirmed_at은 답한 시각이고, declined는 그 답이 "못 가요"인지다.
-- 날짜나 시각이 바뀌면 confirmed_at이 비워지므로 declined도 뜻이 없어진다.
alter table public.event_shares add column declined boolean not null default false;

create function public.answer_event(event uuid, declined boolean) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  update public.event_shares s set confirmed_at = now(), declined = answer_event.declined
    from public.events e
    where s.event_id = event and s.member_id = private.my_member_id()
      and e.id = s.event_id and e.deleted_at is null;
  if not found then raise exception 'not_allowed'; end if;
end
$$;

-- 앞 파일의 함수에서 confirm_event 대신 answer_event를 부른다.
create or replace function private.apply_change(change jsonb) returns text
language plpgsql volatile set search_path = ''
as $$
declare
  event uuid := (change ->> 'id')::uuid;
  mine boolean := (change ->> 'owner_id')::uuid = private.my_member_id();
  asked uuid[] := array(select jsonb_array_elements_text(change -> 'request_confirmation')::uuid);
  status text;
begin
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

drop function public.confirm_event(uuid);

-- 앞 파일의 함수에서 못 간다고 답한 사람을 따로 돌려주게 바꾼다.
create or replace function public.sync_events(changes jsonb) returns jsonb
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
      status := private.apply_change(change);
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
        'shared_with', s.members, 'confirm_requested', s.requested,
        'confirmed', s.confirmed, 'declined', s.declined
      ) order by e.id), '[]')
      from public.events e
      -- 받은 사람에게는 RLS 때문에 자기 id만 나온다.
      cross join lateral (
        select
          coalesce(jsonb_agg(member_id order by member_id), '[]') members,
          coalesce(jsonb_agg(member_id order by member_id)
            filter (where confirm_requested_at is not null), '[]') requested,
          coalesce(jsonb_agg(member_id order by member_id)
            filter (where confirmed_at is not null and not es.declined), '[]') confirmed,
          coalesce(jsonb_agg(member_id order by member_id)
            filter (where confirmed_at is not null and es.declined), '[]') declined
        from public.event_shares es where event_id = e.id
      ) s
      where e.deleted_at is null
    )
  );
end
$$;

revoke execute on function public.answer_event(uuid, boolean) from public, anon, authenticated;
grant execute on function public.answer_event(uuid, boolean) to authenticated;
