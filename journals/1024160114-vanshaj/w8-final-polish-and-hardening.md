# week 8: final polish, anti-xp guards & deployment prep

- fixed real-time chat channel sync and cleaned up duplicate/dummy seeded teams in local db
- locked down student self-xp exploits:
  - capped student-created tasks at 50 xp and milestones at 100 xp
  - blocked non-teachers (403) from marking tasks or milestones completed
  - restricted `POST /api/progress/contributions` to teachers only
- added `POST /api/teams/:id/join` + `is_member` flag so enrolled students can join teacher-created teams
- added `team_leader_id` on project responses so only teachers/team leaders can delete projects
- fixed github sync `no such column: issue_number` bug in retroactive reconciliation and added `github_username` support in signup
- added `trust proxy` and node `>=22` engines for deployment; all 75/75 backend tests passing
- put together `project-final-report/` with monochrome diagrams and compiled `main.pdf`
