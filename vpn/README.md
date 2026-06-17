# Brazilian VPN Service

A WireGuard-based VPN that routes Brazilian traffic through a server in Brazil,
letting you watch Globoplay, SporTV, GloboNews, and other geo-restricted Brazilian
content from anywhere in Europe.

## Architecture

```
[Your machine in Europe]
        |
        | WireGuard tunnel (UDP 51820)
        |
[VPS in Brazil]  ──► Brazilian internet
```

Traffic is split-tunnelled by default: only requests to Brazilian IP ranges go
through the VPN. Everything else (Google, Netflix EU, etc.) continues to use your
local connection at full European speed.

## Prerequisites

1. **A VPS in Brazil** — any provider with a São Paulo (or Brazilian) region works:
   - [DigitalOcean](https://www.digitalocean.com/) — São Paulo (sao1)
   - [Vultr](https://www.vultr.com/) — São Paulo
   - [Linode/Akamai](https://www.linode.com/) — São Paulo
   - AWS `sa-east-1` (São Paulo)

   A $6/month plan (1 vCPU, 1 GB RAM) is more than enough for streaming.

2. **Ubuntu 20.04/22.04 or Debian 11/12** on the VPS (recommended).

3. **WireGuard** on your European machine (Linux, macOS, or Windows with the
   WireGuard app).

## Quick Setup

### Step 1 — Generate keys (on your local machine)

```bash
# Install wireguard-tools if needed: apt install wireguard-tools  OR  brew install wireguard-tools
bash vpn/scripts/generate-keys.sh ./keys
```

This creates `./keys/` with four files. Note the four key values printed at the end.

### Step 2 — Set up the server (on your Brazilian VPS)

SSH into your VPS, clone the repo (or copy the `vpn/` folder), then:

```bash
sudo bash vpn/server/setup.sh <CLIENT_PUBLIC_KEY>
```

Replace `<CLIENT_PUBLIC_KEY>` with the `client_public.key` value from Step 1.

The script prints a **server public key** — copy it.

### Step 3 — Set up the client (on your European machine)

```bash
# Split tunnel (recommended) — only Brazilian sites go through VPN
sudo bash vpn/client/setup.sh <SERVER_PUBLIC_KEY> <SERVER_VPS_IP>

# Full tunnel — ALL traffic routes through Brazil
sudo bash vpn/client/setup.sh <SERVER_PUBLIC_KEY> <SERVER_VPS_IP> --full-tunnel
```

Replace:
- `<SERVER_PUBLIC_KEY>` — printed in Step 2
- `<SERVER_VPS_IP>` — the public IP of your Brazilian VPS

### Step 4 — Done

Open a browser and visit [globoplay.globo.com](https://globoplay.globo.com). It should
now see a Brazilian IP and let you in.

## Management

```bash
# Check status and see connected peers
sudo bash vpn/scripts/manage.sh status

# Start / stop / restart
sudo bash vpn/scripts/manage.sh start
sudo bash vpn/scripts/manage.sh stop
sudo bash vpn/scripts/manage.sh restart

# Verify Brazilian traffic routes through the VPN
sudo bash vpn/scripts/manage.sh test-br

# View logs
sudo bash vpn/scripts/manage.sh logs
```

## Adding More Clients

Each additional device needs its own key pair. On the new device, repeat Step 3,
then add a new `[Peer]` block to `/etc/wireguard/wg0.conf` on the server:

```ini
[Peer]
PublicKey = <NEW_CLIENT_PUBLIC_KEY>
AllowedIPs = 10.8.0.3/32   # increment the last octet for each client
```

Reload without dropping connections:
```bash
sudo wg syncconf wg0 <(wg-quick strip wg0)
```

## Firewall (VPS)

Make sure UDP port 51820 is open on your VPS firewall:

```bash
# UFW
sudo ufw allow 51820/udp

# AWS Security Group / DigitalOcean Firewall — add inbound UDP 51820 in the panel
```

## Troubleshooting

| Problem | Fix |
|---|---|
| No handshake on `wg show` | Check that UDP 51820 is open on the VPS firewall |
| Brazilian site still blocked | Try full-tunnel mode; some sites use Cloudflare IPs not in the CIDR list |
| Slow streaming | Choose a VPS with low latency to your EU location (Frankfurt → São Paulo ≈ 200 ms) |
| `wg-quick` not found | Install `wireguard-tools` package |
