"""Pieces for drawing the game's own illustrations in SVG.

The shapes are flat; relief, texture and light come from the filters.
"""
import math
import random

FILTERS = """
<filter id="{id}" x="-15%" y="-15%" width="130%" height="130%" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="4" seed="{seed}" result="noise"/>
  <feDisplacementMap in="SourceGraphic" in2="noise" scale="{rough}" xChannelSelector="R" yChannelSelector="G" result="shape"/>
  <feGaussianBlur in="shape" stdDeviation="{round}" result="soft"/>
  <feColorMatrix in="noise" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  1.6 0 0 0 -0.3" result="grain"/>
  <feComposite in="soft" in2="grain" operator="arithmetic" k1="{bump}" k2="1" k3="0" k4="0" result="height"/>
  <feDiffuseLighting in="height" surfaceScale="{depth}" diffuseConstant="1.25" lighting-color="{light}" result="lit">
    <feDistantLight azimuth="{azimuth}" elevation="38"/>
  </feDiffuseLighting>
  <feComposite in="lit" in2="shape" operator="arithmetic" k1="1.25" k2="0" k3="0.12" k4="0" result="shaded"/>
  <feSpecularLighting in="height" surfaceScale="{depth}" specularConstant="{gloss}" specularExponent="18" lighting-color="{rim}" result="shine">
    <feDistantLight azimuth="20" elevation="22"/>
  </feSpecularLighting>
  <feComposite in="shine" in2="shape" operator="in" result="shine"/>
  <feComposite in="shaded" in2="shine" operator="arithmetic" k1="0" k2="1" k3="1" k4="0" result="done"/>
  <feComposite in="done" in2="shape" operator="in"/>
</filter>"""


def material(id, seed=1, freq=0.035, rough=8, round=8, bump=0.9, depth=11,
             light="#d9dde6", azimuth=235, gloss=0.35, rim="#a83232"):
    return FILTERS.format(id=id, seed=seed, freq=freq, rough=rough, round=round, bump=bump,
                          depth=depth, light=light, azimuth=azimuth, gloss=gloss, rim=rim)


MATERIALS = "".join([
    material("flesh", 3, 0.03, 12, 9, 1.0, 13, "#e6d6d2", gloss=0.7, rim="#d04a3c"),
    material("cloth", 7, 0.05, 6, 7, 0.8, 9, gloss=0.15),
    material("armor", 5, 0.09, 3, 5, 0.35, 8, "#dfe6f0", gloss=0.5, rim="#8a3030"),
    material("concrete", 11, 0.06, 9, 5, 1.1, 9, "#e2dfd6", gloss=0.1, rim="#6b2a22"),
    material("small", 4, 0.08, 3, 2.5, 0.5, 5, gloss=0.5, rim="#d04a3c"),
]) + """
<filter id="finish" x="-5%" y="-5%" width="110%" height="110%" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency="0.022" numOctaves="5" seed="31" result="n"/>
  <feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  1.5 0 0 0 -0.2" result="g"/>
  <feGaussianBlur in="SourceAlpha" stdDeviation="22" result="b"/>
  <feComposite in="b" in2="g" operator="arithmetic" k1="0.55" k2="0.8" k3="0" k4="0" result="h"/>
  <feDiffuseLighting in="h" surfaceScale="46" diffuseConstant="1.35" lighting-color="#dfe3ea" result="l">
    <feDistantLight azimuth="240" elevation="46"/>
  </feDiffuseLighting>
  <feComposite in="l" in2="SourceGraphic" operator="arithmetic" k1="1.1" k2="0" k3="0.1" k4="0" result="m"/>
  <feComposite in="m" in2="SourceGraphic" operator="in"/>
</filter>
<filter id="rough" x="-10%" y="-10%" width="120%" height="120%">
  <feTurbulence type="fractalNoise" baseFrequency="0.06" numOctaves="3" seed="9" result="n"/>
  <feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G"/>
</filter>
<filter id="blur4" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="4"/></filter>
<filter id="blur14" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="14"/></filter>
<filter id="blur40" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur stdDeviation="40"/></filter>
<filter id="grime" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency="0.012 0.02" numOctaves="5" seed="21" result="n"/>
  <feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  2.6 0 0 0 -0.95"/>
  <feComposite in2="SourceAlpha" operator="in"/>
</filter>"""


def svg(width, height, body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
            f'viewBox="0 0 {width} {height}"><defs>{MATERIALS}{defs}</defs>{body}</svg>')


def smooth(points, closed=True):
    """Smooth curve through the points."""
    n = len(points)
    path = f"M{points[0][0]:.1f},{points[0][1]:.1f}"
    for i in range(n if closed else n - 1):
        at = (lambda k: points[k % n]) if closed else (lambda k: points[max(0, min(n - 1, k))])
        p0, p1, p2, p3 = at(i - 1), at(i), at(i + 1), at(i + 2)
        path += (f"C{p1[0] + (p2[0] - p0[0]) / 6:.1f},{p1[1] + (p2[1] - p0[1]) / 6:.1f} "
                 f"{p2[0] - (p3[0] - p1[0]) / 6:.1f},{p2[1] - (p3[1] - p1[1]) / 6:.1f} "
                 f"{p2[0]:.1f},{p2[1]:.1f}")
    return path + ("Z" if closed else "")


