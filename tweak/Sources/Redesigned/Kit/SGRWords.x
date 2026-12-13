// Vesper's own words on Spotify's empty, offline and error screens, and its pixel player above them (13 December 2026:
// the owner asked for one calm voice instead of Spotify's leftover wording, and the pixel player on empty and offline
// pages). Spotify's sentences (9.1.78, English) are known here whole; a label set to one is set to Vesper's instead,
// and a heading among them (the line that says what happened) gets the pixel player above it: unplugged when offline
// or broken, listening when something is simply empty. The art is the label's own subview, so it moves with it in
// whatever stack Spotify lays it out in; an illustration of Spotify's right above it steps aside (alpha). Each
// sentence changed is said once in the log. Apostrophes are compared straight, and Vesper's are typeset curly.
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Settings/SGVesperArt.h"
#import "SGRWords.h"
#import "SGRTabular.h"

static char kArtKey, kSaidKey;

typedef struct {
    __unsafe_unretained NSString *spotify;
    __unsafe_unretained NSString *vesper;   // nil keeps Spotify's words
    NSInteger art;                          // -1 none, else an SGVesperArt, above a heading
} Saying;

static const Saying kSayings[] = {
    // offline
    {@"No internet connection", @"You're offline", SGVesperArtUnplugged},
    {@"You're offline", nil, SGVesperArtUnplugged},
    {@"You are offline", @"You're offline", SGVesperArtUnplugged},
    {@"Check your connection and try again.", @"Your music picks up again as soon as you're back online.", -1},
    {@"Check your internet connection and try again.", @"Your music picks up again as soon as you're back online.", -1},
    {@"Go online to see this content.", @"This needs a connection. Your downloads still play.", -1},
    {@"Only downloaded content is available offline.", @"Your downloads still play while you're offline.", -1},
    // broken
    {@"Something went wrong", @"That didn't load", SGVesperArtUnplugged},
    {@"Something went wrong.", @"That didn't load", SGVesperArtUnplugged},
    {@"Something went wrong, please try again.", @"That didn't load. Try again in a moment.", -1},
    {@"Something went wrong. Please try again.", @"That didn't load. Try again in a moment.", -1},
    {@"Something went wrong. Try again.", @"That didn't load. Try again in a moment.", -1},
    {@"Couldn't load", @"That didn't load", SGVesperArtUnplugged},
    {@"Can't play this right now", @"This won't play right now", -1},
    // empty
    {@"Songs you like will appear here", @"Songs you save gather here", SGVesperArtListening},
    {@"Save songs by tapping the heart icon.", @"Tap + on any song to keep it here.", -1},
    {@"Save songs by tapping the + icon.", @"Tap + on any song to keep it here.", -1},
    {@"Your queue is empty", @"Nothing's up next", SGVesperArtListening},
    {@"Let's find some podcasts to follow", @"No shows followed yet", SGVesperArtListening},
    {@"No results found", @"Nothing matches", SGVesperArtListening},
    {@"Try searching again using a different spelling or keyword.", @"Try another spelling, or fewer words.", -1},
    {@"Nothing here yet", nil, SGVesperArtListening},
    {@"This playlist is empty", @"Nothing in here yet", SGVesperArtListening},
    {@"Let's start building your playlist", @"Nothing in here yet", SGVesperArtListening},
};

static NSDictionary<NSString *, NSValue *> *sayings(void) {
    static NSDictionary<NSString *, NSValue *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableDictionary *built = [NSMutableDictionary dictionary];
        for (size_t i = 0; i < sizeof(kSayings) / sizeof(kSayings[0]); i++) built[kSayings[i].spotify] = @(i);
        table = built;
    });
    return table;
}

