#!/usr/bin/env bash
set -euo pipefail
if ! dpkg-query -W -f='${Status}' openssh-server 2>/dev/null | grep -qx 'install ok installed'; then
    sudo apt-get update
    sudo apt-get install openssh-server
fi
sudo /usr/sbin/sshd -t
if ! systemctl is-active --quiet ssh.socket && ! systemctl is-active --quiet ssh.service; then
    sudo systemctl enable --now ssh.socket
fi
for public_key in /etc/ssh/ssh_host_*_key.pub; do
    ssh-keygen -lf "$public_key"
done
echo 'Compare host fingerprints on the workstation before accepting a new host.'
