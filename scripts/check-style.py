#!/usr/bin/env python3
"""Keeps Vesper one design (approved by the owner, 26 December 2026). Run from tweak/Makefile before every build.

In the files that draw Vesper's own pages and pop-ups it stops a build that brings
  - a colour of its own (colorWithRed:, a system colour, SGGreen) in place of the ones in Settings/SGSheetStyle.h,
  - a text size outside the set below (titles take SGDisplayFont and its sizes),
  - a corner of its own on a card, a field or a pop-up (SGCornerCard, SGCornerField, SGCornerSheet; up to 10 is a dot,
    a bar or a small picture),
  - a switch that hides something under a plain name (SGHideRow is for "Hide ..."; SGShowRow for the thing itself),
  - a note under a card longer than a line or two (LONGEST characters),
and in every file, words people see that are spelt the American way, name the old project, or Are Written Like This.

    python3 scripts/check-style.py [path to tweak/Sources]
A line that has a reason to differ says so at its end: // style: why
"""
import io, os, re, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tweak', 'Sources')
SIZES = {'11', '12', '13', '15', '16', '17'}

# The files of pages and pop-ups; the parts drawn on Spotify's own screens follow the playing song's colours instead.
PAGES = re.compile(r'^(Settings/|App/(?!TestRunner/|AlphaIndexColor)|Shared/.*(Settings|Pages?|Sheet|Editor|Teach)\.[mx]$|'
                   r'Redesigned/.*(Settings|Sheet|LibraryPage)\.[mx]$)')
# Where the set itself is made, and pictures drawn in colour.
MAKERS = {'Settings/SGSheetStyle.m', 'Settings/SGPageStyle.m', 'Settings/SGVesperArt.m', 'Settings/SGPreview.m'}
COLOUR = re.compile(r'UIColor colorWithRed:|\bsystem(?:Green|Blue|Red|Orange|Yellow|Pink|Purple|Teal|Indigo|Gray)Color\b|SGGreen\(\)')
SIZE = re.compile(r'ystemFontOfSize:(\d+(?:\.\d+)?)\b')
CORNER = re.compile(r'cornerRadius\s*=\s*(\d+(?:\.\d+)?)\s*;')

AMERICAN = re.compile(r'\b(colou?rs?(?<!colour)(?<!colours)|colored|colorful|centered|centering|behaviou?r(?<!behaviour)|customiz\w*|optimiz\w*|'
                      r'romaniz\w*|visualiz\w*|license(?!d)s?|catalogs?|gray(?:ed)?|favorites?|recogniz\w*|organiz\w*|personaliz\w*|'
                      r'analyz\w*|minimiz\w*|equalizer|canceled|Control Center)\b', re.I)
PROJECT = re.compile(r'\bTaurus\b|\bthe mod\b|\bMod Settings\b')
# Names keep their capitals; anything else reads as a sentence does.
NAMES = re.compile(r"Apple Music|Apple Intelligence|Music Haptics|Liquid Glass|Live Activity|Lock Screen|Low Data Mode|Low Power Mode|Low Data|"
                   r"Low Power|Spicy Lyrics|Liked Songs|Your Library|Library Pro|Dynamic Island|Home Screen|Control Centre|Local Files|Local Jam|"
                   r"Web Jam|Browser Player|Audio Lab|3D Themes|Local Network|Open Settings|Settings|Vesper|Spotify|Jam|Home|Library|Files|Photos|"
                   r"Canvas|Ambient|Soulseek|LiveContainer|GitHub|Discord|Genius|Sing|Podcasts|Artists|Albums|Merch|Events|Follow|Premium|"
                   r"Motion|Fitness|Bluetooth|AutoEq|GraphicEQ|Liveprog|EeveeSpotify|YouTube Music|Deezer|Pixie Download Manager|Glongq|Recents|"
                   r"Reduce Motion|Wi-Fi|AirPods|Your Episodes|New Releases|Made For You|Sensitivity|Lyrics|Colourful|Font & icons|Name and Artist|Update|Reset|Clear|Cancel|Host|Station|LRC|iOS|iPhone")
