#import <Foundation/Foundation.h>

// Points the program's own calls to a system function at `replacement` (the program: the app's executable, as
// NSBundle.mainBundle names it).
BOOL SGRebindImport(const char *symbol, void *replacement, void **original);
// The loaded image whose file is `executablePath` (the same file, by its real path), else the first program image:
// under LiveContainer the first program image is LiveContainer's own, and Spotify's is loaded after it as a library,
// so its calls to the audio output were never found (Audio Lab, Karaoke, Music Haptics and the Visualiser were left
// out on the owner's phone). -1 when there is neither.
int32_t SGRebindTargetImage(const char *executablePath);
