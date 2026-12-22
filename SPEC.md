# ActivityMaxxing: Technical Specification (MVP)

**Course:** WIA2006 Systems Analysis, Modelling and Design
**Team:** LastMinute
**Version:** 1.0, 22 December 2026
**Companion document:** PRD.md (requirements and full system design)

This document specifies how the MVP of ActivityMaxxing is built. It covers only the features marked **MVP** in the PRD. Requirement IDs (FR-01 and so on) and use case IDs (UC01 to UC17) are the ones used there.

## 1. Architecture

### 1.1 Components

| Component | Technology | Responsibility |
|---|---|---|
| Front end | HTML, CSS and JavaScript (ES modules, no framework) | Screens, form checks, calls to the back end |
| Web hosting | Vercel (static site, no build step) | Serves the front end over HTTPS |
| Login | Supabase Auth | Accounts, password hashing, sessions |
| Database | Supabase (PostgreSQL) | The seven entities from the ERD |
| Business rules | Row-level security and database functions | Permissions, seat limit, deadline, approval |

### 1.2 How a request travels

1. The browser loads the static files from Vercel.
2. The student logs in. Supabase Auth returns a session token.
3. Every database call carries that token. PostgreSQL reads the user's ID from it.
4. Row-level security decides which rows the user may read or write.
5. Actions with business rules (register, check in, review) go through database functions. The browser cannot skip these rules.

The front end hides buttons a role cannot use, but this is only for convenience. The database is what enforces permissions.

### 1.3 Project structure

```
ActivityMaxxing/
  web/                  the site that Vercel serves
    index.html
    css/style.css
    js/config.js        Supabase URL and publishable key
    js/api.js           all Supabase calls, one function each
    js/router.js        hash routes and role checks
    js/ui.js            shared parts: card, toast, dialog, escaping
    js/pages/           one file per screen
  supabase/
    schema.sql          section 3 of this document
    seed.sql            section 7 of this document
```

- Pages never call Supabase directly. They call `api.js`, so every query is in one file.
- `config.js` holds only the publishable key, which is safe in a browser because row-level security applies to it. The secret key must never be in the repository or the front end.
- `supabase-js` version 2 is loaded from a CDN with an exact version number, so the site needs no build step.

## 2. Database Design

The tables follow the Weekly Progress 8 ERD. All times are stored as `timestamptz` (UTC) and shown in Malaysia time.

| Entity in the ERD | Table | Notes |
|---|---|---|
| USER | `users` | `password_hash` is kept by Supabase Auth, not in this table |
| CLUB | `clubs` | |
| CLUB_ORGANIZER | `club_organizers` | |
| EVENT | `events` | Adds `reviewed_at` and `rejection_reason` |
| FOLLOW | `follows` | |
| BOOKMARK | `bookmarks` | |
| REGISTRATION | `registrations` | `rsvp_status` is `going` or `cancelled` |

### 2.1 Event status

| From | To | Who | Condition |
|---|---|---|---|
| (new) | pending | Organizer | The organizer manages the club |
| pending | approved | Admin | None |
| pending | rejected | Admin | A reason is given |
| pending or rejected | pending | Organizer | The post was edited and resubmitted |

An approved event cannot be edited in the MVP.

## 3. Database Schema

Run this once in the Supabase SQL editor on a new project.

### 3.1 Tables

```sql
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
```

### 3.2 Account creation and role checks

A trigger creates the `users` row when someone signs up. It always sets the role to `student`, so nobody can make themselves an organizer or admin. It refuses the sign-up if the consent box was not ticked.

```sql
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
```

### 3.3 Row-level security

```sql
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
```

There is no insert or update policy on `registrations`. All changes go through the functions in section 3.4.

### 3.4 Business functions

`register_for_event` locks the event row first. If two students try to take the last seat at the same moment, the second one waits and is then told the event is full.

```sql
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
```

## 4. Front-End API

