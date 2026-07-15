package main

import (
	"fmt"
	"log"
	"net/http"
)

func main() {
	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/plain")
		w.WriteHeader(http.StatusOK)
		fmt.Fprint(w, "OK\n")
	})

	log.Println("Starting HTTPS server on :8443")
	if err := http.ListenAndServeTLS(":8443", "/certs/server.crt", "/certs/server.key", nil); err != nil {
		log.Fatalf("Server failed: %v", err)
	}
}
