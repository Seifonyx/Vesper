#import "SGPrefs.h"
#import "SGLog.h"

NSArray<NSString *> *SGLookFixedKeys(void) {
    return @[
        // the colour: Vesper's starlight in both looks
        @"spotifyglass.redesign.accent", @"spotifyglass.redesign.accent.auto", @"spotifyglass.accent", @"spotifyglass.amoled",
        // the playing sign, always Vesper's mark; the checkmark and badges, Vesper's own
        @"spotifyglass.redesign.playingsign", @"spotifyglass.playingsign", @"spotifyglass.redesign.plaincheck",
        @"spotifyglass.redesign.prettierIcons",
        // Home's colour
        @"spotifyglass.redesign.home.gradient.mode", @"spotifyglass.redesign.home.gradient.color",
        @"spotifyglass.redesign.home.topPicksColor",
        // the player's background
        @"spotifyglass.redesign.player.background", @"spotifyglass.redesign.player.animatedFallback",
        @"spotifyglass.redesign.player.blackBackground", @"spotifyglass.redesign.player.shader",
        @"spotifyglass.redesign.fluid.speed", @"spotifyglass.redesign.fluid.warp", @"spotifyglass.redesign.fluid.blur",
        @"spotifyglass.redesign.fluid.saturation", @"spotifyglass.redesign.fluid.brightness",
        @"spotifyglass.redesign.player.backdropOpacity", @"spotifyglass.redesign.player.fillOpacity",
        @"spotifyglass.redesign.player.fluidOpacity", @"spotifyglass.redesign.player.canvasBlurOpacity",
        @"spotifyglass.redesign.player.lyricsBlurOpacity", @"spotifyglass.redesign.player.visualiserBlurOpacity",
        // the player's layout and progress
        @"spotifyglass.redesign.player.trace", @"spotifyglass.redesign.player.lyricLine", @"spotifyglass.redesign.player.musicTop",
        @"spotifyglass.redesign.player.musicIcons", @"spotifyglass.redesign.player.volume.matchSlider",
        @"spotifyglass.redesign.lyricsKeepTitle", @"spotifyglass.visualizer.lyrics",
        @"spotifyglass.redesign.nowPlayingBar.roundedArtwork", @"spotifyglass.redesign.nowPlayingBar.progressThickness",
        // the lyrics style
        @"spotifyglass.redesign.lyricsLook", @"spotifyglass.redesign.lyricsFont", @"spotifyglass.redesign.lyricsAnimation",
        @"spotifyglass.redesign.lyricsShader", @"spotifyglass.redesign.lyricsShaderOptions",
        @"spotifyglass.redesign.lyricsWholeWords", @"spotifyglass.redesign.lyricsScrollSpeed",
    ];
}

static NSSet<NSString *> *fixedKeys(void) {
    static NSSet<NSString *> *keys;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        keys = [NSSet setWithArray:SGLookFixedKeys()];
        // What an earlier build stored for them, cleared once: the readers that go to the store themselves then
        // find nothing and take the default too.
        NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
        NSMutableArray<NSString *> *cleared = [NSMutableArray array];
        for (NSString *key in keys) {
            if (![store objectForKey:key]) continue;
            [store removeObjectForKey:key];
            [cleared addObject:key];
        }
        if (cleared.count) SGLog(@"look: %lu choices of an earlier build cleared, Vesper's look is fixed now (%@)", (unsigned long)cleared.count,
                                 [[cleared sortedArrayUsingSelector:@selector(compare:)] componentsJoinedByString:@", "]);
    });
    return keys;
}

BOOL SGLookFixed(NSString *key) {
    return key && [fixedKeys() containsObject:key];
}

// At load, before the hooks read their switches.
__attribute__((constructor)) static void fixLookEarly(void) {
    fixedKeys();
}

BOOL SGFlag(NSString *key, BOOL fallback) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    if (SGLookFixed(key)) return fallback && ![store boolForKey:SGKeyStock];
    id value = [store objectForKey:key];
    if (value) return [value boolValue];
    return fallback && ![store boolForKey:SGKeyStock];
}

BOOL SGEnabled(NSString *key) {
    return SGFlag(key, YES);
}

BOOL SGHidden(NSString *key) {
    return SGFlag(key, NO);
}

static void (^sg_prefWatcher)(NSString *key, id before);

void SGWatchPrefChanges(void (^watcher)(NSString *key, id before)) {
    sg_prefWatcher = [watcher copy];
}

static void tellWatcher(NSString *key, id before) {
    void (^watcher)(NSString *, id) = sg_prefWatcher;
    if (watcher && key) watcher(key, before);
}

void SGSetEnabled(NSString *key, BOOL on) {
    if (SGLookFixed(key)) return;
    id before = [NSUserDefaults.standardUserDefaults objectForKey:key];
    [NSUserDefaults.standardUserDefaults setBool:on forKey:key];
    tellWatcher(key, before);
}

NSInteger SGInt(NSString *key, NSInteger fallback) {
    if (SGLookFixed(key)) return fallback;
    id value = [NSUserDefaults.standardUserDefaults objectForKey:key];
    return value ? [value integerValue] : fallback;
}

void SGSetInt(NSString *key, NSInteger value) {
    if (SGLookFixed(key)) return;
    id before = [NSUserDefaults.standardUserDefaults objectForKey:key];
    [NSUserDefaults.standardUserDefaults setInteger:value forKey:key];
    tellWatcher(key, before);
}

NSString *const SGFlagOverridePrefix = @"spotifyglass.flag.";

id SGFlagOverride(NSString *key) {
    return [NSUserDefaults.standardUserDefaults objectForKey:[SGFlagOverridePrefix stringByAppendingString:key]];
}

void SGSetFlagOverride(NSString *key, id value) {
    key = [SGFlagOverridePrefix stringByAppendingString:key];
    id before = [NSUserDefaults.standardUserDefaults objectForKey:key];
    if (value) [NSUserDefaults.standardUserDefaults setObject:value forKey:key];
    else [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
    tellWatcher(key, before);
}

void SGMigrateKey(NSString *from, NSString *to) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    id value = [store objectForKey:from];
    if (!value || [store objectForKey:to]) return;
    [store setObject:value forKey:to];
    [store removeObjectForKey:from];
}

void SGRestartSpotify(void) {
    [NSUserDefaults.standardUserDefaults synchronize];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ exit(0); });
}
