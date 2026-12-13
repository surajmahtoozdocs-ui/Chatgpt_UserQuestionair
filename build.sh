set -e
cd "$(dirname "$0")"
app="$HOME/Applications/QuestionNavigator.app"
mkdir -p "$app/Contents/MacOS"
swiftc main.swift history.swift live.swift -o "$app/Contents/MacOS/QuestionNavigator"
cat > "$app/Contents/Info.plist" <<'PLIST'
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>QuestionNavigator</string>
<key>CFBundleIdentifier</key><string>local.suryanshi.QuestionNavigator</string>
<key>CFBundleName</key><string>Question Navigator</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
</dict></plist>
PLIST
codesign -fs - "$app"
