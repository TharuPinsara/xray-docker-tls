#!/bin/sh
source /root/.env

if [ -z "$DOMAIN" ]; then
  echo "DOMAIN is not set in .env file"
  exit 1
fi

if [ -z "$UUID" ]; then
  echo "UUID is not set in .env file"
  exit 1
fi

sed -i "s/\$DOMAIN/$DOMAIN/g; s/\$UUID/$UUID/g" /etc/xray/config.json
echo "Substituted DOMAIN and UUID into /etc/xray/config.json"
