#!/bin/sh
# Start nginx (daemon mode; the script itself is the container's foreground process).
nginx || { echo 'error: nginx failed to start' >&2; exit 1; }

i=0
while [ "$i" -lt 30 ]; do
    http_code=$(curl --silent --max-time 3 -o /tmp/body -w '%{http_code}' \
                     http://localhost:8080/ 2>/dev/null)
    if [ "$http_code" = "200" ]; then
        cat /tmp/body
        echo 'nginx-proxy: OK'
        exit 0
    elif [ -n "$http_code" ] && [ "$http_code" != "000" ]; then
        # nginx responded but proxying failed (502 = SSL cert not trusted).
        echo "error: nginx proxy returned HTTP $http_code (SSL cert failure — SSL_CERT_FILE not read)" >&2
        exit 1
    fi
    i=$((i + 1))
    sleep 1
done

echo 'error: nginx proxy did not respond in 30 s' >&2
exit 1
