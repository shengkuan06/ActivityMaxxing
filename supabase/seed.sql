-- ActivityMaxxing MVP Demo Data Seed
-- Source: SPEC.md Section 7
-- WARNING: Deletes every club, event, follow, bookmark and registration before seeding.
-- Prerequisites: Create the 4 demo users in Supabase Auth first:
--   student1@example.com, student2@example.com, organizer@example.com, admin@example.com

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
