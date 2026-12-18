#!/bin/bash
# install-udp.sh - UDP Custom (ePro Dev) server, port 36712
set -e
[ "$(id -u)" = "0" ] || { echo "Jalankan sebagai root."; exit 1; }
echo "=== Install UDP Custom ==="
mkdir -p /root/udp
wget --prefer-family=IPv4 -q -O /root/udp/udp-custom "https://raw.githubusercontent.com/http-custom/udp-custom/main/bin/udp-custom-linux-amd64"
chmod +x /root/udp/udp-custom
cat > /root/udp/config.json <<'EOF'
{
  "listen": ":36712",
  "stream_buffer": 33554432,
  "receive_buffer": 83886080,
  "auth": { "mode": "passwords" }
}
EOF
cat > /etc/systemd/system/udp-custom.service <<'EOF'
[Unit]
Description=UDP Custom by ePro Dev. Team
After=network.target
[Service]
User=root
Type=simple
ExecStartPre=/bin/sh -c "iptables -t nat -C PREROUTING -p udp -m multiport ! --dports 53,5300,1194,51820,7300 -j REDIRECT --to-ports 36712 2>/dev/null || iptables -t nat -A PREROUTING -p udp -m multiport ! --dports 53,5300,1194,51820,7300 -j REDIRECT --to-ports 36712"
ExecStart=/root/udp/udp-custom server
WorkingDirectory=/root/udp/
Restart=always
RestartSec=2s
[Install]
WantedBy=multi-user.target
EOF
# redirect semua port UDP ke 36712, kecuali port layanan lain
EXCLUDE="${1:-53,5300,1194,51820,7300}"
iptables -t nat -C PREROUTING -p udp -m multiport ! --dports "$EXCLUDE" -j REDIRECT --to-ports 36712 2>/dev/null || \
iptables -t nat -A PREROUTING -p udp -m multiport ! --dports "$EXCLUDE" -j REDIRECT --to-ports 36712
systemctl daemon-reload
systemctl enable --now udp-custom
echo "UDP Custom aktif port 36712 (exclude: $EXCLUDE)"
echo "Login pakai username/password akun SSH."
