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
#
# A test branch runs only the harnesses for what changed (17 December 2026, the owner's ask): the files that differ
# from taurus-060 (GitHub's compare), handed to harness/select.py, which knows what each harness builds and imports.
# updatesheet and relaunch run every time: an update that cannot install or restart cannot be fixed by the next one.
# Every harness runs for a commit on taurus-060 itself, a release to everyone (version.txt of two numbers, 0.63), a
# commit whose message says [all tests], a change to the harness scripts or workflows, or when the compare is not to be
# had (no token, or GitHub's limit of 300 files).
set -u
TESTS=${1:-yes}
CHECKS="identity optionsheet boost fixedlook rim vesperart playingsign:native playingsign:redesign vesperlook singcontroller borrowed lockpassage lyricssave testvideo header drawer relaunch lockstar localmatch coverplaceholder menutidy libraryhide playglyph lcprompt dumprequest playercover testrunner forkfeatures forkedits testchannel testchannel:needs teststrip:ready teststrip:hidden teststrip:running teststrip:ended teststrip:asking teststrip:tucked updatesheet spotifyrows listen tabbar settingsmerge settingskit whatsnew songsound airpods warmup songcuts localrows spotifylook"
# Timed against a clock, so run once the build is done: lockdrift's player clock ran 3.3 s behind beside the build.
TIMED="lockdrift lockwake perfbase perf"
ALWAYS="updatesheet relaunch"
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
status=0
SWEEP=yes

# [pages only]: the page tour and nothing else, for looking at the pages again after a change to them (minutes in place
# of the whole run). It ends as a failure on purpose: such a commit is not tested, and must not count as tested.
if [ "$TESTS" = yes ]; then
    case $(git -C "$ROOT" log -1 --format=%B 2>/dev/null) in
        *"[pages only]"*)
            SIM=$(sh "$HERE/sim.sh") || exit 1
            export SIM
            RESULTS="$HERE/build/results/pages" sh "$HERE/test.sh" pages:redesign pages:native
            echo "::error::the page tour only ([pages only]): this commit is not tested"
            exit 1
            ;;
    esac
fi

if [ "$TESTS" = yes ]; then
    why=""
    sha=$(git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo "")
    case $(tr -d ' \r\n' < "$ROOT/version.txt" 2>/dev/null) in
        *.*.*) ;;
        *) why="a release to everyone" ;;
    esac
    case $(git -C "$ROOT" log -1 --format=%B 2>/dev/null) in *"[all tests]"*) why=${why:-"[all tests] asked for"} ;; esac
    [ -n "${GH_TOKEN:-}" ] && [ -n "${GITHUB_REPOSITORY:-}" ] && [ -n "$sha" ] || why=${why:-"no compare to be had"}
    changed="$HERE/build/changed.txt"
    mkdir -p "$HERE/build"
    if [ -z "$why" ]; then
        compare=$(gh api "repos/$GITHUB_REPOSITORY/compare/taurus-060...$sha" --jq '.status, (.files | length)' 2>/dev/null | tr '\n' ' ')
        set -- $compare
        if [ $# -lt 2 ]; then why="the compare with taurus-060 failed"
        elif [ "$1" != ahead ] && [ "$1" != diverged ]; then why="the commit is on taurus-060 ($1)"
        elif [ "$2" -ge 300 ]; then why="300 files or more changed"
        else gh api "repos/$GITHUB_REPOSITORY/compare/taurus-060...$sha" --jq '.files[].filename' > "$changed" 2>/dev/null || why="the compare's files failed"
        fi
    fi
    if [ -z "$why" ]; then
        echo "::group::harnesses for what changed since taurus-060"
        cat "$changed"
        # shellcheck disable=SC2086
        chosen=$(python3 "$HERE/select.py" --changed "$changed" --always "$ALWAYS" --why lyrics-sweep $CHECKS $TIMED) || chosen=""
        echo "::endgroup::"
        if [ -n "$chosen" ]; then
            picked=" $chosen "
            keep() { out=""; for run in $1; do case "$picked" in *" $run "*) out="$out $run" ;; esac; done; echo "$out"; }
            CHECKS=$(keep "$CHECKS")
            TIMED=$(keep "$TIMED")
            case "$picked" in *" lyrics-sweep "*) ;; *) SWEEP=no ;; esac
            echo "tests chosen for what changed:$CHECKS$TIMED$( [ $SWEEP = yes ] && echo ' lyrics-sweep')"
        else
            echo "tests: all (the selection failed)"
        fi
    else
        echo "tests: all ($why)"
    fi
fi

if [ "$TESTS" = yes ] && [ $SWEEP = yes ]; then
    echo "::group::lock screen lyrics sweep"
    sh "$HERE/lyrics-sweep/run.sh" || status=1
    echo "::endgroup::"
fi

rm -f "$ROOT/build.secs"
( from=$(date +%s); cd "$ROOT" && env -u MAKELEVEL gmake -k -C tweak FINALPACKAGE=1 && env -u MAKELEVEL gmake -C taurus-fixes FINALPACKAGE=1
  made=$?; echo $(( $(date +%s) - from )) > "$ROOT/build.secs"; exit $made ) \
    > "$ROOT/build.log" 2>&1 &
build=$!
echo "build started in the background (pid $build)"
# ccache for the harnesses' builds (harness/common.sh), installed once on the Mac; shared between harnesses (the same
# file built with the same flags is built once) and kept between the runs of one keeper.
if [ "$TESTS" = yes ] && ! command -v ccache >/dev/null 2>&1; then
    if brew install ccache >/dev/null 2>&1; then echo "ccache installed"; else echo "ccache not installed: the harnesses are built without it"; fi
fi
export CCACHE_NOHASHDIR=1 CCACHE_BASEDIR="$ROOT"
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
    [ -z "$(echo $CHECKS)" ] || LIMIT=90 RESULTS="$HERE/build/results/checks" sh "$HERE/test.sh" $CHECKS || status=1
fi

wait $build
built=$?
echo "timing: the tweak and TaurusFixes built in $(cat "$ROOT/build.secs" 2>/dev/null || echo '?') s"
echo "::group::build log"
cat "$ROOT/build.log"
echo "::endgroup::"
if [ $built -ne 0 ]; then
    grep -E "error:" "$ROOT/build.log" | sort -u | head -120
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

if [ "$TESTS" = yes ] && [ -n "$(echo $TIMED)" ]; then
    # shellcheck disable=SC2086
    LIMIT=60 RESULTS="$HERE/build/results/timed" sh "$HERE/test.sh" $TIMED || status=1
fi

# The page tour (harness/pages): every page of Vesper's settings photographed in both looks, for a review by someone who
# cannot see the phone. Only when a commit asks for it with [pages] in its message; it says what it found but never
# holds a release back.
case $(git -C "$ROOT" log -1 --format=%B 2>/dev/null) in
    *"[pages]"*)
        if [ "$TESTS" = yes ]; then
            echo "::group::page tour"
            RESULTS="$HERE/build/results/pages" sh "$HERE/test.sh" pages:redesign pages:native ||
                echo "::warning::the page tour did not finish: its log says where it stopped"
            echo "::endgroup::"
        fi
        ;;
esac
exit $status
