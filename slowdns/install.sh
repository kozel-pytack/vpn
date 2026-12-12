#!/bin/bash
# Install SlowDNS HC + 1F + ST + Dispatcher
set -e
DOMAIN="${DOMAIN:-$(cat /etc/xray/domain 2>/dev/null)}"
NS_HC="${NS_HC:-$(cat /etc/slowdns/ns_hc 2>/dev/null || echo "ns.$DOMAIN")}"
NS_1F="${NS_1F:-$(cat /etc/slowdns/ns_1f 2>/dev/null || echo "ns.1f.$DOMAIN")}"
NS_ST="${NS_ST:-$(cat /etc/slowdns/ns_st 2>/dev/null || echo "ns.st.$DOMAIN")}"
mkdir -p /root/slowdns /root/slowdns-st /etc/slowdns /etc/dnstt-1ftunnel /usr/local/bin
id dnstt &>/dev/null || useradd -r -s /bin/false -M dnstt || true
cp -f slowdns/slowdns /root/slowdns/slowdns
cp -f slowdns/slowdns /usr/local/bin/dnstt-1ftunnel
cp -f slowdns/slowdns-st /root/slowdns-st/slowdns
cp -f slowdns/slowdns-st /usr/local/bin/dnstt-st
cp -f slowdns/dns-dispatcher.py /usr/local/bin/dns-dispatcher.py
chmod +x /root/slowdns/slowdns /root/slowdns-st/slowdns /usr/local/bin/dnstt-1ftunnel /usr/local/bin/dnstt-st /usr/local/bin/dns-dispatcher.py
[ -f /root/slowdns/server.key ] || /root/slowdns/slowdns -gen-key -privkey-file /root/slowdns/server.key -pubkey-file /root/slowdns/server.pub
[ -f /etc/dnstt-1ftunnel/server.key ] || /usr/local/bin/dnstt-1ftunnel -gen-key -privkey-file /etc/dnstt-1ftunnel/server.key -pubkey-file /etc/dnstt-1ftunnel/server.pub
[ -f /root/slowdns-st/server.key ] || /root/slowdns-st/slowdns -gen-key -privkey-file /root/slowdns-st/server.key -pubkey-file /root/slowdns-st/server.pub
mkdir -p /etc/dnstt-st
[ -f /etc/dnstt-st/server.key ] || cp /root/slowdns-st/server.key /etc/dnstt-st/server.key
[ -f /etc/dnstt-st/server.pub ] || cp /root/slowdns-st/server.pub /etc/dnstt-st/server.pub
chown -R dnstt:dnstt /etc/dnstt-1ftunnel /etc/dnstt-st 2>/dev/null || true
chmod 600 /root/slowdns/server.key /root/slowdns-st/server.key /etc/dnstt-1ftunnel/server.key /etc/dnstt-st/server.key 2>/dev/null || true
chmod 644 /root/slowdns/server.pub /root/slowdns-st/server.pub /etc/dnstt-1ftunnel/server.pub /etc/dnstt-st/server.pub 2>/dev/null || true
echo "$NS_HC" > /etc/slowdns/ns_hc
echo "$NS_1F" > /etc/slowdns/ns_1f
echo "$NS_ST" > /etc/slowdns/ns_st
echo "$DOMAIN" > /etc/slowdns/domain
cp -f /root/slowdns/server.pub /etc/slowdns/pubkey
cp -f /etc/dnstt-1ftunnel/server.pub /etc/slowdns/pubkey_1f
cp -f /root/slowdns-st/server.pub /etc/slowdns/pubkey_st
cat > /root/slowdns-st/slowdns.env <<ENV_EOF
SLOWDNS_BINARY="slowdns"
SLOWDNS_UDP_ADDR="127.0.0.1:5302"
SLOWDNS_PRIVKEY_FILE="/root/slowdns-st/server.key"
SLOWDNS_DOMAIN="$NS_ST"
SLOWDNS_UPSTREAM_ADDR="127.0.0.1:22"
SLOWDNS_EXTRA_ARGS="-record-type auto -sniff-http 127.0.0.1:80 -sniff-tls 127.0.0.1:443"
SLOWDNS_DIRECT_IPV4=""
SLOWDNS_DIRECT_INTERFACE=""
SLOWDNS_DIRECT_BINDINGS=""
ENV_EOF
cat > /etc/systemd/system/slowdns.service <<SVC_EOF
[Unit]
Description=SlowDNS server HC
After=network-online.target
Wants=network-online.target
[Service]
Type=simple
ExecStart=/root/slowdns/slowdns -udp 127.0.0.1:5301 -privkey-file /root/slowdns/server.key $NS_HC 127.0.0.1:443
Restart=always
RestartSec=3
LimitNOFILE=65535
[Install]
WantedBy=multi-user.target
SVC_EOF
cat > /etc/systemd/system/dnstt-1ftunnel.service <<SVC2_EOF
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
SVC2_EOF
cat > /etc/systemd/system/slowdns-st.service <<SVC3_EOF
[Unit]
Description=SlowDNS server ST
After=network-online.target
Wants=network-online.target
[Service]
WorkingDirectory=/root/slowdns-st
EnvironmentFile=/root/slowdns-st/slowdns.env
ExecStart=/root/slowdns-st/slowdns -udp \${SLOWDNS_UDP_ADDR} -privkey-file \${SLOWDNS_PRIVKEY_FILE} \$SLOWDNS_EXTRA_ARGS \${SLOWDNS_DOMAIN} \${SLOWDNS_UPSTREAM_ADDR}
Restart=on-failure
RestartSec=5s
LimitNOFILE=1048576
[Install]
WantedBy=multi-user.target
SVC3_EOF
cat > /etc/systemd/system/dns-dispatcher.service <<SVC4_EOF
[Unit]
Description=SlowDNS Dispatcher HC + 1F + ST
After=network-online.target slowdns.service dnstt-1ftunnel.service slowdns-st.service
Wants=network-online.target
[Service]
Type=simple
ExecStart=/usr/bin/python3 /usr/local/bin/dns-dispatcher.py
Restart=always
RestartSec=3
[Install]
WantedBy=multi-user.target
SVC4_EOF
systemctl daemon-reload
systemctl enable slowdns dnstt-1ftunnel slowdns-st dns-dispatcher
systemctl restart slowdns dnstt-1ftunnel slowdns-st dns-dispatcher
systemctl stop dnstt-hc dnstt-st 2>/dev/null || true
systemctl disable dnstt-hc dnstt-st 2>/dev/null || true
echo "SlowDNS HC (\$NS_HC :5301) + 1F (\$NS_1F :5300) + ST (\$NS_ST :5302) + Dispatcher OK"
