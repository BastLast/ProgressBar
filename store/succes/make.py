"""Makes the file the Play Console imports the achievements from: python3 store/succes/make.py
The names, points and drawings are here, the icons are drawn with Google Chrome (--csv keeps those already drawn).

Format: https://developer.android.com/games/pgs/integrate-achievements (no header, no comma in the texts, no folder).
Google writes the name of the last file in two ways: if the console refuses AchievementsIconsMappings.csv, --help-page
makes the zip with AchievementsIconMappings.csv, as in https://support.google.com/googleplay/android-developer/answer/2990418
"""
import os, struct, subprocess, sys, tempfile, zipfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
DEFAULT = 'en-US'
YELLOW, CORAL, BLUE, GREEN, VIOLET, ORANGE, PINK = '#FFD23F', '#FF6B5E', '#4CC9F0', '#7AE582', '#C49BFF', '#FF9F45', '#FF8FC7'
INK = '#0B0B0C'

# icon, steps (0: all at once), hidden, points
ACHIEVEMENTS = [
    ('first-drop', 0, False, 5), ('a-handful', 5, False, 5), ('on-the-rise', 10, False, 10), ('a-little-nudge', 0, False, 5),
    ('change-of-outfit', 3, False, 10), ('a-quarter-full', 25, False, 25), ('half-full', 50, False, 50), ('full-to-the-brim', 0, False, 150),
    ('no-safety-net', 0, False, 25), ('high-wire', 0, False, 60), ('against-the-clock', 0, False, 30), ('stubborn', 0, False, 30),
    ('rematch', 0, False, 25), ('practice-makes-perfect', 100, False, 20), ('just-for-fun', 10, False, 15),
    ('cool-head', 0, True, 15), ('steady-hand', 0, True, 20), ('purr', 0, True, 10), ('in-good-company', 0, True, 10),
]
# Those of the workshop, which only the iPhone game has: drawn here, and out of the file for Google until Android has it
WORKSHOP = [
    ('home-made', 0, False, 10), ('foreman', 5, False, 25), ('not-a-bar-in-sight', 0, False, 20), ('mad-scientist', 0, False, 30),
    ('own-trap', 0, True, 15), ('chain-reaction', 0, False, 25), ('your-turn', 0, False, 15), ('one-after-another', 0, False, 20),
    ('you-have-mail', 0, False, 10), ('special-delivery', 0, False, 15), ('good-audience', 10, False, 40),
]

# The drawings, on a square of 512 whose corners Android hides under a circle
LINE = f'fill="none" stroke="{INK}" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"'
def bar(full, y=256, x=86, w=340, h=64):
    inside = f'<rect x="{x}" y="{y - h / 2}" width="{max(h, w * full)}" height="{h}" rx="{h / 2}" fill="{INK}"/>' if full else ''
    return f'<rect x="{x}" y="{y - h / 2}" width="{w}" height="{h}" rx="{h / 2}" fill="{INK}" opacity=".2"/>{inside}'
