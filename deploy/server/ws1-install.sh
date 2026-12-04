#!/bin/bash
# ws1: WordPress sales site on impyar.ir / www.impyar.ir (separate from the clinic sites)
# - own system user, own PHP pool limited to /var/www/impyar, own database
# - no password is shown or kept in this script: database and first admin passwords are random and never printed
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
ROOT=/var/www/impyar
WEB=$ROOT/public
WPU=impyarwp
TS=$(date +%Y%m%d-%H%M)
# admin user name and e-mail are not kept in this repo: give them when running, e.g. WP_ADMIN_USER=... WP_ADMIN_EMAIL=... bash ws1-install.sh
: "${WP_ADMIN_USER:?set WP_ADMIN_USER}" "${WP_ADMIN_EMAIL:?set WP_ADMIN_EMAIL}"
[ -e "$WEB/wp-config.php" ] && sudo -u impyarwp -H env HOME=$ROOT php /usr/local/bin/wp --path=$WEB core is-installed 2>/dev/null && { echo "already installed: $WEB"; exit 1; }
rm -f "$WEB/wp-config.php"   # only a half-made file from an interrupted run of this script can be here
[ -f /root/impyar-theme.tar.gz ] || { echo "theme archive missing"; exit 1; }

echo "== 1. packages"
apt-get update -qq
apt-get install -y -qq php8.3-fpm php8.3-mysql php8.3-xml php8.3-mbstring php8.3-curl php8.3-gd php8.3-intl php8.3-zip mariadb-server >/dev/null
systemctl enable --now mariadb php8.3-fpm >/dev/null 2>&1
if ! command -v wp >/dev/null; then
  curl -fsSL -o /usr/local/bin/wp https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
  chmod 755 /usr/local/bin/wp
fi
php /usr/local/bin/wp --allow-root --version

echo "== 2. user, folders, database"
id $WPU >/dev/null 2>&1 || useradd --system --home-dir $ROOT --shell /usr/sbin/nologin $WPU
mkdir -p $WEB $ROOT/tmp $ROOT/sessions
chown -R $WPU:$WPU $ROOT; chmod 750 $ROOT; usermod -aG $WPU www-data
DBP=$(openssl rand -hex 24)
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS impyar_wp CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'impyar_wp'@'localhost' IDENTIFIED BY '$DBP';
ALTER USER 'impyar_wp'@'localhost' IDENTIFIED BY '$DBP';
GRANT ALL PRIVILEGES ON impyar_wp.* TO 'impyar_wp'@'localhost';
FLUSH PRIVILEGES;
SQL

echo "== 3. WordPress (Persian)"
W="sudo -u $WPU -H env HOME=$ROOT php /usr/local/bin/wp --path=$WEB"
if [ ! -f $WEB/wp-load.php ]; then
  # the Persian package straight from fa.wordpress.org (the translations API is not reachable from this server)
  curl -fsSL -m 300 -o /root/wordpress-fa_IR.tar.gz https://fa.wordpress.org/latest-fa_IR.tar.gz
  tar -xzf /root/wordpress-fa_IR.tar.gz -C $WEB --strip-components=1
  chown -R $WPU:$WPU $WEB
fi
$W config create --dbname=impyar_wp --dbuser=impyar_wp --dbpass="$DBP" --dbcharset=utf8mb4 --skip-check --quiet
$W config set DISALLOW_FILE_EDIT true --raw --quiet
$W config set WP_AUTO_UPDATE_CORE minor --quiet
$W config set FORCE_SSL_ADMIN true --raw --quiet
$W config set WP_POST_REVISIONS 5 --raw --quiet
$W db check >/dev/null && echo "database connection ok"
unset DBP
chmod 640 $WEB/wp-config.php
ADP=$(openssl rand -base64 30)
$W core install --url=https://impyar.ir --title='آی ام پی یار' --admin_user="$WP_ADMIN_USER" --admin_email="$WP_ADMIN_EMAIL" --admin_password="$ADP" --skip-email --quiet
unset ADP

