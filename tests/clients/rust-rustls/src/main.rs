// Rust TLS client using rustls + rustls-native-certs.
//
// rustls-native-certs on Unix checks SSL_CERT_FILE first, then falls back
// to the well-known system CA bundle paths (/etc/ssl/certs/…, etc.).
// This test exercises that behaviour without any OpenSSL dependency.

use std::io::{Read, Write};
use std::net::TcpStream;
use std::sync::Arc;

use rustls::pki_types::ServerName;

fn main() {
    // Load root certificates via rustls-native-certs.
    // On Unix: respects SSL_CERT_FILE / SSL_CERT_DIR, then system paths.
    // rustls-native-certs 0.7 returns Result<Vec<CertificateDer>, io::Error>.
    let native_certs = match rustls_native_certs::load_native_certs() {
        Ok(certs) => certs,
        Err(e) => {
            eprintln!("error: could not load native certs: {e}");
            std::process::exit(1);
        }
    };

    let mut root_store = rustls::RootCertStore::empty();
    for cert in native_certs {
        if let Err(e) = root_store.add(cert) {
            eprintln!("warning: could not add cert: {e}");
        }
    }

    if root_store.is_empty() {
        eprintln!("error: no root certificates loaded");
        std::process::exit(1);
    }

    let config = rustls::ClientConfig::builder()
        .with_root_certificates(root_store)
        .with_no_client_auth();

    let server_name: ServerName<'static> = ServerName::try_from("testserver")
        .expect("valid server name");

    let mut conn = rustls::ClientConnection::new(Arc::new(config), server_name)
        .expect("create TLS connection");
    let mut sock = TcpStream::connect("testserver:8443").expect("TCP connect");
    let mut tls = rustls::Stream::new(&mut conn, &mut sock);

    tls.write_all(b"GET / HTTP/1.0\r\nHost: testserver\r\n\r\n")
        .expect("write request");

    let mut buf = Vec::new();
    match tls.read_to_end(&mut buf) {
        Ok(_) => {}
        // A clean EOF from the server is normal for HTTP/1.0.
        Err(e) if e.kind() == std::io::ErrorKind::UnexpectedEof => {}
        Err(e) => {
            eprintln!("error reading response: {e}");
            std::process::exit(1);
        }
    }

    let response = String::from_utf8_lossy(&buf);
    print!("{response}");

    if response.contains("200 OK") {
        std::process::exit(0);
    } else {
        eprintln!("error: unexpected response (no '200 OK')");
        std::process::exit(1);
    }
}
