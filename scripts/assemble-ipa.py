#!/usr/bin/env python3
"""Puts Vesper's newest parts into a Spotify IPA that scripts/pipeline.sh built before, without a Mac: the Live
Activity and home screen widget extension the keeper built (harness/ci.sh keeps it on the harness-shots branch), a
release's spotifyglass.dylib or its placeholder, and Vesper's app icon and name.

    python scripts/assemble-ipa.py --ipa <your built IPA> --appex <SpotifyGlassLiveActivity.appex.zip>
                                   (--tweaks-folder <spotifyglass-placeholder.dylib> | --inside <spotifyglass.dylib>)
                                   [--name Vesper] -o <out.ipa>

Vesper must be loaded once. Say where it runs from:
  --tweaks-folder  LiveContainer loads Vesper (TaurusX.dylib) from its Tweaks folder, so the app carries only the
                   release's spotifyglass-placeholder.dylib, which keeps the app's reference to spotifyglass.dylib
                   satisfied and does nothing. Two real copies, one in the app and one in Tweaks, hook every screen
                   twice and freeze Spotify at launch (0.62.0.17's IPA did this on the owner's phone, 16 Dec 2026).
  --inside         Spotify is signed and installed by itself (Feather, SideStore, AltStore), with no Tweaks folder:
                   the release's spotifyglass.dylib goes in the app.
The IPA's own spotifyglass.dylib is never kept as it is: an IPA pipeline.sh built may carry a real, older copy.

The IPA is yours to supply, as for pipeline.sh: nothing of Spotify's is in the repo or on GitHub. It must be one
pipeline.sh made (Frameworks/SpotifyGlassAppGroups.dylib in it), since the widget reads what the app writes through
that library. The result is not signed: Feather, SideStore, AltStore or your own certificate signs it when it is
installed. The widget needs Spotify installed that way: LiveContainer cannot run an app's extensions.

The icon is drawn flat from icons/Vesper.icon (scripts/identity/icon_png.py) and named in Info.plist as files, so iOS
and LiveContainer both find it without an asset catalog; Spotify's own icon stays in Assets.car, unused.
"""
import argparse
import os
import plistlib
import re
import subprocess
import sys
import tempfile
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'scripts', 'identity'))
import icon_png  # noqa: E402

EXT = 'SpotifyGlassLiveActivity.appex'
GROUPS = '@rpath/SpotifyGlassAppGroups.dylib'


