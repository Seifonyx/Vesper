// Boost: Spotify's sound made louder, up to SGBoostMaximumDB, without clipping (SGBoostDSP.h). The amount is a
// slider in Vesper's settings and changes as it is dragged, no restart. Either look.
#import <Foundation/Foundation.h>

#define SGKeyBoost @"spotifyglass.boost"   // decibels, 0 = off

double SGBoostGainDB(void);
void SGBoostSetGainDB(double decibels);
// Whether Spotify's sound can be reached in this install (main thread).
BOOL SGBoostReachable(void);
