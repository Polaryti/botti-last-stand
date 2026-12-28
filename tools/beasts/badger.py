from anatomy import *


def make():
    b = Beast("badger_engineer"); fur, dark, white = V(.33, .315, .3), V(.095, .085, .08), V(.68, .64, .57)
    J = dict(hips=(0, .74, -.16), spine=(0, .9, -.16), chest=(0, 1.12, -.06), neck=(0, 1.3, .12), head=(0, 1.32, .32), jaw=(0, 1.25, .38),
             clav=(.13, 1.26, .06), arm=(.33, 1.23, .06), fore=(.44, .84, -.02), hand=(.43, .5, .16),
             thigh=(.19, .7, -.14), shin=(.26, .44, .08), foot=(.26, .2, -.14), toe=(.27, .05, .0), ear=(.13, 1.46, .28), tail=[(0, .74, -.36), (0, .66, -.52), (0, .6, -.62)])
    skeleton(b, J); b.bone("torch", "hand_r", side(-1, (.42, .46, .2)))
    g = dict(delt=.17, arm=.11, elbow=.085, fore=.1, wrist=.07, thigh=.16, knee=.09, calf=.08, hock=.055, foot=.055, paw=.17)
    p = b.part("body", .023, 2100, .036)
    p.ell("chest", (0, 1.12, -.04), (.33, .28, .3), fur, turn=euler(26)); p.ell("chest", (0, 1.3, -.1), (.25, .17, .24), dark * .5 + fur * .5, turn=euler(24)); p.ell("spine", (0, .9, -.08), (.29, .23, .28), dark); p.ell("hips", (0, .75, -.16), (.27, .19, .24), dark)
    p.cap(("chest", "neck"), (0, 1.24, .02), (0, 1.32, .24), .2, .17, dark * .6 + fur * .4)
    for s, n in ((1, "l"), (-1, "r")): p.cap("clav_" + n, (s * .08, 1.26, .07), (s * .29, 1.25, .06), .14, .15, fur); p.cap("chest", (s * .08, 1.14, .18), (s * .22, 1.18, .12), .1, .09, dark)
    limbs(p, J, g, fur, dark, dark); hands = b.part("hands", .015, 680, .014)
    for n, s in (("l", 1), ("r", -1)): paw_hand(hands, b, n, s, J, .2, dark, claw=.2 if s > 0 else .08, curl=.45 if s > 0 else 1.0, r=.03, claw_r=.02, claw_col=OLD_BONE); hands.cap("hand_" + n, side(s, J["hand"]) + V(0, .05, -.01), side(s, J["hand"]), .066, .062, dark)
    p.cap("tail0", (0, .74, -.32), (0, .66, -.52), .06, .04, fur)
    h = Head((0, 1.32, .32), 10, 1.25); q = b.part("head", .0145, 1300, .02)
    q.ell("head", h(0, .03, .02), V(.115, .1, .135) * h.k, white); q.cap("head", h(0, .012, .1), h(0, -.02, .28), .076 * h.k, .042 * h.k, white * .9); q.ell("head", h(0, -.005, .3), V(.032, .026, .024) * h.k, V(.02, .016, .016), mat=SKIN)
    for s in (1, -1): q.ell("head", h(s * .085, -.02, .05), V(.045, .07, .08) * h.k, white * .9); q.cap("head", h(s * .03, .075, .15), h(s * .095, .08, .08), .024 * h.k, .026 * h.k, dark); q.cut(h(s * .058, .042, .15), h(s * .08, .052, .12), .02 * h.k, .021 * h.k, col=(.02, .012, .01))
    q.cut(h(0, -.064, .06), h(0, -.066, .32), .017 * h.k, .021 * h.k, col=GUM, squash=(2.5, 1, 1), turn=h.R)
    b.paint(lambda v, n, c, name: c + (dark * .8 - c) * (smooth(.05, .03, np.abs(np.abs((v - h.at) @ h.R[:, 0]) - .062 * h.k)) * smooth(.0, .03, (v - h.at) @ h.R[:, 1] + .02) * (name == "head"))[:, None]) # its two stripes
    e = b.part("ears", .014, 140, .012)
    for s, n in ((1, "l"), (-1, "r")): t = euler(-6, s * 24, -s * 36); c = h(s * .11, .115, -.02); e.ell("ear_" + n, c, (.045, .055, .024), dark, turn=t); e.cut(c + t @ V(0, .0, .032), c + t @ V(0, .02, .033), .026, .02, col=(.15, .07, .06))
    j = b.part("jaw", .0145, 380, .016)
    for s in (1, -1): j.cap("jaw", h(s * .072, -.075, .05), h(s * .03, -.105, .23), .032 * h.k, .025 * h.k, white * .8)
    j.cap("jaw", h(0, -.1, .1), h(0, -.108, .245), .04 * h.k, .032 * h.k, white * .8); j.cut(h(0, -.064, .06), h(0, -.074, .28), .02 * h.k, .019 * h.k, col=GUM, squash=(1.9, 1, 1), turn=h.R)
    for s in (1, -1): teeth(b, h, "head", [(s * .056, -.04, .13), (s * .044, -.05, .22), (s * .02, -.05, .29)], 7, .027, .008, (0, -1, 0), seed=3 + s, big=(5,)); teeth(b, h, "jaw", [(s * .053, -.08, .13), (s * .035, -.084, .21), (s * .016, -.086, .265)], 7, .025, .0075, (0, 1, 0), seed=8 + s, big=(5,))
    eyes(b, h, (.064, .042, .142), .013)
    # a welder's hood thrown back on its skull, its slit alight
    T = h.R @ euler(-64); c = h(0, .135, .03); plate(b, "head", c, T, (.25 * h.k, .24 * h.k), IRON_C, .5, 6, .016); b.box("head", c + T @ V(0, .05, .03), (.15, .055, .03), IRON_PALE, turn=T); b.box("head", c + T @ V(0, .05, .046), (.115, .026, .008), V(1, .5, .1), turn=T, mat=GLOW)
    # leather apron, burnt; tanks of what burns; a hose to the torch
    lay(b, p, "chest", [(0, 1.24, .26), (0, 1.0, .26), (0, .8, .2)], .17, LEATHER * 1.2, .014, 4, thick=.012); lay(b, p, "hips", [(0, .84, .18), (0, .6, .14)], .19, LEATHER, .03, thick=.012)
    for s in (1, -1):
        b.tube("chest", [(s * .13, .9, -.4), (s * .13, .94, -.41), (s * .13, 1.36, -.45), (s * .13, 1.42, -.45)], [.07, .12, .12, .05], (RUST, IRON_C)[s > 0], 9); b.tube("chest", [(s * .13, 1.42, -.45), (s * .13, 1.5, -.455)], [.03, .034], BRASS, 6); [b.tube("chest", [(s * .13, y, -.405 - (y - .94) * .1), (s * .13, y + .04, -.41 - (y - .94) * .1)], [.128, .128], BRASS * .7, 9) for y in (1.0, 1.26)]
        lay(b, p, "chest", [(s * .16, 1.42, -.1), (s * .19, 1.38, .1), (s * .17, 1.16, .22)], .03, LEATHER, .012, 4, studs=3)
    b.tube("chest", [(-.13, 1.5, -.45), (-.3, 1.56, -.36), (-.46, 1.4, -.22)], [.024] * 3, COAL * 1.6, 6); b.tube("arm_r", [(-.46, 1.4, -.22), (-.56, 1.12, -.14), (-.54, .86, -.12)], [.024] * 3, COAL * 1.6, 6); b.tube("fore_r", [(-.54, .86, -.12), (-.54, .66, -.02), (-.46, .5, .08)], [.024] * 3, COAL * 1.6, 6)
    a = side(-1, (.42, .46, .2)); b.tube("torch", [a + V(0, 0, -.16), a + V(0, 0, .3), a + V(0, .0, .46)], [.036, .034, .05], IRON_C, 8); b.tube("torch", [a + V(0, 0, .44), a + V(0, 0, .6)], [.06, .038], BRASS, 8); b.tube("torch", [a + V(0, 0, .585), a + V(0, 0, .64)], [.028, .004], FIRE_HOT, 6, GLOW); b.box("torch", a + V(0, -.07, -.03), (.03, .12, .05), LEATHER); b.tube("torch", [a + V(0, .05, -.1), a + V(0, .05, .3)], [.018, .018], BRASS, 6)
    c = onto(p, (.0, 1.3, .3), .01) if False else None
    belt(b, p, "hips", .84, .04, buckle=IRON_PALE, at=(0, -.12))
    for i, x in enumerate((-.24, .2, .28)): b.box("hips", (x, .76, .08 - abs(x) * .5), (.07, .1, .06), LEATHER, mat=SKIN); b.tube("hips", [(x, .8, .08 - abs(x) * .5), (x + .01, .92, .1 - abs(x) * .5)], [.012, .018], IRON_PALE, 5)
    b.tufts("chest", [(0, 1.44, .06), (0, 1.42, -.16), (0, 1.2, -.36)], (0, .6, -.8), .12, dark, .035, 12, .35, 3); b.tufts("tail1", [(0, .67, -.5), (0, .62, -.58)], (0, -.2, -1), .16, white * .7, .04, 6, .3, 4)
    for s, n in ((1, "l"), (-1, "r")): b.tufts("arm_" + n, [side(s, (.44, 1.2, -.04)), side(s, (.5, .92, -.06))], (s * .4, -.7, -.6), .1, dark, .028, 6, .25, 8); b.tufts("head", [h(s * .11, -.04, .03), h(s * .07, -.09, .1)], (s * .6, -.6, -.5), .08, white * .7, .022, 5, .2, 9 + s)
    toe_claws(b, J, g, .1, r=.018); b.paint(scars(12, 8, V(-.35, .5, -.3), V(.35, 1.4, .4))); b.paint(grime(.45))
    b.meta.update(tall=1.62, marks={"mouth": ["jaw", list(h(0, -.07, .26))], "muzzle": ["torch", list(a + V(0, 0, .64))], "furnace": ["torch", list(a + V(0, 0, .6))]}); return b
