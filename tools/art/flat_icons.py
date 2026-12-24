"""Card illustrations (300 × 150) and flat icons. Each card shows a
motif of rounded shapes over a background shape in its type's tone; the
background shape varies with the card so they do not repeat."""
import json
import math
import pathlib
import random
import zlib

from flat_figures import blob

ink = '#1a1110'
DATA = pathlib.Path(__file__).resolve().parent.parent.parent / 'game/data'


def r(x, y, w, h, c, rad=None, rot=0, cx=None, cy=None):
    rad = min(w, h) / 2 if rad is None else rad
    t = f' transform="rotate({rot} {x + w / 2 if cx is None else cx} {y + h / 2 if cy is None else cy})"' if rot else ''
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rad}" fill="{c}"{t}></rect>'


def c(x, y, rr, col):
    return f'<circle cx="{x}" cy="{y}" r="{rr}" fill="{col}"></circle>'


def p(d, col, extra=''):
    return f'<path d="{d}" fill="{col}"{extra}></path>'


def st(d, col, w=6):
    return f'<path d="{d}" stroke="{col}" stroke-width="{w}" fill="none" stroke-linecap="round" stroke-linejoin="round"></path>'


# Motifs drawn around (0, 0), in about 120 × 110 px. a = light colour, b = shadow.
M = {
 'baton': lambda a, b: r(-60, -10, 120, 22, a, rot=-28, cx=0, cy=0) + r(-64, -12, 34, 26, b, rot=-28, cx=0, cy=0) + r(30, -40, 10, 40, b, rot=-28, cx=0, cy=0),
 'rifle': lambda a, b: r(-62, -14, 96, 20, a, 6) + r(30, -10, 40, 10, b, 4) + p('M-62 -4 L-80 18 L-56 22 L-44 6 Z', b) + r(-20, 6, 14, 26, b, 5, 14) + r(-6, -26, 30, 12, b, 5),
 'pistol': lambda a, b: r(-40, -26, 80, 24, a, 8) + p('M-36 -6 L-50 36 L-28 40 L-16 -6 Z', b) + r(-14, -2, 20, 6, ink, 3),
 'bullets': lambda a, b: ''.join(r(x, -30, 20, 56, a, 10) + r(x, 8, 20, 22, b, 4) + c(x + 10, 30, 4, ink) for x in (-46, -12, 22)),
 'grenade': lambda a, b: c(0, 10, 38, a) + p('M0 -28 A38 38 0 0 1 0 48 A24 38 0 0 0 0 -28 Z', b) + r(-12, -40, 24, 16, b, 5) + st('M12 -36 C30 -50 40 -36 30 -24', b, 6) + st('M-30 4 L30 4 M-30 20 L30 20', ink, 3),
 'shield': lambda a, b: p('M0 -48 C24 -38 40 -36 46 -36 L46 6 C46 34 24 50 0 58 C-24 50 -46 34 -46 6 L-46 -36 C-40 -36 -24 -38 0 -48 Z', a) + p('M0 -48 C24 -38 40 -36 46 -36 L46 6 C46 34 24 50 0 58 Z', b) + r(-26, -8, 52, 14, ink, 7, 0) ,
 'dodge': lambda a, b: st('M-50 30 C-20 30 -10 -30 30 -30', a, 14) + p('M24 -48 L54 -30 L24 -12 Z', a) + st('M-50 50 C-30 50 -20 30 0 30', b, 8),
 'net': lambda a, b: c(0, 0, 50, b) + ''.join(st(f'M{x} -48 L{x} 48', a, 4) for x in (-30, -10, 10, 30)) + ''.join(st(f'M-48 {y} L48 {y}', a, 4) for y in (-30, -10, 10, 30)) + f'<circle r="50" fill="none" stroke="{a}" stroke-width="8"></circle>',
 'syringe': lambda a, b: r(-50, -12, 80, 24, a, 8, -30, 0, 0) + r(-30, -8, 44, 16, b, 5, -30, 0, 0) + r(28, -3, 40, 6, '#e8f0f0', 3, -30, 0, 0) + r(-66, -16, 16, 32, b, 5, -30, 0, 0),
 'pill': lambda a, b: r(-50, -20, 100, 40, a, rot=-24, cx=0, cy=0) + p('M0 -20 L30 -20 A20 20 0 0 1 30 20 L0 20 Z', b, ' transform="rotate(-24)"') + c(-22, -22, 8, '#fff6dc'),
 'bandage': lambda a, b: r(-56, -18, 112, 36, a, rot=-30, cx=0, cy=0) + r(-18, -18, 36, 36, b, 6, -30, 0, 0) + ''.join(c(x, y, 3, ink) for x, y in ((-6, -4), (6, 2), (-2, 8), (4, -10))),
 'heart': lambda a, b: p('M0 46 C-50 14 -56 -18 -36 -36 C-20 -48 -6 -40 0 -26 C6 -40 20 -48 36 -36 C56 -18 50 14 0 46 Z', a) + p('M0 46 C50 14 56 -18 36 -36 C20 -48 6 -40 0 -26 Z', b),
 'flask': lambda a, b: r(-14, -50, 28, 40, b, 8) + p('M-14 -14 L-46 40 C-50 50 -44 54 -36 54 L36 54 C44 54 50 50 46 40 L14 -14 Z', a) + p('M-30 22 L30 22 L44 44 C46 50 42 54 36 54 L-36 54 C-42 54 -46 50 -44 44 Z', b) + c(-8, 36, 5, '#fff6dc') + c(10, 30, 3, '#fff6dc'),
 'cloud': lambda a, b: c(-30, 10, 28, a) + c(6, -8, 36, a) + c(38, 12, 26, a) + r(-58, 10, 120, 34, a) + r(-40, 26, 90, 18, b, 9),
 'skull': lambda a, b: c(0, -8, 44, a) + p('M0 -52 A44 44 0 0 1 0 36 A28 44 0 0 0 0 -52 Z', b) + r(-26, 22, 52, 28, a, 10) + c(-17, -6, 12, ink) + c(17, -6, 12, ink) + p('M0 8 L-7 22 L7 22 Z', ink) + st('M-12 34 L-12 48 M0 34 L0 48 M12 34 L12 48', ink, 4),
 'fist': lambda a, b: r(-40, -30, 80, 64, a, 24) + r(0, -30, 40, 64, b, 20) + ''.join(r(x, -40, 20, 28, a, 10) for x in (-40, -20, 0, 20)) + r(-52, -6, 28, 18, a, 9) + st('M-20 -16 L-20 0 M0 -16 L0 0 M20 -16 L20 0', b, 3),
 'knife': lambda a, b: p('M-56 30 L36 -36 C50 -46 62 -40 54 -28 L-38 40 Z', '#e8eef2') + p('M-56 30 L36 -36 L-38 40 Z', '#b8c4cc') + r(-74, 26, 40, 20, a, 9, -38, -54, 36) + r(-60, 20, 8, 32, b, 4, -38, -56, 36),
 'wrench': lambda a, b: r(-12, -30, 24, 90, a, 12, 36, 0, 0) + c(-28, -38, 28, a) + c(-18, -48, 14, '#1a1110') + c(-38, -28, 10, b),
 'turret': lambda a, b: r(-40, 20, 80, 30, b, 12) + r(-8, -6, 16, 30, b, 6) + c(0, -10, 30, a) + p('M0 -40 A30 30 0 0 1 0 20 A18 30 0 0 0 0 -40 Z', b) + r(10, -20, 60, 16, a, 8) + c(-4, -12, 8, '#ff5449'),
 'bolt': lambda a, b: p('M14 -56 L-34 8 L-4 8 L-16 56 L34 -10 L4 -10 Z', a) + p('M14 -56 L4 -10 L34 -10 L-16 56 L-4 8 Z', b, ' opacity=".55"'),
 'flame': lambda a, b: p('M0 -58 C34 -24 46 0 40 22 C34 46 -34 46 -40 22 C-46 0 -30 -18 -16 -30 C-10 -14 0 -10 0 -10 C-4 -30 -2 -46 0 -58 Z', a) + p('M0 -10 C20 6 24 24 18 34 C12 46 -12 46 -18 34 C-24 22 -14 8 0 -10 Z', b),
 'flare': lambda a, b: r(-16, -10, 32, 70, a, 10) + r(-16, 10, 32, 10, b, 2) + p('M0 -60 C18 -40 18 -24 0 -14 C-18 -24 -18 -40 0 -60 Z', '#ffd23f') + p('M0 -44 C8 -34 8 -26 0 -20 C-8 -26 -8 -34 0 -44 Z', '#fff6dc'),
 'torch': lambda a, b: r(-60, -14, 80, 28, a, 10) + r(14, -22, 30, 44, b, 10) + p('M44 -22 L100 -50 L100 50 L44 22 Z', '#fff6dc', ' opacity=".35"'),
 'sun': lambda a, b: ''.join(r(-6, -62, 12, 26, a, 6, ang, 0, 0) for ang in range(0, 360, 45)) + c(0, 0, 30, a) + p('M0 -30 A30 30 0 0 1 0 30 A18 30 0 0 0 0 -30 Z', b),
 'eye': lambda a, b: p('M-60 0 C-30 -40 30 -40 60 0 C30 40 -30 40 -60 0 Z', a) + c(0, 0, 22, b) + c(0, 0, 10, ink) + c(-6, -6, 4, '#fff'),
 'mouth': lambda a, b: p('M-56 -6 C-30 -34 30 -34 56 -6 C30 40 -30 40 -56 -6 Z', a) + p('M-40 -4 C-20 -18 20 -18 40 -4 C20 24 -20 24 -40 -4 Z', ink) + st('M-30 -6 L-24 4 L-16 -8 L-8 4 L0 -10 L8 4 L16 -8 L24 4 L30 -6', '#f1ecd2', 4),
 'brain': lambda a, b: c(-18, -6, 34, a) + c(18, -6, 34, b) + c(-2, 22, 24, a) + st('M0 -38 L0 30 M-30 -14 C-18 -20 -14 -4 -26 4 M28 -16 C16 -20 14 -2 26 6', ink, 4),
 'paper': lambda a, b: r(-40, -52, 80, 104, a, 12) + p('M18 -52 L40 -30 L18 -30 Z', b) + r(-26, -26, 40, 10, ink, 5) + r(-26, -6, 52, 12, ink, 2) + r(-26, 14, 30, 12, ink, 2) + r(-26, 32, 46, 8, b, 4),
 'spiral': lambda a, b: st('M0 0 C8 -8 16 2 10 12 C2 24 -18 18 -20 2 C-22 -20 4 -32 22 -22 C44 -10 40 24 18 36 C-10 52 -46 32 -44 -2 C-42 -36 -8 -54 22 -48', a, 10),
 'drop': lambda a, b: p('M0 -58 C30 -18 42 2 42 20 C42 42 22 56 0 56 C-22 56 -42 42 -42 20 C-42 2 -30 -18 0 -58 Z', a) + p('M0 -58 C30 -18 42 2 42 20 C42 42 22 56 0 56 Z', b) + c(-16, 18, 7, '#fff6dc'),
 'chain': lambda a, b: ''.join(f'<rect x="{x - 26}" y="-16" width="52" height="32" rx="16" fill="none" stroke="{a if i % 2 else b}" stroke-width="10" transform="rotate({-20 if i % 2 else 20} {x} 0)"></rect>' for i, x in enumerate((-42, 0, 42))),
 'door': lambda a, b: r(-40, -56, 80, 112, b, 14) + r(-30, -46, 60, 102, a, 10) + r(-30, -46, 18, 102, ink, 8) + c(18, 6, 6, '#e8c349'),
 'target': lambda a, b: c(0, 0, 50, a) + c(0, 0, 36, b) + c(0, 0, 22, a) + c(0, 0, 8, ink) + st('M0 -62 L0 -36 M0 36 L0 62 M-62 0 L-36 0 M36 0 L62 0', ink, 5),
 'teeth': lambda a, b: p('M-56 -20 C-30 -44 30 -44 56 -20 L56 0 L-56 0 Z', b) + p('M-56 20 C-30 44 30 44 56 20 L56 0 L-56 0 Z', b) + ''.join(p(f'M{x} -10 L{x + 8} 12 L{x + 16} -10 Z', '#f1ecd2') + p(f'M{x} 10 L{x + 8} -10 L{x + 16} 10 Z', '#e0d8bc') for x in (-48, -28, -8, 12, 32)),
 'hand': lambda a, b: r(-28, -6, 56, 58, a, 20) + r(0, -6, 28, 58, b, 14) + ''.join(r(x, -50 + abs(x + 4) * .25, 13, 52, a, 6.5) for x in (-28, -14, 0, 14)) + r(22, 4, 40, 14, a, 7, -30, 22, 10),
 'shadow': lambda a, b: p('M-30 56 C-34 10 -26 -20 0 -24 C26 -20 34 10 30 56 Z', b) + c(0, -38, 20, b) + c(-7, -40, 4, '#ff5449') + c(7, -40, 4, '#ff5449') + st('M30 56 C36 20 50 0 60 -6', b, 6),
 'gear': lambda a, b: ''.join(r(-9, -56, 18, 24, a, 6, ang, 0, 0) for ang in range(0, 360, 45)) + c(0, 0, 38, a) + p('M0 -38 A38 38 0 0 1 0 38 A24 38 0 0 0 0 -38 Z', b) + c(0, 0, 14, ink),
 'box': lambda a, b: r(-48, -28, 96, 76, a, 12) + r(0, -28, 48, 76, b, 10) + r(-52, -40, 104, 22, b, 8) + r(-10, -40, 20, 88, '#e8c349', 4),
 'question': lambda a, b: st('M-22 -22 C-22 -50 22 -50 22 -22 C22 -4 0 -2 0 18', a, 16) + c(0, 44, 10, a),
 'arrow_up': lambda a, b: p('M0 -56 L44 0 L18 0 L18 50 L-18 50 L-18 0 L-44 0 Z', a) + p('M0 -56 L44 0 L18 0 L18 50 L0 50 Z', b),
 'arrow_down': lambda a, b: p('M0 56 L44 0 L18 0 L18 -50 L-18 -50 L-18 0 L-44 0 Z', a) + p('M0 56 L44 0 L18 0 L18 -50 L0 -50 Z', b),
 'alarm': lambda a, b: p('M0 -54 C6 -54 10 -50 12 -46 L56 40 C60 48 54 54 46 54 L-46 54 C-54 54 -60 48 -56 40 L-12 -46 C-10 -50 -6 -54 0 -54 Z', a) + r(-7, -24, 14, 46, ink, 7) + c(0, 36, 8, ink),
 'bed': lambda a, b: r(-60, 0, 120, 26, a, 10) + r(-60, -26, 40, 26, b, 12) + r(-60, 20, 12, 36, b, 6) + r(48, 20, 12, 36, b, 6),
 'spikes': lambda a, b: ''.join(p(f'M{x} 40 L{x + 14} -40 L{x + 28} 40 Z', a if i % 2 else b) for i, x in enumerate((-56, -28, 0, 28))),
}

