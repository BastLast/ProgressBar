"""Draws the emojis of the Discord server: python3 store/discord/emojis.py [chrome]
The bar of the game with a face, filled as its mood is, and the stars of a few levels. 128 by 128, readable at 22."""
import os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
CHROME = sys.argv[1] if len(sys.argv) > 1 else '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
YELLOW, CORAL, BLUE, GREEN, VIOLET, ORANGE, PINK = '#FFD23F', '#FF6B5E', '#4CC9F0', '#7AE582', '#C49BFF', '#FF9F45', '#FF8FC7'
INK, PAPER, TRACK = '#0B0B0C', '#FFFFFF', '#4A4A52'

def line(d, c=INK, w=6, more=''): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {more}/>'
def dot(x, y, r, c=INK): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'
def text(t, x, y, s, c=INK): return f'<text x="{x}" y="{y}" font-family="Arial Black, Helvetica" font-weight="900" font-size="{s}" text-anchor="middle" fill="{c}">{t}</text>'

def bar(full, colour, face, y=64, h=68, extra=''):
    """The bar: a white edge keeps it seen on any ground."""
    t = y - h / 2
    return (f'<defs><clipPath id="c"><rect x="6" y="{t}" width="116" height="{h}" rx="{h / 2}"/></clipPath></defs>'
            f'<rect x="3" y="{t - 3}" width="122" height="{h + 6}" rx="{h / 2 + 3}" fill="{PAPER}"/>'
            f'<g clip-path="url(#c)"><rect x="6" y="{t}" width="116" height="{h}" fill="{TRACK}"/><rect x="6" y="{t}" width="{116 * full}" height="{h}" fill="{colour}"/></g>{face}{extra}')
def close(face): return f'<g transform="translate(64 64) scale(1.3) translate(-64 -66)">{face}</g>'
def eyes(x1=44, x2=84, y=58, r=9): return ''.join(dot(x, y, r, PAPER) + dot(x + 1, y + 1, r * .58) for x in (x1, x2))
def mouth(d): return line(d, PAPER, 10) + line(d, INK, 5)
HAPPY, SAD, FLAT, WAVY = 'M50 76Q64 90 78 76', 'M52 84Q64 72 76 84', 'M54 80H74', 'M48 80q5-7 10 0t10 0 10 0'
def outline(d, fill, w=5): return f'<path d="{d}" fill="{fill}" stroke="{PAPER}" stroke-width="{w + 7}" stroke-linejoin="round"/><path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round"/>'
def star(x, y, s, c): return f'<path transform="translate({x} {y}) scale({s})" d="M0-10L3-3 10 0 3 3 0 10-3 3-10 0-3-3Z" fill="{c}" stroke="{PAPER}" stroke-width="1.5"/>'

