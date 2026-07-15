#!/usr/bin/env bash
# run-tests.sh — build all images, start the HTTPS test server, and run each
# client against it with SSL_CERT_FILE pointing to the custom CA cert bundle.
#
# Each client's exit code records whether the target respects SSL_CERT_FILE:
#   0 (PASS) — TLS connection verified via SSL_CERT_FILE CA.
#   non-0 (FAIL) — certificate verification failed or connection error.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CERTS_DIR="$SCRIPT_DIR/certs"
NETWORK="op090-test-net"
SERVER_CTR="op090-server"
IMG="op090"

# --------------------------------------------------------------------------- #
# Helpers
# --------------------------------------------------------------------------- #
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS=0
FAIL=0
declare -a SUMMARY=()

log()  { echo "$*"; }
info() { echo -e "${YELLOW}$*${NC}"; }
ok()   { echo -e "${GREEN}  ✓ PASS${NC}: $1"; }
fail() { echo -e "${RED}  ✗ FAIL${NC}: $1"; }

record_result() {
    local name="$1" rc="$2"
    if [ "$rc" -eq 0 ]; then
        PASS=$((PASS + 1))
        SUMMARY+=("PASS $name")
        ok "$name"
    else
        FAIL=$((FAIL + 1))
        SUMMARY+=("FAIL $name")
        fail "$name"
    fi
}

# --------------------------------------------------------------------------- #
# Cleanup
# --------------------------------------------------------------------------- #
cleanup() {
    log ""
    info "=== Cleaning up ==="
    podman stop "$SERVER_CTR" 2>/dev/null || true
    podman rm   "$SERVER_CTR" 2>/dev/null || true
    podman network rm "$NETWORK" 2>/dev/null || true
}
trap cleanup EXIT

# --------------------------------------------------------------------------- #
# 1. Generate certificates
# --------------------------------------------------------------------------- #
info "=== Generating certificates ==="
bash "$SCRIPT_DIR/gen-certs.sh"

# --------------------------------------------------------------------------- #
# 2. Network
# --------------------------------------------------------------------------- #
info ""
info "=== Creating podman network: $NETWORK ==="
podman network rm "$NETWORK" 2>/dev/null || true
podman network create "$NETWORK"

# --------------------------------------------------------------------------- #
# 3. Build images
# --------------------------------------------------------------------------- #
info ""
info "=== Building container images ==="

build() {
    local tag="$1" ctx="$2"
    log "  building ${IMG}-${tag} …"
    podman build --quiet -t "${IMG}-${tag}" "${ctx}"
}

build server             "$SCRIPT_DIR/server"
build c-openssl          "$SCRIPT_DIR/clients/c-openssl"
build go-cgo             "$SCRIPT_DIR/clients/go-cgo"
build go-nocgo           "$SCRIPT_DIR/clients/go-nocgo"
build python3            "$SCRIPT_DIR/clients/python3"
build ruby               "$SCRIPT_DIR/clients/ruby"
build rust-rustls        "$SCRIPT_DIR/clients/rust-rustls"
build curl               "$SCRIPT_DIR/clients/curl"
build wget-ubuntu        "$SCRIPT_DIR/clients/wget-ubuntu"
build wget-alpine        "$SCRIPT_DIR/clients/wget-alpine"
build zig                "$SCRIPT_DIR/clients/zig"
build java               "$SCRIPT_DIR/clients/java"
build mono               "$SCRIPT_DIR/clients/mono"
build perl               "$SCRIPT_DIR/clients/perl"
build zig-0.16           "$SCRIPT_DIR/clients/zig-0.16"
build nodejs             "$SCRIPT_DIR/clients/nodejs"
build bun                "$SCRIPT_DIR/clients/bun"
build deno               "$SCRIPT_DIR/clients/deno"
build cpp-boost          "$SCRIPT_DIR/clients/cpp-boost"
build nginx-proxy        "$SCRIPT_DIR/clients/nginx-proxy"
build apache-proxy       "$SCRIPT_DIR/clients/apache-proxy"
build envoy-proxy        "$SCRIPT_DIR/clients/envoy-proxy"

# --------------------------------------------------------------------------- #
# 4. Start the TLS test server
# --------------------------------------------------------------------------- #
info ""
info "=== Starting HTTPS test server ==="
podman rm -f "$SERVER_CTR" 2>/dev/null || true
podman run -d \
    --name "$SERVER_CTR" \
    --network "$NETWORK" \
    --network-alias testserver \
    -v "${CERTS_DIR}:/certs:ro" \
    "${IMG}-server"

# Wait until the server is ready to accept TCP connections.
log "Waiting for server on port 8443 …"
READY=0
for i in $(seq 1 30); do
    if podman run --rm --network "$NETWORK" \
           --timeout 2 \
           alpine:latest sh -c \
           'nc -z testserver 8443' 2>/dev/null; then
        READY=1
        break
    fi
    sleep 1
done

if [ "$READY" -eq 0 ]; then
    echo "ERROR: test server did not become ready in 30 s" >&2
    exit 1
fi
log "Server is ready."

# --------------------------------------------------------------------------- #
# 5. Run client tests
# --------------------------------------------------------------------------- #
info ""
info "=== Running client tests ==="

run_client() {
    local name="$1" image="${IMG}-$1"
    log ""
    log "--- $name ---"
    set +e
    podman run --rm \
        --network "$NETWORK" \
        -v "${CERTS_DIR}:/certs:ro" \
        -e "SSL_CERT_FILE=/certs/ca.pem" \
        --timeout 45 \
        "$image"
    local rc=$?
    set -e
    record_result "$name" "$rc"
}

run_client c-openssl
run_client go-cgo
run_client go-nocgo
run_client python3
run_client ruby
run_client rust-rustls
run_client curl
run_client wget-ubuntu
run_client wget-alpine
run_client zig
run_client java
run_client mono
run_client perl
run_client zig-0.16
run_client nodejs
run_client bun
run_client deno
run_client cpp-boost
run_client nginx-proxy
run_client apache-proxy
run_client envoy-proxy

# --------------------------------------------------------------------------- #
# 6. Summary
# --------------------------------------------------------------------------- #
log ""
info "=== Results Summary ==="
for entry in "${SUMMARY[@]}"; do
    status="${entry%% *}"
    name="${entry#* }"
    if [ "$status" = "PASS" ]; then
        echo -e "  ${GREEN}✓${NC} $name"
    else
        echo -e "  ${RED}✗${NC} $name"
    fi
done
log ""
log "Passed: $PASS  Failed: $FAIL  Total: $((PASS + FAIL))"
log ""

if [ "$FAIL" -gt 0 ]; then
    info "Note: FAILs indicate the runtime does not honour SSL_CERT_FILE."
    info "This is expected for Node.js, Deno, Java, Mono, and both Zig versions."
fi

[ "$FAIL" -eq 0 ]
