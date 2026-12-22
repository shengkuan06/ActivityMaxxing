# Usability Test Survey Form Blueprint & Demo Runbook

*(Prepared by Isaac Toh Zhen Yong, Network Engineer — Coordinate with Rohinesh for Usability Testing on 31 Dec – 2 Jan)*

---

## Part 1: Usability Test Survey Form (Copy into Google Forms / Microsoft Forms)

**Form Title:** ActivityMaxxing — Usability Evaluation Survey (WIA2006)
**Target Participants:** 6 to 8 participants
**Success Target:** All core tasks completed without help; **Average SUS score ≥ 68** (PRD §3, NFR-01).

### Section 1: Consent & Participant Info
1. **Consent Notice (Required checkbox):**
   > *"This evaluation is for our WIA2006 course project (ActivityMaxxing). Only your task feedback and usability ratings are collected; no real student credentials are stored. Do you agree to participate?"*
   - [ ] I agree to participate
2. **Participant ID / Alias** *(Short answer, e.g., P01 – P08)*
3. **Year of Study / Role** *(Multiple choice: Year 1, Year 2, Year 3, Year 4, Postgraduate, Other)*

### Section 2: Task Feedback (Tasks T1–T6)
*(Participants log in using the provided demo accounts: `student1@example.com`, `organizer@example.com`, `admin@example.com`.)*

For each task below, add a **Linear Scale (1 = Very Difficult to 5 = Very Easy)** plus an optional **Short Answer ("Any issues or comments?")**:

- **T1 (Student):** Find the two upcoming Hackathon events (*CTF Night* and *FCSIT Hackathon*).
- **T2 (Student):** Search for `"AI"` and register for *Intro to Machine Learning*.
- **T3 (Student):** Follow **Cybersecurity Club** and bookmark *CTF Night*.
- **T4 (Organizer):** Log in as organizer and submit a new event post.
- **T5 (Organizer):** Open today's event (*Career Talk: Software Engineering*) and check in one attendee (`student2`).
- **T6 (Admin):** Log in as admin and approve the pending post (*AI Paper Reading Circle*).

### Section 3: System Usability Scale (SUS)
Use a **5-point Likert Grid** (`1 = Strongly Disagree`, `2 = Disagree`, `3 = Neutral`, `4 = Agree`, `5 = Strongly Agree`) for all 10 standard items:

1. I think that I would like to use this system frequently.
2. I found the system unnecessarily complex.
3. I thought the system was easy to use.
4. I think that I would need the support of a technical person to be able to use this system.
5. I found the various functions in this system were well integrated.
6. I thought there was too much inconsistency in this system.
7. I would imagine that most people would learn to use this system very quickly.
8. I found the system very cumbersome to use.
9. I felt very confident using the system.
10. I needed to learn a lot of things before I could get going with this system.

### Section 4: Open Feedback
- **What did you like most about ActivityMaxxing?** *(Paragraph)*
- **What was confusing or should be improved?** *(Paragraph)*

### SUS Scoring Formula (for Rohinesh's Analysis)
For each participant:
- **Odd items (1, 3, 5, 7, 9):** score contribution = `rating - 1`
- **Even items (2, 4, 6, 8, 10):** score contribution = `5 - rating`
- **Participant SUS Score** = `(sum of all 10 contributions) × 2.5` (range: `0` to `100`)
- **Pass benchmark:** Mean SUS across all participants **≥ 68**.

---

## Part 2: Demo & Presentation Day Runbook (5–14 Jan)

### 1. The Day Before (Mandatory)
- [ ] Open the Supabase dashboard (`hryszzexdccfatsovyif`) to confirm the free-tier database is **active** (not paused due to inactivity).
- [ ] Open the live Vercel URL and verify it loads over HTTPS on both laptop and phone (`360px`–`768px` width).

### 2. Morning of Each Test Day / Presentation Day
- [ ] Run `supabase/seed.sql` in the Supabase SQL Editor (resets all demo data and sets *Career Talk: Software Engineering* to **today 8:00 PM MYT** so check-in T5 works).
- [ ] *(Between usability test participants)* Re-run `supabase/seed.sql` so each participant starts from a clean state.
- [ ] Test one login (`student1@example.com`) to confirm the feed loads in under 3 seconds (NFR-02).

### 3. Live Demo Flow (Recommended 3-Role Walkthrough)
1. **Student (`student1@example.com`):** Show central feed → filter **Hackathon** (T1) → search `"AI"` & register for *Intro to Machine Learning* (T2) → show seats left + confirmation alert + Calendar highlight → follow **Cybersecurity Club** & bookmark *CTF Night* (T3).
2. **Organizer (`organizer@example.com`):** Show My Posts → submit a new event post (T4, lands as *Pending approval*) → open today's *Career Talk* registration list → check in `student2` (T5, counter updates).
3. **Faculty Admin (`admin@example.com`):** Show Pending Posts → reject a test post (showing mandatory reason) or approve *AI Paper Reading Circle* (T6) → switch back to Student to show the post is now live on the feed and alerts.

### 4. Backup Plan (If Campus Wi-Fi or Cloud Is Down)
- [ ] Record a **1080p backup walkthrough video** covering the full 3-role flow above after the 30 Dec feature freeze and save it locally on the presentation laptop (not only on Google Drive).
- [ ] Keep a copy of the offline single-page prototype on the demo laptop as a secondary fallback (PRD §17, SPEC §8.3).
