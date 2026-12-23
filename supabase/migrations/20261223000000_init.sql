-- famo 서버의 표, 권한, 함수. 규칙은 docs/HANDOFF.md 3번과 5번을 따른다.
--
-- 앱은 authenticated 역할로 접속한다(익명 로그인도 이 역할이다).
-- 어떤 행을 볼 수 있는지는 RLS 정책이, 어떤 열을 고칠 수 있는지는 grant와 트리거가 정한다.

create schema if not exists private;

-- 표 ------------------------------------------------------------------------

create table public.families (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 30),
  created_at timestamptz not null default now()
);

create table public.members (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 20),
  -- owner는 가족을 만든 사람. 초대 코드를 만들 수 있다.
  role text not null default 'member' check (role in ('owner', 'member')),
  color_index smallint not null check (color_index between 0 and 9),
  created_at timestamptz not null default now(),
  unique (family_id, color_index)
);

-- 휴대폰(로그인)과 구성원을 잇는다. 한 사람이 여러 대를 쓸 수 있다.
create table public.member_logins (
  auth_user_id uuid primary key references auth.users on delete cascade,
  member_id uuid not null references public.members on delete cascade,
  created_at timestamptz not null default now()
);
create index on public.member_logins (member_id);

-- 코드 원문은 저장하지 않는다.
create table public.invites (
  code_hash text primary key,
  family_id uuid not null references public.families on delete cascade,
  -- 있으면 기존 구성원에 다시 연결하는 코드다.
  member_id uuid references public.members on delete cascade,
  created_by uuid not null references public.members on delete cascade,
  expires_at timestamptz not null,
  used_at timestamptz
);

create table public.member_aliases (
  owner_id uuid not null references public.members on delete cascade,
  target_id uuid not null references public.members on delete cascade,
  alias text not null check (char_length(alias) between 1 and 20),
  primary key (owner_id, target_id)
);

create table public.events (
  id uuid primary key,
  owner_id uuid not null references public.members on delete cascade,
  title text not null check (char_length(title) between 1 and 200),
  place text not null default '' check (char_length(place) <= 300),
  memo text not null default '' check (char_length(memo) <= 10000),
  all_day boolean not null,
  start_at timestamptz,
  end_at timestamptz,
  start_date date,
  end_date date,
  timezone text,
  -- 만든 사람의 휴대폰 달력에서 가져온 일정. 가족은 고칠 수 없다.
  imported boolean not null default false,
  series_id uuid,
  occurrence_start timestamptz,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.members on delete set null,
  deleted_at timestamptz,
  -- 종일 일정은 날짜만, 나머지는 시각만 쓴다.
  constraint events_period check (
    case when all_day
      then start_date is not null and end_date is not null and end_date >= start_date
        and start_at is null and end_at is null
      else start_at is not null and end_at is not null and end_at >= start_at
        and start_date is null and end_date is null
    end
  )
);
create index on public.events (owner_id);

create table public.event_shares (
  event_id uuid not null references public.events on delete cascade,
  member_id uuid not null references public.members on delete cascade,
  confirm_requested_at timestamptz,
  confirmed_at timestamptz,
  primary key (event_id, member_id)
);
create index on public.event_shares (member_id);

-- 권한 확인용 함수 -----------------------------------------------------------
-- 정책끼리 서로를 부르며 맴돌지 않도록 RLS를 거치지 않는 함수로 확인한다.
-- 모두 "지금 로그인한 사람"에 대한 답만 준다.

create function private.my_member_id() returns uuid
language sql stable security definer set search_path = ''
as $$ select member_id from public.member_logins where auth_user_id = (select auth.uid()) $$;

create function private.my_family_id() returns uuid
language sql stable security definer set search_path = ''
as $$ select family_id from public.members where id = private.my_member_id() $$;

create function private.owns_event(event uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.events where id = event and owner_id = private.my_member_id()
  )
$$;

create function private.is_shared_with_me(event uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.event_shares
    where event_id = event and member_id = private.my_member_id()
  )
$$;

create function private.in_my_family(member uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.members where id = member and family_id = private.my_family_id()
  )
$$;

-- 행 권한 --------------------------------------------------------------------

alter table public.families enable row level security;
alter table public.members enable row level security;
alter table public.member_logins enable row level security;
alter table public.invites enable row level security;
alter table public.member_aliases enable row level security;
alter table public.events enable row level security;
alter table public.event_shares enable row level security;

create policy "내 가족만 본다" on public.families for select to authenticated
  using (id = (select private.my_family_id()));

create policy "우리 가족 구성원만 본다" on public.members for select to authenticated
  using (family_id = (select private.my_family_id()));
create policy "내 이름만 고친다" on public.members for update to authenticated
  using (id = (select private.my_member_id()))
  with check (id = (select private.my_member_id()));

create policy "내 로그인만 본다" on public.member_logins for select to authenticated
  using (auth_user_id = (select auth.uid()));

