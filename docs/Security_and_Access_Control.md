# Security and Access Control

*(Prepared by Isaac Toh Zhen Yong, Network Engineer — Team LastMinute, WIA2006)*

## 1. Security Architecture Overview

ActivityMaxxing follows a **defense-in-depth** architecture where the web browser is treated as untrusted. While the front end hides navigation links and action buttons that do not apply to the signed-in role, all authentication, authorization, and business-rule checks are enforced server-side inside **Supabase Auth** and **PostgreSQL** (Row-Level Security and stored functions).

- **Transport Security (HTTPS/TLS):** All browser-to-Vercel static asset delivery and browser-to-Supabase API requests run exclusively over HTTPS.
- **Credential Management:** User passwords are never handled or stored by the application code. **Supabase Auth** hashes and stores passwords in `auth.users` and issues signed JWT session tokens upon login.
- **Key Separation:** Only the public Supabase URL and **publishable key** are placed in `web/js/config.js`. The `service_role` / secret key is never committed to GitHub or exposed to the browser.

## 2. Role-Based Access Control (RBAC)

The system defines three user roles stored in `public.users.role`: `student`, `organizer`, and `admin`.

| Action | Student | Club Organizer | Faculty Admin | Enforcement Layer |
|---|---|---|---|---|
| View approved events | Yes | Yes | Yes | RLS policy `events_read` |
| Follow clubs, bookmark events | Yes | No | No | RLS policies `follows_own`, `bookmarks_own` |
| Register / cancel registration | Yes | No | No | RPC `register_for_event`, `cancel_registration` |
| Submit & revise pending/rejected posts | No | Own clubs only | No | RLS policies `events_submit`, `events_revise` |
| View pending/rejected posts | No | Own clubs only | Yes (all) | RLS policy `events_read` |
| Approve or reject pending posts | No | No | Yes | RPC `review_event` |
| View registration list & check in attendees | No | Own clubs only | No | RPC `registration_list`, `check_in` |
| View user profile records | Own row only | Own row + attendee names/matric on own events | Yes (all) | RLS `users_read` + RPC `registration_list` |
| Manage clubs, roles, and reports *(Later)* | No | No | Yes | Planned for post-MVP |

### Preventing Privilege Escalation
- Every new account created through sign-up is handled by the PostgreSQL trigger `public.handle_new_user()` (`AFTER INSERT ON auth.users`).
- The trigger unconditionally inserts the new row with the default role `'student'` and rejects the sign-up with `CONSENT_REQUIRED` if the PDPA consent flag is not `'true'`.
- Because `authenticated` users have **no `INSERT` or `UPDATE` privileges** on `public.users`, no user can modify their own role. In the MVP, organizer and admin promotions are performed only by a database administrator.

## 3. Database-Level Access Control (PostgreSQL RLS & RPCs)

### 3.1 Least-Privilege Table Grants & RLS
All seven application tables (`users`, `clubs`, `club_organizers`, `events`, `follows`, `bookmarks`, `registrations`) have **Row-Level Security (RLS) enabled**. Permissions start from `REVOKE ALL` for `anon` and `authenticated`, followed by minimal column- and table-level grants:

- **Anonymous (`anon`) access:** No direct table read/write access and no RPC execution rights (`REVOKE EXECUTE ON ALL FUNCTIONS ... FROM public, anon`).
- **Organizer revision guard (`events_revise`):** Organizers can only update rows belonging to clubs they manage (`manages_club(club_id)`) while `status IN ('pending', 'rejected')`. The `WITH CHECK` clause forces every revision back to `status = 'pending'` with `approved_by`, `reviewed_at`, and `rejection_reason` cleared, making self-approval impossible.
- **Registration privacy (`registrations_read`):** Students can select only their own registration rows (`user_id = auth.uid()`). Seat availability on the feed is exposed through the aggregate function `seats_taken()`, which returns counts only and never attendee identities.

