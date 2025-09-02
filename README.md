
# Harvester Bare‑Metal Auto‑Install via Cloudify (PXE/iPXE)

This package contains a Cloudify blueprint and scripts to perform an **unattended SUSE Harvester** installation on bare‑metal servers using **PXE/iPXE** (or UEFI HTTP) and a hosted **Harvester configuration file**.

> **Why PXE/iPXE?** Harvester’s ISO flow is primarily interactive. Fully automated installs are officially documented via **PXE/iPXE + kernel parameters + config URL**, which the blueprint implements end‑to‑end. [PXE Boot Installation (v1.1)](https://docs.harvesterhci.io/v1.1/install/pxe-boot-install/), [ISO Installation (v1.1)](https://docs.harvesterhci.io/v1.1/install/iso-install/), [Harvester Configuration](https://docs.harvesterhci.io/v1.5/install/harvester-configuration), [Cloudify: Writing a Blueprint](https://docs.cloudify.co/latest/trial_getting_started/introduction_to_blueprints/writing_blueprint/)

---

## What it does

1. **Renders `config.yaml`** (`create` or `join`) following the Harvester Configuration schema.
2. **Stages PXE assets**: downloads `vmlinuz`, `initrd`, and `rootfs.squashfs`, and creates iPXE scripts with the required kernel parameters:
   - `harvester.install.automatic=true`
   - `harvester.install.config_url=http://<server_host>:<port>/harvester/config.yaml`
   - `root=live:http://<server_host>:<port>/harvester/rootfs.squashfs`
3. **Serves** all assets over HTTP so your NIC/firmware can boot them.
4. **(Optional)** sets one‑time **PXE** via IPMI and power cycles the server.

> **DHCP requirement:** ensure your DHCP server advertises the **routers** option (default gateway); missing this breaks network during installation. This is called out in both PXE and ISO docs.

---

## Contents

- `harvester-baremetal-blueprint.yaml` — Cloudify blueprint
- `scripts/render_harvester_config.py` — generates `config.yaml` (CREATE/JOIN)
- `scripts/fetch_and_prepare_assets.sh` — downloads assets and writes iPXE scripts
- `scripts/serve_http.sh` / `scripts/stop_http.sh` — lightweight HTTP host
- `scripts/ipmi_boot_pxe.sh` — one‑time PXE boot + power cycle via IPMI

---

## Prerequisites

- A Cloudify Manager (6.x) able to run scripts on the **central_deployment_agent** host.
- On that host: outbound HTTPS access to fetch Harvester assets and `ipmitool` if OOB boot is desired.
- A reachable **HTTP port** (default `8080`) for targets to download kernel/initrd/rootfs and `config.yaml`.
- **DHCP with routers option** on the management network.

---

## Quick start

1) **Upload the blueprint**

```bash
cfy blueprints upload -b harvester-baremetal harvester-baremetal-blueprint.yaml
```

2) **Create a deployment – first (CREATE) node**

> Replace URLs with your mirror paths for the **same Harvester version**.

```bash
cfy deployments create hv-create-01 -b harvester-baremetal   -i server_host=<manager-fqdn-or-ip>   -i mode=create   -i hostname=hv01.lab.local   -i token='S3CR3T'   -i vip=10.100.0.99 -i vip_mode=static   -i mgmt_interface_name=ens5 -i mgmt_method=dhcp -i mgmt_default_route=true   -i install_device=/dev/nvme0n1 -i data_disk=/dev/nvme1n1   -i harvester_version=v1.1.2   -i iso_url='https://example/harvester-v1.1.2-amd64.iso'   -i vmlinuz_url='https://example/harvester-v1.1.2-vmlinuz-amd64'   -i initrd_url='https://example/harvester-v1.1.2-initrd-amd64'   -i rootfs_url='https://example/harvester-v1.1.2-rootfs-amd64.squashfs'   -i boot_via_ipmi=true -i ipmi_host=10.0.0.50 -i ipmi_user=admin -i ipmi_password='***'
```

3) **Install**

```bash
cfy executions start -d hv-create-01 install
```

4) **Boot the target**

- If `boot_via_ipmi=true`, the blueprint sets `pxe` as one‑time boot and power cycles the node.
- Otherwise, point your DHCP/TFTP/iPXE (or UEFI HTTP) to:
  - iPXE script (CREATE): `http://<server_host>:8080/harvester/ipxe-create`
  - iPXE script (JOIN): `http://<server_host>:8080/harvester/ipxe-join`

The kernel command line directs the installer to fetch `rootfs.squashfs` and `config.yaml` for an unattended install.

5) **Add JOIN nodes**

```bash
cfy deployments create hv-join-02 -b harvester-baremetal   -i server_host=<manager-fqdn-or-ip>   -i mode=join   -i hostname=hv02.lab.local   -i token='S3CR3T'   -i server_url='https://10.100.0.99:443'   -i mgmt_interface_name=ens5 -i mgmt_method=dhcp -i mgmt_default_route=true   -i install_device=/dev/sda   -i iso_url='https://example/harvester-v1.1.2-amd64.iso'   -i vmlinuz_url='https://example/harvester-v1.1.2-vmlinuz-amd64'   -i initrd_url='https://example/harvester-v1.1.2-initrd-amd64'   -i rootfs_url="https://example/harvester-v1.1.2-rootfs-amd64.squashfs"

cfy executions start -d hv-join-02 install
```

> When you reach **3 nodes**, Harvester will promote to an HA control plane automatically. If you need zone‑aware promotion, set node labels in the config (e.g., `os.labels.topology.kubernetes.io/zone`).

---

## Customization tips

- **Static IP management**: Extend `render_harvester_config.py` to emit static addressing under `management_interface` per the Harvester config reference.  
- **Bonds/bridges**: Add more interfaces or bonding options (e.g., `balance-tlb`, `miimon`) mirroring the PXE example.
- **Security**: Treat `token`, `password`, and your config URL as secrets. Restrict the HTTP server to your provisioning VLAN.

---

## References

- **PXE Boot Installation (v1.1)** – unattended install, iPXE scripts, kernel args, DHCP routers option, UEFI HTTP boot:  
  https://docs.harvesterhci.io/v1.1/install/pxe-boot-install/
- **ISO Installation (v1.1)** – interactive steps and networking requirements:  
  https://docs.harvesterhci.io/v1.1/install/iso-install/
- **Harvester Configuration (v1.5)** – configuration keys and examples:  
  https://docs.harvesterhci.io/v1.5/install/harvester-configuration
- **Cloudify: Writing a Blueprint** – DSL, nodes, relationships & operations:  
  https://docs.cloudify.co/latest/trial_getting_started/introduction_to_blueprints/writing_blueprint/

---

## License

Provided as‑is for demonstration purposes. Review and adapt to your security and operational policies.
