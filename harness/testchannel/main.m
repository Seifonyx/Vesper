// The test channel (App/TestRunner/TestChannel.m) with GitHub played here: a URL protocol answers its requests to
// api.github.com. Before its code starts, a run of an earlier launch is left as one whose app quit during it (on
// 2 December a run was taken and its results never came): remembered, its results file two steps in, not sent. Checks:
//   1 its results are sent first, and when that fails they are still remembered, with no run looked for meanwhile
//   2 sent again: with a note that the app quit during the run and the app's log from the run's start to the quitting
//     (not before, not after), the note once
//   3 a new run is looked for only after that, taken, remembered while it runs, its results sent, then forgotten
//   4 the newest results of a build that remembered nothing are sent once, noted as such
//   5 a run's pictures all arrive, one at a time and before its results, none refused as a clash (GitHub is played
//     refusing an upload sent while another is still being made, as it does)
//   6 a run's video goes to the "videos" release (made the first time), before its results, which say where it went
// Launched as testchannel:needs (nothing left from an earlier launch, so it fits the time a harness has), instead:
//   1 a run for a later build ("needs": "0.62.0.5", this harness being 0.62.0.4) is left on GitHub: not deleted, not
//     asked about, not run, noted in the log once however many times it is looked at (on 9 December a run for
//     0.62.0.3 was run by 0.62.0.2 before the phone had updated)
//   2 then one for this build ("needs": "0.62.0.4") is taken and run; runs are in next-run.json, not run.json
// The log ends with "testchannel checks: n of 6 right -- PASS" (n of 2 for needs).
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

extern NSString *const SGKeyUpdateTestBuilds;
extern NSDate *HarnessLaunched;
extern NSString *HarnessPendingDuringRun;
extern NSMutableArray<NSString *> *HarnessLogLines;
NSString *SGTestRunFolder(void);

static NSString *const kPendingKey = @"spotifyglass.testchannel.pending";

#pragma mark - GitHub, played here

static NSMutableArray<NSDictionary *> *Requests;   // {method, path, status, body}
static NSInteger PutsToFail = 1;
static NSInteger PutsInFlight, Clashes;
static NSDictionary *RunWaiting;
static NSUInteger LaterFrom, NowFrom;               // where the requests of the needs checks begin
static BOOL NeedsOnly;                             // launched as testchannel:needs
static BOOL VideoRelease;                          // the "videos" release made
static NSMutableArray<NSString *> *Assets;         // files uploaded to it

@interface FakeGitHub : NSURLProtocol
@end

