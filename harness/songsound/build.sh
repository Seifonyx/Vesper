#!/bin/sh
# Each song's own sound (Shared/AudioEffects/SGSongSound.m) with Audio Lab's real settings and presets; the engine, the
# player's speed and Boost stood in for by stubs.m (see main.m).
. "$(dirname "$0")/../common.sh"
HARNESS_CFLAGS="-I$SRC/Shared/AudioEffects"
build_app SongSoundHarness pw.taurus.songsoundharness "" \
    "Shared/AudioEffects/SGSongSound.m Shared/AudioEffects/AudioEffectsSettings.m Shared/AudioEffects/AudioEffectsPresets.m Core/SGLog.m Core/SGPrefs.m Core/SGViewTree.m Core/SGFlagForce.m Core/SGUIMode.m"
