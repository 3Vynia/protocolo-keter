"""The game's own creatures in the flat style. Each one follows its
archive text (enemy.<id>.lore in the game texts)."""
import itertools

from flat_figures import FIG, blob, ink

_ids = itertools.count()
BLOOD = '#c8402e'
DARK_BLOOD = '#7a1f17'


def cap(x, y, w, h, c, s, r=None):
    """Rounded rectangle with the right half in shadow."""
    r = min(w, h) / 2 if r is None else r
    n = next(_ids)
    return (f'<clipPath id="fc{n}"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"></rect></clipPath>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"></rect>'
            f'<rect x="{x + w / 2}" y="{y}" width="{w / 2}" height="{h}" fill="{s}" clip-path="url(#fc{n})"></rect>')


def head(cx, cy, r, c, s, ry=None):
    ry = r if ry is None else ry
    return (f'<ellipse cx="{cx}" cy="{cy}" rx="{r}" ry="{ry}" fill="{c}"></ellipse>'
            f'<path d="M{cx} {cy - ry} A{r} {ry} 0 0 1 {cx} {cy + ry} A{r * .62} {ry} 0 0 0 {cx} {cy - ry} Z" fill="{s}"></path>')


def limb(x1, y1, x2, y2, w, c, bend=0):
    mx, my = (x1 + x2) / 2 + bend, (y1 + y2) / 2
    return f'<path d="M{x1} {y1} Q{mx} {my} {x2} {y2}" stroke="{c}" stroke-width="{w}" fill="none" stroke-linecap="round"></path>'


def drip(x, y, h, c=BLOOD, w=6):
    return (f'<rect x="{x - w / 2}" y="{y}" width="{w}" height="{h}" rx="{w / 2}" fill="{c}"></rect>'
            f'<circle cx="{x}" cy="{y + h}" r="{w * .75}" fill="{c}"></circle>')


def stitches(x1, y1, x2, y2, n=5, c='#2a1a14'):
    out = f'<path d="M{x1} {y1} L{x2} {y2}" stroke="{c}" stroke-width="2.5"></path>'
    for i in range(n):
        t = (i + .5) / n
        x, y = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t
        out += f'<path d="M{x - 5} {y - 4} L{x + 5} {y + 4}" stroke="{c}" stroke-width="3" stroke-linecap="round"></path>'
    return out


def legs(c, s, y=232, h=40, gap=26, w=20):
    return (f'<rect x="{120 - gap / 2 - w}" y="{y}" width="{w}" height="{h}" rx="{w / 2}" fill="{c}"></rect>'
            f'<rect x="{120 + gap / 2 - 6}" y="{y}" width="{w}" height="{h}" rx="{w / 2}" fill="{s}"></rect>')


def shadow(rx=74):
    return f'<ellipse cx="120" cy="272" rx="{rx}" ry="9" fill="#000" opacity=".35"></ellipse>'


def bg(kind, color):
    if kind == 'cookie':
        return f'<path d="{blob(120, 130, 104, 9, 5)}" fill="{color}" class="morph"></path>'
    if kind == 'clover':
        return f'<path d="{blob(120, 130, 100, 4, 16, 45)}" fill="{color}" class="morph"></path>'
    if kind == 'flower':
        return f'<path d="{blob(120, 130, 102, 6, 10)}" fill="{color}" class="morph"></path>'
    if kind == 'sunny':
        return f'<path d="{blob(120, 130, 104, 12, 5)}" fill="{color}" class="morph"></path>'
    return f'<rect x="20" y="30" width="200" height="200" rx="60" fill="{color}" class="morph"></rect>'


ORANGE, ORANGE_S = '#ff9f1c', '#e08400'
SKIN, SKIN_S = '#d9a07a', '#b7805c'
PALE, PALE_S = '#d6d0c4', '#b5ad9f'
GREY, GREY_S = '#8a8f99', '#6c717b'

# Deranged subject: a Class-D digging their fingers into their head.
FIG['deranged_subject'] = (bg('cookie', '#3a2418'), shadow() + legs(ORANGE, ORANGE_S) + cap(78, 134, 86, 112, ORANGE, ORANGE_S)
    + f'<rect x="98" y="160" width="46" height="20" rx="8" fill="#fff6dc"></rect><rect x="104" y="167" width="34" height="6" rx="3" fill="{ink}" opacity=".6"></rect>'
    + limb(84, 146, 60, 214, 22, ORANGE) + limb(158, 146, 150, 96, 22, ORANGE_S, 24)
    + head(120, 94, 40, SKIN, SKIN_S)
    + f'<circle cx="146" cy="80" r="11" fill="{SKIN_S}"></circle><rect x="140" y="70" width="6" height="16" rx="3" fill="{SKIN}"></rect>'
    + f'<circle cx="104" cy="92" r="8" fill="#fff"></circle><circle cx="104" cy="92" r="3.5" fill="{ink}"></circle><circle cx="128" cy="96" r="6" fill="#fff"></circle><circle cx="128" cy="96" r="2.5" fill="{ink}"></circle>'
    + f'<path d="M100 118 Q116 128 136 116" stroke="{ink}" stroke-width="4" fill="none" stroke-linecap="round"></path><path d="M104 120 L106 126 M112 122 L113 128 M120 122 L120 128 M128 120 L128 126" stroke="#fff" stroke-width="3"></path>'
    + drip(146, 86, 30) + drip(138, 112, 18) + drip(70, 214, 22, BLOOD, 5))

# Drowned warden: bloated, soaked, with the key ring in its throat.
FIG['drowned_warden'] = (bg('clover', '#13303a'), shadow(80) + legs('#2f4a52', '#243a40') + cap(66, 128, 108, 124, '#5f7f86', '#4b666c', 50)
    + f'<rect x="66" y="176" width="108" height="10" fill="#2f4a52"></rect><circle cx="98" cy="160" r="6" fill="#e8c349"></circle>'
    + limb(72, 146, 52, 226, 26, '#7c9a9e') + limb(168, 146, 186, 226, 26, '#647f84')
    + head(120, 92, 44, '#a9c4c0', '#8aa8a4', 46)
    + f'<path d="M78 74 C90 54 150 54 162 74 L162 82 L78 82 Z" fill="#2f4a52"></path><rect x="76" y="78" width="88" height="10" rx="5" fill="#243a40"></rect>'
    + f'<circle cx="104" cy="98" r="7" fill="#e8f0ee"></circle><circle cx="136" cy="98" r="7" fill="#e8f0ee"></circle>'
    + f'<ellipse cx="120" cy="122" rx="12" ry="9" fill="#243a40"></ellipse><g class="swing"><path d="M120 124 L120 146" stroke="#c9a22e" stroke-width="3"></path><circle cx="120" cy="150" r="7" fill="none" stroke="#e8c349" stroke-width="4"></circle><rect x="128" y="146" width="16" height="5" rx="2" fill="#e8c349"></rect></g>'
    + ''.join(f'<circle class="drop" cx="{x}" cy="{y}" r="4" fill="#8fc4d6" style="animation-delay:{d}s"></circle>' for x, y, d in ((70, 236, 0), (180, 240, .7), (110, 140, 1.3))))

