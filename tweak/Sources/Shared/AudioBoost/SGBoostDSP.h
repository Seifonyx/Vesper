// Boost's sound, with no side effects (AudioBoost.x feeds it Spotify's output): the song made louder by a gain, then
// held under clipping by a look-ahead limiter, so it gets louder without crackling.
//
// The limiter sees each peak 5 ms before it plays and lowers the gain smoothly ahead of it, so no sample goes over the
// ceiling (1 dB under full scale) and the gain never jumps: a jump in gain is what is heard as a click or crackle. The
// gain comes back up over about a tenth of a second once the peak has passed. At 0 dB nothing is done to the sound at
// all; going on and off crossfades over one buffer.
#pragma once
#include <stdint.h>
#include <stdbool.h>

typedef struct SGBoost SGBoost;

#define SGBoostMaximumDB 12.0
#define SGBoostCeilingDB (-1.0)

SGBoost *SGBoostCreate(double sampleRate);
void SGBoostDestroy(SGBoost *boost);
double SGBoostSampleRate(const SGBoost *boost);
// Any thread: the gain wanted, 0 (off) to SGBoostMaximumDB; reached smoothly over about 30 ms.
void SGBoostSetGain(SGBoost *boost, double decibels);
// The render thread: `right` may be `left` (one channel). In place.
void SGBoostProcess(SGBoost *boost, float *left, float *right, uint32_t frames);
// Whether it is doing anything (off and settled: the sound passes untouched).
bool SGBoostActive(const SGBoost *boost);
// Whether SGBoostProcess would change a buffer now: on, or asked to come on. Cheap, any thread.
bool SGBoostWanted(const SGBoost *boost);
// Since the last call: the loudest sample it put out, and the most the limiter took off, in dB (0 when none).
double SGBoostTakePeakDB(SGBoost *boost);
double SGBoostTakeReductionDB(SGBoost *boost);
