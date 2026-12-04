# ProjNaN Mobile & Web App
### Obsidian Developer Telemetry & Collaborative Capstone Client

Built with Flutter + Riverpod + GoRouter, **ProjNaN (`projnan-app`)** mirrors the features, backend API contracts, role-based access control, and **Obsidian High-End Dark** design system of the `ProjNaN` web application.

---

## Architecture & Tech Stack

- **Framework**: Flutter 3.50.1 (Dart 3.14.0)
- **State Management**: `flutter_riverpod` (`Notifier` / `AsyncNotifier` + offline cache fallback)
- **Routing**: `go_router` (`/login`, `/register`, `/verify-email`, `/reset-password`, `/dashboard`, `/projects/:id`, `/chat`, `/projects/:id/chat`, `/classes/:id/roster`, `/arena`, `/explore`, `/notifications`)
- **Networking**: `dio` REST client + JWT interceptor + SSE real-time chat stream (`/api/chat/channels/:channelId/stream`)
- **Storage**: `flutter_secure_storage` (JWT) + `shared_preferences` (offline cache fallback)
- **Design System**: Obsidian Dark (`#090A0F` canvas, `#10121A` surface, `#161925` subtle, `#1C2030` elevated, crisp white `#FFFFFF` primary CTAs, and 4 telemetry pillars: Amber `#F59E0B`, Emerald `#10B981`, Cobalt `#3B82F6`, Pink `#F43F5E`)

---

## Key Features & Web Parity

1. **Auth, Email Verification & Profile**
   - `PROJNaN.` Obsidian auth flow with optional `github_username`, live password complexity checklist, and role-gated Class Join Code (`student`).
   - Dedicated `/verify-email` screen (`POST /api/auth/verify-email`) + `/reset-password` screen.
   - Profile tab with telemetry stats, editable bio + GitHub handle (`PUT /api/auth/profile`), and Change Password modal (`PUT /api/auth/change-password`).
2. **Telemetry Dashboard & Class/Team Management**
   - Live `/api/progress/dashboard` metrics + Recent Activity timeline + Live Sprint banner.
   - Instructor Class Creation/Deletion & Roster management; Student Class Enrollment & Team Joining/Leaving/Creation (`TeamDetailSheet`: add/remove members via user search, delete team).
3. **Project Command Center (`/projects/:id`)**
   - **Milestones & Goals**: Teacher-gated XP bonus slider and milestone verification, plus milestone deletion.
   - **Project Tasks**: Inline sprint task list, status updates, and task creation.
   - **GitHub Hub**: Link/sync/disconnect repository telemetry (commits, PRs, issues).
   - **Evaluations**: 5-star instructor & peer feedback with deletion support.
   - **Analytics**: Completion gauge, 14-day velocity bar chart, effort distribution stacked bar, and member share breakdown.
4. **Tasks & AI Evidence Verification**
   - `My Tasks` vs `All Team Tasks` (`/api/tasks?allAccessible=true`), Cadence filters (`Daily`/`Weekly`/`Monthly`), Priority & Status filters.
   - AI Evidence Match score (`confidence_score`) + explanation panel (`TaskDetailBottomSheet` & `TaskCard`), student evidence submission, and teacher approval/rejection dialog.
5. **Real-Time Project Chat (`/chat`, `/projects/:id/chat`)**
   - SSE live stream (`/api/chat/channels/:channelId/stream`) with polling fallback, `+ New Channel` modal, message deletion, and project hub switcher.
6. **Weekly Arena, Leaderboard & Notifications (`/arena`, `/notifications`)**
   - Teacher `+ New Challenge` & delete challenge, Student Accept & Claim Reward, Class-filtered Leaderboard with earned badge icons.
   - Notification center parsing `{ items, unreadCount }`, deep-link metadata navigation, and teacher `Run Checks` trigger (`POST /api/notifications/run-checks`).

---

## Prerequisites & Environment Setup

1. **Node.js `>= 22.0.0`** & **npm** (for the Express/SQLite backend in `ProjNaN/code/src/backend`).
2. **Flutter SDK `3.50.1` (`>= 3.47.0`, Dart `>= 3.13.7`)**:
   - Ensure `flutter` is on your shell `PATH`.
3. **Target Platform Tooling (pick at least one to launch the UI)**:
   - **Android Phone / Emulator**: Install Android Studio / Android SDK Platform-Tools (`adb`), SDK 36 (`platforms;android-36`, `build-tools;36.0.0`), and run `flutter doctor --android-licenses`.
   - **Web**: Run Flutter Web via `--web-server` or Chrome.
   - **Linux Native Desktop**: Install build packages on Ubuntu / Pop!_OS:
     ```bash
     sudo apt update && sudo apt install -y clang cmake ninja-build pkg-config libgtk-3-dev
     ```

---

## Step 1: Start the ProjNaN Backend Server (Port 5000)

```bash
cd ../backend
npm install
npm run db:seed   # creates SQLite DB with seed accounts (idempotent)
npm run dev       # starts API + WebSocket/SSE server at http://localhost:5000
```

Verify the backend health endpoint:
```bash
curl http://localhost:5000/api/health
```

---

## Step 2: Check & Run the App

### Install Dependencies, Analyze & Run Automated Tests
```bash
cd code/src/app   # or stay in this directory
flutter pub get
flutter analyze --no-fatal-infos
flutter test
```

### Run the App on Web Server
1. Make sure the backend is running on `http://localhost:5000`.
2. Start Flutter web-server:
   ```bash
   flutter run -d web-server --web-port 8080
   ```
3. Open **http://localhost:8080** in your browser (press `r` in the terminal for hot reload, `R` for hot restart, `q` to quit).

### Run on Physical Android Phone (USB) or Emulator
- **Physical Phone over USB** (requires `adb` + USB debugging enabled):
  ```bash
  adb reverse tcp:5000 tcp:5000
  flutter run
  ```
- **Android Emulator**:
  ```bash
  flutter run --dart-define=API_URL=http://10.0.2.2:5000/api
  ```
- **Android APK Release Build**:
  ```bash
  flutter build apk --release
  ```

---

## Seeded Test Accounts (`npm run db:seed`)

All seeded accounts share the password `Password123!`:

| Role | Email | Notes |
| :--- | :--- | :--- |
| **Teacher / Instructor** | `teacher@example.com` | Create classes, verify tasks/milestones, create arena challenges, run checks |
| **Student** | `aryan@example.com` | Student capstone flow, GitHub handle linked, submit task evidence, chat |
| **Student** | `rahul@example.com` | Peer team collaborator |
| **Student** | `priya@example.com` | Peer team collaborator |
