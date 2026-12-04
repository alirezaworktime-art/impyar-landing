#!/bin/bash
# read-only: how the certificate renews, and the current root vhost
grep -E "authenticator|webroot|installer" /etc/letsencrypt/renewal/impyar.ir.conf 2>/dev/null
echo ---; cat /etc/nginx/sites-available/impyar-root
echo ---; grep -n "include\|limit_req" /etc/nginx/nginx.conf | head; ls /etc/nginx/snippets
systemctl list-timers 2>/dev/null | grep -i -E "certbot|acme" ; ls /root/.acme.sh 2>/dev/null | head -3