echo "== 4. theme and settings"
tar -xzf /root/impyar-theme.tar.gz -C $WEB/wp-content/themes
chown -R $WPU:$WPU $WEB/wp-content/themes/impyar
$W theme activate impyar --quiet
$W option update WPLANG fa_IR --quiet
$W option update blogdescription 'یارِ هوشمند کلینیک ایمپلنت' --quiet
$W option update timezone_string 'Asia/Tehran' --quiet
$W option update default_comment_status closed --quiet
$W option update default_ping_status closed --quiet
$W option update users_can_register 0 --quiet
$W option update permalink_structure '/%postname%/' --quiet
$W rewrite flush --quiet
# sample post and page of a fresh install: keep them, but not public
$W post update 1 2 --post_status=draft --quiet || true
find $WEB -type d -exec chmod 750 {} +; find $WEB -type f -exec chmod 640 {} +

echo "== 5. PHP pool (only this site, only its own folder)"
cat > /etc/php/8.3/fpm/pool.d/impyar.conf <<POOL
[impyar]
user = $WPU
group = $WPU
listen = /run/php/impyar.sock
listen.owner = www-data
listen.group = www-data
listen.mode = 0660
pm = ondemand
pm.max_children = 8
pm.process_idle_timeout = 30s
pm.max_requests = 500
php_admin_value[open_basedir] = $ROOT/:/usr/share/php/
php_admin_value[upload_tmp_dir] = $ROOT/tmp
php_admin_value[sys_temp_dir] = $ROOT/tmp
php_admin_value[session.save_path] = $ROOT/sessions
php_admin_value[disable_functions] = exec,passthru,shell_exec,system,proc_open,popen,pcntl_exec
php_admin_value[upload_max_filesize] = 8M
php_admin_value[post_max_size] = 9M
php_admin_value[memory_limit] = 192M
php_admin_flag[expose_php] = off
POOL
php-fpm8.3 -t
systemctl restart php8.3-fpm

echo "== 6. nginx"
cp --update=none /etc/nginx/sites-available/impyar-root /root/nginx-impyar-root.before-ws1.conf
cat > /etc/nginx/sites-available/impyar-root <<'NGX'
# impyar.ir / www.impyar.ir — sales site (WordPress in /var/www/impyar, PHP pool "impyar"). ws1, 2026-11-23
limit_req_zone $binary_remote_addr zone=impyar_login:10m rate=20r/m;
limit_req_zone $binary_remote_addr zone=impyar_api:10m rate=60r/m;

