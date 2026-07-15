// Go HTTPS client with CGO_ENABLED=0 (pure-Go binary).
//
// crypto/x509 on Linux checks SSL_CERT_FILE (and SSL_CERT_DIR) before
// scanning the well-known system paths. This behaviour is present in both
// the pure-Go and CGO code paths on Linux.
package main

import (
	"fmt"
	"io"
	"net/http"
	"os"
)

func main() {
	resp, err := http.Get("https://testserver:8443/")
	if err != nil {
		fmt.Fprintf(os.Stderr, "request failed: %v\n", err)
		os.Exit(1)
	}
	defer resp.Body.Close()

	body, _ := io.ReadAll(resp.Body)
	fmt.Printf("status: %d\nbody: %s\n", resp.StatusCode, body)

	if resp.StatusCode != http.StatusOK {
		os.Exit(1)
	}
}
