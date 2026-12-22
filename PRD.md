# ActivityMaxxing: Product Requirements Document

**Course:** WIA2006 Systems Analysis, Modelling and Design
**Team:** LastMinute
**Version:** 1.0, 22 December 2026
**Companion document:** SPEC.md (how the MVP is built)

| Member | Role |
|---|---|
| Goh Sheng Kuan | Project Manager (Group Leader) |
| Rohinesh Segar | System Analyst |
| Muhammad Ahsan Abdullah | Programmer |
| Chong Jing Kang | UI Engineer |
| Isaac Toh Zhen Yong | Network Engineer |

## 1. Summary

ActivityMaxxing is a web application that brings every FCSIT event, activity and hackathon into one searchable feed, with alerts, registration and attendance tracking. It serves three groups: students, club organizers and faculty admins.

This document describes the problem, the requirements and the full system design. It brings together the models from Weekly Progress 4 to 8. Each feature has one of these labels:

- **MVP:** built in this semester's prototype.
- **Later:** designed here but not built yet.
- **Out of scope:** not part of this system.

## 2. Problem

### 2.1 How it works today

Each FCSIT club announces events on its own Instagram page and in WhatsApp groups, and collects sign-ups with separate Google Forms. Figure 1 shows the existing system.

![Figure 1: Functional decomposition of the existing system (As-Is)](diagrams/FDD_Existing.png)

### 2.2 What goes wrong

| Problem | Who it affects | Result |
|---|---|---|
| Events are spread across many club pages and groups | Students | They check pages one by one |
| Posts get buried and stories disappear after 24 hours | Students, clubs | Missed events and deadlines |
| Every event uses its own form | Organizers | Sign-ups and attendance are handled by hand |
| There is no single record of activities | Faculty | Staff compile records manually |

Our questionnaire supports the first problem: most students who answered find it frustrating to check club pages one by one.

### 2.3 What changes

| Today (As-Is) | ActivityMaxxing (To-Be) |
|---|---|
| 1.0 Announce events on Instagram and WhatsApp | One post in one central feed (2.1, 3.1) |
| 2.0 Visit club pages to find events | Search, calendar, follows and alerts (3.2, 3.3, 4.1, 4.3) |
| 3.0 Handle sign-ups with separate Google Forms | Registration, lists and attendance in one place (5.1, 5.2, 5.3) |
| No equivalent | Post approval, club management and reports (6.1, 6.2, 6.3) |

## 3. Goals

| Goal | How we measure it |
|---|---|
| Students find events in one place | Usability tasks T1 and T2 completed without help |
| Students stop missing deadlines | Following, bookmarking and alerts work (T3) |
| Organizers handle sign-ups and attendance in one system | Tasks T4 and T5 completed without help |
| The faculty controls what is published | No post reaches the feed without approval (T6) |
| The system is easy to use | Average SUS score of 68 or more |

Weekly Progress 4 estimates the value of a full deployment: benefits of RM10,400 a year at full use, a net present value of RM12,940 over five years, and break-even in about 2.7 years.

## 4. Users

| User | What they need | What they do in the system |
|---|---|---|
| Student | Find events quickly and not miss deadlines | Browse, search, follow, bookmark, register |
| Club organizer | Reach students and manage sign-ups | Post events, see registrations, check in attendees |
| Faculty admin | Keep content suitable and have one record | Approve or reject posts, manage clubs, view reports |

The email service is an outside system that delivers alerts. It is a secondary actor, not a user.

## 5. Scope

### 5.1 MVP and Later

This table covers all 18 subfunctions from the Weekly Progress 6 functional decomposition diagram.

| No. | Subfunction | MVP | Later |
|---|---|---|---|
| 1.1 | Authenticate users | Log in with email and password | UM single sign-on |
| 1.2 | Register account and give consent | Yes | |
| 1.3 | Apply role-based permissions | Yes | |
| 2.1 | Create post directly or by shared link | Yes; the organizer pastes a link | |
| 2.2 | Edit or delete event posts | Revise pending and rejected posts | Edit approved posts; delete posts |
| 2.3 | Track approval status | Yes | |
| 3.1 | Browse the central event feed | Yes | |
| 3.2 | Search and filter by category, date and club | Search by title and club name; category filter | Separate date and club filters |
| 3.3 | View the event calendar | Yes | |
| 4.1 | Follow clubs and categories | Follow clubs | Follow categories |
| 4.2 | Bookmark events | Yes | |
| 4.3 | Send email or in-app alerts and reminders | In-app alerts | Email alerts |
| 5.1 | Register or RSVP for events | Yes | |
| 5.2 | View registration lists | Yes | |
| 5.3 | Record attendance | Yes | |
| 6.1 | Approve, reject and moderate posts | Approve and reject | Take down a published post |
| 6.2 | Manage clubs and organizer roles | | Yes |
| 6.3 | Generate activity reports | | Yes |

