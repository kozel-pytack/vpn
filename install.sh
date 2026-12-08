#!/bin/bash
clear
echo "=== SC KOZEL - INSTALL VPS BARU ==="
read -p "Masukin Domain lu (contoh: vpn.lu.com): " DOMAIN
read -p "Masukin NS Domain lu (contoh: ns.vpn.lu.com): " NS
mkdir -p /etc/xray /usr/local/sbin /root/vip/menu /root/slowdns
echo "$DOMAIN" > /etc/xray/domain
echo "$NS" > /etc/xray/nsdomain
cp -rf sbin/* /usr/local/sbin/
cp menu/menu /usr/local/sbin/menu
cp menu/menu /root/vip/menu/menu
chmod +x /usr/local/sbin/* /root/vip/menu/menu
cp -rf slowdns/* /root/slowdns/
sed -i "s/__NS_BARU__/$NS/" /root/slowdns/slowdns.env
echo "File SC udah ke-copy, sekarang install slowdns service..."
bash /root/slowdns/install.sh install
echo "Install selesai! Domain: $DOMAIN | NS: $NS"
echo "Ketik 'menu' buat buka menu"
