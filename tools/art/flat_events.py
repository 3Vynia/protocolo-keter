"""Flat event illustrations (760 × 340). The four SCPs follow their
wiki files (see CREDITS.md); the rest are composed from the
flat_icons motifs over a tonal background."""
from flat_figures import blob
from flat_icons import M, c, p, r, st

W, H = 760, 340


def frame(bg, body, glow='#ffffff'):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
            f'<rect width="{W}" height="{H}" fill="{bg}"></rect>'
            f'<path d="{blob(380, 170, 210, 9, 12)}" fill="{glow}" opacity=".06"></path>'
            f'<path d="M0 270 C200 250 560 290 760 262 L760 340 L0 340 Z" fill="#000" opacity=".25"></path>{body}</svg>')


def put(motif, x, y, s, a, b, rot=0):
    return f'<g transform="translate({x} {y}) rotate({rot}) scale({s})">{M[motif](a, b)}</g>'


def scp_035():
    # White porcelain mask; a viscous liquid seeps from the eyes and mouth.
    body = (p('M300 60 C300 30 460 30 460 60 L460 170 C460 250 420 290 380 290 C340 290 300 250 300 170 Z', '#f4f1ea')
            + p('M380 30 C430 30 460 40 460 60 L460 170 C460 250 420 290 380 290 Z', '#d9d3c6')
            + p('M320 120 C334 98 362 98 370 124 C352 134 334 134 320 120 Z', '#1a1110')
            + p('M390 124 C398 98 426 98 440 120 C426 134 408 134 390 124 Z', '#1a1110')
            + p('M336 200 C356 230 404 230 424 200 C404 214 356 214 336 200 Z', '#1a1110')
            + ''.join(f'<rect x="{x}" y="{y}" width="9" height="{h}" rx="4.5" fill="#2a1a2a"></rect><circle cx="{x + 4.5}" cy="{y + h}" r="7" fill="#2a1a2a"></circle>'
                      for x, y, h in ((338, 128, 70), (420, 128, 50), (364, 214, 60), (398, 214, 40)))
            + r(250, 300, 260, 18, '#3d3231', 9))
    return frame('#22181c', body, '#d6a3ff')


