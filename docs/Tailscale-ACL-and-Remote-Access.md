# Tailscale ACL and Remote Access

## 1. Objective

This document describes the Tailscale remote-access configuration used in the Proxmox security homelab.

The objective is to:

- Restrict remote access to explicitly authorized devices and ports.
- Use the personal Windows 11 PC as the primary administration endpoint.
- Allow controlled access between Kali Linux and the Debian Juice Shop VM.
- Deny all other connections by default.
- Validate the policy with real connectivity tests.

## 2. Tailnet devices

| Device | Tailscale IP | Role |
| --- | --- | --- | 
| Personal Windows 11 PC | 100.90.205.75 | Administration endpoint |
| Proxmox | 100.121.213.9 | Hypervisor |
| CT100 | 100.116.10.63 | Lab container |
| Linux Mint VM101 | 100.104.96.101 | Lab workstation |
| Windows 11 VM102 | 100.121.35.59 | Lab workstation |
| Kali Linux VM103 | 100.103.92.50 | Security testing workstation |
| Debian Juice Shop VM104 | 100.119.82.70 | Vulnerable web application |

## 3. Access policy

The policy uses Tailscale Grants. Only the connections listed below are explicitly permitted.

| Source | Destination | Permitted ports |
| --- | --- | --- |
| Personal PC | Proxmox | TCP 22, 8006 |
| Personal PC | CT100 | All ports |
| Personal PC | Linux Mint VM101 | All ports |
| Personal PC | Windows 11 VM102 | All ports |
| Personal PC | Kali Linux | TCP 22 |
| Personal PC | Debian Juice Shop | TCP 22, 3000 |
| Kali Linux | Debian Juice Shop | TCP 22, 3000 |

All other connections are denied by default.

No smartphone administration access is included in this policy.

## 4. Grants configuration

The following rules represent the configured network permissions:

```json
[
  {
    "src": ["100.90.205.75"],
    "dst": ["100.121.213.9"],
    "ip": ["tcp:22", "tcp:8006"]
  },
  {
    "src": ["100.90.205.75"],
    "dst": [
      "100.116.10.63",
      "100.104.96.101",
      "100.121.35.59"
    ],
    "ip": ["*"]
  },
  {
    "src": ["100.90.205.75"],
    "dst": ["100.103.92.50"],
    "ip": ["tcp:22"]
  },
  {
    "src": ["100.90.205.75"],
    "dst": ["100.119.82.70"],
    "ip": ["tcp:22", "tcp:3000"]
  },
  {
    "src": ["100.103.92.50"],
    "dst": ["100.119.82.70"],
    "ip": ["tcp:22", "tcp:3000"]
  }
]
```

The previous catch-all allow rule (src: `["*"]`, dst: `["*"]`, ip: `["*"]`) was removed.

The existing Tailscale SSH policy was retained separately. Network Grants and Tailscale SSH authorization are distinct mechanisms.

## 5. Connectivity validation

Tests were performed after saving the ACL policy.

| Source | Destination | Port | Observed result |
| --- | --- | --- | --- |
| Personal PC | Proxmox | 8006 | Success |
| Personal PC | Debian Juice Shop | 3000 | Success | 
| Personal PC | Debian Juice Shop | 22 | Success |
| Personal PC | Kali Linux | 22 | Success |
| Kali Linux | Debian Juice Shop | 3000 | HTTP 200 OK |
| Kali Linux | Debian Juice Shop | 22 | TCP port open |
| Kali Linux | Proxmox | 8006 | Connection timed out | 

### Test commands

**Windows PowerShell:**

```powershell
Test-NetConnection 100.121.213.9 -Port 8006
Test-NetConnection 100.119.82.70 -Port 3000
Test-NetConnection 100.119.82.70 -Port 22
Test-NetConnection 100.103.92.50 -Port 22
```

**Kali Linux:**

```bash
curl -I --connect-timeout 5 http://100.119.82.70:3000
nc -vz -w 3 100.119.82.70 22
nc -vz -w 3 100.121.213.9 8006
```

### Results interpretation

- Successful TCP connections confirm that the tested service is reachable.
- HTTP 200 OK confirms that the Juice Shop web application responded.
- The Kali to Proxmox TCP 8006 connection timed out. This is consistent with the intended ACL restriction, but the timeout alone does not prove that the ACL was the cause.
- The inverse host lookup failed: Unknown host message from Netcat is a reverse-DNS warning. It does not prevent testing the IP connection.

## 6. Pending validation

The following devices were offline during the latest Tailscale status check:

- CT100
- Linux Mint VM101
- Windows 11 VM102

Their PC-to-device access permissions are configured but have not yet been validated through connectivity tests.

The PC-to-Kali TCP 22 connection was tested successfully.

The PC-to-Proxmox TCP 22 permission is configured but has not yet been tested.

## 7. Routing and network considerations

Proxmox is not configured as a Tailscale subnet router or exit node.

The Proxmox Tailscale preferences showed:

- AdvertiseRoutes: null
- AdvertiseExitNode: null

Therefore, no subnet route or exit-node advertisement was configured through Proxmox at the time of validation.

Tailscale ACLs control access to tailnet devices and advertised routes. They should not be considered a replacement for the Proxmox firewall or the lab network isolation rules.

## 8. Security considerations

- Keep the catch-all allow rule removed.
- Review ACL changes before saving them.
- Re-test permitted and denied connections after policy changes.
- Keep Tailscale clients updated.
- Avoid sharing authentication tokens, session cookies or private credentials in screenshots and logs.
- Review device IPs if devices are removed and re-enrolled.

## 9. Conclusion

The Tailscale ACL policy was saved successfully. The tested connections behaved consistently with the intended access rules.

The personal Windows 11 PC is the primary administration endpoint. Access from the PC to the Proxmox web interface (TCP 8006) was successful. Kali Linux has restricted access to the Debian Juice Shop VM through TCP 22 and TCP 3000.

Access from Kali Linux to the Proxmox web interface (TCP 8006) timed out, which is consistent with the intended ACL restriction, although the timeout alone does not prove that the ACL caused it.

Validation of CT100, Linux Mint VM101 and Windows 11 VM102 remains pending because those devices were offline during testing. The PC-to-Proxmox TCP 22 permission is also configured but has not yet been tested.
