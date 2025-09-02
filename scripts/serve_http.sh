
#!/usr/bin/env bash
set -euo pipefail

eval "$(python3 - <<'PY'
import json, os
inp=json.loads(os.environ.get('operation_inputs','{}'))
print(f'export work_dir="{inp.get("work_dir","/opt/harvester-auto")}"')
print(f'export port="{inp.get("port",8080)}"')
PY
)"

mkdir -p "${work_dir}/www"
nohup python3 -m http.server "${port}" --directory "${work_dir}/www" >/var/log/harvester-http.log 2>&1 &
echo $! > "${work_dir}/www/http.pid"
