#!/bin/sh
# Start Envoy in the background.
envoy -c /etc/envoy/envoy.yaml --log-level warning &

i=0
while [ "$i" -lt 30 ]; do
    out=$(curl --silent --fail --max-time 3 http://localhost:8080/ 2>/dev/null) && {
        printf '%s\n' "$out"
        echo 'envoy-proxy: OK'
        exit 0
    }
    i=$((i + 1))
    sleep 1
done

echo 'error: envoy proxy did not respond in 30 s' >&2
exit 1
