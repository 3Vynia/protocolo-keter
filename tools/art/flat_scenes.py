"""Flat scenes (1280 × 720) in Material Expressive style: a tunnel of
rounded frames receding into the distance, tonal colours and simply shaped objects.
The SCP cells follow their containment procedures (see CREDITS.md).
"""
from flat_figures import blob

W, H = 1280, 720
CX, CY = 640, 330
EYE = '''<g transform="translate({x} {y})"><path d="M-34 0 C-18 -22 18 -22 34 0 C18 22 -18 22 -34 0 Z" fill="{c}"></path><circle r="10" fill="{bg}"></circle><path d="M-34 -26 L34 26" stroke="{bg}" stroke-width="12" stroke-linecap="round"></path><path d="M-34 -26 L34 26" stroke="{c}" stroke-width="5" stroke-linecap="round"></path></g>'''
BLOOD, DARK = '#b8352a', '#6e1c15'


def tunnel(wall, deep, floor, steps=6):
    """Concentric frames towards the back, from the wall colour to the back colour."""
    def mix(a, b, t):
        a, b = int(a[1:], 16), int(b[1:], 16)
        return '#%02x%02x%02x' % tuple(int(((a >> s) & 255) * (1 - t) + ((b >> s) & 255) * t) for s in (16, 8, 0))
    out = f'<rect width="{W}" height="{H}" fill="{wall}"></rect>'
    for i in range(steps):
        t = (i + 1) / (steps + 1)
        w, h = W * (1 - t * .8), H * (1 - t * .78)
        out += (f'<rect x="{CX - w / 2}" y="{CY - h / 2}" width="{w}" height="{h}" rx="{70 * (1 - t) + 18}" fill="{mix(wall, deep, t)}"></rect>')
    # floor: a band that narrows towards the back
    out += f'<path d="M0 {H} L{CX - 150} {CY + 70} L{CX + 150} {CY + 70} L{W} {H} Z" fill="{floor}" opacity=".9"></path>'
    out += f'<path d="M{CX - 4} {CY + 70} L{CX + 4} {CY + 70} L{CX + 30} {H} L{CX - 30} {H} Z" fill="#000" opacity=".12"></path>'
    return out


def light(x, y, w, color='#fff6dc', cls=''):
    return (f'<rect x="{x - w / 2}" y="{y}" width="{w}" height="16" rx="8" fill="{color}"></rect>'
            f'<path d="M{x - w / 2} {y + 16} L{x + w / 2} {y + 16} L{x + w} {y + 260} L{x - w} {y + 260} Z" fill="{color}" opacity=".06"></path>')


def hand(x, y, s=1, c=BLOOD):
    return (f'<g transform="translate({x} {y}) scale({s})"><rect x="-18" y="-6" width="36" height="34" rx="14" fill="{c}"></rect>'
            + ''.join(f'<rect x="{dx - 4}" y="{-34 + abs(dx) * .3}" width="8" height="30" rx="4" fill="{c}"></rect>' for dx in (-14, -5, 4, 13))
            + f'<rect x="16" y="-2" width="20" height="8" rx="4" fill="{c}" transform="rotate(-30 16 2)"></rect></g>')


def splat(x, y, r, c=BLOOD):
    return f'<path d="{blob(x, y, r, 7, r * .25)}" fill="{c}"></path>' + ''.join(
        f'<circle cx="{x + dx * r / 20}" cy="{y + dy * r / 20}" r="{r * .12}" fill="{c}"></circle>' for dx, dy in ((30, -8), (-28, 12), (12, 30), (-6, -32)))


def drips(x, y, n, c=BLOOD, h=60):
    return ''.join(f'<rect x="{x + i * 14}" y="{y}" width="7" height="{h * (.4 + ((i * 37) % 10) / 12)}" rx="3.5" fill="{c}"></rect>' for i in range(n))


