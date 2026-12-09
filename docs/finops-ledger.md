# FinOps ledger

What the AI work cost you, and what you changed because of it.

This ledger lives in the repository and is committed. It is never kept in a spreadsheet, a
chat thread, or anywhere else. It is checked as **present and current** — it is not scored
on how accurate the numbers are. An honest rough figure beats a precise invented one.

The FinOps Lead keeps it. Every member supplies their own rows.


## The plan — written in Phase 2
| Kind of work | What we use | Why |
|---|---|---|
| Managing backlog and user story requirements | Claude, ChatGPT, and Gemini |To refine user stories, verify acceptance criteria, and track model usage per task| 
| Coding and repository maintenance | VS Code agents and Antigravity | To accelerate development, manage merge conflicts, and automate documentation | 

### Phase 2 Plan Review (Phase 5)

The Phase 2 plan was to use Claude, ChatGPT, and Gemini for user stories and acceptance criteria, and VS Code agents and Antigravity for coding and documentation.

The plan was partially followed. The team used AI assistants across Phases 2–4, but usage tracking was inconsistent. Some token counts were estimated, while others were not recorded. The team also identified a need for better testing and more accurate database schema information before submitting pull requests.

Changes for Phase 5: Record AI usage after each story, use the actual database schema when developing features, and test completed work before requesting review.
## Phase 2

| Story | Assistant used | What it used (tokens, requests, or your own estimate) | What we gave it (files, story, schema) | What we would do differently |
|---|---|---|---|---|
|  Optionally Define Learning Objectives #35| Claude |~500 tokens  |User story and acceptance criteria  | Provide more specific examples of learning objectives |
|  Log Daily Internship Hours #34|ChatGPT |~800 tokens |User story and acceptance criteria |Add validation rules for check-in and check-out times |
| Select Preferred Internship Sites #33 | Gemini | ~600 tokens | User story and acceptance criteria | Provide more details on internship site availability and selection criteria up-front |

We work using the agents feature in vs code + antigravity and record token usage each session and story



## Phase 3

| Story | Assistant used | What it used (tokens, requests, or your own estimate) | What we gave it (files, story, schema) | What we would do differently |
|---|---|---|---|---|
| View Approved Training Opportunities #13 | Claude | ~3,000 tokens | User story, acceptance criteria and the employmentplace table | Give it the full list of required columns at the start |
| View Placement Details #15 | Claude | ~2,500 tokens | User story and acceptance criteria | Ask for the empty and error messages in the first prompt |
| View Available Internship Cycles #18 | Claude | ~2,500 tokens | User story and the internshipcycle table | Check the file name has no spaces before committing |
| View Company Requirements #20 | Claude | ~2,500 tokens | User story, acceptance criteria and the company requirement columns | Match the column names to db/schema.sql before generating code |
| View Evaluation Criteria #21 | Claude | ~4,000 tokens | User story, acceptance criteria and the evaluation table columns | Give it the exact column names from db/schema.sql from the start |
| View Student Profile Information #23 | Claude | ~2,500 tokens | User story and the student table | Test the page with a signed-in student before opening the pull request |
| View Contact Information for Support #31 | Claude | ~2,000 tokens | User story and the OSTA contact details | Link the page from the home page in the same pull request |
| Access Main Navigation Menu #46 | Claude | ~2,500 tokens | User story and the list of page file names | Check every link path before merging |
| View Reported Issues and Their Status #140 | Claude | ~3,500 tokens | User story, acceptance criteria and the internshipissuereport table | Ask it to handle the empty and error states first |
| View Internship Progress Summary #141 | Claude | ~3,500 tokens | User story, acceptance criteria and the hours and cycle tables | Test with a signed-in student before opening the pull request |
| No story — Phase 3 delivery note and scope changes | Claude | ~3,000 tokens | Issue list, instructor feedback and the Phase 2 delivery note | Keep the issue list up to date during the sprint |
| Log Daily Internship Hours #34 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| Optionally Define Learning Objectives #35 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| Receive Internship-Related University Notifications #36 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| Select Suitable Internship Site #37 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| Contact Supervisor or Coordinator #38 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| Create Company-Specific Internship Channels #39 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| Manage Personal Data Privacy #40 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| Prompt for Notification Permissions #41 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| View Internship Site Reviews #43 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| View Internship Grade and Evaluation #44 | Gemini and ChatGPT | Not recorded | User story and acceptance criteria | Record the token estimate after each session |
| Submit Weekly Progress Report #12 | Antigravity and ChatGPT | Not recorded | User story, acceptance criteria and db/schema.sql | Record the token estimate after each session |
| Report Internship Issues #19 | Antigravity and ChatGPT | Not recorded | User story, acceptance criteria and db/schema.sql | Record the token estimate after each session |
| Provide Student Information for Sign In #30 | Antigravity and ChatGPT | Not recorded | User story, acceptance criteria and db/schema.sql | Record the token estimate after each session |


