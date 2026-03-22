#!/bin/bash
#'*************************************************************************************
#* Description of development: SSH Tunnel to open remote desktop from internet        *
#* SSH tunnel to bypass security policies that prevent remote desktop connections     *
#* on external networks.                                                              *
#**************************************************************************************
#* Code        : JC01                                                                 *
#* Author      : Jaison Carvalho                                                      *
#* Date        : 22/03/2026                                                           *
#* Description : Creation of program                                                  *
#* Version     : 1.0                                                                  *
#**************************************************************************************
#*                            History of modifications                                *
#**************************************************************************************
#*                                                                                    *
#*                                                                                    *
#**************************************************************************************
# Configurations
SSH_USER="your_ssh_user"
SSH_SERVER="your_ssh_server"
SSH_PORT="your_ssh_port"
SSH_PASS="your_ssh_password"

# Tunnel mapping
TUNNEL1_LOCAL="0.0.0.0:8888"
TUNNEL1_REMOTE="Application_remote_ip1:Application_remote_port1"

TUNNEL2_LOCAL="0.0.0.0:8889"
TUNNEL2_REMOTE="Application_remote_ip2:Application_remote_port2"

TUNNEL3_LOCAL="0.0.0.0:8890"
TUNNEL3_REMOTE="Application_remote_ip3:Application_remote_port3"

TUNNEL4_LOCAL="0.0.0.0:8006"
TUNNEL4_REMOTE="Application_remote_ip4:Application_remote_port4"

# Function to start the tunnels
start_tunnels() {
    echo "Starting SSH Tunnels..."
    sshpass -p "$SSH_PASS" ssh -o GatewayPorts=yes -f -N \
        -L "$TUNNEL1_LOCAL":"$TUNNEL1_REMOTE" \
        -L "$TUNNEL2_LOCAL":"$TUNNEL2_REMOTE" \
        -L "$TUNNEL3_LOCAL":"$TUNNEL3_REMOTE" \
        -L "$TUNNEL4_LOCAL":"$TUNNEL4_REMOTE" \
        "$SSH_USER"@"$SSH_SERVER" -p "$SSH_PORT"
    echo "Started Tunnels:"
    echo "  Server Port $TUNNEL1_LOCAL -> $TUNNEL1_REMOTE"
    echo "  Laptop Port $TUNNEL2_LOCAL -> $TUNNEL2_REMOTE"
    echo "  Laptop Tailscale Porta $TUNNEL3_LOCAL -> $TUNNEL3_REMOTE"
    echo "  Proxmox Porta $TUNNEL4_LOCAL -> $TUNNEL4_REMOTE"
}

# Function to stop the tunnels
stop_tunnels() {
    echo "Closing SSH tunnels..."
    ps -ef | grep "ssh.*$TUNNEL1_REMOTE" | grep -v grep | awk '{print $2}' | xargs -r kill
    ps -ef | grep "ssh.*$TUNNEL2_REMOTE" | grep -v grep | awk '{print $2}' | xargs -r kill
	ps -ef | grep "ssh.*$TUNNEL3_REMOTE" | grep -v grep | awk '{print $2}' | xargs -r kill
	ps -ef | grep "ssh.*$TUNNEL4_REMOTE" | grep -v grep | awk '{print $2}' | xargs -r kill
    echo "SSH Tunnels closed."
}

case "$1" in
    start)
        start_tunnels
        ;;
    stop)
        stop_tunnels
        ;;
    restart)
        stop_tunnels
        start_tunnels
        ;;
    *)
        echo "Use: $0 {start|stop|restart}"
        ;;
esac
