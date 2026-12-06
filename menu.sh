#!/bin/bash
# OP_SSH_MANAGER Dashboard
# Repo: OfficialOnePesewa/OP_SSH_MANAGER
# Isolated under /opt/OP_SSH_MANAGER/ — safe alongside any other panel.

INSTALL_DIR="${OP_SSH_MANAGER_HOME:-/opt/OP_SSH_MANAGER}"
LOG_DIR="${OP_SSH_MANAGER_LOGS:-$INSTALL_DIR/logs}"
CFG_DIR="$INSTALL_DIR/config"
BAK_DIR="$INSTALL_DIR/backup"
WS_DIR="$INSTALL_DIR/ws"
SSH_DB="$CFG_DIR/ssh_accounts.db"
VMESS_DB="$CFG_DIR/vmess.db"
VLESS_DB="$CFG_DIR/vless.db"
TROJAN_DB="$CFG_DIR/trojan.db"
SS_DB="$CFG_DIR/ss.db"
LOG_FILE="$LOG_DIR/op-ssh-manager.log"
XRAY_CFG="/usr/local/etc/xray/config.json"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; WHITE='\033[1;37m'; NC='\033[0m'

mkdir -p "$LOG_DIR" "$CFG_DIR" "$BAK_DIR" "$WS_DIR" "$CFG_DIR/tls"
touch "$SSH_DB" "$VMESS_DB" "$VLESS_DB" "$TROJAN_DB" "$SS_DB"
log() { echo "$(date '+%F %T') | $*" >> "$LOG_FILE"; }
pause() { echo ""; read -rp "Press Enter to return..." _; }
need_root() { [ "$EUID" -ne 0 ] && { echo -e "${RED}Run as root${NC}"; exit 1; }; }

# ══════════════════════════════════════════════════════
show_menu() {
    clear
    echo -e "${CYAN}╔══════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${WHITE}        OP_SSH_MANAGER                    ${CYAN}║${NC}"
    echo -e "${CYAN}║${WHITE}        OfficialOnePesewa                 ${CYAN}║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════╝${NC}"
    echo -e "  ${GREEN} 1.${NC} System Info"
    echo -e "  ${GREEN} 2.${NC} SSH Account Manager"
    echo -e "  ${GREEN} 3.${NC} SSH-WS Tunnel (Port 80 + 443 TLS)"
    echo -e "  ${GREEN} 4.${NC} Xray (VMess / VLESS)"
    echo -e "  ${GREEN} 5.${NC} Trojan-Go"
    echo -e "  ${GREEN} 6.${NC} Shadowsocks"
    echo -e "  ${GREEN} 7.${NC} WireGuard"
    echo -e "  ${GREEN} 8.${NC} Bandwidth Limiter"
    echo -e "  ${GREEN} 9.${NC} Change DNS"
    echo -e "  ${GREEN}10.${NC} Speed Test"
    echo -e "  ${GREEN}11.${NC} Restart Services"
    echo -e "  ${GREEN}12.${NC} Backup Configs"
    echo -e "  ${GREEN}13.${NC} View OP_SSH_MANAGER Logs"
    echo -e "  ${GREEN}14.${NC} Update Packages"
    echo -e "  ${GREEN}15.${NC} Reboot"
    echo -e "  ${GREEN} 0.${NC} Exit"
    echo -e "${CYAN}──────────────────────────────────────────${NC}"
    read -rp "Select [0-15]: " c
    case "$c" in
        1)  sys_info ;;
        2)  ssh_menu ;;
        3)  ws_menu ;;
        4)  xray_menu ;;
        5)  trojan_menu ;;
        6)  ss_menu ;;
        7)  wg_menu ;;
        8)  bw_menu ;;
        9)  dns_menu ;;
        10) speed_test ;;
        11) restart_svc ;;
        12) backup_cfg ;;
        13) view_logs ;;
        14) update_pkgs ;;
        15) reboot_now ;;
        0)  log "Menu closed"; exit 0 ;;
        *)  echo -e "${RED}Invalid${NC}"; sleep 1 ;;
    esac
}

# ────────── 1. SYSTEM INFO ──────────
sys_info() {
    clear
    echo -e "${CYAN}── System Information ──${NC}"
    echo "Hostname : $(hostname)"
    echo "Uptime   : $(uptime -p 2>/dev/null || uptime)"
    echo "OS       : $(. /etc/os-release && echo "$PRETTY_NAME")"
    echo "Kernel   : $(uname -r)"
    echo "CPU      : $(nproc) core(s)"
    echo "RAM      : $(free -h | awk '/^Mem:/{print $3"/"$2}')"
    echo "Disk     : $(df -h / | awk 'NR==2{print $3"/"$2" ("$5" used)"}')"
    echo "Public IP: $(curl -s --max-time 3 ifconfig.me || echo n/a)"
    pause
}

