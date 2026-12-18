#!/bin/bash
# install-udp.sh - SATU FILE: install UDP (BadVPN udpgw) untuk SSH.
# Dipanggil dari menu INSTALL UDP repo gratis:
#   https://raw.githubusercontent.com/gigclone/gratis/main
# udpgw dengar di 127.0.0.1:7300, akun SSH gratis langsung bisa pakai UDP.
set -e
[ "$(id -u)" = "0" ] || { echo "Jalankan sebagai root."; exit 1; }
echo "=== Install UDP (BadVPN udpgw) ==="
export DEBIAN_FRONTEND=noninteractive
if [ ! -x /usr/local/bin/badvpn-udpgw ]; then
    echo "[+] Memasang paket build..."
    apt-get install -y git build-essential cmake >/dev/null 2>&1 || true
    echo "[+] Build badvpn-udpgw dari source resmi..."
    build="$(mktemp -d)"
    git clone -q https://github.com/ambrop72/badvpn.git "$build/badvpn"
    mkdir -p "$build/badvpn/build"
    (cd "$build/badvpn/build" && cmake .. -DBUILD_NOTHING_BY_DEFAULT=1 -DBUILD_UDPGW=1 >/dev/null \
        && make -j"$(nproc)" >/dev/null)
    install -m 755 "$build/badvpn/build/udpgw/badvpn-udpgw" /usr/local/bin/badvpn-udpgw
    rm -rf "$build"
fi
cat > /etc/systemd/system/udpgw.service <<'EOF'
[Unit]
Description=BadVPN udpgw (UDP)
After=network.target

[Service]
ExecStart=/usr/local/bin/badvpn-udpgw --listen-addr 127.0.0.1:7300 --max-clients 500
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF
for pt in 53 5300 7300 36712; do
    ufw allow $pt/udp >/dev/null 2>&1 || true
done
systemctl daemon-reload
systemctl enable --now udpgw >/dev/null 2>&1 || true
systemctl restart udpgw
sleep 1
if systemctl is-active --quiet udpgw; then
    echo "[+] UDP aktif: udpgw 127.0.0.1:7300"
    echo "[+] Akun SSH sekarang bisa memakai UDP (port udpgw 7300)."
else
    echo "[x] udpgw gagal start:"
    journalctl -u udpgw -n 20 --no-pager
    exit 1
fi
