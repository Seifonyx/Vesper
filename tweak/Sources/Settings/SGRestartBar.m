#import "SGRestartBar.h"
#import "SGPageStyle.h"
#import "Core/SGCore.h"

static const CGFloat kBarHeight = 54, kBarGap = 12, kSide = 16;

static NSMutableDictionary<NSString *, id> *sg_before;   // key -> what it held before its first change (NSNull: unset)
static NSMutableDictionary<NSString *, id> *sg_first;    // key -> what its first change stored, for keys unset before
static NSMutableSet<NSString *> *sg_live;
static NSHashTable<UIViewController *> *sg_pages;
static void (^sg_restart)(void);
static UIView *sg_bar;
static UILabel *sg_label;
static NSUInteger sg_shown;
static char kGlassKey;

void SGLiveSetting(NSString *key) {
    if (!key.length) return;
    if (!sg_live) sg_live = [NSMutableSet set];
    [sg_live addObject:key];
}

void SGSetRestartAction(void (^action)(void)) {
    sg_restart = [action copy];
}

static BOOL same(id a, id b) {
    if (a == NSNull.null) a = nil;
    if (b == NSNull.null) b = nil;
    if (!a || !b) return a == b;
    return [a isEqual:b];
}

NSArray<NSString *> *SGPendingRestartKeys(void) {
    NSMutableArray<NSString *> *keys = [NSMutableArray array];
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    [sg_before enumerateKeysAndObjectsUsingBlock:^(NSString *key, id before, BOOL *stop) {
        id now = [store objectForKey:key];
        id first = sg_first[key];
        // A switch never stored before held its default, which this file does not know; but a switch has two sides,
        // so it is back where it was whenever it no longer holds what its first change put there (the harness: on,
        // then off again, was still counted).
        if (before == NSNull.null && first && CFGetTypeID((__bridge CFTypeRef)first) == CFBooleanGetTypeID()) {
            if ([now isEqual:first]) [keys addObject:key];
            return;
        }
        if (!same(now, before)) [keys addObject:key];
    }];
    return [keys sortedArrayUsingSelector:@selector(compare:)];
}

#pragma mark - the bar

@interface SGRestartBarPane : UIView
@end

