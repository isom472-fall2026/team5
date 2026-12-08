# Phase 6 delivery note
The Phase Lead for phase 6 writes this note, during phase 6 — not afterwards, and not by whoever is free at the end.


## What was delivered

- A new student sees only the registration pages until OSTA accepts them; after acceptance every student page opens.
- The training site sees the students accepted to its site, approves or rejects the hours they log (7:30 AM – 3:00 PM only), uploads their completion certificate and acceptance documents, and updates its own requirements.
- The student rates the training site and supervisor, gives feedback on the programme, writes optional learning objectives, sees their grade, downloads their certificate and decides whether the training site can see their phone and email.
- OSTA sees a coordinator dashboard with accepted, rejected and unplaced students and the hours waiting for approval, and sees each student's learning objectives, certificates and programme feedback, and which training sites have the most open issues.
- Each account sees only its own pages in the menu.
- Students are asked once whether to turn on notifications.
- The site uses Kuwait University's colours and a calmer sign-in page with the OSTA logo.
## Who did what

<!-- One line per team member: name, then the stories they built. Everybody appears. -->

| Name | Stories |
|---|---|
| Nouf  | #26, #34, #41, #241 |
| Esraa  | #25, #238, #239 |
| Manar  | #35, #40, #44, #49, #240 |
| Heba | #48, #54, #237 |
## Links to the stories
- #25 — Evaluate the training site and supervisor
- #26 — Request internship certificate
- #34 — Daily attendance approved by the training site
- #35 — Optionally define learning objectives
- #40 — Manage personal data privacy
- #41 — Prompt for notification permissions
- #44 — Internship grade and evaluation
- #48 — Manage internship company requirements
- #49 — Attach acceptance documents to channels
- #54 — Provide feedback on internship experience
- #237 — Unlock student pages based on the application status
- #238 — Training site sees the accepted student's details
- #239 — Coordinator dashboard
- #240 — Show each role only the buttons and pages it can use
- #241 — Use Kuwait University brand colours across the site

- 
## Bugs found and fixed this phase
- #261 Training site sees no interns on the certificate page — fixed (PR #251)
- #262 Grade page shows a raw database error — fixed (PR #223)
- #263 Students see Open Issues by Site in the menu — fixed (PR #254)

  
## The tag cut for this phase

`phase-6`

## Anything not finished, and where it went

-- Microsoft Teams notifications (client request): **dropped for now** — no Teams API is available to the team. Notifications stay inside the platform. Recorded in ../scope-changes.md.
- #32 Sick leave: **dropped** — the client said it is not needed.
- Kuwait University sign-in and student data: **moved to the next stage** (pilot). Today a student signs in with a university email, but the platform is not connected to Kuwait University's systems: it does not verify the account with the university, and student details (student ID, major, completed units) are entered in our own database instead of coming from the university's records. Connecting them needs KU IT, see ../pitch/ask.md.
