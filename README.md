# Instructions

Xray directly terminates TLS on port 443 (no reverse proxy in front). A
built-in fallback routes real VLESS-WS traffic internally, and sends any
other request to a decoy webpage, so the server still looks like an
ordinary website to anyone probing it.

## prerequisites - docker.io and docker-buildx

```bash
sudo apt-get update && sudo apt-get install -y docker.io docker-buildx
sudo usermod -aG docker $USER
```
Point the domain to the server's IP *before* starting the container —
certificate issuance happens automatically on first start and needs
DNS to already resolve correctly.

## clone this repository to a vps

```bash
git clone https://github.com/TharuPinsara/xray-docker-tls.git
```

## edit and change the $DOMAIN and $UUID in the .env file

```bash
nano xray-docker-tls/.env
```

## build the docker image using docker buildx

```bash
cd xray-docker-tls
docker buildx build -t caddy_xray . --load
```
`--load` is required so the built image is actually usable by `docker run`.

## run the docker image with host port 80 and 443

```bash
docker run --name caddy_xray -p 80:80 -p 443:443 --restart unless-stopped -d caddy_xray:latest
```

Port 80 must stay published even after the initial certificate is
issued — it's used again automatically whenever the certificate comes
up for renewal.

## check the logs on first boot

```bash
docker logs -f caddy_xray
```
You should see acme.sh issue a certificate for your domain, then xray
start up. If issuance fails, it's almost always DNS not pointing at
this server yet, or port 80 blocked by a firewall.

## sample vless

```
vless://$UUID@$DOMAIN:443/?type=ws&encryption=none&host=$DOMAIN&path=%2FTharuPinsara&security=tls&sni=$DOMAIN&fp=chrome&packetEncoding=xudp#CDN
```

Replace `$DOMAIN` and `$UUID` with your real domain and UUID.
