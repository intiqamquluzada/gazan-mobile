#!/bin/bash
# Packs a fresh build for https://api.qazan.app/install/ and sends it to the
# server. The server side (qazan-install-receive, run by the restricted
# qazan-deploy user) only accepts the page's own file names.
#
#   ci/publish_install.sh ios       after `flutter build ipa` (ad-hoc)
#   ci/publish_install.sh android   after `flutter build apk --release`
#
# Needs INSTALL_SSH_KEY (base64 private key) and INSTALL_KNOWN_HOSTS.
set -euo pipefail

PLATFORM="${1:?ios or android}"
BASE_URL="https://api.qazan.app/install"
HOST="qazan-deploy@213.238.180.170"
VERSION=$(grep '^version:' pubspec.yaml | sed -E 's/version: *([^+]+)\+.*/\1/')
BUILD=$(grep '^version:' pubspec.yaml | sed -E 's/.*\+([0-9]+).*/\1/')
DATE=$(date +%Y-%m-%d)

PKG=$(mktemp -d)
trap 'rm -rf "$PKG"' EXIT

case "$PLATFORM" in
  ios)
    IPA=$(ls build/ios/ipa/*.ipa | head -1)
    cp "$IPA" "$PKG/qazan.ipa"
    cat > "$PKG/manifest.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>items</key><array><dict>
  <key>assets</key><array>
    <dict><key>kind</key><string>software-package</string><key>url</key><string>$BASE_URL/qazan.ipa</string></dict>
    <dict><key>kind</key><string>display-image</string><key>url</key><string>$BASE_URL/icon-57.png</string></dict>
    <dict><key>kind</key><string>full-size-image</string><key>url</key><string>$BASE_URL/icon-512.png</string></dict>
  </array>
  <key>metadata</key><dict>
    <key>bundle-identifier</key><string>az.qazan.app</string>
    <key>bundle-version</key><string>$VERSION</string>
    <key>kind</key><string>software</string>
    <key>title</key><string>Qazan</string>
  </dict>
</dict></array></dict></plist>
PLIST
    sips -Z 57  assets/branding/app_icon.png --out "$PKG/icon-57.png"  >/dev/null
    sips -Z 512 assets/branding/app_icon.png --out "$PKG/icon-512.png" >/dev/null
    sed -e "s#__VERSION__#$VERSION#" -e "s#__BUILD__#$BUILD#" -e "s#__DATE__#$DATE#" \
        -e "s#__MANIFEST_URL__#$BASE_URL/manifest.plist#" ios/adhoc/index.html > "$PKG/index.html"
    printf '{"version":"%s","build":"%s","date":"%s","page":"%s/","manifest":"%s/manifest.plist"}\n' \
      "$VERSION" "$BUILD" "$DATE" "$BASE_URL" "$BASE_URL" > "$PKG/latest.json"
    ;;
  android)
    APK=build/app/outputs/flutter-apk/app-release.apk
    cp "$APK" "$PKG/qazan.apk"
    SIZE=$(wc -c < "$APK" | tr -d ' ')
    printf '{"version":"%s","build":"%s","date":"%s","size":%s,"file":"qazan.apk"}\n' \
      "$VERSION" "$BUILD" "$DATE" "$SIZE" > "$PKG/android.json"
    ;;
  *) echo "unknown platform $PLATFORM" >&2; exit 2 ;;
esac

KEY=$(mktemp); KH=$(mktemp)
trap 'rm -rf "$PKG" "$KEY" "$KH"' EXIT
echo "$INSTALL_SSH_KEY" | base64 --decode > "$KEY"; chmod 600 "$KEY"
echo "$INSTALL_KNOWN_HOSTS" > "$KH"

tar -czf - -C "$PKG" . | ssh -i "$KEY" -o IdentitiesOnly=yes \
  -o UserKnownHostsFile="$KH" -o StrictHostKeyChecking=yes "$HOST"
echo "Published $PLATFORM $VERSION ($BUILD) → $BASE_URL/"
