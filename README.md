# OP_SSH_MANAGER

Isolated VPS dashboard — repo **OfficialOnePesewa/OP_SSH_MANAGER**.
Command `OP_SSH_MANAGER` (alias `opssh`) never conflicts with
`menu`, `m`, `menu-*`, `vpn`, `panel` or any other script on the same server.

## Install

```bash
sysctl -w net.ipv6.conf.all.disable_ipv6=1 && \
sysctl -w net.ipv6.conf.default.disable_ipv6=1 && \
apt update && \
apt install -y bzip2 gzip coreutils screen curl unzip wget && \
wget https://raw.githubusercontent.com/OfficialOnePesewa/OP_SSH_MANAGER/main/setup.sh && \
chmod +x setup.sh && sed -i -e 's/\r$//' setup.sh && \
screen -S setup ./setup.sh
```

## Run

```bash
OP_SSH_MANAGER
# or short alias
opssh
```

## Features

| # | Module | Notes |
|---|--------|-------|
| 1 | System Info | hostname, OS, RAM, disk, public IP |
| 2 | SSH Manager | create/delete/list with expiry |
| 3 | SSH-WS Tunnel | **Port 80 + 443 TLS**, path `/opssh` |
| 4 | Xray | VMess + VLESS (WS) |
| 5 | Trojan-Go | WS + TLS |
| 6 | Shadowsocks | multi-port |
| 7 | WireGuard | client management |
| 8 | Bandwidth Limiter | tc HTB + ingress |
| 9 | DNS Changer | Cloudflare / Google / Quad9 |
| 10 | Speed Test | speedtest-cli |
| 11 | Restart Services | auto-detect |
| 12 | Backup | tar to `/opt/OP_SSH_MANAGER/backup/` |
| 13 | Logs | `/opt/OP_SSH_MANAGER/logs/op-ssh-manager.log` |
| 14 | Update Packages | apt update+upgrade |
| 15 | Reboot | confirmation |

## Ghana ISP client (SSH-WS)

**Port 80 (plain HTTP WS)** payload:

```
CONNECT [host_port] HTTP/1.1[crlf]Host: YOUR-VPS-IP[crlf]Upgrade: websocket[crlf]Connection: Upgrade[crlf]Sec-WebSocket-Key: SGVsbG9Xb3JsZA==[crlf]Sec-WebSocket-Version: 13[crlf][crlf]
```

**Port 443 (TLS WS)** — same payload, but:

- SSH Port: `443`
- Protocol: `HTTPS`
- Verify cert: **OFF** (self-signed)
- SNI: `YOUR-VPS-IP`

WS Path: `/opssh`
WS Host: `YOUR-VPS-IP`

## Repository layout

```
OfficialOnePesewa/OP_SSH_MANAGER/
├── setup.sh
├── menu.sh
├── LICENSE
└── README.md
```

## VPS file layout (after install)

```
/opt/OP_SSH_MANAGER/
├── config/
│   ├── ssh_accounts.db
│   ├── vmess.db
│   ├── vless.db
│   ├── trojan.db
│   ├── ss.db
│   ├── ws_port
│   ├── ws_path
│   └── tls/
│       ├── op-ssh-manager.crt
│       └── op-ssh-manager.key
├── logs/
│   └── op-ssh-manager.log
├── backup/
│   └── op-ssh-manager-YYYYMMDD-HHMMSS.tar.gz
├── ws/
│   └── ws.py
└── menu.sh

/etc/systemd/system/op-ssh-manager-ws.service
/etc/nginx/conf.d/op-ssh-manager-ws.conf
/usr/local/bin/OP_SSH_MANAGER
/usr/local/bin/opssh  → symlink → OP_SSH_MANAGER
```

## Uninstall

```bash
OP_SSH_MANAGER          # → 3 → 3 (stop SSH-WS + remove nginx conf)
rm -rf /opt/OP_SSH_MANAGER /usr/local/bin/OP_SSH_MANAGER /usr/local/bin/opssh
```

## License

MIT
