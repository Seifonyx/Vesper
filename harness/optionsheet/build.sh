#!/bin/sh
# Vesper's options sheet (Redesigned/Player/SGRPlayerMenu.m) and where Spotify's rows go in it (SGROptionsGroups.m).
. "$(dirname "$0")/../common.sh"
build_app OptionSheetHarness pw.taurus.optionsheetharness "" \
    "Redesigned/Player/SGRPlayerMenu.m Redesigned/Player/SGROptionsGroups.m Settings/SGVesperArt.m Core/SGLog.m Core/SGPrefs.m Core/SGViewTree.m Core/SGGlass.m Core/SGBackdrop.m Core/SGFlagForce.m Core/SGUIMode.m Settings/SGPageStyle.m Settings/SGSheetStyle.m Settings/SGRestartBar.m Redesigned/Kit/SGRTokens.m Redesigned/Kit/SGRRestyle.m"
