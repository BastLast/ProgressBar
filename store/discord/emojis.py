"""Draws the emojis of the Discord server: python3 store/discord/emojis.py [chrome]
Drawn as the store images and the achievements: flat colours on the night of the game, thick ink, the letters of the
store, and what is written changes colour where the bar stops. No faces. 128 by 128, readable at 22."""
import base64, os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
CHROME = sys.argv[1] if len(sys.argv) > 1 else '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
YELLOW, CORAL, BLUE, GREEN, VIOLET, ORANGE, PINK = '#FFD23F', '#FF6B5E', '#4CC9F0', '#7AE582', '#C49BFF', '#FF9F45', '#FF8FC7'
INK, PAPER, TRACK = '#0B0B0C', '#FFFFFF', '#3A3A40'
CRACK = '0,0 66,0 57,22 70,41 54,63 69,81 58,105 65,128 0,128'  # the broken bar of HARDCORE

def tile(ground, inside=''):
    return f'<clipPath id="t"><rect width="128" height="128" rx="28"/></clipPath><g clip-path="url(#t)"><rect width="128" height="128" fill="{ground}"/>{inside}</g>'
def line(d, w=12, c=INK): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def shape(d, c=INK, more=''): return f'<path d="{d}" fill="{c}" {more}/>'
def dot(x, y, r, c=INK): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'
def box(x, y, w, h, r, c=INK, more=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}" {more}/>'
def text(t, x, y, s, c=INK, space=-.06): return f'<text x="{x - s * space / 2}" y="{y}" font-family="I" font-weight="800" font-size="{s}" letter-spacing="{s * space}" text-anchor="middle" fill="{c}">{t}</text>'

def level(full, colour):
    """The bar of the game, thick enough to be read small."""
    return tile(INK, box(11, 47, 106, 34, 17, TRACK) + (box(11, 47, max(34, 106 * full), 34, 17, colour) if full else ''))

def split(area, colour, word):
    """The ground filled up to there (an area of the tile), and the words, ink on the colour and white on the night."""
    return tile(INK, f'<clipPath id="f"><polygon points="{area}"/></clipPath><rect width="128" height="128" fill="{colour}" clip-path="url(#f)"/>'
                     f'{word(PAPER)}<g clip-path="url(#f)">{word(INK)}</g>')
def upto(x): return f'0,0 {x},0 {x},128 0,128'