# Faceless researcher: lab coat, folder and the neck crossed out.
FIG['faceless_researcher'] = (bg('flower', '#2a2a3a'), shadow() + legs('#2b2f4a', '#22263d') + cap(74, 134, 92, 116, '#efedf6', '#cfcbe3', 44)
    + f'<path d="M104 136 L120 176 L136 136" fill="#3d3231"></path><rect x="132" y="186" width="20" height="26" rx="6" fill="#a3c9ff"></rect>'
    + limb(80, 150, 66, 222, 22, '#efedf6') + limb(160, 150, 160, 190, 22, '#cfcbe3')
    + f'<rect x="138" y="176" width="46" height="58" rx="10" fill="#c9a26b"></rect><rect x="146" y="186" width="30" height="38" rx="5" fill="#fff"></rect><path d="M150 196 L172 196 M150 206 L168 206 M150 216 L172 216" stroke="{ink}" stroke-width="2.5"></path>'
    + f'<rect x="106" y="112" width="28" height="26" rx="10" fill="{SKIN_S}"></rect>'
    + f'<rect x="90" y="62" width="60" height="52" rx="24" fill="#1a1110"></rect><path d="M88 66 L152 110 M88 110 L152 66 M84 88 L156 88" stroke="#f1dedc" stroke-width="8" stroke-linecap="round"></path>'
    + drip(112, 134, 20, DARK_BLOOD, 5) + drip(128, 136, 14, DARK_BLOOD, 5))

# Flesh amalgam: eleven people, a single mouth.
FIG['flesh_amalgam'] = (bg('cookie', '#3d1418'), shadow(90)
    + f'<path d="M36 262 C30 200 58 150 120 146 C182 150 210 200 204 262 Z" fill="#c76b66"></path><path d="M120 146 C182 150 210 200 204 262 L120 262 Z" fill="#a8524e"></path>'
    + ''.join(head(x, y, r, '#e0a08f', '#c27f6f') for x, y, r in ((84, 150, 24), (156, 148, 26), (120, 124, 28), (60, 196, 20), (182, 194, 20)))
    + ''.join(f'<path d="M{x - 8} {y} L{x + 8} {y}" stroke="{ink}" stroke-width="3.5" stroke-linecap="round"></path>' for x, y in ((84, 148), (156, 146), (120, 120), (60, 194), (182, 192)))
    + f'<ellipse cx="120" cy="214" rx="38" ry="26" fill="{ink}"></ellipse><path d="M88 206 L96 220 L104 208 L112 222 L120 208 L128 222 L136 208 L144 220 L152 206" fill="none" stroke="#f1ecd2" stroke-width="4" stroke-linejoin="round"></path>'
    + ''.join(limb(x1, y1, x2, y2, 14, '#e0a08f') for x1, y1, x2, y2 in ((44, 220, 22, 252), (196, 222, 222, 250), (70, 170, 40, 150), (172, 168, 204, 146)))
    + stitches(80, 176, 112, 190) + stitches(130, 186, 168, 172) + drip(98, 236, 24) + drip(150, 238, 18))

# Gnawed janitor: the mop bolted to the wrist.
FIG['gnawed_janitor'] = (bg('square', '#243026'), shadow() + legs('#3d4a5c', '#313c4b') + cap(78, 134, 86, 112, '#5c6e86', '#4a5a70', 40)
    + f'<rect x="96" y="150" width="50" height="16" rx="6" fill="#e8c349"></rect>'
    + limb(84, 146, 64, 210, 22, '#5c6e86') + limb(158, 146, 176, 200, 22, '#4a5a70')
    + f'<circle cx="64" cy="212" r="10" fill="{BLOOD}"></circle><path d="M58 214 L54 226 M64 218 L64 230 M70 214 L74 226" stroke="#e8dccb" stroke-width="4" stroke-linecap="round"></path>'
    + f'<rect x="172" y="196" width="10" height="10" rx="2" fill="#a3aac2"></rect><rect x="174" y="120" width="8" height="150" rx="4" fill="#8a6a44" transform="rotate(8 178 200)"></rect>'
    + f'<g class="sway"><path d="M176 262 C160 270 200 270 196 262 L186 240 L170 240 Z" fill="#cfc6b0"></path><path d="M168 262 L164 276 M178 264 L176 278 M188 264 L190 278" stroke="#cfc6b0" stroke-width="5" stroke-linecap="round"></path></g>'
    + head(120, 96, 38, SKIN, SKIN_S) + f'<rect x="84" y="62" width="72" height="20" rx="10" fill="#313c4b"></rect>'
    + f'<path d="M104 98 L112 98 M128 98 L136 98" stroke="{ink}" stroke-width="4" stroke-linecap="round"></path><path d="M110 118 Q120 114 130 118" stroke="{ink}" stroke-width="3.5" fill="none"></path>' + drip(64, 222, 26))

# Hollow nurse: bloodless, refilling others with a bag it does not look at.
FIG['hollow_nurse'] = (bg('flower', '#2a1d2a'), shadow() + legs('#e8e4ef', '#c9c4d4', 234, 38, 22, 16)
    + f'<path d="M80 244 L90 132 L150 132 L160 244 Z" fill="#eae4f0"></path><path d="M120 132 L150 132 L160 244 L120 244 Z" fill="#cfc7da"></path>'
    + f'<rect x="108" y="150" width="24" height="24" rx="6" fill="#fff"></rect><path d="M120 154 L120 170 M112 162 L128 162" stroke="{BLOOD}" stroke-width="5"></path>'
    + limb(90, 142, 70, 210, 18, '#eae4f0') + limb(150, 142, 172, 186, 18, '#cfc7da')
    + f'<rect x="170" y="120" width="5" height="150" rx="2" fill="#a3aac2"></rect><g class="sway"><rect x="160" y="112" width="34" height="46" rx="12" fill="{DARK_BLOOD}"></rect><rect x="166" y="120" width="22" height="20" rx="6" fill="#a8302a"></rect></g>'
    + f'<path d="M177 158 C178 172 170 180 172 188" stroke="{DARK_BLOOD}" stroke-width="3" fill="none"></path>'
    + head(120, 92, 36, '#e7e1d8', '#c9c2b6', 40) + f'<path d="M86 76 C90 56 150 56 154 76 L148 72 L92 72 Z" fill="#fff"></path><rect x="104" y="58" width="32" height="10" rx="4" fill="#fff"></rect>'
    + f'<ellipse cx="106" cy="94" rx="8" ry="10" fill="{ink}"></ellipse><ellipse cx="134" cy="94" rx="8" ry="10" fill="{ink}"></ellipse>'
    + stitches(104, 116, 136, 116, 5, ink) + drip(70, 212, 18, DARK_BLOOD, 4))

