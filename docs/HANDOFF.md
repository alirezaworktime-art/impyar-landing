# HANDOFF — impyar-landing (2026-12-04, updated 2026-12-07)

## Where it runs (since 2026-12-04)
- **https://landing.impyar.ir**: nginx site `impyar-landing` (own certificate landing.impyar.ir, http→https), WordPress in
  `/var/www/impyar/public`, theme folder `wp-content/themes/impyar`, database `impyar_wp`, PHP pool `impyar`.
  WordPress `home`/`siteurl` = https://landing.impyar.ir.
- Moved from impyar.ir on 2026-12-04 19:50 (owner's yes). Server backup of the move: `/root/landing-move-20261204-194810`
  (impyar_wp.sql, var-www-impyar.tgz, nginx, le-renewal).
- **impyar.ir / www.impyar.ir are no longer this site**: since 2026-12-07 they are the IMPYar clinic product (production; repos
  impyar-backend/frontend/tablet). Never deploy or point anything of this repo there.

## Where the code came from
- Built in the Claude chat "ws1" (sales site), 2026-11-23. Its work folder: `Desktop\implant-cowork\claude-code-kit\work\ws1\`
  (theme zip + tar.gz, scene.py, t-ws1.mjs, install scripts, photos, NEXT-CHAT-ws1.md). Same zip also at `Desktop\Clinics\sales\impyar-theme.zip`
  (same md5). The zip and tar.gz have the same contents. Originals were **copied**, not moved or deleted.
- Checked against https://impyar.ir, before the move (one GET of the public home page, 2026-12-04): theme `impyar` 1.1.0 (`style.css?ver=1.1.0`,
  `app.js?ver=1.1.0`). Every theme file the page loads exists here, and every text on the page is in the theme's PHP. The exceptions come from WordPress itself:
  the site title, the phone number written in Persian digits, and the form token in `var IMPYAR`.
  The asset files themselves were not fetched one by one, so their bytes on the server were not compared.

## Not in this repo (lives on the server, only in WordPress)
- WordPress core (fa_IR) and `wp-config.php` (DB password, salts): stays on the server, never in git.
- Database `impyar_wp`: customizer values (texts, phone, Eitaa/Bale/Telegram IDs), site title/tagline, **leads** (personal data, never in git).
- nginx site `impyar-landing` (was `impyar-root` before the move), PHP pool `impyar`, certificate. How they were made: `deploy/server/ws1-install.sh` / `ws1-finish.sh`.
- Blender scene assets: `scene.py` builds the scene in code. The 6 unused Unsplash photos stay in ws1.

## Open items
1. ~~Move to landing.impyar.ir~~: done 2026-12-04 (see above).
2. ~~No automated deploy~~: GitHub Actions since 2026-12-07 (`.github/workflows/deploy.yml`, server script `deploy/server/landing-deploy.sh`).
   Environment `production` (branch production only): secrets SSH_KEY, SSH_HOST, SSH_PORT, KNOWN_HOSTS (same values as impyar-backend), variable
   URL_HOST = landing.impyar.ir. Server: upload folder `/root/impyar-up/<run>`, backups `/root/impyar-landing-backups/<time>` (theme.tgz,
   db.sql.gz, info, theme.md5; newest 10 kept), lock `/run/lock/impyar-landing.lock`. Only the theme folder changes; the database is only read.
3. `tests/t-ws1.mjs` needs a local WordPress + PHP (none on this laptop). `npm test` is offline only.
4. ~~No GitHub repo~~: public since 2026-12-07 (owner's choice). Before it, the one local commit was rewritten so the old install scripts
   hold no admin user name or e-mail (backup of the old history: `Desktop\IMPYar\backups\impyar-landing-before-rewrite-20261207`).
   Run `npm run leak-check` before every push.
5. Email from the server does not work (leads only show in the panel). See NEXT-CHAT-ws1.md.
