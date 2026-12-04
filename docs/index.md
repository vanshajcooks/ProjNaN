![Tiet Logo](assets/tiet-logo.svg){ .tiet-logo }

**UCS503: Software Engineering (Project)**  
**TIET Patiala**

# ProjNaN

**Author(s):**

- `1024160114` Vanshaj Sharma `<vsharma2_be24@thapar.edu>`
- `1024160100` Aryan Thakkar

**Faculty Guide:** Dr. Anushka  
**Group:** `3P14` (BE Third Year, CSE)

ProjNaN is an educational collaborative project management and verified contribution tracking platform. It links university course rosters and team workspaces with GitHub telemetry, rule-based task evidence scoring, teacher-gated XP verification, real-time project chat, and team contribution analytics.

## Installation

Prerequisites: Node.js `>= 22.0.0` (for native `node:sqlite`) and `npm`, plus Flutter `>= 3.47.0` and Android SDK/`adb` for the mobile app.

```shell
# 1. Start the backend API (port 5000)
cd code/src/backend
cp -n .env.example .env
npm install
npm run db:seed
npm run dev

# 2. Start the frontend client (port 5173)
cd code/src/frontend
npm install
npm run dev

# 3. Start the Flutter mobile app (Android USB)
cd code/src/app
flutter pub get
adb reverse tcp:5000 tcp:5000
flutter run
```

## Verification

```shell
# Run backend test suite (75 tests across 5 suites)
cd code/src/backend
npm test

# Run frontend lint and production build
cd code/src/frontend
npm run lint
npm run build

# Run Flutter app static analysis and tests (136 tests)
cd code/src/app
flutter analyze --no-fatal-infos
flutter test
```

## Project Deliverables

- [Criteria for Project Selection](criteria-for-project-selection.md)
- [Software Requirements Specification](../SRS/srs_main.pdf)
- [Prototype Stage Report](../project-report-prototype-stage/main.pdf)
- [Final Project Report](../project-final-report/main.pdf)
- [Engineering Journals](../journals/index.md)
