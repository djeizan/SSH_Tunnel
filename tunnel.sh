#!/usr/bin/env bash
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_FILE="${CONFIG_FILE:-$SCRIPT_DIR/config.sh}"
[ -f "$CONFIG_FILE" ] || { echo "Missing $CONFIG_FILE. Copy config.example.sh to config.sh."; exit 1; }
source "$CONFIG_FILE"
: "${SSH_USER:?Set SSH_USER in config.sh}"; : "${SSH_SERVER:?Set SSH_SERVER in config.sh}"; : "${SSH_PORT:?Set SSH_PORT in config.sh}"; : "${SSH_PASS:?Set SSH_PASS in config.sh}"
: "${TUNNEL_LOCAL_IP:=127.0.0.1}"; : "${CHECK_INTERVAL:=10}"; : "${RECONNECT_INTERVAL:=15}"
umask 077
BASE_DIR="${BASE_DIR:-$HOME/.ssh-tunnel}"
CONTROL_SOCKET="$BASE_DIR/control.sock"; PID_FILE="$BASE_DIR/monitor.pid"; LOG_FILE="$BASE_DIR/tunnel.log"; LOCK_FILE="$BASE_DIR/monitor.lock"; SCRIPT_PATH="$(readlink -f "$0")"
mkdir -p "$BASE_DIR" || exit 1; chmod 700 "$BASE_DIR"
log() { printf '%s | %s\n' "$(date '+%F %T')" "$*" >> "$LOG_FILE"; }
is_connected() { ssh -S "$CONTROL_SOCKET" -O check -p "$SSH_PORT" "$SSH_USER@$SSH_SERVER" >/dev/null 2>&1; }
is_running() { ( flock -n 9 ) 9>"$LOCK_FILE"; [ "$?" -ne 0 ]; }
show_tunnels() { local i; echo "Configured bind: $TUNNEL_LOCAL_IP"; for i in "${!PORTS[@]}"; do printf '  %-10s %s:%s -> %s\n' "${NAMES[i]}" "$TUNNEL_LOCAL_IP" "${PORTS[i]}" "${DESTINATIONS[i]}"; done; }
connect_tunnels() { local i; local -a forwards=(); is_connected && return 0; rm -f "$CONTROL_SOCKET"; for i in "${!PORTS[@]}"; do forwards+=(-L "$TUNNEL_LOCAL_IP:${PORTS[i]}:${DESTINATIONS[i]}"); done; log "Connecting to configured SSH server on port $SSH_PORT"; SSHPASS="$SSH_PASS" sshpass -e ssh -4 -M -S "$CONTROL_SOCKET" -f -N -o ControlPersist=no -o BatchMode=no -o PreferredAuthentications=password,keyboard-interactive -o PubkeyAuthentication=no -o StrictHostKeyChecking=accept-new -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -o ServerAliveCountMax=3 -o ConnectTimeout=10 -o ConnectionAttempts=1 -o NumberOfPasswordPrompts=1 "${forwards[@]}" -p "$SSH_PORT" "$SSH_USER@$SSH_SERVER" 9>&- >>"$LOG_FILE" 2>&1; [ "$?" -eq 0 ] && is_connected && { log "SSH tunnels established"; return 0; }; log "ERROR: SSH connection failed"; return 1; }
disconnect_tunnels() { is_connected && ssh -S "$CONTROL_SOCKET" -O exit -p "$SSH_PORT" "$SSH_USER@$SSH_SERVER" >>"$LOG_FILE" 2>&1 || true; rm -f "$CONTROL_SOCKET"; }
cleanup() { trap - EXIT TERM INT; disconnect_tunnels; rm -f "$PID_FILE"; log "Monitor stopped"; }
monitor() { exec 9>"$LOCK_FILE"; flock -n 9 || exit 1; echo "$$" > "$PID_FILE"; trap 'exit 0' TERM INT; trap cleanup EXIT; log "Monitor started"; while true; do if ! is_connected; then connect_tunnels || { log "Retry in $RECONNECT_INTERVAL seconds"; sleep "$RECONNECT_INTERVAL"; continue; }; fi; sleep "$CHECK_INTERVAL"; done; }
start_tunnels() { local cmd i; for cmd in ssh sshpass flock nohup; do command -v "$cmd" >/dev/null || { echo "Missing dependency: $cmd"; return 1; }; done; is_running && { echo "Monitor already running"; return 0; }; nohup bash "$SCRIPT_PATH" monitor </dev/null >/dev/null 2>&1 & show_tunnels; for ((i=0; i<15; i++)); do is_connected && { echo "SSH connection: CONNECTED"; return 0; }; sleep 1; done; echo "Connection not confirmed; check status and log."; return 1; }
stop_tunnels() { local pid; if is_running; then pid=$(cat "$PID_FILE" 2>/dev/null); [[ "$pid" =~ ^[0-9]+$ ]] && kill -TERM "$pid" || return 1; fi; disconnect_tunnels; rm -f "$PID_FILE"; echo "SSH tunnels stopped"; }
status_tunnels() { is_running && echo "Monitor: RUNNING" || echo "Monitor: STOPPED"; is_connected && echo "SSH connection: CONNECTED" || echo "SSH connection: DISCONNECTED"; show_tunnels; echo "Log: $LOG_FILE"; tail -n 5 "$LOG_FILE" 2>/dev/null; }
case "${1:-}" in start) start_tunnels;; stop) stop_tunnels;; restart) stop_tunnels && start_tunnels;; status) status_tunnels;; log) touch "$LOG_FILE"; tail -n 50 -f "$LOG_FILE";; monitor) monitor;; *) echo "Usage: $0 {start|stop|restart|status|log}"; exit 1;; esac
