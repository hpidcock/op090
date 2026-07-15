/*
 * C client using OpenSSL.
 *
 * SSL_CTX_set_default_verify_paths() reads the SSL_CERT_FILE and
 * SSL_CERT_DIR environment variables, making it the standard way for
 * OpenSSL-based programs to consume a custom CA bundle.
 */
#include <stdio.h>
#include <string.h>
#include <openssl/ssl.h>
#include <openssl/err.h>
#include <openssl/bio.h>
#include <openssl/x509.h>

int main(void) {
    /* Create TLS client context */
    SSL_CTX *ctx = SSL_CTX_new(TLS_client_method());
    if (!ctx) {
        fprintf(stderr, "Failed to create SSL context\n");
        ERR_print_errors_fp(stderr);
        return 1;
    }

    /*
     * Load default CA locations. On OpenSSL this checks the environment
     * variables SSL_CERT_FILE and SSL_CERT_DIR before falling back to the
     * compiled-in default paths.
     */
    if (!SSL_CTX_set_default_verify_paths(ctx)) {
        fprintf(stderr, "SSL_CTX_set_default_verify_paths failed\n");
        ERR_print_errors_fp(stderr);
        SSL_CTX_free(ctx);
        return 1;
    }

    SSL_CTX_set_verify(ctx, SSL_VERIFY_PEER, NULL);

    /* Connect via OpenSSL BIO abstraction */
    BIO *bio = BIO_new_ssl_connect(ctx);
    if (!bio) {
        fprintf(stderr, "BIO_new_ssl_connect failed\n");
        ERR_print_errors_fp(stderr);
        SSL_CTX_free(ctx);
        return 1;
    }

    BIO_set_conn_hostname(bio, "testserver:8443");

    SSL *ssl = NULL;
    BIO_get_ssl(bio, &ssl);
    /* Enable SNI so the server can present the right certificate */
    SSL_set_tlsext_host_name(ssl, "testserver");

    if (BIO_do_connect(bio) <= 0) {
        fprintf(stderr, "TCP connect failed\n");
        ERR_print_errors_fp(stderr);
        BIO_free_all(bio);
        SSL_CTX_free(ctx);
        return 1;
    }

    if (BIO_do_handshake(bio) <= 0) {
        fprintf(stderr, "TLS handshake failed\n");
        ERR_print_errors_fp(stderr);
        BIO_free_all(bio);
        SSL_CTX_free(ctx);
        return 1;
    }

    /* Confirm the certificate was accepted */
    long result = SSL_get_verify_result(ssl);
    if (result != X509_V_OK) {
        fprintf(stderr, "Certificate verification failed: %s\n",
                X509_verify_cert_error_string(result));
        BIO_free_all(bio);
        SSL_CTX_free(ctx);
        return 1;
    }

    /* Send a minimal HTTP/1.0 request */
    const char *req = "GET / HTTP/1.0\r\nHost: testserver\r\n\r\n";
    BIO_write(bio, req, (int)strlen(req));

    /* Read and print the response */
    char buf[4096];
    int n;
    int got_ok = 0;
    while ((n = BIO_read(bio, buf, (int)sizeof(buf) - 1)) > 0) {
        buf[n] = '\0';
        printf("%s", buf);
        if (strstr(buf, "200") != NULL) got_ok = 1;
    }
    printf("\n");

    BIO_free_all(bio);
    SSL_CTX_free(ctx);
    return got_ok ? 0 : 1;
}