TYPE = {'attack': ('#4a1712', '#ff8a7a', '#d8604f'), 'defense': ('#15304d', '#8fc4ff', '#5f98d8'),
        'skill': ('#173a19', '#8fd88a', '#5fae5a'), 'power': ('#3d3000', '#f5cf5a', '#c9a22e'),
        'madness': ('#35184d', '#d6a3ff', '#a874d8'), 'curse': ('#2e2928', '#b9b2b0', '#8e8785')}

CARD_MOTIF = {
 'guilt': 'chain', 'infected_bite': 'teeth', 'dead_weight': 'chain', 'brass_splinter': 'knife', 'static': 'bolt',
 'golgotha_score': 'score', 'mimicked_voice': 'mouth', 'amnesia_haze': 'cloud', 'fist': 'fist', 'duck': 'dodge', 'bleed_for_it': 'drop', 'shiv': 'knife',
 'human_shield': 'shield', 'scrap_fight': 'fist', 'cheap_shot': 'fist', 'swallow_it': 'pill', 'last_words': 'mouth',
 'survivor': 'heart', 'expendable': 'skull', 'spite': 'flame', 'berserk': 'drop', 'cannon_fodder': 'skull', 'bite_back': 'teeth',
 'nothing_to_lose': 'shield', 'termination_order': 'paper', 'baton_strike': 'baton', 'take_cover': 'shield',
 'breaching_shot': 'rifle', 'double_tap': 'pistol', 'sweeping_fire': 'bullets', 'stun_grenade': 'grenade', 'toxic_dart': 'syringe',
 'quick_reload': 'bullets', 'combat_stimulant': 'syringe', 'cold_blood': 'drop', 'containment_net': 'net', 'amnestic_dose': 'pill',
 'seal_bulkhead': 'door', 'frenzied_assault': 'fist', 'rifle_butt': 'rifle', 'suppressive_burst': 'bullets',
 'advance_under_fire': 'bullets', 'ballistic_shield': 'shield', 'roll_aside': 'dodge', 'mark_target': 'target',
 'field_dressing': 'bandage', 'caustic_spray': 'flask', 'restraint_baton': 'baton', 'incendiary_round': 'flame', 'dig_in': 'shield',
 'steady_breathing': 'heart', 'barbed_rig': 'spikes', 'cornered': 'knife', 'shield_charge': 'shield', 'look_closer': 'eye',
 'emergency_override': 'door', 'tranquilizer': 'syringe', 'last_magazine': 'bullets', 'mercy_shot': 'pistol', 'nothing_left': 'skull',
 'quarantine_order': 'paper', 'burn_the_wing': 'flame', 'stolen_blood': 'drop', 'flood_with_gas': 'cloud', 'off_the_leash': 'teeth',
 'flare': 'flare', 'tactical_torch': 'torch', 'magnesium_rounds': 'flare', 'floodlight': 'sun', 'suppressing_fire': 'bullets',
 'breach_protocol': 'alarm', 'last_stand': 'shield', 'field_triage': 'bandage', 'scalpel': 'knife', 'step_back': 'dodge',
 'forbidden_insight': 'eye', 'cross_reference': 'paper', 'specimen_jar': 'flask', 'anatomy_lesson': 'knife', 'whispered_name': 'mouth',
 'sedate': 'syringe', 'unspeakable_truth': 'mouth', 'lucid_moment': 'brain', 'ritual_containment': 'net', 'knowledge_is_power': 'brain',
 'it_speaks_through_me': 'mouth', 'transcribe_the_screaming': 'paper', 'steady_hands': 'hand', 'dissection': 'knife',
 'the_pattern': 'spiral', 'forbidden_index': 'paper', 'redacted_truth': 'paper', 'psych_profile': 'brain', 'cognitohazard_slide': 'eye',
 'whispers': 'mouth', 'shaking_hands': 'hand', 'under_skin': 'spiral', 'let_it_in': 'door', 'wrong_shadow': 'shadow',
 'count_your_teeth': 'teeth', 'familiar_voice': 'mouth', 'raw_knuckles': 'fist', 'too_many_eyes': 'eye', 'you_are_the_door': 'door',
 'wrench': 'wrench', 'deploy_barrier': 'shield', 'sentry_gun': 'turret', 'spark_gap': 'bolt', 'patch_job': 'wrench', 'tripwire': 'chain',
 'overclock': 'gear', 'arc_welder': 'bolt', 'second_turret': 'turret', 'pressure_valve': 'gear', 'short_circuit': 'bolt',
 'cascade_failure': 'alarm', 'automated_defense': 'turret', 'reinforced_casing': 'shield', 'emp_charge': 'bolt', 'relay_turret': 'turret',
 'emp_burst': 'bolt', 'arc_lamp': 'sun',
}