def door(x, y, w, h, c, s, ajar=False):
    out = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="18" fill="{s}"></rect><rect x="{x + 10}" y="{y + 10}" width="{w - 20}" height="{h - 10}" rx="12" fill="{c}"></rect>'
    out += f'<rect x="{x + w - 30}" y="{y + h / 2}" width="10" height="26" rx="5" fill="#e8c349"></rect>'
    if ajar:
        out += f'<rect x="{x + 10}" y="{y + 10}" width="{w * .3}" height="{h - 10}" rx="10" fill="#0d0908"></rect>'
    return out


def cable(x1, y1, x2, y2, sag, c='#141010'):
    return f'<path d="M{x1} {y1} Q{(x1 + x2) / 2} {max(y1, y2) + sag} {x2} {y2}" stroke="{c}" stroke-width="7" fill="none" stroke-linecap="round"></path>'


def gurney(x, y, sheet='#e8e4ef', stain=True):
    out = (f'<rect x="{x}" y="{y}" width="240" height="22" rx="11" fill="#8a8f99"></rect>'
           f'<rect x="{x + 20}" y="{y + 20}" width="10" height="70" rx="5" fill="#6c717b"></rect><rect x="{x + 210}" y="{y + 20}" width="10" height="70" rx="5" fill="#6c717b"></rect>'
           f'<path d="M{x + 6} {y + 2} C{x + 40} {y - 50} {x + 200} {y - 46} {x + 234} {y + 2} Z" fill="{sheet}"></path><ellipse cx="{x + 40}" cy="{y - 22}" rx="26" ry="20" fill="{sheet}"></ellipse>')
    if stain:
        out += f'<path d="{blob(x + 130, y - 18, 26, 6, 6)}" fill="{BLOOD}" opacity=".85"></path>'
    return out


def frame(content, dim=None):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{content}</svg>'


def zone_1():
    s = tunnel('#3a4150', '#0e0f14', '#262b36')
    s += light(CX, 40, 300) + light(CX, 190, 120, '#fff6dc')
    s += f'<circle cx="250" cy="120" r="26" fill="#ff5449"></circle><path d="M250 146 L150 420 L350 420 Z" fill="#ff5449" opacity=".07"></path>'
    s += cable(120, 0, 400, 30, 160) + cable(800, 0, 1100, 10, 120) + f'<circle cx="400" cy="30" r="6" fill="#ffe08b"></circle>'
    s += door(1040, 230, 170, 380, '#4a5262', '#323846', ajar=True) + f'<rect x="1046" y="470" width="70" height="22" rx="11" fill="#c99a7c"></rect><rect x="1020" y="474" width="30" height="14" rx="7" fill="{BLOOD}"></rect>'
    s += hand(120, 330) + hand(190, 300, .8) + splat(300, 500, 46) + drips(80, 400, 5)
    s += f'<g transform="rotate(-8 560 600)"><rect x="440" y="560" width="200" height="70" rx="20" fill="#5c6e86"></rect><circle cx="470" cy="642" r="16" fill="#1a1110"></circle><circle cx="610" cy="642" r="16" fill="#1a1110"></circle></g>'
    s += ''.join(f'<rect x="{x}" y="{y}" width="60" height="40" rx="6" fill="#efedf6" transform="rotate({r} {x} {y})"></rect>' for x, y, r in ((680, 640, 12), (760, 670, -20), (600, 680, 30)))
    s += f'<path d="M820 690 C900 600 980 520 {CX + 60} {CY + 90}" stroke="{DARK}" stroke-width="22" fill="none" stroke-linecap="round" opacity=".8"></path>'
    return frame(s)


