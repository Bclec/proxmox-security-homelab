# OWASP Juice Shop – SQL Injection Lab

## 1. Project Overview

This project demonstrates a SQL Injection (SQLi) vulnerability in OWASP Juice Shop, followed by a practical remediation and security validation.

The exercise was conducted in an isolated Proxmox homelab environment.

The main objectives were to:

- Understand how SQL Injection works.
- Exploit a vulnerable login endpoint using Burp Suite.
- Analyze HTTP traffic with Wireshark.
- Apply a SQL parameterization fix.
- Validate the remediation by comparing vulnerable and patched instances.

## 2. Lab Environment

| Component | Configuration |
|---|---|
| Hypervisor | Proxmox VE |
| Attacker workstation | Kali Linux |
| Target server | Debian |
| Kali IP | `10.10.10.10` |
| Debian IP | `10.10.10.20` |
| Application | OWASP Juice Shop |
| Vulnerable instance | `10.10.10.20:3000` |
| Patched test instance | `10.10.10.20:3001` |
| Deployment | Docker containers |

Two independent Juice Shop containers were used:

- **Port 3000:** Original vulnerable instance.
- **Port 3001:** Test instance with a patched login SQL query.

## 3. Vulnerability Identification and Exploitation

The login endpoint was tested:

`POST /rest/user/login`

A SQL Injection payload was submitted in the email field:

```sql
' OR 1=1-- 
```

The payload manipulates the SQL condition by introducing a condition that evaluates to true.

### 3.1 Vulnerable Instance – Port 3000

The request was sent using Burp Suite Repeater.

**Observed result:**

- HTTP response: `200 OK`
- Authentication bypass successfully demonstrated.
- The application returned the administrator identity: `admin@juice-sh.op`.

#### Burp Suite – Successful SQL Injection

![Burp Suite HTTP 200](screenshots/SQLi3000Burp200OK.png)

#### Burp Suite – Administrator Authentication

![Administrator authentication result](screenshots/SQLi3000BurpAdmin.png)

## 4. Network Traffic Analysis – Wireshark

Wireshark was used to capture HTTP traffic between Kali Linux and the Debian server.

The captured login request exposed the JSON body, including the SQL Injection payload.

This demonstrated that HTTP traffic on the isolated lab network was readable during packet capture.

#### Wireshark – Vulnerable Instance (Port 3000)

![Wireshark SQL Injection on port 3000](screenshots/SQLi3000Wireshark.png)

## 5. Remediation – Parameterized SQL Queries

The vulnerable login query used direct string interpolation of user-controlled input.

The test instance was modified to use parameterized SQL bindings.

Instead of inserting user input directly into the SQL statement, the application passes the values separately.

Example of the patched query:

```javascript
models.sequelize.query(
  `SELECT * FROM Users WHERE email = $1 AND password = $2 AND deletedAt IS NULL`,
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

This ensures that user-supplied values are treated as data rather than executable SQL syntax within this query.

**Implementation note:** The fix was applied directly to the compiled `build/routes/login.js` file inside the test container. The original TypeScript source was not modified, and the application was not rebuilt.

**Scope:** This remediation addresses the login SQL query only. It does not establish that other application endpoints are free from SQL Injection vulnerabilities.

## 6. Remediation Validation – Port 3001

The exact same SQL Injection payload was submitted to the patched test instance.

**Observed result:**

- HTTP response: `401 Unauthorized`
- Authentication bypass: unsuccessful.
- The application rejected the login attempt.
- Legitimate login using valid credentials: successful on both instances.

#### Burp Suite – SQL Injection Rejected

![Burp Suite HTTP 401](screenshots/SQLi3001Burp.png)

#### Wireshark – Patched Instance (Port 3001)

![Wireshark SQL Injection on port 3001](screenshots/SQLi3001Wireshark.png)

An important observation is that Wireshark still captured the SQL Injection payload on port 3001.

This illustrates the distinction between network visibility and application-layer protection: monitoring can reveal an attack attempt, while parameterized queries prevent the tested SQL injection from being interpreted as SQL code.

## 7. Before and After Comparison

| Test | Vulnerable – Port 3000 | Patched – Port 3001 |
|---|---|---|
| SQLi payload submitted | Yes | Yes |
| HTTP response | `200 OK` | `401 Unauthorized` |
| Administrator authentication | Successful | Rejected |
| Payload visible in Wireshark | Yes | Yes |
| Login SQL query | Direct interpolation | Parameterized query |

The comparison confirms that the tested login SQL Injection was successfully mitigated in the patched test instance.

## 8. Tools and Skills

**Tools**
- Proxmox VE
- Kali Linux
- Debian Linux
- Docker
- Burp Suite
- Wireshark
- OWASP Juice Shop

**Skills demonstrated**
- SQL Injection fundamentals
- HTTP request manipulation
- Burp Suite Repeater testing
- Network traffic analysis
- Docker container management
- SQL parameterized queries
- Vulnerability remediation and validation
- Red Team and Blue Team fundamentals

## 9. Lessons Learned

This exercise demonstrated that:

1. Directly interpolating user-controlled input into SQL queries can introduce SQL Injection vulnerabilities.
2. Parameterized queries help prevent SQL injection by separating data from SQL instructions.
3. Wireshark can expose sensitive information transmitted over unencrypted HTTP.
4. Network monitoring and application-layer protection serve different security purposes.
5. Security remediation should be validated using both negative tests (attack attempts) and positive tests (legitimate application behavior).

## 10. Disclaimer

This project was conducted exclusively in an authorized and isolated homelab environment for educational and cybersecurity training purposes.
