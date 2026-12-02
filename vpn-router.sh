#!/system/bin/sh
#**************************************************************************************
#* Description of development: Android VPN Router and Hotspot Manager                 *
#* Provides internet sharing through the Android hotspot using a VPN connection.      *
#* Manages IP forwarding, routing tables, firewall rules and NAT configuration.       *
#* Supports Wi-Fi and mobile data connectivity with automatic fallback.               *
#**************************************************************************************
#* Code        : JC01                                                                 *
#* Author      : Jaison Carvalho                                                      *
#* Date        : 29/11/2026                                                           *
#* Version     : 1.0                                                                  *
#**************************************************************************************
#* Technical requirements: Android Shell, Magisk (root), iptables, iproute2, Tailscale*
#* Commands: start | stop | restart | status | log                                    *
#* Security: requires root privileges to manage network interfaces and firewall rules.*
#**************************************************************************************
#* History of modifications                                                           *
#* 29/11/2026 | Jaison Carvalho | 1.0 | Initial development                           *
#**************************************************************************************
export PATH=/system/bin:/system/xbin:/data/data/com.termux/files/usr/bin:$PATH
AP=swlan0
TSIP="${TSIP:-}"
TABLE=500
PREF=9000
BASE=/data/local/tmp/vpn-router
PID=$BASE/router.pid
LOG=$BASE/router.log
F=VR2_FORWARD
N=VR2_NAT
M=VR2_MSS
V=VR2_IPV6
umask 077
[ "$(id -u)" = 0 ] || { echo 'Root required'; exit 1; }
mkdir -p "$BASE" || exit 1
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }
vpn() { [ -n "$TSIP" ] || return 0; ip -4 -o addr show | awk -v a="$TSIP/32" '$4==a {print $2; exit}'; }
network() { dumpsys connectivity | awk '/Active default network:/ && !seen++ {print $NF}'; }
ensure() { t=$1; c=$2; shift 2; iptables -w -t "$t" -C "$c" "$@" 2>/dev/null || iptables -w -t "$t" -I "$c" 1 "$@"; }
chain() { iptables -w -t "$1" -N "$2" 2>/dev/null || iptables -w -t "$1" -S "$2" >/dev/null; }
block() {
    ensure filter "$F" -i "$AP" -j DROP || return 1
    ensure filter FORWARD -j "$F" || return 1
    # Temporary guard ahead of any previous allow rules.
    ensure filter FORWARD -i "$AP" -j DROP || return 1
}
setup() {
    chain filter "$F" && chain nat "$N" && chain mangle "$M" || return 1
    block || return 1
    ip6tables -w -N "$V" 2>/dev/null || ip6tables -w -S "$V" >/dev/null || return 1
    ip6tables -w -C "$V" -i "$AP" -j DROP 2>/dev/null || ip6tables -w -A "$V" -i "$AP" -j DROP || return 1
    ip6tables -w -C FORWARD -j "$V" 2>/dev/null || ip6tables -w -I FORWARD 1 -j "$V" || return 1
    ensure nat POSTROUTING -j "$N" && ensure mangle FORWARD -j "$M" || return 1
    settings put global tether_offload_disabled 1
    echo 1 > /proc/sys/net/ipv4/ip_forward
}
apply() {
    dev=$1
    block || return 1
    iptables -w -F "$F" && iptables -w -A "$F" -i "$AP" -j DROP || return 1
    iptables -w -t nat -F "$N" && iptables -w -t mangle -F "$M" || return 1
    ip -4 route replace unreachable default metric 32767 table "$TABLE" || return 1
    ip -4 route del default metric 10 table "$TABLE" 2>/dev/null
    ip -4 rule show | grep -E "^$PREF:.*iif $AP .*lookup $TABLE" >/dev/null || ip -4 rule add pref "$PREF" iif "$AP" lookup "$TABLE" || return 1
    [ -n "$dev" ] || return 0
    ip -4 route replace default dev "$dev" metric 10 table "$TABLE" || return 1
    iptables -w -t nat -A "$N" -o "$dev" -s "$SUBNET" -j MASQUERADE || return 1
    iptables -w -t mangle -A "$M" -i "$AP" -o "$dev" -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu || return 1
    iptables -w -I "$F" 1 -i "$dev" -o "$AP" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT || return 1
    iptables -w -I "$F" 1 -i "$AP" -o "$dev" -j ACCEPT || return 1
    iptables -w -D FORWARD -i "$AP" -j DROP || return 1
}
monitor() {
    last=''
    while :; do
        dev=$(vpn)
        net=$(network)
        SUBNET=$(ip -4 route show dev "$AP" scope link | awk '/src/ {print $1; exit}')
        # Require an actual default route through the VPN for local traffic.
        ip -4 route get 8.8.8.8 2>/dev/null | grep -q "dev $dev " || dev=''
        [ -n "$SUBNET" ] || dev=''
        state="$dev|$net|$SUBNET"
        if [ "$state" != "$last" ] || [ "$(cat /proc/sys/net/ipv4/ip_forward)" != 1 ] || ! iptables -w -C FORWARD -j "$F" 2>/dev/null || ! iptables -w -t nat -C POSTROUTING -j "$N" 2>/dev/null || ! iptables -w -t mangle -C FORWARD -j "$M" 2>/dev/null || ! ip6tables -w -C FORWARD -j "$V" 2>/dev/null || ! ip -4 rule show | grep -q "^$PREF:" || { [ -n "$dev" ] && { ! ip -4 route show table "$TABLE" | grep -q "default dev $dev " || ! iptables -w -C "$F" -i "$AP" -o "$dev" -j ACCEPT 2>/dev/null || ! iptables -w -t nat -C "$N" -o "$dev" -s "$SUBNET" -j MASQUERADE 2>/dev/null; }; }; then
            if setup && apply "$dev"; then last=$state; log "Network=$net VPN=${dev:-blocked} subnet=$SUBNET"; else block; last=''; log 'ERROR applying rules'; fi
        fi
        sleep 5
    done
}
running() { [ -f "$PID" ] && kill -0 "$(cat "$PID")" 2>/dev/null; }
start() {
    running && { echo 'Already running'; return; }
    if [ -n "$(ip -4 route show table "$TABLE" 2>/dev/null)" ] || ip -4 rule show | grep -q "^$PREF:"; then echo 'Table 500 or priority 9000 occupied; stop previous script first'; return 1; fi
    settings get global tether_offload_disabled > "$BASE/offload"
    settings get global mobile_data_always_on > "$BASE/mobile"
    setup || { echo 'Setup failed'; return 1; }
    svc wifi enable
    svc data enable
    settings put global mobile_data_always_on 1
    nohup /system/bin/sh "$0" monitor </dev/null >> "$LOG" 2>&1 &
    echo $! > "$PID"
    echo 'Started; check status and logs'
}
stop() {
    if running; then kill "$(cat "$PID")"; sleep 1; fi
    rm -f "$PID"
    ip -4 rule del pref "$PREF" iif "$AP" lookup "$TABLE" 2>/dev/null
    ip -4 route flush table "$TABLE" 2>/dev/null
    iptables -w -D FORWARD -i "$AP" -j DROP 2>/dev/null
    for pair in "filter FORWARD $F" "nat POSTROUTING $N" "mangle FORWARD $M"; do
        set -- $pair
        iptables -w -t "$1" -D "$2" -j "$3" 2>/dev/null
        iptables -w -t "$1" -F "$3" 2>/dev/null
        iptables -w -t "$1" -X "$3" 2>/dev/null
    done
    ip6tables -w -D FORWARD -j "$V" 2>/dev/null
    ip6tables -w -F "$V" 2>/dev/null
    ip6tables -w -X "$V" 2>/dev/null
    for pair in 'offload tether_offload_disabled' 'mobile mobile_data_always_on'; do
        set -- $pair
        [ -f "$BASE/$1" ] || continue
        val=$(cat "$BASE/$1")
        if [ "$val" = null ]; then settings delete global "$2"; else settings put global "$2" "$val"; fi
    done
    echo 'Stopped; restart hotspot to restore native tethering'
}
case "$1" in
 start) start;; stop) stop;; restart) stop; start;; monitor) monitor;;
 status) running && echo RUNNING || echo STOPPED; echo "VPN=$(vpn) Network=$(network)"; ip -br addr; ip -4 route show table "$TABLE"; iptables -w -L "$F" -nv; iptables -w -t nat -L "$N" -nv; tail -n 15 "$LOG";;
 *) echo "Usage: $0 {start|stop|restart|status}";;
esac
