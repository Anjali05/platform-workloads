WORKER_CONNECTIONS="${1:-2000}"
printf '%s' "$WORKER_CONNECTIONS" | grep -Eq '^[0-9]+$' || { echo "bad value"; exit 1; }

tmp=$(mktemp)
awk -v v="$WORKER_CONNECTIONS" '
  BEGIN{replaced=0}
  /^[[:space:]]*worker_connections[[:space:]]*/ {
      print "    worker_connections " v ";"; replaced=1; next
  }
  { print }
  END{
      if(!replaced) {
          # insert under events { } if the line was missing
      }
  }
' /etc/nginx/nginx.conf > "$tmp"
mv "$tmp" /etc/nginx/nginx.conf

nginx -t
exec nginx -g 'daemon off;'