# ────────── 2. SSH MANAGER ──────────
ssh_menu() {
    while true; do
        clear
        echo -e "${CYAN}── SSH Account Manager ──${NC}"
        echo "  1. Create"; echo "  2. Delete"; echo "  3. List"; echo "  0. Back"
        read -rp "Choice: " c
        case "$c" in
        1) read -rp "Username: " u
           [ -z "$u" ] && { pause; continue; }
           id "$u" &>/dev/null && { echo -e "${RED}Exists${NC}"; pause; continue; }
           read -rsp "Password: " p; echo
           read -rp "Expiry days [30]: " d; d=${d:-30}
           useradd -m -s /bin/bash -e "$(date -d "+$d days" +%F)" "$u"
           echo "$u:$p" | chpasswd
           echo "$u|$(date +%F)|$(date -d "+$d days" +%F)" >> "$SSH_DB"
           log "SSH created: $u"
           echo -e "${GREEN}✓ $u created (expires in $d days)${NC}"; pause ;;
        2) read -rp "Username: " u
           id "$u" &>/dev/null || { echo -e "${RED}Not found${NC}"; pause; continue; }
           userdel -r "$u" 2>/dev/null
           grep -v "^$u|" "$SSH_DB" > "$SSH_DB.t" && mv "$SSH_DB.t" "$SSH_DB"
           log "SSH deleted: $u"; echo -e "${GREEN}✓ Deleted${NC}"; pause ;;
        3) clear
           echo -e "${CYAN}── SSH Accounts ──${NC}"
           printf "%-20s %-12s %-12s\n" USER CREATED EXPIRES
           printf "%-20s %-12s %-12s\n" ──── ─────── ───────
           awk -F'|' '{printf "%-20s %-12s %-12s\n",$1,$2,$3}' "$SSH_DB"
           pause ;;
        0) return ;;
        esac
    done
}

# ────────── 3. SSH-WS TUNNEL (PORT 80 + 443 · GHANA ISP) ──────────
ws_menu() {
    WS_SVC="op-ssh-manager-ws"
    WS_BACKEND_PORT=8880
    WS_PATH="/opssh"
    WS_NGINX_CONF="/etc/nginx/conf.d/op-ssh-manager-ws.conf"
    WS_PORT_FILE="$CFG_DIR/ws_port"
    WS_PATH_FILE="$CFG_DIR/ws_path"
    WS_CERT_DIR="$CFG_DIR/tls"
    WS_CERT="$WS_CERT_DIR/op-ssh-manager.crt"
    WS_KEY="$WS_CERT_DIR/op-ssh-manager.key"

    echo "80,443" > "$WS_PORT_FILE"
    echo "$WS_PATH" > "$WS_PATH_FILE"
    mkdir -p "$WS_CERT_DIR"; chmod 700 "$WS_CERT_DIR"

    gen_cert() {
        mkdir -p "$WS_CERT_DIR"
        openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
            -keyout "$WS_KEY" -out "$WS_CERT" \
            -subj "/C=GH/ST=GreaterAccra/L=Accra/O=OfficialOnePesewa/CN=OP_SSH_MANAGER" \
            >/dev/null 2>&1
        chmod 600 "$WS_KEY"
        chmod 644 "$WS_CERT"
        log "Self-signed cert regenerated"
        echo -e "${GREEN}✓ Cert regenerated${NC}"
        echo "  CRT: $WS_CERT"
        echo "  KEY: $WS_KEY"
        echo "  Valid: 10 years"
    }

    build_nginx_conf() {
        [ -f "$WS_CERT" ] || gen_cert >/dev/null
        cat > "$WS_NGINX_CONF" <<NGINX
# OP_SSH_MANAGER SSH-WS — isolated, do not edit by hand
map \$http_upgrade \$op_ssh_mgr_upgrade {
    default upgrade;
    ''      close;
}

server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;

    location $WS_PATH {
        proxy_pass http://127.0.0.1:$WS_BACKEND_PORT;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$op_ssh_mgr_upgrade;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_read_timeout 86400;
        proxy_send_timeout 86400;
    }
    location / {
        return 200 'OP_SSH_MANAGER ok\n';
        add_header Content-Type text/plain;
    }
}

server {
    listen 443 ssl default_server;
    listen [::]:443 ssl default_server;
    server_name _;

    ssl_certificate     $WS_CERT;
    ssl_certificate_key $WS_KEY;
    ssl_protocols       TLSv1.2 TLSv1.3;
    ssl_ciphers         HIGH:!aNULL:!MD5;
    ssl_session_cache   shared:op_ssh_mgr_ssl:10m;
    ssl_session_timeout 1d;

    location $WS_PATH {
        proxy_pass http://127.0.0.1:$WS_BACKEND_PORT;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$op_ssh_mgr_upgrade;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_read_timeout 86400;
        proxy_send_timeout 86400;
    }
    location / {
        return 200 'OP_SSH_MANAGER secure ok\n';
        add_header Content-Type text/plain;
    }
}
NGINX
    }

    while true; do
        clear
        echo -e "${CYAN}── SSH-WS Tunnel (Ghana · 80 + 443) ──${NC}"
        echo "  Port 80  : ${YELLOW}plain HTTP${NC}       (nginx → 127.0.0.1:$WS_BACKEND_PORT)"
        echo "  Port 443 : ${YELLOW}self-signed TLS${NC} (nginx → 127.0.0.1:$WS_BACKEND_PORT)"
        echo "  WS path  : ${YELLOW}$WS_PATH${NC}"
        echo "  Cert     : $WS_CERT"
        echo ""
        echo "  1. Install / rebuild tunnel (80 + 443)"
        echo "  2. Regenerate self-signed cert"
        echo "  3. Stop tunnel"
        echo "  4. Show status"
        echo "  5. Show client payload (80 + 443)"
        echo "  0. Back"
        read -rp "Choice: " c
        case "$c" in
        1)  cat > "$WS_DIR/ws.py" <<'PY'
