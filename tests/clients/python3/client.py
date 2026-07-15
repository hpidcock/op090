#!/usr/bin/env python3
"""
Python HTTPS client.

ssl.create_default_context() calls SSL_CTX_set_default_verify_paths()
internally via the OpenSSL/LibreSSL backend, which honours the
SSL_CERT_FILE environment variable.
"""
import ssl
import sys
import urllib.request


def main() -> int:
    # Default context triggers set_default_verify_paths() under the hood.
    ctx = ssl.create_default_context()

    try:
        with urllib.request.urlopen("https://testserver:8443/", context=ctx) as resp:
            body = resp.read().decode()
            print(f"status: {resp.status}")
            print(f"body: {body}", end="")
            return 0 if resp.status == 200 else 1
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1


sys.exit(main())