Each function in `js/api.js` wraps one Supabase call and throws an error with a readable message if the call fails.

| Function | Supabase call | Used for |
|---|---|---|
| `signUp(form)` | `auth.signUp` with `full_name`, `matric_no`, `consent` | UC01 |
| `logIn(email, password)` | `auth.signInWithPassword` | UC02 |
| `logOut()` | `auth.signOut` | UC02 |
| `getMe()` | select own row from `users`, plus own `club_organizers` rows | UC02 |
| `listEvents()` | select `events` where `status = approved` and `end_at` is in the future, with club name, ordered by `start_at` | UC03, UC04, UC05 |
| `getEvent(id)` | select one row from `events` | UC03 |
| `getSeats()` | rpc `seats_taken` | UC03, UC09 |
| `followClub(id)`, `unfollowClub(id)` | insert or delete on `follows` | UC06 |
| `addBookmark(event)`, `removeBookmark(id)` | insert or delete on `bookmarks` | UC07 |
| `listAlerts()` | see section 4.2 | UC08 |
| `register(id)`, `cancel(id)` | rpc `register_for_event`, `cancel_registration` | UC09, UC10 |
| `submitEvent(form)` | insert into `events` | UC11 |
| `reviseEvent(id, form)` | update `events`; sets `status` to `pending` and clears the review fields | UC11 |
| `listMyPosts()` | select `events` for clubs the user manages | UC11 |
| `listRegistrations(id)` | rpc `registration_list` | UC12 |
| `checkIn(regId)` | rpc `check_in` | UC13 |
| `listPending()` | select `events` where `status = pending` | UC14 |
| `reviewEvent(id, approve, reason)` | rpc `review_event` | UC14, UC15 |

### 4.1 Error messages

| Code | Message shown |
|---|---|
| `CONSENT_REQUIRED` | Please agree to the data collection notice to create an account. |
| `EVENT_FULL`, `DEADLINE_PASSED` | Registration closed. (Adds "This event is full" or "The deadline has passed".) |
| `CANNOT_CANCEL` | This registration can no longer be cancelled. |
| `REASON_REQUIRED` | Please give the organizer a reason. |
| `NOT_PENDING` | This post has already been reviewed. |
| `NOT_EVENT_DAY` | Check-in opens on the day of the event. |
| `NOT_YOUR_CLUB`, `STUDENTS_ONLY`, `ADMINS_ONLY` | You do not have permission to do this. |
| Any other error | Something went wrong. Please try again. |

### 4.2 In-app alerts

Alerts are worked out from existing data each time the page loads, so the ERD needs no extra table.

| Alert | Shown to | Condition |
|---|---|---|
| New event from a followed club | Student | Event approved after the student followed the club |
| Bookmark reminder | Student | `remind_at` has passed and the event has not started |
| Registration confirmed | Student | The student has a `going` registration |
| Event starting soon | Student | A registered event starts within 24 hours |
| Post approved or rejected | Organizer | `reviewed_at` is set; a rejection shows the reason |

- `remind_at` is set to 24 hours before the event starts when a bookmark is saved.
- The unread badge counts alerts newer than the last time the user opened the Alerts page. That one timestamp is kept in the browser.
- Alerts are fetched on page load and every 60 seconds while the page is open.

## 5. Screens

### 5.1 Routes

| Route | Screen | Role | Use cases |
|---|---|---|---|
| `#/login` | Log in | Everyone | UC02 |
| `#/signup` | Create account | Everyone | UC01 |
| `#/feed` | Event feed | Student | UC03, UC04, UC06, UC07 |
| `#/calendar` | Month calendar | Student | UC05 |
| `#/event/:id` | Event details | Student | UC06, UC07, UC09, UC10 |
| `#/my-events` | Registered and bookmarked events | Student | UC07, UC09 |
| `#/alerts` | Alerts | Student, Organizer | UC08 |
| `#/organizer` | My club's posts and their status | Organizer | UC11 |
| `#/organizer/new` | New event post | Organizer | UC11 |
| `#/organizer/edit/:id` | Revise a pending or rejected post | Organizer | UC11 |
| `#/organizer/event/:id` | Registration list and check-in | Organizer | UC12, UC13 |
| `#/admin` | Pending posts | Admin | UC14, UC15 |

