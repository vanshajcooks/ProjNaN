# week 8: final ui fixes & role separation

- fixed chat sidebar scrolling and backend channel sync on fresh signup
- separated teacher and student ui actions (hid student challenge-accept/xp-inflation controls from teachers and vice versa)
- hid milestone xp bonus input from students and removed student-side "mark completed" button on pending tasks (replaced with awaiting teacher review label)
- added teacher "complete" and "delete" buttons on milestones in `Project.jsx`
- hid project delete button from non-leader students
- added "class teams" section on student dashboard with a `join team` button
- added github username input to both `Profile.jsx` and `Register.jsx`
- added `vercel.json` spa rewrites and normalized `API_BASE` using `VITE_API_URL`; eslint + vite build pass cleanly