def new_info(name, mode):
    info = zipfile.ZipInfo(name, date_time=(2026, 12, 16, 0, 0, 0))
    info.external_attr = (0o100000 | mode) << 16
    info.compress_type = zipfile.ZIP_DEFLATED
    info.create_system = 3
    return info


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--ipa', required=True)
    ap.add_argument('--appex', required=True, help='SpotifyGlassLiveActivity.appex.zip from harness-shots parts/<commit>/')
    where = ap.add_mutually_exclusive_group(required=True)
    where.add_argument('--tweaks-folder', metavar='PLACEHOLDER',
                       help="a release's spotifyglass-placeholder.dylib: Vesper runs from LiveContainer's Tweaks folder")
    where.add_argument('--inside', metavar='DYLIB', help="a release's spotifyglass.dylib: Vesper runs from the app")
    ap.add_argument('--name', default='Vesper', help='the name under the icon (default Vesper)')
    ap.add_argument('-o', '--out', required=True)
    args = ap.parse_args()

    src = zipfile.ZipFile(args.ipa)
    names = src.namelist()
    app = next(m.group(0) for n in names for m in [re.match(r'^Payload/[^/]+\.app/', n)] if m)
    if f'{app}Frameworks/SpotifyGlassAppGroups.dylib' not in names:
        sys.exit('this IPA has no SpotifyGlassAppGroups.dylib: build it with scripts/pipeline.sh first')
    host = plistlib.loads(src.read(f'{app}Info.plist'))
    replaced = {}  # path in the IPA -> (bytes, mode)

    # The extension: the host's ids and versions, the App Groups library loaded, no stale signature.
    parts = zipfile.ZipFile(args.appex)
    with tempfile.TemporaryDirectory() as work:
        for info in parts.infolist():
            rel = info.filename
            if not rel.startswith(EXT + '/') or rel.endswith('/') or '/_CodeSignature/' in rel or '__MACOSX' in rel:
                continue
            data = parts.read(info)
            inner = rel[len(EXT) + 1:]
            mode = 0o755 if inner == 'SpotifyGlassLiveActivity' else 0o644
            if inner == 'Info.plist':
                plist = plistlib.loads(data)
                plist['CFBundleIdentifier'] = host['CFBundleIdentifier'] + '.liveactivity'
                plist['CFBundleShortVersionString'] = host['CFBundleShortVersionString']
                plist['CFBundleVersion'] = host['CFBundleVersion']
                data = plistlib.dumps(plist, fmt=plistlib.FMT_BINARY)
            elif inner == 'SpotifyGlassLiveActivity':
                path = os.path.join(work, 'bin')
                open(path, 'wb').write(data)
                subprocess.run([sys.executable, os.path.join(ROOT, 'scripts', 'insert-dylib.py'), path, GROUPS], check=True)
                data = open(path, 'rb').read()
            replaced[f'{app}PlugIns/{EXT}/{inner}'] = (data, mode)
    if f'{app}PlugIns/{EXT}/SpotifyGlassLiveActivity' not in replaced:
        sys.exit(f'{args.appex} has no {EXT}/SpotifyGlassLiveActivity')

    # Vesper, once: the real library in the app, or the placeholder when the Tweaks folder carries it. A placeholder is
    # a few kilobytes and Vesper megabytes, so a file passed in the wrong place is caught here, not at launch.
    dylib = open(args.tweaks_folder or args.inside, 'rb').read()
    placeholder = len(dylib) < 512 * 1024
    if args.tweaks_folder and not placeholder:
        sys.exit(f'{args.tweaks_folder} is {len(dylib) // 1024} KB, Vesper itself: --tweaks-folder takes the release\'s '
                 'spotifyglass-placeholder.dylib, or the app and the Tweaks folder both load Vesper')
    if args.inside and placeholder:
        sys.exit(f'{args.inside} is {len(dylib) // 1024} KB, the placeholder: --inside takes the release\'s spotifyglass.dylib')
    replaced[f'{app}Frameworks/spotifyglass.dylib'] = (dylib, 0o755)

    # The icon, as files: the iPhone's and the iPad's sizes.
    with tempfile.TemporaryDirectory() as work:
        for path in icon_png.write_all(work):
            name = os.path.basename(path)
            if name != 'VesperIcon-1024.png':
                replaced[f'{app}{name}'] = (open(path, 'rb').read(), 0o644)
    icons = host.get('CFBundleIcons', {})
    icons['CFBundlePrimaryIcon'] = {'CFBundleIconFiles': ['VesperIcon60x60']}
    host['CFBundleIcons'] = icons
    ipad = host.get('CFBundleIcons~ipad', {})
    ipad['CFBundlePrimaryIcon'] = {'CFBundleIconFiles': ['VesperIcon60x60', 'VesperIcon76x76', 'VesperIcon83.5x83.5']}
    host['CFBundleIcons~ipad'] = ipad
    if args.name:
        host['CFBundleDisplayName'] = args.name
    replaced[f'{app}Info.plist'] = (plistlib.dumps(host, fmt=plistlib.FMT_BINARY), 0o644)

    stale = (f'{app}PlugIns/{EXT}/',)
    with zipfile.ZipFile(args.out, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as out:
        for info in src.infolist():
            if info.filename in replaced or (info.filename.startswith(stale) and not info.filename.endswith('/')):
                continue
            out.writestr(info, src.read(info))
        for name in sorted(replaced):
            data, mode = replaced[name]
            out.writestr(new_info(name, mode), data)

    print(f'wrote {args.out}: Spotify {host["CFBundleShortVersionString"]} as "{args.name}", widget extension '
          f'{len([n for n in replaced if "/PlugIns/" in n])} files, '
          f'{"the placeholder in the app, Vesper from the Tweaks folder" if args.tweaks_folder else "Vesper in the app"}, '
          'Vesper icon')


if __name__ == '__main__':
    main()
