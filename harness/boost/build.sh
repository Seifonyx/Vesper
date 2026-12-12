#!/bin/sh
# Boost's sound (Shared/AudioBoost/SGBoostDSP.m) and the program image the audio hooks look in (Core/SGRebind.m).
. "$(dirname "$0")/../common.sh"
build_app BoostHarness pw.taurus.boostharness "" "Shared/AudioBoost/SGBoostDSP.m Core/SGRebind.m"
