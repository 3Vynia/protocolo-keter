"""Registry of the flat figures for make_art.py."""
import flat_more  # noqa: F401  (adds the game's own creatures to FIG)
from flat_figures import FIG

W, H = 420, 460
NAMES = {'agent': 'characters/field_agent', 'inv': 'characters/investigator', 'dclass': 'characters/d_class',
         'tech': 'characters/technician', '173': 'enemies/scp_173', '049': 'enemies/scp_049',
         '096': 'enemies/scp_096', '106': 'enemies/scp_106', '682': 'enemies/scp_682', '939': 'enemies/scp_939'}


def _svg(key):
    back, body = FIG[key]
    # No animations: the game animates the figures on its own.
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="-14 -6 268 293">'
            f'{back}{body}</svg>')


ART = {NAMES.get(k, 'enemies/' + k): (lambda k=k: _svg(k)) for k in FIG}
