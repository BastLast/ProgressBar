#!/usr/bin/env python3
"""Gives the texts of the workshop to the Android game: python3 scripts/workshop-texts.py

They are written once for both games, in ios/scripts/texts.json: those whose name starts with w_ or word_. Each language
becomes one file, app/src/main/res/raw*/workshop.txt, a line per text. Not strings of Android: most are looked for by
the name of what they tell, some of which hold dots (w_sign_sun.max), and a file is packed four times smaller.

To be run again whenever one of them changes; the CI checks that it was.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / 'app/src/main/res'
# The languages Android spells its own way, English being that of who has none of the others
FOLDERS = {'en': 'raw', 'id': 'raw-in', 'zh-Hans': 'raw-zh'}


def main():
    texts = {key: given for key, given in json.loads((ROOT / 'ios/scripts/texts.json').read_text(encoding='utf8')).items() if re.match('w_|word_', key)}
    languages = sorted({code for given in texts.values() for code in given})
    for code in languages:
        folder = RES / FOLDERS.get(code, f'raw-{code}')
        if not (RES / folder.name.replace('raw', 'values') / 'strings.xml').exists():
            sys.exit(f'{code}: the game does not speak it')
        lines = []
        for key, given in sorted(texts.items()):
            # A language that lacks a text reads it in English
            text = given.get(code, given['en'])
            # A text to be filled in is another thing for Kotlin
            text = re.sub(r'%(\d+\$)?@', lambda found: f'%{found[1] or ""}s', text)
            lines.append(f'{key}=' + text.replace('\\', '\\\\').replace('\n', '\\n'))
        folder.mkdir(exist_ok=True)
        (folder / 'workshop.txt').write_text('\n'.join(lines) + '\n', encoding='utf8')
    print(f'{len(languages)} languages, {len(texts)} texts')


if __name__ == '__main__':
    main()