-- invites에는 정책을 두지 않는다. 아래 함수로만 쓴다.

create policy "내가 붙인 별칭만 쓴다" on public.member_aliases for all to authenticated
  using (owner_id = (select private.my_member_id()))
  with check (owner_id = (select private.my_member_id()) and private.in_my_family(target_id));

create policy "내 일정과 나에게 공유된 일정만 본다" on public.events for select to authenticated
  using (
    owner_id = (select private.my_member_id())
    or (deleted_at is null and private.is_shared_with_me(id))
  );
create policy "내 일정만 만든다" on public.events for insert to authenticated
  with check (owner_id = (select private.my_member_id()));
create policy "내 일정과 공유받은 일정을 고친다" on public.events for update to authenticated
  using (
    deleted_at is null
    and (
      owner_id = (select private.my_member_id())
      or (not imported and private.is_shared_with_me(id))
    )
  )
  with check (
    owner_id = (select private.my_member_id())
    or (not imported and private.is_shared_with_me(id))
  );

-- 받은 사람은 자기 줄만 본다. 누구와 함께 공유됐는지는 만든 사람만 안다.
create policy "만든 사람과 받은 본인만 본다" on public.event_shares for select to authenticated
  using (member_id = (select private.my_member_id()) or private.owns_event(event_id));
create policy "만든 사람이 가족에게만 공유한다" on public.event_shares for insert to authenticated
  with check (
    private.owns_event(event_id)
    and private.in_my_family(member_id)
    and member_id <> (select private.my_member_id())
  );
create policy "만든 사람만 공유를 푼다" on public.event_shares for delete to authenticated
  using (private.owns_event(event_id));

-- 일정 저장 규칙 --------------------------------------------------------------

create function private.before_event_write() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := private.my_member_id();
begin
  if tg_op = 'UPDATE' then
    if new.id <> old.id or new.owner_id <> old.owner_id then
      raise exception 'not_allowed' using errcode = '42501';
    end if;
    -- 삭제와 가져온 일정 정보는 만든 사람만 바꾼다.
    if me is distinct from old.owner_id and me is not null and (
      new.deleted_at is distinct from old.deleted_at
      or new.imported is distinct from old.imported
      or new.series_id is distinct from old.series_id
      or new.occurrence_start is distinct from old.occurrence_start
    ) then
      raise exception 'not_allowed' using errcode = '42501';
    end if;
  end if;
  -- 휴대폰 시계는 틀릴 수 있어 서버 시각을 쓴다.
  new.updated_at := now();
  new.updated_by := coalesce(me, new.updated_by);
  return new;
end
$$;
create trigger before_event_write before insert or update on public.events
  for each row execute function private.before_event_write();

-- 날짜나 시각이 바뀌면 확인을 다시 받는다. 바꾼 본인은 이미 아는 것으로 본다.
create function private.after_event_moved() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  update public.event_shares set confirmed_at = null
  where event_id = new.id and confirmed_at is not null
    and member_id is distinct from private.my_member_id();
  return null;
end
$$;
create trigger after_event_moved after update on public.events
  for each row
  when (
    (old.all_day, old.start_at, old.end_at, old.start_date, old.end_date)
    is distinct from
    (new.all_day, new.start_at, new.end_at, new.start_date, new.end_date)
  )
  execute function private.after_event_moved();

-- 앱이 부르는 함수 -------------------------------------------------------------
-- 실패하면 메시지로 이유를 준다: not_signed_in, already_joined, invalid_code,
-- family_full, not_allowed

-- 헷갈리는 글자(I, O, 0, 1)를 뺀 10자리. 50비트라 만료 전에 맞힐 수 없다.
create function private.new_code() returns text
language plpgsql volatile set search_path = ''
as $$
declare
  letters constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  bytes bytea := uuid_send(gen_random_uuid());
  code text := '';
  i int;
begin
  -- 6번과 8번 바이트에는 uuid 버전 표시가 섞여 있어 건너뛴다.
  foreach i in array array[0, 1, 2, 3, 4, 5, 9, 10, 11, 12] loop
    code := code || substr(letters, (get_byte(bytes, i) & 31) + 1, 1);
  end loop;
  return code;
end
$$;

-- 소문자, 빈칸, 줄표를 섞어 적어도 같은 코드로 본다.
create function private.hash_code(code text) returns text
language sql immutable set search_path = ''
as $$
  select encode(sha256(convert_to(
    regexp_replace(upper(code), '[^A-Z0-9]', '', 'g'), 'UTF8')), 'hex')
$$;

create function public.create_family(family_name text, display_name text) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  new_family uuid;
  new_member uuid;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if private.my_member_id() is not null then raise exception 'already_joined'; end if;
  insert into public.families (name) values (trim(family_name)) returning id into new_family;
  insert into public.members (family_id, display_name, role, color_index)
    values (new_family, trim(create_family.display_name), 'owner', 0)
    returning id into new_member;
  insert into public.member_logins (auth_user_id, member_id) values (auth.uid(), new_member);
  return new_member;
