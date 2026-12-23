-- 동기화할 때 확인 요청과 확인도 함께 주고받는다. 규칙은 docs/HANDOFF.md 12번을 따른다.

create function private.apply_change(change jsonb) returns text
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
  elsif not mine and (change ->> 'confirm')::boolean then
    if not private.is_shared_with_me(event) then return 'gone'; end if;
    -- 그사이 날짜나 시각이 바뀌었으면 확인으로 치지 않는다. 앱이 새 시각을 받아 다시 묻는다.
    if exists (
      select 1 from public.events e where e.id = event
        and (e.all_day, e.start_at, e.end_at, e.start_date, e.end_date) is not distinct from (
          (change ->> 'all_day')::boolean,
          (change ->> 'start_at')::timestamptz, (change ->> 'end_at')::timestamptz,
          (change ->> 'start_date')::date, (change ->> 'end_date')::date
        )
    ) then
      perform public.confirm_event(event);
    end if;
  end if;
  return 'saved';
end
$$;

-- 앞 파일의 함수에서 apply_change를 부르고, 확인 상태 두 가지를 더 돌려주게 바꾼다.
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
        'shared_with', s.members, 'confirm_requested', s.requested, 'confirmed', s.confirmed
      ) order by e.id), '[]')
      from public.events e
      -- 받은 사람에게는 RLS 때문에 자기 id만 나온다.
      cross join lateral (
        select
          coalesce(jsonb_agg(member_id order by member_id), '[]') members,
          coalesce(jsonb_agg(member_id order by member_id)
            filter (where confirm_requested_at is not null), '[]') requested,
          coalesce(jsonb_agg(member_id order by member_id)
            filter (where confirmed_at is not null), '[]') confirmed
        from public.event_shares where event_id = e.id
      ) s
      where e.deleted_at is null
    )
  );
end
$$;

revoke execute on function private.apply_change(jsonb) from public, anon, authenticated;
grant execute on function private.apply_change(jsonb) to authenticated;
