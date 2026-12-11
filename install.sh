#!/bin/bash
clear
echo "=== SC KOZEL VPN - INSTALL VPS BARU (FULL) ==="
read -p "Masukin Domain lu (contoh: vpn.lu.com): " DOMAIN
read -p "Masukin NS HC lu (contoh: ns.vpn.lu.com): " NS_HC
NS_1F="ns.1f.$DOMAIN"
NS_ST="ns.st.$DOMAIN"
echo "NS ST otomatis: $NS_ST"
echo "NS 1F otomatis: $NS_1F"
export DOMAIN NS_HC NS_1F NS_ST
apt update -y
apt install -y nginx haproxy dropbear curl wget socat openssl iptables python3
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install
mkdir -p /etc/xray /etc/haproxy /etc/nginx/conf.d /usr/local/sbin /root/vip/menu /root/slowdns /etc/slowdns
cp etc-template/xray/config.json /etc/xray/config.json
mkdir -p /usr/local/etc/xray
cp etc-template/xray/config.json /usr/local/etc/xray/config.json
cp etc-template/haproxy/haproxy.cfg /etc/haproxy/haproxy.cfg
cp etc-template/nginx/nginx.conf /etc/nginx/nginx.conf
cp etc-template/nginx/conf.d/xray.conf /etc/nginx/conf.d/xray.conf
cp etc-template/dropbear/dropbear /etc/default/dropbear
cp etc-template/dropbear/issue.net /etc/issue.net
sed -i "s/xxx/$DOMAIN/g" /etc/xray/config.json /usr/local/etc/xray/config.json /etc/haproxy/haproxy.cfg /etc/nginx/conf.d/xray.conf
echo "$DOMAIN" > /etc/xray/domain
echo "$NS_HC" > /etc/xray/nsdomain
echo "$NS_HC" > /etc/slowdns/ns_hc
echo "$NS_1F" > /etc/slowdns/ns_1f
echo "$NS_ST" > /etc/slowdns/ns_st
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout /etc/xray/xray.key -out /etc/xray/xray.crt -subj "/CN=$DOMAIN" 2>/dev/null
cat /etc/xray/xray.crt /etc/xray/xray.key > /etc/haproxy/hap.pem
cp -rf sbin/* /usr/local/sbin/
sed -i "s/YOUR_DOMAIN/$DOMAIN/g" /usr/local/sbin/change-ns
cp menu/menu /usr/local/sbin/menu
cp menu/menu /root/vip/menu/menu
chmod +x /usr/local/sbin/* /root/vip/menu/menu
cp -rf slowdns/* /root/slowdns/
echo "Install slowdns HC + 1F + ST + dispatcher..."
bash slowdns/install.sh
# Install WS-ePro + UDP Custom
mkdir -p /etc/udp
cp etc-template/ws/ws /usr/bin/ws
cp -f etc-template/ws/ws /etc/ws/ws
cp etc-template/ws/tun.conf /usr/bin/tun.conf
cp -f etc-template/ws/tun.conf /etc/ws/tun.conf
chmod +x /usr/bin/ws
cp etc-template/udp/udp-custom /etc/udp/udp-custom
cp etc-template/udp/config.json /etc/udp/config.json
chmod +x /etc/udp/udp-custom
cp etc-template/systemd/ws.service /etc/systemd/system/ws.service
cp etc-template/systemd/udp-custom.service /etc/systemd/system/udp-custom.service
systemctl daemon-reload
systemctl enable ws udp-custom
systemctl restart nginx haproxy dropbear xray ws udp-custom 2>/dev/null; systemctl enable nginx haproxy dropbear xray ws udp-custom 2>/dev/null
echo "Install selesai FULL! Domain: $DOMAIN | NS HC: $NS_HC | NS 1F: $NS_1F | NS ST: $NS_ST"
echo "Ketik 'menu' buat buka menu"
# FIX PUSH SEMUA - KOZEL
cp -f sbin/addssh-auto sbin/addtr-auto sbin/addvless-auto sbin/addws-auto /usr/local/sbin/ 2>/dev/null
cp -f etc-template/dropbear/dropbear /etc/default/dropbear 2>/dev/null
cp -f etc-template/dropbear/issue.net /etc/issue.net 2>/dev/null
mkdir -p /etc/ws
cp -f etc-template/ws/ws /etc/ws/ws 2>/dev/null
cp -f etc-template/ws/tun.conf /etc/ws/tun.conf 2>/dev/null
cp -f etc-template/systemd/udp-custom.service etc-template/systemd/ws.service /etc/systemd/system/ 2>/dev/null
chmod +x /usr/local/sbin/add*-auto /etc/ws/ws 2>/dev/null
systemctl daemon-reload 2>/dev/null
# AUTO SSL BENERAN - JANGAN MANUAL LAGI
systemctl stop nginx haproxy xray 2>/dev/null; curl -s https://get.acme.sh | sh -s email=admin@$DOMAIN 2>/dev/null; ~/.acme.sh/acme.sh --set-default-ca --server letsencrypt 2>/dev/null; ~/.acme.sh/acme.sh --issue -d $DOMAIN --standalone -k ec-256 --force 2>/dev/null; ~/.acme.sh/acme.sh --installcert -d $DOMAIN --fullchainpath /etc/xray/xray.crt --keypath /etc/xray/xray.key --ecc 2>/dev/null; cat /etc/xray/xray.crt /etc/xray/xray.key > /etc/haproxy/hap.pem 2>/dev/null; systemctl restart nginx haproxy xray 2>/dev/null

systemctl daemon-reload
systemctl enable --now ws udp-custom nginx haproxy xray
systemctl restart ws udp-custom nginx haproxy xray
systemctl is-active nginx haproxy xray ws udp-custom

# FIX BANNER - DARI NATSS, BIAR GAK MANUAL LAGI
cp -f etc-template/dropbear/issue.net /etc/issue.net 2>/dev/null
cp -f etc-template/dropbear/issue.net /etc/banner 2>/dev/null
# Biar SSH + Dropbear pake banner yang sama
grep -q "^Banner" /etc/ssh/sshd_config 2>/dev/null || echo "Banner /etc/issue.net" >> /etc/ssh/sshd_config
sed -i 's|^#*Banner.*|Banner /etc/issue.net|' /etc/ssh/sshd_config
systemctl restart ssh sshd dropbear 2>/dev/null
echo "FIX BANNER BERES - SSH + DROPBEAR UDAH PAKE /etc/issue.net"

# FIX DISPATCHER - BIAR AUTO NYALA PAS REBOOT
cp -f slowdns/dns-dispatcher.py /usr/local/bin/dns-dispatcher.py
chmod +x /usr/local/bin/dns-dispatcher.py
cp -f etc-template/systemd/dns-dispatcher.service /etc/systemd/system/dns-dispatcher.service
systemctl daemon-reload
systemctl enable --now dns-dispatcher slowdns slowdns-st
systemctl restart dns-dispatcher slowdns slowdns-st
echo "DISPATCHER AUTO NYALA - 3 SLOWDNS HC 1F ST BERES"

# FIX DISPATCHER - BIAR AUTO NYALA PAS REBOOT
cp -f slowdns/dns-dispatcher.py /usr/local/bin/dns-dispatcher.py
chmod +x /usr/local/bin/dns-dispatcher.py
cp -f etc-template/systemd/dns-dispatcher.service /etc/systemd/system/dns-dispatcher.service
systemctl daemon-reload
systemctl enable --now dns-dispatcher slowdns slowdns-st
systemctl restart dns-dispatcher slowdns slowdns-st
echo "DISPATCHER AUTO NYALA - 3 SLOWDNS HC 1F ST BERES"

# FIX PUSH DARI KOZEL - BIAR RUNNING ON SEMUA KAYAK KOZEL
mkdir -p /etc/openvpn /etc/cron.d
cp -rf etc-template/openvpn/* /etc/openvpn/ 2>/dev/null
cp -f etc-template/cron/crontab /etc/crontab 2>/dev/null
cp -rf etc-template/cron/* /etc/cron.d/ 2>/dev/null
cp -f etc-template/udp/udp-mini /usr/local/bin/udp-mini 2>/dev/null
chmod +x /usr/local/bin/udp-mini 2>/dev/null
systemctl daemon-reload
systemctl enable --now openvpn cron 2>/dev/null
systemctl restart openvpn cron dns-dispatcher slowdns slowdns-st ws udp-custom xray nginx haproxy dropbear 2>/dev/null
echo "PUSH DARI KOZEL BERES - RUNNING HARUSNYA ON SEMUA"
