#!/bin/sh
# The playing bar's progress as Vesper's wave (Redesigned/Kit/SGRWaveProgress.m), drawn and read back (see main.m).
. "$(dirname "$0")/../common.sh"
build_app WaveHarness pw.taurus.waveharness "" "Redesigned/Kit/SGRWaveProgress.m"
