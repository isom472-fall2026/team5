 the system's name :
 FIELD TRAINING

**Client:**  College of Business Administration at Kuwait Universit 'CBA'
who the client is — Office of Student Training and Alumni 'OSTA'
TODO: This system addresses the frequent loss of daily evaluation forms

> **Next due: Wednesday 23 September — your proposal.**
> Write it in `docs/proposal.md`, then publish it. Steps: [docs/how-we-work.md](docs/how-we-work.md#phase-1--the-proposal)
> Update this line at the start of every phase. It is the first thing your team sees.

- **Proposal page:** TODO: link to the published page (https://isom472-fall2026.github.io/team5/)
- **Running system:** TODO: link to the deployed system once it exists(https://isom472-fall2026.github.io/team5/)
- **Board:** TODO: link to your Project board(https://github.com/isom472-fall2026/team5)
- **Proposal page:** TODO: link to the published page (`https://<owner>.github.io/<repo>/docs/`)
- **Running system:** [https://isom472-fall2026.github.io/team5/](https://isom472-fall2026.github.io/team5/)
- **Board:** TODO: https://github.com/orgs/isom472-fall2026/projects/6

## Where do I go?

| I need to… | Go to |
|---|---|
| set up my laptop, the page and Supabase — do this first | [docs/setup.md](docs/setup.md) |
| know how we work — branches, reviews, the rules | [docs/how-we-work.md](docs/how-we-work.md) |
| write something the system must do | Issues tab → **New issue** → *User story* |
| report something broken | Issues tab → **New issue** → *Bug* |
| see what is being worked on now | the Project board (link above) |
| write the proposal | [docs/proposal.md](docs/proposal.md) |
| write down who the users are | [docs/personas.md](docs/personas.md) |
| see what the team agreed to | [docs/team-agreement.md](docs/team-agreement.md) |
| record what the AI cost us | [docs/finops-ledger.md](docs/finops-ledger.md) |
| write the note for this phase | [docs/delivery-notes/](docs/delivery-notes/) |
| get unstuck | [docs/how-we-work.md](docs/how-we-work.md#when-you-are-stuck) |

## Testing accounts

For a new Supabase project, run `db/schema.sql`, then `db/seed.SQL`, then
[`db/testing_accounts.sql`](db/testing_accounts.sql), then
[`db/test-accounts-one-osta-and-new-student.sql`](db/test-accounts-one-osta-and-new-student.sql)
in the SQL Editor. The schema script drops and recreates tables, so do not run it against a
database with data you need to keep.
For an existing database, apply [`db/add-student-training-fields.sql`](db/add-student-training-fields.sql),
[`db/issue-216-open-issues-per-site.sql`](db/issue-216-open-issues-per-site.sql), ensure the
sample seed data is present, then run the test-account script and
[`db/test-accounts-one-osta-and-new-student.sql`](db/test-accounts-one-osta-and-new-student.sql).
The new script keeps a single OSTA/coordinator account, removes the older
`asma.coordinator@example.test` sign-in, and adds the unplaced student Noura Sample. It is
safe to run again; rerunning resets Noura to the unplaced state but leaves the other student
rows alone.

To repair test logins created by an earlier version of the script, rerun
[`db/testing_accounts.sql`](db/testing_accounts.sql) only; it resets the sample passwords and
fills required Supabase Auth token fields. Do not rerun `db/seed.SQL` on an already seeded
database.

The test-account scripts create or update password sign-ins, link the student and training-site
accounts to their sample records, and link sample students to professor- and
coordinator-managed internship cycles. All credentials and records are test-only; never
use them for real personal or production data.

| Persona | Email | Password |
|---|---|---|
| Student — Amina Sample | `amina.sample.test@example.test` | `Student-7mK4!nR2pX9q` |
| New student — Noura Sample (no placement) | `noura.sample.test@example.test` | `Student-6Q!mT9vR4xK2` |
| OSTA / Coordinator — Dr. Asma Sample | `asma.coordinator.test@example.test` | `Coordinator-5H!tQ8mP2zR4` |
| Supervising professor — Dr. Lina Sample | `lina.sample.test@example.test` | `Professor-4D!vN8cT3hR6` |
| Internship site — Sample Technology Group | `training.test@example.test` | `InternSite-9K!bL5wV2xQ7` |

The OSTA/coordinator test account is one shared sign-in represented by a
`SupervisingProfessor` profile. It manages the internship cycle assigned to it. The current
schema does not define a separate coordinator role or unrestricted coordinator permissions.

Noura Sample starts with no placement, no site preference, and no applications. Sign in as
Noura, use **Update Profile** to fill in her details, and use **Internship Selection** to
choose a site. Then sign in as OSTA, open **Review Student Status**, and assign the site. That
placement unlocks the remaining student pages through the #237 page lock.

`AGENTS.md` holds the same rules, written for your AI assistant. You do not need to read
it. Do not delete it.

## The team

| Role | Name | What they hand in |
|---|---|---|
| Client Lead | nouf | the backlog of user stories |
| Design Lead | nouf | the prototype and the screen list |
| Data Lead | Esraa Taheri | the schema and seed data in Supabase |
| Build Lead | Esraa Taheri | the running system and release notes |
| FinOps Lead | heba | the ledger |
| Quality Lead | manar | bug issues, each closed as fixed, will-not-fix or not-a-bug |

At six members, every role is held by one person. At five, one person holds a combined
Quality and FinOps Lead. **At four there is no FinOps or Quality Lead at all:** whoever is
Phase Lead that phase also keeps that phase's ledger entry and files its bug issues, so both
duties rotate with the lead.
The **Phase Lead** rotates — one per phase. That phase's Lead writes the delivery note and
cuts the tag.

| Phase | Phase Lead | Due |
|---|---|---|
| 1 — team, environment, proposal | esraa | Wed 23 Sep |
| 2 — design sprint | nouf| Wed 7 Oct |
| 3 — sprint 1 | manar | Wed 21 Oct |
| 4 — sprint 2 |  nouf| Wed 4 Nov |
| 5 — sprint 3 | Heba | Wed 18 Nov |
| 6 — final sprint | esraa | Wed 9 Dec |

## What is in this repository

| Path | What it holds |
|---|---|
| `README.md` | This page — the front page of your team, kept current. |
| `AGENTS.md` | The same working rules, written for your AI assistant. |
| `.gitignore` | What must never reach this public repository. |
| `.github/` | The templates for pull requests and issues. |
| `docs/setup.md` | Your laptop, your GitHub identity, your public page, Supabase. |
| `docs/how-we-work.md` | How the team works. Read this once, in week 2. |
| `docs/team-agreement.md` | What each member committed to. Signed in Phase 1. |
| `docs/personas.md` | The two to four people who will use the system. |
| `docs/proposal.md` | The judged proposal, in eight sections. |
| `docs/index.html` | The published proposal page, served by GitHub Pages. |
| `docs/backlog.md` | A copy of the open stories, saved at the end of each sprint. |
| `docs/prompts.md` | Prompts you can copy into your AI assistant. |
| `docs/finops-ledger.md` | One section per sprint: the model you chose and what it cost. |
| `docs/delivery-notes/` | One note per phase, `phase-1.md` … `phase-6.md`. |
| `prototype/` | The Design Lead's HTML prototype and the screen list. |

The repository root is deliberately left free of an `index.html` — that address belongs to
your running system later in the course.

## Working rules

The short version. The full version is [docs/how-we-work.md](docs/how-we-work.md).

- One branch per story, named after its story number: `14-duplicate-orders`.
- Nobody merges their own work. A teammate reads it and says what they checked.
- The Client Lead accepts.
- Every pull request declares AI use.
- Every student commits under their own account.

The story number is the issue number. Issue #14 is story 14. GitHub gives it when the
issue is opened. Commit messages carry a type, a scope, what changed, and that number:

```
feat(orders): add duplicate-order check  [#14]
```

Phase tags are `phase-1` … `phase-6`. **The tag is what gets graded.** The Phase Lead
creates it — steps in [docs/how-we-work.md](docs/how-we-work.md#how-to-create-the-tag).
