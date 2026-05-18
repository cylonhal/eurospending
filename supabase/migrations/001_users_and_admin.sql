-- 001_users_and_admin.sql
-- Application-side users table mirroring auth.users with admin flags.
-- The Supabase auth schema stays the source of identity; this table holds
-- our own profile + permission columns.

create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  display_name text,
  is_admin boolean not null default false,
  is_superadmin boolean not null default false,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists users_email_idx on public.users (email);
create index if not exists users_is_admin_idx on public.users (is_admin) where is_admin = true;

-- Keep public.users in sync with auth.users on signup.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.users (id, email)
  values (new.id, new.email)
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- RLS: users can see their own row; admins can see all.
alter table public.users enable row level security;

drop policy if exists users_self_select on public.users;
create policy users_self_select on public.users
  for select using (auth.uid() = id);

drop policy if exists users_admin_select on public.users;
create policy users_admin_select on public.users
  for select using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.is_admin = true and u.deleted_at is null
    )
  );

-- Bootstrap: to make the first admin, run manually in SQL editor after signup:
--   update public.users set is_admin = true, is_superadmin = true where email = 'you@example.com';