# Per-card compositions: (main motif, second motif or None, effects). Every
# card gets its own combination, so cards that share a theme still differ.
CARD_ART = {
 'human_shield': ('shield', 'hand', ('blood',)), 'nothing_to_lose': ('shield', 'skull', ('cracks',)),
 'take_cover': ('shield', 'bullets', ('impact',)), 'ballistic_shield': ('shield', None, ('cracks', 'sparks')),
 'dig_in': ('shield', 'box', ('smoke',)), 'shield_charge': ('shield', None, ('lines', 'impact')),
 'last_stand': ('shield', 'knife', ('blood', 'cracks')), 'deploy_barrier': ('shield', 'wrench', ('glow',)),
 'reinforced_casing': ('shield', 'gear', ()),
 'mimicked_voice': ('mouth', 'ear', ('waves',)), 'last_words': ('mouth', 'skull', ('drips',)),
 'whispered_name': ('ear', 'mouth', ('smoke',)), 'unspeakable_truth': ('mouth', 'eye', ('eyes',)),
 'it_speaks_through_me': ('mouth', 'shadow', ('waves', 'drips')), 'whispers': ('mouth', None, ('many', 'waves')),
 'familiar_voice': ('radio', 'mouth', ('waves',)),
 'brass_splinter': ('knife', 'gear', ('blood',)), 'shiv': ('knife', None, ('blood',)), 'cornered': ('knife', 'shadow', ()),
 'scalpel': ('scalpel', None, ('glow',)), 'anatomy_lesson': ('scalpel', 'bone', ()), 'dissection': ('scalpel', 'wound', ('blood',)),
 'static': ('radio', 'bolt', ('lines',)), 'spark_gap': ('bolt', None, ('sparks',)), 'arc_welder': ('bolt', 'wrench', ('glow', 'sparks')),
 'short_circuit': ('bolt', 'battery', ('smoke',)), 'emp_charge': ('grenade', 'bolt', ('sparks',)), 'emp_burst': ('bolt', None, ('impact', 'waves')),
 'termination_order': ('paper', 'skull', ()), 'quarantine_order': ('paper', 'lock', ()), 'cross_reference': ('paper', 'eye', ()),
 'transcribe_the_screaming': ('paper', 'mouth', ('drips',)), 'forbidden_index': ('paper', 'spiral', ()), 'redacted_truth': ('paper', None, ('redact',)),
 'sweeping_fire': ('rifle', 'bullets', ('lines',)), 'quick_reload': ('bullets', 'hand', ()), 'suppressive_burst': ('bullets', None, ('impact',)),
 'advance_under_fire': ('dodge', 'bullets', ('lines',)), 'last_magazine': ('bullets', 'skull', ()), 'suppressing_fire': ('rifle', None, ('sparks', 'smoke')),
 'breaching_shot': ('rifle', 'door', ('impact',)), 'rifle_butt': ('rifle', 'teeth', ('blood',)),
 'fist': ('fist', None, ('impact',)), 'scrap_fight': ('fist', 'wrench', ()), 'cheap_shot': ('fist', None, ('lines',)),
 'frenzied_assault': ('fist', None, ('many', 'blood')), 'raw_knuckles': ('fist', None, ('blood', 'drips')),
 'infected_bite': ('teeth', 'drop', ('drips',)), 'bite_back': ('teeth', None, ('impact',)), 'off_the_leash': ('teeth', 'chain', ()),
 'count_your_teeth': ('teeth', None, ('many',)),
 'bleed_for_it': ('drop', 'knife', ()), 'berserk': ('drop', None, ('impact', 'blood')), 'cold_blood': ('drop', None, ('frost',)),
 'stolen_blood': ('drop', 'syringe', ()),
 'toxic_dart': ('syringe', None, ('drips',)), 'combat_stimulant': ('syringe', 'heart', ()), 'tranquilizer': ('syringe', None, ('lines',)),
 'sedate': ('syringe', 'brain', ()),
 'seal_bulkhead': ('door', 'lock', ()), 'emergency_override': ('door', 'alarm', ()), 'let_it_in': ('door', 'shadow', ()),
 'you_are_the_door': ('door', None, ('eyes', 'drips')),
 'look_closer': ('eye', None, ('glow',)), 'forbidden_insight': ('eye', 'brain', ()), 'cognitohazard_slide': ('eye', 'spiral', ()),
 'too_many_eyes': ('eye', None, ('many', 'eyes')),
 'sentry_gun': ('turret', None, ('sparks',)), 'second_turret': ('turret', None, ('many',)), 'automated_defense': ('turret', 'shield', ()),
 'relay_turret': ('turret', 'radio', ('waves',)),
 'guilt': ('chain', 'hand', ()), 'dead_weight': ('chain', 'skull', ()), 'tripwire': ('chain', 'grenade', ()),
 'duck': ('dodge', None, ('lines',)), 'roll_aside': ('dodge', None, ('smoke',)), 'step_back': ('dodge', 'teeth', ()),
 'expendable': ('skull', 'paper', ()), 'cannon_fodder': ('skull', None, ('many',)), 'nothing_left': ('skull', None, ('cracks', 'smoke')),
 'spite': ('flame', 'heart', ()), 'incendiary_round': ('flame', 'bullets', ()), 'burn_the_wing': ('flame', None, ('smoke', 'sparks')),
 'lucid_moment': ('brain', None, ('glow',)), 'knowledge_is_power': ('brain', 'bolt', ()), 'psych_profile': ('brain', 'paper', ()),
 'amnesia_haze': ('cloud', 'brain', ()), 'flood_with_gas': ('cloud', 'skull', ()),
 'swallow_it': ('pill', 'mouth', ()), 'amnestic_dose': ('pill', 'cloud', ()),
 'survivor': ('heart', 'bandage', ()), 'steady_breathing': ('heart', None, ('waves',)),
 'baton_strike': ('baton', None, ('impact',)), 'restraint_baton': ('baton', 'bolt', ()),
 'double_tap': ('pistol', None, ('sparks', 'lines')), 'mercy_shot': ('pistol', 'skull', ()),
 'containment_net': ('net', None, ()), 'ritual_containment': ('net', 'eye', ()),
 'field_dressing': ('bandage', None, ('blood',)), 'field_triage': ('bandage', 'syringe', ()),
 'caustic_spray': ('flask', None, ('drips', 'smoke')), 'specimen_jar': ('flask', 'eye', ()),
 'flare': ('flare', None, ('glow',)), 'magnesium_rounds': ('bullets', 'flare', ('glow',)),
 'floodlight': ('sun', None, ('glow',)), 'arc_lamp': ('sun', 'bolt', ()),
 'breach_protocol': ('alarm', None, ('waves',)), 'cascade_failure': ('alarm', 'gear', ('sparks',)),
 'steady_hands': ('hand', 'scalpel', ()), 'shaking_hands': ('hand', None, ('shake',)),
 'the_pattern': ('spiral', None, ('many',)), 'under_skin': ('wound', 'spiral', ()),
 'wrench': ('wrench', None, ('sparks',)), 'patch_job': ('wrench', 'bandage', ()),
 'overclock': ('gear', 'bolt', ('sparks',)), 'pressure_valve': ('gear', 'cloud', ()),
 'scar_tissue': ('wound', 'hand', ('drips',)), 'hypochondria': ('paper', 'drop', ('waves',)), 'ear_growth': ('ear', 'wound', ('drips',)), 'sharpened_toothbrush': ('knife', 'drop', ('blood',)), 'knuckle_down': ('fist', 'shield', ('cracks',)), 'broken_bottle': ('flask', 'knife', ('drips',)), 'cornered_animal': ('teeth', 'fist', ('shake',)), 'adrenaline_dump': ('syringe', 'heart', ('sparks',)), 'too_stubborn_to_die': ('heart', 'skull', ('glow',)), 'restraint_order': ('chain', 'paper', ('lines',)), 'eyewitness_report': ('paper', 'eye', ('waves',)), 'vivisection': ('scalpel', 'heart', ('blood',)), 'class_a_amnestic': ('pill', 'cloud', ('smoke',)), 'controlled_exposure': ('flask', 'eye', ('glow',)), 'o5_directive': ('paper', 'lock', ('redact',)), 'spare_parts': ('gear', 'box', ('sparks',)), 'plasma_cutter': ('torch', 'bolt', ('sparks',)), 'sentry_mode': ('turret', 'eye', ('lines',)), 'floodlights': ('sun', 'target', ('glow',)), 'reroute_power': ('battery', 'arrow_down', ('sparks',)), 'emergency_generator': ('battery', 'turret', ('impact',)),
 'rusty_spoon': ('knife', 'drop', ('sparks',)), 'headbutt': ('skull', None, ('impact', 'blood')), 'play_dead': ('skull', 'shield', ()),
 'scavenge': ('box', 'hand', ()), 'bloodlust': ('drop', 'fist', ('glow',)), 'dirty_fighting': ('fist', 'knife', ('blood',)),
 'grit_your_teeth': ('teeth', 'heart', ()), 'last_one_standing': ('skull', 'flame', ('impact',)),
 'field_notes': ('paper', 'hand', ()), 'autopsy': ('scalpel', 'skull', ()), 'containment_protocol': ('lock', 'net', ()),
 'hypothesis': ('brain', 'gear', ('sparks',)), 'sample_extraction': ('syringe', 'flask', ()), 'detached_observer': ('eye', 'paper', ()),
 'memetic_kill_agent': ('eye', 'skull', ('glow',)), 'glimpse_beyond': ('door', 'eye', ('eyes',)),
 'duct_tape': ('bandage', 'gear', ()), 'jury_rigged_mine': ('grenade', 'wrench', ()), 'work_light': ('torch', 'gear', ()),
 'capacitor_bank': ('battery', 'bolt', ()), 'turret_upgrade': ('turret', 'gear', ('sparks',)), 'vent_the_system': ('cloud', 'gear', ('lines',)),
 'lockdown': ('door', 'shield', ()), 'overload': ('bolt', 'skull', ('impact', 'sparks')), 'phantom_pain': ('hand', None, ('shake', 'drips')), 'flesh_growth': ('wound', 'drop', ('eyes',)),
 'stun_grenade': ('grenade', None, ('impact',)), 'barbed_rig': ('spikes', 'chain', ()), 'wrong_shadow': ('shadow', None, ('drips',)),
}



