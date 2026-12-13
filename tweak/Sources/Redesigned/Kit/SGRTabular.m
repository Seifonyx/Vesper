#import <CoreText/SFNTLayoutTypes.h>
#import "SGRTabular.h"
#import "Core/SGCore.h"

static NSUInteger sg_count;

BOOL SGRIsFigure(NSString *text) {
    if (text.length == 0 || text.length > 14) return NO;
    NSUInteger digits = 0, other = 0;
    static NSCharacterSet *allowed;
    if (!allowed) allowed = [NSCharacterSet characterSetWithCharactersInString:@":.,%-+/−–  "];
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if (c >= '0' && c <= '9') digits++;
        else if (![allowed characterIsMember:c]) other++;
    }
    return digits > 0 && other == 0;
}

static BOOL alreadyFixed(UIFont *font) {
    for (NSDictionary *setting in font.fontDescriptor.fontAttributes[UIFontDescriptorFeatureSettingsAttribute]) {
        if ([setting[UIFontFeatureTypeIdentifierKey] integerValue] == kNumberSpacingType
            && [setting[UIFontFeatureSelectorIdentifierKey] integerValue] == kMonospacedNumbersSelector) return YES;
    }
    return NO;
}

// The font's own face with fixed-width figures (SGRTokens.m's SGRMonospacedDigitsFont, kept here so the words kit needs
// nothing more).
static UIFont *fixedFont(UIFont *font) {
    NSArray *features = @[@{UIFontFeatureTypeIdentifierKey: @(kNumberSpacingType), UIFontFeatureSelectorIdentifierKey: @(kMonospacedNumbersSelector)}];
    UIFontDescriptor *descriptor = [font.fontDescriptor fontDescriptorByAddingAttributes:@{UIFontDescriptorFeatureSettingsAttribute: features}];
    return [UIFont fontWithDescriptor:descriptor size:font.pointSize];
}

static void counted(NSString *text) {
    sg_count++;
    if (sg_count <= 3 || sg_count == 50) SGLog(@"numbers: \"%@\" in fixed-width digits (%lu so far)", text, (unsigned long)sg_count);
}

void SGRTabularLabel(UILabel *label, NSString *text) {
    if (!SGRIsFigure(text)) return;
    UIFont *font = label.font;
    if (!font || alreadyFixed(font)) return;
    label.font = fixedFont(font);
    counted(text);
}

NSAttributedString *SGRTabularText(NSAttributedString *attributed) {
    if (!SGRIsFigure(attributed.string)) return attributed;
    __block BOOL changes = NO;
    [attributed enumerateAttribute:NSFontAttributeName inRange:NSMakeRange(0, attributed.length) options:0 usingBlock:^(UIFont *font, NSRange range, BOOL *stop) {
        if (font && !alreadyFixed(font)) { changes = YES; *stop = YES; }
    }];
    if (!changes) return attributed;
    NSMutableAttributedString *fixed = [attributed mutableCopy];
    [attributed enumerateAttribute:NSFontAttributeName inRange:NSMakeRange(0, attributed.length) options:0 usingBlock:^(UIFont *font, NSRange range, BOOL *stop) {
        if (font && !alreadyFixed(font)) [fixed addAttribute:NSFontAttributeName value:fixedFont(font) range:range];
    }];
    counted(attributed.string);
    return fixed;
}
