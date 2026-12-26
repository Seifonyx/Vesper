#import "SGRShaders.h"
#import "SGRShaderLibrary.h"
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGVesperArt.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static NSString *boundedError(NSError *error) {
    NSString *message = error.localizedDescription ?: @"It could not be saved.";
    return [message substringToIndex:MIN(message.length, 1200)];
}
// Section headings, notes and their heights the way every page of Vesper's has them.
static CGFloat headingHeight(NSString *title) { return title ? SGSectionHeaderHeight : SGSectionGap; }
static CGFloat noteHeight(UITableView *table, NSString *text) { return text ? SGSectionFooterHeight(table, text) : CGFLOAT_MIN; }

static void alert(UIViewController *owner, NSString *title, NSString *message) {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [owner presentViewController:sheet animated:YES completion:nil];
}
static void exportProfile(UIViewController *owner, NSDictionary *profile) {
    NSError *error;
    NSData *data = [NSJSONSerialization dataWithJSONObject:profile options:NSJSONWritingPrettyPrinted error:&error];
    NSURL *url = [[NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES] URLByAppendingPathComponent:[NSString stringWithFormat:@"shader-%@.json", NSUUID.UUID.UUIDString]];
    if (!data || ![data writeToURL:url options:NSDataWritingAtomic error:&error]) { alert(owner, @"Couldn't share it", boundedError(error)); return; }
    UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    share.popoverPresentationController.sourceView = owner.view;
    share.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(owner.view.bounds), CGRectGetMidY(owner.view.bounds), 1, 1);
    share.completionWithItemsHandler = ^(UIActivityType type, BOOL completed, NSArray *items, NSError *activityError) {
        [NSFileManager.defaultManager removeItemAtURL:url error:nil];
    };
    [owner presentViewController:share animated:YES completion:nil];
}