server {
  listen 80;
  listen [::]:80;
  server_name impyar.ir www.impyar.ir;
  return 301 https://impyar.ir$request_uri;
}
server {
  listen 443 ssl;
  listen [::]:443 ssl;
  server_name www.impyar.ir;
  ssl_certificate /etc/letsencrypt/live/impyar.ir/fullchain.pem;
  ssl_certificate_key /etc/letsencrypt/live/impyar.ir/privkey.pem;
  include /etc/letsencrypt/options-ssl-nginx.conf;
  ssl_dhparam /etc/letsencrypt/ssl-dhparams.pem;
  return 301 https://impyar.ir$request_uri;
}
server {
  listen 443 ssl;
  listen [::]:443 ssl;
  server_name impyar.ir;
  ssl_certificate /etc/letsencrypt/live/impyar.ir/fullchain.pem;
  ssl_certificate_key /etc/letsencrypt/live/impyar.ir/privkey.pem;
  include /etc/letsencrypt/options-ssl-nginx.conf;
  ssl_dhparam /etc/letsencrypt/ssl-dhparams.pem;

  root /var/www/impyar/public;
  index index.php;
  client_max_body_size 9m;
  server_tokens off;
  add_header X-Content-Type-Options nosniff always;
  add_header X-Frame-Options SAMEORIGIN always;
  add_header Referrer-Policy strict-origin-when-cross-origin always;
  add_header Strict-Transport-Security "max-age=15552000" always;

  gzip on;
  gzip_types text/css application/javascript application/json image/svg+xml;

  location = /xmlrpc.php { return 404; }
  location = /wp-config.php { return 404; }
  location ~ /\.(?!well-known) { return 404; }
  location ~* ^/wp-content/uploads/.*\.php$ { return 404; }
  location ~* ^/(readme\.html|license\.txt|wp-config-sample\.php)$ { return 404; }

  location ~* \.(?:css|js|woff2|webp|png|jpg|jpeg|svg|ico)$ {
    expires 30d;
    add_header Cache-Control "public";
    try_files $uri =404;
  }
  location / { try_files $uri $uri/ /index.php?$args; }

  location = /wp-login.php {
    limit_req zone=impyar_login burst=10 nodelay;
    include snippets/fastcgi-php.conf;
    fastcgi_pass unix:/run/php/impyar.sock;
  }
  location ^~ /wp-json/impyar/ {
    limit_req zone=impyar_api burst=20 nodelay;
    try_files $uri /index.php?$args;
  }
  location ~ \.php$ {
    include snippets/fastcgi-php.conf;
    fastcgi_pass unix:/run/php/impyar.sock;
  }
}
NGX
if nginx -t 2>&1; then systemctl reload nginx; else cp /root/nginx-impyar-root.before-ws1.conf /etc/nginx/sites-available/impyar-root; nginx -t && systemctl reload nginx; echo "NGINX CONFIG REFUSED — old file restored"; exit 1; fi

echo "== 7. owner password tool"
cat > /opt/clinics/tools/wp-pw.sh <<'PW'
#!/bin/bash
# sets the password of a sales-site admin user (its name is the first argument). Typed twice, never shown, never stored in a file.
U=${1:?usage: wp-pw.sh <admin user name>}
read -r -s -p "New password for user '$U' (at least 10 characters): " P1; echo
read -r -s -p "Again: " P2; echo
[ "$P1" = "$P2" ] || { echo "The two entries are different. Nothing changed."; exit 1; }
[ ${#P1} -ge 10 ] || { echo "Too short. Nothing changed."; exit 1; }
sudo -u impyarwp -H env HOME=/var/www/impyar php /usr/local/bin/wp --path=/var/www/impyar/public user update "$U" --user_pass="$P1" --skip-email --quiet && echo "Password set. Login: https://impyar.ir/wp-login.php  user: $U"
PW
chmod 700 /opt/clinics/tools/wp-pw.sh

echo "== 8. checks"
sleep 1
for u in https://impyar.ir/ https://www.impyar.ir/ http://impyar.ir/ https://impyar.ir/wp-login.php https://impyar.ir/xmlrpc.php https://impyar.ir/wp-content/themes/impyar/assets/seq/f000.webp https://demo.impyar.ir/ https://roshantalab.impyar.ir/ https://baseri.impyar.ir/ https://sayer.impyar.ir/; do
  echo "$(curl -s -o /dev/null -m 20 -w '%{http_code} %{redirect_url}' "$u") $u"
done
echo "home has scene: $(curl -s -m 20 https://impyar.ir/ | grep -c 'id="seq"')  name: $(curl -s -m 20 https://impyar.ir/ | grep -c 'آی ام پی یار')"
echo "form API guard: $(curl -s -m 20 -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' -d '{"name":"x"}' https://impyar.ir/wp-json/impyar/v1/lead)"
echo "users API: $(curl -s -m 20 -o /dev/null -w '%{http_code}' https://impyar.ir/wp-json/wp/v2/users)"
$W core version; $W theme list --status=active --field=name
systemctl is-active nginx php8.3-fpm mariadb clinic@demo clinic@roshantalab clinic@baseri clinic@sayer | tr '\n' ' '; echo
ss -ltn | grep -c ':3306 ' | sed 's/^/mariadb listeners: /'; ss -ltn | grep ':3306 ' | awk '{print $4}'
free -m | sed -n 2p
