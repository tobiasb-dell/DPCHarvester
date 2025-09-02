
#!/usr/bin/env bash
set -euo pipefail

# Expect JSON env var operation_inputs
# Extract fields with Python for portability

eval "$(python3 - <<'PY'
import json, os
inp = json.loads(os.environ.get('operation_inputs','{}'))
for k in ('work_dir','iso_url','vmlinuz_url','initrd_url','rootfs_url','mode','http_port'):
    print(f'export {k}="{inp.get(k,"")}"')
PY
)"

apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y curl ca-certificates

WWW="${work_dir}/www/harvester"
mkdir -p "${WWW}"

curl -fL "$vmlinuz_url" -o "${WWW}/vmlinuz"
curl -fL "$initrd_url"  -o "${WWW}/initrd"
curl -fL "$rootfs_url"  -o "${WWW}/rootfs.squashfs"
# ISO is optional for PXE, but we keep a copy around
curl -fL "$iso_url"     -o "${WWW}/harvester.iso" || true

# UEFI HTTP boot helper
curl -fL "http://boot.ipxe.org/ipxe.efi" -o "${WWW}/ipxe.efi" || true

CFG_URL="http://$(hostname -f):${http_port}/harvester/config.yaml"
KARGS="ip=dhcp net.ifnames=1 rd.cos.disable rd.noverifyssl console=tty1 root=live:http://$(hostname -f):${http_port}/harvester/rootfs.squashfs harvester.install.automatic=true harvester.install.config_url=${CFG_URL}"

cat > "${WWW}/ipxe-create" <<EOF
#!ipxe
kernel vmlinuz ${KARGS}
initrd initrd
boot
EOF

cp -f "${WWW}/ipxe-create" "${WWW}/ipxe-join"

# Basic index
cat > "${WWW}/index.html" <<HTML
<html><body>
<h3>Harvester PXE Assets</h3>
<ul>
  <li><a href="vmlinuz">vmlinuz</a></li>
  <li><a href="initrd">initrd</a></li>
  <li><a href="rootfs.squashfs">rootfs.squashfs</a></li>
  <li><a href="config.yaml">config.yaml</a></li>
  <li><a href="ipxe-create">ipxe-create</a> | <a href="ipxe-join">ipxe-join</a></li>
</ul>
</body></html>
HTML
