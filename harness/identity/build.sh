#!/bin/sh
# Vesper's identity across the app: the launch mark, the mark in loading pictures, the save check, Vesper's words on
# Spotify's empty and offline screens, the share sign, the two-beat vibrations, the one icon set and the empty lists'
# pixel player (see main.m).
. "$(dirname "$0")/../common.sh"
build_app IdentityHarness pw.taurus.identityharness "Redesigned/Kit/SGRLoadingMark.x Redesigned/Kit/SGRWords.x" \
    "Settings/SGVesperArt.m Settings/SGSheetStyle.m App/LaunchMark.m Redesigned/Kit/SGRSaveCheck.m Redesigned/Kit/SGRTabular.m Redesigned/Kit/SGRControlSymbols.m Shared/Haptics/SGFeedback.m"
