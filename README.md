# SSH Tunnel Manager for Android

Bash scripts for Termux/Android that maintain SSH local port forwards and can be combined with a rooted Android routing script.

## Security

This repository intentionally contains no real credentials, public IPs, private addresses, or Tailscale addresses. Keep personal settings in the ignored `config.sh` file.

Password authentication is supported for compatibility, but SSH keys are strongly recommended. Do not bind to `0.0.0.0` unless the forwarded ports are protected by a firewall and you understand the exposure.

## Setup

```bash
pkg install openssh sshpass util-linux
cp config.example.sh config.sh
nano config.sh
chmod 700 config.sh tunnel.sh
./tunnel.sh start
```

`config.sh` must define `SSH_USER`, `SSH_SERVER`, `SSH_PORT`, `SSH_PASS`, `TUNNEL_LOCAL_IP`, `PORTS`, `DESTINATIONS`, and `NAMES`. The arrays must have matching lengths.

## Commands

```text
./tunnel.sh start|stop|restart|status|log
```

`start.sh` and `vpn-router.sh` are optional integration scripts for Android/Termux. Review their routing rules and required interfaces before use; they require root and may disrupt existing tethering or firewall configuration.

## License

Free to use and modify. Review the scripts and your local network policy before deployment.
