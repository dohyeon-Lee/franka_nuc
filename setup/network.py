"""Installation connectivity checks and inactive NetworkManager profiles."""
import ipaddress
import json
import os
from pathlib import Path
import subprocess
import sys
import urllib.request

SOURCES = {
    "GitHub": "https://github.com/robots.txt",
    "Miniconda": "https://repo.anaconda.com/miniconda/",
    "Conda": "https://conda.anaconda.org/conda-forge/linux-64/repodata.json",
    "PyPI": "https://pypi.org/simple/pip/",
}


def check_internet():
    failed = []
    for name, url in SOURCES.items():
        try:
            request = urllib.request.Request(url, headers={"Range": "bytes=0-511"})
            with urllib.request.urlopen(request, timeout=8) as response:
                if not response.url.startswith("https://") or not response.read(128):
                    raise ValueError("Unexpected download response")
            print(f"[OK] {name}", flush=True)
        except (OSError, ValueError) as exc:
            print(f"[FAIL] {name} ({exc})", file=sys.stderr)
            failed.append(name)
    if failed:
        raise SystemExit("Check Wi-Fi or wired internet, DNS, proxy and clock. Retry ./install.sh --internet")


def output(*args):
    return subprocess.check_output(args, text=True).strip()


def protected_interfaces():
    protected = set()
    for family in ("-4", "-6"):
        routes = json.loads(output("ip", "-j", family, "route", "show", "default"))
        for route in routes:
            protected.update(r["dev"] for r in [route, *route.get("nexthops", [])] if "dev" in r)
    peer = os.environ.get("SSH_CONNECTION") or os.environ.get("SSH_CLIENT")
    if peer:
        routes = json.loads(output("ip", "-j", "route", "get", peer.split()[0]))
        protected.add(routes[0]["dev"])
    return protected


def candidates(devices, protected, subnet):
    available = []
    for dev in devices:
        name = dev["ifname"]
        addresses = [ipaddress.ip_interface(f"{a['local']}/{a['prefixlen']}")
                     for a in dev.get("addr_info", []) if a["family"] == "inet"]
        if any(ip.network.overlaps(subnet) for ip in addresses):
            raise ValueError(f"{name} already uses or overlaps {subnet}. Check existing LAN settings.")
        path = Path("/sys/class/net") / name
        if (name in protected or addresses or dev.get("master") or
                dev.get("link_type") != "ether" or not (path/"device").exists()
                or (path/"wireless").exists() or (path/"phy80211").exists()):
            continue
        if output("nmcli", "-g", "GENERAL.TYPE", "device", "show", name) == "ethernet":
            available.append(name)
    return available


def prepare_lan(interface=None):
    import yaml
    cfg = yaml.safe_load(Path("config.yaml").read_text())
    local = ipaddress.IPv4Interface(cfg["nuc_ip"] + "/24")
    robot = ipaddress.IPv4Address(cfg["franka_ip"])
    if any(ip not in local.network or ip in (local.network.network_address, local.network.broadcast_address)
           for ip in (local.ip, robot)):
        raise ValueError("Use two host addresses in the same robot /24 subnet.")
    if "franka-lan" in output("nmcli", "-g", "NAME", "connection", "show").splitlines():
        raise ValueError("Existing franka-lan left unchanged. Inspect it with nmcli.")
    protected = protected_interfaces()
    print("Reserved for default routes or SSH", sorted(protected))
    available = candidates(json.loads(output("ip", "-j", "addr", "show")), protected, local.network)
    if not available:
        raise ValueError("No unused physical Ethernet port. Keep internet connected and configure LAN later.")
    if interface is None:
        for number, name in enumerate(available, 1):
            print(f"  {number}. {name}")
        choice = input("Robot Ethernet port number (Enter to skip): ").strip()
        if not choice:
            return
        if choice not in [str(i) for i in range(1, len(available)+1)]:
            raise ValueError("Invalid selection.")
        interface = available[int(choice)-1]
    if interface not in available:
        raise ValueError(f"{interface} is not an available robot port. No changes made.")
    print(f"Create inactive franka-lan on {interface}, {local}, no gateway.")
    if input("Type CREATE to continue (Enter to skip): ").strip() != "CREATE":
        return
    subprocess.run(["sudo", "nmcli", "connection", "add", "type", "ethernet",
                    "ifname", interface, "con-name", "franka-lan", "connection.autoconnect", "no",
                    "ipv4.method", "manual", "ipv4.addresses", str(local),
                    "ipv4.never-default", "yes", "ipv6.method", "disabled"], check=True)
    print("Inactive profile created. Review and activate locally after all downloads.")


if __name__ == "__main__":
    try:
        if sys.argv[1:] == ["internet"]:
            check_internet()
        elif sys.argv[1:2] == ["lan"] and len(sys.argv) <= 3:
            prepare_lan(*sys.argv[2:])
        else:
            sys.exit("Use ./install.sh --internet or ./install.sh --network [INTERFACE]")
    except (ValueError, OSError, subprocess.CalledProcessError, EOFError) as exc:
        sys.exit(f"Network setup stopped ({exc}). Review connections before retrying.")
