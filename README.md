# Xray + TLS Docker Deployment

A self-hosted Xray (VLESS over WebSocket) deployment with automatic TLS
certificate management. Xray terminates TLS directly on port 443 — there is
no reverse proxy in front of it. A built-in fallback mechanism routes
genuine VLESS-WS traffic internally, while any other incoming request is
served a decoy webpage, so the server presents as an ordinary website to
anyone probing it.

## Architecture

- **TLS termination:** Handled natively by Xray on port 443
- **Traffic routing:** VLESS-WS requests are routed internally to the proxy
  service; all other requests fall back to a static decoy site
- **Certificate issuance:** Automated on container startup via `acme.sh`

## Prerequisites

Install Docker and the Buildx plugin:

```bash
sudo apt-get update && sudo apt-get install -y docker.io docker-buildx
sudo usermod -aG docker $USER
```

> Log out and back in (or start a new shell session) after this step so the
> group membership change takes effect.

**Important:** Point your domain's DNS `A`/`AAAA` record to the server's
public IP address *before* starting the container. Certificate issuance
happens automatically on first start and requires DNS to already resolve
correctly — if it doesn't, issuance will fail.

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/TharuPinsara/xray-docker-tls.git
cd xray-docker-tls
```

### 2. Configure environment variables

Edit the `.env` file and set your domain and UUID:

```bash
nano .env
```

Set `DOMAIN` to your fully qualified domain name and `UUID` to a unique
client identifier (e.g. generated with `uuidgen`).

### 3. Build the Docker image

```bash
docker buildx build -t caddy_xray . --load
```

The `--load` flag is required so the resulting image is available to the
local Docker daemon and can be used with `docker run`.

### 4. Run the container

```bash
docker run --name caddy_xray \
  -p 80:80 -p 443:443 \
  --restart unless-stopped \
  -d caddy_xray:latest
```

Port 80 must remain published permanently, not just during initial setup —
it is required each time the TLS certificate comes up for automatic
renewal.

### 5. Verify startup

```bash
docker logs -f caddy_xray
```

On a successful first boot, you should see `acme.sh` issue a certificate
for your domain, followed by Xray starting up. If certificate issuance
fails, the most common causes are:

- DNS not yet propagated / not pointing at this server
- Port 80 blocked by a firewall or security group

## Client Configuration

Use the following VLESS URI template, substituting your actual domain and
UUID:

```
vless://$UUID@$DOMAIN:443/?type=ws&encryption=none&host=$DOMAIN&path=%2FTharuPinsara&security=tls&sni=$DOMAIN&fp=chrome&packetEncoding=xudp#CDN
```

| Field | Description |
|---|---|
| `$UUID` | Client UUID configured in `.env` |
| `$DOMAIN` | Your domain name |
| `type=ws` | WebSocket transport |
| `security=tls` | TLS encryption |
| `path` | WebSocket path (must match server config) |
| `fp=chrome` | TLS fingerprint used for client hello |

## Maintenance

- **Renewal:** Certificate renewal is handled automatically by `acme.sh`
  inside the container as long as port 80 stays reachable.
- **Restarts:** The container is configured with `--restart unless-stopped`,
  so it will automatically restart on reboot or crash.
- **Logs:** Use `docker logs -f caddy_xray` at any time to monitor traffic
  handling and certificate status.