import asyncio, websockets, os
WS_PORT  = int(os.environ.get("WS_PORT", "8880"))
SSH_HOST = "127.0.0.1"; SSH_PORT = 22

async def handle(ws):
    try:
        reader, writer = await asyncio.open_connection(SSH_HOST, SSH_PORT)
    except Exception:
        await ws.close(); return
    async def w2s():
        try:
            async for msg in ws:
                data = msg.encode() if isinstance(msg, str) else msg
                writer.write(data); await writer.drain()
        except Exception: pass
    async def s2w():
        try:
            while True:
                data = await reader.read(4096)
                if not data: break
                await ws.send(data.decode("latin-1"))
        except Exception: pass
    await asyncio.gather(w2s(), s2w())
    try: writer.close()
    except Exception: pass

async def main():
    async with websockets.serve(handle, "127.0.0.1", WS_PORT):
        print(f"[op-ssh-manager-ws] 127.0.0.1:{WS_PORT}")
        await asyncio.Future()

asyncio.run(main())
PY
            chmod 755 "$WS_DIR/ws.py"

            cat > "/etc/systemd/system/$WS_SVC.service" <<EOF
[Unit]
Description=OP_SSH_MANAGER SSH-WS backend
After=network.target

[Service]
Environment=WS_PORT=$WS_BACKEND_PORT
ExecStart=/usr/bin/python3 $WS_DIR/ws.py
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF
            systemctl daemon-reload
            systemctl enable "$WS_SVC" >/dev/null 2>&1
            systemctl restart "$WS_SVC"

            apt install -y nginx >/dev/null 2>&1
            build_nginx_conf

            if nginx -t 2>/dev/null; then
                systemctl enable nginx >/dev/null 2>&1
                systemctl reload nginx 2>/dev/null || systemctl restart nginx
                log "SSH-WS installed on :80 + :443 path $WS_PATH"
                clear
                echo -e "${GREEN}✓ SSH-WS live on port 80 (plain) and 443 (self-signed TLS)${NC}"
                echo "  Path: $WS_PATH"
                echo ""
                echo "  Test 80 : curl -i http://\$(hostname -I | awk '{print \$1}')$WS_PATH"
                echo "  Test 443: curl -ik https://\$(hostname -I | awk '{print \$1}')$WS_PATH"
            else
                echo -e "${RED}nginx test failed${NC}"
                echo "Likely another panel owns default_server on :80 or :443."
                echo "Free it:  sed -i 's/listen 80 default_server;/listen 80;/;s/listen 443 ssl default_server;/listen 443 ssl;/' <other.conf>"
                echo "Then:     nginx -t && systemctl reload nginx"
            fi
            pause ;;
        2)  gen_cert
            build_nginx_conf
            nginx -t 2>/dev/null && systemctl reload nginx 2>/dev/null && \
                echo -e "${GREEN}✓ nginx reloaded with new cert${NC}" || \
                echo -e "${RED}nginx reload failed — check nginx -t${NC}"
            pause ;;
        3)  systemctl stop "$WS_SVC"   2>/dev/null
            systemctl disable "$WS_SVC" 2>/dev/null
            rm -f "$WS_NGINX_CONF"
            nginx -t 2>/dev/null && systemctl reload nginx 2>/dev/null
            log "SSH-WS stopped"
            echo -e "${GREEN}✓ Stopped${NC}"
            echo "  Cert files kept in $WS_CERT_DIR"
            echo "  Full removal: rm -rf $WS_CERT_DIR"
            pause ;;
        4)  echo -e "${CYAN}── Python backend ──${NC}"
            systemctl status "$WS_SVC" --no-pager 2>/dev/null | head -6
            echo ""
            echo -e "${CYAN}── Listeners ──${NC}"
            ss -tlnp | grep -E ':80 |:443 |:8880 ' || echo "none"
            echo ""
            echo -e "${CYAN}── nginx ──${NC}"
            systemctl is-active nginx 2>/dev/null
            echo ""
            echo -e "${CYAN}── Cert ──${NC}"
            [ -f "$WS_CERT" ] && \
                openssl x509 -in "$WS_CERT" -noout -subject -dates 2>/dev/null || \
                echo "No cert yet"
            pause ;;
        5)  local ip; ip=$(curl -s --max-time 3 ifconfig.me || echo "YOUR-VPS-IP")
            clear
            echo -e "${CYAN}── Port 80 payload (plain HTTP WS) ──${NC}"
            cat <<P80
