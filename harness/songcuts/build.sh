#!/bin/sh
# Shared/SongCuts (parts of a song cut out): the rules, the store, the watcher against a stand-in player (stubs.m), and the
# editor sheet with the real settings kit. The start at launch is left out (SG_SONGCUTS_MANUAL); main.m starts it.
. "$(dirname "$0")/../common.sh"
HARNESS_CFLAGS="-DSG_SONGCUTS_MANUAL" build_app SongCutsHarness pw.taurus.songcutsharness "" \
    "Shared/SongCuts/SGSongCuts.m Shared/SongCuts/SGSongCutsEditor.m Settings/SGPage.m Settings/SGPageStyle.m Settings/SGRestartBar.m Settings/SGModPage.m Settings/SGPreview.m Settings/SGSheetStyle.m Settings/SGVesperArt.m Core/SGGlass.m Core/SGBackdrop.m Core/SGLog.m Core/SGPrefs.m Core/SGViewTree.m Core/SGFlagForce.m Core/SGUIMode.m App/SettingsSearch.m App/About/ReportText.m Redesigned/Home/HomeGreeting.m"
