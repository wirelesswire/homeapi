#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ansible-playbook tests/validate.yml >/dev/null

broken_configs=(
    '{"router_ip": "192.168.1.30"}'
    '{"pi_ip": "192.168.1.20"}'
    '{"dhcp_start": "192.168.1.250", "dhcp_end": "192.168.1.20"}'
    '{"dhcp_end": "192.168.2.250"}'
    '{"dhcp_lease_time": "24"}'
    '{"dhcp_reservations": [{"mac": "10:5B:AD:A1:55:A9", "ip": "192.168.1.15", "name": "a"}, {"mac": "10:5b:ad:a1:55:a9", "ip": "192.168.1.16", "name": "b"}]}'
    '{"dhcp_reservations": [{"mac": "10:5B:AD:A1:55:A9", "ip": "192.168.1.14", "name": "a"}]}'
    '{"base_dir": "/"}'
)
for config in "${broken_configs[@]}"; do
    if ansible-playbook tests/validate.yml -e "$config" >/dev/null 2>&1; then
        echo "Walidacja przepuscila: ${config}" >&2
        exit 1
    fi
done

echo "[+] Walidacja konfiguracji odrzuca bledne wartosci."
