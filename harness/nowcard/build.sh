#!/bin/sh
# The Now card at the top of Vesper's page (App/NowCard.m), laid out and tapped (see main.m).
. "$(dirname "$0")/../common.sh"
build_app NowCardHarness pw.taurus.nowcardharness "" "App/NowCard.m"