In the MVP, clubs and organizer roles are set up directly in the database.

### 5.2 Out of scope

- Other UM faculties
- Online payment or ticketing
- Reading or scraping Instagram automatically
- A separately built native mobile app

### 5.3 Android option (Later)

Weekly Progress 4 rejected a native app because it needs separate Android and iOS builds. If the web version succeeds, Capacitor could package the same web code as an Android app. The team would not write a second front end: `npx cap sync android` copies the existing web files into the Android project. This would need a scope change agreed under our change control process.

## 6. Functional Requirements

### 6.1 Accounts and access (process 1.0)

| ID | Requirement | Use case | Release |
|---|---|---|---|
| FR-01 | A student can create an account with name, matric number, email and password. | UC01 | MVP |
| FR-02 | Account creation is refused unless the student agrees to data collection. The time of consent is stored. | UC01 | MVP |
| FR-03 | All users log in on the same page and reach the first screen for their role. | UC02 | MVP |
| FR-04 | New accounts are always students. Only an admin can grant the organizer role. | UC01, UC16 | MVP |
| FR-05 | Each role can use only its own functions. | UC02 | MVP |

### 6.2 Event posts (process 2.0)

| ID | Requirement | Use case | Release |
|---|---|---|---|
| FR-06 | An organizer can post an event for a club they manage, with an optional Instagram or external link. | UC11 | MVP |
| FR-07 | The system checks required fields before saving, then saves the post as pending. | UC11 | MVP |
| FR-08 | An organizer can see each post's status and the reason for any rejection. | UC11 | MVP |
| FR-09 | An organizer can revise a pending or rejected post, which returns it to pending. | UC11 | MVP |
| FR-10 | An organizer can edit an approved post, which needs approval again, or delete a post. | UC11 | Later |

### 6.3 Event discovery (process 3.0)

| ID | Requirement | Use case | Release |
|---|---|---|---|
| FR-11 | A student sees all approved upcoming events in one feed, soonest first. | UC03 | MVP |
| FR-12 | A student can search by event title or club name and filter by category. | UC04 | MVP |
| FR-13 | A student can filter by date range and by club. | UC04 | Later |
| FR-14 | A student can view events on a monthly calendar, with registered events highlighted. | UC05 | MVP |

### 6.4 Follows and alerts (process 4.0)

| ID | Requirement | Use case | Release |
|---|---|---|---|
| FR-15 | A student can follow and unfollow clubs. | UC06 | MVP |
| FR-16 | A student can bookmark an event, which sets a reminder 24 hours before it starts. | UC07 | MVP |
| FR-17 | A student gets an in-app alert when a followed club has a new approved event, and before a bookmarked or registered event starts. | UC08 | MVP |
| FR-18 | An organizer gets an in-app alert when a post is approved or rejected. | UC08, UC14 | MVP |
| FR-19 | Alerts and confirmations are also sent by email. | UC08, UC10 | Later |
| FR-20 | A student can follow event categories. | UC06 | Later |

### 6.5 Participation (process 5.0)

| ID | Requirement | Use case | Release |
|---|---|---|---|
| FR-21 | A student can register while seats are left and before the deadline. | UC09 | MVP |
| FR-22 | A full or closed event shows "Registration closed". | UC09 | MVP |
| FR-23 | A student has at most one registration per event. | UC09 | MVP |
| FR-24 | Every registration produces an in-app confirmation. | UC10 | MVP |
| FR-25 | A student can cancel a registration before the event starts, which frees the seat. | UC09 | MVP |
| FR-26 | An organizer can view the registration list for their own club's events. | UC12 | MVP |
| FR-27 | An organizer can check in registered students from the event day onwards. | UC13 | MVP |

### 6.6 Administration (process 6.0)

