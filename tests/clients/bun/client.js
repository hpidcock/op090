// Bun HTTPS client.
//
// Bun uses BoringSSL (Google's OpenSSL fork). On Linux, Bun calls
// SSL_CTX_set_default_verify_paths() for root CA loading, which honours
// SSL_CERT_FILE — so this test is expected to PASS.
//
// Bun supports top-level await natively.

try {
  const res = await fetch("https://testserver:8443/");
  const body = await res.text();
  process.stdout.write(`status: ${res.status}\n`);
  process.stdout.write(`body: ${body}`);
  process.exit(res.ok ? 0 : 1);
} catch (e) {
  process.stderr.write(`error: ${e?.message ?? e}\n`);
  process.exit(1);
}