# Infected guard: the lump on the shoulder learned to chew.
FIG['infected_guard'] = (bg('cookie', '#1f2e1a'), shadow() + legs('#141a30', '#10152a') + cap(78, 134, 86, 112, '#2f3f6e', '#243258', 40)
    + f'<rect x="90" y="174" width="26" height="20" rx="8" fill="#1c2646"></rect><rect x="126" y="174" width="26" height="20" rx="8" fill="#1c2646"></rect><rect x="96" y="150" width="18" height="12" rx="3" fill="#e8c349"></rect>'
    + limb(84, 146, 66, 216, 22, '#2f3f6e') + limb(158, 150, 172, 214, 22, '#243258')
    + f'<path d="{blob(160, 126, 36, 7, 7)}" fill="#8aa05a"></path><path d="{blob(166, 132, 22, 5, 5)}" fill="#6e8444"></path>'
    + f'<g class="jaw"><ellipse cx="166" cy="132" rx="16" ry="10" fill="{ink}"></ellipse><path d="M152 128 L156 136 L160 128 L164 136 L168 128 L172 136 L176 128 L180 134" fill="none" stroke="#f1ecd2" stroke-width="3"></path></g>'
    + head(112, 96, 36, SKIN, SKIN_S) + f'<path d="M76 90 A36 36 0 0 1 148 90 L148 82 A36 36 0 0 0 76 82 Z" fill="#141a30"></path><rect x="76" y="80" width="72" height="12" rx="6" fill="#1c2646"></rect>'
    + f'<path d="M98 104 L106 106 M120 106 L128 104" stroke="{ink}" stroke-width="4" stroke-linecap="round"></path><path d="M102 120 Q112 126 122 120" stroke="{ink}" stroke-width="3.5" fill="none"></path>'
    + f'<path d="M140 150 C150 166 146 180 152 196" stroke="#8aa05a" stroke-width="6" fill="none" stroke-linecap="round"></path>' + drip(150, 150, 22, '#6e8444', 5))

# Lamp eater: lit bulbs under the skin.
FIG['lamp_eater'] = (bg('sunny', '#2e2410'), shadow() + legs('#6e6458', '#5a5246', 228, 44, 26, 18) + cap(74, 118, 92, 124, '#a89a88', '#8c7f6e', 46)
    + ''.join(f'<circle class="glow" cx="{x}" cy="{y}" r="{r}" fill="#ffe08b" style="animation-delay:{d}s"></circle><circle cx="{x}" cy="{y}" r="{r * .45}" fill="#fff6dc"></circle>' for x, y, r, d in ((100, 150, 12, 0), (138, 170, 10, .5), (106, 200, 9, 1), (140, 216, 8, .3), (90, 176, 7, .8)))
    + limb(80, 132, 52, 222, 18, '#a89a88', -12) + limb(160, 132, 188, 222, 18, '#8c7f6e', 12)
    + f'<path d="M52 222 L44 246 M52 222 L54 248 M188 222 L196 246 M188 222 L186 248" stroke="#a89a88" stroke-width="5" stroke-linecap="round"></path>'
    + head(120, 80, 32, '#b8ab98', '#9a8d7a', 38)
    + f'<ellipse cx="120" cy="92" rx="20" ry="16" fill="{ink}"></ellipse><circle class="glow" cx="120" cy="94" r="9" fill="#ffe08b"></circle><path d="M104 86 L108 94 L112 86 M128 86 L132 94 L136 86" stroke="#f1ecd2" stroke-width="3" fill="none"></path>'
    + f'<circle cx="108" cy="68" r="5" fill="{ink}"></circle><circle cx="132" cy="68" r="5" fill="{ink}"></circle>')

# Organ garden: a transplant ward nobody watered.
FIG['organ_garden'] = (bg('clover', '#1d2a17'), shadow(96)
    + f'<path d="M30 270 C40 240 70 228 120 226 C170 228 200 240 210 270 Z" fill="#5a3d2a"></path>'
    + limb(120, 230, 120, 120, 12, '#6e8444') + limb(120, 200, 70, 140, 9, '#6e8444', -16) + limb(120, 180, 172, 120, 9, '#6e8444', 16) + limb(90, 236, 50, 190, 8, '#6e8444') + limb(150, 236, 196, 186, 8, '#6e8444')
    + f'<g class="breathe"><path d="M100 96 C100 70 140 70 140 96 C140 120 120 132 120 140 C120 132 100 120 100 96 Z" fill="#c8402e"></path><path d="M120 84 C130 76 140 84 140 96 C140 120 120 132 120 140 Z" fill="#a52e22"></path></g>'
    + f'<ellipse cx="64" cy="134" rx="20" ry="26" fill="#d97a8a"></ellipse><ellipse cx="72" cy="134" rx="10" ry="22" fill="#b85e6e"></ellipse>'
    + f'<path d="M160 104 C150 120 168 134 184 126 C196 120 192 100 178 100 Z" fill="#8c3a4a"></path>'
    + f'<ellipse cx="48" cy="184" rx="14" ry="10" fill="#e8b0a0"></ellipse><ellipse cx="198" cy="180" rx="14" ry="12" fill="#c76b66"></ellipse>'
    + f'<g class="blink"><circle cx="198" cy="180" r="6" fill="#fff"></circle><circle cx="198" cy="180" r="3" fill="{ink}"></circle></g>'
    + f'<circle cx="48" cy="184" r="4" fill="{ink}"></circle>' + drip(120, 140, 24) + drip(64, 158, 16, '#b85e6e', 4))

# PA warden: the loudspeaker for a jaw.
FIG['pa_warden'] = (bg('square', '#2a2418'), shadow() + legs('#3a3a3a', '#2c2c2c') + cap(76, 134, 88, 112, '#6a6a70', '#55555b', 40)
    + f'<rect x="88" y="150" width="64" height="10" rx="5" fill="#e8c349"></rect><circle cx="134" cy="180" r="8" fill="#ff5449" class="glow"></circle>'
    + limb(82, 146, 62, 216, 22, '#6a6a70') + limb(158, 146, 176, 214, 22, '#55555b')
    + head(120, 84, 34, SKIN, SKIN_S)
    + f'<path d="M98 76 L108 80 M132 80 L142 76" stroke="{ink}" stroke-width="4" stroke-linecap="round"></path><circle cx="106" cy="86" r="4" fill="{ink}"></circle><circle cx="134" cy="86" r="4" fill="{ink}"></circle>'
    + f'<path d="M96 104 L144 104 L170 132 L70 132 Z" fill="#c9c4b4"></path><path d="M120 104 L144 104 L170 132 L120 132 Z" fill="#aaa596"></path>'
    + f'<ellipse cx="120" cy="132" rx="50" ry="10" fill="{ink}"></ellipse>'
    + f'<g class="voice"><path d="M64 150 C54 160 54 176 64 186 M50 142 C36 158 36 178 50 194 M176 150 C186 160 186 176 176 186 M190 142 C204 158 204 178 190 194" stroke="#ffe08b" stroke-width="4" fill="none" stroke-linecap="round"></path></g>'
    + drip(98, 104, 16) + drip(142, 106, 12))