def zone_2():
    s = tunnel('#2f4a4a', '#0b1414', '#223636')
    s += light(CX, 40, 320, '#d8fff2') + light(CX, 190, 120, '#d8fff2')
    s += f'<rect x="980" y="80" width="200" height="64" rx="32" fill="#a8d59e"></rect><rect x="1012" y="98" width="28" height="28" rx="6" fill="#1d3a1f"></rect><path d="M1026 102 L1026 122 M1016 112 L1036 112" stroke="#a8d59e" stroke-width="6"></path><text x="1110" y="123" font-family="sans-serif" font-size="30" font-weight="900" fill="#1d3a1f" text-anchor="middle">MED-4</text>'
    s += gurney(80, 540) + f'<rect x="250" y="500" width="24" height="60" rx="12" fill="#c99a7c" transform="rotate(20 262 500)"></rect>' + drips(262, 560, 3, BLOOD, 40)
    s += gurney(900, 560, '#d8e8e4')
    s += f'<rect x="420" y="200" width="6" height="400" rx="3" fill="#a3aac2"></rect><rect x="400" y="200" width="46" height="66" rx="14" fill="{DARK}"></rect>'
    s += f'<path d="M700 120 L840 120 L850 520 C830 500 800 530 780 500 C760 530 730 500 712 520 Z" fill="#cfe6e0" opacity=".8"></path><path d="M760 140 L790 400 L740 380 Z" fill="#2f4a4a"></path>'
    s += hand(560, 260, .9) + splat(600, 640, 40) + drips(140, 220, 4)
    return frame(s)


def zone_3():
    s = tunnel('#3a1d1d', '#090404', '#1f1010')
    for x, y, r in ((120, 100, 120), (1180, 140, 140), (200, 620, 100), (1100, 600, 120), (640, 40, 160)):
        s += f'<path d="{blob(x, y, r, 9, r * .12)}" fill="#7a3434"></path><path d="{blob(x + 14, y + 10, r * .7, 7, r * .1)}" fill="#8f4242"></path>'
    s += ''.join(f'<path d="M{x} 0 C{x + 20} 80 {x - 20} 140 {x + 6} {h}" stroke="#a04848" stroke-width="10" fill="none" stroke-linecap="round"></path><circle cx="{x + 6}" cy="{h}" r="9" fill="#a04848"></circle>' for x, h in ((380, 210), (520, 150), (760, 190), (900, 240)))
    s += ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#d9a86a"></circle><circle cx="{x - r * .3}" cy="{y - r * .3}" r="{r * .35}" fill="#f2d39a"></circle>' for x, y, r in ((160, 140, 14), (220, 90, 9), (1150, 180, 16), (1090, 120, 10), (240, 600, 12), (1060, 580, 13)))
    s += f'<path d="M0 640 C300 610 500 650 640 630 C800 610 1000 650 1280 620 L1280 720 L0 720 Z" fill="#0d1416"></path><path d="M100 660 C300 650 500 670 700 660" stroke="#2a3a3e" stroke-width="6" fill="none"></path>'
    s += f'<g transform="translate(820 640)"><rect x="-14" y="-40" width="28" height="44" rx="12" fill="#c99a7c"></rect>' + ''.join(f'<rect x="{dx - 4}" y="-66" width="8" height="30" rx="4" fill="#c99a7c"></rect>' for dx in (-10, -2, 6)) + '</g>'
    return frame(s)


def arena_173():
    s = tunnel('#4a4640', '#15130f', '#2e2b26')
    s += light(CX, 60, 260)
    s += f'<rect x="460" y="150" width="360" height="300" rx="30" fill="#5c5850"></rect><rect x="480" y="170" width="320" height="280" rx="20" fill="#2a2722"></rect>'
    s += f'<rect x="610" y="270" width="60" height="70" rx="18" fill="#e8c349"></rect><path d="M620 270 A20 20 0 0 1 660 270" stroke="#e8c349" stroke-width="10" fill="none"></path><rect x="634" y="292" width="12" height="24" rx="6" fill="#4a3b00"></rect>'
    s += f'<path d="{blob(640, 600, 190, 8, 26)}" fill="#5a2f1e" opacity=".9"></path><path d="{blob(600, 610, 110, 6, 18)}" fill="#6e3a24"></path>'
    s += f'<rect x="80" y="120" width="220" height="64" rx="32" fill="#ffe08b"></rect><text x="190" y="162" font-family="sans-serif" font-size="30" font-weight="900" fill="#3c2f00" text-anchor="middle">SCP-173</text>'
    s += f'<rect x="1020" y="110" width="160" height="110" rx="40" fill="#2e2b26"></rect>' + EYE.format(x=1100, y=165, c="#ffb4a9", bg="#2e2b26")
    return frame(s)


