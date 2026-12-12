#import <Foundation/Foundation.h>
#include <math.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>
#import "SGBoostDSP.h"

// How the limiter keeps every sample under the ceiling without a jump in gain (SGBoostDSP.h): the gain a sample needs
// (`need`, the ceiling over its peak, never above 1) is held at its lowest over the last L samples (`held`), allowed to
// come back up only slowly (`rel`), and averaged over the last L samples (`smooth`); the sample plays L - 1 samples
// after it came in. Each of the L values averaged for a sample's turn is no more than the gain that sample needs, so
// their average is not either, and an average moves by at most 1/L of a step each sample, so the gain glides.
struct SGBoost {
    double rate;
    uint32_t length;                // L: the look-ahead, 5 ms
    float *ringLeft, *ringRight;    // the sound waiting its turn (already made louder), L samples
    uint32_t ringAt;
    float *dequeValue;              // the lowest `need` over the window: values rising from the front, L + 1 places
    uint64_t *dequeIndex;           // (the window's L and the one coming in, before the oldest leaves)
    uint32_t dequeHead, dequeSize;
    uint64_t count;                 // samples taken while on
    double *box;                    // the last L `rel` values (exact, so their sum does not drift)
    uint32_t boxAt;
    double boxSum, rel, gain;
    double gainStep, releaseStep;
    float ceiling;
    _Atomic float target;           // the linear gain wanted
    atomic_int on;
    _Atomic float peak, lowest;     // since the last Take
};

static void reset(SGBoost *boost) {
    memset(boost->ringLeft, 0, boost->length * sizeof(float));
    memset(boost->ringRight, 0, boost->length * sizeof(float));
    for (uint32_t i = 0; i < boost->length; i++) boost->box[i] = 1;
    boost->ringAt = boost->dequeHead = boost->dequeSize = boost->boxAt = 0;
    boost->count = 0;
    boost->boxSum = boost->length;
    boost->rel = 1;
    boost->gain = 1;
}

SGBoost *SGBoostCreate(double sampleRate) {
    if (!(sampleRate > 1000)) return NULL;
    SGBoost *boost = calloc(1, sizeof *boost);
    if (!boost) return NULL;
    boost->rate = sampleRate;
    boost->length = (uint32_t)fmax(2, lround(sampleRate * 0.005));
    uint32_t n = boost->length;
    boost->ringLeft = calloc(n, sizeof(float));
    boost->ringRight = calloc(n, sizeof(float));
    boost->dequeValue = calloc(n + 1, sizeof(float));
    boost->dequeIndex = calloc(n + 1, sizeof(uint64_t));
    boost->box = calloc(n, sizeof(double));
    if (!boost->ringLeft || !boost->ringRight || !boost->dequeValue || !boost->dequeIndex || !boost->box) {
        SGBoostDestroy(boost);
        return NULL;
    }
    boost->gainStep = 1 - exp(-1 / (0.03 * sampleRate));
    boost->releaseStep = 1 - exp(-1 / (0.12 * sampleRate));
    boost->ceiling = (float)pow(10, SGBoostCeilingDB / 20);
    atomic_store(&boost->target, 1.0f);
    atomic_store(&boost->peak, 0.0f);
    atomic_store(&boost->lowest, 1.0f);
    reset(boost);
    return boost;
}

void SGBoostDestroy(SGBoost *boost) {
    if (!boost) return;
    free(boost->ringLeft);
    free(boost->ringRight);
    free(boost->dequeValue);
    free(boost->dequeIndex);
    free(boost->box);
    free(boost);
}

double SGBoostSampleRate(const SGBoost *boost) {
    return boost ? boost->rate : 0;
}

void SGBoostSetGain(SGBoost *boost, double decibels) {
    if (!boost) return;
    if (!(decibels > 0)) decibels = 0;
    if (decibels > SGBoostMaximumDB) decibels = SGBoostMaximumDB;
    atomic_store(&boost->target, (float)pow(10, decibels / 20));
}

bool SGBoostActive(const SGBoost *boost) {
    return boost && atomic_load_explicit(&((SGBoost *)boost)->on, memory_order_relaxed);
}

bool SGBoostWanted(const SGBoost *boost) {
    if (!boost) return false;
    SGBoost *b = (SGBoost *)boost;
    return atomic_load_explicit(&b->on, memory_order_relaxed) || atomic_load_explicit(&b->target, memory_order_relaxed) > 1.0001f;
}

static void raiseTo(_Atomic float *slot, float value) {
    float now = atomic_load_explicit(slot, memory_order_relaxed);
    while (value > now && !atomic_compare_exchange_weak(slot, &now, value)) {}
}

static void lowerTo(_Atomic float *slot, float value) {
    float now = atomic_load_explicit(slot, memory_order_relaxed);
    while (value < now && !atomic_compare_exchange_weak(slot, &now, value)) {}
}

