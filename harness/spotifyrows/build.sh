#!/bin/sh
# TaurusX's rows drawn as Spotify's settings rows (Settings/), under a stand-in for Spotify's list (see main.m).
. "$(dirname "$0")/../common.sh"
build_app SpotifyRowsHarness pw.taurus.spotifyrowsharness "" \
    "Settings/SGPage.m Settings/SGPageStyle.m Settings/SGRestartBar.m Core/SGBackdrop.m Core/SGGlass.m Settings/SGModPage.m Settings/SGPreview.m Settings/SGSheetStyle.m Core/SGLog.m Core/SGPrefs.m Core/SGViewTree.m Core/SGFlagForce.m Core/SGUIMode.m"