# New motifs used by the card compositions.
M['ear'] = lambda a, b: (p('M-10 -52 C30 -56 46 -30 40 -2 C36 18 18 22 14 40 C10 56 -14 58 -22 42', a)
    + p('M-10 -52 C30 -56 46 -30 40 -2 C36 18 18 22 14 40 C10 56 -14 58 -22 42 C-30 30 -36 -40 -10 -52 Z', a)
    + st('M-4 -30 C16 -34 24 -16 16 0 C10 10 0 8 2 20', b, 7))
M['radio'] = lambda a, b: (r(-44, -24, 88, 66, a, 12) + r(0, -24, 44, 66, b, 10) + st('M-30 -24 L-44 -60', a, 5)
    + c(-20, 10, 16, ink) + c(-20, 10, 7, b) + ''.join(r(8, y, 26, 5, ink, 2) for y in (-8, 4, 16, 28)))
M['lock'] = lambda a, b: (st('M-24 -6 L-24 -26 C-24 -58 24 -58 24 -26 L24 -6', b, 12) + r(-40, -10, 80, 64, a, 12)
    + r(0, -10, 40, 64, b, 10) + c(0, 16, 9, ink) + r(-4, 18, 8, 20, ink, 3))
M['bone'] = lambda a, b: (r(-46, -10, 92, 20, a, 10, -24, 0, 0) + ''.join(c(x, y, 13, a) for x, y in ((-50, 8), (-38, 28), (38, -28), (50, -8)))
    + r(-46, 2, 92, 8, b, 4, -24, 0, 0))
