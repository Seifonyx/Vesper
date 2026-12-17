// Opening Spotify again by itself, the way LiveContainer switches apps: its LCSharedUtils (loaded into every app it
// runs) is handed a livecontainer-launch link naming this app and its container, asks the system to open
// LiveContainer, and ends this process; LiveContainer then starts the app it was told to, signing any tweak that
// changed on the way (LiveContainer's TweakLoader/UIKit+GuestHooks.m and LCSharedUtils.m, launchToGuestAppWithURL:).
// iOS gives an app no way to restart itself, so outside LiveContainer there is none: SGCanRelaunch answers NO.
//
// That start goes straight into the app and skips the signing LiveContainer does when an app is opened from its list
// (LCAppModel.swift runApp, LCUtils.signTweaks), so a library just replaced was loaded unsigned and refused: "Failed to
// load tweaks ... code signature invalid". The new files are signed here first, with LiveContainer's own signer and
// certificate, as its list would (LCUtils.m signFilesWithZSignWithURLs:); without them the app goes back to the list.
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <errno.h>
#import <stdio.h>
#import <mach-o/dyld.h>
#import "Relaunch.h"
#import "Diagnostics/SGBlackBox.h"
#import "Core/SGCore.h"

static Class sharedUtils(void) {
    Class utils = NSClassFromString(@"LCSharedUtils");
    return [utils respondsToSelector:@selector(launchToGuestAppWithURL:)] ? utils : nil;
}

NSURL *SGRelaunchURL(void) {
    NSString *bundle = NSBundle.mainBundle.bundlePath.lastPathComponent;
    const char *home = getenv("HOME");
    NSString *container = home ? @(home).lastPathComponent : nil;
    if (!bundle.length) return nil;
    NSURLComponents *link = [NSURLComponents componentsWithString:@"livecontainer://livecontainer-launch"];
    NSMutableArray<NSURLQueryItem *> *items = [NSMutableArray arrayWithObject:[NSURLQueryItem queryItemWithName:@"bundle-name" value:bundle]];
    if (container.length) [items addObject:[NSURLQueryItem queryItemWithName:@"container-folder-name" value:container]];
    link.queryItems = items;
    return link.URL;
}

BOOL SGCanRelaunch(void) {
    return sharedUtils() != nil && SGRelaunchURL() != nil;
}

// LiveContainer ends this process on the way: the session is marked as left on purpose first, so the next launch does
// not offer it as a crash, and taken back when the hand-over did not happen.
static BOOL handOver(NSURL *url) {
    Class utils = sharedUtils();
    if (!utils || !url) return NO;
    BOOL (*launch)(id, SEL, NSURL *) = (BOOL (*)(id, SEL, NSURL *))[utils methodForSelector:@selector(launchToGuestAppWithURL:)];
    SGBlackBoxLeaving(@"handed to LiveContainer to open again");
    BOOL handed = launch(utils, @selector(launchToGuestAppWithURL:), url);
    if (!handed) SGBlackBoxLeaving(nil);
    return handed;
}

BOOL SGRelaunch(void) {
    return handOver(SGRelaunchURL());
}

BOOL SGRelaunchToList(void) {
    return handOver([NSURL URLWithString:@"livecontainer://livecontainer-launch?bundle-name=ui"]);
}

// LiveContainer's own bundle: +[NSUserDefaults lcMainBundle] (LCBootstrap.m), which it keeps for the app it runs, whose
// main bundle it has made the app's own (so @executable_path is the app's too, and ZSign is not found by it).
static NSBundle *hostBundle(void) {
    SEL selector = NSSelectorFromString(@"lcMainBundle");
    if (![NSUserDefaults respondsToSelector:selector]) return nil;
    id bundle = ((id (*)(id, SEL))[NSUserDefaults methodForSelector:selector])(NSUserDefaults.class, selector);
    return [bundle isKindOfClass:NSBundle.class] ? bundle : nil;
}

