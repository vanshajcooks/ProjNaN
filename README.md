# ProjNaN

**Educational collaborative project management and verified contribution tracking for university software engineering courses.**

<p align="center">
  <img src="https://img.shields.io/badge/React-19.2-61DAFB?style=flat-square&logo=react&logoColor=black" alt="React 19" />
  <img src="https://img.shields.io/badge/Vite-8.2-646CFF?style=flat-square&logo=vite&logoColor=white" alt="Vite 8" />
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.50" />
  <img src="https://img.shields.io/badge/Node.js-22+-339933?style=flat-square&logo=nodedotjs&logoColor=white" alt="Node 22+" />
  <img src="https://img.shields.io/badge/SQLite-WAL-003B57?style=flat-square&logo=sqlite&logoColor=white" alt="SQLite WAL" />
  <img src="https://img.shields.io/badge/Tests-75%2F75_Passing-22c55e?style=flat-square" alt="75/75 Tests Passing" />
  <img src="https://img.shields.io/badge/Course-UCS_503_(3P14)-8b5cf6?style=flat-square" alt="UCS 503 3P14" />
  <img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="License MIT" />
</p>

---

## Overview

ProjNaN is built for undergraduate software engineering courses (**UCS 503**, Group `3P14` at TIET Patiala) where student teams build software over a semester and instructors need clear visibility into who actually contributed what.

Instead of relying on self-reported progress or final slide decks, ProjNaN ties course administration directly to GitHub activity and teacher-verified tasks:

- **Classes & Teams:** Teachers create classes with 6-character join codes and teams. Enrolled students join classes, join teams (`POST /api/teams/:id/join`), and collaborate inside scoped project workspaces.
- **Task Verification & Anti-Self-XP Guards:** Tasks move through `Planned` → `In Progress` → `Verification Pending` → `Completed`. Students submit evidence (PRs, commit SHAs, descriptions), an internal heuristic computes a confidence score (`0.50`–`1.00`), and **only teachers** can approve completions or mark milestones complete to award XP. Student-created tasks/milestones are capped at `50 XP` and `100 XP` respectively.
- **GitHub Sync & Webhooks:** Projects link to GitHub repositories (with optional AES-256-GCM encrypted PATs for private repos). Manual sync and HMAC-SHA256 push webhooks ingest commits (`+15 XP`), PRs (`+25 XP`), and issues (`+10 XP`). Commits are matched via `github_username`, `username`, or `name` (with retroactive attribution if a student links their GitHub handle later) and deduplicated by `external_id`.
- **Real-Time Chat & Notifications:** Project-scoped channels (`#general`, `#development`, `#tasks`, `#announcements`, plus custom channels) stream live over SSE and WebSockets (`/ws/chat`).
- **Gamification & Analytics:** Verified XP drives rank tiers (`Novice` → `Explorer` → `Contributor` → `Expert` → `Master`), Weekly Arena challenges, achievements, and per-member contribution breakdowns.

---

## Repository Structure

```
ProjNaN/
├── code/
│   ├── src/
│   │   ├── app/                   # Flutter mobile & web client (Riverpod + GoRouter, 136 tests)
│   │   ├── backend/               # Express API, node:sqlite (WAL), WebSockets, 75 tests
│   │   └── frontend/              # React 19 + Vite SPA
├── project-proposal/              # Initial proposal & problem statement
├── SRS/                           # Software Requirements Specification (LaTeX + PDF)
├── project-report-prototype-stage/# Mid-semester prototype report (LaTeX + diagrams)
├── project-final-report/          # Final evaluation report (LaTeX + PDF + diagrams)
├── docs/                          # Project documentation & selection criteria
└── journals/                      # Weekly engineering logs (Vanshaj & Aryan)
```

---

## Frontend Routes

| Route | Component | Access | Purpose |
| :--- | :--- | :---: | :--- |
| `/` | `Landing.jsx` | Public | Landing page and feature overview |
| `/login` | `Login.jsx` | Public | Email/password login + forgot/reset password |
| `/register` | `Register.jsx` | Public | Signup with role selection, optional GitHub handle, and class code |
| `/verify-email` | `VerifyEmail.jsx` | Public | Email verification token confirmation |
| `/dashboard` | `Dashboard.jsx` | Protected | Role-aware dashboard (class/team management for teachers; class/team join & stats for students) |
| `/projects` | `Explore.jsx` | Protected | Search and filter accessible projects |
| `/projects/:id` | `Project.jsx` | Protected | Tasks, milestones, GitHub sync feed, team roster, analytics, and teacher reviews |
| `/tasks` | `Tasks.jsx` | Protected | 4-column task board with evidence submission and teacher verification |
| `/arena` | `Arena.jsx` | Protected | Weekly coding challenges, leaderboard, and badges |
| `/profile` | `Profile.jsx` | Protected | Developer stats, bio, GitHub username settings, and enrolled classes |
| `/chat` | `Chat.jsx` | Protected | Real-time project chat channels |

---

## Local Setup & Installation

### Prerequisites
- **Node.js `>= 22.0.0`** (required for built-in `node:sqlite`)
- **npm**
- **Flutter SDK `>= 3.47.0` / Dart `>= 3.13.7`** + **Android SDK (`adb`)** *(optional, for running the mobile app in `code/src/app`)*

