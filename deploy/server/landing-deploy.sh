#!/bin/bash
# landing-deploy.sh — installs the WordPress theme 'impyar' of https://landing.impyar.ir (CODE only: the database is only read and
# backed up, never changed). Run by .github/workflows/deploy.yml from the private upload folder /root/impyar-up/<run>.
#   landing-deploy.sh preflight                       checks only, changes nothing
#   landing-deploy.sh deploy <ver> <md5> <theme.tgz>  backup (theme + database) → install → checks; any failed check → old theme back
#   landing-deploy.sh rollback                        the theme of the newest unused backup back (after a safety backup)
# Touches only the theme folder of this site and its backup folder. Never nginx, PHP, certificates, other sites or impyar.ir.
# The workflow log is public: this prints only steps and OK/FAILED — no lead data, no lead count, no file contents.
# Tests: LANDING_ROOT=<folder> puts every path under that folder; WPCLI replaces wp-cli (tests/deploy/run.sh, fake tools).
set -uo pipefail
R=${LANDING_ROOT:-}
HOST=landing.impyar.ir
SITE=$R/var/www/impyar; WEB=$SITE/public; THEMES=$WEB/wp-content/themes; T=$THEMES/impyar
NGX=$R/etc/nginx/sites-enabled/impyar-landing
BK=$R/root/impyar-landing-backups; KEEP=${KEEP:-10}
LOCK=$R/run/lock/impyar-landing.lock
WPU=impyarwp
WPCLI=${WPCLI:-"sudo -u $WPU -H env HOME=/var/www/impyar php /usr/local/bin/wp --path=/var/www/impyar/public"}
MIN_FREE=${MIN_FREE:-500}            # MB free needed next to the site and in the backup folder
TRIES=${TRIES:-10}; WAIT=${WAIT:-3}  # page check after an install
TS=$(date +%Y%m%d-%H%M%S)
say() { echo "$*"; }
die() { echo "FAILED: $*"; exit 1; }
W() { $WPCLI "$@" 2>/dev/null | tr -d '\r'; }
ver_of() { sed -n 's/^Version:[[:space:]]*\([0-9][0-9.]*\)[[:space:]]*$/\1/p' "$1/style.css" 2>/dev/null | tr -d '\r' | head -1; }
fver_of() { sed -n "s/^define('IMPYAR_VER', '\([0-9.]*\)');.*/\1/p" "$1/functions.php" 2>/dev/null | tr -d '\r' | head -1; }
sums() { (cd "$1" && find . -type f | LC_ALL=C sort | sed 's#^\./##' | while IFS= read -r f; do md5sum "$f"; done) | sed 's/ \*/  /'; }
free_mb() { df -Pm "$1" 2>/dev/null | awk 'NR==2{print $4}'; }

# ---- the site this script is for (refuses anything else)
site_ok() {
  [ -e "$NGX" ] || { say "FAILED: nginx site impyar-landing is not enabled"; return 1; }
  grep -qE '^[[:space:]]*server_name[[:space:]]+landing\.impyar\.ir;' "$NGX" || { say "FAILED: nginx impyar-landing does not serve landing.impyar.ir only"; return 1; }
  grep -qE '^[[:space:]]*root[[:space:]]+/var/www/impyar/public;' "$NGX" || { say "FAILED: nginx impyar-landing does not point to the WordPress folder"; return 1; }
  [ -d "$T" ] && [ -f "$T/style.css" ] || { say "FAILED: theme folder missing"; return 1; }
  local h a; h=$(W option get home); a=$(W theme list --status=active --field=name)
  [ "$h" = "https://$HOST" ] || { say "FAILED: WordPress home is not https://$HOST"; return 1; }
  [ "$a" = impyar ] || { say "FAILED: active theme is not impyar"; return 1; }
  leads >/dev/null || { say "FAILED: leads cannot be read"; return 1; }
  return 0
}
leads() { local n; n=$(W post list --post_type=impyar_lead --post_status=any --format=count); [[ "$n" =~ ^[0-9]+$ ]] && echo "$n"; }
# the home page through nginx on this server; must load the theme's style.css of version $1
page_ok() { local f c i; f=$(mktemp); for i in $(seq 1 "$TRIES"); do
    c=$(curl -s -o "$f" -m 30 -w '%{http_code}' --resolve "$HOST:443:127.0.0.1" "https://$HOST/" 2>/dev/null)
    if [ "$c" = 200 ] && grep -q "themes/impyar/style.css?ver=$1" "$f"; then rm -f "$f"; return 0; fi
    [ "$i" -lt "$TRIES" ] && sleep "$WAIT"; done
  rm -f "$f"; say "  page check: http $c, theme $1 $( [ "$c" = 200 ] && echo 'not loaded' || echo '')"; return 1; }