def arena_049():
    s = tunnel('#3d3a4a', '#0f0e14', '#28263a')
    s += light(CX, 50, 300, '#e8e4ff')
    s += f'<rect x="80" y="80" width="300" height="64" rx="32" fill="#c9b0e8"></rect><text x="230" y="122" font-family="sans-serif" font-size="24" font-weight="900" fill="#2b2240" text-anchor="middle">SITIO-19 · SECTOR 02</text>'
    s += f'<circle cx="1120" cy="110" r="28" fill="#ff5449"></circle><rect x="1040" y="150" width="160" height="40" rx="20" fill="#28263a"></rect>'
    s += gurney(120, 560, '#d6d0c4') + gurney(920, 570, '#cfc9bd')
    s += f'<rect x="560" y="180" width="160" height="80" rx="20" fill="#28263a"></rect><path d="M590 220 L690 220" stroke="#c9b0e8" stroke-width="6" stroke-linecap="round"></path>'
    s += f'<path d="M700 600 L760 640 M720 590 L790 620" stroke="#cfe3e8" stroke-width="6" stroke-linecap="round"></path>'
    return frame(s)


def arena_096():
    s = f'<rect width="{W}" height="{H}" fill="#3a3e44"></rect>'
    s += f'<path d="M180 80 L1100 80 L1240 700 L40 700 Z" fill="#4a4f57"></path><path d="M300 140 L980 140 L1060 560 L220 560 Z" fill="#555b64"></path>'
    s += f'<path d="M40 700 L220 560 L1060 560 L1240 700 Z" fill="#2e3238"></path>'
    s += ''.join(f'<rect x="{x}" y="{y}" width="120" height="40" rx="12" fill="#3a3e44"></rect><circle cx="{x + 60}" cy="{y + 20}" r="6" fill="#8fc4ff"></circle>' for x, y in ((300, 600), (540, 610), (780, 600), (420, 650), (680, 650)))
    s += ''.join(f'<path d="M{x1} {y1} L{x2} {y2}" stroke="#ff5449" stroke-width="3" opacity=".7"></path>' for x1, y1, x2, y2 in ((220, 300, 1060, 420), (220, 420, 1060, 300), (220, 480, 1060, 480), (220, 240, 1060, 240)))
    s += f'<path d="M1060 140 L1060 560" stroke="#6a7079" stroke-width="16"></path><path d="M1000 560 C1030 540 1050 520 1060 480" stroke="#2a2d33" stroke-width="30" fill="none" stroke-linecap="round" opacity=".6"></path>'
    s += f'<rect x="90" y="100" width="300" height="70" rx="35" fill="#ffdad5"></rect><text x="270" y="147" font-family="sans-serif" font-size="30" font-weight="900" fill="#690003" text-anchor="middle">SCP-096</text>' + EYE.format(x=150, y=135, c="#690003", bg="#ffdad5")
    return frame(s)


