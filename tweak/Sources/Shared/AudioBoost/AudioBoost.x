// Boost on Spotify's output (Shared/Audio/SGAudioPipeline): after Audio Lab's effects, before the vibrations and the
// visualiser read it. The sound itself is SGBoostDSP.m's.
#import <AudioToolbox/AudioToolbox.h>
#import <stdatomic.h>
#import "Core/SGCore.h"
#import "Shared/Audio/SGAudioPipeline.h"
#import "AudioBoost.h"
#import "Shared/AudioEffects/SGSongSound.h"
#import "SGBoostDSP.h"

enum { kScratchFrames = 4096 };
static const NSTimeInterval kReportEvery = 30;

static _Atomic(SGBoost *) sg_boost;     // made off the render thread; a replaced one is freed a few seconds later
static atomic_uint_fast64_t sg_layout;  // format flags | channels << 32 | bytes per sample << 48; 0 = passes as it is
static float sg_left[kScratchFrames], sg_right[kScratchFrames];

double SGBoostGainDB(void) {
    double value = [NSUserDefaults.standardUserDefaults doubleForKey:SGKeyBoost];
    return value > 0 ? fmin(value, SGBoostMaximumDB) : 0;
}

BOOL SGBoostReachable(void) {
    return SGAudioPipelineReachable();
}

static void startReports(void);

void SGBoostSetGainDB(double decibels) {
    double value = decibels > 0 ? fmin(decibels, SGBoostMaximumDB) : 0;
    double before = SGBoostGainDB();
    [NSUserDefaults.standardUserDefaults setDouble:value forKey:SGKeyBoost];
    SGBoostSetGain(atomic_load(&sg_boost), value);
    if ((before > 0) != (value > 0)) SGLog(@"boost: %@", value > 0 ? [NSString stringWithFormat:@"on, +%.1f dB", value] : @"off");
    if (value > 0) startReports();
    SGSongSoundEdited();
}

#pragma mark - the render thread

static inline float readSample(const void *data, UInt32 index, UInt32 bytes, BOOL isFloat) {
    if (bytes == 4) return isFloat ? ((const float *)data)[index] : ((const int32_t *)data)[index] / 2147483648.0f;
    return ((const int16_t *)data)[index] / 32768.0f;
}

static inline void writeSample(void *data, UInt32 index, float value, UInt32 bytes, BOOL isFloat) {
    if (bytes == 4 && isFloat) {
        ((float *)data)[index] = value;
    } else if (bytes == 4) {
        ((int32_t *)data)[index] = (int32_t)lrintf(fmaxf(-1, fminf(value, 0.9999999f)) * 2147483647.0f);
    } else {
        ((int16_t *)data)[index] = (int16_t)lrintf(fmaxf(-1, fminf(value, 0.99997f)) * 32767.0f);
    }
}

static OSStatus rendered(void *refCon, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *timestamp, UInt32 bus,
                         UInt32 frames, AudioBufferList *data) {
    if (!(*flags & kAudioUnitRenderAction_PostRender) || bus != 0 || !data || !data->mNumberBuffers || !frames) return noErr;
    SGBoost *boost = atomic_load_explicit(&sg_boost, memory_order_acquire);
    uint64_t layout = atomic_load_explicit(&sg_layout, memory_order_relaxed);
    if (!boost || !layout) return noErr;
    UInt32 formatFlags = (UInt32)layout, channels = (UInt32)(layout >> 32) & 0xffff, bytes = (UInt32)(layout >> 48);
    BOOL isFloat = (formatFlags & kAudioFormatFlagIsFloat) != 0, split = (formatFlags & kAudioFormatFlagIsNonInterleaved) != 0;
    BOOL fits = split ? data->mNumberBuffers == channels : data->mNumberBuffers == 1 && data->mBuffers[0].mNumberChannels == channels;
    for (UInt32 b = 0; fits && b < data->mNumberBuffers; b++)
        fits = data->mBuffers[b].mData && data->mBuffers[b].mDataByteSize == frames * bytes * (split ? 1 : channels);
    if (!fits) return noErr;
    BOOL silent = (*flags & kAudioUnitRenderAction_OutputIsSilence) != 0;
    // Off and settled, or silence with nothing held back: the sound is left exactly as it is (not even converted).
    if (!SGBoostWanted(boost) || (silent && !SGBoostActive(boost))) return noErr;
    if (silent) for (UInt32 b = 0; b < data->mNumberBuffers; b++) memset(data->mBuffers[b].mData, 0, data->mBuffers[b].mDataByteSize);

    if (split && isFloat && bytes == 4) {
        float *left = data->mBuffers[0].mData, *right = channels > 1 ? data->mBuffers[1].mData : left;
        SGBoostProcess(boost, left, right, frames);
    } else {
        UInt32 stride = split ? 1 : channels, secondOffset = !split && channels > 1 ? 1 : 0;
        void *first = data->mBuffers[0].mData, *second = split && channels > 1 ? data->mBuffers[1].mData : first;
        for (UInt32 done = 0; done < frames;) {
            UInt32 count = MIN(frames - done, (UInt32)kScratchFrames);
            for (UInt32 i = 0; i < count; i++) {
                UInt32 at = (done + i) * stride;
                sg_left[i] = readSample(first, at, bytes, isFloat);
                sg_right[i] = channels > 1 ? readSample(second, at + secondOffset, bytes, isFloat) : sg_left[i];
            }
            SGBoostProcess(boost, sg_left, channels > 1 ? sg_right : sg_left, count);
            for (UInt32 i = 0; i < count; i++) {
                UInt32 at = (done + i) * stride;
                writeSample(first, at, sg_left[i], bytes, isFloat);
                if (channels > 1) writeSample(second, at + secondOffset, sg_right[i], bytes, isFloat);
            }
            done += count;
        }
    }
    if (silent && SGBoostActive(boost)) *flags &= ~kAudioUnitRenderAction_OutputIsSilence;
    return noErr;
}