| ID | Requirement | Use case | Release |
|---|---|---|---|
| FR-28 | An admin can see all pending posts. | UC14 | MVP |
| FR-29 | An admin can approve a post, which publishes it to the feed and calendar. | UC14 | MVP |
| FR-30 | An admin can reject a post and must give a reason. | UC14, UC15 | MVP |
| FR-31 | An admin can take down a published post. | UC14 | Later |
| FR-32 | An admin can add and edit clubs, and appoint or remove organizers. | UC16 | Later |
| FR-33 | An admin can generate a report of events, registrations and attendance for a chosen period. | UC17 | Later |

## 7. Non-Functional Requirements

| ID | Area | Requirement |
|---|---|---|
| NFR-01 | Usability | A first-time user completes the main task for their role without help. Average SUS score is 68 or more. |
| NFR-02 | Speed | The event feed appears within 3 seconds on campus Wi-Fi. |
| NFR-03 | Devices | Works in current versions of Chrome, Edge, Firefox and Safari. Designed for the web first and usable on phones from 360 px wide. |
| NFR-04 | Accessibility | Text contrast meets WCAG 2.1 AA. Everything works with a keyboard. Status is never shown by colour alone. |
| NFR-05 | Security | All traffic uses HTTPS. Passwords are stored only as hashes. Permissions are enforced by the database, not just the screens. |
| NFR-06 | Privacy | Only the data in section 11 is collected, with consent, as the Personal Data Protection Act 2010 requires. |
| NFR-07 | Reliability | Two students can never take the same last seat. |
| NFR-08 | Maintainability | One code base for all devices. All database calls are in one file. |
| NFR-09 | Growth | Other faculties could be added later without redesigning the main tables. |

## 8. System Design: Functions

Figure 2 breaks the proposed system into six functions and 18 subfunctions. The same six numbers are used for the DFD processes and to group the use cases.

![Figure 2: Functional decomposition of ActivityMaxxing (To-Be)](diagrams/FDD_Proposed.png)

## 9. System Design: Data Flow

### 9.1 Context diagram

Figure 3 shows the whole system as one process with four external entities and 19 data flows.

![Figure 3: Context diagram](../Weekly%20Progress/WP7%20diagrams/Context_Diagram.png)

| External entity | Sends to the system | Receives from the system |
|---|---|---|
| Student | Account and login details; search and filter criteria; follow and bookmark selections; registration / RSVP | Event feed and calendar; in-app alerts and reminders; registration confirmation |
| Club Organizer | Login details; event post details; attendance check-in | Approval status; registration list |
| Faculty Admin | Login details; post decisions; club and role updates; report request | Pending posts; activity reports |
| Email Service | None | Email alerts and reminders |

Instagram is not an external entity. Organizers paste a link into the post, but the system never exchanges data with Instagram.

### 9.2 DFD Level 0

![Figure 4: DFD Level 0](../Weekly%20Progress/WP7%20diagrams/DFD_Level_0.png)

| No. | Process | What it does | Data stores |
|---|---|---|---|
| 1.0 | Manage Accounts & Access | Registers students with consent, checks logins, applies permissions | D1 |
| 2.0 | Manage Event Posts | Accepts posts, saves them as pending, returns their status | D2, D3 |
| 3.0 | Discover Events | Returns approved events as a feed and calendar | D3 |
| 4.0 | Manage Follows & Alerts | Saves follows and bookmarks, sends alerts | D1, D3, D4 |
| 5.0 | Manage Participation | Records registrations and attendance, returns lists | D3, D5 |
| 6.0 | Administer Platform | Handles approvals, clubs, roles and reports | D1, D2, D3, D5 |

The two diagrams balance: all 19 external flows appear on both.

## 10. System Design: Database

Figure 5 refines the five data stores into seven entities.

![Figure 5: Entity relationship diagram](../Weekly%20Progress/WP8%20diagrams/ERD.png)

| Entity | What one row is | Data store |
|---|---|---|
| USER | One account: student, organizer or admin | D1 Users |
| CLUB | One FCSIT club or society | D2 Clubs |
| CLUB_ORGANIZER | One user's organizer role in one club | D2 Clubs |
| EVENT | One event post | D3 Events |
| FOLLOW | One student following one club | D4 Follows & Bookmarks |
| BOOKMARK | One student saving one event | D4 Follows & Bookmarks |
| REGISTRATION | One student's registration and check-in for one event | D5 Registrations & Attendance |

