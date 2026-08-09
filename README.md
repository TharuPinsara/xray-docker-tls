# Instructions

## prerequisites - docker.io and docker-buildx

```bash
sudo apt-get update && sudo apt-get install -y docker.io docker-buildx
sudo usermod -aG docker $USER
```
point the domain to server ip before starting the container. Ports 80 and 443 must both be reachable from the internet — 80 is used briefly on first start (and on renewal) for Let's Encrypt's HTTP-01 challenge, 443 is where xray actually serves VLESS+WS+TLS.

## clone this repository to a vps

```bash
git clone https://github.com/iamtrazy/xray-docker-tls.git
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

## run the docker image with host port 80 and 443

```bash
docker run --name caddy_xray -p 80:80 -p 443:443 --restart unless-stopped -d caddy_xray:latest
```

On first start the container automatically issues a real Let's Encrypt certificate for your domain via acme.sh, then starts xray directly on port 443 — no Caddy involved. Watch it come up with:

```bash
docker logs -f caddy_xray
```

Certificates are re-checked daily and renewed automatically within 30 days of expiry; xray picks up renewed certs without a restart.

## how requests are routed

xray terminates TLS itself on `:443` and inspects the path:
- requests to `/iamtrazy` are real VLESS traffic, routed internally to the actual proxy listener
- everything else falls back to a small decoy webpage (`index.html`, served on an internal port), so a probe hitting your domain over HTTPS just sees an ordinary website

## sample vless

```
vless://$UUID@$DOMAIN:443/?type=ws&encryption=none&host=$DOMAIN&path=%2Fiamtrazy&security=tls&sni=$DOMAIN&fp=chrome&packetEncoding=xudp#CDN
```

replace $DOMAIN and $UUID with your Domain and UUID.

`allowInsecure` should stay **off** — a valid Let's Encrypt cert is issued automatically, so there's nothing to bypass. Only enable it if you're deliberately testing against a self-signed cert or a mismatched SNI, understanding it removes protection against MITM attacks.

## rebuilding after changing .env

The container reads `.env` at **startup**, not at build time, so changing `DOMAIN` or `UUID` only requires a restart, not a rebuild:

```bash
docker restart caddy_xray
```