@implementation FakeGitHub
+ (BOOL)canInitWithRequest:(NSURLRequest *)request {
    return [request.URL.host isEqualToString:@"api.github.com"] || [request.URL.host isEqualToString:@"uploads.github.com"];
}
+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request {
    return request;
}
- (void)startLoading {
    NSURLRequest *request = self.request;
    NSData *body = request.HTTPBody;
    if (!body && request.HTTPBodyStream) {
        NSMutableData *read = [NSMutableData data];
        NSInputStream *stream = request.HTTPBodyStream;
        [stream open];
        uint8_t buffer[4096];
        NSInteger n;
        while ((n = [stream read:buffer maxLength:sizeof buffer]) > 0) [read appendBytes:buffer length:n];
        [stream close];
        body = read;
    }
    NSDictionary *json = body.length ? [NSJSONSerialization JSONObjectWithData:body options:0 error:nil] : nil;
    NSString *path = [request.URL.path stringByReplacingOccurrencesOfString:@"/repos/Seifonyx/Vesper-tests/contents/" withString:@""];
    NSString *method = request.HTTPMethod;
    NSInteger status = 404;
    NSDictionary *answer = @{};
    NSString *uploaded = nil;
    if ([method isEqualToString:@"PUT"] && [json[@"content"] isKindOfClass:NSString.class])
        uploaded = [[NSString alloc] initWithData:[[NSData alloc] initWithBase64EncodedString:json[@"content"] options:0]
                                         encoding:NSUTF8StringEncoding] ?: @"(binary)";
    // The videos' release: looked for, made the first time, and its files uploaded at uploads.github.com.
    if ([path containsString:@"/releases"]) {
        NSInteger made = 404;
        NSDictionary *reply = @{};
        @synchronized (Requests) {
            if ([method isEqualToString:@"GET"] && [path hasSuffix:@"/releases/tags/videos"]) {
                if (VideoRelease) { made = 200; reply = @{@"id": @7}; }
            } else if ([method isEqualToString:@"POST"] && [path hasSuffix:@"/releases"] && [json[@"tag_name"] isEqual:@"videos"]) {
                VideoRelease = YES;
                made = 201;
                reply = @{@"id": @7};
            } else if ([method isEqualToString:@"POST"] && [request.URL.host isEqualToString:@"uploads.github.com"]
                       && [path hasSuffix:@"/releases/7/assets"]) {
                NSString *name = nil;
                for (NSURLQueryItem *item in [NSURLComponents componentsWithURL:request.URL resolvingAgainstBaseURL:NO].queryItems)
                    if ([item.name isEqualToString:@"name"]) name = item.value;
                if (name) { made = 201; [Assets addObject:name]; }
            }
            [Requests addObject:@{@"method": method, @"path": [NSString stringWithFormat:@"%@?%@", path, request.URL.query ?: @""],
                                  @"status": @(made), @"body": @""}];
        }
        [self answer:made with:reply];
        return;
    }
    // As GitHub does: an upload is a commit that takes a moment, and one sent while another is still being made is
    // refused (409), the branch having moved under it (3 December: 3 of 10 pictures sent at once arrived).
    if ([method isEqualToString:@"PUT"]) {
        BOOL clash;
        @synchronized (Requests) {
            clash = PutsInFlight > 0;
            if (clash) {
                Clashes++;
                [Requests addObject:@{@"method": method, @"path": path, @"status": @409, @"body": uploaded ?: @""}];
            } else {
                PutsInFlight++;
            }
        }
        if (clash) { [self answer:409 with:@{}]; return; }
        NSThread *thread = NSThread.currentThread;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{
            NSInteger made;
            @synchronized (Requests) {
                PutsInFlight--;
                made = PutsToFail-- > 0 ? 500 : 201;
                [Requests addObject:@{@"method": method, @"path": path, @"status": @(made), @"body": uploaded ?: @""}];
            }
            [self performSelector:@selector(finish:) onThread:thread withObject:@(made) waitUntilDone:NO modes:@[NSRunLoopCommonModes]];
        });
        return;
    }
    @synchronized (Requests) {
        if ([method isEqualToString:@"GET"] && [path isEqualToString:@"next-run.json"] && RunWaiting) {
            status = 200;
            // Each run its own sha, as GitHub's: the channel skips a sha it has run already.
            answer = @{@"sha": [RunWaiting[@"id"] stringByAppendingString:@"-sha"], @"content": [[NSJSONSerialization dataWithJSONObject:RunWaiting options:0 error:nil]
                                                          base64EncodedStringWithOptions:0]};
        } else if ([method isEqualToString:@"DELETE"]) {
            status = 200;
            RunWaiting = nil;
        }
        [Requests addObject:@{@"method": method, @"path": path, @"status": @(status), @"body": uploaded ?: @""}];
    }
    [self answer:status with:answer];
}
- (void)finish:(NSNumber *)status {
    [self answer:status.integerValue with:@{}];
}
- (void)answer:(NSInteger)status with:(NSDictionary *)answer {
    NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:self.request.URL statusCode:status HTTPVersion:@"HTTP/1.1"
                                                            headerFields:@{@"Content-Type": @"application/json"}];
    [self.client URLProtocol:self didReceiveResponse:response cacheStoragePolicy:NSURLCacheStorageNotAllowed];
    [self.client URLProtocol:self didLoadData:[NSJSONSerialization dataWithJSONObject:answer options:0 error:nil]];
    [self.client URLProtocolDidFinishLoading:self];
}
- (void)stopLoading {
}
@end

static NSURLSessionConfiguration *(*originalEphemeral)(id, SEL);
static NSURLSessionConfiguration *ephemeralThroughFake(id self, SEL _cmd) {
    NSURLSessionConfiguration *configuration = originalEphemeral(self, _cmd);
    configuration.protocolClasses = [@[FakeGitHub.class] arrayByAddingObjectsFromArray:configuration.protocolClasses ?: @[]];
    return configuration;
}

static NSString *resultsFolder(void) {
    return [SGTestRunFolder() stringByAppendingPathComponent:@"test-results"];
}

