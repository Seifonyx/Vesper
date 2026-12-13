// One icon set (13 December 2026: the owner asked for SF Symbols in place of Spotify's glyphs on the redesign's
// pages): the system symbol drawn for one of Spotify's buttons, by its word (its accessibility label, matched from its
// start, case aside) or its identifier, in place of Spotify's own glyph; nil for a button not known here, which keeps
// Spotify's (and is said once in the log). Used by SGRActionRow.m's play capsule and mirrored buttons.
#import <Foundation/Foundation.h>

NSString *SGRSymbolForControl(NSString *word, NSString *identifier);
