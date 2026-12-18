#!/bin/sh
# Shared/LocalFiles/LocalRowNames.x: a renamed local file's new name in Spotify's song rows, on rows built the way the
# phone's Local Files shows them (Track.Row.Content.Title-internal), with the real store of edits (LocalFiles.m).
. "$(dirname "$0")/../common.sh"
HARNESS_LDFLAGS="-framework AVFoundation -framework CoreMedia -framework CoreVideo -framework ImageIO" \
build_app LocalRowsHarness pw.taurus.localrowsharness "Shared/LocalFiles/LocalRowNames.x" \
    "Shared/LocalFiles/LocalFiles.m Shared/LocalFiles/LocalMatch.m Shared/Images/SGImageSize.m Core/SGLog.m"
