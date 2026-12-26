from anatomy import *


def loop(f, half=1.95, r=.6):
    f %= 1.0
    if f < .34: return -half + 2 * half * f / .34, .07
    if f < .5: a = (f - .34) / .16 * np.pi; return half + np.sin(a) * r, .07 + r - np.cos(a) * r
    if f < .84: return half - 2 * half * (f - .5) / .34, .07 + r * 2
    a = (f - .84) / .16 * np.pi; return -half - np.sin(a) * r, .07 + r + np.cos(a) * r


def make():
    """An engine made in the likeness of what drives it: treads, a turret, and before them a jaw."""
    b = Beast("land_crawler"); b.bone("root", "", (0, 0, 0)); b.bone("hull", "root", (0, .8, 0)); b.bone("turret", "hull", (0, 2.05, -.55)); b.bone("gun", "turret", (0, 2.5, .3)); b.bone("maw", "hull", (0, 1.5, 1.7)); b.bone("jaw", "hull", (0, 1.05, 1.75))
    for s, n in ((1, "l"), (-1, "r")):
        b.bone("saw_" + n, "hull", (s * 1.5, 1.0, 2.75))
        for i, z in enumerate((-1.8, -.6, .6, 1.8)): b.bone("wheel%d_%s" % (i, n), "root", (s * 1.4, .66, z))
    hull = lambda c, size, col, turn=None, taper=1.0: b.box("hull", c, size, col, turn=turn, taper=taper)
    hull((0, 1.2, -.1), (2.1, 1.0, 4.2), IRON_C); hull((0, 1.86, -.5), (2.7, .36, 3.4), RUST * .7, taper=.86); hull((0, 1.62, 1.55), (2.0, .7, .7), IRON_C, euler(-24)); hull((0, 1.3, -2.3), (1.9, 1.0, .5), RUST * .55, euler(12))
    for s, n in ((1, "l"), (-1, "r")):
        for k in range(26):
            x0, y0 = loop(k / 26); x1, y1 = loop(k / 26 + .01); b.box("root", (s * 1.42, y0, x0), (.68, .11, .36), COAL * 1.5 if k % 2 else IRON_C, turn=euler(-np.degrees(np.arctan2(y1 - y0, x1 - x0)))); b.box("root", (s * 1.42, y0, x0), (.7, .17, .07), IRON_PALE * .6, turn=euler(-np.degrees(np.arctan2(y1 - y0, x1 - x0))))
        for i, z in enumerate((-1.8, -.6, .6, 1.8)):
            bn = "wheel%d_%s" % (i, n); b.tube(bn, [(s * 1.12, .66, z), (s * 1.76, .66, z)], [.46, .46], RUST * .7, 9); b.tube(bn, [(s * 1.74, .66, z), (s * 1.84, .66, z)], [.17, .13], BRASS, 6)
            for a in range(5): q = V(s * 1.77, .66 + np.sin(a * 1.257) * .32, z + np.cos(a * 1.257) * .32); b.box(bn, q, (.05, .1, .1), IRON_PALE)
        hull((s * 1.46, 1.5, -.1), (.86, .1, 4.7), IRON_C); hull((s * 1.86, 1.28, -.1), (.07, .5, 3.9), RUST * .6)
        for k in range(6): b.spike("hull", (s * 1.88, 1.3, -1.8 + k * .7), (s * 2.24, 1.42, -1.8 + k * .7), .09, IRON_PALE, 5, mat=IRON)
        for z, h in ((-1.7, 3.5), (-1.3, 3.1)): b.tube("hull", [(s * .78, 1.9, z), (s * .9, h - .5, z - .16), (s * .92, h, z - .24)], [.15, .14, .15], IRON_C, 9); b.tube("hull", [(s * .92, h - .06, z - .23), (s * .925, h + .1, z - .26)], [.22, .23], BRASS * .8, 9)
        chain(b, "hull", (s * 1.0, 1.9, 1.3), (s * 1.5, 1.6, -1.2), .28, 14, .035); hull((s * .52, 2.12, 1.05), (.14, .9, .14), RUST * .6); b.tube("hull", [(s * .52, 2.6, 1.05), (s * .52, 2.78, 1.05), (s * .52, 2.94, 1.1)], [.12, .14, .05], BONE, 8, SKIN)
    # the head of it: a skull of plate, a furnace for a throat, teeth that work
    M = lambda *a: V(*a)
    b.box("maw", (0, 1.98, 2.1), (1.3, .42, 1.1), IRON_C, turn=euler(14), taper=.8); b.box("maw", (0, 1.74, 2.6), (1.05, .4, .8), RUST * .65, turn=euler(20), taper=.75); b.box("maw", (0, 1.58, 3.05), (.7, .34, .4), IRON_C, turn=euler(24), taper=.7)
    for s in (1, -1):
        b.box("maw", (s * .42, 2.2, 2.3), (.46, .16, .56), IRON_PALE * .6, turn=euler(20, 0, s * 20)); b.tube("maw", [(s * .4, 2.02, 2.52), (s * .42, 2.01, 2.66)], [.15, .13], BRASS, 9); L = [V(s * .42 + np.cos(a) * .1, 2.01 + np.sin(a) * .1, 2.665) for a in np.arange(8) * np.pi / 4]; b.faces("maw", [[V(s * .42, 2.01, 2.69), L[i], L[(i + 1) % 8]] for i in range(8)], V(1, .22, .06), GLOW, .2)
        horn(b, "maw", [V(s * .55, 2.12, 1.9), V(s * 1.0, 2.5, 1.9), V(s * 1.15, 2.6, 2.5), V(s * .95, 2.9, 2.9)], .15, IRON_PALE * .8, IRON_PALE, 8)
        b.tube("maw", [(s * .14, 1.62, 3.24), (s * .15, 1.6, 3.3)], [.075, .07], COAL, 7)
        for k in range(6): z = 2.1 + k * .2; b.spike("maw", (s * (.5 - .055 * k), 1.6 - .035 * k, z), (s * (.5 - .055 * k), 1.22 - .035 * k, z + .05), .085, IRON_PALE, 4, mat=IRON)
        b.box("jaw", (s * .52, .98, 2.35), (.18, .34, 1.35), IRON_C, turn=euler(4, s * -10)); b.tube("jaw", [(s * .62, 1.05, 1.75), (s * .78, 1.05, 1.75)], [.24, .24], BRASS * .8, 10)
        for k in range(6): z = 2.05 + k * .2; b.spike("jaw", (s * (.52 - .05 * k), 1.06 - .01 * k, z), (s * (.52 - .05 * k), 1.4 - .01 * k, z + .04), .08, IRON_PALE, 4, mat=IRON)
        # saws, one to a side
        c = V(s * 1.5, 1.0, 2.75); b.tube("hull", [(s * 1.2, 1.4, 1.7), (s * 1.42, 1.3, 2.3), (s * 1.42, 1.0, 2.75)], [.11, .1, .09], RUST * .7, 7); b.tube("saw_" + n if False else "saw_" + ("l" if s > 0 else "r"), [c - V(.03, 0, 0), c + V(.03, 0, 0)], [.5, .5], STEEL, 14); b.tube("saw_" + ("l" if s > 0 else "r"), [c - V(.07, 0, 0), c + V(.07, 0, 0)], [.14, .14], BRASS, 7)
        for k in range(14): a = k * 2 * np.pi / 14; d = V(0, np.sin(a), np.cos(a)); t = V(0, np.cos(a), -np.sin(a)); b.faces("saw_" + ("l" if s > 0 else "r"), [[c + d * .48 - t * .1, c + d * .64 + t * .06, c + d * .48 + t * .1], [c + d * .48 + t * .1, c + d * .64 + t * .06, c + d * .48 - t * .1]], STEEL, IRON)
    b.box("jaw", (0, .9, 2.45), (.92, .16, 1.3), RUST * .6, turn=euler(4)); [b.spike("jaw", (x, 1.02, 3.05), (x, 1.36, 3.16), .08, IRON_PALE, 4, mat=IRON) for x in (-.26, 0, .26)]; [b.spike("maw", (x, 1.44, 3.16), (x, 1.12, 3.22), .075, IRON_PALE, 4, mat=IRON) for x in (-.16, .16)]
    b.box("hull", (0, 1.32, 1.92), (.96, .5, .06), FIRE, mat=GLOW); b.box("hull", (0, 1.3, 1.96), (.6, .3, .04), FIRE_HOT, mat=GLOW)
    for k in range(4): b.box("hull", ((k - 1.5) * .38, 1.34, -2.56), (.22, .4, .04), FIRE, mat=GLOW, turn=euler(12))
    # the turret
    T = "turret"; c = V(0, 2.05, -.55); b.tube(T, [c, c + V(0, .4, 0), c + V(0, .92, 0), c + V(0, 1.02, 0)], [1.12, 1.16, .84, .5], IRON_C, 10); b.tube(T, [c + V(0, .04, 0), c + V(0, .2, 0)], [1.22, 1.22], BRASS * .7, 10); b.box(T, c + V(0, .45, .85), (.86, .66, .5), RUST * .7)
    for a in np.arange(9) * 2 * np.pi / 9: b.box(T, c + V(np.sin(a) * 1.1, .52, np.cos(a) * 1.1), (.11,) * 3, IRON_PALE)
    for a in np.arange(5) - 2: b.spike(T, c + V(np.sin(a * .5) * .8, .9, -np.cos(a * .5) * .8), c + V(np.sin(a * .5) * 1.2, 1.5, -np.cos(a * .5) * 1.2), .09, IRON_PALE, 5, mat=IRON)
    g = V(0, 2.5, .3); b.tube("gun", [g, g + V(0, 0, 1.0), g + V(0, 0, 2.1)], [.24, .2, .17], IRON_C, 10); [b.tube("gun", [g + V(0, 0, z), g + V(0, 0, z + .12)], [.27, .27], BRASS * .8, 10) for z in (.5, 1.0, 1.5)]; b.tube("gun", [g + V(0, 0, 2.0), g + V(0, 0, 2.4)], [.3, .28], RUST * .7, 10); b.tube("gun", [g + V(0, 0, 2.395), g + V(0, 0, 2.41)], [.2, .2], V(.7, .16, .04), 9, GLOW)
    # and those who did not get out of its way
    for x, y in ((-.7, 2.3), (.75, 2.2)): b.box(T, V(x, y + .5, .1), (.4, .5, .05), CLOTH, turn=euler(-16, x * 40), mat=SKIN)
    b.meta.update(tall=3.3, marks={"muzzle": ["gun", list(g + V(0, 0, 2.45))], "mouth": ["jaw", [0, 1.2, 3.1]], "furnace": ["hull", [0, 1.3, 2.0]], "smoke": ["hull", [.92, 3.7, -1.95]], "smoke2": ["hull", [-.92, 3.7, -1.95]]}); return b
