// Vesper's nine places (26 December 2026: the owner approved one design for the whole app). The main page has a row for
// each, and everything Vesper has is on the page of one of them: a new setting goes on a place's page, never on the main
// page, which holds nine rows and no settings of its own.
#import <UIKit/UIKit.h>

@class SGModSection;

NSArray<SGModSection *> *SGPlacesSections(void);
