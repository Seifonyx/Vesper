#!/bin/sh
# Everything the workflow does on its one Mac, in the order that keeps the Mac busy: the tweak and TaurusFixes build in
# the background, a simulator boots meanwhile, and the harnesses run. What is timed is kept off a busy Mac: the lyrics
# sweep, whose frame rate follows how fast the Mac draws, runs first, before the build and the simulator start (it fell
# to 9 frames a second beside the build, and to 20 beside a booted simulator); the perf pair, which compares two runs
# of its own, and lockdrift, which plays a song on a clock, wait for the build to be done. Waiting for a Mac was most of a
# run's time, twice (one for the tests, one for the build), so there is one job now.
#
#     sh harness/ci.sh yes   # build and test
#     sh harness/ci.sh no    # build only (a commit already tested, or a [quick] release)
#
# Exits non-zero if the build or any check failed. The harnesses to run are named here.
set -u
TESTS=${1:-yes}
CHECKS="identity nowcard optionsheet boost fixedlook rim vesperart playingsign:native playingsign:redesign vesperlook singcontroller borrowed lockpassage lyricssave testvideo header drawer relaunch lockstar localmatch coverplaceholder menutidy libraryhide playglyph lcprompt dumprequest playercover testrunner forkfeatures forkedits testchannel testchannel:needs teststrip:ready teststrip:hidden teststrip:running teststrip:ended teststrip:asking teststrip:tucked updatesheet spotifyrows listen tabbar settingsmerge settingskit whatsnew songsound"
# Timed against a clock, so run once the build is done: lockdrift's player clock ran 3.3 s behind beside the build.
TIMED="lockdrift lockwake perfbase perf"
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
status=0

if [ "$TESTS" = yes ]; then
    echo "::group::lock screen lyrics sweep"
    sh "$HERE/lyrics-sweep/run.sh" || status=1
    echo "::endgroup::"
fi

( cd "$ROOT" && env -u MAKELEVEL gmake -C tweak FINALPACKAGE=1 && env -u MAKELEVEL gmake -C taurus-fixes FINALPACKAGE=1 ) \
    > "$ROOT/build.log" 2>&1 &
build=$!
echo "build started in the background (pid $build)"
# The Live Activity and home screen widget extension (Swift), built as an IPA would build it, so a mistake in it shows
# here and not only when an IPA is made: scripts/build-extension.sh with a stand-in for Spotify's Info.plist.
( cd "$ROOT" && bash scripts/build-extension.sh harness/extension/Host.plist harness/build/extension ) > "$ROOT/extension.log" 2>&1 &
extension=$!

if [ "$TESTS" = yes ]; then
    SIM=$(sh "$HERE/sim.sh") || exit 1
    export SIM
    # shellcheck disable=SC2086
    # 90 s each at most, not 30: the first app on a simulator just booted, on a Mac compiling, logged nothing in 30 s.
    # A harness ends as soon as it logs PASS or FAIL, so the limit only costs time when one hangs.
    LIMIT=90 RESULTS="$HERE/build/results/checks" sh "$HERE/test.sh" $CHECKS || status=1
fi

wait $build
built=$?
echo "::group::build log"
cat "$ROOT/build.log"
echo "::endgroup::"
if [ $built -ne 0 ]; then
    grep -E "error:" "$ROOT/build.log" | head -20
    echo "::error::the build failed"
    status=1
fi
wait $extension
extended=$?
echo "::group::extension build log"
cat "$ROOT/extension.log"
echo "::endgroup::"
if [ $extended -ne 0 ]; then
    grep -E "error:" "$ROOT/extension.log" | head -20
    echo "::error::the widget extension did not build"
    status=1
else
    echo "extension: the Live Activity and home screen widget built -- PASS"
    # Kept on the harness-shots branch beside the screenshots (Vesper's own code, nothing of Spotify's), so an IPA can be
    # put together without a Mac: scripts/assemble-ipa.py puts it into a Spotify IPA of your own.
    if [ -n "${GH_TOKEN:-}" ] && [ -n "${GITHUB_REPOSITORY:-}" ]; then
        commit=$(git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo unknown)
        part="$HERE/build/extension/SpotifyGlassLiveActivity.appex.zip"
        if ( cd "$HERE/build/extension" && rm -f "$part" && ditto -c -k --keepParent SpotifyGlassLiveActivity.appex "$part" ) &&
            base64 -i "$part" | tr -d '\n' > "$part.b64" &&
            gh api -X PUT "repos/$GITHUB_REPOSITORY/contents/parts/$commit/SpotifyGlassLiveActivity.appex.zip" -f branch=harness-shots \
                -f message="widget extension at $commit" -F "content=@$part.b64" >/dev/null 2>&1; then
            echo "extension kept: harness-shots parts/$commit/SpotifyGlassLiveActivity.appex.zip"
        else
            echo "extension not kept"
        fi
    fi
fi

if [ "$TESTS" = yes ]; then
    # shellcheck disable=SC2086
    LIMIT=60 RESULTS="$HERE/build/results/timed" sh "$HERE/test.sh" $TIMED || status=1
fi
exit $status
