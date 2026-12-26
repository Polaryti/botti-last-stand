from anatomy import *


def make():
    b = Beast("marshal_karrag"); hide, dark, pale = V(.36, .335, .33), V(.13, .115, .115), V(.47, .43, .41)
    J = dict(hips=(0, 2.2, -.36), spine=(0, 2.66, -.38), chest=(0, 3.42, -.16), neck=(0, 4.08, .4), head=(0, 4.06, 1.04), jaw=(0, 3.86, 1.16),
             clav=(.46, 3.96, .14), arm=(1.2, 3.9, .14), fore=(1.56, 2.82, -.06), hand=(1.54, 1.86, .36),
             thigh=(.54, 2.12, -.34), shin=(.72, 1.3, .2), foot=(.72, .58, -.36), toe=(.74, .16, .0), ear=(.36, 4.5, .86), tail=[(0, 2.2, -1.0), (0, 1.7, -1.22), (0, 1.16, -1.22)])
    skeleton(b, J); b.bone("cloak0", "chest", (0, 4.1, -.98)); b.bone("cloak1", "cloak0", (0, 3.1, -1.22)); b.bone("cloak2", "cloak1", (0, 2.1, -1.34)); b.bone("piston", "fore_r", side(-1, (1.54, 1.9, .34)))
    g = dict(delt=.6, arm=.38, elbow=.28, fore=.33, wrist=.23, thigh=.5, knee=.3, calf=.26, hock=.2, foot=.2, paw=.3)
    p = b.part("body", .07, 4600, .1)
    p.ell("chest", (0, 3.42, -.06), (1.06, .88, .86), hide, turn=euler(20)); p.ell("chest", (0, 4.1, -.38), (.86, .6, .74), dark * .4 + hide * .6, turn=euler(26)); p.ell("spine", (0, 2.7, -.14), (.86, .66, .76), pale * .9, turn=euler(8)); p.ell("hips", (0, 2.24, -.36), (.78, .52, .64), hide)
    p.cap(("chest", "neck"), (0, 3.9, .04), (0, 4.1, .72), .66, .54, hide)
    for s, n in ((1, "l"), (-1, "r")): p.cap("clav_" + n, (s * .26, 3.96, .16), (s * 1.04, 3.94, .14), .48, .52, hide); p.cap("chest", (s * .26, 3.46, .64), (s * .74, 3.6, .46), .38, .31, pale * .9)
    limbs(p, J, g, hide, pale, dark, foot=False, arms=("l",)); p.ell("arm_r", (-1.3, 4.0, .14), (.5, .58, .54), hide, pull=.8); p.cap("arm_r", (-1.2, 3.9, .14), (-1.46, 3.14, .0), .38, .32, hide)
    for y, z in ((3.96, .3), (3.8, .16)): p.cut((-.8, y, z), (.8, y, z), .03, .03) # folds
    hands = b.part("hands", .042, 640, .04); paw_hand(hands, b, "l", 1, J, .62, dark, claw=.16, curl=.8, r=.115, claw_r=.07)
    p.cap("tail0", (0, 2.2, -.9), (0, 1.7, -1.22), .09, .06, hide); p.cap("tail1", (0, 1.7, -1.22), (0, 1.24, -1.22), .06, .04, dark)
    h = Head((0, 4.06, 1.04), 22, 3.6); q = b.part("head", .04, 2400, .055)
    q.ell("head", h(0, .03, .0), V(.128, .115, .14) * h.k, hide); q.cap("head", h(0, .012, .08), h(0, -.03, .3), .092 * h.k, .066 * h.k, hide); q.ell("head", h(0, -.035, .325), V(.074, .056, .046) * h.k, pale * .8); q.ell("head", h(0, .035, .27), V(.05, .045, .06) * h.k, dark)
    for s in (1, -1):
        q.cut(h(s * .05, -.02, .375), h(s * .058, -.01, .33), .017 * h.k, .013 * h.k, col=(.05, .02, .015)); q.ell("head", h(s * .09, -.03, .05), V(.055, .088, .1) * h.k, hide); q.cap("head", h(s * .03, .08, .165), h(s * .115, .088, .08), .026 * h.k, .032 * h.k, dark)
        q.cut(h(s * .072, .038, .165), h(s * .1, .05, .125), .019 * h.k, .021 * h.k, col=(.02, .012, .01))
        for i in range(3): q.cap("head", h(s * .02, .06 - i * .012, .18 + i * .035), h(s * .07, .02 - i * .012, .17 + i * .035), .012 * h.k, .009 * h.k, dark); q.cut(h(s * .16, .06 - i * .05, -.02 + i * .01), h(s * .1, -.1, .02 + i * .05), .009 * h.k, .009 * h.k)
    q.cut(h(0, -.082, .07), h(0, -.086, .4), .02 * h.k, .025 * h.k, col=GUM, squash=(2.8, 1, 1), turn=h.R)
    e = b.part("ears", .036, 240, .03)
    for s, n in ((1, "l"), (-1, "r")): t = euler(-12, s * 30, -s * 34); c = h(s * .12, .16, -.05); e.cap("ear_" + n, c - t @ V(0, .13, 0), c + t @ V(0, .26, 0), .14, .05, dark, squash=(1, 1, .5), turn=t); e.cut(c + t @ V(0, -.05, .12), c + t @ V(0, .2, .1), .09, .03, col=(.16, .07, .06))
    e.cut(h(-.19, .24, -.05), h(-.15, .24, -.06), .07, .04)
    j = b.part("jaw", .04, 600, .045)
    for s in (1, -1): j.cap("jaw", h(s * .085, -.095, .04), h(s * .045, -.13, .28), .042 * h.k, .036 * h.k, IRON_C * 2 + dark * .4)
    j.cap("jaw", h(0, -.128, .1), h(0, -.14, .29), .052 * h.k, .046 * h.k, dark); j.cut(h(0, -.082, .06), h(0, -.096, .34), .026 * h.k, .025 * h.k, col=GUM, squash=(2.2, 1, 1), turn=h.R)
    for s in (1, -1): teeth(b, h, "head", [(s * .07, -.062, .12), (s * .056, -.07, .24), (s * .028, -.07, .35)], 9, .026, .012, (0, -1, .05), seed=3 + s, big=(7,), big_k=1.9); teeth(b, h, "jaw", [(s * .066, -.103, .12), (s * .044, -.108, .22), (s * .022, -.11, .31)], 8, .034, .012, (0, 1, .1), seed=8 + s, big=(3, 6), big_k=1.7, col=IRON_PALE)
    # an iron underjaw, hinged on his skull
    for s in (1, -1): b.tube("jaw", [h(s * .13, -.05, .03), h(s * .12, -.13, .1), h(s * .075, -.17, .26), h(0, -.18, .33)], [.1, .11, .1, .09], IRON_C, 6); b.tube("head", [h(s * .125, -.045, .03), h(s * .15, -.045, .03)], [.13, .13], BRASS, 9); b.spike("jaw", h(s * .07, -.17, .27), h(s * .1, -.13, .42), .07, IRON_PALE, 5, mat=IRON)
    eyes(b, h, (.08, .04, .158), .0115, col=V(1, .3, .06))
    # the horn: broken once, made again in iron, longer
    horn(b, "head", [h(0, .035, .3), h(0, .07, .42), h(0, .2, .5), h(0, .42, .46)], .062 * h.k, OLD_BONE * .75, IRON_PALE, 9); b.tube("head", [h(0, .04, .3), h(0, .058, .36)], [.074 * h.k, .07 * h.k], IRON_C, 9); b.tube("head", [h(0, .11, .425), h(0, .142, .445)], [.06 * h.k, .055 * h.k], BRASS, 9)
    horn(b, "head", [h(0, .07, .17), h(0, .13, .2), h(0, .2, .19)], .036 * h.k, OLD_BONE * .7, IRON_PALE, 7)
    # a crown of nails, driven in
    for i in range(7): a = (i - 3) * .36; q_ = h(np.sin(a) * .125, .115 + .03 * np.cos(a), -.03 + np.cos(a) * .03); b.spike("head", q_ - h.d(0, .06, 0), q_ + h.d(np.sin(a) * .3, .52, -.06), .05, IRON_PALE if i % 2 else BRASS, 5, mat=IRON)
    b.tube("head", [h(np.sin(a) * .134, .108 + .024 * np.cos(a), -.03 + np.cos(a) * .035) for a in np.linspace(-1.5, 1.5, 9)], [.05] * 9, BRASS, 6)
    # the suit: a furnace for a chest
    T = euler(-14); c = V(0, 3.44, .92); plate(b, "chest", c + V(0, .1, -.02), T, (1.5, .9), IRON_C, .42, 7, .07); c = onto(p, (0, 2.84, 1.0), .1); grille(b, "spine", c, facing(p, c), .5, .46, 8, deep=.03)
    for s in (1, -1):
        for y in (3.1, 3.46, 3.8): b.tube("chest", [onto(p, q_, .03) for q_ in ((s * .5, y + .02, .8), (s * .84, y + .06, .46), (s * 1.02, y + .05, -.02), (s * .74, y, -.6), (s * .3, y, -.86))], [.05] * 5, (BRASS, IRON_PALE, BRASS)[int(y * 10) % 3] * .8, 7)
        b.tube("spine", [onto(p, q_, .05) for q_ in ((s * .56, 2.3, .4), (s * .66, 2.7, .42), (s * .62, 3.04, .56))], [.09, .09, .09], IRON_PALE, 8)
    for i, y in enumerate((2.36,)): plate(b, "spine", onto(p, (0, y, .8), .05), facing(p, onto(p, (0, y, .8), 0)), (.86 - i * .06, .3), (RUST * .7, IRON_C, RUST * .55)[i], .4, 6, .05)
    b.tube("chest", [(-.62, 3.5, -1.0), (.62, 3.5, -1.0)], [.42, .42], RUST * .8, 13); [b.tube("chest", [(x - .05, 3.5, -1.0), (x + .05, 3.5, -1.0)], [.46, .46], IRON_C, 13) for x in (-.5, 0, .5)]
    for s, n in ((1, "l"), (-1, "r")):
        for x, y, r in ((.34, 5.3, .15), (.62, 4.9, .12)): b.tube("chest", [(s * x, 3.8, -1.02), (s * (x + .06), y - .5, -1.22), (s * (x + .08), y, -1.28)], [r, r * .92, r], IRON_C, 9); b.tube("chest", [(s * (x + .078), y - .06, -1.275), (s * (x + .085), y + .1, -1.29)], [r * 1.45, r * 1.5], BRASS, 9); b.tube("chest", [(s * (x + .085), y + .08, -1.288), (s * (x + .086), y + .11, -1.291)], [r * 1.1, r * 1.1], FIRE * .8, 8, GLOW)
        c = onto(p, side(s, J["arm"]) + V(s * .5, .46, 0), .05); Y = rot((0, 1, 0), s * 90) @ euler(-34)
        for k in range(3): plate(b, "arm_" + n, c + V(s * (.02 + k * .1), -.3 * k, 0), Y @ euler(12 * k), (1.08 - k * .1, .42), (IRON_C, RUST * .7, IRON_C)[k], .5, 7, .05)
        [b.spike("arm_" + n, c + V(s * .04, .06, z), c + V(s * .3, .62, z * 1.35), .11, IRON_PALE, 6, mat=IRON) for z in (-.32, 0, .32)]
        plate(b, "thigh_" + n, onto(p, side(s, (1.1, 1.8, .1)), .05), rot((0, 1, 0), s * 66), (.64, .7), IRON_C, .45, 6, .05); plate(b, "shin_" + n, onto(p, side(s, (.74, 1.06, .6)), .04), rot((0, 1, 0), s * 8) @ euler(18), (.5, .64), RUST * .6, .5, 6, .045)
    belt(b, p, "hips", 2.42, .14, buckle=BRASS, at=(0, -.3)); lay(b, p, "hips", [(0, 2.36, .4), (0, 1.9, .5), (0, 1.5, .4)], .34, CLOTH, .1, 4, thick=.02)
    for i in range(5): c = V((i - 2) * .3, 2.12 - .06 * (i % 2), .3 - .07 * abs(i - 2)); (b.tube("hips", [c + V(0, .13, 0), c + V(0, 0, .03), c + V(0, -.15, .1)], [.1, .115, .045], BONE, 8, SKIN) if i % 2 else chain(b, "hips", c + V(0, .2, 0), c + V(0, -.4, 0), 0, 5, .04))
    # the hammer that was his right hand, on a piston
    F, H = side(-1, J["fore"]), side(-1, J["hand"]); d = unit(H - F); u1 = unit(V(1, 0, 0) - d * d[0]); u2 = np.cross(d, u1); R = np.stack([u1, -d, np.cross(u1, -d)], 1)
    b.tube("arm_r", [V(-1.42, 3.24, .02), F + V(0, .1, 0)], [.38, .35], IRON_C, 10); b.tube("fore_r", [F - d * .2, F + d * .2, F + d * .9], [.36, .43, .36], IRON_C, 12); [b.tube("fore_r", [F + d * t, F + d * (t + .1)], [.47 - t * .06] * 2, BRASS * .85, 12) for t in (.05, .4, .75)]
    [b.tube("fore_r", [F + d * .0 + o * .46, F + d * .95 + o * .4], [.055, .055], IRON_PALE, 6) for o in (u1, -u1, u2, -u2)]; b.tube("piston", [F + d * .85, F + d * 1.3], [.2, .2], IRON_PALE, 10); c = F + d * 1.62
    b.box("piston", c, (.98, .62, .92), IRON_C, turn=R); [b.box("piston", c + u1 * x, (.18, .7, 1.0), RUST * .7, turn=R) for x in (-.4, .4)]; b.box("piston", c + d * .3, (.86, .12, .8), IRON_PALE, turn=R)
    [b.spike("piston", c + d * .32 + u1 * x + u2 * z, c + d * .56 + u1 * x * 1.1 + u2 * z * 1.1, .1, IRON_PALE, 4, mat=IRON) for x in (-.3, 0, .3) for z in (-.26, .26)]; b.tube("piston", [c - u2 * .47, c - u2 * .5], [.16, .16], FIRE, 8, GLOW)
    # a cloak that has been through every one of his wars
    g_ = np.random.default_rng(8)
    for i in range(9):
        x = (i - 4) * .27; l = g_.uniform(.55, 1.15); col = CLOTH * g_.uniform(.55, 1); z = -.05 * abs(i - 4)
        A, B, C, D = V(x * .8, 4.22 - .02 * (i - 4) ** 2, -1.02 - z), V(x, 3.1, -1.52 + z * .3), V(x * 1.1, 2.1, -1.66 + z * .4), V(x * 1.16, 2.1 - l, -1.7 + z * .4)
        for bn, u, v, wu, wv in (("cloak0", A, B, .15, .17), ("cloak1", B, C, .17, .165), ("cloak2", C, D, .165, .05)): w = V(1, 0, 0); b.faces(bn, [[u - w * wu, u + w * wu, v + w * wv], [u - w * wu, v + w * wv, v - w * wv], [u + w * wu, u - w * wu, v + w * wv], [v + w * wv, u - w * wu, v - w * wv]], col, SKIN, .15)
    b.tube("chest", [(-1.0, 4.36, -.5), (-.5, 4.6, -.86), (0, 4.66, -.94), (.5, 4.6, -.86), (1.0, 4.36, -.5)], [.13, .16, .17, .16, .13], dark, 7, FUR); b.tufts("chest", [(-1.0, 4.4, -.5), (0, 4.72, -.96), (1.0, 4.4, -.5)], (0, .6, -.8), .3, dark, .1, 18, .5, 4)
    hooves(b, J, g, .4, IRON_PALE * .5, cloven=True, shod=True); b.tufts("tail1", [(0, 1.3, -1.22), (0, 1.16, -1.22)], (0, -1, 0), .36, dark, .07, 7, .2, 5)
    for q__ in b.parts:
        for r__ in q__.prims: r__.mat = SKIN
    b.paint(patches(3, .5, dark, .2, ("body", "head"), .5)); b.paint(scars(41, 26, V(-1.1, 1.4, -.5), V(1.1, 4.5, 1.6), w=.026, long=.5, col=V(.42, .2, .17))); b.paint(grime(1.2))
    b.paint(lambda v, n, c, name: c * (0.8 + .4 * noise(v, 14) ** 2)[:, None])
    b.meta.update(tall=5.0, hide=True, marks={"mouth": ["jaw", list(h(0, -.09, .36))], "furnace": ["spine", [0, 2.84, .85]], "hammer": ["piston", list(c + d * .45)], "horn": ["head", list(h(0, .4, .47))], "smoke": ["chest", [.42, 5.44, -1.29]], "smoke2": ["chest", [-.42, 5.44, -1.29]]}); return b
