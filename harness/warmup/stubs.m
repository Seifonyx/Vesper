#import <Foundation/Foundation.h>

extern NSMutableArray<NSString *> *HarnessLog;
void SGLogMessage(NSString *message) {
    NSLog(@"[harness] tweak: %@", message);
    @synchronized (HarnessLog) { [HarnessLog addObject:message ?: @""]; }
}
NSString *SGLogContents(void) { return @""; }