M['wound'] = lambda a, b: (p('M-56 -10 C-20 -34 20 -34 56 -10 C20 22 -20 22 -56 -10 Z', '#e7b3a6')
    + p('M-46 -8 C-16 -22 16 -22 46 -8 C16 10 -16 10 -46 -8 Z', '#7a1410')
    + ''.join(st(f'M{x} -24 L{x + 8} 8', '#2a1a18', 4) for x in (-36, -18, 0, 18)))
M['scalpel'] = lambda a, b: (r(-64, -6, 80, 14, a, 6, -18, 0, 0) + p('M16 -16 C40 -26 62 -18 66 -10 L18 2 Z', '#e8eef2', ' transform="rotate(-18)"')
    + p('M16 -6 L66 -10 L18 2 Z', '#b8c4cc', ' transform="rotate(-18)"'))
M['battery'] = lambda a, b: (r(-50, -26, 92, 52, a, 10) + r(-4, -26, 46, 52, b, 8) + r(42, -10, 12, 20, b, 4)
    + p('M-12 -16 L-28 4 L-16 4 L-22 18 L-4 -4 L-16 -4 Z', ink))

M['locket'] = lambda a, b: (''.join(f'<circle r="{rr}" fill="#fff3b0" opacity="{o}"></circle>' for rr, o in ((60, .1), (44, .16)))
    + c(0, 6, 40, '#b8bec8') + p('M-40 6 A40 40 0 0 1 40 6 Z', '#d8dde4') + c(0, 6, 28, '#2a2f36') + c(0, 6, 13, '#fff3b0') + c(0, 6, 6, '#fff')
    + st('M-14 -40 C-14 -54 14 -54 14 -40', '#c9ced6', 6))