// Before the channel's own constructor: GitHub played here, and the earlier launch's run left as the app's quitting left it.
__attribute__((constructor(101))) static void setUp(void) {
    Requests = [NSMutableArray array];
    Assets = [NSMutableArray array];
    const char *scenario = getenv("HARNESS_SCENARIO");
    NeedsOnly = scenario && !strcmp(scenario, "needs");
    Method ephemeral = class_getClassMethod(NSURLSessionConfiguration.class, @selector(ephemeralSessionConfiguration));
    originalEphemeral = (void *)method_setImplementation(ephemeral, (IMP)ephemeralThroughFake);

    HarnessLaunched = NSDate.date;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:SGKeyUpdateTestBuilds];
    [defaults setBool:YES forKey:@"spotifyglass.testchannel.leftoversLooked"];
    [defaults removeObjectForKey:@"spotifyglass.testchannel.lastRun"];
    [NSFileManager.defaultManager removeItemAtPath:resultsFolder() error:nil];
    [NSFileManager.defaultManager createDirectoryAtPath:resultsFolder() withIntermediateDirectories:YES attributes:nil error:nil];
    if (NeedsOnly) {
        PutsToFail = 0;
        [defaults removeObjectForKey:kPendingKey];
        return;
    }
    [@"== run crashy, 3 step(s)\n      0 ms step 1: tap\n   1200 ms step 2: record (tap 1)\n"
        writeToFile:[resultsFolder() stringByAppendingPathComponent:@"crashy.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    [defaults setObject:@{@"file": @"crashy.txt", @"name": @"crashy", @"started": [HarnessLaunched dateByAddingTimeInterval:-120]}
                 forKey:kPendingKey];
}

#pragma mark - the checks

@interface HarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

static NSUInteger checks, failures;

static void check(BOOL right, NSString *what) {
    checks++;
    if (!right) failures++;
    NSLog(@"[harness] check %lu %@ -- %@", (unsigned long)checks, what, right ? @"ok" : @"WRONG");
}

static NSArray<NSDictionary *> *requestsNow(void) {
    @synchronized (Requests) { return [Requests copy]; }
}

static void finish(void) {
    NSLog(@"[harness] testchannel checks: %lu of %lu right -- %@", (unsigned long)(checks - failures), (unsigned long)checks,
          failures ? @"FAIL" : @"PASS");
}

static NSUInteger count(NSString *text, NSString *part) {
    return [text componentsSeparatedByString:part].count - 1;
}

@implementation HarnessDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [UIViewController new];
    [self.window makeKeyAndVisible];
    if (NeedsOnly) [self later];
    else [self performSelector:@selector(first) withObject:nil afterDelay:9];
    return YES;
}

// About 5 s in, the first look: the results not sent go first, and that upload fails.
- (void)first {
    NSArray<NSDictionary *> *requests = requestsNow();
    NSDictionary *pending = [NSUserDefaults.standardUserDefaults objectForKey:kPendingKey];
    NSDictionary *put = requests.firstObject;
    BOOL lookedForRun = NO;
    for (NSDictionary *r in requests) if ([r[@"method"] isEqualToString:@"GET"]) lookedForRun = YES;
    check(requests.count == 1 && [put[@"method"] isEqualToString:@"PUT"] && [put[@"path"] hasPrefix:@"results/crashy-"] &&
          [put[@"status"] integerValue] == 500 && [pending[@"file"] isEqualToString:@"crashy.txt"] && !lookedForRun,
          [NSString stringWithFormat:@"results not sent go first; the upload failing, they stay: requests %@, remembered %@, looked for a run %d",
           [requests valueForKey:@"path"], pending[@"file"] ?: @"none", lookedForRun]);
    // A new run waits on GitHub meanwhile: it is not to be taken until the results before it are sent.
    @synchronized (Requests) {
        RunWaiting = @{@"id": @"run-2", @"steps": @[@{@"do": @"wait", @"s": @0.1}]};
    }
    [self performSelector:@selector(second) withObject:nil afterDelay:36];
}

