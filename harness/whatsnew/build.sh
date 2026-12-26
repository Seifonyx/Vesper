#!/bin/sh
# What's New after an update (App/WhatsNew.m), shown by itself at launch as on the phone (see main.m).
. "$(dirname "$0")/../common.sh"
HARNESS_CFLAGS='-DSG_VERSION="0.62.0.16"' build_app WhatsNewHarness pw.taurus.whatsnewharness "" "App/WhatsNew.m App/About/Update.m Settings/SGVesperArt.m Settings/SGSheetStyle.m"
