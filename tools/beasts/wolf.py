from anatomy import *


def make():
    b = Beast("wolf_reaver"); fur, dark, pale = V(.27, .27, .29), V(.085, .083, .09), V(.45, .44, .43)
    J = dict(hips=(0, 1.08, -.2), spine=(0, 1.26, -.19), chest=(0, 1.52, -.06), neck=(0, 1.74, .14), head=(0, 1.8, .36), jaw=(0, 1.73, .42),
             clav=(.13, 1.68, .06), arm=(.31, 1.65, .06), fore=(.42, 1.24, -.06), hand=(.42, .88, .16),
             thigh=(.16, 1.04, -.2), shin=(.23, .68, .1), foot=(.23, .34, -.3), toe=(.24, .06, -.06), ear=(.08, 1.96, .34), tail=[(0, 1.08, -.4), (0, .94, -.62), (0, .74, -.76), (0, .56, -.8)])
    skeleton(b, J)
    g = dict(delt=.155, arm=.09, elbow=.066, fore=.08, wrist=.052, thigh=.16, knee=.08, calf=.08, hock=.047, foot=.047, paw=.18)
    p = b.part("body", .0225, 2700, .032)
    p.ell("chest", (0, 1.53, -.02), (.28, .29, .28), fur, turn=euler(22)); p.ell("chest", (0, 1.44, .1), (.19, .21, .17), pale, turn=euler(22)); p.ell("chest", (0, 1.73, -.06), (.2, .15, .21), dark, turn=euler(20))
    p.cap("spine", (0, 1.36, -.12), (0, 1.16, -.18), .155, .135, pale * .6 + fur * .4); p.ell("hips", (0, 1.08, -.2), (.19, .17, .18), fur)
    p.cap(("chest", "neck"), (0, 1.66, .02), (0, 1.77, .2), .165, .14, fur); p.cap(("neck", "head"), (0, 1.75, .16), (0, 1.81, .32), .14, .12, fur)
    for s, n in ((1, "l"), (-1, "r")): p.cap("clav_" + n, (s * .07, 1.67, .07), (s * .27, 1.67, .06), .115, .13, fur); p.cap("chest", (s * .06, 1.53, .2), (s * .22, 1.59, .14), .095, .08, pale)
    for i in range(3): [p.ell("spine", (s * .055, 1.32 - i * .085, .0 - i * .03), (.05, .042, .05), pale * .7) for s in (1, -1)]
    limbs(p, J, g, fur, pale, dark); hands = b.part("hands", .0145, 720, .012)
    for n, s in (("l", 1), ("r", -1)): paw_hand(hands, b, n, s, J, .18, dark, claw=.12, curl=.6, r=.023, claw_r=.016); hands.cap("hand_" + n, side(s, J["hand"]) + V(0, .05, -.015), side(s, J["hand"]), .05, .047, dark)
    for i in range(3): p.cap("tail%d" % i, J["tail"][i], J["tail"][i + 1], .06, .065 if i < 1 else .05, fur if i < 2 else dark)
    h = Head((0, 1.8, .36), 8, 1.22); q = b.part("head", .0135, 1600, .019)
    q.ell("head", h(0, .035, .03), V(.1, .093, .13) * h.k, fur); q.cap("head", h(0, .012, .12), h(0, -.012, .35), .066 * h.k, .036 * h.k, fur * .8); q.ell("head", h(0, .008, .372), V(.027, .022, .022) * h.k, V(.02, .016, .016), mat=SKIN)
    for s in (1, -1):
        q.ell("head", h(s * .074, -.015, .06), V(.044, .07, .085) * h.k, pale * .8); q.cap("head", h(s * .022, .066, .185), h(s * .098, .1, .09), .021 * h.k, .025 * h.k, dark); q.cut(h(s * .052, .042, .17), h(s * .078, .058, .135), .019 * h.k, .021 * h.k, col=(.02, .012, .01))
        for i in range(4): q.cap("head", h(s * .01, .04 - i * .006, .21 + i * .035), h(s * .042, .008 - i * .006, .195 + i * .035), .01 * h.k, .007 * h.k, dark)
    q.cut(h(0, -.052, .06), h(0, -.055, .39), .017 * h.k, .021 * h.k, col=GUM, squash=(2.4, 1, 1), turn=h.R)
    e = b.part("ears", .0135, 220, .012)
    for s, n in ((1, "l"), (-1, "r")): t = euler(-18, s * 20, -s * 18); c = h(s * .078, .17, -.03); e.cap("ear_" + n, c - t @ V(0, .05, 0), c + t @ V(0, .085, 0), .046, .008, dark, squash=(1, 1, .42), turn=t); e.cut(c + t @ V(0, -.04, .036), c + t @ V(0, .05, .03), .03, .008, col=(.16, .07, .06))
    e.cut(h(.13, .24, -.04), h(.09, .25, -.05), .02, .012)
    j = b.part("jaw", .0135, 420, .016)
    for s in (1, -1): j.cap("jaw", h(s * .062, -.062, .05), h(s * .028, -.09, .29), .029 * h.k, .021 * h.k, dark)
    j.cap("jaw", h(0, -.086, .1), h(0, -.092, .31), .036 * h.k, .027 * h.k, dark); j.cut(h(0, -.052, .06), h(0, -.062, .35), .02 * h.k, .018 * h.k, col=GUM, squash=(1.8, 1, 1), turn=h.R)
    b.tube("jaw", [h(0, -.07, .1), h(0, -.058, .22), h(-.01, -.06, .33)], [.024, .03, .012], TONGUE, 6, SKIN, .1, flat=((0, 1, 0), .4), smooth_=True)
    for s in (1, -1): teeth(b, h, "head", [(s * .05, -.03, .14), (s * .04, -.038, .25), (s * .017, -.038, .365)], 10, .028, .007, (0, -1, .05), seed=3 + s, big=(8,), big_k=2.6, col=BONE); teeth(b, h, "jaw", [(s * .047, -.066, .14), (s * .032, -.07, .24), (s * .014, -.072, .325)], 9, .026, .0065, (0, 1, .05), seed=8 + s, big=(8,), big_k=2.2, col=BONE)
    eyes(b, h, (.06, .044, .162), .0125, col=V(1, .22, .06))
    # iron over its skull and down its nose, ridged like a second set of brows
    for i, (y, z, w, l) in enumerate(((.108, .06, .13, .13), (.082, .165, .09, .11), (.054, .26, .062, .1))): T = h.R @ euler(-64 + i * -4); plate(b, "head", h(0, y, z), T, (w * h.k, l * h.k), (IRON_C, IRON_PALE * .7, IRON_C)[i], .55, 5, .014, rivets=i != 1)
    for s in (1, -1): b.spike("head", h(s * .05, .11, .1), h(s * .085, .19, .0), .017 * h.k, IRON_PALE, 4, mat=IRON)
    # armour on the shoulders, a furnace in the chest, blades grown out of the forearms
    c = onto(p, (0, 1.46, .4), .012); grille(b, "chest", c, facing(p, c), .09, .12, 4)
    for s, n in ((1, "l"), (-1, "r")):
        b.tube("chest", [onto(p, q_, .014) for q_ in ((s * .09, 1.5, .26), (s * .17, 1.55, .2), (s * .24, 1.64, .1), (s * .2, 1.76, -.06), (s * .1, 1.72, -.2))], [.018] * 5, RUST, 6)
        c = onto(p, side(s, J["arm"]) + V(s * .16, .13, 0), .014); Y = rot((0, 1, 0), s * 90) @ euler(-34); plate(b, "arm_" + n, c, Y, (.3, .26), IRON_C, .5, 6, .018); plate(b, "arm_" + n, c + V(s * .05, -.12, 0), Y @ euler(18), (.26, .16), IRON_PALE * .7, .5, 6, .016); b.spike("arm_" + n, c + V(s * .02, .06, 0), c + V(s * .1, .24, -.05), .032, IRON_PALE, 5, mat=IRON)
        F, H = side(s, J["fore"]), side(s, J["hand"]); d = unit(H - F); o = unit(V(s, 0, 0) - d * (d[0] * s)); m_ = F + d * .1 + o * .075
        for t_ in (.08, .24): b.tube("fore_" + n, [F + d * t_, F + d * (t_ + .05)], [.088, .082], IRON_C, 8)
        # the blade: a long tooth of iron, back past the elbow and on past the knuckles
        bk = unit(np.cross(d, V(s, 0, 0))) * -s; P0, P1, P2, P3 = m_ - d * .28 + bk * .16, m_ + bk * .06, m_ + d * .4, m_ + d * .78 - bk * .16
        for A, B, wa, wb in ((P0, P1, .0, .06), (P1, P2, .06, .055), (P2, P3, .055, .0)):
            e1, e2 = A + bk * wa, B + bk * wb; f1, f2 = A - bk * wa, B - bk * wb; t1 = o * .011
            b.faces("fore_" + n, [[e1 + t1, e2 + t1, f2], [e1 + t1, f2, f1], [e2 - t1, e1 - t1, f1], [e2 - t1, f1, f2], [e1 - t1, e2 - t1, e2 + t1], [e1 - t1, e2 + t1, e1 + t1]] if s > 0 else [[e2 + t1, e1 + t1, f2], [f2, e1 + t1, f1], [e1 - t1, e2 - t1, f1], [f1, e2 - t1, f2], [e2 - t1, e1 - t1, e2 + t1], [e2 + t1, e1 - t1, e1 + t1]], STEEL, IRON, .12)
    # rags at its neck, a skull at its belt
    g_ = np.random.default_rng(6); b.tube("neck", [(0, 1.68, .24), (.16, 1.72, .12), (.13, 1.8, -.06), (-.13, 1.8, -.06), (-.16, 1.72, .12), (0, 1.68, .24)], [.055] * 6, CLOTH, 6, SKIN)
    for i in range(4): x = (i - 1.5) * .08; b.tube("chest", [(x, 1.76, -.14), (x * 1.2, 1.56, -.36), (x * 1.5, 1.32 - g_.uniform(0, .2), -.48)], [.05, .055, .01], CLOTH * g_.uniform(.6, 1), 4, SKIN, .2, flat=((0, 0, 1), .16))
    belt(b, p, "hips", 1.16, .036, buckle=IRON_PALE, at=(0, -.18)); c = V(.14, 1.04, .0); b.tube("hips", [c + V(0, .05, 0), c, c + V(0, -.07, .05)], [.05, .055, .02], BONE, 7, SKIN); chain(b, "hips", (-.16, 1.14, -.04), (-.18, 1.1, -.32), .1, 9, .013)
    b.tufts("neck", [h(0, .1, -.04), (0, 1.94, .14), (0, 1.9, -.02)], (0, .6, -.8), .17, dark, .036, 12, .3, 3, "chest"); b.tufts("chest", [(-.14, 1.8, .04), (0, 1.88, -.06), (.14, 1.8, .04)], (0, .3, -.95), .2, dark, .04, 10, .35, 4); b.tufts("chest", [(0, 1.84, -.1), (0, 1.66, -.28), (0, 1.42, -.32)], (0, .3, -.95), .16, dark, .036, 11, .3, 5)
    b.tufts("tail1", [(0, .96, -.62), (0, .74, -.76)], (0, -.5, -.8), .16, dark, .045, 9, .4, 6, "tail2"); b.tufts("tail2", [(0, .7, -.77), (0, .56, -.8)], (0, -1, -.2), .2, dark, .045, 7, .3, 7)
    for s, n in ((1, "l"), (-1, "r")): b.tufts("head", [h(s * .1, -.02, .03), h(s * .07, -.08, .1)], (s * .6, -.5, -.6), .1, pale * .7, .024, 6, .2, 10 + s); b.tufts("shin_" + n, [side(s, (.23, .6, -.05)), side(s, (.23, .4, -.29))], (0, -.3, -.9), .11, dark, .028, 5, .2, 9); b.tufts("arm_" + n, [side(s, (.42, 1.4, -.06)), side(s, (.44, 1.24, -.13))], (s * .2, -.6, -.8), .11, dark, .028, 5, .2, 8)
    toe_claws(b, J, g, .085, r=.017); b.paint(patches(6, .54, dark * 1.3, .12, ("body",), .7)); b.paint(scars(21, 12, V(-.35, .6, -.3), V(.35, 1.9, .5))); b.paint(grime(.45))
    b.meta.update(tall=2.05, marks={"mouth": ["jaw", list(h(0, -.06, .34))], "furnace": ["chest", [0, 1.46, .28]]}); return b
