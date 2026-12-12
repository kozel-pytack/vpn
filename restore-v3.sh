#!/bin/bash
echo "=== RESTORE V3 ==="
tar -xzf /root/backup/backup-v3-12-12-2026.tar.gz -C /
systemctl daemon-reload
systemctl restart slowdns slowdns-st dnstt-1ftunnel dns-dispatcher
sleep 3
systemctl is-active slowdns slowdns-st dnstt-1ftunnel dns-dispatcher
echo "=== SELESAI ==="