@interface SGRShaderEditor : SGPage <UITextViewDelegate>
- (instancetype)initWithProfile:(NSDictionary *)profile;
@end
@implementation SGRShaderEditor {
    NSDictionary *_profile;
    UITextField *_name;
    UITextView *_source;
    UILabel *_status;
    BOOL _saving;
}
- (instancetype)initWithProfile:(NSDictionary *)profile {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    _profile = profile;
    self.title = @"Edit background";
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    _name = [UITextField new];
    _name.text = _profile[@"name"];
    _name.placeholder = @"Name";
    _name.accessibilityLabel = @"Name";
    _name.textColor = UIColor.whiteColor;
    _name.tintColor = SGStarlight();
    _name.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _name.adjustsFontForContentSizeCategory = YES;
    _name.clearButtonMode = UITextFieldViewModeWhileEditing;
    _source = [UITextView new];
    _source.text = _profile[@"source"];
    _source.font = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleBody] scaledFontForFont:[UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightRegular]];
    _source.adjustsFontForContentSizeCategory = YES;
    _source.textColor = UIColor.whiteColor;
    _source.tintColor = SGStarlight();
    _source.backgroundColor = UIColor.clearColor;
    _source.accessibilityLabel = @"Metal shader source";
    _source.keyboardAppearance = UIKeyboardAppearanceDark;
    _source.autocorrectionType = UITextAutocorrectionTypeNo;
    _source.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _source.spellCheckingType = UITextSpellCheckingTypeNo;
    _source.smartQuotesType = UITextSmartQuotesTypeNo;
    _source.smartDashesType = UITextSmartDashesTypeNo;
    _source.delegate = self;
    _source.textContainerInset = UIEdgeInsetsMake(12, 8, 12, 8);
    _status = [UILabel new];
    _status.numberOfLines = 0;
    _status.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    _status.adjustsFontForContentSizeCategory = YES;
    _status.textColor = SGGrey();
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Save" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(keyboardChanged:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [self updateStatus:@"Written in Metal. Save checks it first; then choose it in the list to see it."];
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)keyboardChanged:(NSNotification *)note {
    CGRect keyboard = [self.view convertRect:[note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue] fromView:nil];
    CGFloat overlap = MAX(0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(keyboard) - self.view.safeAreaInsets.bottom);
    _source.contentInset = UIEdgeInsetsMake(0, 0, overlap, 0);
    _source.scrollIndicatorInsets = _source.contentInset;
    [_source scrollRangeToVisible:_source.selectedRange];
}
- (void)updateStatus:(NSString *)message {
    _status.text = message;
    [self.tableView beginUpdates];
    [self.tableView endUpdates];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return 3; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section { return 1; }
- (NSString *)headingOf:(NSInteger)section { return @[@"Name", @"Code", @"Check"][(NSUInteger)section]; }
- (NSString *)noteOf:(NSInteger)section {
    return section == 1 ? @"Keep the struct and the function names as they are. misc is time, bass, beat and energy; tilt is how the iPhone is held; tints are the cover's colours; spectrum is 24 bands, low to high." : nil;
}
- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section { return SGSectionHeader(table, [self headingOf:section]); }
- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section { return SGSectionHeaderHeight; }
- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    return [self noteOf:section] ? SGSectionFooter(table, [self noteOf:section]) : nil;
}
- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section { return noteHeight(table, [self noteOf:section]); }
- (CGFloat)tableView:(UITableView *)table heightForRowAtIndexPath:(NSIndexPath *)path {
    return path.section == 1 ? MAX(240, self.view.bounds.size.height * 0.5) : UITableViewAutomaticDimension;
}
- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor = SGCardBackground();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    UIView *content = path.section == 0 ? _name : path.section == 1 ? _source : _status;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [cell.contentView addSubview:content];
    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintEqualToAnchor:cell.contentView.layoutMarginsGuide.leadingAnchor],
        [content.trailingAnchor constraintEqualToAnchor:cell.contentView.layoutMarginsGuide.trailingAnchor],
        [content.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor constant:12],
        [content.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor constant:-12],
        [content.heightAnchor constraintGreaterThanOrEqualToConstant:28]
    ]];
    return cell;
}
- (BOOL)textView:(UITextView *)view shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text {
    NSString *candidate = [view.text stringByReplacingCharactersInRange:range withString:text];
    if ([candidate lengthOfBytesUsingEncoding:NSUTF8StringEncoding] <= SGRShaderSourceLimit) return YES;
    [self updateStatus:@"That is as long as the code can be. The rest was left out."];
    return NO;
}
- (void)save {
    if (_saving) return;
    NSMutableDictionary *candidate = [_profile mutableCopy];
    candidate[@"name"] = _name.text ?: @"";
    candidate[@"source"] = _source.text ?: @"";
    NSError *error;
    NSDictionary *valid = [SGRShaderLibrary() validatedProfile:candidate error:&error];
    if (!valid) { [self updateStatus:boundedError(error)]; UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, _status.text); return; }
    _saving = YES;
    _name.enabled = NO;
    _source.editable = NO;
    self.navigationItem.rightBarButtonItem.enabled = NO;
    [self updateStatus:@"Checking…"];
    SGRShaderValidateSource(valid[@"source"], ^(NSError *compileError) {
        if (compileError) { [self finishedSave:nil error:compileError]; return; }
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            NSError *saveError;
            BOOL saved = [SGRShaderLibrary() saveProfile:valid error:&saveError];
            dispatch_async(dispatch_get_main_queue(), ^{ [self finishedSave:saved ? valid : nil error:saveError]; });
        });
    });
}
- (void)finishedSave:(NSDictionary *)profile error:(NSError *)error {
    _saving = NO;
    _name.enabled = YES;
    _source.editable = YES;
    self.navigationItem.rightBarButtonItem.enabled = YES;
    if (profile) { _profile = profile; SGRShaderLibraryDidChange(); }
    [self updateStatus:profile ? @"Saved. Choose it in the list to use it." : boundedError(error)];
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, _status.text);
}
@end

