#!/bin/sh
# Shared/Performance/SGSwiftWarmup.m (Spotify's Swift conformances looked up as the app opens) run for real over Swift
# types of its own: types.swift is built into a framework inside the app (as Spotify's own frameworks are), loaded, and
# warmed. The start at launch is left out (SG_SWIFT_WARMUP_MANUAL); main.m runs it.
. "$(dirname "$0")/../common.sh"
HARNESS_CFLAGS="-DSG_SWIFT_WARMUP_MANUAL" build_app WarmupHarness pw.taurus.warmupharness "" \
    "Shared/Performance/SGSwiftWarmup.m Core/SGPrefs.m Core/SGFlagForce.m"
TYPES="$OUT/WarmupHarness.app/Frameworks/WarmupTypes.framework"
mkdir -p "$TYPES"
xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios17.0-simulator -emit-library -module-name WarmupTypes -O \
    -Xlinker -install_name -Xlinker @rpath/WarmupTypes.framework/WarmupTypes \
    "$HERE/types.swift" -o "$TYPES/WarmupTypes"
# The simulator will not install an app whose framework has no Info.plist (the first run of this harness, 18 December).
cat > "$TYPES/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>WarmupTypes</string>
<key>CFBundleIdentifier</key><string>pw.taurus.warmuptypes</string>
<key>CFBundleName</key><string>WarmupTypes</string>
<key>CFBundlePackageType</key><string>FMWK</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
</dict></plist>
PLIST
echo "built $TYPES"
