# OP090 research

The goal of this project is to research and test the `SSL_CERT_FILE` env var for
common software to ensure it can be used by OP090 for configuration of TLS CA
certs.

## Running the tests

```sh
bash tests/run-tests.sh
```

Requires: `podman`, `openssl` on the host.

## Results

- ✓ c-openssl
- ✓ go-cgo
- ✓ go-nocgo
- ✓ python3
- ✓ ruby
- ✓ rust-rustls
- ✓ curl
- ✓ wget-ubuntu
- ✓ wget-alpine
- ✗ zig
- ✗ java
- ✗ mono
- ✓ perl
- ✗ zig-0.16
- ✗ nodejs
- ✓ bun
- ✗ deno
- ✓ cpp-boost
- ✗ nginx-proxy
- ✗ apache-proxy
- ✓ envoy-proxy
