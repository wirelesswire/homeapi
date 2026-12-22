#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

now="$(date +%s)"
printf '%s aa:bb:cc:dd:ee:01 192.168.1.20 phone *\n%s aa:bb:cc:dd:ee:02 192.168.1.21 tablet *\n' \
    "$((now + 3600))" "$((now - 10))" > "${tmp_dir}/leases"
DHCP_START=192.168.1.20 DHCP_END=192.168.1.250 \
    bash "${ROOT}/monitoring/dhcp-metrics.sh" "${tmp_dir}/leases" "${tmp_dir}/dhcp.prom"
grep -q '^home_dhcp_active_leases 1$' "${tmp_dir}/dhcp.prom"
grep -q '^home_dhcp_pool_size 231$' "${tmp_dir}/dhcp.prom"

if command -v docker >/dev/null 2>&1; then
    # Pi-hole needs one reservation per line; .env can only carry them as a \n-escaped value.
    docker compose --env-file "${ROOT}/tests/compose.env" -f "${ROOT}/compose.yaml" config |
        grep -A2 'FTLCONF_dhcp_hosts: |-' | grep -Fq '        50:91:E3:21:BA:17,192.168.1.12,stacjonarny,24h' ||
        { echo "Rezerwacje DHCP nie sa rozdzielone nowa linia." >&2; exit 1; }
fi

grep -Fq 'if exists "$ETH_INTERFACE" && carrier "$ETH_INTERFACE"' "${ROOT}/network-failover.sh"
grep -Fq 'image: ghcr.io/google/cadvisor:v0.60.5' "${ROOT}/compose.yaml"
grep -Fq 'http://127.0.0.1:8081/healthz' "${ROOT}/compose.yaml"
grep -Fq 'GF_DATABASE_HIGH_AVAILABILITY: "false"' "${ROOT}/compose.yaml"
grep -Fq 'GF_DATABASE_WAL: "true"' "${ROOT}/compose.yaml"
grep -Fq 'GF_DATABASE_QUERY_RETRIES: "10"' "${ROOT}/compose.yaml"
grep -Fq 'mem_limit: 512m' "${ROOT}/compose.yaml"
grep -Fq 'curl -fsS --max-time 10 http://127.0.0.1:${GRAFANA_PORT}/api/health' "${ROOT}/compose.yaml"

dns_functions="$(sed -n '/^exists()/,/^}/p; /^configure_dns()/,/^}/p' "${ROOT}/network-failover.sh")"
eval "$dns_functions"
PATH=/nonexistent configure_dns wlan0

if grep -Eq 'image:[[:space:]]+\$\{[A-Z_]+_IMAGE' "${ROOT}/compose.yaml"; then
    echo "Wersje obrazow nie moga zalezec od lokalnego .env." >&2
    exit 1
fi

echo "[+] Testy konfiguracji i metryk DHCP przeszly."
