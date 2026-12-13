// The queue in Vesper's look (the owner, 13 December 2026). Spotify's queue sheet (Queue_ViewImpl's
// QueueViewController, the class PlayerFooter.x already hooks) is drawn on Liquid Glass in the redesign whatever the
// Glass queue and device panels switch says, its title in the display face, its headings (Now playing, Next in queue,
// Next from...) as Vesper's headings, its rows clear so the glass shows through, and its drag handles in the secondary
// grey. No recorded tree of the sheet exists yet, so the first time it opens its views are written to the log (class,
// identifier, text, frame), for the swipe to remove and anything else that needs to know its rows.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import <objc/message.h>
#import <objc/runtime.h>

static char kStyledKey;

static BOOL isTitle(NSString *text) {
    return [text isEqualToString:@"Queue"];
}

static BOOL isHeading(NSString *text) {
    for (NSString *start in @[@"Now playing", @"Now Playing", @"Next in queue", @"Next in Queue", @"Next from", @"Playing from", @"Up next", @"Up Next"])
        if ([text hasPrefix:start]) return YES;
    return NO;
}

static void glass(UIViewController *controller) {
    UISheetPresentationController *sheet = controller.sheetPresentationController ?: controller.navigationController.sheetPresentationController;
    SEL nonLargeSel = NSSelectorFromString(@"_nonLargeBackground");
    SEL setLargeSel = NSSelectorFromString(@"_setLargeBackground:");
    if (sheet && [sheet respondsToSelector:nonLargeSel] && [sheet respondsToSelector:setLargeSel]) {
        id material = ((id (*)(id, SEL))objc_msgSend)(sheet, nonLargeSel);
        if (material) ((void (*)(id, SEL, id))objc_msgSend)(sheet, setLargeSel, material);
    }
}

static void dumpOnce(UIView *root) {
    static BOOL dumped;
    if (dumped || !root.window) return;
    dumped = YES;
    NSMutableString *out = [NSMutableString string];
    __block NSUInteger lines = 0;
    SGForEachView(root, ^(UIView *view) {
        if (lines++ > 260) return;
        NSUInteger depth = 0;
        for (UIView *up = view.superview; up && up != root; up = up.superview) depth++;
        NSString *text = [view isKindOfClass:UILabel.class] ? ((UILabel *)view).text : view.accessibilityLabel;
        [out appendFormat:@"%@%@ id=%@ \"%@\" %@%@\n", [@"" stringByPaddingToLength:MIN(depth, 30) * 2 withString:@" " startingAtIndex:0],
             NSStringFromClass(view.class), view.accessibilityIdentifier ?: @"-", text ?: @"", NSStringFromCGRect(view.frame),
             [view isKindOfClass:UIScrollView.class] ? @" (scrolls)" : @""];
    });
    SGLogLong(@"queue tree", out);
}

static void restyle(UIViewController *queue) {
    UIView *root = queue.viewIfLoaded;
    if (!root) return;
    glass(queue);
    root.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    root.backgroundColor = UIColor.clearColor;
    UIFont *titleFont = SGRDisplayFont(UIFontTextStyleTitle2, UIFontWeightBold, UIContentSizeCategoryExtraLarge);
    UIFont *headingFont = SGRFont(UIFontTextStyleHeadline, UIFontWeightSemibold, UIContentSizeCategoryExtraLarge);
    __block NSUInteger titles = 0, headings = 0, rows = 0, handles = 0;
    SGForEachView(root, ^(UIView *view) {
        if ([view isKindOfClass:UILabel.class]) {
            UILabel *label = (UILabel *)view;
            NSString *text = label.text;
            if (isTitle(text)) {
                if (![label.font isEqual:titleFont]) label.font = titleFont;
                titles++;
            } else if (isHeading(text)) {
                if (![label.font isEqual:headingFont]) label.font = headingFont;
                if (![label.textColor isEqual:SGRPrimary()]) label.textColor = SGRPrimary();
                headings++;
            }
            return;
        }
        if ([view isKindOfClass:UICollectionViewCell.class] || [view isKindOfClass:UITableViewCell.class]) {
            if (view.backgroundColor && ![view.backgroundColor isEqual:UIColor.clearColor]) view.backgroundColor = UIColor.clearColor;
            UIView *content = [view respondsToSelector:@selector(contentView)] ? [(UICollectionViewCell *)view contentView] : nil;
            if (content.backgroundColor && ![content.backgroundColor isEqual:UIColor.clearColor]) content.backgroundColor = UIColor.clearColor;
            rows++;
            return;
        }
        // The reorder grip: Spotify's own (Encore's "drag" glyph) or UIKit's.
        NSString *name = NSStringFromClass(view.class);
        NSString *identifier = view.accessibilityIdentifier.lowercaseString ?: @"";
        if ([name containsString:@"Reorder"] || [identifier containsString:@"drag"] || [identifier containsString:@"reorder"]) {
            if (![view.tintColor isEqual:SGRSecondary()]) view.tintColor = SGRSecondary();
            handles++;
        }
    });
    if (!objc_getAssociatedObject(queue, &kStyledKey) && root.window) {
        objc_setAssociatedObject(queue, &kStyledKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SGLog(@"queue: Vesper's look, %lu title, %lu headings, %lu rows, %lu drag handles", (unsigned long)titles,
              (unsigned long)headings, (unsigned long)rows, (unsigned long)handles);
    }
    dumpOnce(root);
}

%hook _TtC14Queue_ViewImpl19QueueViewController
- (void)viewDidLayoutSubviews {
    %orig;
    restyle((UIViewController *)self);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"_TtC14Queue_ViewImpl19QueueViewController"]);
}
