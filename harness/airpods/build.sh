#!/bin/sh
# Shared/HeadGestures/HeadGesturesSettings.m (the AirPods gestures page) with the real settings kit; the head-motion side
# stubbed (stubs.m): the page is what is checked.
. "$(dirname "$0")/../common.sh"
build_app AirPodsHarness pw.taurus.airpodsharness "" \
    "Shared/HeadGestures/HeadGesturesSettings.m Settings/SGPage.m Settings/SGPageStyle.m Settings/SGRestartBar.m Settings/SGModPage.m Settings/SGPreview.m Settings/SGGlowSwitch.m Core/SGGlass.m Core/SGBackdrop.m Core/SGLog.m Core/SGPrefs.m Core/SGViewTree.m Core/SGFlagForce.m Core/SGUIMode.m App/SettingsSearch.m App/About/ReportText.m Redesigned/Home/HomeGreeting.m"
