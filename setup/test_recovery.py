"""Regression tests in disposable directories, without SSH, sudo or downloads."""
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class RecoveryTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = Path(folder.name)
        self.dest = self.base/'env'
        self.dest.mkdir()
        (self.dest/'keep').write_text('previous')

    def prepare(self, reply='RETRY'):
        return subprocess.run(['bash','-ec', '''
            source "$1"
            state=$PWD
            die() { exit 9; }
            prepare_prefix conda "$PWD/env"
        ''','test',ROOT/'setup/recovery.sh'], cwd=self.base,
            input=reply+'\n',text=True,capture_output=True)

    def test_foreign_prefix_preserved(self):
        self.assertEqual(self.prepare().returncode,9)
        self.assertTrue((self.dest/'keep').exists())

    def test_retry_requires_confirmation_and_retains_files(self):
        (self.base/'conda.pending').write_text(str(self.dest))
        self.assertEqual(self.prepare('no').returncode,9)
        self.assertTrue((self.dest/'keep').exists())
        self.assertEqual(self.prepare().returncode,0)
        self.assertEqual(next(self.base.glob('env.interrupted-*/keep')).read_text(),'previous')

    def test_stale_marker_rejected(self):
        (self.base/'conda.pending').write_text('/other/env')
        self.assertEqual(self.prepare().returncode,9)

    def test_rt_inputs(self):
        rt = ROOT/'setup/rt'
        config = (rt/'config-7.0.14-droid-rt').read_text().splitlines()
        for option in ('CONFIG_PREEMPT_RT=y','CONFIG_HZ_1000=y','CONFIG_LOCALVERSION="-droid-rt"'):
            self.assertIn(option,config)
        self.assertEqual(len((rt/'SHA256SUMS').read_text().splitlines()),3)
        subprocess.run(['bash','-n',rt/'build.sh'],check=True)
