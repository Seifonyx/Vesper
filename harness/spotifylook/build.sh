#!/bin/sh
# Vesper's look on the parts of Spotify's own screens it draws over (see main.m): Home's shelf names, Your Library's
# rows, the player's song name, run for real on stand-ins of Spotify's views.
. "$(dirname "$0")/../common.sh"
HARNESS_CFLAGS="-I$SRC/Redesigned/Home -I$SRC/Redesigned/Library"
build_app SpotifyLookHarness pw.taurus.spotifylookharness "Redesigned/Home/HomeHeadings.x Redesigned/Library/LibraryRows.x" \
    "Redesigned/Player/PlayerTitle.m Core/SGLog.m Core/SGPrefs.m Core/SGViewTree.m Core/SGGlass.m Core/SGBackdrop.m Core/SGFlagForce.m Core/SGUIMode.m Settings/SGPageStyle.m Settings/SGSheetStyle.m Settings/SGRestartBar.m Redesigned/Kit/SGRTokens.m Redesigned/Kit/SGRRestyle.m"
