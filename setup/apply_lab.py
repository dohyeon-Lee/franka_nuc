"""Apply the reviewed lab patch only to a matching new checkout."""
from pathlib import Path
import sys
import subprocess
import yaml

root = Path(__file__).resolve().parents[1]
cfg = yaml.safe_load((root/'config.yaml').read_text())
droid = Path(cfg['droid_root']).expanduser()
fairo = droid/'droid/fairo'
patch = (root/'patches/fairo.patch').read_text()
original_config = subprocess.check_output(
    ['git', 'show', 'HEAD:polymetis/polymetis/conf/robot_client/franka_hardware.yaml'],
    cwd=fairo, text=True)
upstream_ip = yaml.safe_load(original_config)['robot_client']['executable_cfg']['robot_ip']
patch = patch.replace('UPSTREAM_IP', str(upstream_ip))
old = '+    robot_ip: "192.168.50.102"'
if patch.count(old) != 1:
    raise SystemExit('Unexpected patch format')
patch = patch.replace(old, f'+    robot_ip: "{cfg["franka_ip"]}"')


def apply(*flags):
    return subprocess.run(['git', 'apply', *flags, '-'], cwd=fairo, input=patch,
                          text=True, capture_output=True)


if '--check' in sys.argv:
    hardware = fairo/'polymetis/polymetis/conf/robot_client/franka_hardware.yaml'
    if not hardware.is_file() or yaml.safe_load(hardware.read_text())['robot_client']['executable_cfg']['robot_ip'] != cfg['franka_ip']:
        raise SystemExit('Check C2 IP in Polymetis and config.yaml')
    if apply('--reverse', '--check').returncode:
        raise SystemExit('Installed files differ from the expected lab patch')
    sys.exit(0)
if not (root/'.local/bootstrap/owner').is_file():
    raise SystemExit('Use ./install.sh --full for new installations')
if apply('--reverse', '--check').returncode:
    result = apply('--check')
    if result.returncode:
        raise SystemExit(result.stderr)
    result = apply()
    if result.returncode:
        raise SystemExit(result.stderr)

# Only the NUC adapter's settings. Do not store login credentials here.
params = droid/'droid/misc/parameters.py'
original = subprocess.check_output(['git', 'show', 'HEAD:droid/misc/parameters.py'], cwd=droid)
content = ("robot_type = 'fr3'\ndroid_version = '1.3'\n"
           f"robot_ip = {cfg['franka_ip']!r}\nnuc_ip = {cfg['nuc_ip']!r}\n").encode()
if params.read_bytes() not in (original, content):
    raise SystemExit('Local DROID settings have changed. Review before continuing.')
params.write_bytes(content)
