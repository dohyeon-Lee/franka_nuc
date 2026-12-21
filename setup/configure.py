"""Render machine-local files without starting hardware or changing the OS."""
from ipaddress import IPv4Address
from pathlib import Path
import os
import re
import shlex
import sys
import yaml

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
config = Path('config.yaml')
if not config.exists():
    sys.exit('Copy config.example.yaml to config.yaml and fill in the local values.')
cfg = yaml.safe_load(config.read_text())
files = {}


def field(key, pattern):
    value = cfg.get(key)
    if not isinstance(value, str) or not re.fullmatch(pattern, value):
        sys.exit(f'Check config.yaml field {key}')
    return value


def path(key):
    value = Path(field(key, r'[~/a-zA-Z0-9_.-]+')).expanduser()
    if not value.is_absolute() or '..' in value.parts:
        sys.exit(f'Use an absolute path for {key}')
    return str(value)


def address(key):
    ip = IPv4Address(field(key, r'[0-9.]+'))
    if ip.is_multicast or ip.is_unspecified or ip.is_loopback:
        sys.exit(f'Invalid device address for {key}')
    return str(ip)


def save():
    files['.local/settings.sh'] = ''.join(
        f'{key}={shlex.quote(str(value))}\n' for key, value in settings.items())
    for name, data in files.items():
        p = Path(name)
        if p.suffix == '.py':
            compile(data, name, 'exec')
        if p.suffix == '.yaml':
            yaml.safe_load(data)
    for name, data in files.items():
        p = Path(name)
        if p.exists() and p.read_text() == data:
            continue
        if '--check' in sys.argv:
            sys.exit(f'{name} is missing or stale. Run ./install.sh')
        p.parent.mkdir(parents=True, exist_ok=True)
        tmp = p.with_suffix(p.suffix + '.tmp')
        tmp.write_text(data)
        tmp.replace(p)
    print('Local configuration OK. No device connections.')


nuc = address('nuc_ip')
robot = address('franka_ip')
user = field('nuc_user', r'[a-z_][a-z0-9_-]*')
if nuc == robot:
    sys.exit('NUC and Franka addresses must be distinct.')
settings = {'CONDA_ROOT': path('conda_root')}
settings.update(NUC_USER=user, DROID_ROOT=path('droid_root'),
                USB_PORT=field('usb_port', r'/dev/ttyUSB[0-9]+'))
device = field('usb_id', r'/dev/serial/by-id/usb-[A-Za-z0-9_.:-]+')
local = dict(NUC_IP=nuc, FRANKA_IP=robot, USB_ID=device,
             USB_PORT=settings['USB_PORT'], DROID_ROOT=settings['DROID_ROOT'])
files['control/local_settings.py'] = ''.join(f'{k} = {v!r}\n' for k,v in local.items())
if "--validate" not in sys.argv:
    save()
