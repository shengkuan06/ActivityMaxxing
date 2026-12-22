-- ActivityMaxxing MVP Database Schema
-- Source: SPEC.md Section 3
-- Run once in the Supabase SQL Editor on a new project.

-- ============================================================================
-- 3.1 Tables
-- ============================================================================

create table public.users (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  full_name  text not null check (char_length(full_name) between 1 and 100),
  matric_no  text unique check (char_length(matric_no) between 1 and 20),
  email      text not null unique,
  role       text not null default 'student'
             check (role in ('student', 'organizer', 'admin')),
  consent_at timestamptz not null,
  created_at timestamptz not null default now(),
  check (role <> 'student' or matric_no is not null)
);

create table public.clubs (
  club_id        bigint generated always as identity primary key,
  name           text not null unique check (char_length(name) between 1 and 100),
  description    text not null default '',
  category       text not null default 'General',
  instagram_link text check (instagram_link ~* '^https?://'),
  created_at     timestamptz not null default now()
);

create table public.club_organizers (
  user_id      uuid   not null references public.users on delete cascade,
  club_id      bigint not null references public.clubs on delete cascade,
  position     text   not null default 'Committee member',
  appointed_at timestamptz not null default now(),
  primary key (user_id, club_id)
);

create table public.events (
  event_id         bigint generated always as identity primary key,
  club_id          bigint not null references public.clubs,
  posted_by        uuid   not null references public.users,
  approved_by      uuid   references public.users,
  title            text   not null check (char_length(title) between 3 and 120),
  description      text   not null default '' check (char_length(description) <= 2000),
  category         text   not null
                   check (category in ('Hackathon', 'Workshop', 'Talk', 'Social')),
  venue            text   not null check (char_length(venue) between 1 and 120),
  start_at         timestamptz not null,
  end_at           timestamptz not null,
  reg_deadline     timestamptz not null,
  capacity         int    not null check (capacity between 1 and 5000),
  shared_link      text   check (shared_link ~* '^https?://'),
  status           text   not null default 'pending'
                   check (status in ('pending', 'approved', 'rejected')),
  reviewed_at      timestamptz,
  rejection_reason text   check (char_length(rejection_reason) between 1 and 500),
  check (end_at > start_at),
  check (reg_deadline <= start_at),
  check (status <> 'rejected' or rejection_reason is not null)
);

create table public.follows (
  user_id     uuid   not null references public.users on delete cascade,
  club_id     bigint not null references public.clubs on delete cascade,
  followed_at timestamptz not null default now(),
  primary key (user_id, club_id)
);

create table public.bookmarks (
  user_id   uuid   not null references public.users on delete cascade,
  event_id  bigint not null references public.events on delete cascade,
  saved_at  timestamptz not null default now(),
  remind_at timestamptz,
  primary key (user_id, event_id)
);

create table public.registrations (
  reg_id        bigint generated always as identity primary key,
  user_id       uuid   not null references public.users on delete cascade,
  event_id      bigint not null references public.events on delete cascade,
  rsvp_status   text   not null default 'going'
                check (rsvp_status in ('going', 'cancelled')),
  registered_at timestamptz not null default now(),
  checked_in_at timestamptz,
  unique (user_id, event_id)
);

create index on public.events (status, start_at);
create index on public.events (club_id);
create index on public.registrations (event_id);

-- ============================================================================
-- 3.2 Account creation and role checks
-- ============================================================================

create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if coalesce(new.raw_user_meta_data ->> 'consent', '') <> 'true' then
    raise exception 'CONSENT_REQUIRED';
  end if;
  insert into public.users (user_id, full_name, matric_no, email, consent_at)
  values (new.id,
          trim(new.raw_user_meta_data ->> 'full_name'),
          upper(trim(new.raw_user_meta_data ->> 'matric_no')),
          new.email,
          now());
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create function public.has_role(p_role text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.users
                 where user_id = auth.uid() and role = p_role);
$$;

create function public.manages_club(p_club_id bigint) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.has_role('organizer')
     and exists (select 1 from public.club_organizers
                 where user_id = auth.uid() and club_id = p_club_id);
$$;

-- ============================================================================
-- 3.3 Row-level security
-- ============================================================================

alter table public.users           enable row level security;
alter table public.clubs           enable row level security;
alter table public.club_organizers enable row level security;
alter table public.events          enable row level security;
alter table public.follows         enable row level security;
alter table public.bookmarks       enable row level security;
alter table public.registrations   enable row level security;

-- Start from no access, then grant only what each screen needs.
revoke all on all tables in schema public from anon, authenticated;
grant select on public.users, public.clubs, public.club_organizers, public.events,
  public.follows, public.bookmarks, public.registrations to authenticated;
grant insert, delete on public.follows, public.bookmarks to authenticated;
grant insert (club_id, posted_by, title, description, category, venue, start_at,
  end_at, reg_deadline, capacity, shared_link) on public.events to authenticated;
grant update (club_id, title, description, category, venue, start_at, end_at,
  reg_deadline, capacity, shared_link, status, approved_by, reviewed_at,
  rejection_reason) on public.events to authenticated;

create policy users_read on public.users for select to authenticated
  using (user_id = auth.uid() or public.has_role('admin'));

create policy clubs_read on public.clubs for select to authenticated using (true);

create policy organizers_read on public.club_organizers for select to authenticated
  using (user_id = auth.uid() or public.has_role('admin'));

create policy events_read on public.events for select to authenticated
  using (status = 'approved' or public.manages_club(club_id) or public.has_role('admin'));

