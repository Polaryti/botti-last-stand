from anatomy import *


def make():
    b = Beast("ox_breacher"); fur, dark, hide = V(.33, .2, .135), V(.105, .078, .064), V(.45, .3, .23)
    J = dict(hips=(0, 1.42, -.2), spine=(0, 1.66, -.2), chest=(0, 2.02, -.08), neck=(0, 2.38, .22), head=(0, 2.4, .56), jaw=(0, 2.28, .64),
             clav=(.24, 2.32, .06), arm=(.62, 2.28, .06), fore=(.8, 1.66, -.04), hand=(.78, 1.12, .2),
             thigh=(.28, 1.36, -.18), shin=(.37, .86, .12), foot=(.37, .42, -.24), toe=(.38, .1, -.02), ear=(.24, 2.5, .44), tail=[(0, 1.46, -.5), (0, 1.1, -.66), (0, .7, -.66)])
    skeleton(b, J)
    g = dict(delt=.31, arm=.19, elbow=.135, fore=.155, wrist=.105, thigh=.25, knee=.14, calf=.13, hock=.085, foot=.085, paw=.16)
    p = b.part("body", .036, 3000, .055)
    p.ell("chest", (0, 2.02, -.02), (.55, .47, .45), fur, turn=euler(20)); p.ell("chest", (0, 2.42, -.18), (.44, .32, .4), dark, turn=euler(24))
    for i in range(3): [p.ell("spine", (s * .11, 1.82 - i * .17, .2 - i * .05), (.12, .09, .09), hide * .9) for s in (1, -1)] # the belly's muscle
    p.ell("spine", (0, 1.66, -.12), (.37, .36, .3), hide, turn=euler(8)); p.ell("hips", (0, 1.42, -.2), (.36, .27, .31), fur)
    p.cap(("chest", "neck"), (0, 2.28, .04), (0, 2.42, .42), .34, .27, fur)
    for s, n in ((1, "l"), (-1, "r")): p.cap("clav_" + n, (s * .12, 2.34, .06), (s * .54, 2.32, .06), .24, .26, fur); p.cap("chest", (s * .12, 2.06, .32), (s * .4, 2.16, .22), .2, .15, hide)
    limbs(p, J, g, fur, hide, dark, foot=False)
    hands = b.part("hands", .024, 700, .022)
    for n, s in (("l", 1), ("r", -1)): paw_hand(hands, b, n, s, J, .3, dark, claw=.07, curl=.8, r=.052, claw_r=.026)
    p.cap("tail0", (0, 1.46, -.46), (0, 1.1, -.66), .045, .03, fur); p.cap("tail1", (0, 1.1, -.66), (0, .78, -.66), .03, .02, dark)
    h = Head((0, 2.4, .56), 30, 2.0); q = b.part("head", .022, 1700, .032)
    q.ell("head", h(0, .03, .0), V(.125, .11, .14) * h.k, fur); q.cap("head", h(0, .02, .08), h(0, -.012, .29), .092 * h.k, .068 * h.k, dark); q.ell("head", h(0, -.022, .325), V(.078, .056, .042) * h.k, hide * .5, mat=SKIN)
    for s in (1, -1):
        q.cut(h(s * .044, -.018, .368), h(s * .05, -.005, .33), .02 * h.k, .016 * h.k, col=(.06, .015, .01)); q.ell("head", h(s * .085, -.03, .06), V(.05, .08, .1) * h.k, fur)
        q.cap("head", h(s * .03, .085, .15), h(s * .115, .085, .07), .03 * h.k, .036 * h.k, dark); q.cut(h(s * .075, .04, .15), h(s * .1, .05, .11), .021 * h.k, .022 * h.k, col=(.02, .012, .01)); q.cap("head", h(s * .075, .09, .0), h(s * .15, .12, -.02), .05 * h.k, .042 * h.k, dark)
    q.cut(h(0, -.082, .1), h(0, -.082, .36), .014 * h.k, .018 * h.k, col=GUM, squash=(3, 1, 1), turn=h.R)
    e = b.part("ears", .02, 180, .014)
    for s, n in ((1, "l"), (-1, "r")): t = euler(0, s * 20, -s * 100); c = h(s * .16, .04, -.03); e.ell("ear_" + n, c, (.09, .15, .035), dark, turn=t); e.cut(c + t @ V(0, 0, .045), c + t @ V(0, .06, .045), .05, .03, col=(.14, .06, .05))
    j = b.part("jaw", .022, 480, .026)
    for s in (1, -1): j.cap("jaw", h(s * .075, -.085, .04), h(s * .042, -.12, .28), .04 * h.k, .034 * h.k, dark)
    j.cap("jaw", h(0, -.12, .1), h(0, -.13, .28), .05 * h.k, .044 * h.k, dark); j.cut(h(0, -.082, .06), h(0, -.09, .33), .022 * h.k, .02 * h.k, col=GUM, squash=(2.2, 1, 1), turn=h.R)
    for s in (1, -1): teeth(b, h, "head", [(s * .06, -.06, .16), (s * .03, -.066, .33)], 6, .024, .011, (0, -1, 0), seed=3 + s, big=(4,), big_k=1.6); teeth(b, h, "jaw", [(s * .058, -.098, .14), (s * .03, -.1, .31)], 6, .024, .011, (0, 1, 0), seed=8 + s, big=(4,), big_k=1.8)
    eyes(b, h, (.084, .042, .142), .0125)
    # horns wide as a doorway, and the ram bolted between them
    for s in (1, -1):
        horn(b, "head", [h(s * .13, .12, -.02), h(s * .34, .2, -.08), h(s * .42, .2, .16), h(s * .34, .3, .3)], .048 * h.k, OLD_BONE * .8, IRON_PALE, 8)
        b.tube("head", [h(s * .12, .115, -.015), h(s * .19, .14, -.03)], [.062 * h.k, .06 * h.k], IRON_C, 8)
    T = h.R @ euler(-62); c = h(0, .155, .12)
    for i in range(3): b.box("head", c + T @ V((i - 1) * .2, 0, -.03 * abs(i - 1)), (.2, .42, .1), (RUST * .7, IRON_C, RUST * .55)[i], turn=T @ euler(0, (i - 1) * 16))
    for y in (-.13, .13): b.box("head", c + T @ V(0, y, .055), (.56, .07, .05), IRON_PALE * .7, turn=T)
    for x, y in ((-.19, 0), (0, 0), (.19, 0), (-.1, .13), (.1, .13), (-.1, -.13), (.1, -.13)): b.spike("head", c + T @ V(x, y, .05), c + T @ V(x * 1.15, y * 1.1, .24), .05, IRON_PALE, 5, mat=IRON)
    b.tube("head", [h(-.03, -.07, .36), h(-.035, -.13, .39), h(0, -.155, .4), h(.035, -.13, .39), h(.03, -.07, .36)], [.013 * h.k] * 5, IRON_PALE, 6) # the ring
    c = onto(p, (0, 1.98, .6), .014); grille(b, "chest", c, facing(p, c), .15, .19, 5)
    for s, n in ((1, "l"), (-1, "r")):
        b.tube("chest", [onto(p, q_, .022) for q_ in ((s * .15, 2.05, .44), (s * .33, 2.12, .3), (s * .46, 2.2, .16), (s * .34, 2.5, -.1), (s * .2, 2.44, -.44))], [.03] * 5, BRASS * .65, 6); b.tube("chest", [(s * .2, 2.36, -.5), (s * .24, 2.72, -.62), (s * .24, 2.92, -.64)], [.075, .068, .074], IRON_C, 8); b.tube("chest", [(s * .24, 2.88, -.638), (s * .24, 2.98, -.645)], [.1, .1], RUST, 8)
        # broken shackles: he was yoked once
        w = side(s, J["hand"]) + (side(s, J["fore"]) - side(s, J["hand"])) * .2; d = unit(side(s, J["fore"]) - side(s, J["hand"])); b.tube("fore_" + n, [w - d * .07, w + d * .07], [.155, .16], IRON_C, 9); chain(b, "hand_" + n, w + V(s * .14, -.06, -.02), w + V(s * .2, -.55, -.02), .0, 6, .028)
        c = onto(p, side(s, J["arm"]) + V(s * .3, .27, 0), .025); plate(b, "arm_" + n, c, rot((0, 1, 0), s * 90) @ euler(-36), (.52, .4), IRON_C, .5, 6, .03); [b.spike("arm_" + n, c + V(s * .05, .05, z), c + V(s * .2, .3, z * 1.4), .048, IRON_PALE, 5, mat=IRON) for z in (-.13, 0, .13)]
    b.tube("chest", [(-.4, 2.6, -.05), (-.2, 2.7, -.24), (.2, 2.7, -.24), (.4, 2.6, -.05)], [.07, .08, .08, .07], RUST * .8, 7) # the yoke
    belt(b, p, "hips", 1.5, .075, buckle=IRON_PALE, at=(0, -.18)); lay(b, p, "hips", [(0, 1.46, .16), (0, 1.1, .16)], .15, CLOTH * .8, .03, thick=.012)
    b.tufts("neck", [h(0, .12, -.04), (0, 2.76, .16)], (0, .7, -.7), .28, dark, .07, 9, .3, 3, "chest"); b.tufts("chest", [(0, 2.74, .1), (0, 2.72, -.2), (0, 2.44, -.5)], (0, .7, -.6), .26, dark, .07, 13, .35, 4)
    for s, n in ((1, "l"), (-1, "r")): b.tufts("fore_" + n, [side(s, (.92, 1.62, -.1)), side(s, (.88, 1.3, .06))], (s * .5, -.6, -.6), .15, dark, .045, 5, .2, 8); b.tufts("shin_" + n, [side(s, (.42, .66, -.12)), side(s, (.42, .4, -.24))], (s * .2, -.9, -.4), .2, dark, .05, 6, .2, 9); b.tufts("jaw", [h(s * .07, -.14, .08), h(s * .03, -.17, .22)], (0, -.95, -.1), .2, dark, .05, 6, .2, 9 + s)
    b.tufts("tail1", [(0, .84, -.66), (0, .7, -.66)], (0, -1, 0), .3, dark, .05, 7, .25, 6); hooves(b, J, g, .2)
    b.paint(patches(5, .55, dark, .1, ("body", "head"))); b.paint(scars(5, 16, V(-.6, .9, -.4), V(.6, 2.7, .7), w=.016, long=.24)); b.paint(grime(.7))
    b.meta.update(tall=2.85, marks={"mouth": ["jaw", list(h(0, -.09, .34))], "furnace": ["chest", [0, 2.0, .48]], "smoke": ["chest", [.24, 3.02, -.65]], "smoke2": ["chest", [-.24, 3.02, -.65]]}); return b