### 10.1 Business rules

| Rule | Where it applies |
|---|---|
| Every event belongs to exactly one club. | EVENT.club_id |
| A user can organize several clubs, and every club has at least one organizer. | CLUB_ORGANIZER |
| Only an approved event is visible to students. | EVENT.status |
| `approved_by` is empty until an admin reviews the post. It then holds the reviewing admin, whether the post was approved or rejected. | EVENT |
| A rejected event always has a reason. | EVENT.rejection_reason |
| A student registers at most once per event. | REGISTRATION (user_id, event_id) |
| Active registrations never exceed the capacity. | EVENT.capacity |
| The registration deadline is not after the start. | EVENT.reg_deadline |

## 11. Data Dictionary

### 11.1 Notation

| Symbol | Meaning |
|---|---|
| = | consists of |
| + | and |
| [ a / b ] | one of |
| { } | zero or more |
| ( ) | optional |
| PK, FK | primary key, foreign key |

### 11.2 Data flows

| Data flow | From | To | Contents |
|---|---|---|---|
| Account and login details | Student | 1.0 | email + password + (full_name + matric_no + consent) |
| Login details | Club Organizer, Faculty Admin | 1.0 | email + password |
| Search and filter criteria | Student | 3.0 | (search text) + (category) |
| Event feed and calendar | 3.0 | Student | { title + category + club name + start_at + end_at + venue + seats left } |
| Follow and bookmark selections | Student | 4.0 | [ club_id / event_id ] + [ add / remove ] |
| In-app alerts and reminders | 4.0 | Student | { alert type + event title + club name + start_at } |
| Email alerts and reminders | 4.0 | Email Service | email + full_name + alert type + event title + start_at + venue |
| Registration / RSVP | Student | 5.0 | event_id + [ register / cancel ] |
| Registration confirmation | 5.0 | Student | event title + start_at + venue + rsvp_status |
| Event post details | Club Organizer | 2.0 | club_id + title + description + category + venue + start_at + end_at + reg_deadline + capacity + (shared_link) |
| Approval status | 2.0 | Club Organizer | event title + status + (rejection_reason) |
| Attendance check-in | Club Organizer | 5.0 | reg_id |
| Registration list | 5.0 | Club Organizer | { full_name + matric_no + registered_at + (checked_in_at) } |
| Pending posts | 6.0 | Faculty Admin | { event post details + organizer name } |
| Post decisions | Faculty Admin | 6.0 | event_id + [ approve / reject + rejection_reason ] |
| Club and role updates | Faculty Admin | 6.0 | [ club details / user_id + club_id + position ] |
| Report request | Faculty Admin | 6.0 | start date + end date + (club_id) |
| Activity reports | 6.0 | Faculty Admin | { club name + event title + start_at + number registered + number attended } |

"Login details" is listed once but is two flows on the context diagram, one for each entity, so the table covers all 19.

### 11.3 Data stores

| ID | Data store | Contents |
|---|---|---|
| D1 | Users | { USER } |
| D2 | Clubs | { CLUB } + { CLUB_ORGANIZER } |
| D3 | Events | { EVENT } |
| D4 | Follows & Bookmarks | { FOLLOW } + { BOOKMARK } |
| D5 | Registrations & Attendance | { REGISTRATION } |

### 11.4 Data elements

All examples are made up. Times are stored in UTC and shown here in Malaysia time.

**USER**

| Element | Type | Size | Key | Description | Example |
|---|---|---|---|---|---|
| user_id | UUID | 36 | PK | Account identifier | 3f2a91c4-... |
| full_name | Text | 100 | | Name shown on registration lists | Aina Binti Ali |
| matric_no | Text | 20 | | Student matric number; empty for staff | 25000001 |
| email | Text | 255 | | Login email; unique | student1@example.com |
| password_hash | Text | 60 | | Hashed password, kept by the login service | (hidden) |
| role | Text | 9 | | student, organizer or admin | student |
| consent_at | Date and time | | | When the user agreed to data collection | 2027-01-02 10:15 |
| created_at | Date and time | | | When the account was created | 2027-01-02 10:15 |

**CLUB**

