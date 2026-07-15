// Deno HTTPS client.
//
// Deno uses rustls with Mozilla root CAs (webpki-roots) by default.
// It does NOT read SSL_CERT_FILE — this test is expected to FAIL.
//
// Deno idiomatic alternatives (without touching code):
//   DENO_CERT=/certs/ca.pem          load a PEM CA file globally
//   DENO_TLS_CA_STORE=system         use the OS trust store (rustls-native-certs,
//                                    which DOES read SSL_CERT_FILE on Unix)

try {
  const res = await fetch("https://testserver:8443/");
  const body = await res.text();
  console.log(`status: ${res.status}`);
  console.log(`body: ${body}`);
  Deno.exit(res.ok ? 0 : 1);
} catch (e) {
  console.error(`error: ${e instanceof Error ? e.message : e}`);
  Deno.exit(1);
}
