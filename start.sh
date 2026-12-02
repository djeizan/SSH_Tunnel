#!/bin/bash
#**************************************************************************************
#* Description of development: SSH Tunnel and VPN Router Startup Manager              *
#* Provides centralized manual startup of SSH tunnel and VPN routing services.        *
#* Executes the SSH tunnel as a standard user and the VPN router as root.             *
#* Supports background execution, root validation and individual service logging.     *
#**************************************************************************************
#* Code        : JC01                                                                 *
#* Author      : Jaison Carvalho                                                      *
#* Date        : 02/12/2026                                                           *
#* Version     : 1.0                                                                  *
#**************************************************************************************
#* Technical requirements: Termux, Bash, Magisk (root), nohup, coreutils              *
#* Dependencies: tunnel.sh and vpn-router.sh in the same directory.                   *
#* Commands: manual execution without additional parameters.                          *
#* Security: root privileges are required exclusively for the VPN router service.     *
#**************************************************************************************
#* History of modifications                                                           *
#* 02/12/2026 | Jaison Carvalho | 1.0 | Initial development                           *
#**************************************************************************************

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

cd "$SCRIPT_DIR" || exit 1

# Validar acesso root
su -c "id" > /dev/null || exit 1

# Iniciar tunnel.sh como usuário normal
echo "Iniciando tunnel.sh..."

nohup bash "$SCRIPT_DIR/tunnel.sh" start \
    > "$SCRIPT_DIR/tunnel.log" 2>&1 &

echo "PID: $!"

# Iniciar vpn-router.sh como root
echo "Iniciando vpn-router.sh..."

nohup su -c "$PREFIX/bin/bash '$SCRIPT_DIR/vpn-router.sh' start" \
    > "$SCRIPT_DIR/vpn-router.log" 2>&1 &

echo "PID: $!"

echo "Comandos de inicialização executados."
