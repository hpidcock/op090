#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CERTS_DIR="$SCRIPT_DIR/certs"

mkdir -p "$CERTS_DIR"

echo "Generating CA key and certificate..."
openssl genrsa -out "$CERTS_DIR/ca.key" 2048 2>/dev/null
openssl req -new -x509 -days 3650 \
  -key "$CERTS_DIR/ca.key" \
  -out "$CERTS_DIR/ca.pem" \
  -subj "/CN=OP090 Test CA" \
  -addext "basicConstraints=critical,CA:TRUE" \
  2>/dev/null

echo "Generating server key and CSR..."
openssl genrsa -out "$CERTS_DIR/server.key" 2048 2>/dev/null
openssl req -new \
  -key "$CERTS_DIR/server.key" \
  -out "$CERTS_DIR/server.csr" \
  -subj "/CN=testserver" \
  2>/dev/null

echo "Signing server certificate with CA..."
cat > "$CERTS_DIR/server_ext.cnf" <<'EOF'
subjectAltName=DNS:testserver,DNS:localhost,IP:127.0.0.1
EOF

openssl x509 -req \
  -in "$CERTS_DIR/server.csr" \
  -CA "$CERTS_DIR/ca.pem" \
  -CAkey "$CERTS_DIR/ca.key" \
  -CAcreateserial \
  -out "$CERTS_DIR/server.crt" \
  -days 3650 \
  -extfile "$CERTS_DIR/server_ext.cnf" \
  2>/dev/null

echo "Certificates generated:"
echo "  CA cert:     $CERTS_DIR/ca.pem"
echo "  Server cert: $CERTS_DIR/server.crt"
echo "  Server key:  $CERTS_DIR/server.key"
