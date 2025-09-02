
#!/usr/bin/env bash
set -euo pipefail
PIDFILE="${work_dir:-/opt/harvester-auto}/www/http.pid"
[ -f "$PIDFILE" ] && kill "$(cat "$PIDFILE")" || true