BLOOD, BLOOD_DARK = '#b3261e', '#6e140e'


def _fx_back(fx, rng, a, b):
    out = ''
    if 'glow' in fx:
        out += ''.join(f'<circle r="{rr}" fill="{a}" opacity="{o}"></circle>' for rr, o in ((96, .08), (74, .12), (54, .16)))
    if 'impact' in fx:
        pts = ' '.join(f'{(78 if i % 2 else 40) * math.cos(i * math.pi / 8):.1f},{(62 if i % 2 else 32) * math.sin(i * math.pi / 8):.1f}' for i in range(16))
        out += f'<polygon points="{pts}" fill="{a}" opacity=".22"></polygon>'
    if 'smoke' in fx:
        out += ''.join(c(rng.randint(-110, 110), rng.randint(-50, 50), rng.randint(14, 30), '#8a8380') for _ in range(7)).replace('fill=', 'opacity=".22" fill=')
    return out


def _fx_front(fx, rng, a, b):
    out = ''
    if 'blood' in fx:
        for _ in range(9):
            x, y = rng.randint(-120, 120), rng.randint(-60, 60)
            out += c(x, y, rng.randint(3, 9), rng.choice((BLOOD, BLOOD_DARK)))
        x, y = rng.randint(-70, 70), rng.randint(-30, 30)
        out += p(f'M{x} {y} q12 -18 26 -4 q14 -10 10 8 q14 8 -4 14 q-6 14 -16 2 q-18 6 -16 -8 q-14 -8 0 -12 Z', BLOOD, ' opacity=".9"')
    if 'drips' in fx:
        for _ in range(5):
            x, h = rng.randint(-90, 90), rng.randint(16, 46)
            out += r(x - 3, -75, 6, h, BLOOD, 3) + c(x, -75 + h, 5, BLOOD)
    if 'sparks' in fx:
        for _ in range(9):
            ang = rng.uniform(0, 2 * math.pi); d0 = rng.randint(40, 60); d1 = d0 + rng.randint(12, 26)
            out += st(f'M{d0 * math.cos(ang):.0f} {d0 * math.sin(ang):.0f} L{d1 * math.cos(ang):.0f} {d1 * math.sin(ang):.0f}', '#ffd23f', 4)
    if 'cracks' in fx:
        for _ in range(3):
            x, y = rng.randint(-100, 100), rng.randint(-50, 50)
            d = f'M{x} {y}' + ''.join(f' l{rng.randint(-18, 18)} {rng.randint(6, 18) * rng.choice((-1, 1))}' for _ in range(4))
            out += st(d, ink, 3)
    if 'lines' in fx:
        out += ''.join(st(f'M{-140 + i * 6} {y} L{-90 + i * 4} {y}', a, 4) for i, y in enumerate((-40, -18, 6, 30, 50)))
    if 'waves' in fx:
        out += ''.join(f'<path d="M{70 + i * 16} -30 Q{86 + i * 16} 0 {70 + i * 16} 30" stroke="{a}" stroke-width="5" fill="none" opacity="{.8 - i * .2}" stroke-linecap="round"></path>' for i in range(3))
    if 'eyes' in fx:
        for _ in range(5):
            x, y, s = rng.randint(-125, 125), rng.randint(-60, 60), rng.randint(6, 10)
            out += p(f'M{x - s * 1.6} {y} Q{x} {y - s * 1.4} {x + s * 1.6} {y} Q{x} {y + s * 1.4} {x - s * 1.6} {y} Z', '#f1ecd2') + c(x, y, s * .55, ink)
    if 'redact' in fx:
        out += ''.join(r(-46, y, w, 12, ink, 2) for y, w in ((-30, 70), (-10, 90), (12, 60), (32, 80)))
    if 'frost' in fx:
        for _ in range(10):
            x, y = rng.randint(-120, 120), rng.randint(-60, 60)
            out += st(f'M{x - 5} {y} L{x + 5} {y} M{x} {y - 5} L{x} {y + 5}', '#e8f4ff', 2)
    return out


