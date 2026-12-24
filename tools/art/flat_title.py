"""Flat title screen: SCP-001, the Gate Guardian, in layers for parallax
(1440 × 810, the Guardian in the centre). It follows Dr. Clef's proposal: a figure
of light with its head bowed, four wings of fire, a flaming sword with its
point down, and behind the gate a grove with two great trees."""
from flat_figures import blob

W, H = 1440, 810
G = 720


def petal(x, y, w, h, rot, fill, opacity=1):
    return (f'<g transform="translate({x} {y}) rotate({rot})"><path d="M0 0 C{w * .9} {-h * .25} {w * .7} {-h * .8} 0 {-h} '
            f'C{-w * .7} {-h * .8} {-w * .9} {-h * .25} 0 0 Z" fill="{fill}" opacity="{opacity}"></path></g>')


def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{body}</svg>'


def _sky():
    s = f'<rect width="{W}" height="{H}" fill="#1a1110"></rect>'
    s += ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#f1dedc" opacity=".5"></circle>' for x, y, r in ((120, 90, 2), (300, 160, 1.5), (480, 70, 2), (1000, 60, 2), (1210, 130, 2.5), (1350, 220, 1.5), (220, 300, 1.5), (1280, 360, 2)))
    return s


def _halo():
    # In the game it turns around the centre of the drawing.
    return (f'<path d="{blob(G, 405, 370, 12, 16)}" fill="#2a1c12"></path>'
            f'<path d="{blob(G, 405, 270, 8, 18)}" fill="#3a2614"></path>')


def _eden():
    s = f'<rect x="{G - 60}" y="330" width="120" height="400" rx="60" fill="#a8d59e"></rect>'
    s += f'<path d="M{G - 60} 640 C{G - 30} 620 {G - 10} 650 {G} 630 C{G + 10} 650 {G + 30} 620 {G + 60} 640 L{G + 60} 730 L{G - 60} 730 Z" fill="#7fb874"></path>'
    s += f'<circle cx="{G - 34}" cy="590" r="18" fill="#33592f"></circle><circle cx="{G + 36}" cy="596" r="15" fill="#33592f"></circle><rect x="{G - 37}" y="604" width="6" height="44" fill="#2a3d1a"></rect><rect x="{G + 33}" y="608" width="6" height="40" fill="#2a3d1a"></rect>'
    s += f'<circle cx="{G + 6}" cy="560" r="4" fill="#fff6dc"></circle><circle cx="{G - 10}" cy="520" r="3" fill="#fff6dc"></circle>'
    return s


def _gate():
    # Arch with a hollow gap: shows the grove behind it.
    return (f'<path fill-rule="evenodd" d="M{G - 220} 730 L{G - 220} 250 A220 220 0 0 1 {G + 220} 250 L{G + 220} 730 Z '
            f'M{G - 60} 730 L{G - 60} 390 A60 60 0 0 1 {G + 60} 390 L{G + 60} 730 Z" fill="#322827"></path>'
            f'<path fill-rule="evenodd" d="M{G - 220} 730 L{G - 220} 250 A220 220 0 0 1 {G} 30 L{G} 330 A60 60 0 0 0 {G - 60} 390 L{G - 60} 730 Z" fill="#3d3231"></path>'
            f'<rect x="{G - 200}" y="260" width="120" height="460" rx="40" fill="#271d1c"></rect><rect x="{G + 80}" y="260" width="120" height="460" rx="40" fill="#271d1c"></rect>')


def _glow():
    return ''.join(f'<circle cx="{G}" cy="{y}" r="{r}" fill="#ff9f1c" opacity="{a}"></circle>' for y, r, a in ((420, 360, .08), (440, 250, .1), (500, 150, .12)))


