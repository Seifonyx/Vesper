#!/usr/bin/env python3
"""Which harnesses a change needs (17 December 2026: the owner asked that a test branch run only the tests for what
changed). Every harness is a folder with the code it builds named in its build.sh (or run.sh) and its own sources'
imports; from those this works out, for each harness, the files of the repository it depends on: the tweak's sources it
compiles, the headers they and its own files import (followed through every import), and folders a build names
(vendor/audio). A harness runs when a file it depends on changed, or a file in its own folder.

    python3 harness/select.py --changed changed.txt [--always "updatesheet relaunch"] name name:scenario ...

prints the names (with their scenarios) to run, in the order given, on one line. Every one is printed when a change
reaches all of them: the scripts that build and run them (RUNS_ALL) or the workflows that call those. perf and perfbase are
a pair, compared with each other: either brings the other.
"""
import argparse
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
SOURCES = os.path.join(ROOT, 'tweak', 'Sources')
HARNESS = os.path.join(ROOT, 'harness')
# The folders build_app (harness/common.sh) gives clang with -I, and so every harness's imports are looked for in.
INCLUDES = [SOURCES] + [os.path.join(SOURCES, d) for d in ('Redesigned/Player', 'Redesigned/Kit', 'App/About')]
CODE = ('.m', '.x', '.xm', '.h', '.mm', '.c', '.swift', '.metal')
IMPORT = re.compile(r'#\s*(?:import|include)\s+"([^"]+)"')
PATHLIKE = re.compile(r'[A-Za-z0-9_$.{}/-]*[A-Za-z0-9_]/[A-Za-z0-9_+./-]+|[A-Za-z0-9_+-]+\.(?:m|x|xm|h|mm|c|swift|metal)\b')


def rel(path):
    return os.path.relpath(os.path.abspath(path), ROOT).replace(os.sep, '/')


_by_name = None


def by_name(name):
    """A header found by its name alone, when exactly one file in the tweak's sources has it."""
    global _by_name
    if _by_name is None:
        _by_name = {}
        for folder, _, files in os.walk(SOURCES):
            for f in files:
                _by_name.setdefault(f, []).append(os.path.join(folder, f))
    found = _by_name.get(os.path.basename(name), [])
    return found[0] if len(found) == 1 else None


def resolve(name, here, extra):
    for base in [here] + extra + INCLUDES + [ROOT]:
        candidate = os.path.normpath(os.path.join(base, name))
        if os.path.isfile(candidate):
            return candidate
    return by_name(name)


def imports_of(path, extra, seen):
    """path and everything it imports, followed through, as absolute paths."""
    if path in seen:
        return
    seen.add(path)
    if not path.endswith(CODE):
        return
    try:
        text = open(path, encoding='utf-8', errors='replace').read()
    except OSError:
        return
    for name in IMPORT.findall(text):
        found = resolve(name, os.path.dirname(path), extra)
        if found:
            imports_of(found, extra, seen)


def depends(harness):
    """(files, folders) of the repository the harness depends on, relative to the repository."""
    folder = os.path.join(HARNESS, harness)
    scripts = [os.path.join(folder, f) for f in ('build.sh', 'run.sh') if os.path.isfile(os.path.join(folder, f))]
    own = [os.path.join(dirpath, f) for dirpath, dirs, files in os.walk(folder)
           for f in files if f.endswith(CODE) and '/build' not in dirpath.replace(os.sep, '/') + '/']
    extra = [os.path.join(SOURCES, d) for s in scripts
             for d in re.findall(r'-I"?\$SRC/([A-Za-z0-9_/]+)', open(s, encoding='utf-8', errors='replace').read())]
    files, folders = set(), set()
    roots = set(own)
    for script in scripts:
        roots.add(script)
        text = open(script, encoding='utf-8', errors='replace').read()
        for token in PATHLIKE.findall(text):
            token = re.sub(r'^\$\{?(SRC|HERE)\}?/?', '', token).strip('"\'')
            if not token or '$' in token or token.startswith('-'):
                continue
            for base in (SOURCES, folder, ROOT):
                candidate = os.path.normpath(os.path.join(base, token))
                if os.path.isfile(candidate):
                    roots.add(candidate)
                    break
                if os.path.isdir(candidate) and candidate not in (SOURCES, ROOT, HARNESS, folder) \
                        and candidate.startswith(ROOT + os.sep) and not candidate.startswith(SOURCES + os.sep + 'Headers'):
                    folders.add(rel(candidate) + '/')
                    break
    seen = set()
    for path in roots:
        imports_of(path, extra, seen)
    files = {rel(p) for p in seen}
    folders.add(rel(folder) + '/')
    return files, folders


# What builds or runs every harness. Not keeper.sh, package.sh or publish.sh: they build, test or publish nothing a
# harness checks.
RUNS_ALL = {'harness/common.sh', 'harness/test.sh', 'harness/ci.sh', 'harness/sim.sh', 'harness/select.py',
            '.github/workflows/build-tweak.yml', '.github/workflows/keeper.yml'}


def reaches_all(path):
    return path in RUNS_ALL


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--changed', required=True, help='a file with one changed path a line')
    parser.add_argument('--always', default='', help='names run whatever changed')
    parser.add_argument('--why', action='store_true', help='say on stderr why each runs')
    parser.add_argument('runs', nargs='*')
    args = parser.parse_args()
    changed = [line.strip() for line in open(args.changed, encoding='utf-8') if line.strip()]
    if any(reaches_all(p) for p in changed):
        print(' '.join(args.runs))
        if args.why:
            print('all: ' + ', '.join(p for p in changed if reaches_all(p)), file=sys.stderr)
        return
    always = set(args.always.split())
    chosen = {}
    for run in args.runs:
        harness = run.split(':')[0]
        if harness in chosen:
            continue
        if harness in always:
            chosen[harness] = 'always'
            continue
        files, folders = depends(harness)
        hit = next((p for p in changed if p in files or any(p.startswith(f) for f in folders)), None)
        if hit:
            chosen[harness] = hit
    if 'perf' in chosen or 'perfbase' in chosen:
        for pair in ('perf', 'perfbase'):
            chosen.setdefault(pair, 'its pair')
    if args.why:
        for harness, why in chosen.items():
            print(f'{harness}: {why}', file=sys.stderr)
    print(' '.join(run for run in args.runs if run.split(':')[0] in chosen))


if __name__ == '__main__':
    main()
