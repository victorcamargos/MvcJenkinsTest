#!/bin/bash
# Run this script on your Brazilian VPS (Ubuntu 20.04/22.04 or Debian 11/12).
# Usage: sudo bash setup.sh <CLIENT_PUBLIC_KEY>
set -euo pipefail

CLIENT_PUBLIC_KEY="${1:-}"
if [[ -z "$CLIENT_PUBLIC_KEY" ]]; then
  echo "Usage: sudo bash setup.sh <CLIENT_PUBLIC_KEY>"
  echo "  Generate keys first with: bash ../scripts/generate-keys.sh"
  exit 1
fi

VPN_SUBNET="10.8.0.0/24"
SERVER_VPN_IP="10.8.0.1"
CLIENT_VPN_IP="10.8.0.2"
VPN_PORT="51820"
WG_IFACE="wg0"

echo "==> Installing WireGuard..."
apt-get update -qq
apt-get install -y wireguard iptables

echo "==> Enabling IP forwarding..."
sed -i 's/#net.ipv4.ip_forward=1/net.ipv4.ip_forward=1/' /etc/sysctl.conf
sysctl -p

echo "==> Generating server keys..."
mkdir -p /etc/wireguard
chmod 700 /etc/wireguard
SERVER_PRIVATE=$(wg genkey)
SERVER_PUBLIC=$(echo "$SERVER_PRIVATE" | wg pubkey)

# Detect the main network interface for NAT
MAIN_IFACE=$(ip route | awk '/^default/ {print $5; exit}')

echo "==> Writing /etc/wireguard/${WG_IFACE}.conf..."
cat > /etc/wireguard/${WG_IFACE}.conf <<EOF
[Interface]
Address = ${SERVER_VPN_IP}/24
ListenPort = ${VPN_PORT}
PrivateKey = ${SERVER_PRIVATE}

# NAT: forward VPN traffic out through the main interface
PostUp   = iptables -t nat -A POSTROUTING -s ${VPN_SUBNET} -o ${MAIN_IFACE} -j MASQUERADE
PostDown = iptables -t nat -D POSTROUTING -s ${VPN_SUBNET} -o ${MAIN_IFACE} -j MASQUERADE

[Peer]
# European client
PublicKey = ${CLIENT_PUBLIC_KEY}
AllowedIPs = ${CLIENT_VPN_IP}/32
EOF

chmod 600 /etc/wireguard/${WG_IFACE}.conf

echo "==> Starting WireGuard..."
systemctl enable --now wg-quick@${WG_IFACE}

echo ""
echo "=========================================="
echo "Server setup complete!"
echo "  Server public key : ${SERVER_PUBLIC}"
echo "  Server VPN IP     : ${SERVER_VPN_IP}"
echo "  Listen port       : ${VPN_PORT}"
echo "  Client VPN IP     : ${CLIENT_VPN_IP}"
echo ""
echo "Copy the server public key above and use it when running client/setup.sh"
echo "=========================================="
