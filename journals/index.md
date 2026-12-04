# team engineering journals - projnan

- course: ucs 503 - software engineering (group 3p14)
- guide: dr. anushka
- dept: cse, tiet patiala
- status: final evaluation complete (75/75 backend tests passing, clean vite build)

---

## team & work split

- **vanshaj sharma (`1024160114`)** — backend lead
  - sqlite wal schema (20 tables), migrations & seeding
  - express api, jwt auth + token revocation, rbac & idor guards
  - github sync, aes-encrypted pats, push webhooks & retroactive author backfill
  - anti-self-xp rules, heuristic verification engine, 75-test suite
  - [vanshaj's journal](./1024160114-vanshaj/index.md)

- **aryan thakkar (`1024160100`)** — frontend lead
  - react 19 + vite spa, routing & auth context
  - student & teacher dashboards, class/team join flows
  - task board, evidence modal, github sync feed & profile/signup forms
  - real-time chat ui (sse), weekly arena & analytics charts
  - [aryan's journal](./1024160100-aryan/index.md)

---

## timeline (weeks 1 - 8)

- **week 1:** repo setup, sqlite wal + migrations, react + vite app shell
- **week 2:** database schema, seeding, wireframes & landing page
- **week 3:** jwt auth, password hashing, auth context & protected routes
- **week 4:** task state machine (`planned -> in progress -> verification pending -> completed`) + srs
- **week 5:** github rest sync, `external_id` idempotency & commit feed ui
- **week 6:** heuristic evidence confidence scoring, teacher review queue & arena xp
- **week 7:** rbac hardening, rate limiting, prototype report (52/52 tests)
- **week 8 (final):**
  - real-time sse/websocket chat + scroll & sync fixes
  - separated teacher vs student views and locked down all self-xp exploits
  - added student `join team` flow, optional github username at signup/profile & retroactive commit xp backfill
  - deployment prep (`vercel.json`, `VITE_API_URL`, `trust proxy`), 75/75 tests, and final report (`project-final-report/`)