NSString *SGRVesperWords(NSString *spotify, NSInteger *art) {
    if (art) *art = -1;
    if (spotify.length < 6 || spotify.length > 90) return nil;
    // Every label's text passes here: the plain lookup first, which costs nothing, and the curly apostrophe made
    // straight only for text that has one.
    NSNumber *index = (NSNumber *)sayings()[spotify];
    if (!index && [spotify rangeOfString:@"\u2019"].location != NSNotFound) {
        index = (NSNumber *)sayings()[[spotify stringByReplacingOccurrencesOfString:@"\u2019" withString:@"'"]];
    }
    if (!index) return nil;
    Saying saying = kSayings[index.unsignedIntegerValue];
    if (art) *art = saying.art;
    if (!saying.vesper) return spotify;
    return [saying.vesper stringByReplacingOccurrencesOfString:@"'" withString:@"\u2019"];
}

UIImageView *SGRWordsArtOf(UILabel *label) {
    return objc_getAssociatedObject(label, &kArtKey);
}

static void placeArt(UILabel *label, NSInteger art) {
    UIImageView *image = objc_getAssociatedObject(label, &kArtKey);
    if (art < 0) {
        image.alpha = 0;
        return;
    }
    if (!image) {
        image = [[UIImageView alloc] initWithImage:SGVesperArtImage((SGVesperArt)art, 2.5)];
        image.layer.magnificationFilter = kCAFilterNearest;
        image.accessibilityIdentifier = @"vesper.art";
        image.isAccessibilityElement = NO;
        image.userInteractionEnabled = NO;
        objc_setAssociatedObject(label, &kArtKey, image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else {
        image.image = SGVesperArtImage((SGVesperArt)art, 2.5);
    }
    if (image.superview != label) [label addSubview:image];
    image.alpha = 1;
    [label setNeedsLayout];
}

// The art above the heading, centred on its text; Spotify's own picture just above it steps aside.
void SGRWordsLayoutArt(UILabel *label) {
    UIImageView *image = objc_getAssociatedObject(label, &kArtKey);
    if (!image || image.alpha == 0) return;
    CGSize size = image.image.size;
    CGRect frame = CGRectMake(round((label.bounds.size.width - size.width) / 2), -size.height - 18, size.width, size.height);
    if (!CGRectEqualToRect(image.frame, frame)) image.frame = frame;
    UIView *parent = label.superview;
    if (!parent) return;
    CGRect above = [label convertRect:frame toView:parent];
    for (UIView *sibling in parent.subviews) {
        if (sibling == label || sibling.alpha == 0 || [sibling isKindOfClass:UILabel.class] || [sibling isKindOfClass:UIControl.class]) continue;
        if (CGRectGetMaxY(sibling.frame) <= CGRectGetMinY(label.frame) + 1 && CGRectIntersectsRect(CGRectInset(above, -24, -24), sibling.frame)) sibling.alpha = 0;
    }
}

static NSString *sayAs(UILabel *label, NSString *text) {
    NSInteger art = -1;
    NSString *words = SGRVesperWords(text, &art);
    if (!words) {
        if (objc_getAssociatedObject(label, &kArtKey)) placeArt(label, -1);
        return text;
    }
    static NSMutableSet<NSString *> *said;
    if (!said) said = [NSMutableSet set];
    if (![said containsObject:text]) {
        [said addObject:text];
        SGLog(@"words: Spotify's \"%@\" said as \"%@\"%@", text, words, art >= 0 ? @", the pixel player above it" : @"");
    }
    objc_setAssociatedObject(label, &kSaidKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    placeArt(label, art);
    return words;
}

%hook UILabel
- (void)setText:(NSString *)text {
    SGRTabularLabel(self, text);
    %orig(text.length >= 6 && text.length <= 90 ? sayAs(self, text) : text);
}

- (void)setAttributedText:(NSAttributedString *)text {
    NSString *plain = text.string;
    if (plain.length < 6 || plain.length > 90) {
        %orig(text.length ? SGRTabularText(text) : text);
        return;
    }
    NSString *words = sayAs(self, plain);
    if (words == plain) {
        %orig;
        return;
    }
    NSDictionary *attributes = text.length ? [text attributesAtIndex:0 effectiveRange:NULL] : @{};
    %orig([[NSAttributedString alloc] initWithString:words attributes:attributes]);
}

- (void)layoutSubviews {
    %orig;
    if (objc_getAssociatedObject(self, &kSaidKey)) SGRWordsLayoutArt(self);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
}
