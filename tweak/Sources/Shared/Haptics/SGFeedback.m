#import "Core/SGCore.h"
#import "Haptics.h"

typedef struct {
    NSInteger style;      // a UIImpactFeedbackStyle, or kSelection
    CGFloat intensity;
} Tap;

static const NSInteger kSelection = -1;
// A rigid impact at this intensity stands in for a selection tick (a bet: UIKit gives the tick no number).
static const CGFloat kTickIntensity = 0.5;

static Tap tapFor(SGFeedback feedback) {
    switch (feedback) {
        case SGFeedbackPlay: return (Tap){UIImpactFeedbackStyleRigid, 0.8};
        case SGFeedbackPause: return (Tap){UIImpactFeedbackStyleSoft, 1};
        case SGFeedbackSkip: return (Tap){UIImpactFeedbackStyleLight, 1};
        case SGFeedbackToggle: return (Tap){kSelection, 1};
        case SGFeedbackAdd: return (Tap){UIImpactFeedbackStyleMedium, 0.8};
        case SGFeedbackGrab: return (Tap){UIImpactFeedbackStyleLight, 0.7};
        case SGFeedbackDetent: return (Tap){kSelection, 1};
        case SGFeedbackEdge: return (Tap){UIImpactFeedbackStyleRigid, 0.6};
        case SGFeedbackRelease: return (Tap){UIImpactFeedbackStyleSoft, 0.8};
    }
    return (Tap){kSelection, 1};
}

static Tap tapAtStrength(SGFeedback feedback) {
    Tap tap = tapFor(feedback);
    double strength = SGHapticsStrength(SGKeyControlStrength);
    if (strength >= 1) return tap;
    if (tap.style == kSelection) return (Tap){UIImpactFeedbackStyleRigid, kTickIntensity * strength};
    return (Tap){tap.style, tap.intensity * strength};
}

static UIFeedbackGenerator *generatorFor(NSInteger style) {
    static NSMutableDictionary<NSNumber *, UIFeedbackGenerator *> *generators;
    if (!generators) generators = [NSMutableDictionary dictionary];
    UIFeedbackGenerator *generator = generators[@(style)];
    if (!generator) {
        generator = style == kSelection ? [UISelectionFeedbackGenerator new] : [[UIImpactFeedbackGenerator alloc] initWithStyle:(UIImpactFeedbackStyle)style];
        generators[@(style)] = generator;
    }
    return generator;
}

static void playTap(Tap tap) {
    UIFeedbackGenerator *generator = generatorFor(tap.style);
    if (tap.style == kSelection) [(UISelectionFeedbackGenerator *)generator selectionChanged];
    else [(UIImpactFeedbackGenerator *)generator impactOccurredWithIntensity:tap.intensity];
}

// Vesper's own two-beat signatures (13 December 2026: the owner asked for a vibration pattern of Vesper's for saves
// and skips): a save is a soft touch and then a firm one, like a stamp set down and pressed; a skip is two light ticks,
// the second firmer, like a page turned. The second beat follows the first by `gap`, at the user's strength.
typedef struct {
    Tap second;
    double gap;
} Signature;

BOOL SGFeedbackSignature(SGFeedback feedback, NSInteger *firstStyle, CGFloat *firstIntensity, NSInteger *secondStyle,
                         CGFloat *secondIntensity, double *gap) {
    Tap first;
    Signature signature;
    switch (feedback) {
        case SGFeedbackAdd:
            first = (Tap){UIImpactFeedbackStyleSoft, 0.55};
            signature = (Signature){(Tap){UIImpactFeedbackStyleRigid, 0.9}, 0.07};
            break;
        case SGFeedbackSkip:
            first = (Tap){UIImpactFeedbackStyleLight, 0.6};
            signature = (Signature){(Tap){UIImpactFeedbackStyleLight, 0.95}, 0.045};
            break;
        default:
            return NO;
    }
    if (firstStyle) *firstStyle = first.style;
    if (firstIntensity) *firstIntensity = first.intensity;
    if (secondStyle) *secondStyle = signature.second.style;
    if (secondIntensity) *secondIntensity = signature.second.intensity;
    if (gap) *gap = signature.gap;
    return YES;
}

void SGPlayFeedback(SGFeedback feedback) {
    if (!SGEnabled(SGKeyControlHaptics)) return;
    NSInteger firstStyle, secondStyle;
    CGFloat firstIntensity, secondIntensity;
    double gap;
    if (SGFeedbackSignature(feedback, &firstStyle, &firstIntensity, &secondStyle, &secondIntensity, &gap)) {
        double strength = MIN(1, SGHapticsStrength(SGKeyControlStrength));
        Tap first = {firstStyle, firstIntensity * strength}, second = {secondStyle, secondIntensity * strength};
        playTap(first);
        [generatorFor(second.style) prepare];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(gap * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ playTap(second); });
        static dispatch_once_t once;
        dispatch_once(&once, ^{ SGLog(@"identity: Vesper's two-beat vibration played (%@)", feedback == SGFeedbackAdd ? @"save" : @"skip"); });
        return;
    }
    playTap(tapAtStrength(feedback));
}

void SGPrepareFeedback(SGFeedback feedback) {
    if (!SGEnabled(SGKeyControlHaptics)) return;
    NSInteger firstStyle;
    if (SGFeedbackSignature(feedback, &firstStyle, NULL, NULL, NULL, NULL)) {
        [generatorFor(firstStyle) prepare];
        return;
    }
    [generatorFor(tapAtStrength(feedback).style) prepare];
}