def shape(points, fill, extra=""):
    return f'<path d="{smooth(points)}" fill="{fill}" {extra}/>'


def poly(points, fill, extra=""):
    return ('<polygon points="' + " ".join(f"{x:.1f},{y:.1f}" for x, y in points)
            + f'" fill="{fill}" {extra}/>')


def line(points, color, width, extra=""):
    return (f'<path d="{smooth(points, False)}" fill="none" stroke="{color}" '
            f'stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round" {extra}/>')


def blob(cx, cy, rx, ry, fill, seed=0, wobble=0.12, n=12, extra=""):
    rng = random.Random(seed)
    points = []
    for i in range(n):
        a = math.tau * i / n
        k = 1 + rng.uniform(-wobble, wobble)
        points.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    return shape(points, fill, extra)


def limb(points, widths, fill, extra=""):
    """Limb that tapers along a line of points."""
    left, right = [], []
    for i, (x, y) in enumerate(points):
        x0, y0 = points[max(0, i - 1)]
        x1, y1 = points[min(len(points) - 1, i + 1)]
        length = math.hypot(x1 - x0, y1 - y0) or 1
        nx, ny = -(y1 - y0) / length, (x1 - x0) / length
        w = widths[i] / 2
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    return shape(left + right[::-1], fill, extra)


def hand(x, y, angle, size, fill, fingers=4, spread=0.95, curl=0.25):
    """Long-fingered hand pointing in the direction angle (radians)."""
    out = blob(x, y, size * 0.5, size * 0.45, fill, 3)
    for i in range(fingers):
        a = angle + (i / (fingers - 1) - 0.5) * spread
        k = 1.15 if 0 < i < fingers - 1 else 0.95
        p1 = (x + math.cos(a) * size * 0.75, y + math.sin(a) * size * 0.75)
        p2 = (x + math.cos(a + curl) * size * 1.5 * k, y + math.sin(a + curl) * size * 1.5 * k)
        out += limb([(x, y), p1, p2], [size * 0.34, size * 0.24, size * 0.07], fill)
    return out


def eye(x, y, r, iris="#b8321f", angle=0.0):
    return (f'<g transform="rotate({angle} {x} {y})">'
            f'<ellipse cx="{x}" cy="{y}" rx="{r * 1.35}" ry="{r * 1.1}" fill="#1a0808"/>'
            f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{r * 0.85}" fill="#d8cdb8"/>'
            f'<circle cx="{x + r * 0.1}" cy="{y}" r="{r * 0.5}" fill="{iris}"/>'
            f'<circle cx="{x + r * 0.1}" cy="{y}" r="{r * 0.24}" fill="#080405"/>'
            f'<circle cx="{x - r * 0.15}" cy="{y - r * 0.25}" r="{r * 0.13}" fill="#fff"/></g>')


def mouth(x, y, w, h, angle=0, teeth=7, seed=0):
    """Open mouth with irregular teeth."""
    rng = random.Random(seed)
    out = f'<g transform="rotate({angle} {x} {y})">'
    out += blob(x, y, w * 0.56, h * 0.62, "#5a1a18", seed + 1, 0.08)
    out += blob(x, y, w * 0.48, h * 0.5, "#0d0304", seed, 0.08)
    for side in (-1, 1):
        for i in range(teeth):
            t = (i + 0.5) / teeth * 2 - 1
            edge = math.sqrt(max(0.0, 1 - t * t)) * h * 0.5
            base_y = y + side * edge
            tip = base_y - side * h * rng.uniform(0.18, 0.34)
            tw = w / teeth * 0.34
            px = x + t * w * 0.45
            out += poly([(px - tw, base_y), (px + tw, base_y), (px + rng.uniform(-2, 2), tip)],
                        rng.choice(["#cfc2a0", "#b9a983", "#ddd2b4"]))
    return out + "</g>"