def _guardian():
    s = ''
    for side in (-1, 1):
        x = G + 40 * side
        s += petal(x, 330, 110, 360, 30 * side, '#ff9f1c') + petal(x, 350, 100, 300, 78 * side, '#ff9f1c')
    s += (f'<path d="M{G - 50} 300 C{G - 70} 420 {G - 120} 600 {G - 150} 700 L{G + 150} 700 C{G + 120} 600 {G + 70} 420 {G + 50} 300 Z" fill="#ffe7b0"></path>'
          f'<path d="M{G} 300 L{G + 50} 300 C{G + 70} 420 {G + 120} 600 {G + 150} 700 L{G} 700 Z" fill="#f5cf86"></path>'
          f'<path d="M{G - 40} 520 C{G - 60} 600 {G - 80} 660 {G - 90} 700 M{G + 40} 520 C{G + 60} 600 {G + 80} 660 {G + 90} 700" stroke="#e8b866" stroke-width="6" fill="none" stroke-linecap="round"></path>'
          f'<rect x="{G - 74}" y="272" width="148" height="70" rx="35" fill="#ffe7b0"></rect><path d="M{G} 272 L{G + 39} 272 A35 35 0 0 1 {G + 74} 307 A35 35 0 0 1 {G + 39} 342 L{G} 342 Z" fill="#f5cf86"></path>'
          f'<g transform="rotate(-18 {G} 280)"><ellipse cx="{G}" cy="252" rx="30" ry="36" fill="#ffe7b0"></ellipse><path d="M{G} 216 A30 36 0 0 1 {G} 288 A19 36 0 0 0 {G} 216 Z" fill="#f5cf86"></path></g>'
          f'<path d="M{G - 66} 300 C{G - 88} 360 {G - 60} 410 {G - 20} 420" stroke="#f0bf6e" stroke-width="30" fill="none" stroke-linecap="round"></path>'
          f'<path d="M{G + 66} 300 C{G + 88} 360 {G + 60} 410 {G + 20} 420" stroke="#e3a956" stroke-width="30" fill="none" stroke-linecap="round"></path>'
          f'<rect x="{G - 7}" y="430" width="14" height="270" rx="7" fill="#ffffff"></rect>'
          f'<rect x="{G - 44}" y="424" width="88" height="16" rx="8" fill="#4a3b00"></rect><rect x="{G - 6}" y="396" width="12" height="32" rx="6" fill="#4a3b00"></rect>'
          f'<circle cx="{G - 14}" cy="416" r="18" fill="#ffe7b0"></circle><circle cx="{G + 14}" cy="416" r="18" fill="#f0bf6e"></circle>')
    return s


def _flames():
    s = ''
    for side in (-1, 1):
        x = G + 40 * side
        s += petal(x, 330, 60, 280, 30 * side, '#ffd23f') + petal(x, 350, 54, 230, 78 * side, '#ffd23f')
    s += petal(G, 700, 70, 240, 0, '#ff6b35', .85) + petal(G, 700, 40, 180, 0, '#ffd23f')
    s += ''.join(petal(x, y, w, h, r, '#ffd23f') for x, y, w, h, r in (
        (G - 34, 238, 11, 32, -60), (G + 30, 232, 11, 32, 50), (G - 26, 428, 10, 26, -80), (G + 26, 428, 10, 26, 80),
        (G - 104, 700, 12, 30, -60), (G + 104, 700, 12, 30, 60)))
    return s


def _ground():
    s = (f'<path d="M-20 810 L-20 700 C200 650 420 710 640 680 C900 646 1180 710 1460 670 L1460 810 Z" fill="#271d1c"></path>'
         f'<path d="M-20 810 L-20 760 C300 740 700 770 1460 740 L1460 810 Z" fill="#1f1615"></path>')
    s += (f'<rect x="1080" y="702" width="74" height="28" rx="14" fill="#3d3231"></rect><rect x="1110" y="664" width="8" height="40" rx="4" fill="#3d3231"></rect>'
          f'<circle cx="1114" cy="660" r="7" fill="#ffb4a9"></circle><rect x="1166" y="710" width="46" height="20" rx="10" fill="#3d3231"></rect>'
          f'<path d="M1230 724 L1400 718" stroke="#3d3231" stroke-width="4" stroke-dasharray="10 8"></path>')
    return s


ART = {"title/sky": lambda: svg(_sky()), "title/halo": lambda: svg(_halo()), "title/eden": lambda: svg(_eden()), "title/gate": lambda: svg(_gate()),
       "title/glow": lambda: svg(_glow()), "title/guardian": lambda: svg(_guardian()),
       "title/flames": lambda: svg(_flames()), "title/ground": lambda: svg(_ground()),
       # Story background: all the layers together, cropped to 16:9 at 1280.
       "scenes/title": lambda: f'<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 {W} {H}">'
                               + _sky() + _halo() + _eden() + _gate() + _glow() + _guardian() + _flames() + _ground() + '</svg>'}