def _place(motif, a, b, x, y, scale, rot=0, extra=''):
    return f'<g transform="translate({x} {y}) rotate({rot}) scale({scale})"{extra}>{M[motif](a, b)}</g>'


def card(card_id, kind):
    surface, light, shade = TYPE[kind]
    seed = zlib.crc32(card_id.encode())
    rng = random.Random(seed)
    lobes, rot = 4 + seed % 9, seed % 90
    x = 150 + (seed >> 8) % 60 - 30
    back = f'<path d="{blob(x, 75, 92, lobes, 9, rot)}" fill="{shade}" opacity=".35"></path>'
    dots = ''.join(f'<circle cx="{(seed >> (i * 3)) % 300}" cy="{(seed >> (i * 2 + 5)) % 150}" r="{3 + i % 3}" fill="{light}" opacity=".25"></circle>' for i in range(6))
    main, second, fx = CARD_ART.get(card_id, (CARD_MOTIF.get(card_id, 'question'), None, ()))
    tilt = (seed >> 4) % 21 - 10
    body = _fx_back(fx, rng, light, shade)
    mx = -34 if second else 0
    if 'many' in fx:
        body += ''.join(_place(main, light, shade, mx + dx, dy, .55, tilt + dr) for dx, dy, dr in ((-58, -14, -14), (8, 18, 6), (68, -16, 18)))
    else:
        if 'shake' in fx:
            body += ''.join(_place(main, light, shade, mx + dx, 0, .95, tilt + dr, ' opacity=".3"') for dx, dr in ((-14, -8), (14, 8)))
        body += _place(main, light, shade, mx, 0, .95, tilt)
    if second:
        body += _place(second, light, shade, 70, 14, .6, -tilt)
    body += _fx_front(fx, rng, light, shade)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="300" height="150" viewBox="0 0 300 150">'
            f'<rect width="300" height="150" fill="{surface}"></rect>{back}{dots}'
            f'<g transform="translate(150 75)">{body}</g></svg>')


