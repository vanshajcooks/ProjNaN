# vanshaj's engineering journal

- roll no: `1024160114`
- name: vanshaj sharma
- group: `3p14` (be 3rd year, cse)
- role: backend lead
- github: [`vanshajcooks`](https://github.com/vanshajcooks)
- project: projnan (ucs 503)

---

## what i worked on

- designed and maintained the 20-table sqlite (`node:sqlite`, wal mode) schema and migration/seed scripts
- built express controllers & services for auth, classes, teams, projects, tasks, github, chat, arena, feedback, and notifications
- added github sync + hmac-sha256 webhooks + aes-256-gcm pat encryption + retroactive author backfill
- wrote heuristic task evidence scoring (`0.50` - `1.00`) and teacher-only verification guards
- locked down anti-self-xp exploits, idor checks, xss sanitization, rate limiting, and 75 automated tests

---

## milestone docs

- [project proposal contributions](./project-proposal-contributions.md)
- [srs contributions](./srs-contributions.md)
- [project report contributions](./project-report-contributions.md)

---

## weekly logs

- [week 1: database & toolchain](./w1-database-and-toolchain.md)
- [week 2: schema & proposal architecture](./w2-schema-and-proposal-architecture.md)
- [week 3: auth, jwt & sessions](./w3-auth-jwt-and-session.md)
- [week 4: kanban state machine & srs](./w4-kanban-state-machine-and-srs.md)
- [week 5: github telemetry & idempotency](./w5-github-telemetry-and-idempotency.md)
- [week 6: heuristic verification engine](./w6-heuristic-verification-engine.md)
- [week 7: security, rbac & test suite](./w7-security-rbac-and-test-suite.md)
- [week 8: final polish, anti-xp guards & deployment prep](./w8-final-polish-and-hardening.md)
