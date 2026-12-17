#!/bin/zsh
# Собирает Bloom и отдаёт OTA-ссылку для установки на телефон из любой сети.
set -euo pipefail

cd "${0:A:h:h}"
OUT=build/ota
PORT=${OTA_PORT:-4099}
LOG=build/ota-tunnel.log

xcodebuild -project Bloom.xcodeproj -scheme Bloom -configuration Release \
    -destination 'generic/platform=iOS' -archivePath build/Bloom.xcarchive \
    archive -allowProvisioningUpdates 2>&1 | tail -3

rm -rf "$OUT"
mkdir -p "$OUT/Payload"
cp -R build/Bloom.xcarchive/Products/Applications/Bloom.app "$OUT/Payload/"
(cd "$OUT" && ditto -c -k --sequesterRsrc --keepParent Payload Bloom.ipa && rm -rf Payload)

(cd "$OUT" && nohup python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1 & echo $! >../ota-server.pid)
sleep 1

: >"$LOG"
nohup ssh -n -o StrictHostKeyChecking=accept-new -o ExitOnForwardFailure=yes \
    -o ServerAliveInterval=30 -R 80:localhost:$PORT serveo.net >"$LOG" 2>&1 &
echo $! >build/ota-tunnel.pid

HOST=""
for i in {1..25}; do
    HOST=$(grep -oE 'https://[a-z0-9.-]+\.serveousercontent\.com' "$LOG" | head -1 || true)
    if [[ -n "$HOST" ]]; then break; fi
    sleep 1
done
if [[ -z "$HOST" ]]; then
    echo "туннель не поднялся, смотри $LOG"
    exit 1
fi

cat >"$OUT/manifest.xml" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>items</key><array><dict>
<key>assets</key><array><dict>
<key>kind</key><string>software-package</string>
<key>url</key><string>$HOST/Bloom.ipa</string>
</dict></array>
<key>metadata</key><dict>
<key>bundle-identifier</key><string>pw.ephmrl.bloom</string>
<key>bundle-version</key><string>1.0</string>
<key>kind</key><string>software</string>
<key>title</key><string>Bloom</string>
</dict></dict></array></dict></plist>
EOF

echo
echo "  Открой в Safari на телефоне:"
echo "  itms-services://?action=download-manifest&url=$HOST/manifest.xml"
echo
echo "  Живёт, пока живы build/ota-tunnel.pid и build/ota-server.pid."
echo