// LiveContainer's own bundle identifier: the process runs LiveContainer's executable, whatever the main bundle says.
static NSString *hostBundleID(void) {
    NSString *identifier = hostBundle().bundleIdentifier;
    if (identifier.length) return identifier;
    const char *first = _dyld_get_image_name(0);
    char path[4096];
    uint32_t size = sizeof(path);
    NSString *program = first ? @(first) : (_NSGetExecutablePath(path, &size) == 0 ? @(path) : nil);
    if (!program) return nil;
    NSString *app = program.stringByDeletingLastPathComponent;
    return [NSBundle bundleWithPath:app].bundleIdentifier ?: [NSDictionary dictionaryWithContentsOfFile:
        [app stringByAppendingPathComponent:@"Info.plist"]][@"CFBundleIdentifier"];
}

// Where LiveContainer's signer (its Frameworks/ZSign.dylib) can be, first to last. Not @executable_path: in the app
// LiveContainer runs, that is the app's own folder (the device log of 17 Dec 2026, updating to 0.62.0.21: ".../
// com.spotify.client.app/Frameworks/ZSign.dylib (no such file)", a Force Sign asked for). LiveContainer's own folder is
// that of the first program in the process (image 0, LiveContainer's executable: ".../App.app/LiveContainer" in the
// same log), and +[NSUserDefaults lcMainBundle] where a LiveContainer has it.
NSArray<NSString *> *SGLiveContainerSignerPlaces(void) {
    NSMutableArray<NSString *> *places = [NSMutableArray array];
    void (^add)(NSString *) = ^(NSString *folder) {
        if (!folder.length) return;
        NSString *place = [folder stringByAppendingPathComponent:@"Frameworks/ZSign.dylib"];
        if (![places containsObject:place]) [places addObject:place];
    };
    add(hostBundle().bundlePath);
    const char *first = _dyld_get_image_name(0);
    if (first) add(@(first).stringByDeletingLastPathComponent);
    char path[4096];
    uint32_t size = sizeof(path);
    if (_NSGetExecutablePath(path, &size) == 0) add(@(path).stringByDeletingLastPathComponent);
    return places;
}

// Loads LiveContainer's signer from the first place it is found; nil when loaded, else why not, naming each place.
static NSString *loadSigner(void) {
    if (NSClassFromString(@"ZSigner")) return nil;
    NSMutableArray<NSString *> *tried = [NSMutableArray array];
    for (NSString *place in SGLiveContainerSignerPlaces()) {
        if (![NSFileManager.defaultManager fileExistsAtPath:place]) {
            [tried addObject:[place stringByAppendingString:@" (not there)"]];
            continue;
        }
        if (dlopen(place.fileSystemRepresentation, RTLD_GLOBAL)) {
            SGLog(@"update: LiveContainer's signer loaded from %@", place);
            return nil;
        }
        const char *error = dlerror();
        [tried addObject:[NSString stringWithFormat:@"%@ (%s)", place, error ?: "did not load"]];
    }
    return tried.count ? [tried componentsJoinedByString:@"; "] : @"no LiveContainer folder found";
}

static id classCall(Class cls, NSString *name) {
    SEL selector = NSSelectorFromString(name);
    if (![cls respondsToSelector:selector]) return nil;
    id (*call)(id, SEL) = (id (*)(id, SEL))[cls methodForSelector:selector];
    return call(cls, selector);
}

