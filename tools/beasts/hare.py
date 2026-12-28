from anatomy import *


def make():
    b = Beast("hare_marksman"); fur, dark, pale = V(.42, .37, .32), V(.13, .105, .09), V(.56, .5, .43)
    J = dict(hips=(0, 1.06, -.2), spine=(0, 1.22, -.22), chest=(0, 1.48, -.1), neck=(0, 1.7, .04), head=(0, 1.82, .16), jaw=(0, 1.77, .22),
             clav=(.09, 1.64, .0), arm=(.21, 1.61, .0), fore=(.31, 1.22, -.1), hand=(.3, .86, .14),
             thigh=(.12, 1.02, -.18), shin=(.17, .68, .16), foot=(.17, .3, -.34), toe=(.18, .05, -.06), ear=(.05, 1.94, .1), tail=[(0, 1.04, -.32), (0, 1.02, -.42)])
    skeleton(b, J); b.bone("ear2_l", "ear_l", (.075, 2.2, .02)); b.bone("ear2_r", "ear_r", (-.075, 2.2, .02)); b.bone("gun", "hand_r", side(-1, (.3, .8, .19)))
    g = dict(delt=.09, arm=.05, elbow=.04, fore=.042, wrist=.03, thigh=.12, knee=.055, calf=.052, hock=.034, foot=.034, paw=.2)
    p = b.part("body", .019, 2300, .026)
    p.ell("chest", (0, 1.48, -.06), (.18, .24, .18), fur, turn=euler(16)); p.cap("spine", (0, 1.32, -.16), (0, 1.12, -.2), .1, .1, pale * .8); p.ell("hips", (0, 1.04, -.2), (.15, .14, .15), fur) # starved
    p.cap(("chest", "neck"), (0, 1.62, -.02), (0, 1.74, .08), .085, .066, fur); p.cap(("neck", "head"), (0, 1.72, .06), (0, 1.8, .13), .066, .07, fur)
    for s, n in ((1, "l"), (-1, "r")): p.cap("clav_" + n, (s * .04, 1.63, .02), (s * .19, 1.62, .0), .06, .07, fur); p.cap("chest", (s * .04, 1.5, .1), (s * .14, 1.55, .06), .05, .04, pale)
    limbs(p, J, g, fur, pale, dark)
    for s in (1, -1):
        for i in range(6): y = 1.52 - i * .046; p.cut((s * .2, y + .04, .06 - i * .014), (s * .06, y - .035, .13 - i * .012), .013, .013); p.cut((s * .2, y + .04, .05 - i * .014), (s * .16, y + .0, -.2), .012, .012)
    for i in range(7): p.ell("spine" if i > 2 else "chest", (0, 1.62 - i * .07, -.25 - .02 * (i % 2)), (.02, .026, .03), fur * .8) # the knobs of its spine
    hands = b.part("hands", .0125, 620, .01)
    for n, s in (("l", 1), ("r", -1)): paw_hand(hands, b, n, s, J, .16, dark, claw=.06, curl=.9, r=.016, claw_r=.01); hands.cap("hand_" + n, side(s, J["hand"]) + V(0, .04, -.01), side(s, J["hand"]), .031, .03, dark)
    h = Head((0, 1.82, .16), 6, 1.05); q = b.part("head", .0125, 1300, .02)
    q.ell("head", h(0, .04, .02), V(.085, .098, .115) * h.k, fur); q.cap("head", h(0, .0, .08), h(0, -.03, .2), .068 * h.k, .044 * h.k, fur)
    for s in (1, -1): q.ell("head", h(s * .06, -.02, .06), V(.04, .06, .065) * h.k, fur); q.cap("head", h(s * .03, .088, .1), h(s * .08, .08, .05), .022 * h.k, .024 * h.k, fur * .7)
    q.cut(h(.058, .042, .115), h(.082, .05, .085), .026 * h.k, .028 * h.k, col=(.03, .015, .012)); q.cut(h(0, -.066, .05), h(0, -.07, .24), .014 * h.k, .016 * h.k, col=GUM, squash=(2.4, 1, 1), turn=h.R)
    j = b.part("jaw", .0125, 320, .014)
    for s in (1, -1): j.cap("jaw", h(s * .055, -.07, .04), h(s * .022, -.1, .16), .026 * h.k, .02 * h.k, dark)
    j.cap("jaw", h(0, -.09, .08), h(0, -.1, .17), .03 * h.k, .024 * h.k, dark); j.cut(h(0, -.068, .05), h(0, -.076, .2), .016 * h.k, .015 * h.k, col=GUM, squash=(2, 1, 1), turn=h.R)
    for s in (1, -1): b.tube("head", [h(s * .012, -.045, .225), h(s * .013, -.1, .24), h(s * .01, -.125, .222)], [.014 * h.k, .013 * h.k, .003], OLD_BONE, 5, SKIN, flat=((1, 0, 0), .5)); b.tube("jaw", [h(s * .01, -.1, .17), h(s * .011, -.055, .2)], [.011 * h.k, .004], OLD_BONE, 4, SKIN); teeth(b, h, "head", [(s * .05, -.05, .1), (s * .03, -.056, .19)], 5, .02, .006, (0, -1, 0), seed=2 + s)
    # a mask of sacking, stitched on over half its face, and one red glass eye that is not its own
    m = b.part("mask", .012, 420, .012); sack = V(.36, .28, .18); m.ell("head", h(-.028, .045, .045), V(.085, .1, .115) * h.k, sack, mat=SKIN); m.cap("head", h(-.03, .005, .11), h(-.018, -.022, .19), .058 * h.k, .042 * h.k, sack, mat=SKIN)
    m.cut(h(.12, -.1, .1), h(.1, .2, .1), .09 * h.k, .078 * h.k); m.cut(h(0, -.12, .1), h(0, -.12, .3), .05 * h.k, .06 * h.k)
    for i in range(7): t = i / 6; a = h(.028 - .012 * np.sin(t * 6), .135 - t * .165, .1 + .115 * t ** .8); b.box("head", a, V(.05, .008, .01) * h.k, V(.05, .03, .025), turn=h.R @ euler(20 + 30 * t, 0, (-1) ** i * 24), mat=SKIN)
    d = h.d(-.28, .06, 1); c = h(-.052, .05, .135); b.tube("head", [c - d * .02, c + d * .04, c + d * .1], [.037 * h.k, .037 * h.k, .031 * h.k], IRON_C, 9); b.tube("head", [c + d * .032, c + d * .048], [.044 * h.k] * 2, BRASS, 9)
    L = [c + d * .102 + h.R @ V(np.cos(a), np.sin(a), .28 * np.cos(a)) * .027 for a in np.arange(8) * np.pi / 4]; b.faces("head", [[c + d * .112, L[i], L[(i + 1) % 8]] for i in range(8)], V(1, .1, .05), GLOW, .15)
    b.tube("head", [c + V(-.02, .03, -.01), h(-.105, .06, .03), h(-.08, .06, -.09), h(0, .06, -.11), h(.085, .06, -.08), h(.1, .07, .04), h(.03, .11, .13)], [.011] * 7, LEATHER, 4, SKIN)
    eyes(b, h, (.066, .045, .098), .0145) if False else None
    for i in (0,): e_ = h(.07, .045, .094); T = [e_ + .017 * h.k * V(*v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1), (0, -1, 0), (0, 0, -1))]; b.faces("head", [[T[0], T[1], T[2]], [T[0], T[2], T[3]], [T[1], h(.055, .045, .115), T[2]], [T[2], h(.055, .045, .115), T[3]]], EYE, GLOW, .05)
    # ears, ragged: one torn half off, one with rings through it
    e = b.part("ears", .0125, 520, .012)
    for s, n in ((1, "l"), (-1, "r")):
        a, m_, t = h(s * .045, .13, -.02), h(s * .085, .3, -.07), h(s * .1, .52 if s < 0 else .4, -.13); ec = V(.2, .09, .075)
        for bn, u, v, r1, r2 in (("ear_" + n, a, m_, .034, .054), ("ear2_" + n, m_, t, .054, .022)): e.cap(bn, u, v, r1, r2, fur * .75, squash=(1, 1, .42), turn=np.eye(3)); e.cut(u + V(0, .04, .034), v + V(0, -.02, .034), r1 * .62, r2 * .62, col=ec, squash=(1, 1, .7), turn=np.eye(3))
        e.cut(h(s * .16, .27 if s < 0 else .36, -.1), h(s * .1, .3 if s < 0 else .4, -.08), .03, .018); e.cut(h(s * .02, .42, -.12), h(s * .06, .44, -.1), .03, .014)
    for k in range(2): c = h(-.128, .3 + k * .07, -.085); b.tube("ear2_r", [c + V(np.cos(a) * .022, np.sin(a) * .022, 0) for a in np.arange(7) * np.pi / 3], [.005] * 7, BRASS, 4)
    # rags, bandoliers, a pack of rounds; a tube from its back into its neck
    lay(b, p, "chest", [(-.15, 1.64, .04), (-.02, 1.52, .13), (.12, 1.36, .1), (.15, 1.24, -.08)], .026, LEATHER, .012, 5)
    for i in range(7): c = onto(p, V(-.1, 1.6, .12) * (1 - i / 6) + V(.13, 1.33, .08) * (i / 6), .032); b.tube("chest", [c + V(-.016, -.024, 0), c + V(.016, .03, 0), c + V(.024, .05, 0)], [.011, .011, .002], BRASS, 6)
    b.box("chest", (0, 1.46, -.3), (.24, .28, .1), V(.2, .17, .12), turn=euler(12), mat=SKIN); b.tube("chest", [(.08, 1.6, -.32), (.14, 1.78, -.22), (.07, 1.78, -.02)], [.014] * 3, RUST, 6); c = onto(p, (0, 1.44, .2), .008); grille(b, "chest", c, facing(p, c), .05, .055, 3)
    belt(b, p, "hips", 1.1, .026, buckle=BRASS, at=(0, -.19))
    g_ = np.random.default_rng(4)
    for i in range(11): a = i * 2 * np.pi / 11; c = V(np.sin(a) * .155, 1.09, -.19 + np.cos(a) * .15); l = g_.uniform(.2, .42); b.tube("hips", [c, c * V(1.12, 1, 1) + V(0, -l * .5, 0), c * V(1.16, 1, 1) + V(0, -l, .0)], [.045, .042, .012], CLOTH * g_.uniform(.6, 1), 4, SKIN, .2, flat=((np.sin(a), 0, np.cos(a)), .18))
    b.tube("neck", [(s * .1, 1.7 + .02 * abs(s), .06 * (1 - abs(s) * .3)) for s in (-1, -.4, .4, 1)] + [(0, 1.7, -.1), (-.1, 1.7, .04)], [.05] * 6, CLOTH * .8, 6, SKIN)
    b.tufts("chest", [(0, 1.7, -.1), (0, 1.6, -.28)], (0, .4, -.9), .09, dark, .022, 6, .3, 3); b.tufts("head", [h(.08, -.03, .02), h(.05, -.07, .1)], (.5, -.6, -.6), .07, fur * .7, .016, 5, .25, 4)
    for s, n in ((1, "l"), (-1, "r")): b.tufts("shin_" + n, [side(s, (.17, .56, -.04)), side(s, (.17, .34, -.34))], (0, -.2, -.95), .08, dark, .02, 5, .2, 9); b.tufts("tail0", [(0, 1.05, -.36), (0, 1.0, -.38)], (0, .1, -1), .1, pale, .04, 5, .4, 6)
    toe_claws(b, J, g, .05, r=.012)
    # the rifle, longer than it is tall, with a bayonet
    a = side(-1, (.3, .8, .19)); Z = V(0, 0, 1); q_ = lambda y, z: a + V(0, y, z)
    b.tube("gun", [q_(.035, -.1), q_(.035, 1.22)], [.019, .015], IRON_C, 7); b.tube("gun", [q_(.035, 1.16), q_(.035, 1.3)], [.026, .024], IRON_PALE, 7); b.box("gun", q_(.0, .12), (.045, .075, .5), V(.17, .08, .04), mat=SKIN); b.box("gun", q_(-.035, -.32), (.045, .13, .36), V(.17, .08, .04), turn=euler(-14), mat=SKIN); b.box("gun", q_(.0, -.08), (.05, .1, .2), IRON_PALE)
    b.tube("gun", [q_(.1, -.12), q_(.1, .22)], [.02, .026], BRASS, 7); b.tube("gun", [q_(.1, .22), q_(.1, .26)], [.034, .034], BRASS, 7); [b.box("gun", q_(.07, z), (.014, .05, .02), IRON_C) for z in (-.04, .12)]; b.box("gun", q_(-.07, -.06), (.012, .06, .012), IRON_PALE)
    b.tube("gun", [q_(-.005, 1.1), q_(-.005, 1.24), q_(-.0, 1.62)], [.02, .022, .001], STEEL, 4, flat=((0, 1, 0), 2.2))
    for z in (.28, .5, .8): b.tube("gun", [q_(.02, z), q_(.02, z + .03)], [.034, .034], BRASS * .8, 7)
    b.paint(patches(9, .56, dark * 1.4, .1, ("body",), .7)); b.paint(scars(4, 9, V(-.25, .6, -.3), V(.25, 1.7, .2), w=.01)); b.paint(grime(.5))
    b.meta.update(tall=2.0, marks={"mouth": ["jaw", list(h(0, -.07, .2))], "muzzle": ["gun", list(q_(.035, 1.32))], "grip": ["gun", list(q_(.0, .34) + V(.05, .0, 0))], "furnace": ["chest", [0, 1.44, .14]]}); return b
