# Functional Test-Case Table (FT01–FT20)

*(Prepared by Isaac Toh Zhen Yong, Network Engineer — Source: SPEC.md Section 9.1)*

**Test Environment**
- **Live URL:** *(paste Vercel URL once deployed)*
- **Backend:** Supabase (`hryszzexdccfatsovyif`, Singapore region)
- **Prerequisite:** Run `supabase/seed.sql` on the morning of testing so `Career Talk: Software Engineering` is dated today (Malaysia time).
- **Demo Accounts:** `student1@example.com`, `student2@example.com`, `organizer@example.com`, `admin@example.com`

## Test Execution Summary

| Total | Passed | Failed | Pending |
|---|---|---|---|
| 20 | 0 | 0 | 20 |

## Detailed Test Cases

| ID | Covers | Role / Account | Precondition | Test Steps | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|---|
| **FT01** | UC01, FR-02 | Guest (`#/signup`) | Not logged in | 1. Open `#/signup`.<br>2. Fill in valid name, matric no, email, and 8+ char password.<br>3. Leave the consent checkbox **unticked**.<br>4. Click Create Account. | Sign-up is refused with message: *"Please agree to the data collection notice to create an account."* No user row is created. | | Pending |
| **FT02** | UC01, FR-01, FR-04 | Guest (`#/signup`) | Not logged in | 1. Open `#/signup`.<br>2. Fill in valid name, unique matric no, email, and 8+ char password.<br>3. Tick the consent checkbox.<br>4. Click Create Account. | Account is created with role `student` and `consent_at` populated in `public.users`. User lands on `#/feed`. | | Pending |
| **FT03** | UC02, FR-03 | All 3 roles | Seeded demo accounts exist | 1. Log in as `student1@example.com`.<br>2. Log out and log in as `organizer@example.com`.<br>3. Log out and log in as `admin@example.com`. | Student lands on `#/feed`; Organizer lands on `#/organizer`; Admin lands on `#/admin`. | | Pending |
| **FT04** | UC02, FR-05 | Student (`student1`) | Logged in as `student1` | 1. Manually navigate to `#/admin` (and `#/organizer`) in the address bar. | Router redirects student back to `#/feed`. | | Pending |
| **FT05** | UC04, FR-12 | Student (`student1`) | Logged in on `#/feed` | 1. Click the **Hackathon** category filter button. | Only the 2 Hackathon events are shown: *CTF Night* and *FCSIT Hackathon*. | | Pending |
| **FT06** | UC04, FR-12 | Student (`student1`) | Logged in on `#/feed` (category = All) | 1. Type `ai` into the search box. | Only approved events with "ai" in the title or club name are shown (e.g., *Intro to Machine Learning* by AI Club), case-insensitively. | | Pending |
| **FT07** | UC05, FR-14 | Student (`student1`) | Logged in | 1. Open `#/calendar`.<br>2. Check the dates of seeded events. | All approved events appear on their exact Malaysia-time (`UTC+8`) calendar dates; registered events are highlighted. | | Pending |
| **FT08** | UC06, UC08, UC14, FR-15, FR-17 | Student (`student1`) + Admin (`admin`) | Fresh seed data | 1. As `student1`, follow **AI Club**.<br>2. As `admin`, open `#/admin` and approve *AI Paper Reading Circle*.<br>3. As `student1`, open `#/alerts`. | `student1` sees a new-event alert for *AI Paper Reading Circle* from AI Club, and the event appears in `#/feed`. | | Pending |
| **FT09** | UC07, FR-16 | Student (`student1`) | Logged in on `#/feed` | 1. Bookmark *CTF Night*.<br>2. Refresh the browser page (`F5`).<br>3. Check `#/my-events`. | Bookmark persists after reload and appears in `#/my-events` (`remind_at` set to 24 h before start). | | Pending |
| **FT10** | UC09, UC10, FR-21, FR-24 | Student (`student1`) | Logged in on `#/event/:id` for an open event | 1. Open *Intro to Machine Learning*.<br>2. Click **Register**. | Button changes to **Registered** (with Cancel link), seats left decreases by 1, and a registration confirmation alert appears in `#/alerts`. | | Pending |
| **FT11** | UC09, FR-22 | Student (`student1`) | Approved event with `capacity = 1` already taken by `student2` | 1. Open the full event as `student1`.<br>2. Observe button state (and attempt RPC if needed). | UI shows disabled **"Registration closed"** (full); direct RPC call fails with `EVENT_FULL`. | | Pending |
| **FT12** | UC09, FR-22 | Student (`student1`) | Approved event whose `reg_deadline` is in the past | 1. Open the past-deadline event as `student1`.<br>2. Observe button state (and attempt RPC if needed). | UI shows disabled **"Registration closed"** (deadline passed); direct RPC call fails with `DEADLINE_PASSED`. | | Pending |
| **FT13** | UC09, FR-23 | Student (`student1`) | Already registered for an event | 1. Trigger registration a second time for the same event (e.g., via double-click or RPC). | Only one registration row exists for `(user_id, event_id)`; no duplicate seat is consumed. | | Pending |
| **FT14** | UC11, FR-06, FR-07 | Organizer (`organizer`) | Logged in on `#/organizer/new` | 1. Fill in valid event details (with optional `https://` link) for a managed club.<br>2. Submit the form.<br>3. Check `#/organizer`, `#/feed` (as student), and `#/admin` (as admin). | Post appears as **Pending approval** in `#/organizer` and `#/admin`, and is **not** visible in the student feed. | | Pending |
| **FT15** | UC15, FR-30 | Admin (`admin`) | Logged in on `#/admin` with a pending post | 1. Click **Reject** on a pending post.<br>2. Leave the reason blank and submit. | Refused with message: *"Please give the organizer a reason."* Post remains `pending`. | | Pending |
| **FT16** | UC11, UC15, FR-08, FR-09, FR-18 | Admin (`admin`) + Organizer (`organizer`) | Pending post exists | 1. As `admin`, reject the post with a valid reason (e.g., *"Venue not confirmed"*).<br>2. As `organizer`, view `#/organizer` and `#/alerts`, then open `#/organizer/edit/:id`, update the post, and resubmit. | Organizer sees the rejection reason and alert; after resubmission, status returns to `pending` and `rejection_reason` is cleared. | | Pending |
| **FT17** | UC12, UC13, FR-26, FR-27 | Organizer (`organizer`) | Seeded today's event (*Career Talk*) has `student2` registered | 1. As `organizer`, open `#/organizer/event/:id` for *Career Talk: Software Engineering*.<br>2. Click **Check in** next to `student2`. | `student2` is marked checked in with timestamp, and the checked-in count increases by 1 (e.g., `1 of 1 checked in`). | | Pending |
| **FT18** | UC13, FR-27 | Organizer (`organizer`) | Future approved event with a registration | 1. As `organizer`, open `#/organizer/event/:id` for a future event (e.g., *Intro to Machine Learning*).<br>2. Check button state / attempt `check_in` RPC. | Check-in button is disabled; direct RPC call fails with `NOT_EVENT_DAY` (*"Check-in opens on the day of the event."*). | | Pending |
| **FT19** | Security (NFR-05) | Organizer (`organizer`) | Logged in as `organizer` with a pending event ID | 1. In browser DevTools console, attempt a direct Supabase `update({ status: 'approved' })` on `events` AND attempt `rpc('review_event', { p_event_id, p_approve: true })`. | Both are refused by PostgreSQL (RLS policy violation on `update`; `ADMINS_ONLY` exception on `review_event`). | | Pending |
| **FT20** | Security (NFR-05, NFR-06) | Student (`student1`) | Logged in as `student1`; `student2` is registered for *Career Talk* | 1. In browser DevTools console, run `supabase.from('registrations').select('*')` and `supabase.from('users').select('*')`. | Only `student1`'s own rows are returned; `student2`'s registration and user profile are never returned (0 other-user rows). | | Pending |

## Quick Console Snippets for Security Tests (FT19 & FT20)

Run these in the browser DevTools Console while logged in as the relevant role (if `supabase` isn't exposed globally, import it using the CDN module + `./js/config.js`):

- **FT19 (while logged in as `organizer@example.com`):**
  1. Direct update test → expect RLS error:
     ```js
     await supabase.from('events').update({ status: 'approved' }).eq('status', 'pending');
     ```
  2. Admin RPC test → expect `ADMINS_ONLY`:
     ```js
     await supabase.rpc('review_event', { p_event_id: 6, p_approve: true });
     ```
- **FT20 (while logged in as `student1@example.com`):**
  - Query all registrations → expect only `student1`'s rows (never `student2`'s):
    ```js
    await supabase.from('registrations').select('*');
    ```
