#!/bin/sh
# Vesper's settings kit of 0.62.0.16 with the real code: the restart bar, the before and after previews, search, what a
# report says of the settings, and Home's greeting (see main.m).
. "$(dirname "$0")/../common.sh"
build_app SettingsKitHarness pw.taurus.settingskitharness "" \
    "Settings/SGPage.m Settings/SGPageStyle.m Settings/SGRestartBar.m Settings/SGModPage.m Settings/SGPreview.m Settings/SGSheetStyle.m Settings/SGVesperArt.m Core/SGGlass.m Core/SGBackdrop.m Core/SGLog.m Core/SGPrefs.m Core/SGViewTree.m Core/SGFlagForce.m Core/SGUIMode.m App/SettingsSearch.m App/About/ReportText.m Redesigned/Home/HomeGreeting.m"
