#!/bin/sh

/root/env.sh
/root/certs.sh

# Decoy webpage on 8080 — the outer VLESS/TLS fallback (config.json)
# routes any request that isn't real VLESS-WS traffic here, so a probe
# hitting your domain over HTTPS just sees an ordinary website.
nohup /usr/sbin/httpd -f -p 8080 -h /usr/share/www > /dev/null 2>&1 &

# Re-check the cert once a day; acme.sh only actually renews within
# 30 days of expiry, this just triggers that check periodically.
( while true; do sleep 86400; /root/certs.sh; done ) &

exec /usr/bin/xray run -c /etc/xray/config.json
