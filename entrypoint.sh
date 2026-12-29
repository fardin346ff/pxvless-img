#!/bin/sh
set -eu
PORT="${PORT:-8080}"
RAW_UUID="${UUID:?UUID env is required}"
# Pxxl may pass the env payload as a single space-separated value in UUID.
UUID="${RAW_UUID%% *}"
if [ "$RAW_UUID" != "$UUID" ]; then
  for pair in $RAW_UUID; do
    case "$pair" in
      WS_PATH=*) WS_PATH="${pair#WS_PATH=}" ;;
      PORT=*) PORT="${pair#PORT=}" ;;
    esac
  done
fi
WS_PATH="${WS_PATH:-/ws}"
mkdir -p /tmp/pxvless
cat > /tmp/pxvless/config.json <<JSON
{
  "log": {"loglevel": "warning", "access": "none"},
  "dns": {"servers": ["1.1.1.1", "8.8.8.8"], "queryStrategy": "UseIPv4"},
  "inbounds": [{
    "tag": "vless-ws",
    "listen": "0.0.0.0",
    "port": ${PORT},
    "protocol": "vless",
    "settings": {
      "clients": [{"id": "${UUID}", "level": 0, "email": "pxvless"}],
      "decryption": "none"
    },
    "streamSettings": {
      "network": "ws",
      "security": "none",
      "wsSettings": {"path": "${WS_PATH}", "headers": {}}
    },
    "sniffing": {"enabled": false}
  }],
  "outbounds": [
    {"tag": "direct", "protocol": "freedom", "settings": {"domainStrategy": "UseIPv4"}},
    {"tag": "block", "protocol": "blackhole", "settings": {}}
  ],
  "routing": {
    "domainStrategy": "AsIs",
    "rules": [{
      "type": "field",
      "ip": ["0.0.0.0/8","10.0.0.0/8","100.64.0.0/10","127.0.0.0/8","169.254.0.0/16","172.16.0.0/12","192.0.2.0/24","192.168.0.0/16","198.18.0.0/15","198.51.100.0/24","203.0.113.0/24","224.0.0.0/4","240.0.0.0/4","::1/128","fc00::/7","fe80::/10"],
      "outboundTag": "block"
    }]
  }
}
JSON
exec /usr/local/bin/xray run -config /tmp/pxvless/config.json
