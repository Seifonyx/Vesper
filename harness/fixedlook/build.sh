#!/bin/sh
# Vesper's look fixed (Core/SGPrefs.m SGLookFixed): choices an earlier build stored, cleared and ignored.
. "$(dirname "$0")/../common.sh"
build_app FixedLookHarness pw.taurus.fixedlookharness "" "Core/SGPrefs.m"
