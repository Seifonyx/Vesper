#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Jam.h"
#import "LocalJam.h"
#import "WebJam.h"

UIViewController *SGListenTogetherPage(void) {
    SGModRow *local = SGWithSymbol(SGPageRow(@"Local Jam", ^UIViewController *{ return SGLocalJamPage(); }), @"wifi");
    local.subtitle = @"With other iPhones that have Vesper";
    local.value = ^NSString *{ return SGLocalJamHubShared().joined ? @"In a Jam" : SGFlag(SGKeyLocalJam, NO) ? @"On" : @"Off"; };
    local.refreshOn = SGLocalJamDidChangeNotification;
    SGModRow *web = SGWithSymbol(SGPageRow(@"Web Jam", ^UIViewController *{ return SGWebJamPage(); }), @"globe");
    web.subtitle = @"Guests listen and ask for songs in a browser";
    web.value = ^NSString *{ return SGWebJamEnabled() ? @"On" : @"Off"; };
    web.refreshOn = SGWebJamDidChangeNotification;

    SGModRow *status = SGStatRow(@"Last result", ^NSString *{ return SGJamLastResult(); });
    status.refreshOn = SGJamStatusDidChangeNotification;
    SGModRow *failure = SGStatRow(@"Last problem", ^NSString *{ return SGJamLastFailure(); });
    failure.refreshOn = SGJamStatusDidChangeNotification;
    SGModRow *start = SGActionRow(@"Start a Jam", @"Opens Spotify's own Jam", ^{
        if (!SGJamOpenStartSheet()) SGLog(@"jam: no link handler for the start sheet");
    });
    return [[SGModPage alloc] initWithTitle:@"Listen together" intro:nil sections:@[
        SGSection(@"On this Wi-Fi", @[local, web]),
        SGNotedSection(@"Spotify's Jam", @[
            SGWithSymbol(start, @"person.2.fill"),
            SGWithSymbol(SGSwitchRow(@"Show Jam controls", @"Spotify's own Jam buttons", SGKeyJamControls), @"person.2.wave.2"),
            SGWithSymbol(SGSwitchRow(@"Unlock Jam", @"Offers Jam where Spotify hides it; your plan stays the same", SGKeyJamUnlock), @"lock.open"),
            SGWithSymbol(SGOptionRow(@"Jam compatibility", @"Joins as your real account; try it if joining fails", SGKeyJamAccountIdentity), @"person.crop.circle.badge.checkmark"),
            status,
            failure,
        ], @"To join a Premium host on a free account, choose In person in Spotify's invitation. Listening from "
           @"different places needs Premium on both accounts. Restart Spotify after changing these."),
    ] footer:nil];
}