lock() { mkdir -p "$(dirname "$LOCK")"; exec 9>"$LOCK"; flock -w 1800 9 || die "another landing deploy is still running"; }
space_ok() { local a b; a=$(free_mb "$SITE"); mkdir -p "$BK"; b=$(free_mb "$BK")
  [ "${a:-0}" -ge "$MIN_FREE" ] && [ "${b:-0}" -ge "$MIN_FREE" ] || die "less than $MIN_FREE MB free"; }

# ---- backup of the live theme and the database (root only)
backup() { # $1 = kind (deploy | rollback-safety)
  while [ -e "$BK/$TS" ]; do sleep 1; TS=$(date +%Y%m%d-%H%M%S); done   # one folder per run; names sort by time
  local d=$BK/$TS um; um=$(umask); umask 077; mkdir -p "$d" || die "backup folder"
  BKD=$d
  bfail() { rm -rf "$d" "${UNP:-}"; die "$1 (nothing installed)"; }
  tar -C "$THEMES" -czf "$d/theme.tgz" impyar && tar -tzf "$d/theme.tgz" >/dev/null || bfail "theme backup"
  $WPCLI db export - 2>/dev/null | gzip > "$d/db.sql.gz"; [ "${PIPESTATUS[0]}" = 0 ] && gzip -t "$d/db.sql.gz" && [ "$(gzip -dc "$d/db.sql.gz" | head -c 64 | wc -c)" -gt 0 ] || bfail "database backup"
  printf 'kind=%s\nver=%s\nleads=%s\nwhen=%s\n' "$1" "$(ver_of "$T")" "$(leads)" "$TS" > "$d/info"
  sums "$T" > "$d/theme.md5"; umask "$um"
  say "backup $TS ok (theme + database)"
}
prune() { local d n=0; for d in $(ls -1d "$BK"/20[0-9][0-9][0-9][0-9][0-9][0-9]-[0-9]* 2>/dev/null | sort -r); do
    n=$((n+1)); [ $n -gt "$KEEP" ] && rm -rf "$d"; done; }

# ---- unpack a theme archive into a new folder next to the site (sets UNP = that folder)
unpack() { # $1 = tgz
  local L n="$SITE/.theme-new-$TS"; UNP=""
  L=$(tar -tvzf "$1" 2>/dev/null) || { say "FAILED: archive cannot be read"; return 1; }
  if printf '%s\n' "$L" | awk '{print substr($1,1,1)}' | grep -qv '^[-d]$'; then say "FAILED: archive has links or special files"; return 1; fi
  if tar -tzf "$1" | grep -qvE '^impyar(/|$)' || tar -tzf "$1" | grep -qE '(^|/)\.\.(/|$)'; then say "FAILED: archive has paths outside impyar/"; return 1; fi
  rm -rf "$n"; mkdir -p "$n" && tar --no-same-owner --no-same-permissions -xzf "$1" -C "$n" || { say "FAILED: unpack"; return 1; }
  [ -f "$n/impyar/style.css" ] && [ -f "$n/impyar/functions.php" ] && [ -f "$n/impyar/index.php" ] || { rm -rf "$n"; say "FAILED: archive is not the impyar theme"; return 1; }
  UNP=$n
}

# ---- put the theme in folder $1/impyar live (keeps the old one aside), check, or put the old one back
swap_in() { # $1 = new folder, $2 = version, $3 = leads before
  local new=$1 v=$2 l0=$3 old="$SITE/.theme-old-$TS" dm fm l1
  dm=$(stat -c %a "$T"); fm=$(stat -c %a "$T/style.css")
  find "$new/impyar" -type d -exec chmod "$dm" {} + ; find "$new/impyar" -type f -exec chmod "$fm" {} +
  chown -R "$WPU:$WPU" "$new/impyar" || { rm -rf "$new"; die "owner of the new files"; }
  sums "$new/impyar" > "$new.md5"
  mv "$T" "$old" || { rm -rf "$new" "$new.md5"; die "could not move the live theme aside (nothing changed)"; }
  if ! mv "$new/impyar" "$T"; then mv "$old" "$T"; rm -rf "$new" "$new.md5"; die "could not put the new theme in place (old one back)"; fi
  say "installed $v"
  local why=""
  [ "$(sums "$T")" = "$(cat "$new.md5")" ] || why="installed files differ from the archive"
  [ -z "$why" ] && [ "$(W theme get impyar --field=version)" != "$v" ] && why="WordPress does not see version $v"
  [ -z "$why" ] && [ "$(W theme list --status=active --field=name)" != impyar ] && why="active theme changed"
  [ -z "$why" ] && [ "$(W option get home)" != "https://$HOST" ] && why="WordPress home changed"
  if [ -z "$why" ]; then l1=$(leads); { [ -n "$l1" ] && [ "$l1" -ge "$l0" ]; } || why="fewer leads than before (or not readable)"; fi
  [ -z "$why" ] && { page_ok "$v" || why="home page does not load theme $v"; }
  if [ -n "$why" ]; then
    say "check FAILED: $why — putting the old theme back"
    [ -n "${BKD:-}" ] && sed -i 's/^kind=deploy$/kind=failed-deploy/' "$BKD/info"   # never a rollback target
    rm -rf "$SITE/.theme-bad-$TS"; mv "$T" "$SITE/.theme-bad-$TS" && mv "$old" "$T" || die "ROLLBACK FAILED: the old theme is in $old — fix by hand"
    rm -rf "$SITE/.theme-bad-$TS" "$new" "$new.md5"
    local ov; ov=$(ver_of "$T")
    if page_ok "$ov"; then say "ROLLED BACK to $ov (home page ok)"; else say "ROLLED BACK to $ov, but the home page check still fails"; fi
    exit 1
  fi
  rm -rf "$old" "$new" "$new.md5"
  say "checks ok: files, version $v, active theme, home, leads kept, home page loads $v"
}