### 1. Clone the repository
```bash
git clone https://github.com/vanshajcooks/ProjNaN.git
cd ProjNaN
```

### 2. Start the Backend (`http://localhost:5000`)
```bash
cd code/src/backend
cp -n .env.example .env
npm install
npm run db:seed       # Optional: creates sample classes, projects, and demo users
npm run dev           # Runs migrations automatically and starts on port 5000
```

> **Tip:** Set `GITHUB_DEFAULT_TOKEN` in `code/src/backend/.env` if you want to avoid GitHub's 60 req/hr unauthenticated API rate limit when syncing public repos.

### 3. Start the Frontend (`http://localhost:5173`)
Open a second terminal:
```bash
cd code/src/frontend
npm install
npm run dev
```
`vite.config.js` proxies `/api` requests to `http://localhost:5000` in development.

### 4. Start the Mobile / Flutter App (`code/src/app`)
With the backend running on port `5000`, open a terminal in `code/src/app`:
```bash
cd code/src/app
flutter pub get
```
- **Physical Android Phone (USB with USB Debugging enabled):**
  ```bash
  adb reverse tcp:5000 tcp:5000
  flutter run
  ```
- **Android Emulator:**
  ```bash
  flutter run --dart-define=API_URL=http://10.0.2.2:5000/api
  ```
- **Web Browser (`http://localhost:8080`):**
  ```bash
  flutter run -d web-server --web-port 8080
  ```
See [`code/src/app/README.md`](./code/src/app/README.md) for full mobile architecture and build details.

### Demo Accounts (after `npm run db:seed`)
- **Teacher:** `teacher@example.com` / `Password123!`
- **Student:** `aryan@example.com` / `Password123!`

---

## Running Tests & Builds

### Backend Tests (75 tests across 5 suites)
Tests run against an isolated temporary SQLite file (`projnan.test.sqlite`) and clean up automatically—your local `data/projnan.sqlite` is never touched.
```bash
cd code/src/backend
npm test
```

Suites included:
- `tests/auth.test.js` (20 tests) — registration, login, JWT revocation, password reset, profile updates
- `tests/chatRealtime.test.js` (8 tests) — channels, message CRUD, SSE & WebSocket streaming
- `tests/coreWorkflow.test.js` (31 tests) — classes, team join, tasks, heuristics, GitHub sync/backfill, webhooks, anti-self-XP guards
- `tests/gamification.test.js` (8 tests) — arena challenges, evidence checks, ranks, achievements
- `tests/security.test.js` (8 tests) — RBAC (403), IDOR checks, XSS sanitization, rate limiting (429)

### Frontend Lint & Production Build
```bash
cd code/src/frontend
npm run lint
npm run build
```

### Mobile App Analyze, Tests & APK Build (136 tests)
```bash
cd code/src/app
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

---

## Production Deployment Notes

- **Frontend (`code/src/frontend`):** Ready for static hosting (e.g. Vercel). Includes `vercel.json` for React Router SPA rewrites and reads `VITE_API_URL` (pointing to `https://<your-backend-host>/api`).
- **Mobile App (`code/src/app`):** Build a standalone Android APK pointing to your deployed backend via `flutter build apk --release --dart-define=API_URL=https://<your-backend-host>/api`.
- **Backend (`code/src/backend`):** Requires a persistent Node 22+ host (e.g. Render, Railway, Fly.io, or a VPS) with a persistent disk for SQLite (`DATABASE_PATH`) and support for long-lived SSE/WebSocket connections. Set `NODE_ENV=production`, `JWT_SECRET`, `ENCRYPTION_KEY`, `CORS_ORIGINS`, and `APP_URL` in production.

---

## Academic Documentation

| Deliverable | Location | Contents |
| :--- | :--- | :--- |
| **Final Report** | [`project-final-report/`](./project-final-report/) | Final evaluation report (`main.tex`, `main.pdf`, monochrome diagrams, 75/75 test results) |
| **Prototype Report** | [`project-report-prototype-stage/`](./project-report-prototype-stage/) | Mid-semester prototype report (`main.tex`, PlantUML/UML diagrams, 52/52 test results) |
| **SRS Specification** | [`SRS/`](./SRS/) | Software Requirements Specification (`srs.tex`, `srs_main.pdf`) |
| **Project Proposal** | [`project-proposal/`](./project-proposal/) | Initial problem statement, wireframes, and feasibility study |
| **Documentation** | [`docs/`](./docs/) | Setup notes and project selection criteria |
| **Engineering Journals** | [`journals/`](./journals/) | Weekly development logs from both team members |

---

## Team

- **Vanshaj Sharma** (`1024160114`) — Backend architecture, SQLite schema & migrations, GitHub sync/webhooks, heuristic verification, RBAC/security, test suites
- **Aryan Thakkar** (`1024160100`) — React 19 UI, dashboards, Kanban/task flows, real-time chat UI, gamification arena, Vite bundling
- **Faculty Guide:** Dr. Anushka, Computer Science and Engineering Department, TIET Patiala
