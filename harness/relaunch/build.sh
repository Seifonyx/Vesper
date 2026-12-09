#!/bin/sh
# App/About/Relaunch.m against a stand-in for LiveContainer's LCSharedUtils (see main.m), with the real black box.
. "$(dirname "$0")/../common.sh"
build_app RelaunchHarness pw.taurus.relaunchharness "" "App/About/Relaunch.m Diagnostics/SGBlackBox.m"
