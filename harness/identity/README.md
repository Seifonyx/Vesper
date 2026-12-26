# identity

Vesper's identity across the app (0.62.0.15), with the real code, read back from what is drawn:

- the launch moment (`App/LaunchMark.m`): a black cover with the mark drawing itself over the first key window, kept
  on top of what Spotify adds, never taking a touch, gone within a second and a half;
- the mark in loading pictures (`Redesigned/Kit/SGRLoadingMark.x`): Encore's placeholder graphite, its glyph gone,
  the faint mark in its middle; none in a box under 28 pt;
- the save check (`Redesigned/Kit/SGRSaveCheck.m`): a brushed tick in its tint, centred, the short leg heavier,
  drawing itself;
- Vesper's words (`Redesigned/Kit/SGRWords.x`): Spotify's offline heading and line said Vesper's way, the unplugged
  pixel player above, Spotify's picture stepping aside, other text untouched;
- the share sign (`Settings/SGVesperArt.m` `SGVesperSigned`): the mark and "Vesper" in the lower right corner only;
- the two-beat vibrations (`Shared/Haptics/SGFeedback.m`): save soft then firm, skip two light ticks;
- one icon set (`Redesigned/Kit/SGRControlSymbols.m`): Spotify's buttons by word or identifier to system symbols;
- the one empty page (`SGVesperShowEmpty`): the mark, the title and a line, gone once the list fills;
- figures that keep still (`Redesigned/Kit/SGRTabular.m`): a time or count keeps its width as its digits change.

The screen is kept. Logs `identity checks: n of 9 right -- PASS`.