# Icons for statuses, intents and rooms: the motif alone, on a transparent background.
ICON = {
 'attack': ('knife', '#ff8a7a', '#d8604f'), 'block': ('shield', '#8fc4ff', '#5f98d8'), 'defend': ('shield', '#8fc4ff', '#5f98d8'),
 'boss': ('skull', '#ff5449', '#c62a22'), 'elite': ('skull', '#ffb4a9', '#d88a80'), 'breach': ('alarm', '#ffb000', '#d88a00'),
 'buff': ('arrow_up', '#8fd88a', '#5fae5a'), 'debuff': ('arrow_down', '#d6a3ff', '#a874d8'), 'combat': ('knife', '#e8dccb', '#bfb3a2'),
 'event': ('question', '#ffe08b', '#d8b860'), 'fortify': ('shield', '#a3c9ff', '#e8c349'), 'poison': ('drop', '#8fd88a', '#5fae5a'),
 'regen': ('heart', '#8fd88a', '#5fae5a'), 'rest': ('bed', '#a8d5c8', '#7aa89a'), 'resolve': ('fist', '#ffe08b', '#d8b860'),
 'sanity': ('brain', '#d6a3ff', '#a874d8'), 'shop': ('box', '#c9a26b', '#a07a46'), 'supplies': ('box', '#c9a26b', '#a07a46'),
 'strength': ('fist', '#ff8a7a', '#d8604f'), 'summon': ('hand', '#c4bfb2', '#a9a497'), 'thorns': ('spikes', '#e8e2cf', '#b8b09a'),
 'turret': ('turret', '#a3aac2', '#7c84a0'), 'vulnerable': ('target', '#ff8a7a', '#d8604f'), 'weak': ('arrow_down', '#ff8a7a', '#d8604f'),
}

RELIC = {
 'riot_plate': 'shield', 'adrenal_pump': 'syringe', 'interview_tape': 'paper', 'bone_charm': 'teeth', 'dead_mans_tags': 'chain',
 'field_rations': 'box', 'amnestic_ampoules': 'pill', 'cracked_visor': 'eye', 'gas_mask': 'skull', 'spent_casing': 'bullets',
 'cattle_prod': 'bolt', 'siren_tooth': 'teeth', 'black_box': 'box', 'clockwork_key': 'gear', 'saints_finger': 'hand',
 'scp_131': 'eye_pod', 'research_log': 'paper', 'prison_tattoo': 'spiral', 'jury_rig': 'wrench', 'lavender_sachet': 'flower', 'scp_500': 'pill',
 'lead_lined_case': 'box', 'flare_pack': 'flare', 'scp_427': 'locket',
 'tourniquet': 'bandage', 'night_vision': 'eye', 'thermos': 'flask', 'keycard_level_4': 'lock', 'broken_radio': 'radio', 'o5_seal': 'paper',
}
M['flower'] = lambda a, b: st('M0 56 L0 -10', '#5a8a4a', 7) + ''.join(c(dx, dy, 9, '#9a6cd8' if i % 2 else '#8a5cc8') for i, (dx, dy) in enumerate(((0, -50), (-8, -36), (8, -32), (-6, -20), (6, -14)))) + r(-30, 10, 60, 46, a, 18) + r(0, 10, 30, 46, b, 14)
M['eye_pod'] = lambda a, b: (p('M0 -58 C14 -36 30 -22 30 4 C30 30 16 36 0 36 C-16 36 -30 30 -30 4 C-30 -22 -14 -36 0 -58 Z', '#c8602a')
    + c(0, 4, 14, '#f4f1ea') + c(2, 4, 9, '#2f7fd8') + c(3, 3, 4, '#0d1a2a') + r(-16, 36, 32, 12, '#3a3f48', 6))
M['score'] = lambda a, b: (r(-40, -50, 80, 100, '#e8dcc0', 8) + r(0, -50, 40, 100, '#d4c6a6', 6)
    + ''.join(st(f'M-32 {y} L32 {y}', '#8a7f72', 2) for y in (-34, -26, -18, 6, 14, 22))
    + ''.join(c(x, y, 5, '#a8221a') for x, y in ((-20, -26), (-2, -32), (16, -20), (-14, 14), (8, 10)))
    + r(10, 26, 5, 22, '#a8221a', 2))
RARITY = {'common': '#3d3231', 'uncommon': '#1f3a57', 'rare': '#4a3b00', 'starter': '#3d2a2a'}


def icon(key):
    motif, a, b = ICON[key]
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="-64 -64 128 128">'
            f'<g transform="scale(.92)">{M[motif](a, b)}</g></svg>')


def relic(key, rarity):
    back = RARITY.get(rarity, '#3d3231')
    seed = zlib.crc32(key.encode())
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="-64 -64 128 128">'
            f'<path d="{blob(0, 0, 60, 5 + seed % 8, 5, seed % 60)}" fill="{back}"></path>'
            f'<g transform="scale(.72)">{M[RELIC[key]]("#f1dedc", "#c9b8b4")}</g></svg>')


def _load(folder):
    out = []
    for f in sorted((DATA / folder).glob('*.json')):
        out += json.loads(f.read_text())
    return out


ART = {}
for _c in _load('cards'):
    ART['cards/' + _c['id']] = (lambda i=_c['id'], k=_c['type']: card(i, k))
for _k in ICON:
    ART['icons/' + _k] = (lambda k=_k: icon(k))
for _r in _load('relics'):
    ART['icons/' + _r['id']] = (lambda k=_r['id'], rr=_r.get('rarity', 'common'): relic(k, rr))