@interface SGRShaderLibraryPage : SGPage <UIDocumentPickerDelegate>
@end
@implementation SGRShaderLibraryPage
- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = @"Your backgrounds";
    return self;
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}
- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self refresh]; }
- (void)refresh {
    [self.tableView reloadData];
    SGVesperShowEmpty(self.tableView, !SGRShaderLibrary().profiles.count, @"None of your own yet", @"Make one from the sample, or import one somebody shared.");
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return 2; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section { return section == 0 ? 3 : SGRShaderLibrary().profiles.count; }
- (NSString *)headingOf:(NSInteger)section { return section && SGRShaderLibrary().profiles.count ? @"Yours" : nil; }
- (NSString *)noteOf:(NSInteger)section {
    if (!section) return nil;
    if (SGRShaderLibrary().loadError) return SGRShaderLibrary().loadError;
    return SGRShaderLibrary().profiles.count ? @"Up to 16. They stay on this iPhone until you share them. Only use ones from people you trust: a bad one can slow Spotify down." : nil;
}
- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return [self headingOf:section] ? SGSectionHeader(table, [self headingOf:section]) : nil;
}
- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section { return section ? headingHeight([self headingOf:section]) : CGFLOAT_MIN; }
- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    return [self noteOf:section] ? SGSectionFooter(table, [self noteOf:section]) : nil;
}
- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section { return noteHeight(table, [self noteOf:section]); }
- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"shader");
    if (path.section == 0) {
        SGFillCell(cell, @[@"Make one", @"Import one", @"Share the sample"][(NSUInteger)path.row], nil, nil,
                   @[@"plus", @"square.and.arrow.down", @"square.and.arrow.up"][(NSUInteger)path.row]);
        cell.accessoryType = UITableViewCellAccessoryNone;
    } else {
        NSDictionary *profile = SGRShaderLibrary().profiles[(NSUInteger)path.row];
        BOOL held = [SGRShaderLibrary() isQuarantined:profile[@"id"]];
        SGFillCell(cell, profile[@"name"], held ? @"Spotify closed while it was on. Tap to edit it or try again." : nil, nil, nil);
        cell.accessoryType = SGRShaderIndex() == 8 + path.row ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        cell.tintColor = SGStarlight();
    }
    cell.accessibilityTraits = UIAccessibilityTraitButton;
    return cell;
}
- (NSDictionary *)templateProfile {
    return @{@"version": @1, @"id": NSUUID.UUID.UUIDString, @"name": @"My background", @"source": SGRShaderTemplateSource(), @"fps": @30, @"scale": @0.5};
}
- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if (path.section == 0) {
        if (path.row == 0) SGShowPage(self, [[SGRShaderEditor alloc] initWithProfile:[self templateProfile]]);
        else if (path.row == 2) exportProfile(self, [self templateProfile]);
        else {
            UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeJSON] asCopy:YES];
            picker.delegate = self;
            [self presentViewController:picker animated:YES completion:nil];
        }
        return;
    }
    NSDictionary *profile = SGRShaderLibrary().profiles[path.row];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:profile[@"name"] message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    BOOL held = [SGRShaderLibrary() isQuarantined:profile[@"id"]];
    [sheet addAction:[UIAlertAction actionWithTitle:held ? @"Try it again" : @"Use it" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [SGRShaderLibrary() retryProfile:profile[@"id"]];
        SGRSetShaderIndex(8 + path.row);
        [self refresh];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Edit" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { SGShowPage(self, [[SGRShaderEditor alloc] initWithProfile:profile]); }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Share" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { exportProfile(self, profile); }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        NSError *error;
        if (![SGRShaderLibrary() deleteProfile:profile[@"id"] error:&error]) alert(self, @"Couldn't delete it", boundedError(error));
        else SGRShaderLibraryDidChange();
        [self refresh];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = [table cellForRowAtIndexPath:path];
    sheet.popoverPresentationController.sourceRect = [table cellForRowAtIndexPath:path].bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        BOOL scoped = [url startAccessingSecurityScopedResource];
        NSError *error;
        NSNumber *size;
        [url getResourceValue:&size forKey:NSURLFileSizeKey error:&error];
        NSData *data = !error && [size isKindOfClass:NSNumber.class] && size.unsignedLongLongValue <= 512 * 1024 ? [NSData dataWithContentsOfURL:url options:0 error:&error] : nil;
        id value = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&error] : nil;
        // Imported identity never overwrites an existing local shader.
        if ([value isKindOfClass:NSDictionary.class]) { value = [value mutableCopy]; value[@"id"] = NSUUID.UUID.UUIDString; }
        NSDictionary *profile = value ? [SGRShaderLibrary() validatedProfile:value error:&error] : nil;
        if (scoped) [url stopAccessingSecurityScopedResource];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (profile) SGShowPage(self, [[SGRShaderEditor alloc] initWithProfile:profile]);
            else alert(self, @"Couldn't import it", error ? boundedError(error) : @"This file is not a background shared from Vesper, or it is too large.");
        });
    });
}
@end

UIViewController *SGRShaderLibrarySettingsPage(void) { return [SGRShaderLibraryPage new]; }
