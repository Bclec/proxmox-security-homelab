# Network Traffic Analysis & TCP Port Scan Detection

## 1. Project Overview

This project demonstrates network traffic analysis and basic TCP port scan detection in an isolated Proxmox homelab.

The objective was to simulate network reconnaissance using Nmap, capture and inspect the resulting traffic with Wireshark, and develop a Python detection script capable of identifying suspicious TCP SYN scanning activity from real PCAPNG files.

The project also includes a validation test using normal SSH traffic to verify that legitimate connections do not trigger a port scan alert.

## 2. Lab Environment

| Component | Configuration |
|---|---|
| Virtualization | Proxmox VE |
| Attacker / Analysis VM | Kali Linux |
| Target VM | Debian 13 |
| Kali IP | 10.10.10.10 |
| Debian IP | 10.10.10.20 |
| Network | Isolated virtual lab |
| Packet Analysis | Wireshark / TShark |
| Detection | Python 3 |

All testing was conducted in an isolated environment under my control.

## 3. Nmap Port Scan

A TCP SYN scan was performed from Kali Linux against the Debian target:

```bash
nmap -sS -p 1-1000 10.10.10.20
```

Results:

- Target host reachable.
- TCP port 22 (SSH) open.
- 999 TCP ports reported closed.

The scan generated multiple initial TCP SYN packets targeting different destination ports.
![Nmap TCP SYN scan result](screenshots/01-Nmap-Port-Scan.png)

## 4. Wireshark Traffic Analysis

Wireshark was used to capture and inspect the network traffic on the Kali virtual network interface.

The analysis focused on:

- Initial TCP SYN packets.
- SYN-ACK responses indicating open ports.
- RST-ACK responses indicating closed ports.
- Source and destination IP addresses.
- TCP destination port distribution.

The packet capture confirmed the scanning activity observed by Nmap.
![Wireshark capture of initial TCP SYN packets](screenshots/02-Wireshark-SYN-Scan.png)

## 5. Python Detection Script

A Python detection script was developed using TShark to extract TCP SYN packets from PCAPNG files.

**Requirements:**
- Python 3
- TShark installed and accessible from the system PATH.

**Execution:**
```bash
python3 port_scan_detector.py
```

The script:

- Reads an existing PCAPNG capture.
- Extracts packet timestamps, source IPs, destination IPs and TCP destination ports.
- Groups events by source and destination IP.
- Counts unique destination ports.
- Applies a sliding time window.
- Generates an alert when the configured threshold is reached.
- Assigns an educational severity classification.
- Generates a timestamp and analysis identifier.

The script prompts the user to enter the path to the PCAPNG file.
![Python analysis of the real PCAPNG scan](screenshots/03-Python-Real-PCAP-Scan-Detection.png)

### Detection thresholds

| Severity | Detection criteria |
|---|---|
| HIGH | At least 500 unique ports within 2 seconds |
| MEDIUM | At least 100 unique ports within 10 seconds |
| LOW | At least 20 unique ports within 10 seconds |
| INFO | Fewer than 20 unique ports within 10 seconds |

These thresholds are experimental values defined for this lab, not universal SOC severity standards.

## 6. Detection Results — TCP Port Scan

The real PCAPNG capture of the Nmap scan produced the following results:

| Metric | Result |
|---|---|
| Source IP | 10.10.10.10 |
| Destination IP | 10.10.10.20 |
| Initial SYN packets | 1,000 |
| Unique destination ports | 1,000 |
| Observed capture duration | 0.015 seconds |
| Maximum unique ports within 10 seconds | 1,000 |
| Detection severity | HIGH |

![Python TCP port scan detection - HIGH severity alert](screenshots/04-Python-Real-PCAP-Scan-HIGH.png)

The script successfully identified the scanning pattern and generated a HIGH severity alert.

## 7. False Positive Validation — Normal SSH Traffic

A second PCAPNG capture was generated during a legitimate SSH connection from Kali Linux to Debian.

The detection script produced:

| Metric | Result |
|---|---|
| Initial SYN packets | 1 |
| Unique destination ports | 1 |
| Detection result | No alert |

![Wireshark capture of normal SSH traffic](screenshots/05-Wireshark-Normal-SSH-Traffic.png)

![Python detection result - No alert for normal SSH traffic](screenshots/06-Python-Normal-Traffic-No-Alert.png)

This test demonstrated that the captured normal SSH connection did not trigger the configured port scan detection rule.

## 8. Limitations and Future Improvements

This project is an educational detection prototype, not a production-ready IDS or SIEM solution.

Current limitations and possible improvements include:

- Configurable detection thresholds.
- Detection of slower port scans.
- Detection of distributed scanning activity.
- Detection is based on captured initial TCP SYN packets and does not determine whether the activity is malicious.
- Structured JSON incident reporting.
- Integration with a SIEM platform.
- Improved alert correlation and false positive handling.

## 9. Tools and Skills

**Tools:**
- Proxmox VE
- Kali Linux
- Debian 13
- Nmap
- Wireshark
- TShark
- Python 3

**Skills demonstrated:**
- Network reconnaissance analysis.
- TCP/IP packet inspection.
- SYN scan traffic identification.
- PCAPNG analysis.
- Python scripting and event correlation.
- Basic SOC detection logic.
- False positive validation.
- Incident severity classification.

## 10. Disclaimer

All scans and traffic analysis activities were performed exclusively against systems owned and controlled by me in an isolated cybersecurity lab.

This project is intended for educational and defensive security purposes only.
