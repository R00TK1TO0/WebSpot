#!/bin/bash
set -euo pipefail
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
app="$out/Payload/WebSpot.app"
mkdir -p "$app"
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
xcrun --sdk iphoneos swiftc -swift-version 5 -parse-as-library -O -sdk "$sdk" \
    -target arm64-apple-ios16.0 -module-name WebSpot -Xlinker -no_adhoc_codesign \
    WebSpot.swift -o "$app/WebSpot"
python3 - "$app" <<'PY'
import plistlib,sys
from pathlib import Path
app = Path(sys.argv[1])
info = dict(CFBundleName='WebSpot', CFBundleIdentifier='app.webspot.browser',
    CFBundleExecutable='WebSpot', CFBundlePackageType='APPL',
    CFBundleInfoDictionaryVersion='6.0', CFBundleVersion='1',
    CFBundleShortVersionString='0.1.0', MinimumOSVersion='16.0',
    LSRequiresIPhoneOS=True, UIDeviceFamily=[1], CFBundleSupportedPlatforms=['iPhoneOS'],
    UILaunchScreen={}, UIBackgroundModes=['audio'], UIUserInterfaceStyle='Dark',
    UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait',
        'UIInterfaceOrientationLandscapeLeft','UIInterfaceOrientationLandscapeRight'])
(app/'Info.plist').write_bytes(plistlib.dumps(info))
PY
plutil -lint "$app/Info.plist"
xcrun lipo -verify_arch arm64 "$app/WebSpot"
(cd "$out" && zip -qr WebSpot.ipa Payload)
unzip -t "$out/WebSpot.ipa"
cp "$out/WebSpot.ipa" .
