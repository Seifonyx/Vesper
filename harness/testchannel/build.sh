#!/bin/sh
# App/TestRunner/TestChannel.m in an app of its own (see main.m), with GitHub played by the harness, as build 0.62.0.4.
. "$(dirname "$0")/../common.sh"
HARNESS_CFLAGS="-I$SRC/App/TestRunner -DSG_VERSION=\"0.62.0.4\"" HARNESS_LDFLAGS="-framework Security" \
    build_app TestChannelHarness pw.taurus.testchannelharness "" "App/TestRunner/TestChannel.m"