| Element | Type | Size | Key | Description | Example |
|---|---|---|---|---|---|
| club_id | Integer | | PK | Club identifier | 3 |
| name | Text | 100 | | Club name; unique | Cybersecurity Club |
| description | Text | | | About the club | Runs CTF events |
| category | Text | | | Area of interest | Security |
| instagram_link | Text | | | Link to the club's page; optional | https://example.com/club |
| created_at | Date and time | | | When the club was added | 2027-01-02 09:00 |

**CLUB_ORGANIZER**

| Element | Type | Size | Key | Description | Example |
|---|---|---|---|---|---|
| user_id | UUID | 36 | PK, FK | The organizer | 8b17c0de-... |
| club_id | Integer | | PK, FK | The club they manage | 3 |
| position | Text | | | Role in the committee | Secretary |
| appointed_at | Date and time | | | When the role was given | 2027-01-02 09:05 |

**EVENT**

| Element | Type | Size | Key | Description | Example |
|---|---|---|---|---|---|
| event_id | Integer | | PK | Event identifier | 12 |
| club_id | Integer | | FK | Host club | 3 |
| posted_by | UUID | 36 | FK | Organizer who posted it | 8b17c0de-... |
| approved_by | UUID | 36 | FK | Admin who reviewed it; empty until then | c41e77ab-... |
| title | Text | 120 | | Event name, at least 3 characters | CTF Night |
| description | Text | 2,000 | | Details for students | Bring a laptop |
| category | Text | 9 | | Hackathon, Workshop, Talk or Social | Hackathon |
| venue | Text | 120 | | Location | Makmal 1 |
| start_at | Date and time | | | Start | 2027-01-12 20:00 |
| end_at | Date and time | | | End; after the start | 2027-01-12 22:00 |
| reg_deadline | Date and time | | | Last time to register | 2027-01-12 19:00 |
| capacity | Integer | | | Seats, from 1 to 5,000 | 40 |
| shared_link | Text | | | Instagram or external link; optional | https://example.com/post |
| status | Text | 8 | | pending, approved or rejected | approved |
| reviewed_at | Date and time | | | When an admin reviewed it | 2027-01-03 14:20 |
| rejection_reason | Text | 500 | | Required when rejected | Venue not confirmed |

**FOLLOW**

| Element | Type | Size | Key | Description | Example |
|---|---|---|---|---|---|
| user_id | UUID | 36 | PK, FK | The student | 3f2a91c4-... |
| club_id | Integer | | PK, FK | The club followed | 3 |
| followed_at | Date and time | | | When the follow began | 2027-01-02 10:30 |

**BOOKMARK**

| Element | Type | Size | Key | Description | Example |
|---|---|---|---|---|---|
| user_id | UUID | 36 | PK, FK | The student | 3f2a91c4-... |
| event_id | Integer | | PK, FK | The event saved | 12 |
| saved_at | Date and time | | | When it was saved | 2027-01-04 11:00 |
| remind_at | Date and time | | | When to show the reminder | 2027-01-11 20:00 |

**REGISTRATION**

| Element | Type | Size | Key | Description | Example |
|---|---|---|---|---|---|
| reg_id | Integer | | PK | Registration identifier | 57 |
| user_id | UUID | 36 | FK | The student | 3f2a91c4-... |
| event_id | Integer | | FK | The event | 12 |
| rsvp_status | Text | 9 | | going or cancelled | going |
| registered_at | Date and time | | | When they registered | 2027-01-04 11:05 |
| checked_in_at | Date and time | | | When they were checked in; empty if absent | 2027-01-12 20:03 |

## 12. System Design: Use Cases

Figure 6 shows four actors and 17 use cases.

![Figure 6: Use case diagram](../Weekly%20Progress/WP8%20diagrams/Use_Case.png)