create policy events_submit on public.events for insert to authenticated
  with check (posted_by = auth.uid() and public.manages_club(club_id));

-- An organizer's edit always sends the post back to pending.
create policy events_revise on public.events for update to authenticated
  using (public.manages_club(club_id) and status in ('pending', 'rejected'))
  with check (public.manages_club(club_id) and status = 'pending'
              and approved_by is null and reviewed_at is null
              and rejection_reason is null);

create policy follows_own on public.follows for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and public.has_role('student'));

create policy bookmarks_own on public.bookmarks for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and public.has_role('student')
              and exists (select 1 from public.events e
                          where e.event_id = bookmarks.event_id
                            and e.status = 'approved'));

create policy registrations_read on public.registrations for select to authenticated
  using (user_id = auth.uid() or public.has_role('admin'));

-- ============================================================================
-- 3.4 Business functions
-- ============================================================================

create function public.register_for_event(p_event_id bigint)
returns public.registrations
language plpgsql security definer set search_path = '' as $$
declare
  v_event public.events;
  v_reg   public.registrations;
begin
  if not public.has_role('student') then raise exception 'STUDENTS_ONLY'; end if;

  select * into v_event from public.events
   where event_id = p_event_id and status = 'approved' for update;
  if not found then raise exception 'EVENT_NOT_FOUND'; end if;

  select * into v_reg from public.registrations
   where event_id = p_event_id and user_id = auth.uid();
  if found and v_reg.rsvp_status = 'going' then return v_reg; end if;

  if now() > v_event.reg_deadline then raise exception 'DEADLINE_PASSED'; end if;
  if (select count(*) from public.registrations
       where event_id = p_event_id and rsvp_status = 'going') >= v_event.capacity then
    raise exception 'EVENT_FULL';
  end if;

  insert into public.registrations (user_id, event_id)
  values (auth.uid(), p_event_id)
  on conflict (user_id, event_id)
    do update set rsvp_status = 'going', registered_at = now()
  returning * into v_reg;
  return v_reg;
end $$;

create function public.cancel_registration(p_event_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.registrations r set rsvp_status = 'cancelled'
    from public.events e
   where r.event_id = p_event_id and e.event_id = r.event_id
     and r.user_id = auth.uid() and r.rsvp_status = 'going'
     and r.checked_in_at is null and now() < e.start_at;
  if not found then raise exception 'CANNOT_CANCEL'; end if;
end $$;

create function public.review_event(p_event_id bigint, p_approve boolean,
                                    p_reason text default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.has_role('admin') then raise exception 'ADMINS_ONLY'; end if;
  if p_approve is null then raise exception 'DECISION_REQUIRED'; end if;
  if not p_approve and coalesce(trim(p_reason), '') = '' then
    raise exception 'REASON_REQUIRED';
  end if;
  update public.events
     set status = case when p_approve then 'approved' else 'rejected' end,
         approved_by = auth.uid(),
         reviewed_at = now(),
         rejection_reason = case when p_approve then null else trim(p_reason) end
   where event_id = p_event_id and status = 'pending';
  if not found then raise exception 'NOT_PENDING'; end if;
end $$;

-- Check-in opens at the start of the event day, Malaysia time.
create function public.check_in(p_reg_id bigint) returns timestamptz
language plpgsql security definer set search_path = '' as $$
declare
  v_reg   public.registrations;
  v_event public.events;
begin
  select * into v_reg from public.registrations where reg_id = p_reg_id for update;
  if not found then raise exception 'REGISTRATION_NOT_FOUND'; end if;
  select * into v_event from public.events where event_id = v_reg.event_id;
  if not public.manages_club(v_event.club_id) then
    raise exception 'NOT_YOUR_CLUB';
  end if;
  if v_reg.rsvp_status <> 'going' then raise exception 'REGISTRATION_CANCELLED'; end if;
  if (now() at time zone 'Asia/Kuala_Lumpur')::date
     < (v_event.start_at at time zone 'Asia/Kuala_Lumpur')::date then
    raise exception 'NOT_EVENT_DAY';
  end if;
  update public.registrations
     set checked_in_at = coalesce(checked_in_at, now())
   where reg_id = p_reg_id returning * into v_reg;
  return v_reg.checked_in_at;
end $$;

create function public.registration_list(p_event_id bigint)
returns table (reg_id bigint, full_name text, matric_no text,
               registered_at timestamptz, checked_in_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.events e
                  where e.event_id = p_event_id and public.manages_club(e.club_id)) then
    raise exception 'NOT_YOUR_CLUB';
  end if;
  return query
    select r.reg_id, u.full_name, u.matric_no, r.registered_at, r.checked_in_at
      from public.registrations r join public.users u on u.user_id = r.user_id
     where r.event_id = p_event_id and r.rsvp_status = 'going'
     order by u.full_name;
end $$;

-- Students see how many seats are taken, never who took them.
create function public.seats_taken() returns table (event_id bigint, taken bigint)
language sql stable security definer set search_path = '' as $$
  select r.event_id, count(*)
    from public.registrations r join public.events e on e.event_id = r.event_id
   where r.rsvp_status = 'going' and e.status = 'approved'
   group by r.event_id;
$$;

-- Only logged-in users may call these functions.
revoke execute on all functions in schema public from public, anon;
grant execute on function public.has_role(text), public.manages_club(bigint),
  public.register_for_event(bigint), public.cancel_registration(bigint),
  public.review_event(bigint, boolean, text), public.check_in(bigint),
  public.registration_list(bigint), public.seats_taken() to authenticated;
