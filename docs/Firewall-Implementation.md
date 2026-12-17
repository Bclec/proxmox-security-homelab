## Firewall Implementation

## Overview

The Proxmox host uses custom iptables chains to secure an isolated cybersecurity lab network.

The firewall configuration is designed to:

- Block access from the lab network to the home network.
- Prevent lab machines from accessing the Proxmox host.
- Allow outbound Internet connectivity from the lab.
- Permit established and related return traffic.
- Apply IPv6 filtering.
- Preserve firewall rules across system reboots using systemd.

## Custom Firewall Chains

## IPv4
| Chain | Purpose |
| --- | --- |
| LAB-INPUT | Blocks incoming traffic from the lab bridge to the Proxmox host |
| LAB-FORWARD | Controls forwarded traffic between the lab and external networks |
| LAB-NAT | Provides source NAT for outbound lab traffic using MASQUERADE |

## IPv6
| Chain | Purpose |
| --- | --- |
| LAB6-INPUT | Blocks incoming IPv6 traffic from the lab bridge to the Proxmox host |
| LAB6-FORWARD | Blocks IPv6 forwarding involving the lab bridge |

## IPv4 Traffic Filtering

The firewall blocks traffic originating from the lab and targeting private or reserved IPv4 address ranges.

It also validates source addresses arriving through vmbr1 to prevent basic IP spoofing.

Outbound connections from the lab network (10.10.10.0/24) to the home network interface (vmbr0) are allowed.

Established and related return traffic is permitted through connection tracking.

Other forwarded traffic involving the lab bridge is dropped.

## NAT Configuration

The LAB-NAT chain uses the MASQUERADE target to translate source addresses for outbound lab traffic.

This allows Kali Linux to access the Internet through the Proxmox host without exposing its private lab IP address directly to the home network.

## IPv6 Filtering

IPv6 traffic entering or leaving the lab through the Proxmox forwarding path is blocked.

Kali Linux did not have an IPv6 default route during testing, so external IPv6 connectivity could not be tested.

## Persistence

Firewall rules are configured by /usr/local/sbin/lab-firewall.sh.

A dedicated systemd service executes the script during system startup to restore the custom firewall configuration.

## Validation

The firewall configuration was validated through:

- Internet connectivity tests from Kali Linux.
- DNS resolution tests.
- Attempts to reach the home router and Proxmox management IP.
- Inspection of iptables rule counters.
- Reboot testing to verify firewall persistence.

The tests confirmed IPv4 connectivity, home network filtering and persistence after reboot.
