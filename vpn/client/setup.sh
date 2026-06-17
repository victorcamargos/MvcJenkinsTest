#!/bin/bash
# Run this on your European machine (Ubuntu/Debian/Fedora/macOS).
# Usage: sudo bash setup.sh <SERVER_PUBLIC_KEY> <SERVER_PUBLIC_IP> [--full-tunnel]
#
# --full-tunnel  Routes ALL traffic through Brazil (default: Brazilian IPs only)
set -euo pipefail

SERVER_PUBLIC_KEY="${1:-}"
SERVER_PUBLIC_IP="${2:-}"
MODE="${3:-}"

if [[ -z "$SERVER_PUBLIC_KEY" || -z "$SERVER_PUBLIC_IP" ]]; then
  echo "Usage: sudo bash setup.sh <SERVER_PUBLIC_KEY> <SERVER_PUBLIC_IP> [--full-tunnel]"
  echo ""
  echo "  --full-tunnel  Send all internet traffic through Brazil"
  echo "                 (default: only Brazilian IP ranges go through VPN)"
  exit 1
fi

CLIENT_VPN_IP="10.8.0.2"
SERVER_VPN_IP="10.8.0.1"
VPN_PORT="51820"
WG_IFACE="wg0"

# Install WireGuard (works on Ubuntu/Debian; skip if already installed)
if ! command -v wg &>/dev/null; then
  echo "==> Installing WireGuard..."
  if command -v apt-get &>/dev/null; then
    apt-get update -qq && apt-get install -y wireguard
  elif command -v dnf &>/dev/null; then
    dnf install -y wireguard-tools
  elif command -v brew &>/dev/null; then
    brew install wireguard-tools
  else
    echo "Please install wireguard-tools manually for your OS."
    exit 1
  fi
fi

echo "==> Generating client keys..."
mkdir -p /etc/wireguard
chmod 700 /etc/wireguard
CLIENT_PRIVATE=$(wg genkey)
CLIENT_PUBLIC=$(echo "$CLIENT_PRIVATE" | wg pubkey)

# Brazilian IP ranges (LACNIC allocations for Brazil).
# This list covers major Brazilian ISPs and services like Globoplay, SporTV, GloboNews.
BRAZIL_CIDRS=(
  "177.0.0.0/8"
  "177.128.0.0/9"
  "179.192.0.0/10"
  "186.192.0.0/11"
  "186.208.0.0/12"
  "187.0.0.0/8"
  "189.0.0.0/8"
  "191.0.0.0/8"
  "200.128.0.0/9"
  "200.160.0.0/11"
  "201.0.0.0/8"
  "189.100.0.0/14"
  "138.121.0.0/16"
  "143.137.0.0/16"
  "170.80.0.0/13"
  "170.246.0.0/15"
)

if [[ "$MODE" == "--full-tunnel" ]]; then
  ALLOWED_IPS="0.0.0.0/0"
  echo "==> Mode: FULL TUNNEL (all traffic through Brazil)"
else
  ALLOWED_IPS=$(IFS=,; echo "${BRAZIL_CIDRS[*]}")
  # Also route the VPN server itself
  ALLOWED_IPS="${SERVER_VPN_IP}/32,${ALLOWED_IPS}"
  echo "==> Mode: SPLIT TUNNEL (only Brazilian IPs through VPN)"
fi

echo "==> Writing /etc/wireguard/${WG_IFACE}.conf..."
cat > /etc/wireguard/${WG_IFACE}.conf <<EOF
[Interface]
Address = ${CLIENT_VPN_IP}/24
PrivateKey = ${CLIENT_PRIVATE}
DNS = 8.8.8.8, 1.1.1.1

[Peer]
PublicKey = ${SERVER_PUBLIC_KEY}
Endpoint = ${SERVER_PUBLIC_IP}:${VPN_PORT}
AllowedIPs = ${ALLOWED_IPS}
PersistentKeepalive = 25
EOF

chmod 600 /etc/wireguard/${WG_IFACE}.conf

echo "==> Starting WireGuard..."
if command -v systemctl &>/dev/null; then
  systemctl enable --now wg-quick@${WG_IFACE}
else
  wg-quick up ${WG_IFACE}
fi

echo ""
echo "=========================================="
echo "Client setup complete!"
echo "  Your client public key: ${CLIENT_PUBLIC}"
echo ""
echo "ACTION REQUIRED: add this peer to your server's wg0.conf:"
echo ""
echo "  [Peer]"
echo "  PublicKey = ${CLIENT_PUBLIC}"
echo "  AllowedIPs = ${CLIENT_VPN_IP}/32"
echo ""
echo "Then reload the server with:  sudo wg syncconf wg0 <(wg-quick strip wg0)"
echo "=========================================="
