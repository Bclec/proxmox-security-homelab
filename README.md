# Proxmox-security-homelab
Architecture, Security and Administration of a Proxmox VE Homelab: Network segmentation, System hardening, Firewall Configuration and an Isolated Cybersecurity Lab for future Penetration Testing and Vulnerability Analysis.

## Table of contents

1. Project Overview
2. Infrastructure
3. Network Architecture
4. Firewall Implementation
5. Security Testing
6. Remote Access (Tailscale)
7. Results
8. Future Improvements
9. Security Projects

## 1. Project Overview 

This project documents the design, deployment and security configuration of a personal Proxmox VE homelab.
The main objective is to build an isolated cybersecurity environment while protecting the home network.
The project focuses on network segmentation, firewall configuration, traffic filtering, routing, NAT and security testing.

## 2. Infrastructure

| Component | Configuration |
| --- | --- |
| Hypervisor | `Proxmox VE 9.2` |
| Virtualization | `KVM/LXC` |
| Security VM | `Kali Linux (VM 103)` |
| Target VM  | `Debian Linux (VM 104)` |
| Firewall | `iptables` (legacy backend) |
| Lab network | `10.10.10.0/24` |
| Home network | `192.168.0.0/24` |

## 3. Network Architecture

The infrastructure uses two virtual bridges:

- `vmbr0`: connected to the home network (Proxmox host: `192.168.0.40`)
- `vmbr1`: dedicated isolated cybersecurity lab network (Proxmox host: `10.10.10.1/24`)

Lab network configuration
| Component | IP Address |
| --- | --- |
| Proxmox lab interface | `10.10.10.1/24` |
| Kali Linux VM | `10.10.10.10/24` |
| Default gateway | `10.10.10.1` |
| DNS server | `1.1.1.1` |

The lab uses a dedicated subnet (`10.10.10.0/24`) and accesses the Internet through the Proxmox host using NAT.

![Network Architecture](./docs/NetworkArchitecture.svg)

## 4. Firewall Implementation

Custom `iptables` chains are used to control network traffic: 

IPv4 chains:
- `LAB-INPUT`: Protects the Proxmox host from incoming traffic arriving through the lab bridge
- `LAB-FORWARD`: Controls traffic forwarded between the lab and external networks
- `LAB-NAT`: Provides source NAT for outbound lab traffic

IPv6 chains:
- `LAB6-INPUT`: Blocks incoming lab traffic to the Proxmox host
- `LAB6-FORWARD`: Blocks forwarded IPv6 traffic involving the lab

The firewall is configured to:

- Block access from the lab to the home network
- Allow outbound Internet connectivity
- Permit established return traffic
- Block IPv6 traffic entering the Proxmox host through the lab bridge and restrict IPv6 forwarding involving the lab.
- Automatically apply firewall rules at boot through systemd

[Firewall Implementation](./docs/Firewall-Implementation.md)

## 5. Security Testing

The following tests have been performed from Kali Linux:

| Test | Result |
| --- | --- |
| Internet connectivity (ICMP) | PASS |
| DNS resolution | PASS |
| Home router reachability (ICMP) | BLOCKED |
| Proxmox host reachability (ICMP) | BLOCKED |
| IPv6 external connectivity | NO ROUTE (no IPv6 default route) |

Firewall counters were also inspected to confirm that the expected IPv4 filtering rules were triggered.

[Testing and Validation](docs/Testing-and-Validation.md)

## 6. Remote Access (Tailscale)

Tailscale is used to provide secure remote access to the Proxmox homelab.

A Tailscale Grants-based access policy defines permitted connectivity between authorized devices and services, following a default-deny approach.

The policy allows:

- Administrative access from the personal Windows 11 PC to Proxmox.
- Controlled access to selected lab machines.
- Restricted communication between Kali Linux and the Debian Juice Shop VM.
- No smartphone administration access.

Connectivity tests were performed to validate selected permitted and restricted connections. Some device permissions remain pending validation.

[Tailscale ACL and Remote Access](docs/Tailscale-ACL-and-Remote-Access.md)

## 7. Results

The current lab configuration provides the following capabilities, with validation status documented below:
- Internet access from the isolated lab
- IPv4 firewall rules filtering traffic toward private network ranges
- IPv6 forwarding restrictions configured; external IPv6 connectivity remains untested because Kali Linux has no default route.
- NAT through the Proxmox host
- Automatic application of firewall rules at boot through systemd