def scp_294():
    # An ordinary coffee machine with a keypad of letters.
    body = (r(270, 30, 220, 280, '#7a8290', 24) + r(380, 30, 110, 280, '#626a78', 20)
            + r(296, 60, 168, 54, '#1c2a24', 12) + st('M312 88 L360 88', '#8fd88a', 6)
            + ''.join(r(300 + (i % 6) * 26, 132 + (i // 6) * 24, 20, 18, '#e8e4ef', 6) for i in range(24))
            + r(330, 238, 100, 56, '#1a1110', 14) + r(362, 258, 36, 34, '#f4f1ea', 8) + p('M362 262 L398 262 L398 270 L362 270 Z', '#6e3a24')
            + st('M378 236 C370 220 390 214 382 200', '#c9b8b4', 4))
    return frame('#1d2026', body, '#ffe08b')


def scp_500():
    # Small plastic bottle with red pills.
    body = (r(320, 80, 120, 180, '#f1dedc', 26) + r(380, 80, 60, 180, '#d8c2bf', 22)
            + r(310, 54, 140, 40, '#ffb4a9', 16) + r(336, 140, 88, 50, '#fff', 12)
            + r(350, 154, 60, 8, '#1a1110', 4) + r(350, 170, 40, 8, '#1a1110', 4)
            + ''.join(r(x, y, 44, 20, '#e0362c', 10, rot) + r(x + 22, y, 22, 20, '#a8221a', 10, rot, x + 22, y + 10) for x, y, rot in ((470, 250, -20), (520, 270, 15), (230, 262, 30))))
    return frame('#2a1414', body, '#ff8a7a')


def scp_914():
    # Huge clockwork mechanism: intake and output booths, the five-position
    # dial (Rough, Coarse, 1:1, Fine, Very Fine) and the key that winds it.
    body = (r(110, 70, 140, 220, '#8a6a44', 22) + r(130, 100, 100, 170, '#2a1d12', 16)
            + r(510, 70, 140, 220, '#8a6a44', 22) + r(530, 100, 100, 170, '#2a1d12', 16)
            + st('M250 120 C300 90 460 90 510 120', '#c87a3a', 12) + st('M250 240 C300 270 460 270 510 240', '#c87a3a', 12)
            + f'<g transform="translate(380 180)">' + ''.join(r(-10, -96, 20, 30, '#b08a3a', 6, a, 0, 0) for a in range(0, 360, 30)) + c(0, 0, 76, '#c9a22e')
            + c(0, 0, 54, '#4a3b00') + ''.join(c(46 * __import__('math').cos(__import__('math').radians(a)), 46 * __import__('math').sin(__import__('math').radians(a)), 6, '#f1dedc') for a in (-150, -120, -90, -60, -30))
            + r(-6, -44, 12, 44, '#ffb4a9', 6, -30, 0, 0) + c(0, 0, 12, '#c9a22e') + '</g>'
            + r(370, 40, 20, 50, '#e8c349', 8) + c(380, 34, 18, '#e8c349') + c(380, 34, 8, '#1a1d22'))
    return frame('#1f1a14', body, '#f5cf5a')


def scp_012():
    # Handwritten score "On Mount Golgotha", written in blood, out of its
    # iron-shielded box, which normally hangs in a darkened room.
    staves = ''.join(st(f'M262 {y} L498 {y}', '#8a7f72', 2) for y0 in (92, 162, 232) for y in range(y0, y0 + 40, 10))
    notes = ''.join(c(x, y, 7, '#8a1810') + st(f'M{x + 6} {y} L{x + 6} {y - 28}', '#8a1810', 3)
                    for x, y in ((290, 120), (322, 108), (356, 126), (390, 102), (428, 118), (300, 186), (340, 178), (372, 196),
                                 (300, 256), (330, 248)))
    drips = ''.join(r(x, y, 6, h, '#a8221a', 3) for x, y, h in ((356, 132, 40), (404, 200, 70), (336, 262, 30)))
    body = (st('M140 0 L170 76', '#5a5f68', 6) + st('M260 0 L230 76', '#5a5f68', 6)
            + r(120, 70, 160, 120, '#3a3f48', 14) + r(132, 82, 136, 96, '#14161a', 10)
            + r(240, 50, 280, 260, '#e8dcc0', 10, 3, 380, 180) + r(380, 50, 140, 260, '#d4c6a6', 8, 3, 380, 180)
            + f'<g transform="rotate(3 380 180)">{staves}{notes}{drips}</g>'
            + ''.join(r(x, 290, 10, 22, '#a8221a', 5) + c(x + 5, 314, 8, '#a8221a') for x in (300, 430)))
    return frame('#140f10', body, '#ff5449')


def scp_999():
    # Large translucent orange gelatinous mass, a dome about 2 m wide;
    # it lives on sweets and loves to play.
    body = (p('M150 286 C150 120 260 70 380 70 C500 70 610 120 610 286 Z', '#ff9a3c', ' opacity=".92"')
            + p('M380 70 C500 70 610 120 610 286 L380 286 Z', '#e07a22', ' opacity=".7"')
            + p('M210 230 C220 160 270 120 330 110 C280 140 250 180 240 236 Z', '#ffd3a0', ' opacity=".8"')
            + c(300, 150, 14, '#ffe6c8') + c(470, 190, 22, '#ffb870') + c(420, 240, 14, '#ffb870') + c(270, 250, 10, '#ffb870')
            + p('M610 286 C640 240 690 250 700 280 C680 270 650 272 610 286 Z', '#ff9a3c')
            + ''.join(r(x, y, 34, 18, col, 9, rot) + p(f'M{x} {y + 9} L{x - 12} {y} L{x - 12} {y + 18} Z', col)
                      + p(f'M{x + 34} {y + 9} L{x + 46} {y} L{x + 46} {y + 18} Z', col)
                      for x, y, rot, col in ((110, 296, -12, '#8fc4ff'), (640, 300, 10, '#ff8ab0'), (520, 310, -6, '#8fd88a'), (240, 312, 8, '#ffe08b'))))
    return frame('#2a1a10', body, '#ffb870')


def _eye_pod(x, base, tone):
    # Teardrop body about 30 cm tall, one blue eye, a wheel-like base.
    return (p(f'M{x} {base - 150} C{x + 30} {base - 100} {x + 60} {base - 70} {x + 60} {base - 40} '
              f'C{x + 60} {base - 6} {x + 32} {base + 4} {x} {base + 4} C{x - 32} {base + 4} {x - 60} {base - 6} {x - 60} {base - 40} '
              f'C{x - 60} {base - 70} {x - 30} {base - 100} {x} {base - 150} Z', tone)
            + c(x, base - 56, 30, '#f4f1ea') + c(x + 4, base - 56, 19, '#2f7fd8') + c(x + 6, base - 58, 9, '#0d1a2a') + c(x + 12, base - 66, 5, '#fff')
            + r(x - 30, base, 60, 22, '#3a3f48', 11) + c(x, base + 11, 8, '#8a8f98'))


def scp_131():
    # SCP-131-A (burnt orange) and SCP-131-B (mustard yellow), the "Eye Pods".
    body = _eye_pod(300, 250, '#c8602a') + _eye_pod(470, 262, '#d8b02e')
    return frame('#1a1d22', body, '#8fc4ff')


# The rest: background, and motifs (motif, x, y, scale, light, shadow, rotation).
SCENES = {
 'amnestic_clinic': ('#1d2a2a', [('pill', 300, 170, 1.6, '#8fc4ff', '#5f98d8', -10), ('syringe', 470, 160, 1.4, '#e8e4ef', '#c9c4d4', 20), ('brain', 600, 150, .8, '#d6a3ff', '#a874d8', 0)]),
 'blood_bank': ('#2a1414', [('drop', 260, 170, 1.4, '#e0362c', '#a8221a', 0), ('drop', 380, 150, 1.8, '#e0362c', '#a8221a', 0), ('drop', 500, 175, 1.3, '#a8221a', '#7a1f17', 0)]),
 'cafeteria': ('#2a2418', [('box', 260, 180, 1.2, '#c9a26b', '#a07a46', 0), ('knife', 400, 160, 1.2, '#e8eef2', '#b8c4cc', -20), ('teeth', 540, 170, 1.0, '#c76b66', '#a8524e', 0)]),
 'd_class_roster': ('#2a2014', [('paper', 380, 170, 1.8, '#f1dedc', '#c9b8b4', -6), ('skull', 560, 150, .8, '#ff9f1c', '#e08400', 0)]),
 'dead_radio': ('#1d2026', [('box', 360, 180, 1.4, '#55604a', '#3e4a2e', 0), ('mouth', 520, 130, .8, '#ffb4a9', '#d88a80', 0), ('skull', 230, 200, .9, '#c4bfb2', '#a9a497', 0)]),
 'decon_shower': ('#16302c', [('cloud', 380, 110, 1.6, '#cfe6e0', '#9fc4bc', 0), ('drop', 300, 220, .7, '#8fc4d6', '#5f98d8', 0), ('drop', 380, 240, .7, '#8fc4d6', '#5f98d8', 0), ('drop', 460, 220, .7, '#8fc4d6', '#5f98d8', 0)]),
 'elevator_shaft': ('#16181e', [('door', 380, 170, 2.0, '#6c717b', '#4a4f57', 0), ('arrow_down', 560, 170, .9, '#ffb000', '#d88a00', 0)]),
 'evacuation_list': ('#26201a', [('paper', 340, 170, 1.7, '#f1dedc', '#c9b8b4', 8), ('alarm', 520, 160, 1.0, '#ffb000', '#d88a00', 0)]),
 'feeding_time': ('#2a1418', [('teeth', 380, 170, 2.0, '#7a1f17', '#4a1712', 0), ('drop', 540, 220, .7, '#e0362c', '#a8221a', 0)]),
 'flooded_servers': ('#12222a', [('box', 260, 160, 1.4, '#4a5262', '#323846', 0), ('box', 420, 160, 1.4, '#4a5262', '#323846', 0), ('bolt', 560, 150, 1.1, '#ffe08b', '#d8b860', 0)]),
 'incinerator': ('#2a1610', [('flame', 380, 160, 2.0, '#ff9f1c', '#ff5449', 0), ('flame', 260, 200, 1.0, '#ffd23f', '#ff9f1c', 0), ('flame', 500, 200, 1.1, '#ffd23f', '#ff9f1c', 0)]),
 'last_call': ('#1d1a2a', [('mouth', 300, 170, 1.2, '#d6a3ff', '#a874d8', 0), ('box', 470, 180, 1.0, '#6c717b', '#4a4f57', 0)]),
 'last_confession': ('#1a1620', [('paper', 300, 170, 1.4, '#f1dedc', '#c9b8b4', -10), ('mouth', 470, 160, 1.0, '#ffb4a9', '#d88a80', 0)]),
 'locked_armory': ('#1f2428', [('door', 300, 170, 1.8, '#6c717b', '#4a4f57', 0), ('rifle', 500, 150, 1.4, '#a3aac2', '#7c84a0', -10), ('bullets', 520, 230, .7, '#e8c349', '#c9a22e', 0)]),
 'mirror_hall': ('#1c1e26', [('shadow', 300, 180, 1.6, '#3d3a4a', '#2b2840', 0), ('shadow', 460, 180, 1.6, '#2b2840', '#1a1820', 0)]),
 'operating_table': ('#16262a', [('bed', 380, 190, 2.2, '#e8f0ee', '#a8c4bc', 0), ('knife', 560, 130, .9, '#e8eef2', '#b8c4cc', 30), ('drop', 400, 140, .6, '#e0362c', '#a8221a', 0)]),
 'ration_crate': ('#26221a', [('box', 380, 180, 2.0, '#8a6a44', '#6e5234', 0)]),
 'scalpel_and_mirror': ('#1c1e26', [('knife', 300, 170, 1.6, '#e8eef2', '#b8c4cc', -20), ('eye', 480, 170, 1.3, '#d8e8e4', '#9fc4bc', 0)]),
 'sealed_door': ('#1f1c16', [('door', 380, 170, 2.1, '#8a6a44', '#5c4630', 0), ('chain', 380, 170, 1.4, '#a3aac2', '#7c84a0', 0)]),
 'test_chamber': ('#1d2026', [('target', 380, 170, 1.8, '#ffb4a9', '#d88a80', 0), ('eye', 560, 110, .8, '#e8e4ef', '#c9c4d4', 0)]),
 'the_double': ('#1c1820', [('shadow', 300, 180, 1.6, '#ff9f1c', '#e08400', 0), ('shadow', 460, 180, 1.6, '#c76b66', '#a8524e', 0)]),
 'the_nest': ('#1d1410', [('spiral', 380, 170, 2.0, '#7a3434', '#5a2424', 0), ('eye', 300, 230, .6, '#e8b0a0', '#c27f6f', 0), ('eye', 470, 110, .6, '#e8b0a0', '#c27f6f', 0)]),
 'the_recording': ('#1a1d22', [('box', 340, 180, 1.4, '#3d3231', '#2b2222', 0), ('mouth', 490, 160, .9, '#d6a3ff', '#a874d8', 0)]),
 'the_vote': ('#20201a', [('hand', 280, 180, 1.1, '#d9a07a', '#b7805c', -10), ('hand', 380, 160, 1.2, '#c4bfb2', '#a9a497', 0), ('hand', 480, 180, 1.1, '#ff9f1c', '#e08400', 10)]),
 'underground_chapel': ('#1d1620', [('flare', 300, 190, 1.0, '#e8dccb', '#bfb3a2', 0), ('flare', 460, 190, 1.0, '#e8dccb', '#bfb3a2', 0), ('skull', 380, 150, 1.0, '#e8e2cf', '#ccc5b0', 0)]),
 'wounded_guard': ('#1a1f2a', [('shield', 320, 170, 1.4, '#2f3f6e', '#243258', 0), ('bandage', 470, 170, 1.2, '#e8e4ef', '#c9c4d4', 0), ('drop', 400, 240, .6, '#e0362c', '#a8221a', 0)]),
}

def scp_330():
    # Small round stainless steel bowl of individually wrapped sweets with a
    # handwritten note taped to its side, on an office desk.
    wrappers = ''.join(r(x, y, 34, 18, col, 9, rot) + p(f'M{x} {y + 9} L{x - 12} {y} L{x - 12} {y + 18} Z', col)
                       + p(f'M{x + 34} {y + 9} L{x + 46} {y} L{x + 46} {y + 18} Z', col)
                       for x, y, rot, col in ((300, 132, -10, '#ff8ab0'), (346, 120, 6, '#8fc4ff'), (396, 126, -4, '#ffe08b'),
                                              (440, 134, 12, '#8fd88a'), (326, 146, 14, '#d6a3ff'), (412, 146, -14, '#ff8a7a')))
    body = (r(80, 236, 600, 30, '#5a3f2e', 10) + r(80, 256, 600, 84, '#3f2b20', 0)
            + wrappers
            + p('M250 150 L510 150 C506 214 452 246 380 246 C308 246 254 214 250 150 Z', '#c8ced6')
            + p('M380 150 L510 150 C506 214 452 246 380 246 Z', '#9aa2ad')
            + r(244, 144, 272, 14, '#e8edf2', 7)
            + r(300, 176, 120, 50, '#f4f1ea', 4, -3, 360, 200) + r(296, 172, 30, 10, '#e8dcc0', 2, -3)
            + st('M312 192 C322 186 330 196 340 190 C350 184 358 196 368 190 C378 184 388 194 398 190', '#1a1110', 3)
            + st('M312 208 C326 202 338 212 352 206 C362 202 372 210 380 206', '#1a1110', 3)
            + st('M392 206 L392 214 M400 206 L400 214', '#1a1110', 3))
    return frame('#1c1714', body, '#ffe08b')


def scp_005():
    # An ornate key, like a mass-produced key from the 1920s, on a hook in a
    # security post; a keypad and a padlock beside it.
    body = (r(120, 60, 520, 250, '#2e3440', 18) + r(150, 90, 120, 160, '#3c4452', 12)
            + ''.join(r(166 + (k % 3) * 32, 108 + (k // 3) * 32, 24, 24, '#5a6474', 6) for k in range(9))
            + c(210, 230, 8, '#8fd88a')
            + r(392, 70, 10, 40, '#8a8f99', 4)
            + p('M397 108 C380 108 370 122 370 138 C370 156 382 168 397 168 C412 168 424 156 424 138 C424 122 414 108 397 108 Z', '#e8c349')
            + c(397, 138, 13, '#2e3440')
            + r(390, 166, 14, 110, '#e8c349', 4) + r(404, 236, 24, 10, '#e8c349', 3) + r(404, 256, 18, 10, '#e8c349', 3)
            + st('M378 128 C382 118 390 112 398 112', '#fff2b0', 3)
            + r(520, 150, 80, 70, '#8a8f99', 14) + st('M536 152 C536 116 584 116 584 152', '#8a8f99', 12)
            + c(560, 182, 8, '#2e3440'))
    return frame('#151820', body, '#e8c349')


def scp_1025():
    # A thick hardcover of about 1,500 pages, "The Encyclopedia of Common
    # Diseases", in an open passcode-secured locker, with the test log taped up.
    body = (r(190, 40, 380, 290, '#3a4048', 14) + r(206, 56, 348, 258, '#22272d', 8)
            + r(560, 60, 50, 260, '#4a525c', 10, 8) + ''.join(c(585, 110 + k * 22, 6, '#1a1e24') for k in range(4))
            + r(300, 160, 200, 140, '#7a2a24', 10) + r(300, 160, 26, 140, '#5a1c18', 6) + r(330, 290, 166, 10, '#e8e0cc', 3)
            + r(350, 190, 120, 12, '#e8c349', 4) + r(350, 214, 90, 10, '#e8c349', 4) + r(350, 234, 104, 10, '#e8c349', 4)
            + r(230, 80, 90, 110, '#f4f1ea', 4, -4, 275, 135)
            + ''.join(st(f'M244 {y} L{306 - (y % 3) * 6} {y - 4}', '#8a7f72', 3) for y in (104, 120, 136, 152, 168))
            + r(220, 300, 330, 16, '#f4f1ea', 4))
    return frame('#14181c', body, '#8fd88a')


def scp_261():
    # A large black vending machine with no front glass panel and a small
    # keypad on the right side; snack packets inside, the tray lit.
    rows = ''.join(r(210 + col * 62, 74 + row * 62, 48, 44, colr, 8)
                   for row, cols in enumerate((('#e8c349', '#e8584a', '#7ac0e8'), ('#8fd88a', '#f29a3c', '#c78ad8'), ('#e8584a', '#1a1a1a', '#e8c349')))
                   for col, colr in enumerate(cols))
    body = (r(180, 40, 300, 290, '#121214', 14) + r(196, 58, 206, 200, '#26262b', 8) + rows
            + ''.join(r(204, 116 + k * 62, 190, 6, '#3a3a40', 3) for k in range(3))
            + r(414, 90, 50, 110, '#1e1e22', 8)
            + ''.join(r(422 + (k % 3) * 14, 100 + (k // 3) * 16, 10, 10, '#8fd88a', 3) for k in range(12))
            + r(420, 214, 38, 10, '#3a3a40', 4)
            + r(206, 272, 190, 40, '#060607', 8) + r(220, 284, 60, 22, '#e8c349', 5)
            + c(300, 290, 70, '#8fd88a').replace('fill="#8fd88a"', 'fill="#8fd88a" opacity=".06"'))
    return frame('#0e1012', body, '#8fd88a')


def scp_178():
    # White cardboard 3-D glasses, blue lens on the left and red on the
    # right, frame discoloured with age; behind, a tall shape leaning over.
    body = (p('M520 330 L540 120 C548 70 600 50 640 70 C660 82 664 110 650 140 L620 330 Z', '#30363f')
            + p('M600 90 C570 110 520 150 470 170', 'none', ' stroke="#1f2328" stroke-width="26" stroke-linecap="round"')
            + c(612, 96, 30, '#30363f')
            + r(140, 230, 480, 80, '#2a2e34', 16)
            + r(220, 150, 320, 90, '#ece6d6', 14) + r(220, 150, 320, 14, '#d8ceb4', 7)
            + r(244, 168, 116, 56, '#4a8ce0', 12) + r(400, 168, 116, 56, '#e0483c', 12)
            + r(244, 168, 116, 56, '#ffffff', 12).replace('fill="#ffffff"', 'fill="#ffffff" opacity=".18"')
            + r(366, 196, 28, 44, '#2a2e34', 8)
            + r(170, 162, 56, 14, '#ece6d6', 6, -8, 220, 170) + r(534, 162, 56, 14, '#ece6d6', 6, 8, 540, 170)
            + c(286, 190, 6, '#d8e8ff') + c(442, 190, 6, '#ffd8d4'))
    return frame('#121418', body, '#e0483c')


def scp_1048():
    # A small teddy bear, about 33 cm tall, standing in a corridor and waving;
    # a poster on the wall bans teddy bears from the site.
    fur, fur_s, muzzle = '#b98a5e', '#9a6e46', '#e0c49e'
    body = (r(120, 250, 520, 60, '#2a2e34', 12)
            + r(470, 70, 120, 150, '#e8e4dc', 8) + c(530, 130, 40, '#e0483c') + c(530, 130, 30, '#e8e4dc')
            + c(522, 118, 10, fur) + c(538, 118, 10, fur) + c(530, 134, 16, fur)
            + st('M502 102 L558 158', '#e0483c', 8)
            + ''.join(r(490, 186 + k * 12, 80 - k * 14, 6, '#8a8f99', 3) for k in range(2))
            + c(300, 230, 46, fur_s) + c(300, 222, 42, fur) + c(300, 232, 22, muzzle)
            + c(300, 150, 42, fur) + c(266, 116, 16, fur) + c(334, 116, 16, fur) + c(266, 116, 8, muzzle) + c(334, 116, 8, muzzle)
            + c(300, 162, 16, muzzle) + c(300, 156, 6, '#2a1a14') + c(284, 142, 5, '#1a1110') + c(316, 142, 5, '#1a1110')
            + st('M294 168 C298 172 302 172 306 168', '#2a1a14', 3)
            + p('M262 210 C244 196 238 176 246 160 L258 164 C254 178 260 192 272 202 Z', fur_s)
            + c(250, 160, 11, fur)
            + r(318, 204, 30, 18, fur_s, 9, 30, 330, 212)
            + c(280, 276, 16, fur_s) + c(320, 276, 16, fur_s)
            + st('M224 150 C216 156 216 166 222 172 M212 142 C200 152 200 170 210 180', '#f1dedc', 3))
    return frame('#15171c', body, '#e0c49e')


def scp_079():
    # A 1978 Exidy Sorcerer (a beige keyboard unit) wired by RF cable to a
    # 13-inch black-and-white television showing an ASCII X; batteries beside.
    xs = ''.join(f'<text x="{x}" y="{y}" font-family="monospace" font-size="15" fill="#e8ecef">X</text>'
                 for i in range(9) for x, y in ((332 + i * 12, 92 + i * 12), (428 - i * 12, 92 + i * 12)))
    body = (r(110, 250, 540, 60, '#2a2420', 10)
            + r(300, 60, 170, 140, '#3a3632', 18) + r(314, 74, 142, 112, '#101214', 14) + xs
            + r(314, 74, 142, 112, '#ffffff', 14).replace('fill="#ffffff"', 'fill="#ffffff" opacity=".05"')
            + c(486, 110, 6, '#8a8f99') + c(486, 132, 6, '#8a8f99') + r(330, 200, 110, 14, '#2a2622', 4)
            + r(220, 214, 220, 44, '#d8ccb0', 8) + r(220, 214, 220, 10, '#c4b696', 5)
            + ''.join(r(232 + (k % 12) * 16, 228 + (k // 12) * 12, 12, 8, '#8a8070', 2) for k in range(24))
            + st('M440 232 C480 232 490 210 470 200', '#1a1a1a', 4)
            + r(500, 200, 50, 54, '#2a3a2a', 6) + r(556, 210, 40, 44, '#2a3a2a', 6) + r(512, 192, 10, 8, '#8a8f99', 2) + r(566, 202, 10, 8, '#8a8f99', 2)
            + st('M200 250 L200 230 L230 232', '#1a1a1a', 3))
    return frame('#0f1112', body, '#e8ecef')


def scp_1499():
    # A Soviet GP-5 gas mask in an opened locked box: grey rubber hood, two
    # round eyepieces and a round filter canister; black towers beyond.
    towers = ''.join(r(x, y, w, 330 - y, '#07070a', 3) for x, y, w in ((120, 70, 22), (160, 40, 16), (580, 60, 26), (620, 90, 18), (540, 110, 14)))
    body = (towers
            + r(220, 200, 320, 110, '#3a2e24', 10) + r(236, 214, 288, 84, '#1a1410', 6)
            + p('M232 200 L528 200 L560 150 L264 150 Z', '#4a3a2e')
            + p('M300 120 C300 70 340 50 380 50 C420 50 460 70 460 120 L460 190 C460 226 430 250 380 250 C330 250 300 226 300 190 Z', '#6a6e68')
            + p('M300 120 C300 70 340 50 380 50 L380 250 C330 250 300 226 300 190 Z', '#5a5e58')
            + c(346, 140, 26, '#2a2d2a') + c(414, 140, 26, '#2a2d2a') + c(346, 140, 19, '#0d1012') + c(414, 140, 19, '#0d1012')
            + c(340, 134, 5, '#5a6a70') + c(408, 134, 5, '#5a6a70')
            + c(380, 222, 30, '#4a4e48') + c(380, 222, 22, '#3a3d38') + ''.join(c(380 + dx, 222 + dy, 3, '#1a1c1a') for dx, dy in ((-8, -8), (8, -8), (-8, 8), (8, 8), (0, 0)))
            + st('M310 110 C330 96 350 92 366 94', '#8a8e88', 3))
    return frame('#0a0a0d', body, '#8a8e88')


def scp_427():
    # Small spherical locket of ornately carved polished silver; open, a
    # small glowing orb at its centre. Beside it, the exposure log.
    glow = ''.join(f'<circle cx="400" cy="170" r="{rr}" fill="#fff3b0" opacity="{o}"></circle>' for rr, o in ((150, .05), (110, .08), (76, .12)))
    body = (r(110, 230, 540, 80, '#2a2f36', 16) + r(130, 214, 500, 40, '#4a5260', 12)
            + r(170, 70, 150, 190, '#e8e4dc', 6, -6, 245, 165)
            + ''.join(r(186, 96 + i * 22, 110 - (i % 3) * 18, 6, '#6a6f78', 3, -6, 245, 165) for i in range(6))
            + r(186, 228, 60, 6, '#a8221a', 3, -6, 245, 165)
            + glow
            + p('M330 170 A70 70 0 0 1 470 170 L452 170 A52 52 0 0 0 348 170 Z', '#c9ced6')
            + c(400, 190, 64, '#b8bec8') + c(400, 190, 48, '#2a2f36') + c(400, 190, 64, '#8a909a').replace('fill="#8a909a"', 'fill="none" stroke="#e8edf2" stroke-width="5"')
            + ''.join(st(f'M{400 + 56 * __import__("math").cos(a / 10)} {190 + 56 * __import__("math").sin(a / 10)} l6 6', '#e8edf2', 3) for a in range(0, 63, 7))
            + c(400, 190, 22, '#fff3b0') + c(400, 190, 12, '#ffffff')
            + st('M360 262 C380 280 420 280 440 262', '#c9ced6', 5))
    return frame('#141820', body, '#fff3b0')


def scene(key):
    bg, items = SCENES[key]
    return frame(bg, ''.join(put(*it) for it in items))


ART = {'events/scp_079': scp_079, 'events/scp_1499': scp_1499, 'events/scp_1048': scp_1048, 'events/scp_261': scp_261, 'events/scp_178': scp_178, 'events/scp_005': scp_005, 'events/scp_1025': scp_1025, 'events/scp_330': scp_330, 'events/scp_427': scp_427, 'events/scp_012': scp_012, 'events/scp_999': scp_999, 'events/scp_131': scp_131, 'events/scp_035': scp_035, 'events/scp_294': scp_294, 'events/scp_500': scp_500, 'events/scp_914': scp_914}
for _k in SCENES:
    ART['events/' + _k] = (lambda k=_k: scene(k))
