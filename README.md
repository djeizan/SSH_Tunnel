# SSH Tunnel and VPN Router for Android

Bash scripts for Termux/Android that maintain SSH local port forwards and route hotspot traffic through a VPN interface. The project is intended for rooted Android devices using Termux and Magisk.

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

## VPN router

`vpn-router.sh` configures IPv4 policy routing, iptables NAT/filter rules, TCP MSS clamping, IPv6 blocking for the hotspot interface, and automatic monitoring of the VPN connection. It is designed to prevent hotspot clients from bypassing the VPN when the VPN route is unavailable.

Requirements:

- Android with root access through Magisk
- Termux with `bash`, `iproute2`, `iptables` and Android `settings`/`svc` commands
- A hotspot interface, configured by default as `swlan0`
- A VPN connection that exposes a local IPv4 address

Before using it, review these values in `vpn-router.sh`:

```bash
AP=swlan0       # Android hotspot interface
TABLE=500       # Dedicated routing table
PREF=9000       # Policy-routing priority
TSIP=""         # Optional VPN address; keep empty to disable address matching
```

The router must be started as root:

```bash
su -c './vpn-router.sh start'
./vpn-router.sh status
su -c './vpn-router.sh stop'
```

Available commands are `start`, `stop`, `restart` and `status`. The script stores temporary state and logs under `/data/local/tmp/vpn-router`.

## Startup integration

`start.sh` starts `tunnel.sh` as the regular Termux user and `vpn-router.sh` as root. Run it from the directory containing all scripts:

```bash
./start.sh
```

This is a convenience script, not a service manager. Check the generated `tunnel.log` and `vpn-router.log` files when troubleshooting.

## Routing and safety warnings

The router changes kernel forwarding, policy routes, firewall chains, hotspot offload settings, Wi-Fi and mobile-data state. It can interrupt tethering or alter existing firewall rules. Test it locally and keep a recovery path before enabling it on a device.

Do not run multiple copies of the router with the same table or rule priority. Stop the previous instance first. Review the hotspot interface name on your Android version, since vendors may use a different name.

To restore the normal configuration, run `vpn-router.sh stop` and restart the hotspot. The script attempts to restore the Android tether-offload and mobile-data settings it saved at startup.

## License

Free to use and modify. Review the scripts and your local network policy before deployment.
