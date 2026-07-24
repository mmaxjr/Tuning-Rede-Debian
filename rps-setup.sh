#!/bin/bash
# rps-setup.sh — distribui interrupções/RPS de uma NIC entre todos os núcleos
# Uso: ./rps-setup.sh eth0
# Debian 12 — testado em NICs Intel X710 / Mellanox ConnectX com multiqueue

set -euo pipefail

IFACE="${1:?informe a interface, ex: ./rps-setup.sh eth0}"
NCPUS=$(nproc)

# Máscara com todos os núcleos ativos (ex.: 8 núcleos = ff)
MASK=$(printf '%x' $(( (1 << NCPUS) - 1 )))

echo "[*] Interface: $IFACE | CPUs disponíveis: $NCPUS | máscara RPS: $MASK"

for rx in /sys/class/net/"$IFACE"/queues/rx-*/rps_cpus; do
    echo "$MASK" > "$rx"
    echo "  RPS aplicado em: $rx"
done

# Aumenta o backlog do RPS (fila por CPU antes do processamento)
for backlog in /sys/class/net/"$IFACE"/queues/rx-*/rps_flow_cnt; do
    echo 4096 > "$backlog"
done

# Desativa GRO/LRO nesta interface (evita "engordar" pacotes que serão roteados)
ethtool -K "$IFACE" gro off lro off 2>/dev/null || true

echo "[*] RPS configurado. Para persistir no boot, adicione este script"
echo "    a um systemd service (ex: /etc/systemd/system/rps-setup.service)."