CONNECT [host_port] HTTP/1.1[crlf]Host: ${ip}[crlf]Upgrade: websocket[crlf]Connection: Upgrade[crlf]Sec-WebSocket-Key: SGVsbG9Xb3JsZA==[crlf]Sec-WebSocket-Version: 13[crlf][crlf]
P80
            echo ""
            echo -e "${CYAN}── Port 443 payload (TLS · self-signed OK) ──${NC}"
            cat <<P443
CONNECT [host_port] HTTP/1.1[crlf]Host: ${ip}[crlf]Upgrade: websocket[crlf]Connection: Upgrade[crlf]Sec-WebSocket-Key: SGVsbG9Xb3JsZA==[crlf]Sec-WebSocket-Version: 13[crlf][crlf]
P443
            echo ""
            echo -e "${YELLOW}SSH settings (both ports):${NC}"
            echo "  Host     : ${ip}"
            echo "  Port     : 80  (plain)  OR  443  (TLS)"
            echo "  WS Path  : ${WS_PATH}"
            echo "  WS Host  : ${ip}"
            echo "  SNI      : ${ip}   (if asked)"
            echo "  Verify   : OFF       (self-signed — must be off)"
            echo ""
            echo -e "${YELLOW}v2rayN / NekoBox:${NC}"
            echo "  address : ${ip}"
            echo "  port    : 443"
            echo "  path    : ${WS_PATH}"
            echo "  host    : ${ip}"
            echo "  network : ws"
            echo "  security: tls"
            echo "  allowInsecure: true"
            pause ;;
        0) return ;;
        esac
    done
}

