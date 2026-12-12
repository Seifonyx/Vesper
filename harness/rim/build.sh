#!/bin/sh
# The playing bar's progress along its lower edge (Redesigned/Kit/SGRRimProgress.m), drawn and read back, and Vesper's
# colour (Redesigned/Kit/SGRAccent.h) (see main.m).
. "$(dirname "$0")/../common.sh"
build_app RimHarness pw.taurus.rimharness "" "Redesigned/Kit/SGRRimProgress.m"
