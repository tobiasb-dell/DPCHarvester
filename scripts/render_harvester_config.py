
#!/usr/bin/env python3
import os, json, pathlib, sys
try:
    import yaml
except Exception:
    # Fallback minimal dumper
    yaml = None

op = json.loads(os.environ.get('operation_inputs','{}'))
work_dir = op.get('work_dir','/opt/harvester-auto')
p = op.get('params', {})

outdir = pathlib.Path(work_dir) / 'www' / 'harvester'
outdir.mkdir(parents=True, exist_ok=True)
cfg_path = outdir / 'config.yaml'

mode = p.get('mode','create').lower()
if mode not in ('create','join'):
    raise SystemExit("mode must be create|join")

cfg = {
  'scheme_version': 1,
  'os': {
    'hostname': p.get('hostname','harv-node01'),
    'ssh_authorized_keys': p.get('ssh_authorized_keys', []),
    'password': p.get('rancher_password',''),
  },
  'install': {
    'mode': mode,
    'management_interface': {
      'interfaces': [
        {
          'name': p.get('mgmt_interface_name','ens5'),
          'default_route': bool(p.get('mgmt_default_route', True)),
          'method': p.get('mgmt_method','dhcp'),
        }
      ]
    },
    'device': p.get('install_device','/dev/sda'),
  },
  'token': p.get('token',''),
}

if p.get('data_disk'):
    cfg['install']['data_disk'] = p['data_disk']

if mode == 'create':
    if p.get('vip'):
        cfg['install']['vip'] = p['vip']
    if p.get('vip_mode'):
        cfg['install']['vip_mode'] = p['vip_mode']
else:
    cfg['server_url'] = p.get('server_url','')

if yaml:
    with open(cfg_path, 'w') as f:
        yaml.safe_dump(cfg, f, sort_keys=False)
else:
    # naive YAML emitter
    import io
    def dump(d, indent=0):
        s = io.StringIO()
        for k,v in d.items():
            if isinstance(v, dict):
                s.write(' ' * indent + f"{k}:
")
                s.write(dump(v, indent+2).getvalue())
            elif isinstance(v, list):
                s.write(' ' * indent + f"{k}:
")
                for item in v:
                    if isinstance(item, dict):
                        s.write(' ' * (indent+2) + '-
')
                        s.write(dump(item, indent+4).getvalue())
                    else:
                        s.write(' ' * (indent+2) + f"- {item}
")
            else:
                s.write(' ' * indent + f"{k}: {v}
")
        return s
    with open(cfg_path, 'w') as f:
        f.write(dump(cfg).getvalue())

print(json.dumps({"config_path": str(cfg_path)}))
