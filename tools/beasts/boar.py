from anatomy import *


def make():
    b = Beast("boar_bulwark"); fur, dark, hide = V(.36, .25, .17), V(.12, .088, .07), V(.46, .29, .22)
    J = dict(hips=(0, .98, -.16), spine=(0, 1.16, -.16), chest=(0, 1.42, -.06), neck=(0, 1.66, .18), head=(0, 1.62, .42), jaw=(0, 1.52, .5),
             clav=(.18, 1.6, .06), arm=(.46, 1.58, .06), fore=(.6, 1.14, -.02), hand=(.58, .74, .16),
             thigh=(.24, .94, -.14), shin=(.31, .58, .1), foot=(.31, .27, -.17), toe=(.32, .07, .0), ear=(.18, 1.84, .34), tail=[(0, 1.02, -.42), (0, .86, -.52), (0, .7, -.5)])
    skeleton(b, J); b.bone("shield", "fore_l", (.68, 1.0, .16)); b.bone("club", "hand_r", side(-1, (.58, .66, .2)))
    g = dict(delt=.24, arm=.145, elbow=.105, fore=.12, wrist=.085, thigh=.2, knee=.115, calf=.1, hock=.07, foot=.07, paw=.12)
    p = b.part("body", .028, 2500, .045)
    p.ell("chest", (0, 1.42, -.04), (.43, .36, .37), fur, turn=euler(22)); p.ell("chest", (0, 1.7, -.12), (.32, .22, .3), dark, turn=euler(26)) # the hump
    p.ell("spine", (0, 1.13, -.04), (.37, .27, .35), hide, turn=euler(8)); p.ell("hips", (0, .97, -.16), (.33, .22, .29), fur)
    p.cap(("chest", "neck"), (0, 1.6, .04), (0, 1.64, .3), .27, .23, fur)
    for s, n in ((1, "l"), (-1, "r")): p.cap("clav_" + n, (s * .1, 1.6, .08), (s * .4, 1.6, .06), .19, .2, fur); p.cap("chest", (s * .1, 1.42, .24), (s * .3, 1.48, .16), .15, .12, hide)
    limbs(p, J, g, fur, hide, dark, foot=False)
    hands = b.part("hands", .019, 520, .018)
    for n, s in (("l", 1), ("r", -1)): paw_hand(hands, b, n, s, J, .22, dark, claw=.05, curl=1.0, r=.04, claw_r=.018)
    p.cap("tail0", (0, 1.02, -.4), (0, .82, -.52), .025, .016, dark)
    h = Head((0, 1.62, .42), 14, 1.55); q = b.part("head", .017, 1500, .024)
    q.ell("head", h(0, .03, .0), V(.13, .115, .15) * h.k, fur); q.cap("head", h(0, .012, .08), h(0, -.028, .33), .092 * h.k, .058 * h.k, fur * .7 + hide * .3)
    q.ell("head", h(0, -.03, .352), V(.062, .052, .022) * h.k, hide * .75, mat=SKIN) # the disc of its snout
    for s in (1, -1):
        q.cut(h(s * .024, -.028, .378), h(s * .024, -.026, .35), .013 * h.k, .012 * h.k, col=(.02, .012, .01))
        q.ell("head", h(s * .09, -.04, .06), V(.055, .085, .1) * h.k, fur); q.cap("head", h(s * .03, .075, .17), h(s * .105, .1, .07), .026 * h.k, .032 * h.k, dark)
        q.cut(h(s * .068, .045, .155), h(s * .09, .055, .125), .02 * h.k, .02 * h.k, col=(.02, .012, .01)); q.cap("head", h(s * .05, -.02, .2), h(s * .06, -.05, .3), .036 * h.k, .03 * h.k, hide * .8)
        for i in range(3): q.cap("head", h(s * .01, .058 - i * .012, .2 + i * .04), h(s * .05, .03 - i * .012, .19 + i * .04), .012 * h.k, .008 * h.k, fur * .6)
    q.cut(h(0, -.088, .06), h(0, -.09, .36), .018 * h.k, .022 * h.k, col=GUM, squash=(2.8, 1, 1), turn=h.R)
    e = b.part("ears", .016, 160, .012)
    for s, n in ((1, "l"), (-1, "r")): t = euler(-10, s * 30, -s * 40); c = h(s * .13, .14, -.03); e.ell("ear_" + n, c, (.06, .1, .026), dark, turn=t); e.cut(c + t @ V(0, -.01, .034), c + t @ V(0, .05, .036), .036, .02, col=(.14, .06, .05))
    j = b.part("jaw", .017, 460, .02)
    for s in (1, -1): j.cap("jaw", h(s * .085, -.1, .05), h(s * .04, -.135, .28), .042 * h.k, .032 * h.k, hide * .7)
    j.cap("jaw", h(0, -.13, .1), h(0, -.14, .29), .05 * h.k, .04 * h.k, hide * .7); j.cut(h(0, -.088, .06), h(0, -.1, .33), .026 * h.k, .024 * h.k, col=GUM, squash=(2, 1, 1), turn=h.R)
    for s in (1, -1): # tusks: the great ones of iron
        horn(b, "jaw", [h(s * .062, -.105, .27), h(s * .13, -.1, .33), h(s * .15, .05, .37), h(s * .1, .12, .4)], .026 * h.k, OLD_BONE, IRON_PALE); b.tube("jaw", [h(s * .062, -.108, .268), h(s * .088, -.102, .297)], [.034 * h.k, .032 * h.k], IRON_C, 7)
        horn(b, "head", [h(s * .058, -.055, .24), h(s * .11, -.07, .25), h(s * .13, .02, .26)], .018 * h.k); teeth(b, h, "head", [(s * .06, -.065, .12), (s * .045, -.07, .3)], 6, .022, .009, (0, -1, 0), seed=3 + s); teeth(b, h, "jaw", [(s * .06, -.105, .12), (s * .04, -.108, .28)], 6, .02, .009, (0, 1, 0), seed=8 + s)
    eyes(b, h, (.074, .046, .148), .0125)
    # a brow of iron, screwed into the skull
    plate(b, "head", h(0, .125, .1), h.R @ euler(-58), (.2 * h.k, .16 * h.k), IRON_C, .3, thick=.02)
    # the furnace he is: a door in the belly, a boiler on the back, two pipes
    c = onto(p, (0, 1.2, .45), .012); grille(b, "spine", c, facing(p, c), .15, .125, 5)
    b.tube("chest", [(-.24, 1.5, -.42), (.24, 1.5, -.42)], [.17, .17], RUST, 11); [b.tube("chest", [(x - .02, 1.5, -.42), (x + .02, 1.5, -.42)], [.185, .185], IRON_C, 11) for x in (-.2, 0, .2)]
    for s in (1, -1): b.tube("chest", [(s * .13, 1.6, -.44), (s * .15, 1.86, -.52), (s * .15, 2.06, -.54)], [.055, .05, .055], IRON_C, 8); b.tube("chest", [(s * .15, 2.03, -.535), (s * .15, 2.1, -.545)], [.075, .078], RUST, 8); b.tube("chest", [onto(p, q_, .02) for q_ in ((s * .2, 1.24, .36), (s * .33, 1.36, .2), (s * .36, 1.44, -.1), (s * .24, 1.5, -.3))], [.028] * 4, BRASS * .7, 6)
    for s, n in ((1, "l"), (-1, "r")):
        c = onto(p, side(s, J["arm"]) + V(s * .22, .2, 0), .02); plate(b, "arm_" + n, c, rot((0, 1, 0), s * 90) @ euler(-32), (.4, .36), IRON_C, .5, 6, .024)
        for z in (-.09, .09): b.spike("arm_" + n, c + V(s * .05, .03, z), c + V(s * .17, .2, z * 1.3), .035, IRON_PALE, 5, mat=IRON)
        chain(b, "chest", (s * .3, 1.62, .24), (s * .06, 1.36, .37), .05, 7, .016)
    belt(b, p, "hips", 1.0, .05, buckle=IRON_PALE, at=(0, -.12)); lay(b, p, "hips", [(0, .98, .16), (0, .8, .16)], .1, CLOTH, .02, thick=.01)
    b.tufts("chest", [(0, 1.84, .16), (0, 1.94, -.08), (0, 1.8, -.34)], (0, .8, -.5), .2, dark, .05, 14, .3, 3); b.tufts("neck", [h(0, .14, .02), (0, 1.86, .18)], (0, .8, -.6), .18, dark, .045, 7, .25, 4)
    for s, n in ((1, "l"), (-1, "r")): b.tufts("fore_" + n, [side(s, (.68, 1.12, -.06)), side(s, (.66, .86, .06))], (s * .5, -.6, -.6), .1, dark, .03, 5, .2, 8); b.tufts("jaw", [h(s * .09, -.13, .06), h(s * .05, -.17, .2)], (s * .3, -.9, -.2), .11, dark, .03, 5, .25, 9 + s)
    hooves(b, J, g, .15)
    # the shield: the door of a boiler, bent and mended
    T = euler(4, 24); C = V(.7, 1.12, .42); w, hh = .43, .72
    for i in range(5):
        x = (i - 2) * w * .42; hgt = hh * (1.92 if i in (1, 2, 3) else 1.68); b.box("shield", C + T @ V(x, 0, -.055 * (i - 2) ** 2 * .6), (w * .43, hgt, .05), (IRON_C, RUST * .7, IRON_C * 1.15, IRON_C, RUST * .55)[i], turn=T @ euler(0, (i - 2) * 9))
    for y in (-.5, .02, .52): b.box("shield", C + T @ V(0, y * .98, .035), (w * 1.75, .09, .05), IRON_PALE * .7, turn=T); [b.box("shield", C + T @ V(x * .17, y * .98, .07), (.035,) * 3, IRON_PALE, turn=T) for x in (-2, -1, 0, 1, 2)]
    grille(b, "shield", C + T @ V(0, .3, .055), T, .13, .06, 4); [b.spike("shield", C + T @ V(x, y, .04), C + T @ V(x * 1.1, y, .27), .05, IRON_PALE, 5, mat=IRON) for x, y in ((0, -.2), (-.24, .18), (.24, .18))]
    b.box("shield", C + T @ V(0, -.1, -.12), (.1, .34, .1), LEATHER, turn=T)
    # and in the other hand, what is left of a crankshaft
    a = side(-1, (.55, .66, .2)); b.tube("club", [a + V(0, .06, -.26), a + V(0, -.02, .5)], [.034, .038], IRON_PALE, 7); b.tube("club", [a + V(0, -.02, .42), a + V(0, -.05, .78)], [.1, .115], IRON_C, 8)
    for k in range(9): an = k * 2.4; d = V(np.cos(an), np.sin(an), 0); q_ = a + V(0, -.02 - .03 * (k / 9), .47 + .03 * k); b.spike("club", q_ + d * .09, q_ + d * .22, .035, IRON_PALE, 4, mat=IRON)
    b.paint(patches(7, .55, dark, .1, ("body", "head"))); b.paint(scars(9, 12, V(-.5, .6, -.3), V(.5, 1.9, .6))); b.paint(grime(.5))
    b.meta.update(tall=2.1, marks={"mouth": ["jaw", list(h(0, -.1, .3))], "furnace": ["spine", [0, 1.2, .42]], "smoke": ["chest", [.15, 2.14, -.55]], "smoke2": ["chest", [-.15, 2.14, -.55]]}); return b