# SCP-049-2: a corpse with the sternum incision and crude cuts.
FIG['scp_049_2'] = (bg('cookie', '#2b2240'), shadow() + legs('#9a958a', '#7e796f') + cap(78, 132, 86, 114, '#b5b0a3', '#9a958a', 40)
    + f'<path d="M120 138 L120 218" stroke="{DARK_BLOOD}" stroke-width="7" stroke-linecap="round"></path>' + stitches(120, 140, 120, 216, 7, '#2a1a14')
    + f'<path d="M92 170 L110 186 M150 160 L134 178" stroke="{DARK_BLOOD}" stroke-width="4" stroke-linecap="round"></path>'
    + limb(84, 144, 64, 218, 20, '#b5b0a3', 8) + limb(158, 144, 178, 218, 20, '#9a958a', -8)
    + head(120, 94, 36, '#c4bfb2', '#a9a497') + f'<path d="M100 94 L112 94 M128 94 L140 94" stroke="{ink}" stroke-width="4" stroke-linecap="round"></path>'
    + f'<path d="M106 114 L134 114" stroke="{ink}" stroke-width="4" stroke-linecap="round"></path><path d="M96 72 C110 80 130 80 144 72" stroke="{DARK_BLOOD}" stroke-width="3" fill="none"></path>' + stitches(96, 76, 144, 76, 5, ink))

# The Site Directorate: eleven badges and a few hands.
FIG['site_director'] = (bg('sunny', '#3a1612'), shadow(96)
    + f'<path d="M50 270 C46 200 70 130 120 120 C170 130 194 200 190 270 Z" fill="#2b2b36"></path><path d="M120 120 C170 130 194 200 190 270 L120 270 Z" fill="#20202a"></path>'
    + f'<path d="M100 124 L120 170 L140 124" fill="#efedf6"></path><path d="M114 132 L120 190 L126 132 Z" fill="{BLOOD}"></path>'
    + ''.join(f'<rect x="{x}" y="{y}" width="20" height="13" rx="4" fill="#e8c349" transform="rotate({r} {x + 10} {y + 6})"></rect>' for x, y, r in ((70, 170, -12), (86, 196, 6), (150, 172, 10), (140, 206, -8), (70, 226, 14), (156, 236, -4), (104, 222, 4), (124, 246, -10), (92, 252, 8), (160, 206, 16), (60, 200, -6)))
    + ''.join(limb(x1, y1, x2, y2, 12, c) for x1, y1, x2, y2, c in ((60, 150, 24, 110, '#d9a07a'), (180, 150, 216, 104, '#b7805c'), (56, 190, 18, 196, '#c4bfb2'), (184, 190, 222, 200, '#d9a07a'), (70, 130, 50, 76, '#b7805c'), (170, 128, 194, 74, '#c4bfb2')))
    + ''.join(f'<circle cx="{x}" cy="{y}" r="9" fill="{c}"></circle>' for x, y, c in ((24, 110, '#d9a07a'), (216, 104, '#b7805c'), (18, 196, '#c4bfb2'), (222, 200, '#d9a07a'), (50, 76, '#b7805c'), (194, 74, '#c4bfb2')))
    + f'<ellipse cx="120" cy="88" rx="34" ry="40" fill="#1a1110"></ellipse><g class="glow"><circle cx="108" cy="86" r="6" fill="#ff5449"></circle><circle cx="132" cy="86" r="6" fill="#ff5449"></circle><circle cx="120" cy="66" r="4" fill="#ff5449"></circle></g>')

# Spined host: the bones grew more than the man.
FIG['spined_host'] = (bg('clover', '#2e2a20'), shadow() + legs(SKIN, SKIN_S) + cap(78, 134, 86, 110, '#c99a7c', '#ab7f62', 40)
    + ''.join(f'<path d="M{x} {y} L{x + dx} {y + dy} L{x + 10} {y + 4} Z" fill="#f1ecd2"></path>' for x, y, dx, dy in ((84, 150, -40, -30), (80, 180, -46, 0), (90, 210, -38, 22), (150, 146, 40, -34), (156, 180, 48, -6), (150, 214, 40, 20), (110, 136, -8, -40), (130, 136, 10, -42)))
    + limb(84, 146, 66, 214, 20, '#c99a7c') + limb(158, 146, 176, 214, 20, '#ab7f62')
    + f'<path d="M66 214 L58 244 L72 222 Z M176 214 L186 244 L170 222 Z" fill="#f1ecd2"></path>'
    + head(120, 94, 34, SKIN, SKIN_S) + f'<path d="M100 92 Q106 98 112 92 M128 92 Q134 98 140 92" stroke="{ink}" stroke-width="3.5" fill="none"></path>'
    + f'<path d="M108 114 Q120 108 132 114" stroke="{ink}" stroke-width="3.5" fill="none"></path>'
    + ''.join(drip(x, y, h, BLOOD, 4) for x, y, h in ((88, 154, 16), (152, 150, 20), (86, 212, 14))))

# Sewn squad: three soldiers joined with thread.
_squad = ''
for i, (dx, c, s) in enumerate(((-50, '#3e4a2e', '#323c25'), (50, '#3e4a2e', '#323c25'), (0, '#4b5a36', '#3e4a2e'))):
    x = 120 + dx
    _squad += (f'<rect x="{x - 22}" y="236" width="16" height="36" rx="8" fill="{s}"></rect><rect x="{x + 6}" y="236" width="16" height="36" rx="8" fill="{s}"></rect>'
               + cap(x - 30, 146 - (8 if dx == 0 else 0), 60, 100, c, s, 26)
               + head(x, 116 - (8 if dx == 0 else 0), 24, SKIN, SKIN_S)
               + f'<path d="M{x - 26} {108 - (8 if dx == 0 else 0)} A26 26 0 0 1 {x + 26} {108 - (8 if dx == 0 else 0)} Z" fill="#2a3320"></path>'
               + f'<path d="M{x - 9} {118 - (8 if dx == 0 else 0)} L{x - 3} {118 - (8 if dx == 0 else 0)} M{x + 3} {118 - (8 if dx == 0 else 0)} L{x + 9} {118 - (8 if dx == 0 else 0)}" stroke="{ink}" stroke-width="3" stroke-linecap="round"></path>')
