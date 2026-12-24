#!/usr/bin/env python3
"""Gives every icon drawn by hand as an SVG the look of those tools/make_icons.py paints: an ink line round
each part, and light from the upper left over each colour (DEC-058). Run it after drawing or changing one:

  python3 tools/house_icons.py            every SVG not done yet
  python3 tools/house_icons.py --check    fails if one is not (CI, tests/test_icons.py)

It rewrites the file in place and marks it (data-house), so running it again changes nothing. The minimap's
own white signs (region_*) are left as they are."""
import colorsys, copy, re, sys
from pathlib import Path
import xml.etree.ElementTree as ET

ICONS = Path(__file__).resolve().parent.parent / "assets" / "icons"
NS = "http://www.w3.org/2000/svg"
INK = "#12141c"
SHAPES = {"path", "circle", "ellipse", "rect", "polygon", "polyline", "line"}
KEPT = {"fill", "stroke", "stroke-width", "stroke-linecap", "stroke-linejoin", "opacity", "fill-opacity", "stroke-opacity"}
OWN = re.compile(r"^(region_)")
NAMED = {"white": "#ffffff", "black": "#000000", "gold": "#ffd700", "red": "#ff0000", "none": "none"}


def tag(e):
    return e.tag.split("}")[-1]


def rgb(c):
    c = NAMED.get(c, c)
    if not re.fullmatch(r"#[0-9a-fA-F]{3}([0-9a-fA-F]{3})?", c or ""):
        return None
    c = c[1:]
    if len(c) == 3:
        c = "".join(x * 2 for x in c)
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def hexa(c):
    return "#" + "".join("%02x" % max(0, min(255, round(x))) for x in c)


def light(c):
    h, s, v = colorsys.rgb_to_hsv(*(x / 255.0 for x in c))
    return tuple(255.0 * x for x in colorsys.hsv_to_rgb(h, s * (0.9 if s > 0.45 else 0.72 if v > 0.55 else 0.9), min(1.0, v * 1.12 + 0.06)))


def shade(c):
    """Darker and richer, never greyer; warm colours go towards red, cold ones towards blue."""
    h, s, v = colorsys.rgb_to_hsv(*(x / 255.0 for x in c))
    if s > 0.12:
        to = 0.02 if h < 0.25 or h > 0.9 else 0.64
        h = h + max(-0.035, min(0.035, (to - h if abs(to - h) < 0.5 else 0.0) * 0.35))
    else:
        h, s = 0.62, s + 0.1
    return tuple(255.0 * x for x in colorsys.hsv_to_rgb(h % 1.0, min(1.0, s * 1.15 + 0.04), v * (0.8 if v > 0.85 and s > 0.45 else 0.72)))


def looks(e, held):
    now = dict(held)
    for item in (e.get("style") or "").split(";"):
        if ":" in item:
            k, v = item.split(":", 1)
            if k.strip() in KEPT:
                now[k.strip()] = v.strip()
    for k in KEPT:
        if e.get(k) is not None:
            now[k] = e.get(k)
    return now


def reach(e, scale):
    """How big it is, roughly, as a share of the picture: from the numbers it is drawn with."""
    t = tag(e)
    n = lambda k: float(e.get(k, 0) or 0)
    if t == "circle":
        w = h = 2 * n("r")
    elif t == "ellipse":
        w, h = 2 * n("rx"), 2 * n("ry")
    elif t == "rect":
        w, h = n("width"), n("height")
    elif t == "line":
        w, h = abs(n("x2") - n("x1")), abs(n("y2") - n("y1"))
    else:
        xs, ys = outline(e.get("d") or "M" + (e.get("points") or ""))
        if not xs:
            return 0.0, 0.0
        w, h = max(xs) - min(xs), max(ys) - min(ys)
    return w * scale, h * scale