CAPITALS = re.compile(r"^[A-Z][a-z']+(?: (?:a|an|the|to|of|in|on|for|and|your))? [A-Z][a-z']+")
# Words made to match something of Spotify's or a service's, names of people, songs and themes, and text for the log.
SKIP_FILES = re.compile(r'^(Shared/(Concerts/ConcertsStrings|LiveActivity/SGLiveActivityPreview|Themes3D/SGTheme3DOverlay|Fonts/|Jam/(WebJam|WebJamWeb|LocalJam)\.|'
                        r'WebPlayer/|AudioEffects/AudioEffectsSettings|AudioEffects/SGDSP|Navigation/KeyCommands|Haptics/(MusicHaptics|SystemMusicHaptics)\.x)|'
                        r'App/About/(Licenses|AboutSettings)|App/TestRunner/|Diagnostics/|'
                        r'Redesigned/(ContextMenu/|Player/(SGROptionsGroups|QueueLook|PlayerHeader|PlayerMenu|Shaders/SGRShaders)|Kit/|Lyrics/(SGRKaraokeView|SGRSingControl))|'
                        r'Native/Album/)')
LONGEST = 150
HIDES = re.compile(r'SGHideRow\(@"(?!Hide )|SGShow(?:Row|n)\((?:SG\w+\()?@"Hide |Section\(@"Hide ')
# A literal with the ones that go on from it on the next lines.
WHOLE = re.compile(r'@"((?:\\.|[^"\\\n])*)"((?:\s*@?"(?:\\.|[^"\\\n])*")*)')
STRING = re.compile(r'@"((?:\\.|[^"\\\n])*)"')

found = []

def tell(path, number, what, line):
    found.append('%s:%d: %s\n    %s' % (path, number, what, line.strip()[:160]))

for folder, _, names in os.walk(ROOT):
    for name in sorted(names):
        if not name.endswith(('.m', '.x')):
            continue
        path = os.path.relpath(os.path.join(folder, name), ROOT).replace(os.sep, '/')
        page = bool(PAGES.match(path)) and path not in MAKERS
        with io.open(os.path.join(folder, name), encoding='utf-8') as handle:
            lines = handle.read().split('\n')
        if page and not SKIP_FILES.match(path):
            text = '\n'.join(lines)
            for match in WHOLE.finditer(text):
                said = match.group(1) + ''.join(re.findall(r'"((?:\\.|[^"\\\n])*)"', match.group(2)))
                if len(said) > LONGEST and '\\n' not in said and '. ' in said and 'Icons: ' not in said:
                    number = text.count('\n', 0, match.start()) + 1
                    tell(path, number, '%d characters: a note is a line or two (%d at most)' % (len(said), LONGEST), said)
        for number, line in enumerate(lines, 1):
            bare = line.strip()
            if bare.startswith(('//', '*', '/*', '#import')) or '// style:' in line:
                continue
            if HIDES.search(line):
                tell(path, number, 'on shows it, off hides it: name the thing and use SGShowRow', line)
            if page:
                code = STRING.sub('@""', line).split('//')[0]
                if COLOUR.search(code):
                    tell(path, number, 'a colour of its own (use Settings/SGSheetStyle.h)', line)
                for size in SIZE.findall(code):
                    if size not in SIZES:
                        tell(path, number, 'text of %s pt (use %s, or SGDisplayFont for a title)' % (size, ', '.join(sorted(SIZES, key=int))), line)
                for corner in CORNER.findall(code):
                    if float(corner) > 10:
                        tell(path, number, 'a corner of %s (use SGCornerCard, SGCornerField or SGCornerSheet)' % corner, line)
            if SKIP_FILES.match(path) or 'SGLog(' in line or 'accessibilityIdentifier' in line or 'NSClassFromString' in line:
                continue
            for text in STRING.findall(line):
                if ' ' not in text and not (page and text[:1].isupper()):
                    continue
                if AMERICAN.search(text) and '#' not in text and '{' not in text:
                    tell(path, number, 'American spelling: "%s"' % text[:90], line)
                if PROJECT.search(text):
                    tell(path, number, 'names the old project: "%s"' % text[:90], line)
                if page and len(text) < 60 and CAPITALS.search(NAMES.sub('x', text)):
                    tell(path, number, 'Capitals Like This: "%s"' % text[:90], line)

if found:
    sys.stderr.write('style: %d to put right (scripts/check-style.py says why):\n' % len(found) + '\n'.join(found) + '\n')
    sys.exit(1)