FIG['stitched_squad'] = (bg('square', '#24301c'), shadow(100) + _squad
    + stitches(92, 160, 92, 230, 6, '#e8dccb') + stitches(148, 160, 148, 230, 6, '#e8dccb')
    + stitches(110, 126, 130, 126, 3, '#e8dccb') + drip(92, 230, 18) + drip(148, 232, 14)
    + f'<path d="M58 150 L40 214 M182 150 L200 214" stroke="#323c25" stroke-width="16" stroke-linecap="round"></path>')

# Suture hound: three dogs and a lot of thread.
FIG['suture_hound'] = (bg('cookie', '#3a2418'), shadow(96)
    + ''.join(f'<rect x="{x}" y="212" width="16" height="56" rx="8" fill="{c}"></rect>' for x, c in ((56, '#8a6a4e'), (86, '#76593f'), (150, '#8a6a4e'), (180, '#76593f')))
    + f'<path d="M44 214 C44 176 80 158 120 158 C164 158 200 176 200 214 L190 222 C150 210 90 210 50 224 Z" fill="#9c7a5a"></path><path d="M120 158 C164 158 200 176 200 214 L190 222 C170 214 146 212 120 212 Z" fill="#7f6246"></path>'
    + stitches(96, 162, 96, 214, 5, '#f1ecd2') + stitches(146, 162, 146, 214, 5, '#f1ecd2')
    + ''.join(head(x, y, 22, '#a8865f', '#8a6a4e') + f'<path d="M{x - 20} {y + 4} L{x - 40} {y + 10} L{x - 20} {y + 16} Z" fill="#8a6a4e"></path><path d="M{x - 36} {y + 10} L{x - 22} {y + 12}" stroke="#f1ecd2" stroke-width="3"></path><circle cx="{x - 6}" cy="{y - 4}" r="4" fill="{ink}"></circle><path d="M{x + 4} {y - 22} L{x + 14} {y - 34} L{x + 16} {y - 18} Z" fill="#76593f"></path>'
              for x, y in ((70, 150), (120, 130), (170, 150)))
    + stitches(84, 160, 108, 146, 3, '#f1ecd2') + stitches(134, 146, 158, 160, 3, '#f1ecd2')
    + f'<path d="M200 194 C214 186 222 172 222 158" stroke="#9c7a5a" stroke-width="9" fill="none" stroke-linecap="round"></path>' + drip(96, 214, 16) + drip(146, 214, 22))

# Duct crawler: two people folded over each other.
FIG['vent_crawler'] = (bg('flower', '#1f262c'), shadow(100)
    + f'<rect x="26" y="96" width="188" height="120" rx="20" fill="#5c6670"></rect><rect x="26" y="96" width="188" height="120" rx="20" fill="none" stroke="#45505a" stroke-width="10"></rect>'
    + ''.join(f'<rect x="{x}" y="110" width="8" height="92" rx="4" fill="#45505a"></rect>' for x in (60, 90, 150, 180))
    + f'<path d="M40 200 C60 150 100 140 140 150 C180 160 200 186 204 210 Z" fill="#c99a7c"></path><path d="M60 196 C80 166 110 160 150 170 C180 178 196 196 200 210 Z" fill="#ab7f62"></path>'
    + limb(70, 180, 40, 250, 14, '#c99a7c', -10) + limb(110, 190, 96, 258, 14, '#ab7f62') + limb(150, 186, 166, 258, 14, '#c99a7c') + limb(190, 196, 214, 254, 14, '#ab7f62', 10)
    + ''.join(f'<path d="M{x} {y} L{x - 6} {y + 12} M{x} {y} L{x + 2} {y + 14} M{x} {y} L{x + 8} {y + 12}" stroke="#c99a7c" stroke-width="4" stroke-linecap="round"></path>' for x, y in ((40, 250), (96, 258), (166, 258), (214, 254)))
    + head(78, 156, 22, SKIN, SKIN_S) + head(170, 170, 20, '#c4bfb2', '#a9a497')
    + f'<circle cx="72" cy="154" r="4" fill="{ink}"></circle><circle cx="84" cy="154" r="4" fill="{ink}"></circle><path d="M70 168 L86 168" stroke="{ink}" stroke-width="3"></path>'
    + f'<path d="M162 168 L170 168 M174 168 L180 168" stroke="{ink}" stroke-width="3"></path><ellipse cx="172" cy="182" rx="6" ry="4" fill="{ink}"></ellipse>'
    + drip(120, 196, 18))

# Bone choir: nine throats in a single ribcage.
FIG['bone_choir'] = (bg('sunny', '#2a2430'), shadow(84) + legs('#d8d2c0', '#bab39f', 232, 40, 30, 14)
    + f'<path d="M66 240 C60 190 74 140 120 132 C166 140 180 190 174 240 Z" fill="#3d2a2a"></path>'
    + ''.join(f'<path d="M{120 - w} {y} Q120 {y + 14} {120 + w} {y}" stroke="#e8e2cf" stroke-width="7" fill="none" stroke-linecap="round"></path>' for y, w in ((150, 40), (170, 48), (190, 50), (210, 48), (228, 40)))
    + f'<rect x="116" y="138" width="8" height="100" rx="4" fill="#e8e2cf"></rect>'
    + ''.join(f'<g class="voice" style="animation-delay:{d}s"><ellipse cx="{x}" cy="{y}" rx="7" ry="9" fill="{ink}"></ellipse></g>' for x, y, d in ((96, 160, 0), (144, 160, .3), (90, 182, .6), (150, 182, .9), (96, 202, 1.2), (144, 202, 1.5), (100, 222, 1.8), (140, 222, 2.1), (120, 252, 2.4)))
    + limb(72, 150, 50, 226, 12, '#e8e2cf') + limb(168, 150, 190, 226, 12, '#d0c9b4')
    + head(120, 96, 34, '#e8e2cf', '#ccc5b0', 38)
    + f'<ellipse cx="106" cy="94" rx="9" ry="11" fill="{ink}"></ellipse><ellipse cx="134" cy="94" rx="9" ry="11" fill="{ink}"></ellipse>'
    + f'<rect x="106" y="114" width="28" height="14" rx="5" fill="{ink}"></rect><path d="M112 114 L112 128 M120 114 L120 128 M128 114 L128 128" stroke="#e8e2cf" stroke-width="3"></path>'
    + f'<g class="voice"><path d="M184 110 C194 120 194 136 184 146 M196 100 C212 116 212 140 196 156" stroke="#d6a3ff" stroke-width="4" fill="none" stroke-linecap="round"></path></g>')

