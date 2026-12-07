#!/bin/bash
# tests/deploy/run.sh — runs deploy/server/landing-deploy.sh against a FAKE server in a temp folder (fake wp-cli, curl, flock, chown
# in tests/deploy/fake/bin). Nothing outside the temp folder is touched: no server, no network, no WordPress.
# usage: bash tests/deploy/run.sh   → LANDING DEPLOY TESTS ALL OK (exit 0) or the failures (exit 1)
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); B=$(cd "$HERE/../.." && pwd); S=$B/deploy/server/landing-deploy.sh
T=$(mktemp -d); command -v cygpath >/dev/null && T=$(cygpath -m "$T"); trap 'rm -rf "$T"' EXIT
export TAR_OPTIONS=--force-local   # Git Bash: GNU tar would read "C:/..." as a remote host
export PATH="$HERE/fake/bin:$PATH" WPCLI=wp MIN_FREE=0 TRIES=2 WAIT=0 KEEP=10
n=0; bad=0; OUT=""; RC=0
ok() { n=$((n+1)); echo "ok    $1"; }
fail() { n=$((n+1)); bad=$((bad+1)); echo "FAIL  $1"; printf '%s\n' "$OUT" | sed 's/^/        | /' | tail -n 15; }
check() { if eval "$2"; then ok "$1"; else fail "$1"; fi; }
run() { OUT=$(bash "$S" "$@" 2>&1); RC=$?; }

