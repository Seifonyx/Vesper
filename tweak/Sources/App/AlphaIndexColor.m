// The alphabet index's letters: in the redesign a quiet white (Vesper's colour marks only what is on, chosen or
// playing); in the native look its accent (Spotify's green until one is chosen). Defined here because only App knows both looks.
#import "Core/SGCore.h"
#import "Shared/AlphaIndex/AlphaIndex.h"
#import "Native/Appearance/Appearance.h"
#import "Redesigned/Kit/SGRTokens.h"

UIColor *SGAlphaIndexColor(void) {
    // The redesign's letters are a quiet white: Vesper's colour marks only what is on, chosen or playing.
    if (SGRedesignedUI()) return SGRSecondary();
    return SGAccentColor() ?: [UIColor colorWithRed:0x1E / 255.0 green:0xD7 / 255.0 blue:0x60 / 255.0 alpha:1];
}