# ────────── 4. XRAY (VMess / VLESS) ──────────
ensure_xray() {
    command -v xray &>/dev/null && return 0
    read -rp "Xray not installed. Install? [y/N]: " a
    [[ "$a" =~ ^[Yy]$ ]] || return 1
    bash -c "$(curl -sL https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install >/dev/null 2>&1
    log "Xray installed"
    return 0
}
xray_init_cfg() {
    mkdir -p "$(dirname $XRAY_CFG)"
    [ -f "$XRAY_CFG" ] && return
    cat > "$XRAY_CFG" <<'JSON'
{
  "log": {"loglevel": "warning"},
  "inbounds": [],
  "outbounds": [{"protocol": "freedom", "tag": "direct"}]
}
JSON
}
xray_menu() {
    ensure_xray || { pause; return; }
    xray_init_cfg
    while true; do
        clear
        echo -e "${CYAN}── Xray Manager ──${NC}"
        echo "  1. Create VMess user"
        echo "  2. Create VLESS user"
        echo "  3. List users"
        echo "  4. Restart xray"
        echo "  5. Show status"
        echo "  6. Delete user"
        echo "  0. Back"
        read -rp "Choice: " c
        case "$c" in
        1)  xray_add_user vmess ;;
        2)  xray_add_user vless ;;
        3)  clear
            echo -e "${CYAN}── VMess ──${NC}"; cat "$VMESS_DB" 2>/dev/null
            echo ""; echo -e "${CYAN}── VLESS ──${NC}"; cat "$VLESS_DB" 2>/dev/null
            pause ;;
        4)  systemctl restart xray && log "Xray restart" && \
            echo -e "${GREEN}✓${NC}"; pause ;;
        5)  systemctl status xray --no-pager | head -15; pause ;;
        6)  read -rp "UUID to remove: " id
            jq --arg id "$id" \
               '(.inbounds[].settings.clients) |= map(select(.id != $id))' \
               "$XRAY_CFG" > "$XRAY_CFG.t" && mv "$XRAY_CFG.t" "$XRAY_CFG"
            grep -v "^$id|" "$VMESS_DB" > "$VMESS_DB.t"; mv "$VMESS_DB.t" "$VMESS_DB"
            grep -v "^$id|" "$VLESS_DB" > "$VLESS_DB.t"; mv "$VLESS_DB.t" "$VLESS_DB"
            systemctl restart xray
            log "Xray user deleted: $id"
            echo -e "${GREEN}✓ Removed${NC}"; pause ;;
        0) return ;;
        esac
    done
}
xray_add_user() {
    local proto="$1"
    read -rp "Username/tag (optional): " tag; tag=${tag:-user$RANDOM}
    read -rp "WS path [/${proto}]: " wpath; wpath=${wpath:-/$proto}
    local port
    if [ "$proto" = "vmess" ]; then port=$(( 10000 + RANDOM % 100 )); else port=$(( 20000 + RANDOM % 100 )); fi
    local uuid; uuid=$(cat /proc/sys/kernel/random/uuid)
    local pubip; pubip=$(curl -s --max-time 3 ifconfig.me || echo 0.0.0.0)

    if [ "$proto" = "vmess" ]; then
        jq --arg u "$uuid" --argjson p "$port" --arg path "$wpath" \
           '.inbounds += [{"port":$p,"protocol":"vmess","settings":{"clients":[{"id":$u,"alterId":0}]},"streamSettings":{"network":"ws","wsSettings":{"path":$path}}}]' \
           "$XRAY_CFG" > "$XRAY_CFG.t" && mv "$XRAY_CFG.t" "$XRAY_CFG"
        echo "$uuid|$tag|$port|$wpath|$(date +%F)" >> "$VMESS_DB"
        local json=$(printf '{"v":"2","ps":"%s","add":"%s","port":"%s","id":"%s","aid":"0","net":"ws","path":"%s","tls":""}' \
                     "$tag" "$pubip" "$port" "$uuid" "$wpath" | base64 -w0)
        systemctl restart xray >/dev/null 2>&1
        log "VMess $tag created on $port"
        clear
        echo -e "${GREEN}✓ VMess: $tag${NC}"
        echo "  UUID : $uuid"
        echo "  Port : $port"
        echo "  Path : $wpath"
        echo "  Link : vmess://$json"
        echo "$json" | base64 -d | qrencode -t ANSIUTF8 2>/dev/null
    else
        jq --arg u "$uuid" --argjson p "$port" --arg path "$wpath" \
           '.inbounds += [{"port":$p,"protocol":"vless","settings":{"clients":[{"id":$u,"flow":""}],"decryption":"none"},"streamSettings":{"network":"ws","wsSettings":{"path":$path}}}]' \
           "$XRAY_CFG" > "$XRAY_CFG.t" && mv "$XRAY_CFG.t" "$XRAY_CFG"
        echo "$uuid|$tag|$port|$wpath|$(date +%F)" >> "$VLESS_DB"
        systemctl restart xray >/dev/null 2>&1
        log "VLESS $tag created on $port"
        clear
        echo -e "${GREEN}✓ VLESS: $tag${NC}"
        echo "  UUID : $uuid"
        echo "  Port : $port"
        echo "  Path : $wpath"
        echo "  Link : vless://$uuid@$pubip:$port?encryption=none&security=none&type=ws&path=$wpath#$tag"
        echo "vless://$uuid@$pubip:$port?encryption=none&security=none&type=ws&path=$wpath#$tag" | \
            qrencode -t ANSIUTF8 2>/dev/null
    fi
    pause
}

# ────────── 5. TROJAN-GO ──────────
TROJAN_CFG="/etc/trojan-go/config.json"
TROJAN_SVC="trojan-go"
trojan_menu() {
    while true; do
        clear
        echo -e "${CYAN}── Trojan-Go Manager ──${NC}"
        echo "  1. Install Trojan-Go"
        echo "  2. Create user"
        echo "  3. List users"
        echo "  4. Restart"
        echo "  5. Status"
        echo "  0. Back"
        read -rp "Choice: " c
        case "$c" in
        1)
            local ver="0.10.6"
            local arch; arch=$(uname -m)
            case "$arch" in x86_64) arch="amd64";; aarch64) arch="arm64";; *) echo "Unsupported"; pause; continue;; esac
            cd /tmp
            wget -q "https://github.com/p4gefau1t/trojan-go/releases/download/v${ver}/trojan-go-linux-${arch}.zip" -O trojan.zip || \
                { echo -e "${RED}Download failed${NC}"; pause; continue; }
            unzip -oq trojan.zip
            install -m 755 trojan-go/trojan-go /usr/local/bin/trojan-go
            mkdir -p /etc/trojan-go
            read -rp "Trojan port [443]: " tport; tport=${tport:-443}
            read -rp "WS path [/trojan]: " tpath; tpath=${tpath:-/trojan}
            cat > "$TROJAN_CFG" <<JSON
{
  "run_type": "server",
  "local_addr": "0.0.0.0",
  "local_port": ${tport},
  "remote_addr": "127.0.0.1",
  "remote_port": 80,
  "password": ["op-ssh-manager-init"],
  "ssl": {"cert": "", "key": ""},
  "websocket": {"enabled": true, "path": "${tpath}"}
}
JSON
            cat > "/etc/systemd/system/$TROJAN_SVC.service" <<EOF
