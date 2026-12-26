#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "PlayerTitle.h"

static char kDressedKey;

// How wide the words are in `font`, with whatever else Spotify set on them (kerning) kept.
static CGFloat widthIn(NSAttributedString *text, UIFont *font) {
    NSMutableAttributedString *words = [text mutableCopy];
    [words addAttribute:NSFontAttributeName value:font range:NSMakeRange(0, words.length)];
    return words.size.width;
}

static BOOL dress(UILabel *label) {
    UIFont *theirs = label.font;
    NSAttributedString *text = label.attributedText;
    if (!theirs || !text.length || [theirs isEqual:objc_getAssociatedObject(label, &kDressedKey)]) return NO;
    UIFont *ours = [SGRDisplayFont(UIFontTextStyleTitle2, UIFontWeightHeavy, nil) fontWithSize:theirs.pointSize];
    CGFloat had = widthIn(text, theirs), wants = widthIn(text, ours);
    // Measured again at each size: New York draws wider letters as it gets smaller, so the first guess can be over by a
    // fraction of a point, and a name over its room ends in "…".
    CGFloat size = theirs.pointSize;
    for (int tries = 0; wants > had && had > 0 && tries < 6; tries++) {
        size = MIN(size - 0.1, floor(size * had / wants * 10) / 10);
        ours = [ours fontWithSize:size];
        wants = widthIn(text, ours);
    }
    label.font = ours;
    objc_setAssociatedObject(label, &kDressedKey, label.font, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGLog(@"redesign player: song name in %@ %.1fpt (was %@ %.1fpt), %.0f of %.0f pt wide", ours.fontName, ours.pointSize,
              theirs.fontName, theirs.pointSize, widthIn(text, ours), had);
    });
    return YES;
}

BOOL SGRPlayerTitleDress(UIView *marquee) {
    __block BOOL changed = NO;
    SGForEachView(marquee, ^(UIView *view) {
        if ([view isKindOfClass:UILabel.class] && dress((UILabel *)view)) changed = YES;
    });
    return changed;
}