After login, each role goes to its own first screen: `#/feed`, `#/organizer` or `#/admin`. A route for another role sends the user back to their own first screen. A user who is not logged in goes to `#/login`.

### 5.2 Screen behaviour

**Create account.** Fields: full name, matric number, email, password (at least 8 characters) and a consent checkbox that starts unticked. The notice beside it says what is stored (name, matric number, email, registrations and attendance), why, and who can see it.

**Event feed.** Search box, category buttons (All, Hackathon, Workshop, Talk, Social) and a grid of event cards. Search matches the event title and club name and ignores upper and lower case. Search and category work together. Each card shows category, title, club, date, time, venue and seats left, with Follow, bookmark and Register buttons.

**Calendar.** One month at a time with previous and next buttons. Each day lists its events. Registered events are highlighted. On narrow screens it becomes a list grouped by day.

**Event details.** All event fields, the shared link and one main button:

| State | Button |
|---|---|
| Can register | Register |
| Registered | Registered, with a Cancel link |
| Full, or deadline passed | Registration closed (disabled) |

**New event post.** All event fields, plus an optional Instagram or external link. The club list contains only clubs the organizer manages. Submitting shows the post as "Pending approval".

**Registration list.** Name, matric number, registration time and a Check in button for each student, with a count such as "12 of 30 checked in". Check in is disabled before the event day.

**Pending posts.** Full details of each post, oldest event first, with Approve and Reject. Reject opens a dialog that needs a reason.

Every screen that loads data has three more states: loading, empty (with a hint about what to do) and error (with a Try again button).

### 5.3 Form checks

| Field | Rule |
|---|---|
| Title | 3 to 120 characters |
| Description | Up to 2,000 characters |
| Venue | Required, up to 120 characters |
| Start | In the future |
| End | After the start |
| Registration deadline | Not after the start |
| Capacity | Whole number from 1 to 5,000 |
| Link | Optional; must start with `http://` or `https://` |
| Rejection reason | 1 to 500 characters |

The browser checks these first to give quick feedback. The database checks all of them again except "Start is in the future".

### 5.4 Visual style

These values come from the current prototype.

| Token | Value | Use |
|---|---|---|
| Navy | `#1C1B3A` | Header, text, tags |
| Cream | `#F6F3EC` | Page background |
| Orange | `#F28C28` | Main buttons, with navy text |
| Deep orange | `#B34A06` | Links |
| Muted | `#6B6B80` | Secondary text |
| Line | `#E4DFD3` | Borders |

- Font: Segoe UI, then Arial.
- The layout is designed for the web browser first and adapts to phones at 768 px and below.
- Buttons are at least 44 px high on phones.
- Every input has a visible label. Everything works with the keyboard, and focus is always visible.
- Status is always shown in words as well as colour.

## 6. Security and Privacy

| Risk | Control |
|---|---|
| A user gives themselves a higher role | The sign-up trigger always sets `student`. There is no write access to `users`. |
| A student reads other students' data | Row-level security limits `users` and `registrations` to the user's own rows |
| An organizer approves their own post | Organizer edits must end as `pending`. Only `review_event` approves, and it needs the admin role. |
| An organizer changes another club's event | `manages_club` is checked on every write and on check-in |
| Overbooking | Seat count is checked while the event row is locked |
| Script injection through event text | All user text is escaped before it is placed in the page |
| Unsafe links | Only `http` and `https` links are accepted; they open with `rel="noopener noreferrer"` |
| Stolen passwords | Supabase Auth hashes passwords; the team never sees them |
| Data intercepted in transit | HTTPS only, on both Vercel and Supabase |

