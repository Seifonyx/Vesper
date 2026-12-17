#!/bin/sh
# App/About/Relaunch.m against a stand-in for LiveContainer's LCSharedUtils (see main.m), with the real black box.
. "$(dirname "$0")/../common.sh"
build_app RelaunchHarness pw.taurus.relaunchharness "" "App/About/Relaunch.m Diagnostics/SGBlackBox.m"

# LiveContainer's signer as the app LiveContainer runs finds it: ZSign.dylib in a Frameworks folder beside a framework it
# names by @rpath, searching only @executable_path/Frameworks, which is not that folder (check 8).
LC="$OUT/RelaunchHarness.app/LiveContainer/Frameworks"
mkdir -p "$LC/HarnessSSL.framework"
cat > "$LC/HarnessSSL.framework/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>HarnessSSL</string>
<key>CFBundleIdentifier</key><string>pw.taurus.harnessssl</string>
<key>CFBundlePackageType</key><string>FMWK</string>
</dict></plist>
PLIST
xcrun -sdk iphonesimulator clang -target arm64-apple-ios17.0-simulator -isysroot "$SDK" -dynamiclib \
    -install_name @rpath/HarnessSSL.framework/HarnessSSL "$HERE/signer/ssl.c" -o "$LC/HarnessSSL.framework/HarnessSSL"
xcrun -sdk iphonesimulator clang -target arm64-apple-ios17.0-simulator -isysroot "$SDK" -dynamiclib \
    -install_name @rpath/ZSign.dylib -Wl,-rpath,@executable_path/Frameworks "$HERE/signer/zsign.c" \
    "$LC/HarnessSSL.framework/HarnessSSL" -o "$LC/ZSign.dylib"
echo "built the stand-in signer in $LC"
