#!/usr/bin/env bash
# Copy to config.sh. Never commit config.sh.
SSH_USER="your_ssh_user"
SSH_SERVER="your_ssh_server_or_hostname"
SSH_PORT="22"
SSH_PASS="your_ssh_password"
TUNNEL_LOCAL_IP="127.0.0.1"
PORTS=(8888 8889)
DESTINATIONS=("remote_host_1:3389" "remote_host_2:8006")
NAMES=("service-1" "service-2")
CHECK_INTERVAL=10
RECONNECT_INTERVAL=15