# SCP-966: hairless, digitigrade, elongated face, needle teeth, five long claws
# per hand, light build. Only visible in infrared, so it is drawn in the false
# colours of an infrared camera, half there.
_IR, _IR_S, _IR_HOT = '#c24a8a', '#9a3470', '#ffd27a'
FIG['scp_966'] = (bg('sunny', '#160f24'), shadow(60)
    + '<g opacity=".88">'
    + f'<path d="M100 214 L86 240 L100 262 L90 272" stroke="{_IR}" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"></path>'
    + f'<path d="M140 214 L156 240 L142 262 L154 272" stroke="{_IR_S}" stroke-width="12" fill="none" stroke-linecap="round" stroke-linejoin="round"></path>'
    + cap(92, 126, 56, 100, _IR, _IR_S, 28)
    + ''.join(f'<path d="M{x} {y} L{x + 12} {y}" stroke="{_IR_HOT}" stroke-width="2" opacity=".5"></path>' for x, y in ((104, 146), (106, 156), (104, 166), (124, 146), (124, 156), (124, 166)))
    + limb(96, 136, 62, 208, 9, _IR, -10) + limb(144, 136, 178, 208, 9, _IR_S, 10)
    + ''.join(f'<path d="M{x} {y} L{x + dx} {y + 26}" stroke="#f1ecd2" stroke-width="2.5" stroke-linecap="round"></path>' for x, y, dx in ((62, 208, -10), (62, 208, -4), (62, 208, 2), (62, 208, 8), (62, 208, 14), (178, 208, -14), (178, 208, -8), (178, 208, -2), (178, 208, 4), (178, 208, 10)))
    + f'<path d="M100 120 C96 90 104 46 120 40 C136 46 144 90 140 120 C134 130 106 130 100 120 Z" fill="{_IR}"></path>'
    + f'<path d="M120 40 C136 46 144 90 140 120 C134 130 124 130 120 128 Z" fill="{_IR_S}"></path>'
    + f'<g class="glow"><ellipse cx="111" cy="78" rx="5" ry="3" fill="{_IR_HOT}"></ellipse><ellipse cx="129" cy="78" rx="5" ry="3" fill="{_IR_HOT}"></ellipse></g>'
    + f'<path d="M106 104 C112 118 128 118 134 104 Z" fill="{ink}"></path>'
    + f'<path d="M108 105 L110 113 L112 105 L114 114 L116 105 L118 115 L120 105 L122 115 L124 105 L126 114 L128 105 L130 113 L132 105" fill="none" stroke="#f1ecd2" stroke-width="1.8"></path>'
    + '</g>')

# SCP-457: a being made of fire that takes a roughly human shape.
_FLAME = '#ff9f1c'
FIG['scp_457'] = (bg('cookie', '#2a1008'), f'<ellipse cx="120" cy="272" rx="70" ry="10" fill="#ff5449" opacity=".35"></ellipse>'
    + '<g class="breathe">'
    + f'<path d="M64 272 C50 220 70 180 80 150 C70 120 86 96 100 86 C92 60 108 36 120 20 C132 36 148 60 140 86 C154 96 170 120 160 150 C170 180 190 220 176 272 Z" fill="#ff5449"></path>'
    + f'<path d="M120 20 C132 36 148 60 140 86 C154 96 170 120 160 150 C170 180 190 220 176 272 L120 272 Z" fill="#e0362c"></path>'
    + f'<path d="M80 272 C72 230 88 196 96 170 C90 146 100 124 108 114 C104 92 112 72 120 58 C128 72 136 92 132 114 C140 124 150 146 144 170 C152 196 168 230 160 272 Z" fill="{_FLAME}"></path>'
    + f'<path d="M120 58 C128 72 136 92 132 114 C140 124 150 146 144 170 C152 196 168 230 160 272 L120 272 Z" fill="#f08a10"></path>'
    + f'<path d="M98 272 C94 240 104 214 110 196 C108 176 114 160 120 150 C126 160 132 176 130 196 C136 214 146 240 142 272 Z" fill="#ffd23f"></path>'
    + f'<path d="M108 272 C108 252 114 236 120 226 C126 236 132 252 132 272 Z" fill="#fff3c4"></path>'
    + ''.join(f'<path d="M{x} {y} C{x - 8} {y - 14} {x + 4} {y - 24} {x} {y - 36} C{x + 10} {y - 24} {x + 14} {y - 10} {x} {y} Z" fill="#ffd23f" class="glow" style="animation-delay:{d}s"></path>' for x, y, d in ((70, 150, 0), (172, 146, .4), (96, 70, .8), (146, 72, .2)))
    + limb(84, 150, 48, 200, 18, '#ff5449', -10) + limb(156, 150, 192, 196, 18, '#e0362c', 10)
    + f'<path d="M48 200 C36 196 34 182 42 174 C46 186 52 190 48 200 Z M192 196 C204 190 206 176 198 170 C194 182 188 186 192 196 Z" fill="#ffd23f"></path>'
    + '</g>')

# SCP-610: the infection's rooted mass. A victim who stopped moving and took root:
# scar-like blemishes all over, flesh branching out of split skin, the growth
# spreading over the floor around it.
_F, _FS, _SCAR, _RAW = '#c8806a', '#a2604e', '#ecc6b4', '#7a1f17'


def _scars(points):
    return ''.join(f'<path d="M{x} {y} q{w / 2} -6 {w} 0" stroke="{_SCAR}" stroke-width="4" fill="none" stroke-linecap="round"></path>' for x, y, w in points)


FIG['scp_610'] = (bg('clover', '#2a1412'), shadow(104)
    + ''.join(f'<path d="M{x} 270 C{x + d * 20} 262 {x + d * 44} 268 {x + d * 66} 258" stroke="{_FS}" stroke-width="{w}" fill="none" stroke-linecap="round"></path>' for x, d, w in ((96, -1, 12), (144, 1, 12), (110, -1, 7), (132, 1, 7)))
    + '<g class="breathe">'
    + f'<path d="M58 270 C40 220 52 170 76 150 C70 120 92 96 118 98 C146 92 172 116 168 146 C196 166 204 222 184 270 Z" fill="{_F}"></path>'
    + f'<path d="M118 98 C146 92 172 116 168 146 C196 166 204 222 184 270 L120 270 Z" fill="{_FS}"></path>'
    + head(112, 84, 18, _F, _FS, 34)
    + limb(76, 160, 34, 128, 14, _F, -8) + limb(166, 150, 206, 110, 14, _FS, 10) + limb(150, 190, 212, 200, 12, _FS, 6)
    + f'<path d="M96 150 C88 130 104 116 116 128 C128 112 146 126 138 146 C132 168 104 170 96 150 Z" fill="{_RAW}"></path>'
    + ''.join(f'<path d="M{x} {y} C{x + dx / 2} {y - 30} {x + dx} {y - 34} {x + dx} {y - 58}" stroke="{_F}" stroke-width="9" fill="none" stroke-linecap="round"></path>'
              f'<circle cx="{x + dx}" cy="{y - 60}" r="8" fill="{_SCAR}"></circle>' for x, y, dx in ((104, 136, -26), (126, 132, 18), (118, 140, 2)))
    + _scars(((74, 196, 26), (132, 214, 30), (86, 236, 22), (150, 176, 20), (100, 62, 18), (40, 134, 14), (190, 120, 14)))
    + f'<ellipse cx="106" cy="80" rx="5" ry="3" fill="{ink}"></ellipse>'
    + '</g>')