| ID | Use case | Actor | Process | Release |
|---|---|---|---|---|
| UC01 | Register Account | Student | 1.0 | MVP |
| UC02 | Log In | Student, Club Organizer, Faculty Admin | 1.0 | MVP |
| UC03 | Browse Event Feed | Student | 3.0 | MVP |
| UC04 | Search & Filter Events («extend» UC03) | Student | 3.0 | MVP |
| UC05 | View Event Calendar | Student | 3.0 | MVP |
| UC06 | Follow Club | Student | 4.0 | MVP |
| UC07 | Bookmark Event | Student | 4.0 | MVP |
| UC08 | Receive Event Alerts | Student, Email Service | 4.0 | MVP in-app; email Later |
| UC09 | Register for Event | Student | 5.0 | MVP |
| UC10 | Send Registration Confirmation («include» of UC09) | System | 5.0 | MVP in-app; email Later |
| UC11 | Submit Event Post | Club Organizer | 2.0 | MVP |
| UC12 | View Registration List | Club Organizer | 5.0 | MVP |
| UC13 | Check In Attendance | Club Organizer | 5.0 | MVP |
| UC14 | Review Event Post | Faculty Admin | 6.0 | MVP |
| UC15 | Give Rejection Reason («extend» UC14) | Faculty Admin | 6.0 | MVP |
| UC16 | Manage Clubs & Roles | Faculty Admin | 6.0 | Later |
| UC17 | Generate Activity Report | Faculty Admin | 6.0 | Later |

### 12.1 UC09 Register for Event

| Item | Description |
|---|---|
| Actor | Student |
| Precondition | The student is logged in and the event is approved. |
| Main flow | 1. The student selects Register. 2. The system checks seats and the deadline. 3. The system saves the registration as going. 4. The system sends a confirmation. 5. The event is highlighted in the student's calendar and a reminder is set. |
| Alternatives | 2a. Full or past the deadline: "Registration closed" is shown. 3a. Already registered: the existing registration is shown. |
| Postcondition | The registration appears on the organizer's list. |

### 12.2 UC11 Submit Event Post

| Item | Description |
|---|---|
| Actor | Club Organizer |
| Precondition | The organizer is logged in and manages at least one club. |
| Main flow | 1. The organizer enters the event details and may paste a link. 2. The system checks the fields. 3. The system saves the post as pending. 4. The post appears in the admin's pending list. |
| Alternatives | 2a. A field is invalid: the system shows the problem beside the field. 3a. The post was rejected before: the organizer sees the reason, revises it and resubmits. |
| Postcondition | The post is pending and hidden from students. |

### 12.3 UC14 Review Event Post

| Item | Description |
|---|---|
| Actor | Faculty Admin |
| Precondition | The admin is logged in and a post is pending. |
| Main flow | 1. The admin opens a pending post. 2. The admin approves it. 3. The system publishes it to the feed and calendar. 4. Followers of the club get an alert, and the organizer sees the approval. |
| Alternatives | 2a. The admin rejects it and gives a reason (UC15). The organizer is told why and can resubmit. |
| Postcondition | The post is approved or rejected, and the reviewer and time are recorded. |

### 12.4 UC13 Check In Attendance

| Item | Description |
|---|---|
| Actor | Club Organizer |
| Precondition | It is the event day or later, and the organizer manages the host club. |
| Main flow | 1. The organizer opens the registration list. 2. The organizer selects Check in beside the student. 3. The system records the time. |
| Alternatives | 2a. The event day has not come: check-in is unavailable. 2b. The student is already checked in: the first time is kept. |
| Postcondition | Attendance is stored and available for activity reports. |

## 13. System Design: Workflows

**Event post approval.** Every post goes through a field check and an admin review before students see it.

![Figure 7: Activity diagram, event post approval](../Weekly%20Progress/WP8%20diagrams/Activity_Post_Approval.png)

**Registration to check-in.** A student finds an event, then bookmarks it or registers. The organizer checks them in on the day.

![Figure 8: Activity diagram, event registration and check-in](../Weekly%20Progress/WP8%20diagrams/Activity_Registration.png)

## 14. System Design: Architecture

Weekly Progress 4 set the design: a responsive front end in HTML, CSS and JavaScript that talks to a back-end server with a relational database. Figure 9 shows how the prototype carries this out.

![Figure 9: System architecture](diagrams/System_Architecture.png)

| Part of the design | Prototype choice | Why |
|---|---|---|
| Front end | HTML, CSS and JavaScript | Matches Weekly Progress 4 and the team's skills |
| Web hosting | Vercel | Free for a student project, HTTPS included, updates from GitHub |
| Back end and database | Supabase (PostgreSQL) | Relational, so each ERD entity becomes one table; login is included |
| Email service | Not connected in the MVP | In-app alerts cover the demo; email is newer to the team |

We considered keeping data in the browser with `localStorage`. It is simpler, but the data stays on one device. An organizer's post on one laptop would never reach an admin on another, which breaks the approval workflow in Figure 7.

