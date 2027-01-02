"""Draws the emojis of the Discord server: python3 store/discord/emojis.py [chrome]
Drawn as the store images and the achievements: flat colours on the night of the game, thick ink, the letters of the
store, and what is written changes colour where the bar stops. Those to talk with are round and have no tile. 128 by 128, readable at 22."""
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

# The ones to talk with: no tile, to sit in a sentence as the usual emojis do
def face(inside, colour=YELLOW): return dot(64, 64, 62, colour) + inside
def eyes(y=50, r=9): return dot(43, y, r) + dot(85, y, r)
def arcs(y=54, up=True): return ''.join(line(f'M{x - 13} {y}q13 {-18 if up else 18} 26 0', 9) for x in (42, 86))
def tear(x, y, s): return shape('M0-16C7-6 12 0 12 7a12 12 0 0 1-24 0C-12 0-7-6 0-16Z', BLUE, f'transform="translate({x} {y}) scale({s})"')
def heart(x, y, s, c): return shape('M0 22C-18 10-25 1-25-9a13 13 0 0 1 25-6 13 13 0 0 1 25 6c0 10-7 19-25 31Z', c, f'transform="translate({x} {y}) scale({s})"')
GRIN = shape('M30 70h68q-3 38-34 38T30 70Z') + shape('M45 99q19-15 38 0-8 9-19 9t-19-9Z', CORAL)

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
    'sourire': face(eyes() + line('M38 79q26 27 52 0', 10)),
    'mdr': face(arcs() + GRIN + tear(18, 74, 1.2) + tear(110, 74, 1.2)),
    'pleure': face(arcs(52, False) + line('M46 96q18-16 36 0', 10) + ''.join(box(x, 60, 19, 60, 9.5, BLUE) for x in (32, 77))),
    'triste': face(eyes(54) + line('M42 97q22-21 44 0', 10) + tear(98, 78, 1)),
    'colere': face(line('M27 35l29 13M101 35L72 48', 10) + eyes(62, 8) + line('M44 98q20-17 40 0', 10), CORAL),
    'hmm': face(eyes(48) + line('M30 28q13-9 26-2', 8) + line('M48 82l34-7', 10) + shape('M28 125q-9-13 3-22l24-5V83q12-7 13 8v9h11q10 4 5 16-7 14-27 14Z', ORANGE, f'stroke="{INK}" stroke-width="6" stroke-linejoin="round"')),
    'clin': face(dot(43, 50, 9) + line('M72 52q13-14 27 0', 9) + line('M38 79q26 27 52 0', 10)),
    'choque': face(dot(43, 46, 11) + dot(85, 46, 11) + '<ellipse cx="64" cy="92" rx="17" ry="21" fill="' + INK + '"/>'),
    'amour': face(heart(40, 50, .95, CORAL) + heart(88, 50, .95, CORAL) + GRIN),
    'gene': face(eyes(50, 8) + ''.join(dot(x, 76, 13, CORAL) for x in (25, 103)) + line('M47 90q8-8 17 0t17 0', 8)),
    'cool': face(line('M4 46h120', 7) + ''.join(shape(f'M{x} 40h44v10q-2 22-22 22T{x} 50Z') for x in (15, 69)) + line('M42 90q24 15 46-5', 10)),
    'blase': face(line('M29 48h30M69 48h30', 8) + dot(48, 55, 8) + dot(88, 55, 8) + line('M44 91h40', 10)),
    'pouce': shape('M4 58h26v64H4Z', BLUE) + shape('M38 59l20-48q21-6 21 16l-5 24h32q18 3 14 22l-11 40q-4 11-17 11H38Z', YELLOW, f'stroke="{INK}" stroke-width="6" stroke-linejoin="round"'),
    'coeur': heart(64, 58, 2.45, CORAL),
    'feu': shape('M68 3c5 28 46 40 46 78a50 45 0 0 1-100 0c0-20 11-33 22-42 0 15 7 23 16 23-8-26 1-45 16-59Z', ORANGE) + shape('M66 62c4 17 24 22 24 42a24 23 0 0 1-48 0c0-17 17-23 24-42Z', YELLOW),
    'yeux': ''.join(f'<ellipse cx="{x}" cy="64" rx="27" ry="42" fill="{PAPER}" stroke="{INK}" stroke-width="6"/>' + dot(x + 9, 72, 15) for x in (34, 94)),
}

def draw(name, size=128):
    with open(os.path.join(HERE, '..', 'source', 'inter.woff2'), 'rb') as f: font = base64.b64encode(f.read()).decode()
    with tempfile.TemporaryDirectory() as folder:
        page, out = os.path.join(folder, 'e.html'), os.path.join(HERE, 'emojis', name + '.png')
        open(page, 'w').write(f'<meta charset="utf-8"><style>@font-face{{font-family:I;src:url(data:font/woff2;base64,{font})}}*{{margin:0;background:transparent}}svg{{display:block}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 128 128">{EMOJIS[name]}</svg>')
        subprocess.run([CHROME, '--headless', '--disable-gpu', '--hide-scrollbars', '--default-background-color=00000000', '--virtual-time-budget=2000', f'--window-size={size},{size}', f'--user-data-dir={folder}/p', f'--screenshot={out}', page], check=True, capture_output=True, timeout=60)

if __name__ == '__main__':
    for name in EMOJIS: draw(name)
