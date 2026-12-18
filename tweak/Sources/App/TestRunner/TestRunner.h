// The test runner (TestRunner.m): runs a test-run.json put in Documents/spoti.pw (with Test builds on), writing
// test-results/<id>.txt there.
#import <Foundation/Foundation.h>

NSString *SGTestRunFolder(void);
// Takes a pending run and starts it; NO when there is none, Test builds is off, or a run is going.
BOOL SGTestRunPending(void);
// Runs `run` ({id, steps}) on the caller's thread (not main), writing its lines to `resultPath`.
void SGTestRun(NSDictionary *run, NSString *resultPath);
// The queue runs go on, one at a time, whichever way they came.
dispatch_queue_t SGTestRunQueue(void);

// TestChannel.m: runs from a private GitHub repository, for testing without the USB cable. The token (a fine-grained
// one for that repository) is kept in the Keychain; nil when none is set. An empty one removes it.
NSString *SGTestChannelToken(void);
// The build a run asks for ("needs") when this one (`build`) is older; nil when it can run here (none asked, or this
// build is that one or later). A run for a later build stays on GitHub, unseen, until the phone has updated.
NSString *SGTestRunNeeds(NSDictionary *run, NSString *build);
BOOL SGTestChannelSetToken(NSString *token);
// Where a run's results and a report's files are written before they are sent (made if missing).
NSString *SGTestResultsFolder(void);
// Sends a report (App/About/Report.m) written at `path` in SGTestResultsFolder, with the files beside it named
// <its name>-shot-<n>.jpg and <its name>-recording-<n>.mp4, to the private repository as results/report-<time>.txt.
// `done` on main: NO with why when there is no token or GitHub did not take it.
void SGTestChannelSendReport(NSString *path, void (^done)(BOOL sent, NSString *why));
// Asks the phone's owner before a run: a card at the top with Start, which can be shrunk to a pill and brought back, so
// the run waits there until started; `start` on Start. When a run is asked about already, or there is no screen,
// `later` is called at once. Main thread.
void SGTestRunAsk(NSDictionary *run, NSString *key, void (^start)(void), void (^later)(void));

// TestVideo.m: a run on video. The app itself through ReplayKit (iOS asks the owner once to allow it), and the owner's
// own screen recording picked in the photo picker; both written small (H.264, the long side at most 1280 pixels).
// Starts the app's video, written to `path`; NO with why when it cannot (not allowed, not available). Not main.
BOOL SGTestVideoStart(NSString *path, NSString **why);
// Seconds into the app's video now; -1 when none is being made (or its first frame has not come).
double SGTestVideoNow(void);
BOOL SGTestVideoRecording(void);
// Stops the app's capture for a time (the owner's own recording), its file kept open; NO starts it again. Not main.
void SGTestVideoPause(BOOL paused);
// Ends the app's video: NO when nothing was written. Not main.
BOOL SGTestVideoStop(double *seconds, unsigned long long *bytes);
// A video made smaller to send, near `bytesAtMost` (3 Mbit/s at most), frame by frame, or else through AVFoundation's
// exporter; NO with why each way failed. Not main.
BOOL SGTestVideoShrink(NSURL *from, NSURL *to, unsigned long long bytesAtMost, double *seconds, NSString **why);
// The exporter's way alone (1280 x 720 at most, cut at bytesAtMost). Not main.
BOOL SGTestVideoShrinkByExport(NSURL *from, NSURL *to, unsigned long long bytesAtMost, double *seconds, NSString **why);
// `file` copied to `base` plus its own kind's extension (.mov when it has none); nil when it could not be.
NSURL *SGTestVideoKeep(NSURL *file, NSString *base);
// The photo picker, showing screen recordings; the one picked kept at `base` (SGTestVideoKeep). nil when none was picked
// in `limit` s. Not main.
NSURL *SGTestVideoPickRecording(NSString *base, NSTimeInterval limit);
// Whether the screen is being recorded (the owner's screen recording, or this app's own video).
BOOL SGTestVideoScreenCaptured(void);
