#!/bin/bash
# OP_SSH_MANAGER - Installer
# Repo: OfficialOnePesewa/OP_SSH_MANAGER
# License: MIT

set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; NC='\033[0m'

INSTALL_DIR="/opt/OP_SSH_MANAGER"
BIN_PATH="/usr/local/bin/OP_SSH_MANAGER"
MENU_SCRIPT="$INSTALL_DIR/menu.sh"
REPO_RAW="https://raw.githubusercontent.com/OfficialOnePesewa/OP_SSH_MANAGER/main"

echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}   OP_SSH_MANAGER Installer              ${NC}"
echo -e "${CYAN}========================================${NC}"

[ "$EUID" -ne 0 ] && { echo -e "${RED}Run as root${NC}"; exit 1; }

# 1. IPv6
echo -e "${YELLOW}[1/6] Disabling IPv6...${NC}"
sysctl -w net.ipv6.conf.all.disable_ipv6=1 >/dev/null 2>&1 || true
sysctl -w net.ipv6.conf.default.disable_ipv6=1 >/dev/null 2>&1 || true
grep -q "^net.ipv6.conf.all.disable_ipv6=1" /etc/sysctl.conf 2>/dev/null || \
    echo "net.ipv6.conf.all.disable_ipv6=1" >> /etc/sysctl.conf
grep -q "^net.ipv6.conf.default.disable_ipv6=1" /etc/sysctl.conf 2>/dev/null || \
    echo "net.ipv6.conf.default.disable_ipv6=1" >> /etc/sysctl.conf
echo -e "${GREEN}✓${NC}"

# 2. apt
echo -e "${YELLOW}[2/6] Updating apt...${NC}"
apt update -y >/dev/null 2>&1
echo -e "${GREEN}✓${NC}"

# 3. packages
echo -e "${YELLOW}[3/6] Installing packages...${NC}"
apt install -y \
    bzip2 gzip coreutils screen curl unzip wget jq \
    python3 python3-pip socat iproute2 nginx stunnel4 \
    ufw iptables cron net-tools openssl uuid-runtime \
    qrencode speedtest-cli 2>/dev/null || true

pip3 install --quiet websockets 2>/dev/null || \
    pip3 install --quiet --break-system-packages websockets 2>/dev/null || true

echo -e "${GREEN}✓${NC}"

# 4. dirs
echo -e "${YELLOW}[4/6] Creating $INSTALL_DIR...${NC}"
mkdir -p "$INSTALL_DIR"/{config,logs,backup,ws,config/tls}
chmod 750 "$INSTALL_DIR"
echo -e "${GREEN}✓${NC}"

# 5. menu
echo -e "${YELLOW}[5/6] Downloading menu.sh...${NC}"
if ! wget -q -O "$MENU_SCRIPT" "$REPO_RAW/menu.sh"; then
    echo -e "${RED}Failed: $REPO_RAW/menu.sh not reachable${NC}"; exit 1
fi
sed -i -e 's/\r$//' "$MENU_SCRIPT"
chmod +x "$MENU_SCRIPT"
echo -e "${GREEN}✓${NC}"

# 6. wrapper
echo -e "${YELLOW}[6/6] Installing 'OP_SSH_MANAGER' command...${NC}"
[ -e "$BIN_PATH" ] && mv "$BIN_PATH" "${BIN_PATH}.bak.$(date +%s)"
cat > "$BIN_PATH" <<'WRAPPER'
#!/bin/bash
INSTALL_DIR="/opt/OP_SSH_MANAGER"
export OP_SSH_MANAGER_HOME="$INSTALL_DIR"
export OP_SSH_MANAGER_LOGS="$INSTALL_DIR/logs"
[ -x "$INSTALL_DIR/menu.sh" ] || { echo "OP_SSH_MANAGER not installed"; exit 1; }
exec "$INSTALL_DIR/menu.sh" "$@"
WRAPPER
chmod 755 "$BIN_PATH"
echo -e "${GREEN}✓ $BIN_PATH${NC}"

ln -sf "$BIN_PATH" /usr/local/bin/opssh
echo -e "${GREEN}✓ alias: /usr/local/bin/opssh → OP_SSH_MANAGER${NC}"

echo ""
echo -e "${CYAN}Conflict check (read-only):${NC}"
for cmd in menu m menu-script vpn panel; do
    command -v "$cmd" >/dev/null 2>&1 && \
        echo -e "  ${YELLOW}'$cmd' exists → other script → untouched${NC}"
done
echo -e "  ${GREEN}'OP_SSH_MANAGER' → $BIN_PATH (yours)${NC}"
echo -e "  ${GREEN}'opssh' alias    → $BIN_PATH (yours)${NC}"

echo ""
echo -e "${GREEN}Install complete — run: OP_SSH_MANAGER  (or opssh)${NC}"