def stitches(points, size=9, color="#0e0a0a"):
    """Thick stitching along a line."""
    out = line(points, "#3a0f0f", 5) + line(points, color, 2)
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        length = math.hypot(x1 - x0, y1 - y0)
        nx, ny = -(y1 - y0) / length, (x1 - x0) / length
        for k in range(int(length // 13)):
            t = (k + 0.5) / (length // 13)
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            out += (f'<path d="M{x - nx * size:.1f},{y - ny * size:.1f}L{x + nx * size:.1f},'
                    f'{y + ny * size:.1f}" stroke="{color}" stroke-width="2.6" stroke-linecap="round"/>')
    return out


def drips(x, y, w, count, length, seed=0, color="#6e1512"):
    rng = random.Random(seed)
    out = ""
    for _ in range(count):
        dx = x + rng.uniform(-w / 2, w / 2)
        dl = length * rng.uniform(0.4, 1)
        out += limb([(dx, y), (dx + rng.uniform(-2, 2), y + dl * 0.6), (dx, y + dl)],
                    [6, 3, 5], color)
    return out


def group(body, filter_id="", extra=""):
    attr = f'filter="url(#{filter_id})"' if filter_id else ""
    return f"<g {attr} {extra}>{body}</g>"


def ground(cx, y, rx):
    return f'<ellipse cx="{cx}" cy="{y}" rx="{rx}" ry="16" fill="#000" opacity="0.6" filter="url(#blur14)"/>'


# Grotesque pieces: wounds, guts, pustules, lifted skin and bone.

def wound(x, y, w, h, angle=0, seed=0, deep="#120304"):
    """Open wound with torn edges, raw flesh and some bone at the bottom."""
    rng = random.Random(seed)
    out = f'<g transform="rotate({angle} {x} {y})">'
    out += blob(x, y, w * 0.62, h * 0.66, "#7a2420", seed + 2, 0.22, 16)
    out += blob(x, y, w * 0.5, h * 0.5, "#4a0c0d", seed + 3, 0.25, 16)
    out += blob(x, y + h * 0.05, w * 0.3, h * 0.28, deep, seed + 4, 0.3, 14)
    for _ in range(3):
        bx = x + rng.uniform(-w * 0.25, w * 0.25)
        out += line([(bx - w * 0.08, y + rng.uniform(-h * 0.1, h * 0.1)), (bx + w * 0.08, y + rng.uniform(-h * 0.1, h * 0.1))],
                    "#d8cdb0", max(1.5, h * 0.06))
    for side in (-1, 1):  # flaps of skin
        for _ in range(3):
            px = x + rng.uniform(-w * 0.4, w * 0.4)
            py = y + side * h * 0.5
            out += poly([(px - 4, py), (px + 4, py), (px + rng.uniform(-3, 3), py - side * h * rng.uniform(0.15, 0.3))], "#a86a5e")
    return out + "</g>"


def intestine(points, width=12, color="#b0656a", seed=0):
    """Hanging gut: a tube with rings."""
    out = line(points, "#5a1c22", width + 4) + line(points, color, width)
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) // (width * 0.9)))
        for k in range(n):
            t = (k + 0.5) / n
            out += f'<circle cx="{x0 + (x1 - x0) * t:.1f}" cy="{y0 + (y1 - y0) * t:.1f}" r="{width * 0.3:.1f}" fill="#d48a8c" opacity="0.55"/>'
    return out


def boils(x, y, spread, count, seed=0):
    """Cluster of yellowish pustules with a shine."""
    rng = random.Random(seed)
    out = ""
    for _ in range(count):
        bx, by, r = x + rng.gauss(0, spread), y + rng.gauss(0, spread * 0.7), rng.uniform(3, 8)
        out += (f'<circle cx="{bx:.1f}" cy="{by:.1f}" r="{r + 1.6:.1f}" fill="#6e2a20"/>'
                f'<circle cx="{bx:.1f}" cy="{by:.1f}" r="{r:.1f}" fill="#c9b35a"/>'
                f'<circle cx="{bx - r * 0.3:.1f}" cy="{by - r * 0.35:.1f}" r="{r * 0.3:.1f}" fill="#f4ecc0"/>')
    return out


def peeled(x, y, w, h, angle=0, skin="#a88f86", seed=0):
    """Lifted flap of skin that shows the flesh."""
    out = f'<g transform="rotate({angle} {x} {y})">'
    out += blob(x, y, w * 0.5, h * 0.5, "#8a2e2a", seed, 0.2)
    out += line([(x - w * 0.3, y - h * 0.2), (x + w * 0.3, y + h * 0.1)], "#b84a44", 2)
    out += shape([(x - w * 0.5, y - h * 0.5), (x + w * 0.5, y - h * 0.5), (x + w * 0.7, y - h * 1.1), (x - w * 0.2, y - h * 1.3)], skin)
    return out + "</g>"


def bone_spur(p0, p1, width=10):
    """Splintered bone that pierces the skin."""
    (x0, y0), (x1, y1) = p0, p1
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    return (blob(x0, y0, width * 0.9, width * 0.7, "#6e1a16", int(x0 + y0), 0.3)
            + limb([(x0, y0), (mx, my), (x1, y1)], [width, width * 0.75, 1.5], "#d8ccac")
            + line([(x0, y0), (mx, my)], "#a89878", 1.6))


def raw_fingertips(x, y, angle, size, fingers=4, spread=0.95, curl=0.25):
    """Raw fingertips without nails, to go over hand()."""
    out = ""
    for i in range(fingers):
        a = angle + (i / (fingers - 1) - 0.5) * spread
        k = 1.15 if 0 < i < fingers - 1 else 0.95
        px, py = x + math.cos(a + curl) * size * 1.45 * k, y + math.sin(a + curl) * size * 1.45 * k
        out += f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{size * 0.1:.1f}" fill="#8a1612"/>'
    return out


def cut(points, color="#3a0606"):
    """Unstitched surgical cut: open, dark and with a raw edge."""
    return line(points, "#a04440", 7) + line(points, color, 3.4)
