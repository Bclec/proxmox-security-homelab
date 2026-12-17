## Firewall Implementation

Table of contents

## 1. Overview
## 2. Network Architecture
## 3. Custom Firewall Chain
## 4. IPv4 Traffic Filtering
## 5. NAT Configuration
## 6. IPv6 Traffic Filtering
## 7. Persistence
## 8. Validation and Testing
## 9. Limitation and Future Improvements
## 10. Conclusion

## 1. Overview

This document describes the firewall configuration implemented on the Proxmox VE host to isolate the cybersecurity lab network from the home LAN while allowing controlled outbound Internet access.

The firewall uses custom IPv4 and IPv6 iptables chains, with NAT for IPv4 connectivity.

The firewall configuration is designed to:

- Block access from the lab network to the home network.
- Prevent lab machines from accessing the Proxmox host.
- Allow outbound Internet connectivity from the lab.
- Permit established and related return traffic.
- Apply IPv6 filtering.
- Preserve firewall rules across system reboots using systemd.

## 2. Network Architecture

| Interface | Network | Purpose |
| --- | --- | --- |
| vmbr0 | 192.168.0.0/24 | Home LAN |
| vmbr1 | 10.10.10.0/24 | Isolated cybersecurity lab |

The Proxmox host uses 192.168.0.40 on the home LAN and 10.10.10.1 on the lab network.

The lab network has no physical network interface attached to vmbr1.

## 3. Custom Firewall Chains

The script creates five custom chains:

## IPv4
| Chain | Purpose |
| --- | --- |
| LAB-INPUT | filters traffic entering the Proxmox host from the lab interface |
| LAB-FORWARD | controls traffic routed between the lab and other networks |
| LAB-NAT | applies source NAT to lab traffic leaving through the home LAN interface |

## IPv6
| Chain | Purpose |
| --- | --- |
| LAB6-INPUT | blocks IPv6 traffic entering the Proxmox host from the lab |
| LAB6-FORWARD | blocks IPv6 forwarding to and from the lab interface |

## 4. IPv4 Traffic Filtering

The firewall implements several filtering rules to isolate the lab network from the home LAN.

- Blocks traffic arriving at the Proxmox host through vmbr1
- Rejects forwarded packets entering from the lab with a source address outside 10.10.10.0/24
- Blocks forwarded traffic from the lab to private, loopback, link-local, carrier-grade NAT and multicast destination ranges
- Allows established and related return traffic from vmbr0 to vmbr1
- Allows new, established and related outbound connections from the lab network to vmbr0
- Drops other forwarded traffic involving vmbr1

These rules prevent the lab from initiating connections to the home LAN through the Proxmox host.

## 5. NAT Configuration

The LAB-NAT chain applies masquerading to traffic originating from 10.10.10.0/24 and leaving through vmbr0.

This allows lab machines to access the Internet using the Proxmox host's home LAN connection.

NAT provides address translation; isolation is enforced separately by the forwarding rules.

## 6. IPv6 Traffic Filtering

IPv6 filtering is implemented separately from IPv4.

The firewall blocks IPv6 traffic entering the Proxmox host through vmbr1 and prevents IPv6 forwarding through the lab interface.

During testing, the Kali VM had no IPv6 default route. Therefore, external IPv6 connectivity could not be tested. The IPv6 firewall rules were configured, but their packet-drop behavior was not independently validated with external traffic.

## 7. Persistence

The firewall script is executed automatically at boot using a dedicated systemd service:

## lab-firewall.service

The service configuration includes:

- Wants=network-online.target
- After=network-online.target tailscaled.service proxmox-firewall.service pve-firewall.service
- Before=pve-guests.service
- Type=oneshot
- ExecStart=/usr/local/sbin/lab-firewall.sh
- RemainAfterExit=yes

This ordering ensures that the firewall script runs after the network and relevant Proxmox firewall services, but before virtual machines and containers are started.

The oneshot service executes the script once. RemainAfterExit=yes keeps the service marked as active after successful execution.

The script uses checks before adding rules, making normal repeated executions idempotent and avoiding duplicate rules.

## 8. Validation and Testing

The firewall was tested from the Kali Linux VM connected to vmbr1.

Observed results:

- Internet connectivity through the Proxmox host was successful
- ICMP connectivity to the home router and Proxmox management IP was unsuccessful
- Firewall counters confirmed matching drop rules for traffic targeting the home LAN
- Outbound and return traffic counters confirmed that permitted Internet traffic was forwarded
- Firewall rules were verified after a Proxmox reboot

IPv6 external connectivity was not validated because the Kali VM had no IPv6 default route.

## 9. Limitations and Future Improvements

- The host forwarding rules do not filter traffic exchanged directly between virtual machines on the same Layer 2 bridge
- The current LAB-INPUT rule blocks all IPv4 traffic from the lab to the Proxmox host, including potentially useful management or diagnostic traffic
- Additional logging and monitoring could improve visibility into blocked traffic
- Future improvements could include automated firewall tests and centralized log analysis

## 10. Conclusion

The implementation provides network-level isolation between the cybersecurity lab and the home LAN while preserving controlled IPv4 Internet access.

The configuration is persistent across reboots and is applied before guest systems start.