[Unit]
Description=Trojan-Go
After=network.target

[Service]
ExecStart=/usr/local/bin/trojan-go -config $TROJAN_CFG
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF
            systemctl daemon-reload
            systemctl enable "$TROJAN_SVC" >/dev/null 2>&1
            systemctl start "$TROJAN_SVC"
            log "Trojan-Go installed port $tport path $tpath"
            echo -e "${GREEN}✓ Installed${NC}"
            pause ;;
        2)
            [ -f "$TROJAN_CFG" ] || { echo -e "${RED}Install first${NC}"; pause; continue; }
            read -rp "Username: " tag
            local pw; pw=$(openssl rand -hex 8)
            jq --arg pw "$pw" '.password += [$pw]' "$TROJAN_CFG" > "$TROJAN_CFG.t" && \
                mv "$TROJAN_CFG.t" "$TROJAN_CFG"
            local port path
            port=$(jq -r '.local_port' "$TROJAN_CFG")
            path=$(jq -r '.websocket.path // "/trojan"' "$TROJAN_CFG")
            local ip; ip=$(curl -s --max-time 3 ifconfig.me || echo 0.0.0.0)
            echo "$tag|$pw|$port|$path|$(date +%F)" >> "$TROJAN_DB"
            systemctl restart "$TROJAN_SVC" >/dev/null 2>&1
            log "Trojan user: $tag"
            echo -e "${GREEN}✓ $tag${NC}"
            echo "  Password: $pw"
            echo "  Link: trojan://$pw@$ip:$port?type=ws&path=$path#$tag"
            pause ;;
        3)  clear; printf "%-15s %-18s %-6s %-10s\n" USER PASS PORT PATH
            awk -F'|' '{printf "%-15s %-18s %-6s %-10s\n",$1,$2,$3,$4}' "$TROJAN_DB"
            pause ;;
        4)  systemctl restart "$TROJAN_SVC" && echo -e "${GREEN}✓${NC}"; pause ;;
        5)  systemctl status "$TROJAN_SVC" --no-pager | head -12; pause ;;
        0) return ;;
        esac
    done
}

# ────────── 6. SHADOWSOCKS ──────────
SS_CFG="/etc/shadowsocks-libev/config.json"
SS_SVC="shadowsocks-libev"
ss_menu() {
    while true; do
        clear
        echo -e "${CYAN}── Shadowsocks Manager ──${NC}"
        echo "  1. Install Shadowsocks"
        echo "  2. Add user (port+password)"
        echo "  3. List users"
        echo "  4. Restart"
        echo "  5. Status"
        echo "  0. Back"
        read -rp "Choice: " c
        case "$c" in
        1)
            apt install -y shadowsocks-libev >/dev/null 2>&1
            mkdir -p /etc/shadowsocks-libev
            read -rp "Base port [8388]: " bport; bport=${bport:-8388}
            cat > "$SS_CFG" <<JSON
{
  "server": "0.0.0.0",
  "server_port": ${bport},
  "password": "op-ssh-manager-init",
  "timeout": 300,
  "method": "aes-256-gcm",
  "mode": "tcp_and_udp"
}
JSON
            systemctl enable "$SS_SVC" >/dev/null 2>&1
            systemctl restart "$SS_SVC"
            log "Shadowsocks installed port $bport"
            echo -e "${GREEN}✓ Installed${NC}"; pause ;;
        2)
            [ -f "$SS_CFG" ] || { echo -e "${RED}Install first${NC}"; pause; continue; }
            read -rp "Port [unique]: " port
            read -rp "Method [aes-256-gcm]: " m; m=${m:-aes-256-gcm}
            local pw; pw=$(openssl rand -base64 12 | tr -d '/+=' | head -c 16)
            local ip; ip=$(curl -s --max-time 3 ifconfig.me || echo 0.0.0.0)
            cat > "/etc/shadowsocks-libev/ss-${port}.json" <<JSON
{"server":"0.0.0.0","server_port":${port},"password":"${pw}","timeout":300,"method":"${m}","mode":"tcp_and_udp"}
JSON
            cat > "/etc/systemd/system/ss-${port}.service" <<EOF