def drop(x, y, s): return f'<path transform="translate({x} {y}) scale({s})" d="M0-60C26-24 42-4 42 22A42 42 0 0 1-42 22C-42-4-26-24 0-60Z" fill="{INK}"/>'
DRAWINGS = {
    'first-drop': (YELLOW, drop(256, 190, 1.5) + bar(.19, 344)),
    'a-handful': (CORAL, ''.join(f'<rect x="{116 + i * 60}" y="{t}" width="42" height="{b - t}" rx="21" fill="{INK}"/>' for i, (t, b) in enumerate([(210, 380), (150, 380), (126, 380), (150, 380), (236, 380)]))),
    'on-the-rise': (BLUE, bar(.3, 348, h=52) + bar(.55, 268, h=52) + bar(.85, 188, h=52)),
    'a-little-nudge': (GREEN, bar(.6, 372, h=52) + f'<path d="M192 164a64 64 0 1 1 96 56c-24 14-32 24-32 46" {LINE}/><circle cx="256" cy="312" r="15" fill="{INK}"/>'),
    'change-of-outfit': (VIOLET, ''.join(f'<g transform="rotate({r} 256 420)"><rect x="176" y="126" width="160" height="230" rx="30" fill="{c}" stroke="{INK}" stroke-width="18"/><rect x="204" y="232" width="104" height="22" rx="11" fill="{INK if c != INK else "#fff"}"/></g>' for r, c in [(-28, '#fff'), (28, YELLOW), (0, INK)])),
    'a-quarter-full': (ORANGE, bar(.25, 256, h=96)),
    'half-full': (PINK, bar(.5, 256, h=96) + f'<path d="M256 150v-44M256 362v44" {LINE}/>'),
    'full-to-the-brim': (YELLOW, bar(1, 270, h=96) + f'<path d="M256 172v-62M156 180l-34-52M356 180l34-52M256 368v40M170 362l-24 36M342 362l24 36" {LINE}/>'),
    'no-safety-net': (CORAL, f'<path d="M84 210H428" {LINE}/><circle cx="256" cy="152" r="46" fill="{INK}"/><path d="M130 330q126 90 252 0" {LINE} stroke-dasharray="2 44"/>'),
    'high-wire': (BLUE, f'<path d="M70 366L442 330" {LINE}/><path d="M112 214q144-56 288-28" {LINE}/><path d="M256 236v58l-26 52M256 294l30 44" {LINE}/><circle cx="256" cy="146" r="32" fill="{INK}"/>'),
    'against-the-clock': (GREEN, f'<circle cx="256" cy="280" r="126" {LINE}/><path d="M256 280V204M256 280l44 34M226 110h60M256 110v40M362 164l22-22" {LINE}/>'),
    'stubborn': (VIOLET, f'<rect x="292" y="112" width="60" height="288" rx="14" fill="{INK}"/><circle cx="196" cy="256" r="66" fill="{INK}"/><path d="M262 178l-16-34M270 334l-18 36M104 226H66M108 286H76" {LINE}/>'),
    'rematch': (ORANGE, f'<path d="M150 190a126 126 0 1 1-18 104" {LINE}/><path d="M146 116v78h78" {LINE}/>' + bar(.7, 264, 186, 140, 40)),
    'practice-makes-perfect': (PINK, bar(0, 350) + ''.join(f'<path transform="translate({x} {y})" d="M-26-26L26 26M26-26L-26 26" {LINE}/>' for x, y in [(150, 236), (256, 236), (362, 236), (203, 150), (309, 150)])),
    'just-for-fun': (YELLOW, f'<path d="M140 306a122 122 0 0 0 232 0" {LINE}/><circle cx="196" cy="196" r="24" fill="{INK}"/><circle cx="316" cy="196" r="24" fill="{INK}"/><path d="M140 306H372" {LINE}/>'),
    'cool-head': (BLUE, f'<path d="M256 106V406M126 181L386 331M386 181L126 331" {LINE}/><path d="M220 126l36 34 36-34M220 386l36-34 36 34M124 226l48-12-12-48M388 286l-48 12 12 48M388 226l-48-12 12-48M124 286l48 12-12 48" {LINE}/>'),
    'steady-hand': (GREEN, f'<rect x="86" y="222" width="206" height="68" rx="34" fill="{INK}"/><rect x="250" y="222" width="42" height="68" fill="{INK}"/><path d="M340 254h92" stroke="{INK}" stroke-width="68" opacity=".25" transform="rotate(18 340 254)"/><path d="M316 116V396" {LINE} stroke-dasharray="34 40"/>'),
    'purr': (CORAL, f'<path d="M136 340C122 270 122 180 140 126c4-12 16-12 24-4l52 48q40-8 80 0l52-48c8-8 20-8 24 4 18 54 18 144 4 214-14 62-226 62-240 0Z" fill="{INK}"/><path d="M178 266q22 24 44 0M290 266q22 24 44 0" fill="none" stroke="{CORAL}" stroke-width="14" stroke-linecap="round"/><path d="M242 306h28l-14 16z" fill="{CORAL}"/><path d="M228 338q16 14 28-6 12 20 28 6" fill="none" stroke="{CORAL}" stroke-width="10" stroke-linecap="round"/>'),
    'in-good-company': (VIOLET, f'<path d="M124 350V178l72 62 60-104 60 104 72-62V350Z" fill="{INK}" stroke="{INK}" stroke-width="22" stroke-linejoin="round"/><path d="M130 402H382" {LINE}/>'),
    'home-made': (GREEN, f'<path d="M112 262L256 132l144 130" {LINE}/><path d="M152 240V384H360V240" {LINE}/>' + bar(.6, 318, 190, 132, 40)),
    'foreman': (YELLOW, f'<path d="M116 322a140 140 0 0 1 280 0Z" fill="{INK}"/><rect x="84" y="312" width="344" height="46" rx="23" fill="{INK}"/><path d="M222 190v72M290 190v72" stroke="{YELLOW}" stroke-width="18" stroke-linecap="round"/>'),
    'not-a-bar-in-sight': (VIOLET, f'<rect x="86" y="224" width="340" height="64" rx="32" {LINE} stroke-dasharray="4 40"/><path d="M220 168a36 36 0 1 1 54 32c-14 8-18 14-18 24" {LINE} transform="translate(0 -36)"/><path d="M190 364q66 40 132 0" {LINE}/>'),
    'mad-scientist': (BLUE, f'<path d="M216 112V216L130 364a24 24 0 0 0 21 36H361a24 24 0 0 0 21-36L296 216V112M196 112H316" {LINE}/><path d="M176 318H336L372 384H140Z" fill="{INK}"/><circle cx="246" cy="272" r="14" fill="{INK}"/><circle cx="278" cy="238" r="10" fill="{INK}"/>'),
    'own-trap': (CORAL, f'<circle cx="256" cy="190" r="52" fill="{INK}"/><path d="M96 300l40 60 40-60 40 60 40-60 40 60 40-60 40 60 40-60" {LINE}/><path d="M96 384H416" {LINE}/>'),
    'chain-reaction': (ORANGE, ''.join(f'<rect x="{x}" y="206" width="136" height="100" rx="50" {LINE}/>' for x in (82, 188, 294))),
    'your-turn': (PINK, f'<path d="M256 312V120M186 184l70-68 70 68" {LINE}/><path d="M150 262H126V396H386V262H362" {LINE}/>'),
    'one-after-another': (GREEN, ''.join(bar(f, y, 110, 210, 48) for f, y in ((1, 156), (.7, 256), (.35, 356))) + f'<path d="M372 156V356M340 322l32 36 32-36" {LINE}/>'),
    'you-have-mail': (BLUE, f'<rect x="100" y="156" width="312" height="208" rx="24" {LINE}/><path d="M108 174L256 284 404 174" {LINE}/>'),
    'special-delivery': (YELLOW, f'<path d="M256 110L396 180V336L256 406 116 336V180Z" {LINE}/><path d="M116 180L256 250 396 180M256 250V406" {LINE}/><path d="M186 145L326 215V262" {LINE}/>'),
    'good-audience': (VIOLET, ''.join(f'<circle cx="{x}" cy="{y}" r="{s}" fill="{INK}"/><path d="M{x - 1.6 * s} {y + 3 * s}a{1.6 * s} {1.6 * s} 0 0 1 {3.2 * s} 0Z" fill="{INK}"/>' for x, y, s in ((150, 216, 36), (362, 216, 36), (256, 250, 48)))),
}

