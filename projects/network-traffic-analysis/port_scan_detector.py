import subprocess
from collections import defaultdict
from datetime import datetime

# Configuration
PCAP_FILE = input("Enter PCAP file path: ")
PORT_THRESHOLD = 20
TIME_WINDOW = 10

# Extraction des paquets SYN initiaux
command = [
    "tshark",
    "-r", PCAP_FILE,
    "-Y", "ip && tcp.flags.syn == 1 && tcp.flags.ack == 0",
    "-T", "fields",
    "-e", "frame.time_epoch",
    "-e", "ip.src",
    "-e", "ip.dst",
    "-e", "tcp.dstport"
]

result = subprocess.run(
    command,
    capture_output=True,
    text=True,
    check=True
)

# Regroupement des événements
connections = defaultdict(list)

for line in result.stdout.splitlines():
    fields = line.split("\t")

    if len(fields) != 4:
        continue

    timestamp, src_ip, dst_ip, dst_port = fields

    event = {
        "timestamp": float(timestamp),
        "src_ip": src_ip,
        "dst_ip": dst_ip,
        "dst_port": int(dst_port)
    }

    connections[(src_ip, dst_ip)].append(event)

# Analyse complète des scans
alert_triggered = False

print("===== NETWORK SCAN ANALYSIS =====")

report_time = datetime.now().astimezone().strftime("%Y-%m-%d %H:%M:%S %Z")
analysis_id = datetime.now().strftime("SOC-%Y%m%d-%H%M%S")

print(f"Report timestamp: {report_time}")
print(f"Analysis ID: {analysis_id}")

for (src_ip, dst_ip), attempts in connections.items():

    attempts.sort(key=lambda event: event["timestamp"])

    unique_ports = {
        event["dst_port"] for event in attempts
    }

    first_seen = attempts[0]["timestamp"]
    last_seen = attempts[-1]["timestamp"]

    duration = last_seen - first_seen

    # Recherche d'une fenêtre de détection
    left = 0
    max_ports_in_window = 0
    max_window_duration = 0

    for right in range(len(attempts)):
        while attempts[right]["timestamp"] - attempts[left]["timestamp"] > TIME_WINDOW:
            left += 1

        window = attempts[left:right + 1]
        window_ports = {
            event["dst_port"] for event in window
        }

        if len(window_ports) > max_ports_in_window:
            max_ports_in_window = len(window_ports)
            max_window_duration = (
                attempts[right]["timestamp"] -
                attempts[left]["timestamp"]
            )

    print(f"\nSource IP: {src_ip}")
    print(f"Analysis time: {report_time}")
    print(f"Destination IP: {dst_ip}")
    print(f"Total SYN packets: {len(attempts)}")
    print(f"Unique destination ports: {len(unique_ports)}")
    print(f"Total scan duration: {duration:.3f} seconds")
    print(f"Max unique ports in {TIME_WINDOW}s: {max_ports_in_window}")

    if max_ports_in_window >= PORT_THRESHOLD:
        alert_triggered = True

        if max_ports_in_window >= 500 and max_window_duration <= 2:
            severity = "HIGH"

        elif max_ports_in_window >= 100:
            severity = "MEDIUM"

        else:
            severity = "LOW"

        print(f"[ALERT] Possible TCP Port Scan detected!")
        print(f"[SEVERITY] {severity}")
        print(f"Detection window duration: {max_window_duration:.3f} seconds")

    else:
        print("[INFO] No port scan detected.")