**PDPA 2010.** The system collects only name, matric number, email, registrations and attendance. `consent_at` records when consent was given. The prototype uses made-up people only. A real launch would need the faculty's approval to store student data with a cloud provider.

## 7. Demo Data

1. In the Supabase dashboard, create four users under Authentication with the emails below and set each one's user metadata to a name, a matric number and `"consent": "true"`. If the dashboard form has no metadata field, sign them up through the app instead.
2. Keep the passwords in the team's private notes, not in the repository.
3. Run `seed.sql`.

| Email | Role in the demo |
|---|---|
| `student1@example.com` | Student who does tasks T1 to T3 |
| `student2@example.com` | Student who is already registered for today's event |
| `organizer@example.com` | Organizer of all four clubs |
| `admin@example.com` | Faculty admin |

`seed.sql` **deletes every club, event, follow, bookmark and registration**, then creates fresh demo data. Dates are relative to the day it runs, so one event is always "today" for the check-in task. Run it on the morning of each test day and again between participants. Never run it on a database with real data.

```sql
begin;
truncate public.registrations, public.bookmarks, public.follows,
         public.events, public.club_organizers, public.clubs restart identity;

update public.users set role = 'organizer' where email = 'organizer@example.com';
update public.users set role = 'admin'     where email = 'admin@example.com';

insert into public.clubs (name, category) values
  ('Computer Science Society', 'General'),
  ('AI Club', 'Artificial intelligence'),
  ('Cybersecurity Club', 'Security'),
  ('Gaming Club', 'Games');

insert into public.club_organizers (user_id, club_id)
select u.user_id, c.club_id from public.users u cross join public.clubs c
 where u.email = 'organizer@example.com';

-- day = days from today; times are Malaysia time.
insert into public.events (club_id, posted_by, approved_by, title, category, venue,
                           start_at, end_at, reg_deadline, capacity, status, reviewed_at)
select c.club_id, o.user_id,
       case when v.status = 'approved' then a.user_id end,
       v.title, v.category, v.venue, s.start_at, s.start_at + interval '2 hours',
       s.start_at - interval '1 hour', v.capacity, v.status,
       case when v.status = 'approved' then now() end
from (values
  ('Computer Science Society', 'Career Talk: Software Engineering', 'Talk', 'Auditorium', 0, 120, 'approved'),
  ('AI Club', 'Intro to Machine Learning', 'Workshop', 'Makmal 3', 5, 30, 'approved'),
  ('Cybersecurity Club', 'CTF Night', 'Hackathon', 'Makmal 1', 8, 40, 'approved'),
  ('Computer Science Society', 'FCSIT Hackathon', 'Hackathon', 'Dewan Kuliah A', 13, 80, 'approved'),
  ('Gaming Club', 'Game Jam Meetup', 'Social', 'Student Lounge', 18, 25, 'approved'),
  ('AI Club', 'AI Paper Reading Circle', 'Talk', 'Bilik Seminar', 21, 20, 'pending')
) as v (club, title, category, venue, day, capacity, status)
join public.clubs c on c.name = v.club
join public.users o on o.email = 'organizer@example.com'
join public.users a on a.email = 'admin@example.com'
cross join lateral (
  select ((now() at time zone 'Asia/Kuala_Lumpur')::date + v.day + time '20:00')
         at time zone 'Asia/Kuala_Lumpur' as start_at) s;

insert into public.registrations (user_id, event_id)
select u.user_id, e.event_id from public.users u, public.events e
 where u.email = 'student2@example.com'
   and e.title = 'Career Talk: Software Engineering';
commit;
```

## 8. Deployment

### 8.1 Supabase

1. Create a free project in the Singapore region, the closest to Malaysia.
2. Run the SQL in section 3, then load the demo data in section 7.
3. In the Auth settings, turn off email confirmation. The demo accounts have no real inbox.
4. Copy the project URL and the publishable key into `web/js/config.js`.