def workshop():
    """The same for the workshop, for who sets them up in App Store Connect."""
    return {file.removesuffix('.txt'): read(f'{HERE}/atelier/{file}', WORKSHOP) for file in sorted(os.listdir(f'{HERE}/atelier'))}

def read(file, achievements):
    with open(file, encoding='utf8') as lines:
        rows = [line.rstrip('\n').split(' | ') for line in lines if line.strip()]
    assert len(rows) == len(achievements) and all(len(row) == 2 for row in rows), file
    assert len({name for name, _ in rows}) == len(rows), f'{file}: a name is there twice'
    for name, description in rows:
        assert ',' not in name + description and '"' not in name + description, (file, name)
        assert 0 < len(name) <= 100 and 0 < len(description) <= 500, (file, name)
    return rows

def texts():
    """Name and description of each achievement, in each language: one file per language, one line per achievement."""
    found = {}
    for file in sorted(os.listdir(f'{HERE}/textes')):
        locale = file.removesuffix('.txt')
        rows = read(f'{HERE}/textes/{file}', ACHIEVEMENTS)
        found[locale] = rows
    assert set(found) == {folder for folder in os.listdir(f'{HERE}/..') if os.path.exists(f'{HERE}/../{folder}/fiche.txt')}, 'the languages of the store'
    return found

