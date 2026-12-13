#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Appearance.h"

static void chooseAccent(void) {
    if (!SGAccentColor()) {
        SGPickAccent();
        return;
    }
    UIViewController *top = SGTopController();
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Accent colour" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Pick a colour" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { SGPickAccent(); }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Spotify's green" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { SGSetInt(SGKeyAccent, -1); }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = top.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(top.view.bounds), CGRectGetMidY(top.view.bounds), 0, 0);
    sheet.popoverPresentationController.permittedArrowDirections = 0;
    [top presentViewController:sheet animated:YES completion:nil];
}

// The native look's rows of the Appearance card (App/Pages.m).
NSArray<SGModRow *> *SGNativeAppearanceRows(void) {
    return @[
        SGWithSymbol(SGWithPreview(SGOptionRow(@"AMOLED background", @"Pure black instead of Spotify's dark grey", SGKeyAmoled), ^(CGRect s, BOOL on) {
            SGPreviewFillColor(s, on ? UIColor.blackColor : [UIColor colorWithWhite:0.07 alpha:1], 0);
            SGPreviewFill(SGPreviewRect(s, 0.08, 0.06, 0.5, 0.04), 0.9, 1.5);
            for (int i = 0; i < 6; i++) SGPreviewFillColor(SGPreviewRect(s, 0.08 + (i % 2) * 0.44, 0.14 + (i / 2) * 0.08, 0.4, 0.06),
                                                         [UIColor colorWithWhite:on ? 0.1 : 0.16 alpha:1], 1.5);
            for (int i = 0; i < 3; i++) SGPreviewCover(SGPreviewRect(s, 0.08 + i * 0.3, 0.44, 0.26, 0.15), 2);
            SGPreviewFillColor(SGPreviewRect(s, 0, 0.86, 1, 0.14), [UIColor colorWithWhite:on ? 0 : 0.1 alpha:1], 0);
        }), @"moon"),
        SGFixedBy(SGWithSymbol(SGStatActionRow(@"Accent colour", nil, ^NSString *{ return SGAccentLabel(); }, ^{ chooseAccent(); }), @"paintpalette"),
                  SGKeyAccent),
        SGSwitchRow(@"Vesper's playing sign", @"Vesper's mark, its wave moving, beside what's playing", @"spotifyglass.playingsign"),
    ];
}
