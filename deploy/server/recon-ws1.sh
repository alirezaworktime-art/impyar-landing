#!/bin/bash
# read-only check before installing WordPress
. /etc/os-release; echo "os: $PRETTY_NAME"
echo "mem:"; free -m | sed -n 2,3p
echo "disk:"; df -h / | tail -1
echo "php: $(command -v php || echo none) $(php -v 2>/dev/null | head -1)"
ls /run/php 2>/dev/null
echo "db: $(command -v mariadb mysql 2>/dev/null | tr '\n' ' ')"
systemctl is-active mariadb mysql 2>/dev/null | tr '\n' ' '; echo
echo "wp-cli: $(command -v wp || echo none)"
echo "nginx: $(nginx -v 2>&1)"
for u in https://wordpress.org/latest.tar.gz https://fa.wordpress.org/latest-fa_IR.tar.gz https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar; do
  echo "reach $u: $(curl -sI -m 12 -o /dev/null -w '%{http_code}' "$u")"
done
echo "apt php candidates:"; apt-cache policy php-fpm mariadb-server 2>/dev/null | grep -E '^[a-z]|Candidate'
echo "listening:"; ss -ltnp 2>/dev/null | awk 'NR>1{print $4, $6}' | sort -u | head -30
ls /etc/nginx/sites-enabled