We work using the agents feature in VS Code + Antigravity and record token usage each session and story.
## Phase 4

| Story | Assistant used | What it used (tokens, requests, or your own estimate) | What we gave it (files, story, schema) | What we would do differently |
|---|---|---|---|---|
| View Placement Details #15 | Claude | ~2,000 tokens | The page code and the new design colors | Rename files to match the links before committing |
| View Company Requirements #20 | Claude | ~6,000 tokens | The page code, db/schema.sql and the instructor's feedback | Reject wrong file types from the first version |
| View Evaluation Criteria #21 | Claude | ~3,000 tokens | The page code and the shared menu | Keep one style block per page instead of merging two |
| View Internship Attendance Logs #22 | VS Code Copilot agent | ~4,000 tokens | Issue #22, acceptance criteria, db/schema.sql and the attendance page | Test the seed and schema against PostgreSQL, not just with structural checks |
| Evaluate Training Site #25 | VS Code Copilot agent | ~4,000 tokens | Issue #25, acceptance criteria, InternshipEvaluation schema and application code | Verify the evaluation flow with a signed-in student and assigned cycle |
| View Contact Information for Support #31 | Claude | ~2,000 tokens | The page code and the shared menu | Use the same menu on every page from the start |
| Log Daily Internship Hours #34 | Claude | ~3,500 tokens | Issue #34, acceptance criteria and the old internship log page | Build pages in HTML and JavaScript from the start, since GitHub Pages cannot run Python or Java |
| View Internship Grade and Evaluation #44 | Claude | ~3,000 tokens | Issue #44, acceptance criteria and db/schema.sql | Check the field names against db/schema.sql before testing |
| Access Main Navigation Menu #46 | Antigravity (Gemini) | Weekly free quota fully used | Issue #46, pages/evaluation-criteria.html as the template, all pages and index.html | Give the agent one clear task per session and stop it from reading git history, which wasted requests |
| View Reported Issues and Their Status #140 | Claude | ~2,500 tokens | The page code and the shared menu | Show friendly messages instead of raw database errors from the start |
| View Internship Progress Summary #141 | Claude | ~2,000 tokens | The page code and the shared menu | Add the shared menu in the same pull request as the page |
| Select Preferred Internship Sites #33 | GPT-Luna | 1 prompt; weekly limit 100% → 97%; token count unavailable | AGENTS.md, issue #33, db/schema.sql and the selection page | None |


## Phase 5

| Story | Assistant used | What it used (tokens, requests, or your own estimate) | What we gave it (files, story, schema) | What we would do differently |
|---|---|---|---|---|
| Review Student Internship Status #47 | GPT-Luna | 1 prompt; weekly limit 96% → 94%; token count unavailable | Issue #47, AGENTS.md, db/schema.sql and related page patterns | Apply the migration and test the RPCs with professor and student accounts before the PR |
| Select Preferred Internship Sites #33 | GPT-Luna | 1 prompt; weekly limit 100% → 97%; token count unavailable | AGENTS.md, issue #33, db/schema.sql and the selection page | None |


## Phase 6

