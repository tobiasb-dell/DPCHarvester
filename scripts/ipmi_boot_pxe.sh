
#!/usr/bin/env bash
set -euo pipefail

eval "$(python3 - <<'PY'
import json, os
inp=json.loads(os.environ.get('operation_inputs','{}'))
for k in ('enabled','ipmi_host','ipmi_user','ipmi_password'):
    print(f'export {k}="{inp.get(k,"")}"')
PY
)"

[ "${enabled}" = "True" ] || { echo "IPMI boot disabled"; exit 0; }

apt-get update -y && DEBIAN_FRONTEND=noninteractive apt-get install -y ipmitool
ipmitool -I lanplus -H "${ipmi_host}" -U "${ipmi_user}" -P "${ipmi_password}" chassis bootdev pxe options=efiboot
ipmitool -I lanplus -H "${ipmi_host}" -U "${ipmi_user}" -P "${ipmi_password}" power cycle