act=${1:-}
case "$act" in
  preflight)
    site_ok || exit 1
    v=$(ver_of "$T"); page_ok "$v" || die "home page does not load theme $v"
    say "free: site $(free_mb "$SITE") MB, backups $(mkdir -p "$BK" && free_mb "$BK") MB"
    say "PREFLIGHT OK: landing.impyar.ir runs theme impyar $v; nothing changed";;
  deploy)
    v=${2:-}; m=${3:-}; f=${4:-}
    [[ "$v" =~ ^[0-9]+(\.[0-9]+){1,3}$ ]] && [[ "$m" =~ ^[0-9a-f]{32}$ ]] && [ -f "$f" ] || die "usage: deploy <ver> <md5> <theme.tgz>"
    [ "$(md5sum < "$f" | cut -d" " -f1)" = "$m" ] || die "archive md5 is not $m"
    lock; space_ok
    site_ok || exit 1
    live=$(ver_of "$T"); page_ok "$live" || die "the site is not healthy before the deploy (home page does not load theme $live): nothing changed"
    say "live: impyar $live → new: impyar $v (md5 $m)"
    unpack "$f" || exit 1; n=$UNP
    [ "$(ver_of "$n/impyar")" = "$v" ] && [ "$(fver_of "$n/impyar")" = "$v" ] || { rm -rf "$n"; die "archive is not version $v (style.css / IMPYAR_VER)"; }
    if [ "$(sums "$n/impyar")" = "$(sums "$T")" ]; then rm -rf "$n"; say "DEPLOY OK: landing.impyar.ir already runs these files ($v): nothing to do"; exit 0; fi
    [ "$live" = "$v" ] && { rm -rf "$n"; die "files differ from the live theme but the version is still $v: raise Version (style.css + IMPYAR_VER)"; }
    [ "$(printf '%s\n%s\n' "$live" "$v" | sort -V | tail -1)" = "$v" ] || { rm -rf "$n"; die "$v is older than the live $live: use rollback"; }
    l0=$(leads)
    backup deploy
    swap_in "$n" "$v" "$l0"
    printf '%s %s %s\n' "$v" "$m" "$TS" > "$BK/deployed"; prune
    say "DEPLOY OK: landing.impyar.ir runs theme impyar $v (backup $TS)";;
  rollback)
    lock; space_ok
    site_ok || exit 1
    # newest deploy backup not used yet whose files differ from the live ones (a failed deploy leaves a backup of the live theme)
    cur=$(sums "$T"); b=""; for d in $(ls -1d "$BK"/20[0-9][0-9][0-9][0-9][0-9][0-9]-[0-9]* 2>/dev/null | sort -r); do
      grep -qx 'kind=deploy' "$d/info" 2>/dev/null && [ ! -e "$d/used" ] && [ -f "$d/theme.tgz" ] && [ "$(cat "$d/theme.md5" 2>/dev/null)" != "$cur" ] && { b=$d; break; }; done
    [ -n "$b" ] || die "no unused deploy backup to go back to"
    bv=$(sed -n 's/^ver=//p' "$b/info"); live=$(ver_of "$T")
    say "rollback: live impyar $live → impyar $bv from backup $(basename "$b")"
    unpack "$b/theme.tgz" || exit 1; n=$UNP
    [ "$(ver_of "$n/impyar")" = "$bv" ] || { rm -rf "$n"; die "backup is not version $bv"; }
    if [ -f "$b/theme.md5" ] && [ "$(sums "$n/impyar")" != "$(cat "$b/theme.md5")" ]; then rm -rf "$n"; die "backup files do not match their md5 list"; fi
    l0=$(leads)
    backup rollback-safety
    swap_in "$n" "$bv" "$l0"
    touch "$b/used"; printf '%s rollback %s\n' "$bv" "$TS" > "$BK/deployed"; prune
    say "ROLLBACK OK: landing.impyar.ir runs theme impyar $bv (safety backup $TS)";;
  *) die "usage: landing-deploy.sh preflight | deploy <ver> <md5> <theme.tgz> | rollback";;
esac