[Unit]
Description=Shadowsocks on ${port}
After=network.target

[Service]
ExecStart=/usr/bin/ss-server -c /etc/shadowsocks-libev/ss-${port}.json
Restart=always

[Install]
WantedBy=multi-user.target
EOF
            systemctl daemon-reload
            systemctl enable "ss-${port}" >/dev/null 2>&1
            systemctl start "ss-${port}"
            echo "$port|$pw|$m|$(date +%F)" >> "$SS_DB"
            local link; link=$(echo -n "${m}:${pw}@${ip}:${port}" | base64 -w0)
            log "SS user port $port"
            echo -e "${GREEN}✓ Port $port${NC}"
            echo "  Password: $pw"
            echo "  Link: ss://$link#op-ssh-manager-$port"
            pause ;;
        3)  clear; printf "%-8s %-20s %-15s\n" PORT PASSWORD METHOD
            awk -F'|' '{printf "%-8s %-20s %-15s\n",$1,$2,$3}' "$SS_DB"
            pause ;;
        4)  systemctl restart "$SS_SVC" 2>/dev/null
            for svc in $(ls /etc/systemd/system/ss-*.service 2>/dev/null | xargs -n1 basename 2>/dev/null); do
                systemctl restart "${svc%.service}" 2>/dev/null
            done
            echo -e "${GREEN}✓ All restarted${NC}"; pause ;;
        5)  systemctl status "$SS_SVC" --no-pager 2>/dev/null | head -12
            for svc in $(ls /etc/systemd/system/ss-*.service 2>/dev/null | xargs -n1 basename 2>/dev/null); do
                echo ""; systemctl status "${svc%.service}" --no-pager 2>/dev/null | head -6
            done
            pause ;;
        0) return ;;
        esac
    done
}

