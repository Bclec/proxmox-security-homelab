# OWASP Juice Shop – SQL Injection Lab

## 1. Project Overview

This project demonstrates a SQL Injection (SQLi) vulnerability in OWASP Juice Shop, followed by a practical remediation and security validation.

The exercise was performed in an isolated Proxmox homelab environment using:

- **Burp Suite** – HTTP request interception and testing.
- **Wireshark** – Network traffic capture and analysis.
- **Docker** – Running independent Juice Shop instances.
- **Kali Linux** – Security testing workstation.
- **Debian** – Host running the Juice Shop containers.

The objective was to understand how SQL Injection works, identify suspicious network traffic, apply a remediation, and compare the results before and after the fix.

## 2. Lab Environment

| Component | Configuration |
|---|---|
| Kali Linux | `10.10.10.10` |
| Debian server | `10.10.10.20` |
| Vulnerable instance | TCP port `3000` |
| Patched test instance | TCP port `3001` |
| Application | OWASP Juice Shop |
| Network | Isolated Proxmox lab network |

Two independent Juice Shop containers were used:

- Port 3000: Original vulnerable instance.
- Port 3001: Test instance with a patched login SQL query.

## 3. SQL Injection Demonstration

The login endpoint was tested:

`POST /rest/user/login`

A SQL Injection payload was submitted in the email field:

```sql
' OR 1=1-- 
```

### Vulnerable instance – Port 3000

**Observed result:**

- HTTP response: `200 OK`
- Authentication bypass successfully demonstrated.
- The application returned the administrator identity `admin@juice-sh.op`.

This confirmed that the login query was vulnerable to SQL Injection.

### Network traffic analysis

Wireshark was used to capture HTTP traffic between Kali Linux and the Debian server.

The captured request exposed the JSON login body, including the SQL Injection payload.

This demonstrated that HTTP traffic on the isolated lab network was readable during packet capture.

## 4. Remediation

The login SQL query in the test container was modified to use parameterized SQL bindings.

Instead of directly inserting user input into the SQL statement, the application passes the email and password as separate parameters.

Example:

```javascript
models.sequelize.query(
  `SELECT * FROM Users
   WHERE email = $1
   AND password = $2
   AND deletedAt IS NULL`,
  {
    bind: [
      req.body.email || "",
      security.hash(req.body.password || "")
    ],
    model: user_1.UserModel,
    plain: true
  }
)
```

**Important:** This modification was applied to the compiled JavaScript login route inside the test container. It was not a complete source-code rebuild or a comprehensive security fix for the entire application.

## 5. Validation – Before and After

| Test | Port 3000 | Port 3001 |
|---|---|---|
| SQL Injection payload | Accepted | Rejected |
| HTTP response | `200 OK` | `401 Unauthorized` |
| Authentication bypass | Successful | Blocked |

The same payload was used against both instances.

The patched instance rejected the malicious login attempt while the vulnerable instance accepted it.

Wireshark continued to capture the payload on both instances. This illustrates the difference between observing an attack at network level and preventing it at application level.

## 6. Tools and Skills

- SQL Injection fundamentals
- HTTP request analysis
- Burp Suite Repeater
- Wireshark packet inspection
- Docker container management
- SQL parameterized queries
- Basic application security remediation
- Red Team and Blue Team fundamentals

## 7. Screenshots

Evidence will be added to the `screenshots/` directory.

Planned evidence:

- Burp Suite – Successful SQL Injection on port 3000.
- Wireshark – SQL Injection payload captured on port 3000.
- Burp Suite – Rejected SQL Injection on port 3001.
- Wireshark – SQL Injection payload captured on port 3001.

## 8. Lessons Learned

This exercise demonstrated that:

1. Unsanitized user input can lead to SQL Injection vulnerabilities.
2. SQL parameter binding helps prevent user input from being interpreted as SQL code.
3. Network monitoring can expose suspicious HTTP requests.
4. Capturing a malicious request does not automatically mean the application is vulnerable.
5. Security testing should include both exploitation and remediation validation.

---

**Disclaimer:** This project was conducted exclusively in an authorized, isolated homelab environment for educational purposes.
