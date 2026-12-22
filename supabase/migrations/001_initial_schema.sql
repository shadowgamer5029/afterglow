create extension if not exists pgcrypto;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  username text unique,
  display_name text not null default 'New user',
  avatar_url text,
  bio text not null default '',
  role text not null default 'member' check (role in ('member','admin')),
  status text not null default 'active' check (status in ('active','suspended')),
  auth_provider text not null default 'email' check (auth_provider in ('email','google','other')),
  last_seen_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.admin_support_tickets (
  id uuid primary key default gen_random_uuid(),
  email text not null,
  status text not null default 'open' check (status in ('open','resolved')),
  token_hash text not null unique,
  token_expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index admin_support_tickets_status_created_idx on public.admin_support_tickets(status, created_at desc);
create index admin_support_tickets_email_idx on public.admin_support_tickets(lower(email));

create table public.admin_support_messages (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.admin_support_tickets(id) on delete cascade,
  sender_kind text not null check (sender_kind in ('visitor','admin')),
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index admin_support_messages_ticket_created_idx on public.admin_support_messages(ticket_id, created_at);

create table public.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  target_user_id uuid references auth.users(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id,email,display_name,avatar_url,auth_provider)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name', split_part(new.email,'@',1)), new.raw_user_meta_data->>'avatar_url', case when coalesce(new.raw_app_meta_data->>'provider','email') = 'google' then 'google' else 'email' end)
  on conflict (id) do update set email = excluded.email;
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

create or replace function public.protect_profile_privileges() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    new.role := old.role;
    if old.status = 'suspended' then new.status := old.status; end if;
  end if;
  new.updated_at := now();
  return new;
end; $$;
create trigger protect_profile_privileges before update on public.profiles for each row execute procedure public.protect_profile_privileges();

alter table public.profiles enable row level security;
alter table public.admin_support_tickets enable row level security;
alter table public.admin_support_messages enable row level security;
alter table public.audit_logs enable row level security;

create policy "Profiles are visible to signed-in users" on public.profiles for select to authenticated using (true);
create policy "Users update their own non-privileged profile" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);
create policy "Admins can manage profiles" on public.profiles for all to authenticated using ((auth.jwt()->'app_metadata'->>'role') = 'admin') with check ((auth.jwt()->'app_metadata'->>'role') = 'admin');
create policy "Admins can read support tickets" on public.admin_support_tickets for select to authenticated using ((auth.jwt()->'app_metadata'->>'role') = 'admin');
create policy "Admins can update support tickets" on public.admin_support_tickets for update to authenticated using ((auth.jwt()->'app_metadata'->>'role') = 'admin') with check ((auth.jwt()->'app_metadata'->>'role') = 'admin');
create policy "Admins can read support messages" on public.admin_support_messages for select to authenticated using ((auth.jwt()->'app_metadata'->>'role') = 'admin');
create policy "Admins can reply to support" on public.admin_support_messages for insert to authenticated with check ((auth.jwt()->'app_metadata'->>'role') = 'admin' and sender_kind = 'admin');
create policy "Admins can read audit logs" on public.audit_logs for select to authenticated using ((auth.jwt()->'app_metadata'->>'role') = 'admin');

-- Anonymous recovery visitors never receive direct table access. A narrowly scoped
-- server endpoint validates a random ticket token and writes using the service role.
revoke all on public.admin_support_tickets from anon, authenticated;
revoke all on public.admin_support_messages from anon, authenticated;
revoke all on public.audit_logs from anon, authenticated;
grant select, update on public.admin_support_tickets to authenticated;
grant select, insert on public.admin_support_messages to authenticated;
grant select on public.audit_logs to authenticated;
