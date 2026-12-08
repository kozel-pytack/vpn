#!/bin/bash
# Install SlowDNS HC + 1F + Dispatcher
set -e
DOMAIN="${DOMAIN:-$(cat /etc/xray/domain 2>/dev/null)}"
NS_HC="${NS_HC:-$(cat /etc/slowdns/ns_hc 2>/dev/null)}"
NS_1F="${NS_1F:-$(cat /etc/slowdns/ns_1f 2>/dev/null)}"
mkdir -p /root/slowdns /etc/slowdns /etc/dnstt-hc /etc/dnstt-1ftunnel /usr/local/bin
id dnstt &>/dev/null || useradd -r -s /bin/false -M dnstt || true
cp -f slowdns/slowdns /root/slowdns/slowdns 2>/dev/null || cp -f /root/slowdns/slowdns /root/slowdns/slowdns
cp -f slowdns/slowdns /usr/local/bin/dnstt-hc
cp -f slowdns/slowdns /usr/local/bin/dnstt-1ftunnel
cp -f slowdns/dns-dispatcher.py /usr/local/bin/dns-dispatcher.py
chmod +x /root/slowdns/slowdns /usr/local/bin/dnstt-hc /usr/local/bin/dnstt-1ftunnel /usr/local/bin/dns-dispatcher.py
[ -f /etc/dnstt-hc/server.key ] || /usr/local/bin/dnstt-hc -gen-key -privkey-file /etc/dnstt-hc/server.key -pubkey-file /etc/dnstt-hc/server.pub
[ -f /etc/dnstt-1ftunnel/server.key ] || /usr/local/bin/dnstt-1ftunnel -gen-key -privkey-file /etc/dnstt-1ftunnel/server.key -pubkey-file /etc/dnstt-1ftunnel/server.pub
chown -R dnstt:dnstt /etc/dnstt-hc /etc/dnstt-1ftunnel
chmod 600 /etc/dnstt-hc/server.key /etc/dnstt-1ftunnel/server.key
chmod 644 /etc/dnstt-hc/server.pub /etc/dnstt-1ftunnel/server.pub
echo "$NS_HC" > /etc/slowdns/ns_hc
echo "$NS_1F" > /etc/slowdns/ns_1f
cp -f /etc/dnstt-hc/server.pub /etc/slowdns/pubkey
cp -f /etc/dnstt-1ftunnel/server.pub /etc/slowdns/pubkey_1f
echo "$DOMAIN" > /etc/slowdns/domain
cat > /etc/systemd/system/dnstt-hc.service <<EOF
[Unit]
Description=SlowDNS server untuk HC
After=network-online.target
Wants=network-online.target
[Service]
Type=simple
User=dnstt
ExecStart=/usr/local/bin/dnstt-hc -udp :5301 -privkey-file /etc/dnstt-hc/server.key -mtu 1232 -record-queue 2048 $NS_HC 127.0.0.1:443
Restart=always
RestartSec=3
LimitNOFILE=65535
[Install]
WantedBy=multi-user.target
EOF
cat > /etc/systemd/system/dnstt-1ftunnel.service <<EOF
[Unit]
Description=SlowDNS server untuk 1FTunnel
After=network-online.target
Wants=network-online.target
[Service]
User=dnstt
ExecStart=/usr/local/bin/dnstt-1ftunnel -udp :5300 -privkey-file /etc/dnstt-1ftunnel/server.key -mtu 1232 -record-queue 2048 $NS_1F 127.0.0.1:443
Environment=SLOWDNS_KCP_WINDOW=2048
Environment=SLOWDNS_KCP_INTERVAL=10
Environment=SLOWDNS_KCP_ACK_NODELAY=1
Environment=GOGC=300
Restart=always
RestartSec=3
LimitNOFILE=65535
[Install]
WantedBy=multi-user.target
EOF
cat > /etc/systemd/system/dns-dispatcher.service <<EOF
[Unit]
Description=SlowDNS Dispatcher HC + 1F
After=network-online.target dnstt-hc.service dnstt-1ftunnel.service
Wants=network-online.target
[Service]
Type=simple
ExecStart=/usr/bin/python3 /usr/local/bin/dns-dispatcher.py
Restart=always
RestartSec=3
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable dnstt-hc dnstt-1ftunnel dns-dispatcher
systemctl restart dnstt-hc dnstt-1ftunnel dns-dispatcher
systemctl stop slowdns 2>/dev/null || true
systemctl disable slowdns 2>/dev/null || true
echo "SlowDNS HC ($NS_HC :5301) + 1F ($NS_1F :5300) + Dispatcher (:53) OK"