### 14.1 Access control

| Action | Student | Organizer | Admin |
|---|---|---|---|
| View approved events | Yes | Yes | Yes |
| Follow, bookmark, register | Yes | No | No |
| Submit and revise posts | No | Own clubs | No |
| View registration list and check in | No | Own clubs | No |
| See pending posts | No | Own clubs | Yes |
| Approve or reject posts | No | No | Yes |
| View user records | Own only | Names and matric numbers on own registration lists | Yes |
| Manage clubs, roles and reports (Later) | No | No | Yes |

### 14.2 Screens

| Role | MVP screens |
|---|---|
| Everyone | Log in; Create account |
| Student | Event feed; Calendar; Event details; My events; Alerts |
| Organizer | My posts; New or revised post; Registration list and check-in; Alerts |
| Admin | Pending posts |

## 15. Traceability

| Process | Requirements | Use cases | Entities | Usability task |
|---|---|---|---|---|
| 1.0 Manage Accounts & Access | FR-01 to FR-05 | UC01, UC02 | USER | All tasks (log in) |
| 2.0 Manage Event Posts | FR-06 to FR-10 | UC11 | EVENT, CLUB | T4 |
| 3.0 Discover Events | FR-11 to FR-14 | UC03 to UC05 | EVENT | T1, T2 |
| 4.0 Manage Follows & Alerts | FR-15 to FR-20 | UC06 to UC08 | FOLLOW, BOOKMARK | T3 |
| 5.0 Manage Participation | FR-21 to FR-27 | UC09, UC10, UC12, UC13 | REGISTRATION | T2, T5 |
| 6.0 Administer Platform | FR-28 to FR-33 | UC14 to UC17 | EVENT, CLUB, CLUB_ORGANIZER, REGISTRATION | T6 |

## 16. Design Changes Since the Weekly Reports

| Change | Earlier design | Reason |
|---|---|---|
| The prototype is hosted online with Vercel and Supabase | WP3 and WP4: runs locally | Three roles can use it on different devices. The free plans keep the hosting cost at RM0. |
| EVENT gains `reviewed_at` and `rejection_reason` | WP8 ERD has neither | The approval workflow sends the organizer a reason, so it must be stored. New-event alerts need the review time. |
| `password_hash` is kept by the login service | WP8 ERD: in USER | The team never handles passwords directly |
| REGISTRATION status can be `cancelled` | WP8 names only `going` | Students can free a seat they no longer need |
| FOLLOW covers clubs only | WP6 and WP7: clubs and categories | The WP8 ERD has no category follow; it is marked Later |
| Revising a post is part of UC11 | WP6 lists it as 2.2; WP8 has no use case for it | Links the FDD function to a use case |

## 17. Risks

| Risk | Likelihood | Effect | Response |
|---|---|---|---|
| Back-end work is new to some members | Medium | Features are late | Database scripts are written and tested in the SPEC. Fallback is `localStorage` if login does not work by 25 December. |
| Little time before the 30 December freeze | High | Some MVP features are unfinished | Build in the SPEC's order: login, feed, posting and registration come first |
| Student data is stored by a cloud provider | Low in the prototype | Breaks the WP4 promise not to share data | The prototype uses made-up people only. A real launch needs faculty approval. |
| No internet, or the service is down, on presentation day | Low | The demo fails | Backup video and the offline single-page prototype |
| Few test users over the holidays | Medium | Weak evaluation results | Book participants early; allow remote sessions |

## 18. Release Plan

| Date | Milestone |
|---|---|
| 24 December 2026 | Database and hosting ready; login works |
| 30 December 2026 | MVP features complete; no new features after this |
| 31 December 2026 to 2 January 2027 | Usability tests and fixes |
| 5 January 2027 | Final report submitted |
| 5 to 14 January 2027 | Presentation |

## 19. Sources

- Weekly Progress 4: Baseline Project Plan (scope, alternatives, costs, feasibility)
- Weekly Progress 5: Requirements gathering plan
- Weekly Progress 6: Functional decomposition diagrams and questionnaire finding
- Weekly Progress 7: Context diagram and DFD Level 0
- Weekly Progress 8: ERD, use case diagram and activity diagrams
- Usability-Test-Plan.md: Tasks T1 to T6 and the SUS questionnaire