void SGSignForLiveContainer(NSArray<NSString *> *paths, void (^done)(BOOL ok, NSString *why)) {
    void (^answer)(BOOL, NSString *) = ^(BOOL ok, NSString *why) {
        dispatch_async(dispatch_get_main_queue(), ^{ done(ok, why); });
    };
    Class utils = sharedUtils();
    if (!utils) { answer(NO, @"not in LiveContainer"); return; }
    NSString *loadError = loadSigner();
    Class signer = NSClassFromString(@"ZSigner");
    SEL sign = NSSelectorFromString(@"signMachOPathArr:bundleId:cert:pass:completionHandler:");
    if (![signer respondsToSelector:sign]) {
        answer(NO, [NSString stringWithFormat:@"LiveContainer's signer is not there (%@)", loadError ?: @"loaded, no ZSigner"]);
        return;
    }
    NSString *password = classCall(utils, @"certificatePassword");
    NSString *group = classCall(utils, @"appGroupID");
    NSData *certificate = group.length ? [[[NSUserDefaults alloc] initWithSuiteName:group] objectForKey:@"LCCertificateData"] : nil;
    if (![certificate isKindOfClass:NSData.class]) certificate = [NSUserDefaults.standardUserDefaults objectForKey:@"LCCertificateData"];
    if (![certificate isKindOfClass:NSData.class] || ![password isKindOfClass:NSString.class])
        { answer(NO, @"no LiveContainer certificate (JIT setups sign nothing)"); return; }
    NSString *bundleID = hostBundleID();
    if (!bundleID.length) { answer(NO, @"LiveContainer's bundle identifier not found"); return; }
    // Copies are signed and then put in place of the files, each as a new file: the signer writes into what it is
    // handed, and a library already loaded (TaurusX, re-signed from About) must not change under the process.
    NSFileManager *manager = NSFileManager.defaultManager;
    NSMutableArray<NSString *> *originals = [NSMutableArray array], *copies = [NSMutableArray array];
    for (NSString *path in paths) {
        if (!path.length || ![manager fileExistsAtPath:path]) continue;
        NSString *copy = [path stringByAppendingString:@".signing"];
        [manager removeItemAtPath:copy error:nil];
        if (![manager copyItemAtPath:path toPath:copy error:nil]) continue;
        [originals addObject:path];
        [copies addObject:copy];
    }
    if (!copies.count) { answer(NO, @"nothing to sign"); return; }
    id (*call)(id, SEL, NSArray *, NSString *, NSData *, NSString *, void (^)(BOOL, NSError *)) =
        (id (*)(id, SEL, NSArray *, NSString *, NSData *, NSString *, void (^)(BOOL, NSError *)))[signer methodForSelector:sign];
    call(signer, sign, copies, bundleID, certificate, password, ^(BOOL success, NSError *error) {
        NSString *why = success ? nil : (error.localizedDescription ?: @"the signer failed");
        for (NSUInteger i = 0; i < copies.count; i++) {
            if (success && rename(copies[i].fileSystemRepresentation, originals[i].fileSystemRepresentation) != 0) {
                success = NO;
                why = [NSString stringWithFormat:@"%@ could not be put in place (errno %d)", originals[i].lastPathComponent, errno];
            }
            [NSFileManager.defaultManager removeItemAtPath:copies[i] error:nil];
        }
        answer(success, why);
    });
}

NSArray<NSString *> *SGTweakLibraries(BOOL unloadedOnly) {
    Dl_info info;
    if (!dladdr((const void *)&SGTweakLibraries, &info) || !info.dli_fname) return @[];
    NSString *own = @(info.dli_fname);
    if (![own.lastPathComponent isEqualToString:@"TaurusX.dylib"]) return @[];
    NSString *folder = own.stringByDeletingLastPathComponent;
    NSMutableSet<NSString *> *loaded = [NSMutableSet set];
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *name = _dyld_get_image_name(i);
        if (name) [loaded addObject:@(name).stringByResolvingSymlinksInPath];
    }
    NSMutableArray<NSString *> *found = [NSMutableArray array];
    for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:folder error:nil]) {
        if (![name.pathExtension isEqualToString:@"dylib"]) continue;
        NSString *path = [folder stringByAppendingPathComponent:name];
        if (unloadedOnly && ([loaded containsObject:path.stringByResolvingSymlinksInPath] || [name isEqualToString:@"TaurusX.dylib"])) continue;
        [found addObject:path];
    }
    return [found sortedArrayUsingSelector:@selector(compare:)];
}
