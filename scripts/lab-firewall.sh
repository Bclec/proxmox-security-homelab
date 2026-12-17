#!/bin/bash
set -euo pipefail

ip link show vmbr0 >/dev/null
ip link show vmbr1 >/dev/null

ensure_chain() {
    local cmd="$1"
    local chain="$2"
    "$cmd" -w -N "$chain" 2>/dev/null || "$cmd" -w -S "$chain" >/dev/null
}

ensure_v4() {
    iptables -w -C "$@" 2>/dev/null || iptables -w -A "$@"
}

ensure_nat() {
    iptables -w -t nat -C "$@" 2>/dev/null || iptables -w -t nat -A "$@"
}

ensure_v6() {
    ip6tables -w -C "$@" 2>/dev/null || ip6tables -w -A "$@"
}

ensure_chain iptables LAB-INPUT
ensure_chain iptables LAB-FORWARD
iptables -w -t nat -N LAB-NAT 2>/dev/null || iptables -w -t nat -S LAB-NAT >/dev/null
ensure_chain ip6tables LAB6-INPUT
ensure_chain ip6tables LAB6-FORWARD

ensure_v4 LAB-INPUT -i vmbr1 -j DROP

ensure_v4 LAB-FORWARD ! -s 10.10.10.0/24 -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -d 10.0.0.0/8 -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -d 172.16.0.0/12 -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -d 192.168.0.0/16 -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -d 100.64.0.0/10 -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -d 169.254.0.0/16 -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -d 127.0.0.0/8 -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -d 224.0.0.0/4 -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -d 10.10.10.0/24 -i vmbr0 -o vmbr1 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
ensure_v4 LAB-FORWARD -s 10.10.10.0/24 -i vmbr1 -o vmbr0 -m conntrack --ctstate NEW,RELATED,ESTABLISHED -j ACCEPT
ensure_v4 LAB-FORWARD -i vmbr1 -j DROP
ensure_v4 LAB-FORWARD -o vmbr1 -j DROP

ensure_nat LAB-NAT -s 10.10.10.0/24 -o vmbr0 -j MASQUERADE

ensure_v6 LAB6-INPUT -i vmbr1 -j DROP
ensure_v6 LAB6-FORWARD -i vmbr1 -j DROP
ensure_v6 LAB6-FORWARD -o vmbr1 -j DROP

iptables -w -C INPUT -j LAB-INPUT 2>/dev/null || iptables -w -I INPUT 1 -j LAB-INPUT
iptables -w -C FORWARD -j LAB-FORWARD 2>/dev/null || iptables -w -I FORWARD 1 -j LAB-FORWARD
iptables -w -t nat -C POSTROUTING -j LAB-NAT 2>/dev/null || iptables -w -t nat -A POSTROUTING -j LAB-NAT

ip6tables -w -C INPUT -j LAB6-INPUT 2>/dev/null || ip6tables -w -I INPUT 1 -j LAB6-INPUT
ip6tables -w -C FORWARD -j LAB6-FORWARD 2>/dev/null || ip6tables -w -I FORWARD 1 -j LAB6-FORWARD

echo "Regles du lab verifiees."
