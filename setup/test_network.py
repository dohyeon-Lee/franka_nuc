"""Network selection tests without making connections or changing profiles."""
from ipaddress import ip_network
import json
import unittest
from unittest.mock import patch
import network


class NetworkTests(unittest.TestCase):
    def setUp(self):
        silence = patch("builtins.print")
        silence.start()
        self.addCleanup(silence.stop)
        self.devices = [dict(ifname=name, link_type="ether", addr_info=[])
                        for name in ("wlo1", "enp85s0", "enp86s0")]
        self.subnet = ip_network("192.168.50.0/24")

    def ports(self, reserved):
        def exists(path):
            return path.name == "device" or path.parent.name == "wlo1"
        with patch.object(network.Path, "exists", exists), patch.object(network, "output", return_value="ethernet"):
            return network.candidates(self.devices, reserved, self.subnet)

    def test_wifi_default(self):
        self.assertEqual(self.ports({"wlo1"}), ["enp85s0", "enp86s0"])

    def test_wired_default(self):
        self.assertEqual(self.ports({"enp85s0"}), ["enp86s0"])

    def test_default_and_ssh_are_reserved(self):
        with patch.dict(network.os.environ, {"SSH_CONNECTION":"10.1.2.3 40000 10.1.2.1 22"}), \
             patch.object(network, "output", side_effect=['[{"dev":"enp85s0"}]', '[]', '[{"dev":"enp86s0"}]']):
            self.assertEqual(self.ports(network.protected_interfaces()), [])

    def test_subnet_overlap_stops_setup(self):
        self.devices[0]["addr_info"] = [dict(family="inet", local="192.168.50.18", prefixlen=24)]
        with self.assertRaisesRegex(ValueError, "overlaps"):
            self.ports({"wlo1"})

    def test_no_profile_without_confirmation(self):
        self.prepare("no").assert_not_called()

    def test_profile_is_inactive(self):
        command = self.prepare("CREATE").call_args.args[0]
        self.assertEqual(command[command.index("connection.autoconnect")+1], "no")
        self.assertEqual(command[command.index("ipv4.never-default")+1], "yes")
        self.assertEqual(command[command.index("ifname")+1], "enp86s0")
        self.assertNotIn("up", command)

    def prepare(self, answer):
        cfg = json.dumps(dict(nuc_ip="192.168.50.103", franka_ip="192.168.50.102"))
        with patch.object(network.Path, "read_text", return_value=cfg), \
             patch.object(network, "output", side_effect=["", "[]"]), \
             patch.object(network, "protected_interfaces", return_value={"enp85s0"}), \
             patch.object(network, "candidates", return_value=["enp86s0"]), \
             patch("builtins.input", side_effect=["1", answer]), \
             patch.object(network.subprocess, "run") as run:
            network.prepare_lan()
            return run

    def test_provider_unreachable(self):
        with patch.object(network.urllib.request, "urlopen", side_effect=OSError("offline")), \
             self.assertRaisesRegex(SystemExit, "Wi-Fi"):
            network.check_internet()


if __name__ == "__main__":
    unittest.main()