// One sample pair through the gain and the limiter; returns the pair that plays now.
static inline void step(SGBoost *boost, double target, float inLeft, float inRight, float *outLeft, float *outRight,
                        float *loudest, double *least) {
    uint32_t n = boost->length;
    boost->gain += (target - boost->gain) * boost->gainStep;
    // A sample that is not a number (a broken buffer) is taken as silence, so it cannot reach the average below.
    if (!isfinite(inLeft)) inLeft = 0;
    if (!isfinite(inRight)) inRight = 0;
    float left = (float)(inLeft * boost->gain), right = (float)(inRight * boost->gain);
    float level = fmaxf(fabsf(left), fabsf(right));
    float need = level > boost->ceiling ? boost->ceiling / level : 1.0f;

    // The lowest `need` of the last L samples. It holds L + 1 at most: with L places, a window of rising needs filled
    // it and the next one written over the lowest (on 12 December a click went through at full scale).
    uint32_t places = n + 1;
    uint64_t now = boost->count++;
    while (boost->dequeSize) {
        uint32_t back = (boost->dequeHead + boost->dequeSize - 1) % places;
        if (boost->dequeValue[back] < need) break;
        boost->dequeSize--;
    }
    uint32_t at = (boost->dequeHead + boost->dequeSize) % places;
    boost->dequeValue[at] = need;
    boost->dequeIndex[at] = now;
    boost->dequeSize++;
    while (now >= n && boost->dequeIndex[boost->dequeHead] <= now - n) {
        boost->dequeHead = (boost->dequeHead + 1) % places;
        boost->dequeSize--;
    }
    double held = boost->dequeValue[boost->dequeHead];
    boost->rel = held < boost->rel ? held : boost->rel + (held - boost->rel) * boost->releaseStep;
    boost->boxSum += boost->rel - boost->box[boost->boxAt];
    boost->box[boost->boxAt] = boost->rel;
    boost->boxAt = (boost->boxAt + 1) % n;
    // Added up again once a round, so rounding never builds up over a long song.
    if (boost->boxAt == 0) {
        double sum = 0;
        for (uint32_t i = 0; i < n; i++) sum += boost->box[i];
        boost->boxSum = sum;
    }
    double smooth = fmin(1, boost->boxSum / n);

    boost->ringLeft[boost->ringAt] = left;
    boost->ringRight[boost->ringAt] = right;
    boost->ringAt = (boost->ringAt + 1) % n;
    float playLeft = (float)(boost->ringLeft[boost->ringAt] * smooth), playRight = (float)(boost->ringRight[boost->ringAt] * smooth);
    // Never reached in practice (the average above already holds it); rounding cannot make it crackle either.
    playLeft = fmaxf(-0.999f, fminf(0.999f, playLeft));
    playRight = fmaxf(-0.999f, fminf(0.999f, playRight));
    *outLeft = playLeft;
    *outRight = playRight;
    *loudest = fmaxf(*loudest, fmaxf(fabsf(playLeft), fabsf(playRight)));
    if (smooth < *least) *least = smooth;
}

void SGBoostProcess(SGBoost *boost, float *left, float *right, uint32_t frames) {
    if (!boost || !left || !frames) return;
    bool mono = !right || right == left;
    if (mono) right = left;
    double target = atomic_load_explicit(&boost->target, memory_order_relaxed);
    bool on = atomic_load_explicit(&boost->on, memory_order_relaxed);
    bool wanted = target > 1.0001;
    if (!on && !wanted) return;
    float loudest = 0;
    double least = 1;
    // Coming on, the sound crossfades from untouched to boosted over this buffer.
    bool fadeIn = !on;
    if (fadeIn) {
        reset(boost);
        atomic_store(&boost->on, 1);
    }
    // Going off once the gain is back to 1 and nothing is held: crossfades back to untouched over this buffer.
    bool fadeOut = on && !wanted && fabs(boost->gain - 1) < 1e-4 && boost->boxSum >= boost->length * (1 - 1e-4);
    for (uint32_t i = 0; i < frames; i++) {
        float dryLeft = left[i], dryRight = right[i], wetLeft, wetRight;
        step(boost, target, dryLeft, dryRight, &wetLeft, &wetRight, &loudest, &least);
        if (fadeIn || fadeOut) {
            // The untouched side of the crossfade held under the ceiling too, so a loud song does not pass it while
            // Boost comes on or goes off (12 December: 0.2 dB over in the first buffer).
            float level = fmaxf(fabsf(dryLeft), fabsf(dryRight));
            float held = level > boost->ceiling ? boost->ceiling / level : 1.0f;
            float heldLeft = dryLeft * held, heldRight = dryRight * held;
            float t = (float)(i + 1) / frames;
            if (fadeOut) t = 1 - t;
            wetLeft = heldLeft + (wetLeft - heldLeft) * t;
            wetRight = heldRight + (wetRight - heldRight) * t;
        }
        left[i] = wetLeft;
        if (!mono) right[i] = wetRight;
    }
    if (fadeOut) atomic_store(&boost->on, 0);
    raiseTo(&boost->peak, loudest);
    lowerTo(&boost->lowest, (float)least);
}

double SGBoostTakePeakDB(SGBoost *boost) {
    if (!boost) return -INFINITY;
    float peak = atomic_exchange(&boost->peak, 0.0f);
    return peak > 0 ? 20 * log10(peak) : -INFINITY;
}

double SGBoostTakeReductionDB(SGBoost *boost) {
    if (!boost) return 0;
    float lowest = atomic_exchange(&boost->lowest, 1.0f);
    return lowest < 1 ? -20 * log10(lowest) : 0;
}
