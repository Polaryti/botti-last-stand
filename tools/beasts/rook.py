from anatomy import *


def make():
    b = Beast("iron_rook"); fur, dark, skin = V(.12, .115, .135), V(.055, .05, .06), V(.4, .2, .17)
    for n, up, at in (("root", "", (0, 0, 0)), ("body", "root", (0, .45, 0)), ("neck", "body", (0, .52, .3)), ("head", "neck", (0, .6, .56)), ("jaw", "head", (0, .56, .62)), ("tail", "body", (0, .46, -.36)), ("leg_l", "body", (.1, .34, -.1)), ("leg_r", "body", (-.1, .34, -.1)), ("bomb", "body", (0, .16, -.02))): b.bone(n, up, at)
    for s, n in ((1, "l"), (-1, "r")): b.bone("wing_" + n, "body", (s * .13, .54, .12)); b.bone("wing2_" + n, "wing_" + n, (s * .62, .54, .2)); b.bone("wing3_" + n, "wing2_" + n, (s * 1.08, .54, .02))
    p = b.part("body", .017, 1500, .026); p.ell("body", (0, .45, .02), (.17, .16, .3), fur); p.ell("body", (0, .42, .14), (.13, .13, .17), fur * 1.3); p.cap(("body", "tail"), (0, .46, -.16), (0, .47, -.44), .11, .05, fur)
    p.cap(("body", "neck"), (0, .5, .2), (0, .53, .36), .09, .055, skin); p.cap(("neck", "head"), (0, .53, .36), (0, .6, .54), .048, .05, skin)
    for s, n in ((1, "l"), (-1, "r")): p.cap(("body", "wing_" + n), (s * .08, .52, .12), (s * .3, .55, .17), .075, .05, fur); p.cap("wing_" + n, (s * .24, .55, .16), (s * .62, .54, .2), .05, .034, fur); p.cap("wing2_" + n, (s * .62, .54, .2), (s * 1.08, .54, .02), .034, .022, fur); p.cap("leg_" + n, (s * .1, .36, -.1), (s * .11, .2, -.14), .045, .022, fur)
    h = Head((0, .6, .56), 6, 1.0); q = b.part("head", .0105, 700, .014); q.ell("head", h(0, .02, .03), V(.06, .058, .08), skin)
    for s in (1, -1): q.cap("head", h(s * .015, .05, .09), h(s * .055, .055, .04), .014, .017, dark); q.cut(h(s * .042, .026, .09), h(s * .056, .032, .065), .013, .014, col=(.02, .01, .01))
    eyes(b, h, (.045, .027, .082), .0115, col=V(1, .4, .08))
    # a beak of iron, too big for it
    b.tube("head", [h(0, .015, .08), h(0, .02, .18), h(0, -.005, .3), h(0, -.07, .37)], [.05, .046, .03, .002], IRON_PALE * .8, 7, IRON, flat=((0, 1, 0), 1.25)); b.tube("jaw", [h(0, -.03, .07), h(0, -.045, .18), h(0, -.06, .3)], [.036, .028, .003], IRON_C, 6, IRON); b.tube("head", [h(0, .012, .07), h(0, .014, .1)], [.062, .06], BRASS, 8)
    b.tufts("body", [(-.1, .56, .22), (0, .6, .24), (.1, .56, .22), (.08, .44, .28), (-.08, .44, .28)], (0, .1, .8), .1, fur, .028, 14, .5, 3)
    g_ = np.random.default_rng(5)
    def feather(bone, a, e, w, col):
        a, e = np.asarray(a, float), np.asarray(e, float); d = e - a; sd = unit(np.cross(d, V(0, 1, 0))) * w; m = a + d * .6; T = [[a - sd * .4, m - sd, m + sd], [a - sd * .4, m + sd, a + sd * .4], [m - sd, e, m + sd]]; b.faces(bone, T + [t[::-1] for t in T], col * g_.uniform(.7, 1.3), FUR, .12)
    for s, n in ((1, "l"), (-1, "r")):
        for i in range(6): x = .2 + i * .075; feather("wing_" + n, (s * x, .545, .15), (s * (x + .03), .52, -.34 - g_.uniform(0, .08)), .055, dark)
        for i in range(6): t = i / 5; x = .62 + t * .42; feather("wing2_" + n, (s * x, .54, .18 - t * .15), (s * (x + .12 + t * .1), .52, -.36 - g_.uniform(0, .08)), .055, dark if i != 3 else fur)
        for i in range(6): a = np.radians(100 - i * 22); l = .62 - .03 * abs(i - 3); feather("wing3_" + n, (s * 1.06, .54, .03), (s * (1.06 + np.sin(a) * l), .54, .03 - np.cos(a - np.pi) * l * -1 if False else .03 - np.cos(a) * l - .02 * i), .05, dark)
        b.tube("wing_" + n, [(s * .2, .585, .17), (s * .62, .57, .2)], [.02, .018], IRON_PALE, 5); b.tube("wing2_" + n, [(s * .62, .57, .2), (s * 1.06, .565, .03)], [.018, .012], IRON_PALE, 5); b.tube("wing2_" + n, [(s * .62, .53, .2), (s * .62, .6, .2)], [.04, .04], BRASS, 7)
        b.spike("wing3_" + n, (s * 1.06, .55, .04), (s * 1.2, .57, .26), .024, IRON_PALE, 5, mat=IRON)
        for k in (-1, 0, 1): b.spike("leg_" + n, (s * .11 + k * .025, .2, -.13), (s * .11 + k * .06, .1, -.02 if k else .02), .014, IRON_PALE, 4, mat=IRON)
        b.tube("leg_" + n, [(s * .1, .22, -.13), (s * .02, .17, -.04)], [.008, .008], IRON_PALE, 4)
    for i in range(5): feather("tail", ((i - 2) * .025, .47, -.36), ((i - 2) * .1, .44, -.78 + .03 * abs(i - 2)), .045, dark)
    b.tube("bomb", [(0, .16, -.24), (0, .16, -.14), (0, .16, .06), (0, .16, .18)], [.05, .075, .075, .012], IRON_C, 8); b.tube("bomb", [(0, .16, -.04), (0, .16, .0)], [.082, .082], BRASS, 8); [b.box("bomb", (np.cos(a) * .06, .16 + np.sin(a) * .06, -.24), (.02 + .06 * abs(np.cos(a)), .02 + .06 * abs(np.sin(a)), .1), RUST) for a in (0, 1.57, 3.14, 4.71)]
    b.tube("bomb", [(0, .16, -.25), (0, .16, -.28)], [.03, .01], FIRE, 6, GLOW); b.meta.update(tall=.8, marks={"mouth": ["jaw", list(h(0, -.03, .2))]}); return b
