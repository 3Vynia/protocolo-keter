"""Game icon (512 × 512): the eye inside the triangle over a door."""
from kit import *

VIGNETTE = ('<radialGradient id="vig" cx="50%" cy="45%" r="75%"><stop offset="0.35" stop-color="#000" stop-opacity="0"/>'
            '<stop offset="1" stop-color="#000" stop-opacity="0.88"/></radialGradient>')


def glow(x, y, rx, ry, color, opacity, blur="blur40"):
    return (f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" opacity="{opacity}" '
            f'filter="url(#{blur})"/>')

ART = {}


def icon():
    b = '<rect width="512" height="512" rx="96" fill="#140a0b"/>'
    b += glow(256, 270, 220, 200, "#a3241b", 0.75, "blur40")
    b += group('<rect x="136" y="96" width="240" height="340" rx="10" fill="#3a3d42"/>', "armor")
    b += '<rect x="160" y="120" width="192" height="292" fill="#0d0b0c"/>'
    b += "".join(f'<path d="M{160 + i * 40},436l14,-18h20l-14,18z" fill="#e0b020"/>' for i in range(5))
    b += '<path d="M256,150L340,300H172Z" fill="none" stroke="#e9dcc0" stroke-width="12" stroke-linejoin="round"/>'
    b += eye(256, 250, 24, "#b8321f")
    b += drips(256, 302, 70, 4, 60, 3, "#8c1913")
    return svg(512, 512, b, VIGNETTE)


ART["brand/icon"] = icon


def _scp_mark(fill, stroke=""):
    """SCP Foundation logo (SCP Wiki, CC BY-SA 3.0), drawn anew:
    outer ring split in three, three arrows pointing to the centre and an inner circle."""
    c = 256
    out = ""
    paint = f'fill="{fill}"' + (f' stroke="{stroke}" stroke-width="2"' if stroke else "")
    # Outer ring in three arcs, with a gap for each arrow.
    for k in range(3):
        a0 = math.radians(-90 + k * 120 + 17)
        a1 = math.radians(-90 + (k + 1) * 120 - 17)
        r_out, r_in = 232, 186
        large = 1 if (a1 - a0) > math.pi else 0
        out += (f'<path d="M{c + math.cos(a0) * r_out:.1f},{c + math.sin(a0) * r_out:.1f} '
                f'A{r_out},{r_out} 0 {large} 1 {c + math.cos(a1) * r_out:.1f},{c + math.sin(a1) * r_out:.1f} '
                f'L{c + math.cos(a1) * r_in:.1f},{c + math.sin(a1) * r_in:.1f} '
                f'A{r_in},{r_in} 0 {large} 0 {c + math.cos(a0) * r_in:.1f},{c + math.sin(a0) * r_in:.1f}Z" {paint}/>')
    # Three arrows that come in through the gaps towards the centre.
    for k in range(3):
        a = math.radians(-90 + k * 120)
        ux, uy = math.cos(a), math.sin(a)
        px, py = -uy, ux
        def pt(r, side):
            return f"{c + ux * r + px * side:.1f},{c + uy * r + py * side:.1f}"
        out += (f'<path d="M{pt(244, -22)} L{pt(244, 22)} L{pt(176, 22)} L{pt(176, 46)} L{pt(118, 0)} '
                f'L{pt(176, -46)} L{pt(176, -22)}Z" {paint}/>')
    # Inner circle.
    if stroke:
        out += f'<circle cx="{c}" cy="{c}" r="117" fill="none" stroke="{stroke}" stroke-width="2"/><circle cx="{c}" cy="{c}" r="83" fill="none" stroke="{stroke}" stroke-width="2"/>'
    else:
        out += f'<circle cx="{c}" cy="{c}" r="100" fill="none" stroke="{fill}" stroke-width="34"/>'
    return out


def scp_logo():
    defs = ('<linearGradient id="steel" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#e8ecf0"/>'
            '<stop offset="0.45" stop-color="#9aa2ac"/><stop offset="0.55" stop-color="#c8ced6"/><stop offset="1" stop-color="#5a616a"/></linearGradient>')
    b = '<g transform="translate(6 10)" opacity="0.6" filter="url(#blur14)">' + _scp_mark("#000") + "</g>"
    b += group(_scp_mark("url(#steel)"), "armor")
    b += '<g opacity="0.5">' + _scp_mark("none", "#ffffff") + "</g>"
    return svg(512, 512, b, defs)


def scp_logo_glow():
    return svg(512, 512, '<g filter="url(#blur14)">' + _scp_mark("#ffd890") + "</g>")


ART["brand/scp_logo"] = scp_logo
ART["brand/scp_logo_glow"] = scp_logo_glow
