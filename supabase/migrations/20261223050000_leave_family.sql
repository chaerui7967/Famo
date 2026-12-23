-- 가족 나가기, 내보내기, 가족 없애기. 구성원을 지우면 그 사람의 일정, 공유, 코드도 함께 지워진다.
-- 각자 만든 일정은 각자의 휴대폰에 남는다.
-- 답을 못 받아 다시 불러도 실패하지 않게, 이미 빠졌으면 아무 일도 하지 않는다.

create function public.leave_family() returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me public.members;
begin
  select * into me from public.members where id = private.my_member_id();
  if me.id is null then return; end if;
  -- 만든 사람이 나가면 초대할 사람이 없어진다. 대신 가족을 없앤다.
  if me.role = 'owner' then raise exception 'not_allowed'; end if;
  -- 로그인을 먼저 지워야 내가 고친 가족 일정의 updated_by에 내가 다시 적히지 않는다.
  delete from public.member_logins where member_id = me.id;
  delete from public.members where id = me.id;
end
$$;

create function public.remove_member(member uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me public.members;
begin
  select * into me from public.members where id = private.my_member_id();
  if me.role is distinct from 'owner' or member = me.id then
    raise exception 'not_allowed';
  end if;
  delete from public.members m where m.id = remove_member.member and m.family_id = me.family_id;
end
$$;

create function public.delete_family() returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me public.members;
begin
  select * into me from public.members where id = private.my_member_id();
  if me.id is null then return; end if;
  if me.role <> 'owner' then raise exception 'not_allowed'; end if;
  delete from public.member_logins l using public.members m
    where m.id = l.member_id and m.family_id = me.family_id;
  delete from public.families where id = me.family_id;
end
$$;

revoke execute on function
  public.leave_family(), public.remove_member(uuid), public.delete_family()
from public, anon, authenticated;
grant execute on function
  public.leave_family(), public.remove_member(uuid), public.delete_family()
to authenticated;