@implementation SGRestartBarPane {
    UIButton *_button;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.accessibilityIdentifier = @"vesper.restartBar";
    UIVisualEffectView *glass = SGGlassFor(self, &kGlassKey);
    SGShapeGlass(glass, kBarHeight / 2, YES);
    sg_label = [UILabel new];
    sg_label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    sg_label.textColor = UIColor.whiteColor;
    sg_label.adjustsFontSizeToFitWidth = YES;
    sg_label.minimumScaleFactor = 0.8;
    [self addSubview:sg_label];
    _button = [UIButton buttonWithType:UIButtonTypeCustom];
    [_button setTitle:@"Restart" forState:UIControlStateNormal];
    [_button setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    _button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    _button.backgroundColor = UIColor.whiteColor;
    _button.accessibilityLabel = @"Restart Spotify";
    [_button addTarget:self action:@selector(restart) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_button];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    CGFloat buttonWidth = ceil([_button.titleLabel sizeThatFits:CGSizeMake(200, 40)].width) + 32, buttonHeight = 38;
    _button.frame = CGRectMake(size.width - 8 - buttonWidth, (size.height - buttonHeight) / 2, buttonWidth, buttonHeight);
    _button.layer.cornerRadius = buttonHeight / 2;
    sg_label.frame = CGRectMake(20, 0, CGRectGetMinX(_button.frame) - 20 - 10, size.height);
}

- (void)restart {
    NSArray<NSString *> *keys = SGPendingRestartKeys();
    SGLog(@"settings: restart bar's Restart, for %lu changes (%@)", (unsigned long)keys.count, [keys componentsJoinedByString:@", "]);
    [NSUserDefaults.standardUserDefaults synchronize];
    if (sg_restart) sg_restart();
    else SGRestartSpotify();
}

@end

static UIViewController *pageInFront(void) {
    UIViewController *front = nil;
    for (UIViewController *page in sg_pages) {
        if (!page.viewIfLoaded.window) continue;
        front = page;
    }
    return front;
}

static UIView *hostFor(UIViewController *page) {
    return page.navigationController.view ?: page.view.window;
}

static void place(UIViewController *page) {
    UIView *host = hostFor(page);
    if (!host || !sg_bar) return;
    if (sg_bar.superview != host) [host addSubview:sg_bar];
    [host bringSubviewToFront:sg_bar];
    CGFloat bars = MAX(SGBarsHeight(host), host.safeAreaInsets.bottom);
    CGFloat width = MIN(host.bounds.size.width - 2 * kSide, 520);
    sg_bar.frame = CGRectMake((host.bounds.size.width - width) / 2, host.bounds.size.height - bars - kBarGap - kBarHeight, width, kBarHeight);
}

static void relayPages(void) {
    for (UIViewController *page in sg_pages) [page.viewIfLoaded setNeedsLayout];
}

static void refresh(BOOL animated) {
    NSUInteger count = SGPendingRestartKeys().count;
    UIViewController *front = pageInFront();
    BOOL show = count > 0 && front;
    if (show && !sg_bar) {
        sg_bar = [[SGRestartBarPane alloc] initWithFrame:CGRectMake(0, 0, 320, kBarHeight)];
        sg_bar.alpha = 0;
    }
    if (count) sg_label.text = count == 1 ? @"1 change waits for a restart" : [NSString stringWithFormat:@"%lu changes wait for a restart", (unsigned long)count];
    if (count != sg_shown) {
        SGLog(@"settings: restart bar %@ (%@)", count ? [NSString stringWithFormat:@"shows %lu", (unsigned long)count] : @"goes",
              [SGPendingRestartKeys() componentsJoinedByString:@", "]);
        sg_shown = count;
    }
    if (!sg_bar) return;
    if (show) place(front);
    CGFloat alpha = show ? 1 : 0;
    if (sg_bar.alpha == alpha) return;
    sg_bar.accessibilityElementsHidden = !show;
    BOOL reduce = UIAccessibilityIsReduceMotionEnabled();
    if (show && !reduce) sg_bar.transform = CGAffineTransformMakeTranslation(0, 16);
    void (^change)(void) = ^{
        sg_bar.alpha = alpha;
        sg_bar.transform = CGAffineTransformIdentity;
    };
    void (^done)(BOOL) = ^(BOOL finished) {
        if (sg_bar.alpha == 0) [sg_bar removeFromSuperview];
    };
    if (animated) [UIView animateWithDuration:0.32 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0 options:UIViewAnimationOptionBeginFromCurrentState animations:change completion:done];
    else { change(); done(YES); }
    relayPages();
}

CGFloat SGRestartBarRoom(void) {
    return sg_bar && sg_bar.alpha > 0 && sg_bar.superview ? kBarHeight + kBarGap : 0;
}

UIView *SGRestartBarView(void) {
    return sg_bar;
}

void SGRestartBarPageAppeared(UIViewController *page) {
    if (!page) return;
    if (!sg_pages) sg_pages = [NSHashTable weakObjectsHashTable];
    [sg_pages addObject:page];
    refresh(YES);
}

void SGRestartBarPageDisappeared(UIViewController *page) {
    [sg_pages removeObject:page];
    // Pushing one page over another takes the first away before the next arrives: the bar waits to see.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ refresh(YES); });
}

__attribute__((constructor)) static void watchChanges(void) {
    sg_before = [NSMutableDictionary dictionary];
    sg_first = [NSMutableDictionary dictionary];
    SGWatchPrefChanges(^(NSString *key, id before) {
        if (!NSThread.isMainThread || ![key hasPrefix:@"spotifyglass."] || [sg_live containsObject:key]) return;
        if (!sg_pages.allObjects.count) return;   // only what is changed on the settings pages
        if (!sg_before[key]) {
            sg_before[key] = before ?: NSNull.null;
            id stored = [NSUserDefaults.standardUserDefaults objectForKey:key];
            if (!before && stored) sg_first[key] = stored;
        }
        refresh(YES);
    });
}
