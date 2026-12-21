#!/usr/bin/env python3
# The words' check, run before every build (project.yml) and by hand: python3 scripts/check-words.py.
# - every <lang>.lproj/Localizable.strings in Sources/SendCore reads as a strings file;
# - every language has every key of Russian, the source (but SOURCE_ONLY's), and no other;
# - a key's %@ and %% are the same in every language;
# - every tr("key", …) in Sources has its key in Russian, with as many values as the key's %@; every Russian key is used.
# SPDX-License-Identifier: GPL-3.0-or-later
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORDS = os.path.join(ROOT, "Sources", "SendCore")
SOURCE = "ru"

# Words that exist only in Russian so far: other languages may leave them out (the phone then shows Russian).
SOURCE_ONLY = {
    "asset.fps", "asset.megapixels", "asset.photo-kind", "controller.back-10", "controller.pause",
    "controller.photo", "controller.seconds", "controller.slideshow", "design.ms", "design.ms-none", "ext.sealed",
    "ext.start", "gallery.section-show", "gallery.tab", "pair.code-label", "settings.audio", "settings.codecs",
    "settings.done",
}


def table(lang):
    path = os.path.join(WORDS, f"{lang}.lproj", "Localizable.strings")
    out = subprocess.run(["plutil", "-convert", "json", "-o", "-", path], capture_output=True, text=True)
    if out.returncode != 0:
        sys.exit(f"{path}: {out.stderr.strip() or out.stdout.strip()}")
    return json.loads(out.stdout)


def specifiers(text):
    return re.findall(r"%(?:\d+\$)?[@%dfs]|%", text)


def values_after(code, at):
    """How many values follow the key in the call whose key ends at `at`: commas outside brackets and strings."""
    depth, count, i, quote = 0, 0, at, False
    while i < len(code):
        c = code[i]
        if quote:
            if c == "\\":
                i += 1
            elif c == '"':
                quote = False
        elif c == '"':
            quote = True
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                return count
            depth -= 1
        elif c == "," and depth == 0:
            count += 1
        i += 1
    return count


def calls_in_code():
    """Each tr("key", …) of the code: (where, key, how many values)."""
    calls = []
    for folder, _, files in os.walk(os.path.join(ROOT, "Sources")):
        for name in files:
            if name.endswith(".swift") and name != "Words.swift":
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8") as f:
                    code = f.read()
                for m in re.finditer(r'(?<![\w.])tr\("([^"]+)"', code):
                    line = code.count("\n", 0, m.start()) + 1
                    calls.append((f"{os.path.relpath(path, ROOT)}:{line}", m.group(1), values_after(code, m.end())))
    return calls


def main():
    langs = sorted(d[: -len(".lproj")] for d in os.listdir(WORDS) if d.endswith(".lproj"))
    if SOURCE not in langs:
        sys.exit(f"no {SOURCE}.lproj in {WORDS}")
    source = table(SOURCE)
    errors = []
    for lang in langs:
        if lang == SOURCE:
            continue
        words = table(lang)
        for key in sorted(set(source) - set(words) - SOURCE_ONLY):
            errors.append(f"{lang}: no {key}")
        for key in sorted(set(words) - set(source)):
            errors.append(f"{lang}: {key} is not in {SOURCE}")
        for key in sorted(set(words) & set(source)):
            if specifiers(words[key]) != specifiers(source[key]):
                errors.append(f"{lang}: {key} has {specifiers(words[key])}, {SOURCE} {specifiers(source[key])}")
    calls = calls_in_code()
    used = {key for _, key, _ in calls}
    for where, key, values in calls:
        if key not in source:
            errors.append(f"{where}: tr(\"{key}\") is not in {SOURCE}")
        elif values != specifiers(source[key]).count("%@"):
            errors.append(f"{where}: tr(\"{key}\") gives {values} values, {SOURCE} has {source[key]!r}")
    for key in sorted(set(source) - used):
        errors.append(f"{SOURCE}: {key} is not used in the code")
    for key in sorted(SOURCE_ONLY - set(source)):
        errors.append(f"SOURCE_ONLY: {key} is not in {SOURCE}")
    for line in errors:
        print(f"error: words: {line}")
    if errors:
        sys.exit(1)
    print(f"words: {', '.join(langs)}, {len(source)} keys, {len(calls)} calls")


main()