def arena_682():
    s = tunnel('#3c4630', '#0d1009', '#262e1e')
    s += ''.join(f'<rect x="{x}" y="{y}" width="140" height="110" rx="14" fill="#55604a"></rect><circle cx="{x + 14}" cy="{y + 14}" r="5" fill="#2e3326"></circle><circle cx="{x + 126}" cy="{y + 14}" r="5" fill="#2e3326"></circle>' for x, y in ((30, 60), (30, 200), (30, 340), (1110, 60), (1110, 200), (1110, 340)))
    s += f'<path d="M0 520 C240 500 460 540 640 520 C840 500 1040 540 1280 510 L1280 720 L0 720 Z" fill="#7a8f2a" opacity=".85"></path>'
    s += ''.join(f'<circle class="b" cx="{x}" cy="{y}" r="{r}" fill="#b8d43a" opacity=".8"></circle>' for x, y, r in ((200, 560, 14), (420, 600, 10), (760, 580, 18), (980, 620, 12), (1140, 560, 9), (600, 660, 11)))
    s += ''.join(f'<path d="M{x} 520 C{x - 20} 460 {x + 20} 420 {x} 360" stroke="#c8d88a" stroke-width="22" fill="none" stroke-linecap="round" opacity=".18"></path>' for x in (300, 640, 980))
    s += f'<rect x="470" y="90" width="340" height="70" rx="35" fill="#e8f0a0"></rect><text x="640" y="138" font-family="sans-serif" font-size="32" font-weight="900" fill="#2c3a18" text-anchor="middle">SCP-682 · HCl</text>'
    return frame(s)


def shop():
    s = tunnel('#4a3a2a', '#120d08', '#2e2418')
    s += light(CX, 50, 260, '#ffe7b0')
    for x0 in (60, 940):
        s += f'<rect x="{x0}" y="160" width="280" height="460" rx="20" fill="#3a2c1e"></rect>'
        for j, y in enumerate((220, 340, 460)):
            s += f'<rect x="{x0 + 10}" y="{y + 90}" width="260" height="14" rx="7" fill="#5c4630"></rect>'
            s += ''.join(f'<rect x="{x0 + 24 + k * 80}" y="{y + 20 + (k * 13 + j * 7) % 20}" width="66" height="{70 - (k * 13 + j * 7) % 20}" rx="12" fill="{c}"></rect>' for k, c in enumerate(('#c9a26b', '#8fc4ff', '#ff8a7a')))
    s += f'<rect x="440" y="560" width="400" height="120" rx="30" fill="#5c4630"></rect><rect x="440" y="560" width="400" height="26" rx="13" fill="#7a5e40"></rect>'
    return frame(s)


def rest():
    s = tunnel('#2f4a42', '#0b1412', '#223630')
    s += light(CX, 50, 280, '#d8fff2')
    s += gurney(80, 560, '#e8f0ee', False) + gurney(940, 560, '#e8f0ee', False)
    s += f'<rect x="520" y="200" width="240" height="320" rx="26" fill="#d8e8e4"></rect><rect x="540" y="220" width="200" height="130" rx="14" fill="#9fc4bc"></rect><rect x="540" y="370" width="200" height="130" rx="14" fill="#9fc4bc"></rect>'
    s += f'<rect x="610" y="250" width="60" height="60" rx="14" fill="#fff"></rect><path d="M640 262 L640 298 M622 280 L658 280" stroke="{BLOOD}" stroke-width="10" stroke-linecap="round"></path>'
    return frame(s)


def map_bg():
    s = f'<rect width="{W}" height="{H}" fill="#121a24"></rect>'
    s += ''.join(f'<path d="M{x} 0 L{x} {H}" stroke="#1d2a38" stroke-width="2"></path>' for x in range(0, W, 40))
    s += ''.join(f'<path d="M0 {y} L{W} {y}" stroke="#1d2a38" stroke-width="2"></path>' for y in range(0, H, 40))
    s += ''.join(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="24" fill="none" stroke="#2c4058" stroke-width="5"></rect>' for x, y, w, h in ((80, 80, 300, 180), (420, 60, 260, 240), (760, 90, 420, 160), (120, 330, 420, 260), (600, 360, 240, 280), (900, 300, 300, 320)))
    return frame(s)


ART = {"scenes/zone_1": zone_1, "scenes/zone_2": zone_2, "scenes/zone_3": zone_3,
       "scenes/arena_scp_173": arena_173, "scenes/arena_scp_049": arena_049, "scenes/arena_scp_096": arena_096,
       "scenes/arena_scp_682": arena_682, "scenes/shop": shop, "scenes/rest": rest, "scenes/map": map_bg}
