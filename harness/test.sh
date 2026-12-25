#!/bin/sh
# Builds each harness named on the line, runs it on an iOS simulator, and fails unless every one of them logs
# "-- PASS". A name is a harness folder (header) or a folder and the scenario it is launched with
# (player:artwork). Screenshots and logs go to $RESULTS (default harness/build/results).
#
#     THEOS=$HOME/theos harness/test.sh header player:artwork
#
# SIM picks the simulator by UDID; without it, an iPhone on the newest iOS 26+ runtime is created and booted
# (harness/sim.sh, which harness/ci.sh runs early so the boot overlaps other work). Each scenario runs for up to $LIMIT
# seconds (default 30) and ends as soon as it logs PASS or FAIL. The harnesses are built first, BUILD_JOBS (default 3)
# at a time.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
LIMIT=${LIMIT:-30}
[ $# -gt 0 ] || set -- header
RESULTS=${RESULTS:-$HERE/build/results}
rm -rf "$RESULTS"; mkdir -p "$RESULTS"

[ -n "${SIM:-}" ] || SIM=$(sh "$HERE/sim.sh")

# Every harness named, built before any runs, a few at a time: one after another they were most of a run's time.
for run in "$@"; do echo "${run%%:*}"; done | sort -u > "$RESULTS/harnesses.txt"
# Each one's seconds go to build-times.txt, and the slowest are said, so a slow build shows in the check run.
built_from=$(date +%s)
if ! xargs -P "${BUILD_JOBS:-3}" -I{} sh -c 't=$(date +%s); sh "$1/$2/build.sh" > "$3/build-$2.log" 2>&1 || { echo "::error::harness $2 did not build"; tail -40 "$3/build-$2.log"; exit 1; }; echo "$(( $(date +%s) - t )) $2" >> "$3/build-times.txt"'         _ "$HERE" {} "$RESULTS" < "$RESULTS/harnesses.txt"; then
    exit 1
fi
echo "timing: $(wc -l < "$RESULTS/harnesses.txt" | tr -d ' ') harnesses built in $(( $(date +%s) - built_from )) s; slowest: $(sort -rn "$RESULTS/build-times.txt" | head -5 | awk '{printf "%s%s %s s", (NR > 1 ? ", " : ""), $2, $1}')"
if command -v ccache >/dev/null 2>&1; then
    echo "timing: ccache $(ccache -s 2>/dev/null | tr -s ' ' | grep -i -E 'hits|misses' | tr '\n' ';' | sed 's/;$//')"
fi

booting_from=$(date +%s)
xcrun simctl boot "$SIM" 2>/dev/null || true
xcrun simctl bootstatus "$SIM" -b
echo "timing: simulator ready $(( $(date +%s) - booting_from )) s after the harnesses were built"
ran_from=$(date +%s)
: > "$RESULTS/run-times.txt"

failed=""
# perf against perfbase is two runs of separate apps on a shared CI machine, whose noise reaches the budget: a pair
# that fails is run once more (perfbase:again, perf:again) and fails only if it fails again.
case " $* " in *" perfbase "*) case " $* " in *" perf "*) set -- "$@" perfbase:again perf:again ;; esac ;; esac
for run in "$@"; do
    case "$run" in
        *:again)
            case "$failed" in *perf*) ;; *) continue ;; esac
            [ "$run" = perfbase:again ] && failed=$(echo "$failed" | sed 's/ perfbase$//; s/ perfbase / /; s/ perf$//; s/ perf / /')
            ;;
    esac
    harness=${run%%:*}
    name=$(echo "$run" | tr ':' '-')
    app=$(ls -d "$HERE/$harness/build/"*.app | head -1)
    bundle=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$app/Info.plist")
    run_from=$(date +%s)
    xcrun simctl install "$SIM" "$app"
    scenario=$name
    log="$RESULTS/$name.log"
    xcrun simctl terminate "$SIM" "$bundle" 2>/dev/null || true
    # perf is measured against perfbase, run before it: its median and p95 are handed over.
    base=perfbase
    [ "$run" = perf:again ] && base=perfbase-again
    baseline=$(sed -n 's/.*baseline: median \([0-9.]*\) ms, p95 \([0-9.]*\) ms.*/\1 \2/p' "$RESULTS/$base.log" 2>/dev/null | head -1)
    scenario_arg=${run#*:}
    [ "$scenario_arg" = again ] && scenario_arg=${run%%:*}
    SIMCTL_CHILD_HARNESS_BASELINE=$baseline SIMCTL_CHILD_HARNESS_SCENARIO=$scenario_arg xcrun simctl launch --console-pty "$SIM" "$bundle" > "$log" 2>&1 &
    launcher=$!
    # Looked at four times a second, and only the end is photographed: a screenshot a second took longer than the checks.
    # A harness folder may give its own limit in seconds (harness/pages, the page tour, takes minutes).
    limit=$LIMIT
    [ -f "$HERE/$harness/limit" ] && limit=$(tr -d ' \r\n' < "$HERE/$harness/limit")
    i=0
    while [ $i -lt $((limit * 4)) ]; do
        sleep 0.25
        i=$((i + 1))
        grep -q -E -- "-- (PASS|FAIL)" "$log" && break
    done
    xcrun simctl io "$SIM" screenshot "$RESULTS/$scenario-end.png" >/dev/null 2>&1 || true
    xcrun simctl terminate "$SIM" "$bundle" 2>/dev/null || true
    kill $launcher 2>/dev/null || true
    grep "\[harness\]" "$log" || true
    # The page tour's photos (it logs "keep the pages" as it starts, so a tour that stops part way keeps what it took):
    # taken out of the app's Documents before it is uninstalled, made JPEGs and kept on harness-shots as one zip.
    if grep -q "keep the pages" "$log"; then
        pages=$(xcrun simctl get_app_container "$SIM" "$bundle" data 2>/dev/null)/Documents/pages
        kept="$RESULTS/$scenario-pages"
        rm -rf "$kept"; mkdir -p "$kept"
        for png in "$pages"/*.png; do
            [ -f "$png" ] || continue
            sips -s format jpeg -s formatOptions 80 "$png" --out "$kept/$(basename "$png" .png).jpg" >/dev/null 2>&1 || true
        done
        [ -f "$pages/index.txt" ] && cp "$pages/index.txt" "$kept/index.txt"
        count=$(ls "$kept" | grep -c '\.jpg$' || true)
        if [ "$count" -gt 0 ] && [ -n "${GH_TOKEN:-}" ] && [ -n "${GITHUB_REPOSITORY:-}" ]; then
            commit=$(git rev-parse HEAD 2>/dev/null || echo unknown)
            zip="$RESULTS/$scenario-pages.zip"
            # Tried three times: harness-shots takes other runs' pictures too, and a put that crosses one is refused.
            put() {
                for try in 1 2 3; do
                    gh api -X PUT "repos/$GITHUB_REPOSITORY/contents/shots/$commit/$scenario.zip" -f branch=harness-shots \
                        -f message="pages: $scenario at $commit" -F "content=@$zip.b64" >/dev/null 2>&1 && return 0
                    sleep 4
                done
                return 1
            }
            if ( cd "$kept" && rm -f "$zip" && zip -q -r "$zip" . ) && base64 -i "$zip" | tr -d '\n' > "$zip.b64" && put; then
                echo "[harness] $scenario: $count page picture(s) kept: harness-shots shots/$commit/$scenario.zip"
            else
                echo "[harness] $scenario: $count page picture(s) not kept"
            fi
        else
            echo "[harness] $scenario: $count page picture(s), none kept"
        fi
    fi
    xcrun simctl uninstall "$SIM" "$bundle" 2>/dev/null || true
    # A harness that asks for it (it logs "keep the screenshot") has its end photo kept on the harness-shots branch, in
    # the commit's own folder, to be looked at by someone who cannot see the simulator: the keeper's runs keep no files.
    if grep -q "keep the screenshot" "$log" && [ -n "${GH_TOKEN:-}" ] && [ -n "${GITHUB_REPOSITORY:-}" ] && [ -f "$RESULTS/$scenario-end.png" ]; then
        commit=$(git rev-parse HEAD 2>/dev/null || echo unknown)
        shot="$RESULTS/$scenario-end"
        if sips -s format jpeg -s formatOptions 82 -Z 1400 "$shot.png" --out "$shot.jpg" >/dev/null 2>&1 &&
            base64 -i "$shot.jpg" | tr -d '\n' > "$shot.b64" &&
            gh api -X PUT "repos/$GITHUB_REPOSITORY/contents/shots/$commit/$scenario.jpg" -f branch=harness-shots \
                -f message="screenshot: $scenario at $commit" -F "content=@$shot.b64" >/dev/null 2>&1; then
            echo "[harness] $scenario screenshot kept: harness-shots shots/$commit/$scenario.jpg"
        else
            echo "[harness] $scenario screenshot not kept"
        fi
    fi
    echo "$(( $(date +%s) - run_from )) $scenario" >> "$RESULTS/run-times.txt"
    if grep -q -- "-- FAIL" "$log"; then
        # The wrong checks by name, as errors, so the check run's summary says which (its text keeps only the log's end).
        grep -- "-- WRONG" "$log" | sed 's/.*\[harness\] /::error::'"$scenario"': /' | cut -c1-400
        failed="$failed $scenario"
    elif ! grep -q -- "-- PASS" "$log"; then
        echo "::error::$scenario logged neither PASS nor FAIL in ${LIMIT}s"
        tail -40 "$log"
        failed="$failed $scenario"
    fi
done

echo "timing: $(wc -l < "$RESULTS/run-times.txt" | tr -d ' ') runs in $(( $(date +%s) - ran_from )) s; slowest: $(sort -rn "$RESULTS/run-times.txt" | head -5 | awk '{printf "%s%s %s s", (NR > 1 ? ", " : ""), $2, $1}')"
if [ -n "$failed" ]; then
    echo "::error::harnesses failed:$failed"
    exit 1
fi
echo "harnesses passed: $*"