| Story | Assistant used | What it used (tokens, requests, or your own estimate) | What we gave it (files, story, schema) | What we would do differently |
|---|---|---|---|---|
| Training Site Sees the Accepted Student's Details #238 | OpenCode (GPT6-Luna) | 1 prompt; weekly limit 98% → 95%; token count unavailable | Issue #238, AGENTS.md, db/schema.sql, db/test_data.sql, docs/schema.md, js/sidebar.js and pages/review-student-status.html | Apply the Supabase migration before the live test, then test the page on both desktop and phone widths |
| Evaluate Training Site #25 | GPT6-Luna | 1 prompt; weekly limit 98% → 97%; token count unavailable | Issue #25 and reopening comment; AGENTS.md, db/schema.sql, pages/internship_reviews.html | Test the flow with a signed-in student against live Supabase; this session used mocked data for browser checks |
| Coordinator Dashboard #239 | GPT6-Luna | 1 prompt; weekly limit 97% → 95%; token count unavailable | Issue #239, AGENTS.md, db/schema.sql, db/seed.SQL, db/test_data.sql, db/testing_accounts.sql, docs/schema.md, js/sidebar.js, pages/open-issues-by-site.html and pages/accepted-students.html | Add an unplaced, rejected sample student so the rejected card is exercised in the demo, and check the layout at phone width |
| Manage Internship Company Requirements #48 (2026-12-06, PR #245) | Claude Opus 5.5 | 2 prompts; 1 fix prompt; usage gauge and token count not recorded | Issue #48, db/schema.sql (EmploymentPlace), js/sidebar.js | Verify file names before committing |
| Page Lock #237 (2026-12-06, PR #246) | Claude Opus 5.5 | 2 prompts; 1 fix prompt; usage gauge and token count not recorded | Issue #237, js/sidebar.js, db/schema.sql (Student and InternshipApplication) | Check that all required files are included before committing |
| Program Feedback #54 (2026-11-28, PR #226 and #248) | Claude Opus 5.5 | 2 prompts; 0 fix prompts; usage gauge and token count not recorded | Issue #54, db/schema.sql (InternshipFeedback), js/sidebar.js | Record AI usage and test with live accounts |
| Request Internship Certificate #26 (2026-12-07, PR #251) | Claude Opus 5.5 | 2 prompts; 1 fix prompt; usage gauge and token count not recorded | Issue #26, pages/certificate.html, result of testing with the training account | Check RLS on every table a page reads before testing with each role |
| Log Daily Internship Hours #34 (2026-11-30, fix-34 PRs) | Claude Opus 5.5 | 4 prompts; 1 fix prompt; usage gauge and token count not recorded | Issue #34, pages/internship_log.html, db/schema.sql, client request (7:30–3:00) | Confirm with the client who approves hours before building the approve step |
| Prompt for Notification Permissions #41 (2026-12-07, story-41 PR) | Claude Opus 5.5 | 3 prompts; 0 fix prompts; usage gauge and token count not recorded | Issue #41, js/sidebar.js, live test showing no permission request | Test in a private window so the browser has not already been asked |
| Use Kuwait University brand colours #241 (2026-11-30 and 2026-12-08) | Claude Opus 5.5 | 4 prompts; 1 fix prompt; usage gauge and token count not recorded | Client request, brand.ku.edu.kw/colors, js/sidebar.js, index.html | Check the uploaded file name before merging (it was uploaded as "index (2).html") |
| Set Learning Objectives #35 (2026-11-06 to 2026-12-03, PR #224) | Claude and Google Gemini (exact model not given) | 3 sessions; prompts and fix prompts not recorded; usage gauge and token count not recorded | Issue #35, pages/learning_objectives.html | Show clear messages instead of raw database errors, and hide buttons a role should not use |
| TITLE #40 (2026-11-30, branch main) | GPT-6 Luna | 1 session, 2 minutes; 2 prompts; 0 fix prompts; usage gauge 90% to 89%, token count not recorded | Issue #40, acceptance-documents bucket and policies SQL, db/schema.sql, docs/schema.md, privacy.html | Work on a separate branch and open a PR instead of changing main directly |
| View Internship Grade #44 (2026-11-06 to 2026-12-07, PR #223) | Claude Opus 5.5 and Google Gemini (exact model not given for sessions 1–3) | 4 sessions; 9 prompts and 0 fix prompts in session 4, not recorded for sessions 1–3; usage gauge and token count not recorded | Issue #44, pages/internship_grade.html, student.grade_set, review comments on #44, screenshots of PR #254 and issue #44 | Make sure the PR is merged before testing the page on the live site |
| TITLE #49 (DATE, PR #182) | ChatGPT (exact model not given) | prompts and fix prompts not recorded; usage gauge and token count not recorded | Issue #49 | Review AI code before pasting it into the project |
| Show menu links by role #240 (2026-12-07, PR #254) | Claude Opus 5.5 (exact model not given for session 1) | 2 sessions; prompts counted in the #44 row (same conversation); 0 fix prompts; usage gauge and token count not recorded | Issue #240, js/sidebar.js, review comment on the menu story, screenshots of PR #254 | Update the branch from main before editing a shared file like js/sidebar.js |