def draw(icon):
    colour, drawing = DRAWINGS[icon]
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work:
        with open(f'{work}/icon.html', 'w') as page:
            page.write(f'<!doctype html><style>*{{margin:0}}body{{background:{colour};overflow:hidden}}svg{{display:block}}</style><svg width="512" height="512" viewBox="0 0 512 512">{drawing}</svg>')
        subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', f'--user-data-dir={work}/profile', '--window-size=512,512',
                        f'--screenshot={HERE}/icones/{icon}.png', f'file://{work}/icon.html'], capture_output=True, timeout=50, check=True)

def write(name, rows):
    with open(f'{HERE}/{name}', 'w', encoding='utf8', newline='\n') as file:
        file.writelines(','.join(map(str, row)) + '\n' for row in rows)

if __name__ == '__main__':
    languages = texts()
    english = languages[DEFAULT]
    assert all(points % 5 == 0 and 5 <= points <= 200 for *_, points in ACHIEVEMENTS + WORKSHOP)
    made = workshop()
    assert set(made) == set(languages), 'the workshop in every language'
    if '--csv' not in sys.argv:
        os.makedirs(f'{HERE}/icones', exist_ok=True)
        with ThreadPoolExecutor(4) as pool:
            list(pool.map(draw, [icon for icon, *_ in ACHIEVEMENTS + WORKSHOP]))
    write('AchievementsMetadata.csv', [(name, description, bool(steps), steps or '', 'Hidden' if hidden else 'Revealed', points, order)
          for order, ((name, description), (_, steps, hidden, points)) in enumerate(zip(english, ACHIEVEMENTS), 1)])
    write('AchievementsLocalizations.csv', [(name, *rows[index], locale) for index, (name, _) in enumerate(english) for locale, rows in languages.items() if locale != DEFAULT])
    write('AchievementsIconsMappings.csv', [(name, f'{icon}.png') for (name, _), (icon, *_) in zip(english, ACHIEVEMENTS)])
    drawn = set()
    with zipfile.ZipFile(f'{HERE}/succes.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
        for name in ('AchievementsMetadata.csv', 'AchievementsLocalizations.csv'):
            archive.write(f'{HERE}/{name}', name)
        archive.write(f'{HERE}/AchievementsIconsMappings.csv', 'AchievementsIconMappings.csv' if '--help-page' in sys.argv else 'AchievementsIconsMappings.csv')
        for icon, *_ in ACHIEVEMENTS:
            with open(f'{HERE}/icones/{icon}.png', 'rb') as file:
                image = file.read()
            assert struct.unpack('>II', image[16:24]) == (512, 512) and len(image) < 1_000_000 and image not in drawn, icon
            drawn.add(image)
            archive.writestr(f'{icon}.png', image)
    print(f'{len(ACHIEVEMENTS)} achievements, {sum(points for *_, points in ACHIEVEMENTS)} points, {len(languages)} languages')
