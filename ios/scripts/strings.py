#!/usr/bin/env python3
"""Turns the texts of the Android game into those of the iPhone one: python3 ios/scripts/strings.py

Reads the texts of app/src/main/res/values*/ and app/src/play/res/values*/ (FILES below) and ios/scripts/texts.json, and writes one
Localizable.strings per language. To be run again whenever either changes. A text of texts.json wins over
that of Android in the languages it is given in; the others keep that of Android, or English if there is none.
"""
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

IOS = Path(__file__).resolve().parent.parent
ANDROID = IOS.parent / 'app/src/main/res'
# The stars and the world ranking, which the Android game only has on Google Play
PLAY = IOS.parent / 'app/src/play/res'
FILES = ('strings.xml', 'hints.xml', 'tokens.xml', 'scenes.xml', 'run.xml', 'hard.xml', 'share.xml', 'shop.xml')
# What only the Android game says: nobody played before on an iPhone, neither the flashlight nor the airplane mode
# can be read there, and Apple only lets its own words ask for stars
LEFT_OUT = {'ask_stars', 'start_over', 'start_over_title', 'start_over_go', 'scene30', 'scene30_air', 'scene69', 'hint_30_1', 'hint_30_2', 'hint_69_1', 'hint_69_2'}
# The languages Android spells its own way
CODES = {'in': 'id', 'zh': 'zh-Hans'}


def clean(text):
    """The text an Android resource stands for."""
    text = re.sub(r'\s+', ' ', text or '').strip()
    if len(text) > 1 and text[0] == text[-1] == '"':
        text = text[1:-1]
    text = re.sub(r'\\u([0-9a-fA-F]{4})', lambda code: chr(int(code[1], 16)), text)
    # A text to be filled in is another thing for Swift
    text = re.sub(r'%(\d+\$)s', r'%\1@', text)
    return re.sub(r'\\(.)', lambda escaped: '\n' if escaped[1] == 'n' else escaped[1], text)


def read(folder):
    """Every text of a language, the clues being named hint_<id>_<rank>."""
    texts = {}
    for file in (place / file for place in (folder, PLAY / folder.name) for file in FILES):
        if not file.exists():
            continue
        for entry in ET.parse(file).getroot():
            name = entry.get('name')
            if entry.tag == 'string':
                texts[name] = clean(''.join(entry.itertext()))
            elif entry.tag == 'string-array':
                items = [clean(''.join(item.itertext())) for item in entry]
                id = re.fullmatch(r'hints_(\d+)', name)
                if id:
                    texts.update({f'hint_{id[1]}_{rank}': item for rank, item in enumerate(items, 1)})
    return {name: text for name, text in texts.items() if name not in LEFT_OUT}


def quote(text):
    return '"' + text.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def main():
    own = {key: texts for key, texts in json.loads((IOS / 'scripts/texts.json').read_text()).items() if key[0] != '_'}
    english = read(ANDROID / 'values') | {key: texts['en'] for key, texts in own.items()}
    folders = [ANDROID / 'values'] + sorted(folder for folder in ANDROID.glob('values-*') if (folder / 'strings.xml').exists())
    missing = {}
    for folder in folders:
        android = folder.name.partition('-')[2] or 'en'
        code = CODES.get(android, android)
        texts = read(folder)
        texts.update({key: given[code] for key, given in own.items() if code in given})
        lost = sorted(set(english) - set(texts))
        if lost:
            missing[code] = lost
        lines = ['/* Written by ios/scripts/strings.py: do not edit */']
        lines += [f'{quote(key)} = {quote(texts.get(key, english[key]))};' for key in sorted(english)]
        target = IOS / f'ProgressBar/Resources/{code}.lproj/Localizable.strings'
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text('\n'.join(lines) + '\n')
        # What iOS itself shows when it asks for a permission
        (target.parent / 'InfoPlist.strings').write_text(f'{lines[0]}\nNSPhotoLibraryAddUsageDescription = {quote(texts.get("save_picture", english["save_picture"]))};\n')
    print(f'{len(folders)} languages, {len(english)} texts')
    for code, lost in missing.items():
        print(f'{code}: {len(lost)} still in English' + (f' ({", ".join(lost)})' if '-v' in sys.argv else ''))


if __name__ == '__main__':
    main()