EMOJIS = {
    'barre_vide': bar(0, CORAL, close(eyes() + mouth(SAD)), h=92),
    'barre_debut': bar(.3, BLUE, close(eyes() + mouth(FLAT)), h=92),
    'barre_moitie': bar(.5, ORANGE, close(eyes() + mouth(WAVY)), h=92),
    'barre_pleine': bar(1, GREEN, close(eyes() + mouth(HAPPY)), h=92),
    'barre_gg': bar(1, YELLOW, line('M34 62q10-14 20 0M74 62q10-14 20 0', INK, 7) + f'<path d="M46 72H82Q80 94 64 94T46 72Z" fill="{INK}"/><path d="M54 87q10-7 20 0-4 6-10 6t-10-6Z" fill="{CORAL}"/>', 70, 66,
                    star(20, 20, 1.5, PINK) + star(64, 14, 1.2, BLUE) + star(108, 20, 1.5, GREEN)),
    'barre_rage': bar(.66, CORAL, line('M32 44L54 54M96 44L74 54', INK, 7) + eyes(y=63, r=8) + mouth('M50 86Q64 76 78 86'), 68, 68, line('M100 8q-4 10 8 12M114 6q-2 12 10 12', CORAL, 6)),
    'barre_99': bar(.97, VIOLET, text('99', 64, 87, 64), h=88),
    'barre_100': bar(1, YELLOW, text('100', 64, 84, 52), h=88),
    'bloque': bar(.4, PINK, eyes(38, 70, 72, 8) + line('M46 92Q54 86 62 92', PAPER, 9) + line('M46 92Q54 86 62 92', INK, 5), 80, 64,
                  text('?', 100, 54, 64, PAPER).replace('/>', '/>') + f'<text x="100" y="54" font-family="Arial Black, Helvetica" font-weight="900" font-size="58" text-anchor="middle" fill="{YELLOW}" stroke="{INK}" stroke-width="4" paint-order="stroke">?</text>'),
    'indice': dot(64, 64, 60, PAPER) + dot(64, 64, 56, YELLOW) + line('M44 50a20 20 0 1 1 29 18c-7 4-9 8-9 14', INK, 11) + dot(64, 99, 7),
    'jeton': dot(64, 64, 60, PAPER) + dot(64, 64, 56, ORANGE) + f'<circle cx="64" cy="64" r="43" fill="none" stroke="{INK}" stroke-width="5" stroke-dasharray="3 9" stroke-linecap="round"/><rect x="34" y="53" width="60" height="22" rx="11" fill="{INK}" opacity=".3"/><rect x="34" y="53" width="42" height="22" rx="11" fill="{INK}"/>',
    'chat': outline('M24 110C10 84 12 48 20 18q2-8 10-3L50 31q14-4 28 0L98 15q8-5 10 3c8 30 10 66-4 92-16 14-64 14-80 0Z', VIOLET) + line('M36 66q8-10 16 0M76 66q8-10 16 0', INK, 6) + f'<path d="M58 78h12l-6 7Z" fill="{INK}"/>' + line('M64 85q-8 10-15 3M64 85q8 10 15 3', INK, 5) + line('M12 74l16 4M12 90l16-2M116 74l-16 4M116 90l-16-2', INK, 4),
    'tirelire': outline('M30 98v16h16v-10h34v10h16V98c12-9 16-18 16-28h8V54h-10c-4-9-10-15-18-19l2-17c-10 0-18 5-22 12H52C28 30 12 46 12 66c0 14 7 25 18 32Z', CORAL) + dot(88, 56, 5) + line('M42 42h24', INK, 7) + dot(54, 14, 11, PAPER) + dot(54, 14, 8, YELLOW),
    'ballon': dot(64, 64, 60, PAPER) + dot(64, 64, 56, ORANGE) + f'<circle cx="64" cy="64" r="53.5" fill="none" stroke="{INK}" stroke-width="5"/>' + line('M64 11V117M11 64H117M28 26q26 38 0 76M100 26q-26 38 0 76', INK, 5),
    'cadenas': line('M38 62V40a26 26 0 0 1 52 0v22', PAPER, 23) + line('M38 62V40a26 26 0 0 1 52 0v22', INK, 14) + f'<rect x="12" y="54" width="104" height="66" rx="16" fill="{PAPER}"/><rect x="16" y="58" width="96" height="58" rx="13" fill="{YELLOW}"/>' + ''.join(f'<rect x="{x}" y="71" width="24" height="32" rx="6" fill="{INK}"/>' + text(n, x + 12, 96, 23, PAPER) for x, n in ((24, '?'), (52, '?'), (80, '?'))),
    'chouette': outline('M22 28Q20 12 34 18L64 24 94 18q14-6 12 10v46q0 44-42 44T22 74Z', BLUE) + ''.join(dot(x, 56, 19, PAPER) + dot(x, 56, 10) + dot(x + 4, 52, 3.5, PAPER) for x in (44, 84)) + f'<path d="M56 70h16l-8 14Z" fill="{ORANGE}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>' + line('M48 98q5 5 10 0M70 98q5 5 10 0', INK, 5),
    'secoue': line('M14 40q-8 24 0 48M114 40q8 24 0 48', PAPER, 14) + line('M14 40q-8 24 0 48M114 40q8 24 0 48', PINK, 7) + f'<g transform="rotate(12 64 64)"><rect x="32" y="8" width="64" height="112" rx="15" fill="{PAPER}"/><rect x="36" y="12" width="56" height="104" rx="12" fill="{INK}"/><rect x="44" y="56" width="40" height="15" rx="7.5" fill="{TRACK}"/><rect x="44" y="56" width="27" height="15" rx="7.5" fill="{PINK}"/></g>',
    'dodo': bar(.2, BLUE, line('M32 72q9 9 18 0M70 72q9 9 18 0', PAPER, 11) + line('M32 72q9 9 18 0M70 72q9 9 18 0', INK, 5.5) + dot(60, 90, 6, PAPER) + dot(60, 90, 3.5), 82, 62, ''.join(f'<text x="{x}" y="{y}" font-family="Arial Black, Helvetica" font-weight="900" font-size="{s}" fill="{YELLOW}" stroke="{INK}" stroke-width="4" paint-order="stroke">Z</text>' for x, y, s in ((62, 44, 30), (90, 30, 38)))),
}

def draw(name, size=128):
    with tempfile.TemporaryDirectory() as folder:
        page, out = os.path.join(folder, 'e.html'), os.path.join(HERE, 'emojis', name + '.png')
        open(page, 'w').write(f'<meta charset="utf-8"><style>*{{margin:0;background:transparent}}svg{{display:block}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 128 128">{EMOJIS[name]}</svg>')
        subprocess.run([CHROME, '--headless', '--disable-gpu', '--hide-scrollbars', '--default-background-color=00000000', f'--window-size={size},{size}', f'--user-data-dir={folder}/p', f'--screenshot={out}', page], check=True, capture_output=True, timeout=60)

if __name__ == '__main__':
    for name in EMOJIS: draw(name)