EMOJIS = {
    'barre_vide': level(0, CORAL),
    'barre_debut': level(.25, CORAL),
    'barre_moitie': level(.5, ORANGE),
    'barre_pleine': level(1, GREEN),
    'barre_gg': tile(GREEN, text('GG', 64, 92, 78)),
    'barre_rage': tile(INK, f'<polygon points="{CRACK}" fill="{CORAL}"/>' + box(10, 49, 46, 30, 15, INK, 'transform="rotate(-14 33 64)"') + box(72, 49, 46, 30, 15, CORAL, 'transform="rotate(14 95 64)"')),
    'barre_99': split(upto(103), VIOLET, lambda c: text('99', 64, 91, 76, c)),
    'barre_100': tile(YELLOW, text('100', 64, 85, 60)),
    'bloque': split(upto(64), PINK, lambda c: text('?', 64, 101, 106, c)),
    'indice': tile(YELLOW, shape('M64 16a35 35 0 0 1 20 64q-5 4-5 11H49q0-7-5-11A35 35 0 0 1 64 16Z') + box(49, 97, 30, 9, 4.5) + box(53, 110, 22, 9, 4.5)),
    'jeton': tile(ORANGE, dot(64, 64, 49) + box(31, 53, 66, 22, 11, '#55350f') + box(31, 53, 45, 22, 11, ORANGE)),
    'chat': tile(VIOLET, shape('M22 103C13 78 14 50 22 21q3-9 11-3l20 18q11-3 22 0L95 18q8-6 11 3c8 29 9 57 0 82-13 18-71 18-84 0Z') + line('M37 66q9-11 18 0M73 66q9-11 18 0', 8, VIOLET) + shape('M55 79h18l-9 10Z', VIOLET)),
    'tirelire': tile(CORAL, dot(57, 20, 13) + shape('M26 100v19h20v-11h30v11h20v-21q11-7 15-19h10V54h-12q-5-9-14-14l3-19q-13 1-20 13H54C32 34 13 49 13 70q0 19 13 30Z') + box(45, 47, 28, 8, 4, CORAL) + dot(91, 63, 6, CORAL)),
    'ballon': tile(ORANGE, f'<circle cx="64" cy="64" r="47" fill="none" stroke="{INK}" stroke-width="10"/>' + line('M64 17V111M17 64H111M31 31q28 33 0 66M97 31q-28 33 0 66', 8)),
    'cadenas': tile(YELLOW, line('M40 62V45a24 24 0 0 1 48 0v17', 14) + box(21, 57, 86, 61, 15) + ''.join(box(x, 75, 14, 25, 7, YELLOW) for x in (35, 57, 79))),
    'chouette': tile(BLUE, shape('M21 25q-2-17 14-10l29 7 29-7q16-7 14 10v52q0 39-43 39T21 77Z') + ''.join(dot(x, 58, 18, BLUE) + dot(x, 58, 8) for x in (43, 85)) + shape('M53 79h22l-11 17Z', BLUE)),
    'secoue': tile(PINK, f'<g transform="rotate(14 64 64)">' + box(37, 13, 54, 102, 13) + box(46, 57, 36, 14, 7, '#5c3348') + box(46, 57, 23, 14, 7, PINK) + '</g>' + line('M18 40q-9 22 0 44M110 44q9 22 0 44', 9)),
    'dodo': tile(BLUE, line('M22 74h34l-34 34h34', 14) + line('M62 44h25l-25 25h25', 11) + line('M91 18h17l-17 17h17', 8)),
    # To react and to talk
    'oui': tile(GREEN, line('M28 67l24 25 48-53', 18)),
    'non': tile(CORAL, line('M37 37l54 54M91 37L37 91', 18)),
    'coeur': tile(PINK, shape('M64 108C30 85 17 67 17 48a25 25 0 0 1 47-12 25 25 0 0 1 47 12c0 19-13 37-47 60Z')),
    'pouce': tile(BLUE, box(20, 58, 22, 50, 7) + shape('M49 59l18-40q17-4 17 14l-4 19h22q13 2 10 16l-9 33q-3 8-12 8H49Z', INK, f'stroke="{INK}" stroke-width="6" stroke-linejoin="round"')),
    'mdr': tile(YELLOW, f'<g transform="rotate(-11 64 64)">' + text('MDR', 64, 80, 47) + '</g>'),
    'wow': tile(ORANGE, box(54, 18, 20, 62, 10) + dot(64, 103, 12)),
    'rip': tile(INK, shape('M31 106V52a33 33 0 0 1 66 0v54Z', PAPER) + text('RIP', 64, 75, 27) + box(17, 103, 94, 11, 5.5, TRACK)),
    'feu': tile(INK, shape('M66 13c4 22 35 34 35 64a37 37 0 0 1-74 0c0-16 8-26 16-33 0 12 5 18 12 18-6-20 1-37 11-49Z', ORANGE) + shape('M65 66c3 13 17 18 17 32a18 18 0 0 1-36 0c0-13 13-18 19-32Z', YELLOW)),
    'yeux': tile(VIOLET, ''.join(f'<ellipse cx="{x}" cy="64" rx="23" ry="34" fill="{PAPER}"/>' + dot(x + 8, 70, 13) for x in (38, 90))),
    'bug': tile(GREEN, line('M44 60L20 46M42 76H17M45 90L24 107M84 60l24-14M86 76h25M83 90l21 17M53 30L43 17M75 30l10-13', 8) + dot(64, 40, 17) + box(38, 48, 52, 66, 26) + line('M64 62v48', 5, GREEN)),
    'trophee': tile(YELLOW, line('M38 31H20q0 31 27 33M90 31h18q0 31-27 33', 9) + shape('M35 18h58v32a29 29 0 0 1-58 0Z') + box(57, 74, 14, 24, 2) + box(38, 95, 52, 17, 6)),
    'chargement': split(upto(64), BLUE, lambda c: ''.join(dot(x, 64, 12, c) for x in (30, 64, 98))),
}

def draw(name, size=128):
    with open(os.path.join(HERE, '..', 'source', 'inter.woff2'), 'rb') as f: font = base64.b64encode(f.read()).decode()
    with tempfile.TemporaryDirectory() as folder:
        page, out = os.path.join(folder, 'e.html'), os.path.join(HERE, 'emojis', name + '.png')
        open(page, 'w').write(f'<meta charset="utf-8"><style>@font-face{{font-family:I;src:url(data:font/woff2;base64,{font})}}*{{margin:0;background:transparent}}svg{{display:block}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 128 128">{EMOJIS[name]}</svg>')
        subprocess.run([CHROME, '--headless', '--disable-gpu', '--hide-scrollbars', '--default-background-color=00000000', '--virtual-time-budget=2000', f'--window-size={size},{size}', f'--user-data-dir={folder}/p', f'--screenshot={out}', page], check=True, capture_output=True, timeout=60)

if __name__ == '__main__':
    for name in EMOJIS: draw(name)
