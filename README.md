# impyar-landing

The sales / landing site of **IMPYar** («آی ام پی یار»), the commercial clinic treatment-plan product.
It is served at **https://landing.impyar.ir** (moved there from impyar.ir on 2026-12-04; server backup of the move: `/root/landing-move-20261204-194810`).
**impyar.ir** (and www) is now the IMPYar clinic product itself (production, another repo): never deploy the landing site there.

It is a real Persian WordPress (fa_IR) with one custom theme, **`impyar`** (version 1.1.0). When you scroll, a dental implant gets placed in 64 frames:
treatment plan → fixture → healing → abutment → crown. The frames are a 3D render made with Blender. The order form sends leads to the WordPress panel (menu «درخواست‌ها»).

This repo has no link to impyar-backend, impyar-frontend or impyar-tablet (the product itself).

## Layout
| Path | What it is |
|---|---|
| `theme/impyar/` | The WordPress theme, exactly as it runs on landing.impyar.ir (1.1.0): `functions.php` (customizer fields, lead REST endpoint `impyar/v1/lead`, rate limit, «درخواست‌ها» post type), `header.php`, `front-page.php`, `footer.php`, `style.css`, `assets/` (app.js, font, logo, icons, 4 photos, `seq/` 64 frames). |
| `tools/render/scene.py` | Blender script that renders the 64 frames in `assets/seq` (about 40 s per frame). |
| `assets-src/photos/` | The 4 Unsplash originals behind `assets/photos/*.webp` (license: `theme/impyar/assets/photos/CREDITS.txt`). |
| `tools/build.mjs` | `npm run build`: writes `dist/impyar-theme-<ver>.zip`, ready to upload to WordPress. |
| `tools/check.mjs` | `npm test`: offline checks (all files, 64 frames, no outside resources, version) plus **SAME/changed against 1.1.0 live** (`tests/theme-1.1.0.md5`). |
| `tests/t-ws1.mjs` | Full browser test (64 checks: page, scroll scene, form, admin list). Written for a local WordPress on Linux: `SITE=` + a `wp-load.php` path + Chrome. Not run here. |
| `tools/install-local.php` | Installs a throw-away local WordPress with this theme (for `t-ws1.mjs`). |
| `deploy/server/` | The scripts that installed the site on the server on 2026-11-23 (`ws1-install.sh`, `ws1-finish.sh`; read-only checks `recon/reach/ws1-check`). They still name impyar.ir (written before the move). **For reference only. Do not run them**: they change nginx/PHP/DB on a server that hosts other clinics. They contain no password (made at random when they run), and no admin user name or e-mail (given as `WP_ADMIN_USER` / `WP_ADMIN_EMAIL` when run). |
| `deploy/server/landing-deploy.sh` | The deploy script the GitHub Actions workflow runs on the server: `preflight`, `deploy`, `rollback` (theme only; backup of theme + database first; every check failed → old theme back). Tested on a fake server by `tests/deploy/run.sh`. |
| `.github/workflows/` | `deploy.yml` (main: checks; production: checks + deploy to landing.impyar.ir), `guard.yml` (only main may be merged into production). |
| `tools/pack.sh` | Packs the theme into `dist/landing-theme-<ver>.tgz` (same bytes every time; md5 = the theme). |
| `tools/leak-check.mjs` | `npm run leak-check`: secrets and server IPs in files and history. Never prints the value. |
| `docs/` | `HANDOFF.md` (state, what is missing), `NEXT-CHAT-ws1.md` (the note from the chat that built the site). |

## Commands
```
npm test          # offline theme checks + SAME against live 1.1.0
npm run build     # dist/impyar-theme-1.1.0.zip
npm run leak-check
bash tests/deploy/run.sh   # deploy script against a fake server (no network)
```

## Branches
`main` (work, checks only) and `production` (what runs on landing.impyar.ir). GitHub: https://github.com/alirezaworktime-art/impyar-landing (public).
Release: raise `Version:` in `style.css` and `IMPYAR_VER` together on main → pull request main → production → GitHub Actions deploys.
Run-workflow button on production: `preflight` (changes nothing), `deploy`, `rollback` (type ROLLBACK). Details: `docs/HANDOFF.md`.
