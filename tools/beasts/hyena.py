from anatomy import *


def make():
    b = Beast("hyena_grenadier")
    fur, dark, pale = V(.37, .285, .18), V(.075, .055, .045), V(.46, .38, .27)
    J = dict(hips=(0, 1.0, -.2), spine=(0, 1.14, -.17), chest=(0, 1.36, -.04), neck=(0, 1.58, .16), head=(0, 1.66, .4), jaw=(0, 1.6, .46),
             clav=(.12, 1.52, .1), arm=(.27, 1.48, .1), fore=(.36, 1.12, -.02), hand=(.37, .8, .2),
             thigh=(.14, .96, -.2), shin=(.2, .62, .06), foot=(.2, .31, -.27), toe=(.21, .06, -.06), ear=(.1, 1.78, .42), tail=[(0, 1.0, -.36), (0, .84, -.52), (0, .62, -.6)])
    skeleton(b, J)
    g = dict(delt=.13, arm=.075, elbow=.055, fore=.062, wrist=.043, thigh=.135, knee=.07, calf=.07, hock=.042, foot=.042, paw=.15)
    p = b.part("body", .021, 2500, .03)
    p.ell("chest", (0, 1.38, .0), (.23, .27, .25), fur, turn=euler(24)); p.ell("chest", (0, 1.3, .1), (.17, .2, .17), pale, turn=euler(24))
    p.ell("chest", (0, 1.58, -.04), (.17, .14, .2), dark * .4 + fur * .6, turn=euler(20)) # the hump
    p.cap("spine", (0, 1.24, -.1), (0, 1.08, -.17), .15, .135, fur * .7 + pale * .3); p.ell("hips", (0, 1.0, -.2), (.175, .16, .17), fur)
    p.cap(("chest", "neck"), (0, 1.5, .02), (0, 1.62, .22), .15, .125, fur); p.cap(("neck", "head"), (0, 1.6, .18), (0, 1.67, .36), .125, .115, fur)
    for s, n in ((1, "l"), (-1, "r")):
        p.cap("clav_" + n, (s * .06, 1.5, .1), (s * .24, 1.5, .1), .1, .11, fur)
        p.cap("chest", (s * .05, 1.38, .17), (s * .2, 1.44, .13), .08, .07, pale) # breast
    limbs(p, J, g, fur, pale, dark)
    hands = b.part("hands", .0135, 700, .012)
    for n, s in (("l", 1), ("r", -1)): paw_hand(hands, b, n, s, J, .16, dark, claw=.12, curl=.6, r=.02); hands.cap("hand_" + n, side(s, J["hand"]) - V(0, -.04, .01), side(s, J["hand"]), .045, .042, dark)
    # ribs show
    for s in (1, -1):
        for i in range(4): y = 1.33 - i * .062; p.cut((s * .24, y + .05, .1 - i * .02), (s * .235, y - .02, -.1 - i * .02), .012, .012)
    p.cap("tail0", (0, 1.02, -.33), (0, .84, -.52), .045, .03, fur); p.cap("tail1", (0, .84, -.52), (0, .66, -.6), .03, .02, dark)
    # --- the head
    h = Head((0, 1.66, .4), 8, 1.12); q = b.part("head", .0125, 1500, .02)
    q.ell("head", h(0, .035, .04), V(.105, .1, .135) * h.k, fur); q.cap("head", h(0, .015, .12), h(0, -.012, .315), .074 * h.k, .042 * h.k, dark * .6 + fur * .4, squash=None)
    q.ell("head", h(0, .012, .345), V(.034, .026, .024) * h.k, V(.02, .016, .016), mat=SKIN)
    q.cap("head", h(0, .1, -.05), h(0, .075, .12), .035 * h.k, .03 * h.k, fur) # the crest of the skull
    for s in (1, -1):
        q.ell("head", h(s * .078, -.02, .05), V(.045, .075, .085) * h.k, fur); q.cap("head", h(s * .026, .06, .185), h(s * .1, .098, .1), .024 * h.k, .026 * h.k, dark * .6 + fur * .4) # a scowl
        for i in range(3): q.cap("head", h(s * .012, .036 - i * .004, .2 + i * .035), h(s * .048, .0 - i * .004, .185 + i * .035), .011 * h.k, .008 * h.k, dark) # its lip drawn back
        q.cut(h(s * .06, .04, .165), h(s * .085, .056, .135), .022 * h.k, .024 * h.k, col=(.02, .014, .012)); q.cap("head", h(s * .04, .01, .16), h(s * .045, -.02, .27), .035 * h.k, .03 * h.k, dark)
        q.cap("ear_" + ("l" if s > 0 else "r"), h(s * .085, .1, .0), h(s * .13, .2, -.015), .042 * h.k, .036 * h.k, dark, squash=(1.25, 1, .45), turn=np.eye(3)) if False else None
    q.cut(h(0, -.062, .06), h(0, -.062, .36), .02 * h.k, .026 * h.k, col=GUM, squash=(2.6, 1, 1), turn=h.R) # the roof of the mouth
    e = b.part("ears", .012, 180, .012)
    for s, n in ((1, "l"), (-1, "r")):
        t = euler(-8, s * 28, -s * 24); c = h(s * .115, .16, -.005); e.ell("ear_" + n, c, (.055, .092, .024), dark, turn=t); e.cut(c + t @ V(0, .0, .03), c + t @ V(0, .04, .032), .034, .026, col=(.12, .05, .045))
    j = b.part("jaw", .0125, 420, .016)
    for s in (1, -1): j.cap("jaw", h(s * .07, -.07, .06), h(s * .035, -.105, .27), .032 * h.k, .024 * h.k, dark)
    j.cap("jaw", h(0, -.1, .1), h(0, -.108, .29), .04 * h.k, .032 * h.k, dark); j.cut(h(0, -.062, .06), h(0, -.074, .33), .024 * h.k, .02 * h.k, col=GUM, squash=(1.8, 1, 1), turn=h.R)
    b.tube("jaw", [h(0, -.082, .1), h(0, -.07, .2), h(.012, -.076, .3), h(.03, -.12, .35)], [.026, .03, .024, .004], TONGUE, 6, SKIN, .1, flat=((0, 1, 0), .4), smooth_=True)
    for s in (1, -1):
        teeth(b, h, "head", [(s * .058, -.036, .14), (s * .05, -.044, .24), (s * .022, -.044, .335)], 8, .03, .0075, (0, -1, .05), big=(6,), big_k=2.1, seed=2 + s)
        teeth(b, h, "jaw", [(s * .055, -.078, .15), (s * .042, -.082, .23), (s * .018, -.084, .305)], 7, .026, .007, (0, 1, .05), big=(5,), big_k=2.0, seed=5 + s)
    eyes(b, h, (.066, .043, .155), .0145)
    # what the Forge did to it: an iron cheek bolted on, a furnace under the ribs
    b.faces("head", _plate_on(h), IRON_C, IRON, .15)
    c = onto(p, (0, 1.3, .3), .012); grille(b, "chest", c, facing(p, c), .09, .105, 4)
    for s in (1, -1): b.tube("chest", [onto(p, q_, .012) for q_ in ((s * .09, 1.33, .25), (s * .16, 1.37, .2), (s * .2, 1.45, .12), (s * .17, 1.58, .02), (s * .1, 1.6, -.14))], [.016] * 5, BRASS * .7, 6)
    b.tube("chest", [(.1, 1.52, -.2), (.12, 1.72, -.27), (.13, 1.84, -.3)], [.04, .038, .042], IRON_C, 7); b.tube("chest", [(.13, 1.82, -.297), (.131, 1.87, -.305)], [.054, .054], RUST, 7)
    # a mane like a brush of wire
    line = [h(0, .11, .02), V(0, 1.77, .2), V(0, 1.75, .0), V(0, 1.6, -.2), V(0, 1.36, -.3), V(0, 1.16, -.35)]
    b.tufts("neck", line[:3], (0, .8, -.65), .17, dark, .034, 12, .2, 3, "chest"); b.tufts("chest", line[2:5], (0, .6, -.8), .17, dark, .038, 12, .25, 4)
    for x in (.05, -.05): b.tufts("chest", [q_ + V(x, -.02, 0) for q_ in line[1:4]], (x * 6, .6, -.7), .14, dark * 1.5, .034, 8, .25, 5)
    b.tufts("spine", line[4:], (0, .4, -.9), .1, dark, .03, 5, .2, 6); b.tufts("tail1", [(0, .78, -.56), (0, .62, -.62)], (0, -.9, -.3), .2, dark, .035, 7, .25, 7)
    for s, n in ((1, "l"), (-1, "r")):
        b.tufts("fore_" + n, [side(s, (.37, 1.12, -.07)), side(s, (.38, .92, .05))], (0, -.5, -.8), .1, dark, .022, 4, .2, 8); b.tufts("shin_" + n, [side(s, (.2, .56, -.07)), side(s, (.2, .36, -.26))], (0, -.3, -.9), .09, dark, .024, 4, .2, 9)
        b.tufts("head", [h(s * .1, -.05, .05), h(s * .07, -.1, .1)], (s * .6, -.6, -.6), .08, fur * .7, .02, 4, .2, 10 + s)
    toe_claws(b, J, g, .075)
    # harness and bombs
    belt(b, p, "hips", 1.06, .03, buckle=IRON_PALE, at=(0, -.18)); 
    for s in (1, -1): lay(b, p, "chest", [(s * .16, 1.66, -.02), (s * .17, 1.56, .14), (s * .17, 1.4, .2), (s * .15, 1.2, .16)], .022, studs=3)
    for i, (x, z) in enumerate(((.2, -.1), (.16, .02), (-.2, -.1), (-.17, .02))): bomb(b, "hips", V(x * 1.05, .98, z - .05), .055)
    b.paint(patches(13, .58, dark * 1.6, .05, ("body",))); b.paint(scars(4, 9, V(-.3, .5, -.3), V(.3, 1.7, .4))); b.paint(grime(.5))
    b.meta.update(tall=1.95, marks={"mouth": ["jaw", list(h(0, -.07, .3))], "throw": ["hand_r", [-.37, .68, .26]], "furnace": ["chest", [0, 1.27, .26]], "smoke": ["chest", [.131, 1.9, -.31]]})
    return b


