# impyar-landing — IMPYar sales / landing site (WordPress theme `impyar`)

## Rules (always)
- Follow the hot co skill and impyar-backend's `HOT-CO.md` (the IMPYar profile). Answer in Persian, briefly. Before every change or release, ask a multiple-choice
  question with a recommendation.
- Never type, print or copy a password, key, lead data (names and phones from the order form) or patient data.
  Do not delete, move or overwrite files without permission.
- This site only. The server also hosts other clinics (roshantalab, baseri, sayer, taj, yazd, implant-staging, alavi): do not touch them, and do not touch
  the live server, nginx, DNS or the WordPress database without explicit permission. `deploy/server/*.sh` are reference only: never run them as they are.
- Content (texts, phone numbers, messenger IDs) lives in the WordPress customizer, in the server's database, not in this repo. Leads live there too.

## How to work
Branch from `main` → edit `theme/impyar/` → bump `Version:` in `style.css` and `IMPYAR_VER` in `functions.php` together →
`npm test` (ALL OK; it says SAME or lists what changed against live 1.1.0) → `npm run leak-check` → `npm run build` (zip + md5) →
`bash tests/deploy/run.sh` (ALL OK) → push main (CI) → with the owner's yes a pull request main → production: GitHub Actions deploys to
landing.impyar.ir (never impyar.ir: that is the clinic product).
After a release, refresh `tests/theme-1.1.0.md5` to the new live version (rename it), with the owner's yes.

## Start here
`README.md`, then `docs/HANDOFF.md`.
