create extension if not exists pgcrypto;

create table if not exists public.children (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 80),
  access_token uuid not null unique default gen_random_uuid(),
  created_at timestamptz not null default now()
);

create table if not exists public.child_states (
  child_id uuid primary key references public.children(id) on delete cascade,
  state jsonb not null,
  updated_at timestamptz not null default now()
);

create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.children enable row level security;
alter table public.child_states enable row level security;
alter table public.admins enable row level security;

revoke all on public.children, public.child_states, public.admins from public, anon, authenticated;

create or replace function public.get_child_state(p_token uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_child_id uuid;
  v_state jsonb;
begin
  select c.id into v_child_id
  from public.children as c
  where c.access_token = p_token;

  if v_child_id is null then
    raise exception 'Invalid child link';
  end if;

  select cs.state into v_state
  from public.child_states as cs
  where cs.child_id = v_child_id;

  return v_state;
end;
$$;

create or replace function public.save_child_state(p_token uuid, p_state jsonb)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_child_id uuid;
begin
  if p_state is null or jsonb_typeof(p_state) <> 'object' then
    raise exception 'Invalid child state';
  end if;

  select c.id into v_child_id
  from public.children as c
  where c.access_token = p_token;

  if v_child_id is null then
    raise exception 'Invalid child link';
  end if;

  insert into public.child_states (child_id, state, updated_at)
  values (v_child_id, p_state, now())
  on conflict (child_id)
  do update set state = excluded.state, updated_at = excluded.updated_at;
end;
$$;

create or replace function public.admin_list_children()
returns table (
  child_id uuid,
  child_name text,
  access_token uuid,
  korean_book_count integer,
  english_book_count integer,
  stars bigint,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if not exists (
    select 1 from public.admins as a where a.user_id = auth.uid()
  ) then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  return query
  select
    c.id,
    c.name,
    c.access_token,
    case
      when jsonb_typeof(cs.state #> '{books,ko}') = 'array'
        then jsonb_array_length(cs.state #> '{books,ko}')
      else 0
    end,
    case
      when jsonb_typeof(cs.state #> '{books,en}') = 'array'
        then jsonb_array_length(cs.state #> '{books,en}')
      else 0
    end,
    case
      when (cs.state ->> 'stars') ~ '^[0-9]+$' then (cs.state ->> 'stars')::bigint
      else 0
    end,
    cs.updated_at
  from public.children as c
  left join public.child_states as cs on cs.child_id = c.id
  order by c.created_at desc;
end;
$$;

create or replace function public.admin_create_child(p_name text)
returns table (child_id uuid, access_token uuid)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_name text := btrim(p_name);
begin
  if not exists (
    select 1 from public.admins as a where a.user_id = auth.uid()
  ) then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  if v_name is null or char_length(v_name) not between 1 and 80 then
    raise exception 'Child name must be between 1 and 80 characters';
  end if;

  return query
  insert into public.children as c (name)
  values (v_name)
  returning c.id, c.access_token;
end;
$$;

revoke all on function public.get_child_state(uuid) from public;
revoke all on function public.save_child_state(uuid, jsonb) from public;
revoke all on function public.admin_list_children() from public;
revoke all on function public.admin_create_child(text) from public;

grant execute on function public.get_child_state(uuid) to anon, authenticated;
grant execute on function public.save_child_state(uuid, jsonb) to anon, authenticated;
grant execute on function public.admin_list_children() to authenticated;
grant execute on function public.admin_create_child(text) to authenticated;