def bomb(b, bone, c, r):
    T = []; n = 7
    for i in range(4):
        for j in range(n):
            def q(i, j): t = np.pi * i / 4; f = 2 * np.pi * j / n; return c + r * V(np.sin(t) * np.cos(f), np.cos(t), np.sin(t) * np.sin(f))
            if i < 3: T.append([q(i, j), q(i + 1, j + 1), q(i + 1, j)])
            if i > 0: T.append([q(i, j), q(i, j + 1), q(i + 1, j + 1)])
    b.faces(bone, T, IRON_C, IRON, .1); b.tube(bone, [c + V(0, r * .9, 0), c + V(0, r * 1.25, 0)], [r * .4, r * .36], BRASS, 6); b.tube(bone, [c + V(0, r * 1.2, 0), c + V(r * .3, r * 1.9, 0)], [r * .12, r * .1], V(.3, .25, .18), 4, SKIN)


def _plate_on(h): # an iron cheek on its right
    P = [h(-.05, .085, .16), h(-.115, .07, .06), h(-.128, -.02, .07), h(-.115, -.075, .06), h(-.075, -.03, .2), h(-.06, .015, .25)]; out = h.d(-.018, .003, .008); Q = [p + out for p in P]; c = sum(Q) / 6; T = []
    for i in range(6): a, e = Q[i], Q[(i + 1) % 6]; T += [[c, a, e], [a, P[i], P[(i + 1) % 6]], [a, P[(i + 1) % 6], e]]
    T = np.array(T, float); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); flip = ((T.mean(1) - h(0, 0, .1)) * n).sum(1) < 0; T[flip] = T[flip][:, ::-1]; return T
