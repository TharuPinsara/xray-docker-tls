#!/bin/sh
set -e
source /root/.env

ACME="/root/.acme.sh/acme.sh"
CERT_DIR="/etc/xray/certs"
mkdir -p "$CERT_DIR"

if [ -z "$DOMAIN" ]; then
  echo "DOMAIN is not set in .env file"
  exit 1
fi

if [ ! -f "$CERT_DIR/$DOMAIN.crt" ]; then
  echo "No existing certificate found for $DOMAIN, issuing a new one via Let's Encrypt..."
  # --standalone spins up a temporary listener on port 80 to answer the
  # HTTP-01 challenge. Port 80 must be free and published (-p 80:80) when
  # you run the container, or this step will fail.
  "$ACME" --issue -d "$DOMAIN" --standalone --httpport 80 --keylength ec-256
else
  echo "Certificate for $DOMAIN already exists, checking whether it needs renewal..."
  "$ACME" --cron --home /root/.acme.sh || true
fi

# Install (copy) the cert to the path xray.config.json expects.
# Xray watches certificateFile/keyFile and reloads them automatically on
# change, so no restart or reload hook is required.
"$ACME" --install-cert -d "$DOMAIN" --ecc \
  --fullchain-file "$CERT_DIR/$DOMAIN.crt" \
  --key-file "$CERT_DIR/$DOMAIN.key"

echo "Certificate ready at $CERT_DIR/$DOMAIN.crt"
