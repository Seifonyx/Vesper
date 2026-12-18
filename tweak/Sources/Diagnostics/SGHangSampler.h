#import <Foundation/Foundation.h>

// Runs the sampler until the matching stop, or for `seconds` when that is above 0 (no stop then).
void SGHangSamplerStart(NSString *reason, NSTimeInterval seconds);
void SGHangSamplerStop(void);
// Freezes only (the main thread held over a second), until the matching stop; callable from any thread. For test runs:
// on 4 December the app froze on the phone as Vesper's page opened mid-test and iOS closed it, and the log could not
// say where it was stuck.
void SGHangSamplerWatchFreezes(NSString *reason);
void SGHangSamplerStopFreezes(void);
// While the stutter log watches (SGStutterLog.m): each stall over 100 ms sampled twice at most, as a line "stutter: stack
// at <ms> (sample <n>): <frames>", the system's plumbing left out. 18 December 2026: the stutter log said a frame was late
// and which layout was slowest, but in the 443 ms opening the player no layout took over 12 ms, so the time was elsewhere.
void SGHangSamplerWatchStutters(void);
void SGHangSamplerStopStutters(void);
// The line for one sample's frames (each "image symbol+offset", innermost first); used by the watch, and by the harness.
NSString *SGHangSamplerStutterLine(NSArray<NSString *> *frames, double stalledMs, int index);
