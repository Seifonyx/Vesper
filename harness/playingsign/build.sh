#!/bin/sh
# Vesper's playing sign (Native/Appearance/PlayingSign.x and Redesigned/Kit/SGRPlayingSign.x) over a stand-in for
# Spotify's play indicators (see main.m); the scenario (native or redesign) picks the look.
. "$(dirname "$0")/../common.sh"
build_app PlayingSignHarness pw.taurus.playingsignharness "Native/Appearance/PlayingSign.x Redesigned/Kit/SGRPlayingSign.x" \
    "Settings/SGVesperArt.m Settings/SGSheetStyle.m Core/SGPrefs.m Core/SGUIMode.m"