# SCP-610 infected: a victim past the scar stage, faster than a person, features
# gone, a misshapen head, a third limb and flesh splitting open into branches.
FIG['scp_610_infected'] = (bg('cookie', '#2c1614'), shadow()
    + legs(_F, _FS, 228, 44, 24, 18)
    + '<g class="breathe">'
    + cap(80, 126, 80, 112, _F, _FS, 34)
    + head(118, 92, 24, _F, _FS, 36)
    + limb(84, 140, 52, 200, 16, _F, -12) + limb(156, 140, 192, 196, 16, _FS, 12) + limb(150, 170, 200, 150, 12, _FS, -6)
    + f'<path d="M126 128 C140 110 162 110 166 92 C170 110 158 128 140 140 Z" fill="{_RAW}"></path>'
    + limb(150, 116, 178, 70, 8, _F, 8) + f'<circle cx="178" cy="68" r="7" fill="{_SCAR}"></circle>'
    + _scars(((92, 160, 24), (120, 190, 26), (96, 212, 20), (104, 80, 20), (128, 104, 14)))
    + f'<path d="M116 70 C110 86 112 102 118 116 C124 102 126 86 120 70 Z" fill="{_RAW}"></path>'
    + '</g>')

# SCP-076-2: a lean man, olive skin, black hair, grey eyes, covered in tattoos of
# leering demonic faces; he draws a black, non-reflective blade from a small rift.
_OLIVE, _OLIVE_S, _TAT = '#b48a62', '#93704e', '#2a1d18'


def _tattoo_face(x, y, s=1.0):
    """A leering demonic face: horns, slanted eyes, a wide grin full of fangs."""
    def P(*pts):
        return ' '.join(f'{x + a * s:.1f},{y + b * s:.1f}' for a, b in pts)
    return (f'<polygon points="{P((-9, -4), (-12, -16), (-4, -8), (4, -8), (12, -16), (9, -4), (8, 6), (0, 12), (-8, 6))}" fill="{_TAT}" opacity=".85"></polygon>'
            f'<polygon points="{P((-7, -3), (-2, -1), (-6, 0))}" fill="#c84a2a"></polygon>'
            f'<polygon points="{P((7, -3), (2, -1), (6, 0))}" fill="#c84a2a"></polygon>'
            f'<polygon points="{P((-6, 3), (6, 3), (4, 5), (2, 3), (0, 6), (-2, 3), (-4, 5))}" fill="{_OLIVE}"></polygon>')


FIG['scp_076_2'] = (bg('square', '#16141a'), shadow()
    + legs('#2a2a30', '#202026', 222, 50, 22, 18)
    + '<g class="breathe">'
    + cap(84, 120, 72, 108, _OLIVE, _OLIVE_S, 30)
    + head(120, 84, 22, _OLIVE, _OLIVE_S, 26)
    + f'<path d="M98 76 C98 52 142 50 142 76 C134 66 108 64 98 76 Z" fill="#141014"></path>'
    + f'<ellipse cx="112" cy="86" rx="3" ry="2" fill="#9aa0a8"></ellipse><ellipse cx="128" cy="86" rx="3" ry="2" fill="#9aa0a8"></ellipse>'
    + limb(88, 134, 60, 196, 15, _OLIVE, -10) + limb(152, 134, 186, 168, 15, _OLIVE_S, 6)
    + ''.join(f'<path d="M{a} {b} q{c} {d} {e} {f}" stroke="{_TAT}" stroke-width="2.5" fill="none" opacity=".7"></path>' for a, b, c, d, e, f in ((92, 132, 14, 10, 28, 0), (120, 212, 10, -8, 24, 4), (64, 180, 6, 8, 4, 16), (160, 144, 8, 6, 18, 2)))
    + ''.join(_tattoo_face(x, y, s) for x, y, s in ((106, 152, 1.2), (134, 176, 1.1), (110, 204, 1.0), (70, 174, .8), (172, 156, .8)))
    + f'<ellipse cx="198" cy="150" rx="16" ry="20" fill="#000"></ellipse><ellipse cx="198" cy="150" rx="20" ry="24" fill="none" stroke="#6a4aa0" stroke-width="3" opacity=".7"></ellipse>'
    + f'<path d="M186 168 L218 86 L224 92 L194 172 Z" fill="#050506"></path>'
    + f'<path d="M58 200 L40 250 L46 252 L64 204 Z" fill="#050506"></path>'
    + '</g>')

# SCP-372: a long, thin body about 2 m from head to tail with eight pairs of
# narrow limbs, clinging to the wall; no eyes or ears, only a sensory organ.
# It is drawn half out of frame and blurred, as it is only ever seen at the edge.
_PJ, _PJ_S = '#6f7a6a', '#566052'
FIG['scp_372'] = (bg('flower', '#141a16'), shadow(60)
    + '<g class="breathe">'
    + f'<path d="M40 210 C70 190 90 150 110 120 C128 92 150 70 182 54" stroke="{_PJ}" stroke-width="22" fill="none" stroke-linecap="round"></path>'
    + f'<path d="M48 214 C78 194 98 154 118 124 C136 96 156 76 186 60" stroke="{_PJ_S}" stroke-width="9" fill="none" stroke-linecap="round"></path>'
    + ''.join(f'<path d="M{x} {y} l{-28 if i % 2 else 28} {-14 if i % 2 else 18} l{-10 if i % 2 else 10} {16}" stroke="{_PJ_S if i % 2 else _PJ}" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round"></path>'
              for i, (x, y) in enumerate(((56, 202), (62, 198), (80, 178), (86, 174), (98, 152), (104, 146), (116, 128), (122, 122), (130, 108), (136, 102), (148, 88), (154, 84), (166, 72), (172, 68), (40, 212), (46, 210))))
    + f'<ellipse cx="192" cy="50" rx="18" ry="12" fill="{_PJ}"></ellipse>'
    + f'<path d="M200 44 C214 40 220 48 214 56 C208 52 204 50 200 44 Z" fill="#c8d2b8"></path>'
    + f'<path d="M34 214 C22 222 14 236 18 250" stroke="{_PJ_S}" stroke-width="7" fill="none" stroke-linecap="round"></path>'
    + ''.join(f'<path d="M{x} {y} l18 0" stroke="#d8e4d0" stroke-width="2" opacity=".35" stroke-linecap="round"></path>' for x, y in ((150, 40), (24, 190), (196, 80), (60, 236)))
    + '</g>')