R=$T/srv; export LANDING_ROOT=$R
TH=$R/var/www/impyar/public/wp-content/themes; LIVE=$TH/impyar; BK=$R/root/impyar-landing-backups
fresh() { rm -rf "$R"; mkdir -p "$TH" "$R/etc/nginx/sites-enabled" "$R/fake" "$R/run/lock"
  cp -r "$B/theme/impyar" "$TH/"
  printf 'server {\n    server_name landing.impyar.ir;\n    root /var/www/impyar/public;\n}\n' > "$R/etc/nginx/sites-enabled/impyar-landing"
  echo https://landing.impyar.ir > "$R/fake/home"; echo impyar > "$R/fake/active"; echo 5 > "$R/fake/leads"; }
# a theme of version $1 (files changed: a comment in app.js); $2 = extra file in it (FAIL_PAGE / LEADS_DROP); prints "<md5> <tgz>"
mk() { local d=$T/src-$1${2:+-$2}; rm -rf "$d"; mkdir -p "$d"; cp -r "$B/theme/impyar" "$d/"
  sed -i "s/^Version:.*/Version: $1/" "$d/impyar/style.css"; sed -i "s/define('IMPYAR_VER', '[0-9.]*');/define('IMPYAR_VER', '$1');/" "$d/impyar/functions.php"
  [ "$1" != 1.1.0 ] && echo "/* $1 */" >> "$d/impyar/assets/app.js"; [ -n "${2:-}" ] && echo x > "$d/impyar/$2"
  bash "$B/tools/pack.sh" "$d/out" "$d" | awk '{print $2, $3}'; }
livever() { sed -n 's/^Version:[[:space:]]*//p' "$LIVE/style.css" | head -1 | tr -d '\r'; }
sums() { (cd "$1" && find . -type f | LC_ALL=C sort | while read -r f; do md5sum "$f"; done); }
nbk() { ls -1d "$BK"/20* 2>/dev/null | wc -l; }
leftovers() { ls -1d "$R"/var/www/impyar/.theme-* 2>/dev/null | wc -l; }

echo "== pack"
read -r m0 f0 < <(mk 1.1.0); read -r m0b _ < <(mk 1.1.0)
check "pack: same theme → same md5" '[ "$m0" = "$m0b" ]'
REPO=$(bash "$B/tools/pack.sh" "$T/repo" | awk '{print $2}')
check "pack: repo theme 1.1.0 packs to the same bytes as the copy" '[ "$REPO" = "$m0" ]'
d=$T/src-badver; mkdir -p "$d"; cp -r "$B/theme/impyar" "$d/"; sed -i 's/^Version:.*/Version: 9.9.9/' "$d/impyar/style.css"
OUT=$(bash "$B/tools/pack.sh" "$d/out" "$d" 2>&1); RC=$?
check "pack: refuses style.css / IMPYAR_VER mismatch" '[ $RC != 0 ] && [[ "$OUT" == *"must be the same"* ]]'

echo "== preflight"
fresh; before=$(sums "$R")
run preflight; check "preflight ok on a healthy site" '[ $RC = 0 ] && [[ "$OUT" == *"PREFLIGHT OK"*"1.1.0"* ]]'
check "preflight changes nothing" '[ "$(sums "$R")" = "$before" ]'
check "preflight prints no lead count" '! printf "%s" "$OUT" | grep -qi "leads[: ]*[0-9]"'
echo https://impyar.ir > "$R/fake/home"; run preflight
check "preflight refuses when WordPress home is not landing.impyar.ir" '[ $RC != 0 ] && [[ "$OUT" == *"home is not"* ]]'
fresh; rm "$R/etc/nginx/sites-enabled/impyar-landing"; run preflight
check "preflight refuses without nginx impyar-landing" '[ $RC != 0 ] && [[ "$OUT" == *"not enabled"* ]]'
fresh; sed -i 's/landing.impyar.ir;/impyar.ir www.impyar.ir;/' "$R/etc/nginx/sites-enabled/impyar-landing"; run preflight
check "preflight refuses an nginx file for another host" '[ $RC != 0 ] && [[ "$OUT" == *"does not serve"* ]]'
fresh; echo twentytwenty > "$R/fake/active"; run preflight
check "preflight refuses when impyar is not the active theme" '[ $RC != 0 ] && [[ "$OUT" == *"active theme"* ]]'
fresh; touch "$R/fake/down"; run preflight
check "preflight fails when the home page does not load" '[ $RC != 0 ] && [[ "$OUT" == *"home page"* ]]'

echo "== deploy"
fresh; before=$(sums "$R")
run deploy 1.1.0 "$m0" "$f0"
check "same files and version → nothing to do" '[ $RC = 0 ] && [[ "$OUT" == *"nothing to do"* ]]'
check "nothing to do changes nothing (theme same, no backup)" '[ "$(sums "$LIVE")" = "$(sums "$B/theme/impyar")" ] && [ "$(nbk)" = 0 ] && [ "$(leftovers)" = 0 ]'
read -r m1 f1 < <(mk 1.1.1)
run deploy 1.1.1 "$(printf '%032d' 0)" "$f1"
check "wrong md5 refused" '[ $RC != 0 ] && [[ "$OUT" == *"md5 is not"* ]] && [ "$(livever)" = 1.1.0 ]'
run deploy 1.1.2 "$m1" "$f1"
check "archive of another version refused" '[ $RC != 0 ] && [[ "$OUT" == *"not version 1.1.2"* ]] && [ "$(livever)" = 1.1.0 ] && [ "$(leftovers)" = 0 ]'
run deploy 1.1.1 "$m1" "$f1"
check "deploy 1.1.1 ok" '[ $RC = 0 ] && [[ "$OUT" == *"DEPLOY OK"*"1.1.1"* ]]'
check "live files = the archive" '[ "$(sums "$LIVE")" = "$(sums "$T/src-1.1.1/impyar")" ]'
check "backup made: theme 1.1.0 + database + info" '[ "$(nbk)" = 1 ] && b=$(ls -1d "$BK"/20*) && tar -tzf "$b/theme.tgz" >/dev/null && gzip -t "$b/db.sql.gz" && grep -qx "ver=1.1.0" "$b/info" && grep -qx "kind=deploy" "$b/info"'
check "no leftover folders next to the site" '[ "$(leftovers)" = 0 ]'
check "deployed record" 'grep -q "^1.1.1 $m1 " "$BK/deployed"'
run deploy 1.1.1 "$m1" "$f1"
check "same deploy again → nothing to do" '[ $RC = 0 ] && [[ "$OUT" == *"nothing to do"* ]] && [ "$(nbk)" = 1 ]'
read -r mx fx < <(mk 1.1.1 EXTRA)
run deploy 1.1.1 "$mx" "$fx"
check "changed files with the same version refused" '[ $RC != 0 ] && [[ "$OUT" == *"raise Version"* ]] && [ ! -e "$LIVE/EXTRA" ]'
run deploy 1.1.0 "$m0" "$f0"
check "older version refused (rollback is the way back)" '[ $RC != 0 ] && [[ "$OUT" == *"older than"* ]] && [ "$(livever)" = 1.1.1 ]'

echo "== bad archives"
mkdir -p "$T/evil/x/impyar" && echo a > "$T/evil/x/impyar/style.css"
tar -C "$T/evil/x" -czf "$T/evil/dotdot.tgz" impyar/style.css --transform='s,^impyar/style.css,impyar/../../evil.txt,'
m=$(md5sum < "$T/evil/dotdot.tgz" | cut -d' ' -f1); run deploy 1.1.2 "$m" "$T/evil/dotdot.tgz"
check "archive with ../ refused" '[ $RC != 0 ] && [[ "$OUT" == *"outside impyar"* ]] && [ ! -e "$R/var/www/evil.txt" ] && [ "$(leftovers)" = 0 ]'
tar -C "$T/evil/x" -czf "$T/evil/other.tgz" impyar --transform='s,^impyar,other,'
m=$(md5sum < "$T/evil/other.tgz" | cut -d' ' -f1); run deploy 1.1.2 "$m" "$T/evil/other.tgz"
check "archive with another top folder refused" '[ $RC != 0 ] && [[ "$OUT" == *"outside impyar"* ]]'
if ( cd "$T/evil/x" && MSYS=winsymlinks:nativestrict ln -s /etc/passwd impyar/link 2>/dev/null ) && [ -L "$T/evil/x/impyar/link" ]; then
  tar -C "$T/evil/x" -czf "$T/evil/link.tgz" impyar; m=$(md5sum < "$T/evil/link.tgz" | cut -d' ' -f1); run deploy 1.1.2 "$m" "$T/evil/link.tgz"
  check "archive with a symlink refused" '[ $RC != 0 ] && [[ "$OUT" == *"links"* ]]'
else echo "skip  archive with a symlink (this system cannot make one)"; fi

echo "== failed checks put the old theme back"
read -r m2 f2 < <(mk 1.1.2 FAIL_PAGE); before=$(sums "$LIVE")
run deploy 1.1.2 "$m2" "$f2"
check "home page broken → rolled back" '[ $RC != 0 ] && [[ "$OUT" == *"ROLLED BACK to 1.1.1"* ]] && [ "$(sums "$LIVE")" = "$before" ] && [ "$(leftovers)" = 0 ]'
read -r m3 f3 < <(mk 1.1.3 LEADS_DROP)
run deploy 1.1.3 "$m3" "$f3"
check "fewer leads → rolled back" '[ $RC != 0 ] && [[ "$OUT" == *"fewer leads"* ]] && [[ "$OUT" == *"ROLLED BACK to 1.1.1"* ]] && [ "$(sums "$LIVE")" = "$before" ]'
check "backups of failed deploys are never rollback targets" '[ "$(grep -lx "kind=failed-deploy" "$BK"/20*/info | wc -l)" = 2 ]'
read -r m4 f4 < <(mk 1.1.4); touch "$R/fake/db-fail"; nb=$(nbk)
run deploy 1.1.4 "$m4" "$f4"
check "database backup fails → nothing installed, no half backup" '[ $RC != 0 ] && [[ "$OUT" == *"database backup"* ]] && [ "$(sums "$LIVE")" = "$before" ] && [ "$(nbk)" = "$nb" ] && [ "$(leftovers)" = 0 ]'
rm -f "$R/fake/db-fail"
touch "$R/fake/down"; run deploy 1.1.4 "$m4" "$f4"
check "unhealthy site before the deploy → refused, nothing changed" '[ $RC != 0 ] && [[ "$OUT" == *"not healthy before"* ]] && [ "$(sums "$LIVE")" = "$before" ] && [ "$(nbk)" = "$nb" ]'
rm -f "$R/fake/down"

echo "== rollback"
run deploy 1.1.4 "$m4" "$f4"; check "deploy 1.1.4 ok" '[ $RC = 0 ] && [ "$(livever)" = 1.1.4 ]'
run rollback
check "rollback → 1.1.1 (the theme before 1.1.4)" '[ $RC = 0 ] && [[ "$OUT" == *"ROLLBACK OK"*"1.1.1"* ]] && [ "$(sums "$LIVE")" = "$before" ]'
check "rollback made a safety backup of 1.1.4" 'grep -l "kind=rollback-safety" "$BK"/20*/info | xargs grep -qx "ver=1.1.4"'
sleep 1; run rollback
check "second rollback → 1.1.0 (next older deploy backup)" '[ $RC = 0 ] && [ "$(livever)" = 1.1.0 ] && [ "$(sums "$LIVE")" = "$(sums "$B/theme/impyar")" ]'
sleep 1; run rollback
check "no unused backup left → refused, nothing changed" '[ $RC != 0 ] && [[ "$OUT" == *"no unused deploy backup"* ]] && [ "$(livever)" = 1.1.0 ]'

echo "== keep"
fresh; v=1; for i in 1 2 3 4; do read -r mm ff < <(mk 1.2.$i); sleep 1; KEEP=3 bash "$S" deploy 1.2.$i "$mm" "$ff" >/dev/null 2>&1; done
check "only the newest KEEP backups stay" '[ "$(nbk)" = 3 ] && [ "$(livever)" = 1.2.4 ]'

echo
[ $bad = 0 ] && { echo "LANDING DEPLOY TESTS ALL OK ($n checks)"; exit 0; } || { echo "$bad of $n checks FAILED"; exit 1; }