A free project can be paused after a period without use. Open it the day before testing and before the presentation.

### 8.2 Vercel

1. Import the team's GitHub repository.
2. Set the root directory to `ActivityMaxxing/web` (adjust if the repository starts at a different folder) and the framework preset to "Other". Leave the build command empty.
3. Every push to the main branch updates the live site. Every other branch gets its own preview link for review.

### 8.3 If the cloud is unavailable on presentation day

Use the recorded backup video, and keep the original single-page prototype on the demo laptop. It runs without internet access.

## 9. Testing

### 9.1 Functional tests

| ID | Test | Expected result | Covers |
|---|---|---|---|
| FT01 | Sign up without ticking consent | Refused with the consent message | UC01 |
| FT02 | Sign up with consent | Account created as a student; `consent_at` is set | UC01 |
| FT03 | Log in as each role | Each role reaches its own first screen | UC02 |
| FT04 | Student opens `#/admin` | Sent back to the feed | UC02 |
| FT05 | Choose Hackathon | Two events shown | UC04 |
| FT06 | Search "ai" | Only events with "ai" in the title or club name | UC04 |
| FT07 | Open the calendar | Events appear on the correct Malaysia date | UC05 |
| FT08 | Follow a club; admin approves its new post | Student gets an alert | UC06, UC08, UC14 |
| FT09 | Bookmark an event, then reload | Bookmark is still there | UC07 |
| FT10 | Register for an open event | Button shows Registered; confirmation alert appears | UC09, UC10 |
| FT11 | Register when full | "Registration closed" | UC09 |
| FT12 | Register after the deadline | "Registration closed" | UC09 |
| FT13 | Register twice | One registration only | UC09 |
| FT14 | Organizer submits a post | Shown as Pending approval; not in the student feed | UC11 |
| FT15 | Admin rejects without a reason | Refused | UC15 |
| FT16 | Admin rejects with a reason; organizer revises | Organizer sees the reason; post returns to pending | UC11, UC15 |
| FT17 | Organizer checks in a student today | Count goes up by one | UC12, UC13 |
| FT18 | Check in before the event day | Refused | UC13 |
| FT19 | Organizer tries to approve a post directly | Refused by the database | Security |
| FT20 | Student requests other students' registrations | No rows returned | Security |

### 9.2 Usability tests

Usability-Test-Plan.md covers tasks T1 to T6 with 6 to 8 participants. The demo data supports all six:

| Task | Demo data it uses |
|---|---|
| T1 Find the hackathons | CTF Night and FCSIT Hackathon |
| T2 Search "AI" and register | Intro to Machine Learning |
| T3 Follow and bookmark | Cybersecurity Club and CTF Night |
| T4 Post an event | The organizer account |
| T5 Check in one attendee | Career Talk, which is always today |
| T6 Approve a post | AI Paper Reading Circle |

In the test plan, participants now log in with a demo account instead of switching role at the top of the page.

## 10. Build Order

| Step | Work | Depends on |
|---|---|---|
| 1 | Supabase project, schema, demo data | None |
| 2 | Page frame, router, login and sign-up; first Vercel deployment | 1 |
| 3 | Feed, search, category filter, event details | 2 |
| 4 | Post, revise, approve and reject | 2 |
| 5 | Register, cancel, registration list, check-in | 3, 4 |
| 6 | Follow, bookmark, My events, alerts | 3, 4 |
| 7 | Calendar | 3 |
| 8 | Phone layout, loading, empty and error states | 3 to 7 |
| 9 | Functional tests FT01 to FT20, then the 30 December feature freeze | All |

**Fallback.** If step 1 or 2 is not working by 25 December, `api.js` can be rewritten to use `localStorage` without changing any page. The demo would then work on one device only, and the PRD would need to say so.