end
$$;

-- 새 가족 초대 코드. 가족을 만든 사람만 만든다. 7일 동안 한 번 쓸 수 있다.
create function public.create_invite() returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me public.members;
  code text := private.new_code();
begin
  select * into me from public.members where id = private.my_member_id();
  if me.role is distinct from 'owner' then raise exception 'not_allowed'; end if;
  insert into public.invites (code_hash, family_id, created_by, expires_at)
    values (private.hash_code(code), me.family_id, me.id, now() + interval '7 days');
  return substr(code, 1, 5) || '-' || substr(code, 6);
end
$$;

-- 휴대폰을 바꿀 때 쓰는 재연결 코드. 하루 동안 한 번 쓸 수 있다.
-- 이 코드를 가진 사람은 그 구성원의 비공개 일정까지 보게 되므로
-- 본인과, 휴대폰을 잃어버린 가족을 돕는 owner만 만든다.
create function public.create_reconnect_code(member uuid) returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me public.members;
  code text := private.new_code();
begin
  select * into me from public.members where id = private.my_member_id();
  if me.id is null
    or not private.in_my_family(member)
    or (member <> me.id and me.role <> 'owner')
  then
    raise exception 'not_allowed';
  end if;
  insert into public.invites (code_hash, family_id, member_id, created_by, expires_at)
    values (private.hash_code(code), me.family_id, member, me.id, now() + interval '1 day');
  return substr(code, 1, 5) || '-' || substr(code, 6);
end
$$;

-- 초대 코드나 재연결 코드를 쓴다. 재연결이면 display_name은 무시한다.
create function public.join_family(code text, display_name text default null) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  invite public.invites;
  joined uuid;
  color smallint;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if private.my_member_id() is not null then raise exception 'already_joined'; end if;

  -- 같은 코드를 동시에 써도 한 번만 되게 잠근다.
  select * into invite from public.invites
    where code_hash = private.hash_code(code) for update;
  if invite.code_hash is null or invite.used_at is not null or invite.expires_at <= now() then
    raise exception 'invalid_code';
  end if;

  joined := invite.member_id;
  if joined is null then
    -- 동시에 들어와도 10명과 색 번호가 어긋나지 않게 가족을 잠근다.
    perform 1 from public.families where id = invite.family_id for update;
    select min(n) into color from generate_series(0, 9) n
      where not exists (
        select 1 from public.members m where m.family_id = invite.family_id and m.color_index = n
      );
    if color is null then raise exception 'family_full'; end if;
    insert into public.members (family_id, display_name, color_index)
      values (invite.family_id, trim(join_family.display_name), color)
      returning id into joined;
  end if;

  insert into public.member_logins (auth_user_id, member_id) values (auth.uid(), joined);
  update public.invites set used_at = now() where code_hash = invite.code_hash;
  return joined;
end
$$;

-- 공유한 가족에게 확인을 요청한다. 아직 확인하지 않은 사람에게 다시 부르면 시각만 새로 적는다.
create function public.request_confirmation(event uuid, member_ids uuid[]) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not private.owns_event(event) then raise exception 'not_allowed'; end if;
  update public.event_shares set confirm_requested_at = now()
    where event_id = event and member_id = any (member_ids) and confirmed_at is null;
end
$$;

create function public.confirm_event(event uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  update public.event_shares s set confirmed_at = now()
    from public.events e
    where s.event_id = event and s.member_id = private.my_member_id()
      and e.id = s.event_id and e.deleted_at is null;
  if not found then raise exception 'not_allowed'; end if;
end
$$;

-- 표와 함수 권한 ---------------------------------------------------------------
-- 프로젝트 기본값에 기대지 않고, 모두 거둔 뒤 필요한 것만 준다.

revoke all on all tables in schema public from public, anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;
revoke execute on all functions in schema private from public, anon, authenticated;

grant select on public.families, public.members, public.member_logins,
  public.member_aliases, public.events, public.event_shares to authenticated;
grant update (display_name) on public.members to authenticated;
grant insert, update, delete on public.member_aliases to authenticated;
-- 일정은 지우지 않고 deleted_at을 적는다.
grant insert, update on public.events to authenticated;
-- 확인 시각은 함수로만 바꾼다.
grant insert (event_id, member_id), delete on public.event_shares to authenticated;

grant execute on function
  public.create_family(text, text),
  public.create_invite(),
  public.create_reconnect_code(uuid),
  public.join_family(text, text),
  public.request_confirmation(uuid, uuid[]),
  public.confirm_event(uuid)
to authenticated;

grant usage on schema private to authenticated;
grant execute on function
  private.my_member_id(),
  private.my_family_id(),
  private.owns_event(uuid),
  private.is_shared_with_me(uuid),
  private.in_my_family(uuid)
to authenticated;
