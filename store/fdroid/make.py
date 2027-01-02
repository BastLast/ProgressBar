#!/usr/bin/env python3
"""Makes what the game of F-Droid needs out of what the stores already have: python3 store/fdroid/make.py

  fastlane/metadata/android/      the listing F-Droid shows, from store/*/fiche.txt, nouveautes.txt and the images
  app/src/fdroid/res/             the names, texts and drawings of the achievements, from store/succes

To be run again whenever one of these or the version changes; the CI checks that it was.
"""
import itertools, pathlib, re, shutil, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
STORE = ROOT / 'store'
LISTING = ROOT / 'fastlane/metadata/android'
RES = ROOT / 'app/src/fdroid/res'
sys.path.insert(0, str(STORE / 'succes'))
sys.dont_write_bytecode = True
import make as succes

# The languages Android spells its own way, English being that of who has none of the others
FOLDERS = {'en-US': 'values', 'id': 'values-in'}
# What the images are called in store/, French having names of its own
SCREENSHOTS, FEATURE = {'fr-FR': 'capture'}, {'fr-FR': 'presentation'}


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding='utf8')


def copy(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)


# What the game of F-Droid has nothing of, in the words of every language: Google, and the codes that swap levels,
# which wait for a page of their own (app/src/fdroid/SHARING.md)
LACKS = re.compile('google|play store|play games|code|código|codice|kod|код|コード|코드|代码', re.I)


def without_lacks(line):
    """A line up to the sentence that goes on about one of these."""
    kept = list(itertools.takewhile(lambda sentence: not LACKS.search(sentence), re.split(r'(?<=\. )|(?<=。)', line)))
    return line if not LACKS.search(line) else ''.join(kept).rstrip(' .。')


def listing(code):
    for file in sorted(STORE.glob('*/fiche.txt')):
        language = file.parent.name
        title, short, full = (part.strip() for part in file.read_text(encoding='utf8').split('\n---\n'))
        news = (file.parent / 'nouveautes.txt').read_text(encoding='utf8').strip()
        full, news = ('\n'.join(map(without_lacks, text.splitlines())) for text in (full, news))
        for text, most in ((title, 50), (short, 80), (full, 4000), (news, 500)):
            if not 0 < len(text) <= most:
                sys.exit(f'{language}: {len(text)} characters, {most} at most')
            if LACKS.search(text):
                sys.exit(f'{language}: this says something of Google or of codes, which the game of F-Droid has nothing of:\n{text}')
        for name, text in (('title', title), ('short_description', short), ('full_description', full), (f'changelogs/{code}', news)):
            write(LISTING / language / f'{name}.txt', text + '\n')
        images = LISTING / language / 'images'
        shutil.rmtree(images / 'phoneScreenshots', ignore_errors=True)
        for number in range(1, 7):
            copy(file.parent / f"{SCREENSHOTS.get(language, 'screenshot')}-{number}.png", images / f'phoneScreenshots/{number}.png')
        copy(file.parent / f"{FEATURE.get(language, 'feature')}.png", images / 'featureGraphic.png')
    copy(ROOT / 'app/src/main/ic_launcher-web.png', LISTING / 'en-US/images/icon.png')


def achievements():
    """Lists in the order of the achievements of the game, which has to be that of store/succes."""
    code = (ROOT / 'app/src/main/java/com/bastlast/progressbar/Achievements.kt').read_text(encoding='utf8')
    game = [int(steps or 1) for steps in re.findall(r'^    [A-Z_]+(?:\((\d+)\))?,?$', code.split('enum class Achievement')[1].split('\n}')[0], re.M)]
    if game != [steps or 1 for _, steps, *_ in succes.ACHIEVEMENTS]:
        sys.exit('Achievements.kt and store/succes/make.py do not have the same achievements')

    def array(kind, name, items):
        return f'    <{kind} name="{name}">\n' + ''.join(f'        <item>{item}</item>\n' for item in items) + f'    </{kind}>\n'

    def escape(text):
        return text.replace('&', '&amp;').replace('<', '&lt;').replace("'", "\\'")

    for language, rows in succes.texts().items():
        folder = FOLDERS.get(language, 'values-' + language.partition('-')[0])
        write(RES / folder / 'trophies.xml', '<?xml version="1.0" encoding="utf-8"?>\n<!-- Written by store/fdroid/make.py: do not edit -->\n<resources>\n'
              + array('string-array', 'trophy_names', [escape(name) for name, _ in rows])
              + array('string-array', 'trophy_texts', [escape(text) for _, text in rows]) + '</resources>\n')
    names = ['trophy_' + icon.replace('-', '_') for icon, *_ in succes.ACHIEVEMENTS]
    for (icon, *_), name in zip(succes.ACHIEVEMENTS, names):
        copy(STORE / f'succes/icones/{icon}.png', RES / f'drawable-nodpi/{name}.png')
    write(RES / 'values/trophy_lists.xml', '<?xml version="1.0" encoding="utf-8"?>\n<!-- Written by store/fdroid/make.py: do not edit -->\n<resources>\n'
          + array('array', 'trophy_icons', [f'@drawable/{name}' for name in names])
          + array('integer-array', 'trophy_secrets', [int(hidden) for _, _, hidden, _ in succes.ACHIEVEMENTS]) + '</resources>\n')


if __name__ == '__main__':
    version = int(re.search(r'versionCode = (\d+)', (ROOT / 'app/build.gradle').read_text())[1])
    listing(version)
    achievements()
    print(f'the listing of version {version} in {len(list(LISTING.iterdir()))} languages, and {len(succes.ACHIEVEMENTS)} achievements')
