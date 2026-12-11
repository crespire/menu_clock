#!/bin/sh
# Builds a release binary and wraps it in "build/Menu Clock.app". A menu bar app
# needs the bundle: LSUIElement keeps it out of the Dock, and Login Items take an .app.
set -eu

cd "$(dirname "$0")/.."
swift build -c release

app="build/Menu Clock.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/MenuClock" "$app/Contents/MacOS/MenuClock"

# Each size from the one 1024-pixel master; iconutil wants all ten in an .iconset.
iconset=build/AppIcon.iconset
rm -rf "$iconset"
mkdir -p "$iconset"
for points in 16 32 128 256 512; do
    sips --resampleHeightWidth "$points" "$points" assets/AppIcon.png --out "$iconset/icon_${points}x${points}.png" >/dev/null
    pixels=$((points * 2))
    sips --resampleHeightWidth "$pixels" "$pixels" assets/AppIcon.png --out "$iconset/icon_${points}x${points}@2x.png" >/dev/null
done
iconutil --convert icns --output "$app/Contents/Resources/AppIcon.icns" "$iconset"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>MenuClock</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>com.crespire.menuclock</string>
    <key>CFBundleName</key><string>Menu Clock</string>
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
