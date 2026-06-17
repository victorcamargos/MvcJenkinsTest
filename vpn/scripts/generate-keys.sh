#!/bin/bash
# Generates a WireGuard key pair and prints server + client configs snippets.
set -euo pipefail

which wg >/dev/null 2>&1 || { echo "WireGuard (wg) not found. Install wireguard-tools first."; exit 1; }

OUTPUT_DIR="${1:-./keys}"
mkdir -p "$OUTPUT_DIR"

echo "Generating server key pair..."
wg genkey | tee "$OUTPUT_DIR/server_private.key" | wg pubkey > "$OUTPUT_DIR/server_public.key"

echo "Generating client key pair..."
wg genkey | tee "$OUTPUT_DIR/client_private.key" | wg pubkey > "$OUTPUT_DIR/client_public.key"

chmod 600 "$OUTPUT_DIR/server_private.key" "$OUTPUT_DIR/client_private.key"

echo ""
echo "Keys saved to $OUTPUT_DIR/"
echo "  server_private.key  server_public.key"
echo "  client_private.key  client_public.key"
echo ""
echo "SERVER_PRIVATE : $(cat "$OUTPUT_DIR/server_private.key")"
echo "SERVER_PUBLIC  : $(cat "$OUTPUT_DIR/server_public.key")"
echo "CLIENT_PRIVATE : $(cat "$OUTPUT_DIR/client_private.key")"
echo "CLIENT_PUBLIC  : $(cat "$OUTPUT_DIR/client_public.key")"