#pragma mark - off the render thread

static void prepareOutput(AudioUnit unit) {
    AudioStreamBasicDescription format = {0};
    UInt32 size = sizeof format;
    OSStatus status = AudioUnitGetProperty(unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, 0, &format, &size);
    UInt32 bytes = format.mBitsPerChannel / 8;
    BOOL isFloat = (format.mFormatFlags & kAudioFormatFlagIsFloat) != 0;
    BOOL takes = status == noErr && format.mFormatID == kAudioFormatLinearPCM && format.mSampleRate > 1000 && format.mChannelsPerFrame >= 1 &&
                 format.mChannelsPerFrame <= 8 && ((bytes == 4) || (bytes == 2 && !isFloat)) &&
                 (isFloat || (format.mFormatFlags & kAudioFormatFlagIsSignedInteger)) &&
                 !(format.mFormatFlags & kLinearPCMFormatFlagsSampleFractionMask);
    if (!takes) {
        atomic_store(&sg_layout, 0);
        SGLog(@"boost: Spotify's output is not a format Boost takes (status %d, %u-bit); its sound passes as it is", (int)status,
              (unsigned)format.mBitsPerChannel);
        return;
    }
    SGBoost *now = atomic_load(&sg_boost);
    if (!now || SGBoostSampleRate(now) != format.mSampleRate) {
        SGBoost *made = SGBoostCreate(format.mSampleRate);
        SGBoostSetGain(made, SGBoostGainDB());
        SGBoost *old = atomic_exchange(&sg_boost, made);
        if (old) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            SGBoostDestroy(old);
        });
    }
    atomic_store(&sg_layout, (uint64_t)format.mFormatFlags | (uint64_t)(format.mChannelsPerFrame & 0xffff) << 32 | (uint64_t)bytes << 48);
    SGLog(@"boost: ready on Spotify's output (%.0f Hz, %u channels, %u-bit %@%@), %@", format.mSampleRate, (unsigned)format.mChannelsPerFrame,
          (unsigned)format.mBitsPerChannel, isFloat ? @"float" : @"integer",
          (format.mFormatFlags & kAudioFormatFlagIsNonInterleaved) ? @", a buffer per channel" : @"",
          SGBoostGainDB() > 0 ? [NSString stringWithFormat:@"+%.1f dB", SGBoostGainDB()] : @"off");
    dispatch_async(dispatch_get_main_queue(), ^{
        if (SGBoostGainDB() > 0) startReports();
    });
}

// While Boost is on, what it did goes to the log every half minute: the proof that the song was louder and nothing
// went over the ceiling.
static void startReports(void) {
    static NSTimer *timer;
    if (timer.valid) return;
    timer = [NSTimer scheduledTimerWithTimeInterval:kReportEvery repeats:YES block:^(NSTimer *t) {
        SGBoost *boost = atomic_load(&sg_boost);
        if (SGBoostGainDB() <= 0 && !SGBoostActive(boost)) {
            [t invalidate];
            return;
        }
        double peak = SGBoostTakePeakDB(boost), reduction = SGBoostTakeReductionDB(boost);
        if (!boost || !isfinite(peak)) return;
        SGLog(@"boost: +%.1f dB; the loudest moment %.1f dB under full scale, the limiter took up to %.1f dB off peaks (ceiling %.0f dB)",
              SGBoostGainDB(), -peak, reduction, SGBoostCeilingDB);
    }];
}

%ctor {
    static const SGAudioProcessor processor = {prepareOutput, rendered};
    if (!SGAudioPipelineRegister(SGAudioStageBoost, &processor)) {
        SGLog(@"boost: Spotify's sound cannot be reached in this install");
        return;
    }
    if (SGBoostGainDB() > 0) SGLog(@"boost: waiting for Spotify's output, +%.1f dB", SGBoostGainDB());
}
