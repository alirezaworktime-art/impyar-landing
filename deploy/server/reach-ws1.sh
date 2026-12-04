#!/bin/bash
# read-only: which free-photo sites the server can reach, and how the certificate renews
for u in https://unsplash.com/ https://images.unsplash.com/ https://www.pexels.com/ https://images.pexels.com/ https://pixabay.com/ https://upload.wikimedia.org/ https://commons.wikimedia.org/; do
  echo "reach $u: $(curl -sIL -m 12 -A 'Mozilla/5.0' -o /dev/null -w '%{http_code}' "$u")"
done
bash /root/ws1-check.sh