# ────────── 7. WIREGUARD ──────────
wg_menu() {
    if ! command -v wg &>/dev/null; then
        clear
        echo -e "${YELLOW}WireGuard not installed${NC}"
        read -rp "Install? [y/N]: " a
        [[ "$a" =~ ^[Yy]$ ]] && apt install -y wireguard qrencode >/dev/null 2>&1 && \
            log "WireGuard installed" && echo -e "${GREEN}✓${NC}"
        pause; return
    fi
    while true; do
        clear
        echo -e "${CYAN}── WireGuard Manager ──${NC}"
        echo "  1. Create client"
        echo "  2. List clients"
        echo "  3. Delete client"
        echo "  4. Show server config"
        echo "  0. Back"
        read -rp "Choice: " c
        case "$c" in
        1) read -rp "Client name: " n; [ -z "$n" ] && { pause; continue; }
           mkdir -p /etc/wireguard
           if [ ! -f /etc/wireguard/wg0.conf ]; then
               echo -e "${RED}wg0.conf missing — configure WireGuard first${NC}"
               pause; continue
           fi
           wg genkey | tee "/etc/wireguard/$n.key" | wg pubkey > "/etc/wireguard/$n.pub"
           cp "/etc/wireguard/$n.key" "$BAK_DIR/wg-$n-$(date +%s).key"
           log "WG client: $n"
           echo -e "${GREEN}✓ $n created${NC}"; pause ;;
        2) ls -1 /etc/wireguard/*.pub 2>/dev/null | xargs -n1 basename 2>/dev/null | sed 's/.pub//'
           pause ;;
        3) read -rp "Name: " n
           rm -f "/etc/wireguard/$n.key" "/etc/wireguard/$n.pub"
           log "WG deleted: $n"; echo -e "${GREEN}✓${NC}"; pause ;;
        4) cat /etc/wireguard/wg0.conf 2>/dev/null || echo "Missing"; pause ;;
        0) return ;;
        esac
    done
}

# ────────── 8. BANDWIDTH LIMITER ──────────
bw_menu() {
    local IFACE; IFACE=$(ip -o -4 route show to default | awk '{print $5}' | head -1)
    while true; do
        clear
        echo -e "${CYAN}── Bandwidth Limiter ──${NC}"
        echo "  Interface: ${YELLOW}$IFACE${NC}"
        echo "  1. Apply limit (Mbit/s)"
        echo "  2. Remove limit"
        echo "  3. Show current rules"
        echo "  0. Back"
        read -rp "Choice: " c
        case "$c" in
        1) read -rp "Download limit Mbit/s [100]: " dl; dl=${dl:-100}
           read -rp "Upload limit Mbit/s [100]: " ul; ul=${ul:-100}
           tc qdisc del dev "$IFACE" root 2>/dev/null
           tc qdisc add dev "$IFACE" root handle 1: htb default 10
           tc class add dev "$IFACE" parent 1: classid 1:10 htb rate "${dl}mbit"
           tc qdisc add dev "$IFACE" handle ffff: ingress
           tc filter add dev "$IFACE" parent ffff: protocol ip u32 match u32 0 0 \
              police rate "${ul}mbit" burst 32k drop flowid :1
           log "BW limit $dl/$ul Mbit on $IFACE"
           echo -e "${GREEN}✓ Applied${NC}"; pause ;;
        2) tc qdisc del dev "$IFACE" root 2>/dev/null
           tc qdisc del dev "$IFACE" ingress 2>/dev/null
           log "BW limit removed"
           echo -e "${GREEN}✓ Removed${NC}"; pause ;;
        3) tc qdisc show dev "$IFACE"; tc class show dev "$IFACE"; pause ;;
        0) return ;;
        esac
    done
}

# ────────── 9. DNS ──────────
dns_menu() {
    clear
    echo -e "${CYAN}── Change DNS ──${NC}"
    echo "  1. Cloudflare   2. Google   3. Quad9   0. Back"
    read -rp "Choice: " c
    case "$c" in
    1) printf "nameserver 1.1.1.1\nnameserver 1.0.0.1\n" > /etc/resolv.conf ;;
    2) printf "nameserver 8.8.8.8\nnameserver 8.8.4.4\n" > /etc/resolv.conf ;;
    3) printf "nameserver 9.9.9.9\nnameserver 149.112.112.112\n" > /etc/resolv.conf ;;
    0) return ;;
    *) pause; return ;;
    esac
    log "DNS → option $c"; echo -e "${GREEN}✓${NC}"; pause
}

# ────────── 10. SPEEDTEST ──────────
speed_test() {
    clear; echo -e "${CYAN}── Speed Test ──${NC}"
    command -v speedtest &>/dev/null || apt install -y speedtest-cli >/dev/null 2>&1
    speedtest 2>/dev/null || echo "Failed"
    pause
}

# ────────── 11. RESTART SERVICES ──────────
restart_svc() {
    clear
    echo -e "${CYAN}── Restart Services ──${NC}"
    local i=1; local -a svcs=()
    for s in ssh sshd cron xray trojan-go shadowsocks-libev op-ssh-manager-ws nginx; do
        if systemctl list-unit-files 2>/dev/null | grep -q "^$s"; then
            svcs+=("$s"); echo "  $i. $s"; ((i++))
        fi
    done
    read -rp "Number (0=back): " n
    [ "$n" = "0" ] && return
    local svc="${svcs[$((n-1))]}"
    [ -n "$svc" ] && systemctl restart "$svc" && \
        log "Restart: $svc" && echo -e "${GREEN}✓ $svc${NC}" || echo -e "${RED}Invalid${NC}"
    pause
}

# ────────── 12. BACKUP ──────────
backup_cfg() {
    clear
    local out="$BAK_DIR/op-ssh-manager-$(date +%Y%m%d-%H%M%S).tar.gz"
    tar -czf "$out" \
        "$CFG_DIR" \
        /etc/wireguard 2>/dev/null \
        /usr/local/etc/xray 2>/dev/null \
        /etc/trojan-go 2>/dev/null \
        /etc/shadowsocks-libev 2>/dev/null \
        /etc/resolv.conf 2>/dev/null \
        /etc/ssh/sshd_config 2>/dev/null \
        /etc/nginx/conf.d/op-ssh-manager-ws.conf 2>/dev/null
    log "Backup: $out"
    echo -e "${GREEN}✓ $out${NC}"; ls -lh "$out"; pause
}

# ────────── 13. LOGS ──────────
view_logs() {
    clear
    echo -e "${CYAN}── OP_SSH_MANAGER Logs (last 40) ──${NC}"
    tail -n 40 "$LOG_FILE" 2>/dev/null || echo "No logs"
    pause
}

# ────────── 14. UPDATE ──────────
update_pkgs() {
    clear; echo -e "${CYAN}── Update Packages ──${NC}"
    apt update -y && apt upgrade -y
    log "Packages updated"; pause
}

# ────────── 15. REBOOT ──────────
reboot_now() {
    read -rp "Reboot now? [y/N]: " r
    [[ "$r" =~ ^[Yy]$ ]] && { log "Reboot"; reboot; }
}

# ══════════════════════════════════════════════════════
need_root
log "Menu opened"
while true; do show_menu; done
