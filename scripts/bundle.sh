#!/bin/sh
# Builds a release binary and wraps it in build/Clock.app. A menu bar app needs
# the bundle: LSUIElement keeps it out of the Dock, and Login Items take an .app.
set -eu

cd "$(dirname "$0")/.."
swift build -c release

app=build/Clock.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/Clock" "$app/Contents/MacOS/Clock"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Clock</string>
    <key>CFBundleIdentifier</key><string>com.crespire.clock</string>
    <key>CFBundleName</key><string>Clock</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

# Ad-hoc signature, so Gatekeeper runs a locally built app.
codesign --force --sign - "$app"
echo "Built $app"