// The retry (20 s after the first try) sent them; then the run was looked for, taken, run and sent.
- (void)second {
    NSArray<NSDictionary *> *requests = requestsNow();
    NSDictionary *sent = nil;
    NSUInteger sentAt = NSNotFound, firstGet = NSNotFound;
    for (NSUInteger i = 0; i < requests.count; i++) {
        NSDictionary *r = requests[i];
        if (!sent && [r[@"path"] hasPrefix:@"results/crashy-"] && [r[@"status"] integerValue] == 201) { sent = r; sentAt = i; }
        if (firstGet == NSNotFound && [r[@"method"] isEqualToString:@"GET"]) firstGet = i;
    }
    NSString *body = sent[@"body"] ?: @"";
    NSLog(@"[harness] sent again:\n%@", body);
    BOOL steps = [body containsString:@"step 2: record (tap 1)"];
    BOOL note = count(body, @"== the app quit during the run") == 1;
    BOOL during = [body containsString:@"test runner: a line during the run"] && [body containsString:@"  its second line"];
    BOOL outside = [body containsString:@"before the run"] || [body containsString:@"after the relaunch"];
    check(sent && steps && note && during && !outside,
          [NSString stringWithFormat:@"sent again: steps %d, the quit noted once %d, the log in the run %d, lines outside it %d", steps, note,
           during, outside]);

    NSDictionary *runPut = nil;
    BOOL deleted = NO;
    for (NSDictionary *r in requests) {
        if ([r[@"method"] isEqualToString:@"DELETE"] && [r[@"path"] isEqualToString:@"next-run.json"]) deleted = YES;
        if ([r[@"path"] hasPrefix:@"results/run-2-"] && [r[@"status"] integerValue] == 201) runPut = r;
    }
    id pending = [NSUserDefaults.standardUserDefaults objectForKey:kPendingKey];
    check(sentAt != NSNotFound && firstGet != NSNotFound && firstGet > sentAt && deleted && [HarnessPendingDuringRun isEqualToString:@"run-2.txt"] &&
          [runPut[@"body"] containsString:@"== done"] && !pending,
          [NSString stringWithFormat:@"then a run: looked for at request %lu, after the results sent at %lu; taken %d; remembered while it ran as %@; "
           @"sent %d; remembered after %@", (unsigned long)firstGet, (unsigned long)sentAt, deleted, HarnessPendingDuringRun,
           runPut != nil, pending ? @"yes" : @"no"]);

    // A build that remembered nothing left the newest results: sent once.
    [@"== run older, 2 step(s)\n      0 ms step 1: tap\n"
        writeToFile:[resultsFolder() stringByAppendingPathComponent:@"older.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    [NSUserDefaults.standardUserDefaults setBool:NO forKey:@"spotifyglass.testchannel.leftoversLooked"];
    [self performSelector:@selector(third) withObject:nil afterDelay:12];
}

- (void)third {
    NSUInteger olderSent = 0;
    NSString *body = @"";
    for (NSDictionary *r in requestsNow()) {
        if ([r[@"path"] hasPrefix:@"results/older-"] && [r[@"status"] integerValue] == 201) { olderSent++; body = r[@"body"]; }
    }
    BOOL noted = [body containsString:@"== sent by a later build"];
    check(olderSent == 1 && noted && ![NSUserDefaults.standardUserDefaults objectForKey:kPendingKey],
          [NSString stringWithFormat:@"an earlier build's results: sent %lu time(s), noted %d", (unsigned long)olderSent, noted]);

    // A run with four pictures: every one arrives, then its results, with no upload refused as a clash.
    @synchronized (Requests) {
        RunWaiting = @{@"id": @"pics", @"shots": @4, @"steps": @[@{@"do": @"shot"}]};
    }
    [self performSelector:@selector(fourth) withObject:nil afterDelay:12];
}

- (void)fourth {
    NSMutableArray<NSString *> *pictures = [NSMutableArray array];
    NSUInteger resultsAt = NSNotFound, lastPictureAt = NSNotFound, i = 0;
    for (NSDictionary *r in requestsNow()) {
        BOOL made = [r[@"status"] integerValue] == 201;
        if (made && [r[@"path"] hasPrefix:@"results/pics-"] && [r[@"path"] hasSuffix:@".jpg"]) {
            [pictures addObject:[r[@"path"] substringFromIndex:[r[@"path"] rangeOfString:@"-shot-"].location + 1]];
            lastPictureAt = i;
        }
        if (made && [r[@"path"] hasPrefix:@"results/pics-"] && [r[@"path"] hasSuffix:@".txt"]) resultsAt = i;
        i++;
    }
    NSUInteger leftHere = 0;
    for (NSString *file in [NSFileManager.defaultManager contentsOfDirectoryAtPath:resultsFolder() error:nil])
        if ([file hasPrefix:@"pics-shot-"]) leftHere++;
    BOOL all = [pictures isEqualToArray:@[@"shot-1.jpg", @"shot-2.jpg", @"shot-3.jpg", @"shot-4.jpg"]];
    check(all && resultsAt != NSNotFound && resultsAt > lastPictureAt && Clashes == 0 && leftHere == 0,
          [NSString stringWithFormat:@"a run's pictures sent one at a time: arrived %@, results after them %d, refused as clashes %ld, "
           @"left on the phone %lu", [pictures componentsJoinedByString:@" "], resultsAt != NSNotFound && resultsAt > lastPictureAt,
           (long)Clashes, (unsigned long)leftHere]);

    // A run on video: the video goes to the "videos" release (made now), then the results, which say where it went.
    @synchronized (Requests) {
        RunWaiting = @{@"id": @"vids", @"video": @YES, @"steps": @[@{@"do": @"wait", @"s": @0.1}]};
    }
    [self performSelector:@selector(fifth) withObject:nil afterDelay:9];
}

- (void)fifth {
    NSString *asset = nil, *body = nil;
    NSUInteger assetAt = NSNotFound, resultsAt = NSNotFound, i = 0;
    for (NSDictionary *r in requestsNow()) {
        BOOL made = [r[@"status"] integerValue] == 201;
        if (made && [r[@"path"] containsString:@"/releases/7/assets?name=vids-"]) assetAt = i;
        if (made && [r[@"path"] hasPrefix:@"results/vids-"] && [r[@"path"] hasSuffix:@".txt"]) { resultsAt = i; body = r[@"body"]; }
        i++;
    }
    @synchronized (Requests) { asset = Assets.lastObject; }
    BOOL named = [asset hasPrefix:@"vids-"] && [asset hasSuffix:@"-video.mp4"];
    BOOL left = [NSFileManager.defaultManager fileExistsAtPath:[resultsFolder() stringByAppendingPathComponent:@"vids-video.mp4"]];
    BOOL said = asset && [body containsString:[NSString stringWithFormat:@"== sent: %@ (release videos)", asset]];
    check(VideoRelease && named && assetAt != NSNotFound && resultsAt != NSNotFound && resultsAt > assetAt && said && !left,
          [NSString stringWithFormat:@"a run's video: the release made %d, sent as %@, before the results %d, the results say so %d, "
           @"left on the phone %d", VideoRelease, asset ?: @"nothing", resultsAt != NSNotFound && assetAt != NSNotFound && resultsAt > assetAt,
           said, left]);
    finish();
}

// A run for the next build: left there while this build looks at it again and again.
- (void)later {
    @synchronized (Requests) {
        LaterFrom = Requests.count;
        RunWaiting = @{@"id": @"later", @"needs": @"0.62.0.5", @"steps": @[@{@"do": @"wait", @"s": @0.1}]};
    }
    [self performSelector:@selector(sixth) withObject:nil afterDelay:14];
}

static NSUInteger logLinesWith(NSString *part) {
    NSUInteger n = 0;
    @synchronized (NSDate.class) { for (NSString *line in HarnessLogLines) if ([line containsString:part]) n++; }
    return n;
}

- (void)sixth {
    NSArray<NSDictionary *> *requests = requestsNow();
    NSUInteger looks = 0, deletes = 0, sent = 0;
    for (NSUInteger i = LaterFrom; i < requests.count; i++) {
        NSDictionary *r = requests[i];
        if ([r[@"method"] isEqualToString:@"GET"] && [r[@"path"] isEqualToString:@"next-run.json"]) looks++;
        if ([r[@"method"] isEqualToString:@"DELETE"]) deletes++;
        if ([r[@"path"] hasPrefix:@"results/later-"]) sent++;
    }
    NSUInteger noted = logLinesWith(@"run later waits for build 0.62.0.5 (this is 0.62.0.4)");
    BOOL waiting;
    @synchronized (Requests) { waiting = RunWaiting != nil; }
    check(looks >= 2 && deletes == 0 && sent == 0 && waiting && noted == 1 && logLinesWith(@"run later taken") == 0,
          [NSString stringWithFormat:@"a run for build 0.62.0.5 on 0.62.0.4: looked at %lu time(s), deleted %lu, results %lu, still there %d, "
           @"noted %lu time(s)", (unsigned long)looks, (unsigned long)deletes, (unsigned long)sent, waiting, (unsigned long)noted]);

    // The phone updated (here: the run asks for this build): taken and run.
    @synchronized (Requests) {
        NowFrom = Requests.count;
        RunWaiting = @{@"id": @"now", @"needs": @"0.62.0.4", @"steps": @[@{@"do": @"wait", @"s": @0.1}]};
    }
    [self performSelector:@selector(seventh) withObject:nil afterDelay:10];
}

- (void)seventh {
    BOOL deleted = NO, sent = NO;
    NSArray<NSDictionary *> *requests = requestsNow();
    for (NSUInteger i = NowFrom; i < requests.count; i++) {
        NSDictionary *r = requests[i];
        if ([r[@"method"] isEqualToString:@"DELETE"] && [r[@"path"] isEqualToString:@"next-run.json"]) deleted = YES;
        if ([r[@"path"] hasPrefix:@"results/now-"] && [r[@"status"] integerValue] == 201 && [r[@"body"] containsString:@"== done"]) sent = YES;
    }
    BOOL waits = logLinesWith(@"run now waits") > 0;
    check(deleted && sent && !waits, [NSString stringWithFormat:@"a run for build 0.62.0.4 on 0.62.0.4: taken %d, run and sent %d, held %d",
                                      deleted, sent, waits]);
    finish();
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HarnessDelegate.class));
    }
}