### 3.2 Business-Rule Enforcement via `SECURITY DEFINER` Functions
Sensitive multi-step operations have no direct `INSERT`/`UPDATE` policies for clients and instead execute through controlled PostgreSQL functions (`set search_path = ''`):

| Function | Security & Integrity Control |
|---|---|
| `register_for_event(p_event_id)` | Verifies `has_role('student')`, locks the `events` row (`FOR UPDATE`) to prevent race-condition overbooking (NFR-07), checks `status = 'approved'`, `now() <= reg_deadline`, and active seat count `< capacity`. |
| `cancel_registration(p_event_id)` | Restricts cancellation to the student's own `going` registration before `start_at` and only if not yet checked in. |
| `review_event(p_event_id, p_approve, p_reason)` | Verifies `has_role('admin')`, enforces a non-empty `rejection_reason` when rejecting, and updates only `pending` posts while recording `approved_by` and `reviewed_at`. |
| `registration_list(p_event_id)` | Verifies `manages_club(e.club_id)` before returning attendee `full_name`, `matric_no`, and check-in timestamps. |
| `check_in(p_reg_id)` | Verifies `manages_club(v_event.club_id)`, confirms `rsvp_status = 'going'`, enforces Malaysia-time (`Asia/Kuala_Lumpur`) event-day check (`>= start_at::date`), and preserves the first check-in timestamp with `coalesce(checked_in_at, now())`. |

## 4. Application & Threat Mitigation Matrix

| Threat / Risk | Implemented Control |
|---|---|
| Self-promotion to organizer or admin | `handle_new_user()` forces `role = 'student'`; no client write grant on `public.users`. |
| Student reading other students' data (IDOR/BOLA) | RLS `users_read` and `registrations_read` filter by `user_id = auth.uid()`; verified by test `FT20`. |
| Organizer self-approving an event post | `events_revise` forces `status = 'pending'`; only `review_event` sets `approved` and requires `admin`; verified by test `FT19`. |
| Organizer modifying or checking in another club's event | `manages_club(club_id)` enforced in RLS and `check_in` / `registration_list` RPCs. |
| Overbooking the last seat (concurrency race) | `SELECT ... FOR UPDATE` row lock on `public.events` inside `register_for_event`. |
| Cross-Site Scripting (XSS) via event text | All user-supplied text is escaped or inserted via `textContent` rather than raw `innerHTML`. |
| Malicious external links (`javascript:` / `data:`) | Database `CHECK` constraint (`~* '^https?://'`) on `shared_link` and `instagram_link`; links open with `rel="noopener noreferrer"`. |
| Credential theft / password exposure | Passwords hashed by Supabase Auth; demo credentials stored outside the Git repository. |
| Traffic interception | Enforced HTTPS on both Vercel and Supabase endpoints. |

## 5. Privacy and PDPA 2010 Compliance

In accordance with the **Personal Data Protection Act 2010 (Malaysia)** and NFR-06:

1. **Data Minimization:** The system collects only `full_name`, `matric_no`, `email`, event registrations, and attendance timestamps. No NRIC numbers, phone numbers, addresses, or payment details are collected.
2. **Explicit Consent:** The account creation form displays a clear data-collection notice and starts with the consent checkbox unticked. Both the browser and the database trigger (`handle_new_user()`) block sign-up without consent, and `users.consent_at` records the exact UTC timestamp of consent.
3. **Prototype Data Policy:** The semester prototype and usability tests use synthetic demo accounts only (no real student personal data). Before any production deployment at FCSIT, formal faculty data-governance approval for cloud hosting in Singapore (`ap-southeast-1`) would be required.

## 6. Post-MVP Production Hardening Recommendations

During verification with the Supabase Security Advisor on the live prototype database, two production-only enhancements were noted for future rollout beyond the academic MVP:

- Enable **Leaked Password Protection** (HaveIBeenPwned check) in Supabase Auth and re-enable **email verification** (disabled in the MVP because demo accounts use placeholder `@example.com` addresses).
- Integrate **UM Single Sign-On (SSO)** (subfunction 1.1, Later) so student identities and matric numbers are verified directly against university records.
