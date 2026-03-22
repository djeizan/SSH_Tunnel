SSH Tunnel Script (JC01)
📌 Overview

This project provides a Bash script to create and manage SSH tunnels, allowing secure access to remote services (such as Remote Desktop, applications, or Proxmox) from external networks.

It is especially useful to bypass network restrictions or security policies that block direct inbound connections.

⚙️ Features
Create multiple SSH tunnels in a single command
Support for multiple local-to-remote port mappings
Simple start/stop/restart control
Runs in background mode
Uses sshpass for password-based authentication
🧾 Script Information
Field	Value
Code	JC01
Author	Jaison Carvalho
Version	1.0
Date	22/03/2026
📂 Configuration

Edit the following variables in the script:

SSH_USER="your_ssh_user"
SSH_SERVER="your_ssh_server"
SSH_PORT="your_ssh_port"
SSH_PASS="your_ssh_password"
🔁 Tunnel Mapping

Define your local and remote mappings:

TUNNEL1_LOCAL="0.0.0.0:8888"
TUNNEL1_REMOTE="Application_remote_ip1:Application_remote_port1"

TUNNEL2_LOCAL="0.0.0.0:8889"
TUNNEL2_REMOTE="Application_remote_ip2:Application_remote_port2"

TUNNEL3_LOCAL="0.0.0.0:8890"
TUNNEL3_REMOTE="Application_remote_ip3:Application_remote_port3"

TUNNEL4_LOCAL="0.0.0.0:8006"
TUNNEL4_REMOTE="Application_remote_ip4:Application_remote_port4"
🚀 Usage
▶️ Start tunnels
./script.sh start
⏹️ Stop tunnels
./script.sh stop
🔄 Restart tunnels
./script.sh restart
📦 Requirements

Install dependencies:

sudo apt update
sudo apt install sshpass openssh-client -y
🔐 Security Considerations

⚠️ This script uses password authentication (sshpass), which is not recommended for production environments.

Recommended improvements:
Use SSH key-based authentication instead of passwords
Restrict access using firewall rules
Avoid exposing sensitive ports externally (0.0.0.0)
Use VPN (e.g., Tailscale) for safer access
🧠 How It Works
Uses SSH local port forwarding (ssh -L)
Enables external access via GatewayPorts=yes
Runs in background mode (-f -N)
Identifies and kills active tunnel processes using:
ps
grep
awk
kill
🛠️ Possible Improvements
Add logging (log file output)
Create a systemd service for auto-start
Implement tunnel health checks
Replace sshpass with SSH key authentication
Externalize configuration using .env
📄 License

This project is free to use and modify.

🤝 Contributing

Feel free to fork this repository and submit pull requests with improvements.

📬 Contact

Author: Jaison Carvalho
