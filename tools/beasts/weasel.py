from anatomy import *


def make():
    """It never stands up but to strike: drawn upright for its bones' sake, it goes on all fours."""
    b = Beast("weasel_sapper"); fur, dark, pale = V(.4, .22, .11), V(.12, .065, .045), V(.6, .5, .38)
    J = dict(hips=(0, .5, -.3), spine=(0, .68, -.3), chest=(0, .98, -.2), neck=(0, 1.2, -.06), head=(0, 1.32, .1), jaw=(0, 1.28, .15),
             clav=(.06, 1.13, -.06), arm=(.14, 1.1, -.05), fore=(.19, .88, -.12), hand=(.18, .66, .04),
             thigh=(.1, .47, -.28), shin=(.15, .32, -.1), foot=(.15, .15, -.32), toe=(.155, .035, -.16), ear=(.08, 1.41, .07), tail=[(0, .5, -.42), (0, .4, -.62), (0, .28, -.82), (0, .2, -.98)])
    skeleton(b, J); b.bone("keg", "chest", (0, .92, -.42))
    g = dict(delt=.07, arm=.045, elbow=.036, fore=.04, wrist=.028, thigh=.085, knee=.045, calf=.042, hock=.028, foot=.028, paw=.11)
    p = b.part("body", .0165, 1900, .026)
    p.ell("chest", (0, 1.0, -.17), (.125, .18, .13), fur, turn=euler(12)); p.cap(("spine", "chest"), (0, .66, -.29), (0, .92, -.2), .095, .105, fur); p.cap(("hips", "spine"), (0, .5, -.3), (0, .7, -.29), .11, .095, fur); p.cap("chest", (0, .9, -.11), (0, 1.1, -.03), .07, .06, pale)
    p.cap(("chest", "neck"), (0, 1.12, -.1), (0, 1.24, .0), .088, .08, fur); p.cap(("neck", "head"), (0, 1.22, -.02), (0, 1.31, .08), .08, .076, fur)
    for s, n in ((1, "l"), (-1, "r")): p.cap("clav_" + n, (s * .03, 1.12, -.05), (s * .12, 1.11, -.05), .05, .058, fur)
    limbs(p, J, g, fur, pale, dark); hands = b.part("hands", .011, 560, .009)
    for n, s in (("l", 1), ("r", -1)): paw_hand(hands, b, n, s, J, .11, dark, claw=.08, curl=.4, r=.0135, claw_r=.009); hands.cap("hand_" + n, side(s, J["hand"]) + V(0, .03, -.01), side(s, J["hand"]), .029, .027, dark)
    for i in range(3): p.cap("tail%d" % i, J["tail"][i], J["tail"][i + 1], .045 - i * .006, .038 - i * .008, fur if i < 2 else dark)
    h = Head((0, 1.32, .1), 4, .92); q = b.part("head", .011, 1200, .016)
    q.ell("head", h(0, .03, .02), V(.085, .075, .12) * h.k, fur); q.cap("head", h(0, .012, .1), h(0, -.012, .23), .058 * h.k, .034 * h.k, fur); q.ell("head", h(0, .0, .25), V(.026, .02, .02) * h.k, V(.02, .016, .016), mat=SKIN)
    for s in (1, -1): q.ell("head", h(s * .06, -.012, .05), V(.034, .055, .07) * h.k, fur * .5 + pale * .5); q.cap("head", h(s * .022, .058, .13), h(s * .072, .062, .07), .018 * h.k, .02 * h.k, dark); q.cut(h(s * .046, .034, .13), h(s * .064, .042, .1), .018 * h.k, .019 * h.k, col=(.02, .012, .01))
    q.cut(h(0, -.052, .04), h(0, -.054, .27), .015 * h.k, .018 * h.k, col=GUM, squash=(2.4, 1, 1), turn=h.R)
    e = b.part("ears", .011, 140, .01)
    for s, n in ((1, "l"), (-1, "r")): t = euler(-10, s * 26, -s * 40); c = h(s * .085, .1, -.02); e.ell("ear_" + n, c, (.036, .046, .016), dark, turn=t); e.cut(c + t @ V(0, 0, .022), c + t @ V(0, .018, .023), .022, .015, col=(.2, .08, .07))
    j = b.part("jaw", .011, 340, .013)
    for s in (1, -1): j.cap("jaw", h(s * .052, -.06, .03), h(s * .022, -.084, .2), .024 * h.k, .018 * h.k, pale * .8)
    j.cap("jaw", h(0, -.08, .08), h(0, -.086, .21), .03 * h.k, .024 * h.k, pale * .8); j.cut(h(0, -.052, .04), h(0, -.06, .25), .017 * h.k, .016 * h.k, col=GUM, squash=(1.8, 1, 1), turn=h.R)
    for s in (1, -1): teeth(b, h, "head", [(s * .042, -.034, .1), (s * .034, -.04, .18), (s * .015, -.04, .245)], 8, .024, .006, (0, -1, 0), seed=3 + s, big=(6,), big_k=2.4); teeth(b, h, "jaw", [(s * .04, -.064, .1), (s * .026, -.068, .18), (s * .012, -.07, .228)], 8, .022, .0055, (0, 1, 0), seed=8 + s, big=(6,), big_k=2)
    eyes(b, h, (.052, .035, .122), .0135, col=V(1, .4, .1))
    # the keg on its back, hooped, its fuse alight; wire round everything
    c = V(0, .92, -.42); b.tube("keg", [c + V(0, -.26, -.02), c + V(0, -.24, -.02), c, c + V(0, .24, .02), c + V(0, .26, .02)], [.12, .14, .175, .14, .12], V(.26, .12, .06), 11, SKIN)
    for y, r in ((-.2, .156), (-.07, .178), (.08, .178), (.2, .156)): b.tube("keg", [c + V(0, y - .02, 0), c + V(0, y + .02, 0)], [r, r], IRON_C, 11)
    b.tube("keg", [c + V(0, .26, .02), c + V(.03, .34, .02), c + V(-.02, .4, -.03), c + V(.02, .45, -.06)], [.014] * 4, V(.5, .42, .28), 5, SKIN); b.tube("keg", [c + V(.02, .44, -.06), c + V(.025, .48, -.07), c + V(.03, .54, -.075)], [.02, .034, .002], FIRE_HOT, 6, GLOW)
    for x in (-.07, .07): b.tube("keg", [c + V(x, -.18, -.17), c + V(x, .18, -.15)], [.03, .03], RUST, 7); b.tube("keg", [c + V(x, .18, -.15), c + V(x * .4, .27, -.06)], [.007, .007], BRASS, 4)
    for s in (1, -1): b.tube("chest", [(s * .15, 1.1, -.34), onto(p, (s * .12, 1.12, -.1), .012), onto(p, (s * .1, 1.0, -.04), .012), onto(p, (s * .125, .86, -.18), .012), (s * .14, .78, -.38)], [.017] * 5, LEATHER * 1.3, 5, SKIN)
    for y in (.98, .9): b.tube("chest", [onto(p, (np.sin(a) * .16, y + .03 * np.sin(a * 2), -.18 + np.cos(a) * .16), .006) for a in np.linspace(-1.9, 1.9, 9)], [.007] * 9, IRON_PALE, 4)
    b.tube("head", [h(.09, .03, -.02), h(.06, .09, .0), h(0, .108, .01), h(-.06, .09, .0), h(-.09, .03, -.02)], [.012] * 5, IRON_C, 5); b.box("head", h(0, .115, .03), (.05, .025, .06), IRON_PALE, turn=h.R) # a bolt through the skull
    b.tufts("neck", [h(0, .08, -.06), (0, 1.3, -.08), (0, 1.18, -.18)], (0, .5, -.8), .08, dark, .02, 10, .3, 3); b.tufts("spine", [(0, .74, -.4), (0, .56, -.42)], (0, .2, -1), .06, dark, .018, 6, .3, 4); b.tufts("tail2", [(0, .28, -.82), (0, .2, -.96)], (0, -.3, -1), .13, dark, .03, 7, .3, 5)
    for s in (1, -1): b.tufts("head", [h(s * .08, -.03, .03), h(s * .05, -.07, .1)], (s * .6, -.6, -.5), .055, fur * .8, .014, 4, .2, 9 + s)
    toe_claws(b, J, g, .05, r=.01); b.paint(scars(2, 7, V(-.15, .4, -.4), V(.15, 1.3, .1), w=.008, long=.1)); b.paint(grime(.3))
    b.meta.update(tall=1.0, marks={"mouth": ["jaw", list(h(0, -.06, .22))], "fuse": ["keg", list(c + V(.03, .52, -.075))], "furnace": ["keg", list(c + V(.03, .52, -.075))]}); return b