# SCP-1048-A: a bear the size of a teddy bear made entirely of human ears,
# shrieking. Drawn as a bear silhouette packed with ear shapes.
_EAR, _EAR_S, _EAR_D = '#e0a892', '#c4846e', '#8e5444'


def _ear(x, y, s=1.0, flip=False):
    k = -1 if flip else 1
    return (f'<path d="M{x} {y} c{8 * s * k} {-14 * s} {22 * s * k} {-8 * s} {18 * s * k} {6 * s} '
            f'c{-2 * s * k} {8 * s} {-10 * s * k} {8 * s} {-10 * s * k} {16 * s} c0 {6 * s} {-8 * s * k} {8 * s} {-10 * s * k} {2 * s} Z" '
            f'fill="{_EAR}" stroke="{_EAR_D}" stroke-width="2"></path>'
            f'<path d="M{x + 5 * s * k} {y - 1 * s} c{4 * s * k} {-6 * s} {10 * s * k} {-3 * s} {8 * s * k} {3 * s}" '
            f'stroke="{_EAR_S}" stroke-width="2.5" fill="none" stroke-linecap="round"></path>')


FIG['scp_1048_a'] = (bg('cookie', '#1c1214'), shadow(56)
    + '<g class="breathe">'
    + f'<ellipse cx="120" cy="190" rx="58" ry="52" fill="{_EAR_S}"></ellipse>'
    + f'<circle cx="120" cy="112" r="46" fill="{_EAR_S}"></circle>'
    + f'<circle cx="80" cy="74" r="20" fill="{_EAR_S}"></circle><circle cx="160" cy="74" r="20" fill="{_EAR_S}"></circle>'
    + f'<ellipse cx="74" cy="172" rx="16" ry="26" fill="{_EAR_S}" transform="rotate(30 74 172)"></ellipse>'
    + f'<ellipse cx="166" cy="172" rx="16" ry="26" fill="{_EAR_S}" transform="rotate(-30 166 172)"></ellipse>'
    + f'<ellipse cx="94" cy="236" rx="18" ry="14" fill="{_EAR_S}"></ellipse><ellipse cx="146" cy="236" rx="18" ry="14" fill="{_EAR_S}"></ellipse>'
    + ''.join(_ear(x, y, s, f) for x, y, s, f in (
        (74, 70, 1.1, False), (154, 70, 1.1, True), (92, 96, .9, False), (138, 96, .9, True),
        (100, 150, 1.0, False), (130, 160, 1.0, True), (88, 186, 1.1, False), (146, 190, 1.0, True),
        (112, 208, .9, False), (66, 166, .8, False), (172, 166, .8, True), (86, 232, .8, False), (150, 232, .8, True)))
    + '<ellipse cx="120" cy="124" rx="16" ry="20" fill="#2a0e10"></ellipse>'
    + '<ellipse cx="120" cy="130" rx="9" ry="10" fill="#5a1418"></ellipse>'
    + '<circle cx="104" cy="104" r="4" fill="#0d0607"></circle><circle cx="136" cy="104" r="4" fill="#0d0607"></circle>'
    + ''.join(f'<path d="M{x} {y} q{dx} {dy} {dx * 2} 0" stroke="#f1dedc" stroke-width="2.5" fill="none" opacity=".5" stroke-linecap="round"></path>'
              for x, y, dx, dy in ((150, 116, 10, -8), (156, 132, 12, -6), (70, 116, -10, -8), (64, 132, -12, -6)))
    + drip(112, 140, 16) + drip(128, 142, 10)
    + '</g>')

# SCP-1048-C: a bear the size of a teddy bear built from rusted scraps of metal.
_RUST, _RUST_S, _RUST_D = '#a65a32', '#7e4024', '#4e2614'
FIG['scp_1048_c'] = (bg('clover', '#14100e'), shadow(56)
    + '<g class="breathe">'
    + f'<path d="M66 150 L92 138 L150 140 L176 156 L170 226 L140 240 L96 238 L70 222 Z" fill="{_RUST_S}"></path>'
    + f'<path d="M80 154 L120 146 L118 196 L78 204 Z" fill="{_RUST}"></path>'
    + f'<path d="M124 150 L164 162 L160 214 L122 206 Z" fill="#8e6a52"></path>'
    + f'<path d="M84 236 L114 236 L112 254 L80 254 Z" fill="{_RUST_S}"></path><path d="M126 236 L158 236 L162 254 L128 254 Z" fill="{_RUST}"></path>'
    + f'<path d="M84 210 L156 216 L150 234 L92 232 Z" fill="{_RUST_D}"></path>'
    + f'<path d="M78 70 L162 66 L170 128 L120 140 L72 130 Z" fill="{_RUST}"></path>'
    + f'<path d="M78 70 L120 68 L118 104 L76 100 Z" fill="#c07040"></path>'
    + f'<path d="M66 52 L94 48 L96 76 L70 80 Z" fill="{_RUST_S}"></path><path d="M146 46 L174 52 L170 80 L144 76 Z" fill="#8e6a52"></path>'
    + f'<path d="M52 160 L72 150 L64 206 L46 200 Z" fill="{_RUST}"></path><path d="M188 160 L170 150 L176 206 L194 200 Z" fill="{_RUST_S}"></path>'
    + ''.join(f'<path d="M{x} {y} l6 10 l6 -10" stroke="#d8d2c8" stroke-width="2.5" fill="none" stroke-linejoin="round"></path>' for x, y in ((46, 204), (54, 204), (176, 204), (184, 204)))
    + '<rect x="96" y="92" width="14" height="10" rx="2" fill="#0d0907"></rect><rect x="130" y="90" width="14" height="10" rx="2" fill="#e8c349"></rect>'
    + '<path d="M100 116 L140 114 L136 124 L104 126 Z" fill="#0d0907"></path>'
    + ''.join(f'<path d="M{x} 116 l3 8 l3 -8" fill="#d8d2c8"></path>' for x in (106, 114, 122, 130))
    + ''.join(f'<circle cx="{x}" cy="{y}" r="2.6" fill="#d8b890"></circle>' for x, y in ((84, 76), (114, 74), (82, 96), (84, 160), (114, 152), (84, 198), (128, 156), (158, 166), (154, 208), (98, 226), (146, 228)))
    + ''.join(f'<path d="M{x} {y} l{a} {b}" stroke="{_RUST_D}" stroke-width="2" stroke-linecap="round"></path>' for x, y, a, b in ((96, 170, 14, 6), (136, 180, 10, 10), (90, 120, 8, -4), (150, 100, 6, 8)))
    + drip(90, 200, 14) + drip(150, 222, 12)
    + '</g>')
