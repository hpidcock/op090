'use strict';
// Node.js HTTPS client using the built-in node:https module.
//
// Node.js bundles a snapshot of the Mozilla CA store compiled into the binary.
// It does NOT read SSL_CERT_FILE natively — this test is expected to FAIL.
//
// Node idiomatic alternatives:
//   NODE_EXTRA_CA_CERTS=/certs/ca.pem  — appends PEM certs to the bundled store (no flag needed)
//   NODE_USE_SYSTEM_CA=1               — include OS trust store (Node >= 22.19)
//   node --use-openssl-ca              — switch to OpenSSL's store; then SSL_CERT_FILE works

const https = require('node:https');

const req = https.request(
  {
    hostname: 'testserver',
    port: 8443,
    path: '/',
    method: 'GET',
  },
  (res) => {
    let body = '';
    res.setEncoding('utf8');
    res.on('data', (chunk) => { body += chunk; });
    res.on('end', () => {
      process.stdout.write(`status: ${res.statusCode}\n`);
      process.stdout.write(`body: ${body}`);
      process.exit(res.statusCode === 200 ? 0 : 1);
    });
  }
);

req.on('error', (e) => {
  process.stderr.write(`error: ${e.message}\n`);
  process.exit(1);
});

req.end();
