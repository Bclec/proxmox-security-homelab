# Testing and Validation

## 1. Overview

This document describes the testing and validation procedures performed on the Proxmox cybersecurity lab firewall.

The objective is to verify that the isolated lab network can access the Internet while preventing unauthorized access to the home network and the Proxmox host.

Testing was performed from the Kali Linux virtual machine connected to the isolated bridge `vmbr1`.

## 2. Lab Environment

| Component | Configuration |
| --- | --- |
| Hypervisor | `Proxmox VE 9.2` |
| Lab bridge | `vmbr1` |
| Lab subnet | `10.10.10.0/24` |
| Proxmox lab gateway | `10.10.10.1` |
| Kali Linux VM | `10.10.10.10` |
| Home network | `192.168.0.0/24` |
| Home gateway | `192.168.0.1` |
| Proxmox management IP | `192.168.0.40` |

## 3. Test Cases and Results

### Test 1 - Internet Connectivity

**Objective:** Verify that the isolated lab can access external network resources.

**Tests performed:**

- `Ping test to 1.1.1.1`
- DNS resolution and connectivity test using `google.com`

**Expected result:** Internet connectivity should be available from the lab.

**Observed result:** Both tests succeeded.

**Status:** PASS

### Test 2 - Home Network Isolation

**Objective:** Verify that the lab cannot directly access devices on the home network.

**Test performed:**

- Ping to the home gateway (`192.168.0.1`)

**Expected result:** Traffic from the isolated lab to the home network should be blocked.

**Observed result:** The ping failed. Firewall counters also showed matching dropped traffic for the `192.168.0.0/16` destination range.

**Status:** PASS

### Test 3 - Proxmox Host Isolation

**Objective:** Verify that the lab cannot reach the Proxmox host through its home network management address.

**Test performed:**

- Ping to `192.168.0.40`

**Expected result:** The lab should not be able to reach the Proxmox host through the lab network.

**Observed result:** The ping failed. The custom `LAB-INPUT` chain is configured to drop IPv4 traffic arriving from `vmbr1`.

**Status:** PASS — ICMP connectivity test

Note: A failed ping confirms that ICMP echo connectivity is unavailable. It does not independently prove that every TCP or UDP service is inaccessible.

### Test 4 - Firewall Rule Counters

**Objective:** Verify that firewall rules are processing traffic as expected.

**Validation performed:**

- Inspection of custom `iptables` chains
- Inspection of packet counters
- Verification of accepted outbound traffic and return traffic
- Verification of dropped traffic targeting private network ranges

**Observed result:** Firewall counters confirmed that traffic was matching the expected `ACCEPT` and `DROP` rules.

**Status:** PASS

### Test 5 - Firewall Persistence After Reboot

**Objective:** Verify that custom firewall rules are automatically restored after a Proxmox reboot.

**Validation performed:**

- Reboot of the Proxmox host
- Inspection of `lab-firewall.service`
- Verification of custom IPv4 and IPv6 chains
- Verification of NAT configuration and firewall hooks

**Observed result:** The systemd service executed successfully after reboot. The custom firewall chains, rules, NAT configuration and firewall hooks were present after startup.

The service reported a successful execution and logged:

```text
Regles du lab verifiees.
```

**Status:** PASS

### Test 6 - IPv6 Connectivity

**Objective:** Evaluate IPv6 connectivity from the isolated lab.

**Validation performed:**

- Inspection of IPv6 network configuration
- Attempted IPv6 connectivity test

**Observed result:** The Kali Linux VM had only a link-local IPv6 address and no IPv6 default route.

The external IPv6 connectivity test could therefore not be completed.

IPv6 firewall rules are configured to block forwarding traffic involving vmbr1, but their behavior against external IPv6 traffic was not validated through this test.

**Status:** NOT TESTED - No IPv6 default route available.

## 4. Security Limitations

The current implementation has several limitations:

- Traffic between virtual machines on the same Layer 2 bridge may not traverse the Proxmox host's FORWARD chain. Therefore, the current rules do not provide isolation between guests connected to vmbr1.
- The `LAB-INPUT` rule blocks all IPv4 traffic arriving from `vmbr1` to the Proxmox host, rather than selectively allowing specific management services.
- IPv6 external connectivity could not be tested because the Kali VM had no IPv6 default route.
- ICMP connectivity tests alone cannot establish that all network services are inaccessible.

These limitations should be considered when extending the lab.

## 5. Conclusion

The tests confirmed that the isolated lab can access the Internet while the tested ICMP connectivity paths to the home gateway and Proxmox management address are blocked.

Firewall counters provided additional evidence that the expected filtering rules were being applied.

The persistence test also confirmed that the custom firewall configuration is restored successfully after a Proxmox reboot.

Further improvements could include:

- More extensive TCP and UDP connectivity testing
- Logging and monitoring of dropped packets
- Dedicated isolation tests between lab virtual machines
- A complete IPv6 test environment
- Integration with a SIEM for centralized security monitoring

This project provides a foundation for further experimentation with network security, firewall management and defensive security monitoring.
