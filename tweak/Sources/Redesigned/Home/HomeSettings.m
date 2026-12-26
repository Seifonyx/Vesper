#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGSheetStyle.h"
#import "Home.h"
#import "HomeListening.h"

static void homeScreen(CGRect s) {
    SGPreviewFill(SGPreviewRect(s, 0.08, 0.06, 0.5, 0.04), 0.9, 1.5);
    SGPreviewTabBar(s);
}

UIViewController *SGRHomeSettingsPage(void) {
    SGModRow *topPicks = SGWithPreview(SGOptionRow(@"Top picks", @"Draw Home's first shelf large", SGRKeyHomeTopPicks), ^(CGRect s, BOOL on) {
        homeScreen(s);
        if (on) {
            SGPreviewCover(SGPreviewRect(s, 0.08, 0.14, 0.62, 0.34), 3);
            SGPreviewFill(SGPreviewRect(s, 0.74, 0.14, 0.26, 0.34), 0.18, 3);
        } else {
            for (int i = 0; i < 3; i++) SGPreviewCover(SGPreviewRect(s, 0.08 + i * 0.3, 0.14, 0.26, 0.15), 2);
        }
        for (int i = 0; i < 3; i++) SGPreviewFill(SGPreviewRect(s, 0.08 + i * 0.3, 0.55, 0.26, 0.15), 0.18, 2);
    });
    SGModRow *topPicksColor = SGSwitchRow(@"Colour behind Top picks", @"A glow from the leading card's cover", SGRKeyHomeTopPicksColor);
    NSArray<SGModRow *> *onHome = @[
        SGSwitchRow(@"Listening this week", @"Your listening time this week, day by day, at the top of Home. From Listening stats", SGRKeyHomeListening),
        SGWithPreview(SGHideRow(@"Shortcuts", @"The two-column grid at the top of Home", SGRKeyHomeHideShortcuts), ^(CGRect s, BOOL on) {
            homeScreen(s);
            CGFloat y = 0.14;
            if (!on) {
                for (int i = 0; i < 6; i++) SGPreviewFill(SGPreviewRect(s, 0.08 + (i % 2) * 0.44, y + (i / 2) * 0.07, 0.4, 0.055), 0.9, 1.5);
                y += 0.23;
            }
            for (int i = 0; i < 3; i++) SGPreviewCover(SGPreviewRect(s, 0.08 + i * 0.3, y, 0.26, 0.15), 2);
            for (int i = 0; i < 3; i++) SGPreviewFill(SGPreviewRect(s, 0.08 + i * 0.3, y + 0.2, 0.26, 0.15), 0.18, 2);
        }),
        SGWithPreview(SGHideRow(@"DJ", @"The card that starts Spotify's DJ", SGRKeyHomeHideDJ), ^(CGRect s, BOOL on) {
            homeScreen(s);
            CGFloat y = 0.14;
            if (!on) {
                SGPreviewFillColor(SGPreviewRect(s, 0.08, y, 0.84, 0.16), [SGStarlight() colorWithAlphaComponent:0.5], 3);
                SGPreviewFill(SGPreviewRect(s, 0.14, y + 0.05, 0.2, 0.03), 0.9, 1);
                y += 0.2;
            }
            for (int r = 0; r < 2; r++) for (int i = 0; i < 3; i++) SGPreviewFill(SGPreviewRect(s, 0.08 + i * 0.3, y + r * 0.22, 0.26, 0.17), 0.18, 2);
        }),
        SGOptionRow(@"Song suggestions", @"Songs you might like carousel", SGRKeyHomeShowSuggestions),
        SGOptionRow(@"Video and playlist previews", @"Tall muted preview cards", SGRKeyHomeShowPreviews),
    ];
    return [[SGModPage alloc] initWithTitle:@"Home"
                                      intro:nil
                                   sections:@[
                                       // Home's look, from what was Appearance (13 December 2026).
                                       SGSection(@"Look", [@[SGRHomeStyleRow()] arrayByAddingObjectsFromArray:SGRHomeGradientRows()]),
                                       SGSection(@"Top picks", @[topPicks, topPicksColor]),
                                       SGSection(@"On Home", onHome),
                                   ]
                                     footer:nil];
}
