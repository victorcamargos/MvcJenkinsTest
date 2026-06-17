#!/bin/bash
# Quick management helper — run on either server or client.
set -euo pipefail

WG_IFACE="wg0"

usage() {
  echo "Usage: sudo bash manage.sh <command>"
  echo ""
  echo "Commands:"
  echo "  status    Show WireGuard status and connected peers"
  echo "  start     Start the VPN"
  echo "  stop      Stop the VPN"
  echo "  restart   Restart the VPN"
  echo "  logs      Show recent WireGuard logs"
  echo "  test-br   Test that Brazilian IPs route through the VPN"
}

case "${1:-}" in
  status)
    wg show ${WG_IFACE}
    ;;
  start)
    systemctl start wg-quick@${WG_IFACE}
    echo "VPN started."
    ;;
  stop)
    systemctl stop wg-quick@${WG_IFACE}
    echo "VPN stopped."
    ;;
  restart)
    systemctl restart wg-quick@${WG_IFACE}
    echo "VPN restarted."
    ;;
  logs)
    journalctl -u wg-quick@${WG_IFACE} -n 50 --no-pager
    ;;
  test-br)
    echo "Testing route to a Brazilian IP (Globo CDN 177.79.0.1)..."
    if traceroute -m 5 177.79.0.1 2>/dev/null | grep -q "10.8.0.1"; then
      echo "  Traffic is routing through the VPN (10.8.0.1 seen in path)."
    else
      echo "  Could not confirm VPN routing. Run 'wg show wg0' to check peer handshake."
    fi
    echo ""
    echo "Checking current public IP as seen from Brazil..."
    curl -s --interface ${WG_IFACE} https://api.ipify.org 2>/dev/null && echo "" || \
      echo "  (interface binding not supported on this curl build — use full-tunnel mode to test)"
    ;;
  *)
    usage
    exit 1
    ;;
esac
