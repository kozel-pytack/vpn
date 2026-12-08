#!/bin/bash
clear
echo "=== SC KOZEL VPN - INSTALL VPS BARU (FULL) ==="
read -p "Masukin Domain lu (contoh: vpn.lu.com): " DOMAIN
read -p "Masukin NS Domain lu (contoh: ns.vpn.lu.com): " NS
echo "Install paket: nginx haproxy dropbear xray..."
apt update -y
apt install -y nginx haproxy dropbear curl wget socat openssl iptables gotop
echo "Install Xray..."
bash -c "$(curl -L https://github.com/XTLS/Xray-core/releases/latest/download/install-release.sh)" @ install
mkdir -p /etc/xray /etc/haproxy /etc/nginx/conf.d /usr/local/sbin /root/vip/menu /root/slowdns
echo "Copy template config..."
cp etc-template/xray/config.json /etc/xray/config.json
cp etc-template/haproxy/haproxy.cfg /etc/haproxy/haproxy.cfg
cp etc-template/nginx/nginx.conf /etc/nginx/nginx.conf
cp etc-template/nginx/xray.conf /etc/nginx/conf.d/xray.conf
cp etc-template/dropbear/dropbear /etc/default/dropbear
cp etc-template/dropbear/issue.net /etc/issue.net
sed -i "s/xxx/$DOMAIN/g" /etc/xray/config.json /etc/haproxy/haproxy.cfg /etc/nginx/conf.d/xray.conf
echo "$DOMAIN" > /etc/xray/domain
echo "$NS" > /etc/xray/nsdomain
echo "Bikin cert baru..."
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout /etc/xray/xray.key -out /etc/xray/xray.crt -subj "/CN=$DOMAIN" 2>/dev/null
cat /etc/xray/xray.crt /etc/xray/xray.key > /etc/haproxy/hap.pem
echo "Copy menu + sbin + slowdns..."
cp -rf sbin/* /usr/local/sbin/
sed -i "s/YOUR_DOMAIN/$DOMAIN/g" /usr/local/sbin/change-ns
cp menu/menu /usr/local/sbin/menu
cp menu/menu /root/vip/menu/menu
chmod +x /usr/local/sbin/* /root/vip/menu/menu
cp -rf slowdns/* /root/slowdns/
sed -i "s/__NS_BARU__/$NS/" /root/slowdns/slowdns.env
echo "Install slowdns service..."
bash /root/slowdns/install.sh install
systemctl restart nginx haproxy dropbear xray 2>/dev/null; systemctl enable nginx haproxy dropbear xray 2>/dev/null
echo "Install selesai FULL! Domain: $DOMAIN | NS: $NS"
echo "Ketik 'menu' buat buka menu"
