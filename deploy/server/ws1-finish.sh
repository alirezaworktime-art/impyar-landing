#!/bin/bash
# ws1-finish: the rest of ws1-install.sh after WordPress itself was installed (the first run stopped at the permalink step)
set -euo pipefail
ROOT=/var/www/impyar
WEB=$ROOT/public
WPU=impyarwp
W="sudo -u $WPU -H env HOME=$ROOT php /usr/local/bin/wp --path=$WEB"
$W core is-installed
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
