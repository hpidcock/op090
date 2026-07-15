#!/bin/sh
# Start Apache HTTP Server in daemon mode.
apache2ctl start || { echo 'error: apache2ctl start failed' >&2; exit 1; }

# Poll until the proxy is reachable or we time out.
# Use --fail so curl returns non-zero for HTTP errors (502, 500, etc.);
# we only succeed if the backend returns 200.
i=0
while [ "$i" -lt 30 ]; do
    # Check if Apache is listening first (any response = it's up)
    http_code=$(curl --silent --max-time 3 -o /tmp/body -w '%{http_code}' \
                     http://localhost:8080/ 2>/dev/null)
    if [ "$http_code" = "200" ]; then
        cat /tmp/body
        echo 'apache-proxy: OK'
        exit 0
    elif [ -n "$http_code" ] && [ "$http_code" != "000" ]; then
        # Apache responded but with an error code — proxy is failing.
        # Report immediately rather than retrying for 30 s.
        echo "error: apache proxy returned HTTP $http_code (SSL handshake with backend failed)" >&2
        exit 1
    fi
    i=$((i + 1))
    sleep 1
done

echo 'error: apache proxy did not respond in 30 s' >&2
exit 1