## 8. Future Improvements

- Validate access permissions for all Tailscale devices.
- Implement inter-VM firewall policies.
- Perform additional TCP and UDP filtering tests.
- Integrate network monitoring and intrusion detection.
- Explore SIEM integration and security automation.
- Expand vulnerability analysis and penetration testing within the isolated lab.

## 9. Security Projects

### OWASP Juice Shop – SQL Injection Lab

Hands-on SQL Injection exploitation, network traffic analysis and remediation in an isolated Proxmox homelab.

- Exploitation of a vulnerable login endpoint using Burp Suite.
- HTTP traffic inspection with Wireshark.
- SQL parameterization remediation.
- Before-and-after security validation using vulnerable and patched instances.

[View the SQL Injection Lab](projects/juice-shop-sqli-lab/README.md)

### Network Traffic Analysis & TCP Port Scan Detection

Hands-on network traffic analysis and TCP SYN scan detection using Nmap, Wireshark, TShark and Python in an isolated Proxmox homelab.

- Nmap TCP SYN scanning and reconnaissance analysis.
- Wireshark packet capture and TCP traffic inspection.
- Python-based detection using real PCAPNG files.
- Detection severity classification.
- False positive validation using normal SSH traffic.

[View the Network Traffic Analysis Project](projects/network-traffic-analysis/README.md)

## Repository Structure

```text
proxmox-security-homelab/
├── configs/
│   └── lab-firewall.service
├── docs/
│   ├── Firewall-Implementation.md
│   ├── NetworkArchitecture.svg
│   ├── Tailscale-ACL-and-Remote-Access.md
│   └── Testing-and-Validation.md
├── projects/
│   ├── juice-shop-sqli-lab/
│   │    ├── screenshots/
│   │    │   ├── SQLi3000Burp200OK.png
│   │    │   ├── SQLi3000BurpAdmin.png
│   │    │   ├── SQLi3000Wireshark.png
│   │    │   ├── SQLi3001Burp.png
│   │    │   └── SQLi3001Wireshark.png
│   │    └── README.md
│   └── network-traffic-analysis/
│        ├── screenshots/
│        │   ├── 01-Nmap-Port-Scan.png
│        │   ├── 02-Wireshark-SYN-Scan.png
│        │   ├── 03-Python-Real-PCAP-Scan-Detection.png
│        │   ├── 04-Python-Real-PCAP-Scan-HIGH.png
│        │   ├── 05-Wireshark-Normal-SSH-Traffic.png
│        │   └── 06-Python-Normal-Traffic-No-Alert.png
│        ├── README.md
│        └── port_scan_detector.py
├── scripts/
│   └── lab-firewall.sh
├── LICENSE
└── README.md
```
## Documentation

- [Firewall Implementation](docs/Firewall-Implementation.md)
- [Network Architecture](docs/NetworkArchitecture.svg)
- [Tailscale ACL and Remote Access](docs/Tailscale-ACL-and-Remote-Access.md)
- [Testing and Validation](docs/Testing-and-Validation.md)
    
### Key Files


- `configs/lab-firewall.service`: Systemd service responsible for applying firewall rules at boot.
- `docs/Firewall-Implementation.md`: Detailed firewall implementation and validation documentation.
- `docs/NetworkArchitecture.svg`: Network architecture diagram.
- `docs/Tailscale-ACL-and-Remote-Access.md`: Documentation of Tailscale access policies, device permissions, remote access configuration, and connectivity validation. 
- `docs/Testing-and-Validation.md`: Firewall testing procedures, validation results and security limitations.
- `projects/juice-shop-sqli-lab/README.md`: Documentation of the SQL injection lab, including exploitation, Wireshark traffic analysis, SQL parameterization remediation, and validation.
- `projects/network-traffic-analysis/README.md`: Documentation of TCP port scan detection using Nmap, Wireshark, TShark and Python, including real PCAPNG analysis and false positive validation.
- `projects/network-traffic-analysis/port_scan_detector.py`: Python script for detecting TCP SYN port scanning activity from PCAPNG captures.
- `scripts/lab-firewall.sh`: Script that creates and verifies the custom firewall chains and rules.
- `LICENSE`: License governing the use and distribution of this project.
