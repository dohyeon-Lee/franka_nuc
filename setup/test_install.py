"""Offline tests only. No installation, sudo, network or hardware required."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
import yaml

ROOT = Path(__file__).resolve().parents[1]


class InstallerTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        shutil.copytree(ROOT/'setup', self.folder/'setup')
        shutil.copy(ROOT/'install.sh', self.folder)
        self.cfg = yaml.safe_load((ROOT/'config.example.yaml').read_text())
        self.cfg['usb_id'] = '/dev/serial/by-id/usb-test'

    def install(self, *args):
        (self.folder/'config.yaml').write_text(yaml.safe_dump(self.cfg))
        return subprocess.run(['./install.sh', *args], cwd=self.folder, text=True,
                              env=dict(os.environ, HOME=str(self.folder)), capture_output=True)

    def test_plan_does_not_write_settings(self):
        self.assertEqual(self.install('--plan').returncode, 0)
        self.assertFalse((self.folder/'.local').exists())

    def test_config_check_detects_drift_without_overwriting(self):
        result = self.install()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.install('--check').returncode, 0)
        target = self.folder/'control/local_settings.py'
        original = target.read_bytes()
        self.cfg['franka_ip'] = '192.168.50.54'
        self.assertNotEqual(self.install('--check').returncode, 0)
        self.assertEqual(target.read_bytes(), original)

    def test_invalid_device_or_address(self):
        for key, bad in [('usb_id', ''), ('usb_port', '/dev/sda'),
                         ('franka_ip', self.cfg['nuc_ip']), ('nuc_user','user;exit')]:
            previous = self.cfg[key]
            self.cfg[key] = bad
            self.assertNotEqual(self.install().returncode, 0)
            self.cfg[key] = previous

    def test_package_list(self):
        packages = (ROOT/'setup/conda-linux-64.lock').read_text().splitlines()
        self.assertEqual(packages.pop(0), '@EXPLICIT')
        self.assertEqual(len(set(packages)), 250)
        for line in packages:
            self.assertRegex(line, r'^https://(conda\.anaconda\.org|repo\.anaconda\.com)/[\w./+-]+#[a-f0-9]{32}$')
        pip = (ROOT/'setup/requirements.txt').read_text().splitlines()
        self.assertEqual(len(pip),78)
        for line in pip:
            self.assertRegex(line, r'^[\w.-]+==[\w.+-]+$')

    def test_shell_syntax(self):
        for file in [ROOT/'install.sh', ROOT/'check_setup.sh', *(ROOT/'setup').glob('*.sh')]:
            subprocess.run(['bash','-n',file],check=True)


if __name__ == '__main__':
    unittest.main()
