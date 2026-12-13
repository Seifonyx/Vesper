// Vesper's mark where Spotify shows a grey box while a picture loads (13 December 2026: the owner asked for the mark in
// place of loading placeholders). Encore's image view holds the picture's UIImageView and a PlaceholderView beside it,
// which Spotify shows over the picture while it has none yet (Shared/LocalFiles/CoverPlaceholder.x reads the same
// pair). In the redesign the placeholder is graphite, its note glyph gone (alpha, not hidden), and Vesper's mark sits
// in its middle, faint, so a page still filling in shows Vesper's sign instead of Spotify's grey squares. The mark is
// the placeholder's own subview, so it comes and goes with it whatever Spotify (or the mod's covers) does to it.
// Spotify shows the placeholder over the picture only while there is none, so it hides it once the picture comes; in
// case it ever keeps it showing, a placeholder whose picture has an image is put back as Spotify left it (its colour,
// its glyph) and the mark goes, and that is said once in the log.
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Settings/SGVesperArt.h"
#import "SGRTokens.h"
#import "SGRLoadingMark.h"

static char kMarkKey, kOriginalKey, kDimmedKey;

// The mark's share of the box's shorter side, and the least box that gets one (smaller ones stay plain graphite).
const CGFloat SGRLoadingMarkShare = 0.42, SGRLoadingMarkLeast = 28;

static BOOL isPlaceholder(UIView *view) {
    static NSMutableDictionary<NSString *, NSNumber *> *known;
    if (!known) known = [NSMutableDictionary dictionary];
    NSString *name = NSStringFromClass(view.class);
    NSNumber *answer = known[name];
    if (!answer) {
        answer = @(![view isKindOfClass:UIImageView.class] && [name containsString:@"Placeholder"]);
        known[name] = answer;
    }
    return answer.boolValue;
}

SGVesperMarkView *SGRLoadingMarkIn(UIView *placeholder) {
    return objc_getAssociatedObject(placeholder, &kMarkKey);
}

// The placeholder as Spotify had it, once a picture is there after all.
static void restore(UIView *placeholder) {
    SGVesperMarkView *mark = objc_getAssociatedObject(placeholder, &kMarkKey);
    UIColor *original = objc_getAssociatedObject(placeholder, &kOriginalKey);
    if (!original && !mark) return;
    if (mark.alpha != 0) mark.alpha = 0;
    if (original) {
        placeholder.layer.backgroundColor = original.CGColor;
        objc_setAssociatedObject(placeholder, &kOriginalKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSHashTable<UIView *> *dimmed = objc_getAssociatedObject(placeholder, &kDimmedKey);
    for (UIView *part in dimmed) part.alpha = 1;
    [dimmed removeAllObjects];
    if (placeholder.alpha > 0.01 && !placeholder.hidden) {
        static dispatch_once_t once;
        dispatch_once(&once, ^{ SGLog(@"identity: a loading picture's placeholder still showed over its loaded picture; put back as Spotify had it"); });
    }
}

void SGRStyleLoadingPlaceholder(UIView *placeholder) {
    CGSize size = placeholder.bounds.size;
    CGFloat side = MIN(size.width, size.height);
    if (side <= 0) return;
    // Spotify's colour kept, to put back.
    if (!objc_getAssociatedObject(placeholder, &kOriginalKey)) {
        UIColor *was = placeholder.layer.backgroundColor ? [UIColor colorWithCGColor:placeholder.layer.backgroundColor] : UIColor.clearColor;
        objc_setAssociatedObject(placeholder, &kOriginalKey, was, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    UIColor *graphite = SGRGraphite();
    if (!CGColorEqualToColor(placeholder.layer.backgroundColor, graphite.CGColor)) placeholder.layer.backgroundColor = graphite.CGColor;
    SGVesperMarkView *mark = objc_getAssociatedObject(placeholder, &kMarkKey);
    NSHashTable<UIView *> *dimmed = objc_getAssociatedObject(placeholder, &kDimmedKey);
    if (!dimmed) {
        dimmed = [NSHashTable weakObjectsHashTable];
        objc_setAssociatedObject(placeholder, &kDimmedKey, dimmed, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    for (UIView *part in placeholder.subviews) {
        if (part == mark || part.alpha == 0) continue;
        part.alpha = 0;
        [dimmed addObject:part];
    }
    if (side < SGRLoadingMarkLeast) {
        mark.alpha = 0;
        return;
    }
    if (!mark) {
        mark = [SGVesperMarkView new];
        mark.tintColor = [UIColor colorWithWhite:1 alpha:0.2];
        mark.isAccessibilityElement = NO;
        mark.userInteractionEnabled = NO;
        objc_setAssociatedObject(placeholder, &kMarkKey, mark, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            SGLog(@"identity: Vesper's mark in a loading picture (%@, %.0fx%.0f)", NSStringFromClass(placeholder.class), size.width, size.height);
        });
    }
    if (mark.superview != placeholder) [placeholder addSubview:mark];
    else if (placeholder.subviews.lastObject != mark) [placeholder bringSubviewToFront:mark];
    mark.alpha = 1;
    CGFloat width = side * SGRLoadingMarkShare, height = width / SGVesperMarkAspect();
    CGRect frame = CGRectMake(round((size.width - width) / 2), round((size.height - height) / 2), width, height);
    if (!CGRectEqualToRect(mark.frame, frame)) mark.frame = frame;
}

static BOOL hasPicture(UIView *imageView) {
    for (UIView *part in imageView.subviews) {
        if ([part isKindOfClass:UIImageView.class] && ((UIImageView *)part).image) return YES;
    }
    return NO;
}

void SGRStyleLoadingPictures(UIView *imageView) {
    BOOL loaded = hasPicture(imageView);
    for (UIView *part in imageView.subviews) {
        if (!isPlaceholder(part)) continue;
        if (loaded) restore(part);
        else SGRStyleLoadingPlaceholder(part);
    }
}

%hook _TtCE15Encore_MediaKitO16EncoreFoundation6Encore9ImageView
- (void)layoutSubviews {
    %orig;
    SGRStyleLoadingPictures((UIView *)self);
}
- (void)didAddSubview:(UIView *)subview {
    %orig;
    if (isPlaceholder(subview)) SGRStyleLoadingPictures((UIView *)self);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
}