def outline(d):
    """The points a path goes through (its curves by their ends and handles: enough for a size)."""
    xs, ys, x, y, sx, sy = [], [], 0.0, 0.0, 0.0, 0.0
    for cmd, rest in re.findall(r"([MmLlHhVvCcSsQqTtAaZz])([^MmLlHhVvCcSsQqTtAaZz]*)", d):
        v = [float(a) for a in re.findall(r"[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?", rest)]
        rel, c = cmd.islower(), cmd.upper()
        size = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7, "Z": 0}[c]
        if c == "Z":
            x, y = sx, sy
            continue
        if c == "A":
            flat = re.findall(r"[-+]?(?:\d*\.\d+|\d+\.?)", rest)
            if len(flat) % 7:
                v = v[: len(v) // 7 * 7]
        for i in range(0, len(v) - size + 1, size):
            p = v[i:i + size]
            if c == "H":
                x = x + p[0] if rel else p[0]
            elif c == "V":
                y = y + p[0] if rel else p[0]
            else:
                if c != "A":
                    for k in range(0, size - 2, 2):
                        xs.append(p[k] + (x if rel else 0)); ys.append(p[k + 1] + (y if rel else 0))
                x, y = (x + p[-2], y + p[-1]) if rel else (p[-2], p[-1])
            if c == "M" and i == 0:
                sx, sy = x, y
            xs.append(x); ys.append(y)
    return xs, ys


def house(path):
    ET.register_namespace("", NS)
    tree = ET.parse(path)
    root = tree.getroot()
    if root.get("data-house"):
        return False
    box = [float(a) for a in (root.get("viewBox") or "0 0 %s %s" % (root.get("width", "100"), root.get("height", "100"))).replace(",", " ").split()]
    unit = box[2] / 100.0
    defs = root.find("{%s}defs" % NS)
    if defs is None:
        defs = ET.Element("{%s}defs" % NS)
        root.insert(0, defs)
    made = {}

    def paint(c):
        base = rgb(c)
        if base is None:
            return c
        key = "h" + hexa(base)[1:]
        if key not in made:
            made[key] = True
            g = ET.SubElement(defs, "{%s}linearGradient" % NS, id=key, x1="0.2", y1="0", x2="0.8", y2="1")
            ET.SubElement(g, "{%s}stop" % NS, {"offset": "0", "stop-color": hexa(light(base))})
            ET.SubElement(g, "{%s}stop" % NS, {"offset": "1", "stop-color": hexa(shade(base))})
        return "url(#%s)" % key

    def walk(parent, held, scale):
        for i, e in reversed(list(enumerate(list(parent)))):
            t = tag(e)
            if t in ("defs", "clipPath", "mask", "linearGradient", "radialGradient", "title"):
                continue
            now = looks(e, held)
            grown = scale
            for k in re.findall(r"scale\(\s*([-\d.]+)", e.get("transform") or ""):
                grown *= abs(float(k))
            if t in SHAPES:
                fill, stroke = now.get("fill", "#000000"), now.get("stroke", "none")
                wide = float(re.sub(r"[a-z%]", "", now.get("stroke-width", "1"))) if stroke != "none" else 0.0
                w, h = reach(e, grown / unit)
                small = max(w, h) < 13.0 or (fill == "none" and wide * grown / unit < 3.4)
                faint = float(now.get("opacity", 1)) < 0.75 or float(now.get("fill-opacity", 1)) < 0.75
                dark = rgb(fill if fill != "none" else stroke)
                is_ink = dark is not None and sum(dark) < 130 and (stroke == "none" or fill == "none")
                if not small and not faint and not is_ink:
                    line = copy.deepcopy(e)
                    for k in list(line.attrib):
                        if k in KEPT or k in ("style", "id"):
                            del line.attrib[k]
                    line.set("fill", INK if fill != "none" else "none")
                    line.set("stroke", INK)
                    # A part's line is as thick as the part can bear.
                    ink = 6.4 if max(w, h) > 40.0 else 4.6 if max(w, h) > 24.0 else 3.0
                    line.set("stroke-width", "%.2f" % (wide + ink * unit / grown * (1.0 if stroke == "none" or fill == "none" else 0.6)))
                    line.set("stroke-linejoin", "round")
                    line.set("stroke-linecap", "round")
                    parent.insert(i, line)
                if fill != "none" and rgb(fill) and not faint and not small and "style" not in e.attrib:
                    e.set("fill", paint(fill))
            else:
                walk(e, now, grown)

    walk(root, {}, 1.0)
    # Room round it for the line, where the drawing comes to the edge.
    m = 2.5 * unit
    root.set("viewBox", "%g %g %g %g" % (box[0] - m, box[1] - m, box[2] + 2 * m, box[3] + 2 * m))
    root.set("data-house", "1")
    tree.write(path, encoding="unicode")
    return True


def main():
    todo = [p for p in sorted(ICONS.glob("*.svg")) if not OWN.match(p.name) and "data-house" not in p.read_text()]
    if "--check" in sys.argv:
        for p in todo:
            print("not in the house style (python3 tools/house_icons.py):", p.name)
        sys.exit(1 if todo else 0)
    only = [a for a in sys.argv[1:] if not a.startswith("-")]
    done = [p.name for p in todo if (not only or p.stem in only) and house(p)]
    print(len(done), "icons put in the house style")


if __name__ == "__main__":
    main()
