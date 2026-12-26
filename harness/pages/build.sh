#!/bin/sh
# The page tour: the whole of Vesper built for the simulator (a copy of tweak/, so the phone's build running beside it is
# left alone) and loaded into a small app, which opens Vesper's settings and photographs every page in one look
# (main.m). The photos are kept on harness-shots (test.sh, "keep the pages") for someone who cannot see the simulator.
# Spotify is not there: its own screens are not toured, and rows that read Spotify's state show what they say without it.
. "$(dirname "$0")/../common.sh"
ROOT=$(cd "$HERE/../.." && pwd)
SIMTREE="$OUT/sim"
rm -rf "$SIMTREE"; mkdir -p "$SIMTREE/vendor" "$SIMTREE/scripts"
rsync -a --delete --exclude .theos --exclude packages "$ROOT/tweak/" "$SIMTREE/tweak/"
rsync -a --delete --exclude build "$ROOT/vendor/audio/" "$SIMTREE/vendor/audio/"
rsync -a "$ROOT/scripts/" "$SIMTREE/scripts/"
cp "$ROOT/version.txt" "$SIMTREE/version.txt"
# Cydia Substrate has no simulator build: the one function Vesper calls from it, done with the runtime.
cp "$HERE/substrate-sim.m" "$SIMTREE/tweak/Sources/Core/SGSubstrateSim.m"
# The simulator named in the copy's Makefile, not on the command line: a variable given there reaches the audio
# library's own make as well, whose TARGET is a clang triple (the first tour, 25 December 2026).
# iOS 16 as the phone's build is, so the same calls count as deprecated (at 17.0 traitCollectionDidChange: stopped
# the build, the second tour); warnings the simulator's SDK adds do not stop it.
sed -i '' 's/^TARGET := .*/TARGET := simulator:clang:latest:16.0/' "$SIMTREE/tweak/Makefile"
# Theos signs a simulator build as Apple Development, which the CI Mac has no identity for (the third tour): left
# unsigned there and signed for the simulator below.
printf '\nspotifyglass_CFLAGS += -Wno-error\nspotifyglass_SWIFTFLAGS += -suppress-warnings\nTARGET_CODESIGN :=\n' >> "$SIMTREE/tweak/Makefile"
grep -q '^TARGET := simulator' "$SIMTREE/tweak/Makefile" || { echo "error: the copy's Makefile names no simulator" >&2; exit 1; }
from=$(date +%s)
env -u MAKELEVEL gmake -k -C "$SIMTREE/tweak" SG_AUDIO_PLATFORM=sim spotifyglass_USE_SUBSTRATE=0 FINALPACKAGE=1 > "$OUT/tweak-sim.log" 2>&1 || {
    grep -E "error|Error" "$OUT/tweak-sim.log" | head -40 >&2
    tail -30 "$OUT/tweak-sim.log" >&2
    echo "error: Vesper did not build for the simulator" >&2
    exit 1
}
dylib=$(find "$SIMTREE/tweak/.theos" -name spotifyglass.dylib -type f | head -1)
[ -n "$dylib" ] || dylib=$(find "$SIMTREE/tweak/.theos" -name "spotifyglass.dylib*.unsigned" -type f | head -1)
[ -n "$dylib" ] || { echo "error: no spotifyglass.dylib after the simulator build" >&2; tail -30 "$OUT/tweak-sim.log" >&2; exit 1; }
echo "Vesper built for the simulator in $(( $(date +%s) - from )) s: $dylib"
HARNESS_CFLAGS="-DPAGES_VERSION=\"$(tr -d ' \r\n' < "$ROOT/version.txt")\"" build_app PagesHarness pw.taurus.pagesharness "" ""
mkdir -p "$OUT/PagesHarness.app/Frameworks"
cp "$dylib" "$OUT/PagesHarness.app/Frameworks/spotifyglass.dylib"
codesign -f -s - "$OUT/PagesHarness.app/Frameworks/spotifyglass.dylib" >/dev/null 2>&1 || true
codesign -f -s - "$OUT/PagesHarness.app" >/dev/null 2>&1 || true
