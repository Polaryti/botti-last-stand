#!/usr/bin/env python3
"""Writes maps/campanara.tscn: Campanara, the Bell-Mountain of the founders (docs/CAMPANARA.md, DEC-030).

    python3 tools/make_campanara_map.py          (from the project root)

The map is laid out here in code, then opened and moved about in the Godot editor like any other map.
North is -Z, west -X. Angles round the mountain are measured from east (+X) towards south (+Z).

The island is one mountain city. A plain rings it by the sea; out of it the mountain rises in four
walled tiers, each a mesa (MapCampana "tier") whose cliffs are faced with the founders' ramparts:

  The plain: Founders' Cove (south-west), where the merchant ship from Selvaria runs aground; the
    Mooring Fields (west), the Brass Armada's camp and the Boarding Stage; the Harbour of the Tribes
    (east), the tribes' ships burning on the beaches; the Terraces (south) and the Hermitage Crag
    beyond them, reached by the Bell Bridge.
  The Lower Ring (15 m): the Old Town, its houses against the walls, the Fountain of Bells and the
    Founders' Campanile. In front of the Great Face, sunk below it, the Temple Court.
  The Founders' Quarter (29 m): guild houses, and on its north side the Foundry.
  The Ringers' Walk (43 m): the terrace round the summit, over the Great Face.
  The Crown (56 m): the Carillon, its door to the east, the tribes' side.

The Great Face is the Ringers' Walk's south cliff, 34 m from the Temple Court to the top: the old gods
stand carved in it, chained and gagged in brass by the founders, and the Temple Beneath is cut into
its foot. Each of the five bell towers holds a bell cast against one god (CampanaCity.GOD_BELLS).

The Processional Way climbs the mountain in a spiral of ramps (east, north, west, south, then the
Crown): the Godsbreaker Ram's road. Other ramps come up from the plain on every side, and steam
bell-lifts climb the walls (MapCampana "bell_lift"). Every road is checked here for its grade and for
running into another road; every house for standing on its tier and off the roads.
"""
import math
import os
import random
import re
import sys

OUT = "maps/campanara.tscn"

SCRIPTS = [
    ("map_root", "root"), ("map_level", "level"), ("map_hill", "hill"), ("map_road", "road"),
    ("map_fonta", "fonta"), ("map_campana", "campana"), ("map_vael", "vael"), ("map_spot", "spot"),
    ("map_thing", "thing"),
]

ISLE_R = 165.0
ISLE_WOBBLE = 0.03
# The shore every 15 degrees from east towards south: the Harbour's long beaches in the east, the
# Terraces in the south, Founders' Cove's bay in the south-west, the Mooring Fields in the west, the
# sea cliffs under the Foundry in the north.
SHORE = [166, 164, 160, 156, 152, 150, 150, 152, 150, 138, 150, 160,
         168, 170, 166, 160, 152, 146, 142, 142, 146, 152, 158, 164]

# The tiers: (name, centre x, centre z, radius, stretch along X, top, wall's fall from rim to foot).
TIERS = {
    "LowerRing": (2.0, -4.0, 84.0, 1.22, 16.0, 3.0),
    "FoundersQuarter": (8.0, -26.0, 48.0, 1.35, 33.0, 2.6),
    "RingersWalk": (8.0, -6.0, 36.0, 1.3, 50.0, 2.6),
    "Crown": (12.0, -14.0, 16.0, 1.75, 64.0, 2.4),
}
T1, T2, T3, CROWN = (TIERS[k] for k in ("LowerRing", "FoundersQuarter", "RingersWalk", "Crown"))
COURT_Y = 9.0
CRAG = (30.0, 128.0, 12.0, 1.2, 26.0, 3.0)
PLAIN_Y = 4.0 # about where the plain meets the Lower Ring's wall
PLAIN_FLOOR = 1.7 # the plain's own height at the ramps' feet, out from the wall (measured in the game)
PLAIN_LEAD = 12.0 # the lead-in from the plain up to a ramp's foot

nodes = []
curves = []
names = {}
roads_made = [] # (name, [(x, y, z)], width)
keep_out = [] # (x, z, radius, what): places no house may stand


def uniq(base):
    names[base] = names.get(base, 0) + 1
    return base if names[base] == 1 else "%s%d" % (base, names[base])


def num(v):
    return ("%.5f" % v).rstrip("0").rstrip(".") if abs(v) > 1e-9 else "0"


# A piece's local +Z points to (-sin(yaw), cos(yaw)) on the map (LL-049).
def xf(x, y, z, yaw_deg=0.0):
    a = math.radians(yaw_deg)
    c, s = math.cos(a), math.sin(a)
    return "Transform3D(%s, 0, %s, 0, 1, 0, %s, 0, %s, %s, %s, %s)" % (num(c), num(-s), num(s), num(c), num(x), num(y), num(z))


def facing(dx, dz):
    """The yaw that turns a piece's +Z towards (dx, dz) on the map."""
    return math.degrees(math.atan2(-dx, dz))


def node(name, parent, script, at=None, **props):
    name = uniq(name)
    lines = ['[node name="%s" type="Node3D" parent="%s"]' % (name, parent)]
    if at is not None:
        lines.append("transform = " + xf(*at))
    lines.append('script = ExtResource("%s")' % script)
    for k, v in props.items():
        if isinstance(v, bool):
            v = "true" if v else "false"
        elif isinstance(v, (int, float)):
            v = num(v)
        elif isinstance(v, str) and not v.startswith(("Color(", "Vector2(", "Vector3(", "PackedFloat32Array(", "PackedVector3Array(")):
            v = '"%s"' % v
        lines.append("%s = %s" % (k, v))
    nodes.append("\n".join(lines))
    return name if parent == "." else parent + "/" + name


def group(name, parent="."):
    name = uniq(name)
    nodes.append('[node name="%s" type="Node3D" parent="%s"]' % (name, parent))
    return name if parent == "." else parent + "/" + name


def road(name, parent, points, width=5.0, blend=2.5, draw=True):
    """A road carved into the land through (x, y, z) points, at those heights."""
    cid = "Curve_%d" % (len(curves) + 1)
    flat = ", ".join("0, 0, 0, 0, 0, 0, %s, %s, %s" % (num(p[0]), num(p[1]), num(p[2])) for p in points)
    curves.append('[sub_resource type="Curve3D" id="%s"]\n_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d'
                  % (cid, flat, ", ".join("0" for _ in points), len(points)))
    lines = ['[node name="%s" type="Path3D" parent="%s"]' % (uniq(name), parent), 'script = ExtResource("road")',
             'curve = SubResource("%s")' % cid, "width = %s" % num(width), "cut = true", "cut_blend = %s" % num(blend)]
    if not draw:
        lines.append("draw = false")
    nodes.append("\n".join(lines))
    roads_made.append((name, points, width))


def spot(parent, kind, at, text=None):
    props = {"kind": kind}
    if text:
        props["text"] = text
    node(kind.capitalize(), parent, "spot", at, **props)


def fonta(name, parent, kind, at, **props):
    return node(name, parent, "fonta", at, kind=kind, **props)


def campana(name, parent, kind, at, **props):
    return node(name, parent, "campana", at, kind=kind, **props)


def vael(name, parent, kind, at, **props):
    return node(name, parent, "vael", at, kind=kind, **props)


def thing(name, parent, kind, at):
    return node(name, parent, "thing", at, kind=kind)


# --- Geometry of the tiers ------------------------------------------------------------------------

def rim_point(tier, a_deg, out=0.0):
    """A point `out` metres beyond a tier's rim (negative: inside it), at angle a round its centre."""
    cx, cz, r, st, _top, _w = tier
    a = math.radians(a_deg)
    return (cx + (r * st + out) * math.cos(a), cz + (r + out) * math.sin(a))


def inside(tier, x, z, margin=0.0):
    """Whether (x, z) is on a tier's top, at least `margin` in from its rim."""
    cx, cz, r, st, _top, _w = tier
    ax, az = r * st - margin, r - margin
    if ax <= 0 or az <= 0:
        return False
    return ((x - cx) / ax) ** 2 + ((z - cz) / az) ** 2 <= 1.0


def height_at(x, z):
    """The land's height as the tiers make it (not the plain's own rise, nor the court)."""
    best = PLAIN_Y
    for t in (T1, T2, T3, CROWN):
        if inside(t, x, z):
            best = max(best, t[4])
    return best


def spiral(lower, upper, a0, a1, out, steps=7, onto=10.0):
    """A ramp from `lower`'s top up to `upper`'s, round `upper` `out` metres beyond its rim from angle
    a0 to a1, then in onto it. Starts on `lower` (or the plain)."""
    y0 = lower[4] if lower else PLAIN_Y
    y1 = upper[4]
    pts = []
    for k in range(steps + 1):
        f = k / steps
        a = a0 + (a1 - a0) * f
        x, z = rim_point(upper, a, out)
        pts.append((round(x, 1), round(y0 + (y1 - y0) * f, 2), round(z, 1)))
    x, z = rim_point(upper, a1, -onto)
    pts.append((round(x, 1), y1, round(z, 1)))
    if lower is None:
        # From the plain itself: the land there lies at PLAIN_FLOOR, not PLAIN_Y, so a lead-in runs down
        # to it, straight on out from the ramp's foot, rather than leaving a bank to jump up (Mario, 21 Dec).
        (ax, ay, az), (bx, by, bz) = pts[0], pts[1]
        dx, dz = ax - bx, az - bz
        d = math.hypot(dx, dz)
        pts.insert(0, (round(ax + dx / d * PLAIN_LEAD, 1), PLAIN_FLOOR, round(az + dz / d * PLAIN_LEAD, 1)))
    return pts


SOLIDS = [] # (x, z, reach, what): solid props, kept off the roads (check)

# --- The land ------------------------------------------------------------------------------------
land = group("Land")
fonta("Isle", land, "isle", (0, 0, 0), size=ISLE_R, wide=ISLE_WOBBLE, shore="PackedFloat32Array(%s)" % ", ".join("%.1f" % r for r in SHORE), on_ground=False)
# The plain rising gently to the mountain's foot.
node("Rise", land, "hill", (4, 0, -6), height=3.0, radius=95.0)
for name, t in TIERS.items():
    cx, cz, r, st, top, wall = t
    campana(name, land, "tier", (cx, top, cz), size=r, wide=wall, stretch=st, rag=0.025, on_ground=False)
campana("HermitageCrag", land, "tier", (CRAG[0], CRAG[4], CRAG[1]), size=CRAG[2], wide=CRAG[5], stretch=CRAG[3], rag=0.08, on_ground=False)
# The Temple Court, sunk in the Lower Ring at the Great Face's foot.
COURT = (8.0, 43.0, 44.0, 24.0)
node("TempleCourt", land, "level", (COURT[0], COURT_Y, COURT[1]), size="Vector2(%d, %d)" % (COURT[2], COURT[3]), blend=1.6)
keep_out.append((COURT[0], COURT[1], 26.0, "the Temple Court"))
# The Mooring Fields, levelled for the Armada's camp.
node("Camp", land, "level", (-128, 3.0, -8), size="Vector2(30, 60)", blend=10.0)

# --- Roads ---------------------------------------------------------------------------------------
roads = group("Roads")
# The Processional Way: the Ram's road, from the Lower Ring's east up round the Founders' Quarter (north),
# the Ringers' Walk (west) and the Crown (south and east) to the Carillon's door.
PROC1 = spiral(T1, T2, 12, -68, 7.0, steps=8)
PROC2 = spiral(T2, T3, -78, -178, 7.0, steps=10)
PROC3 = spiral(T3, CROWN, -178, -330, 7.5, steps=12, onto=6.0)
road("ProcessionalWay", roads, PROC1, width=5.2)
road("ProcessionalWay", roads, PROC2, width=5.2)
road("ProcessionalWay", roads, PROC3, width=5.2)
# Up from the plain to the Lower Ring: the Kings' Stair from the Mooring Fields, the Cove Road, the
# Harbour Gate and the tribes' siege ramp on the north-east.
road("KingsStair", roads, spiral(None, T1, 146, 184, 6.5, steps=6), width=5.0)
road("CoveRoad", roads, spiral(None, T1, 98, 128, 6.5, steps=5), width=4.6)
road("HarbourGate", roads, spiral(None, T1, 62, 32, 6.5, steps=5), width=5.0)
road("TribesRamp", roads, spiral(None, T1, -32, 6, 6.5, steps=6), width=5.0)
# The Lower Ring to the Founders' Quarter on the west, the Old Town's way up.
road("TownRamp", roads, spiral(T1, T2, 127, 206, 7.0, steps=9), width=4.6)
# Down into the Temple Court from the Lower Ring, on its west.
road("CourtStair", roads, [(COURT[0] - 44, 15.0, COURT[1] + 4), (COURT[0] - 30, 12.0, COURT[1] + 4), (COURT[0] - 16, COURT_Y, COURT[1] + 4)], width=4.4, blend=1.6)

# --- Founders' Cove: the merchant ship from Selvaria runs aground here ------------------------------
cove = group("FoundersCove")
fonta("ShoreCrates", cove, "shore_crates", (-96, 0, 106, 40))
for (x, z) in [(-98, 98), (-94, 102), (-102, 94), (-90, 98)]:
    spot(cove, "start", (x, 0, z))

# --- The Mooring Fields: the Brass Armada's camp --------------------------------------------------
camp = group("MooringFields")
for (x, z, h) in [(-138, -44, 15.0), (-146, 12, 16.0), (-124, 34, 14.0)]:
    campana("MooringMast", camp, "mooring_mast", (x, 0, z), size=h)
campana("BoardingStage", camp, "boarding_stage", (-128, 0, -22, 0))
for (x, z, yaw, s) in [(-140, -10, 90, 6.0), (-134, -30, 90, 6.0), (-146, -26, 90, 6.5), (-128, 14, 0, 6.0), (-118, 20, 0, 6.0),
                       (-136, 26, 0, 7.0), (-120, -46, 180, 6.0), (-112, 34, 0, 5.5)]:
    campana("Tent", camp, "tent", (x, 0, z, yaw), size=s)
    SOLIDS.append((x, z, s * 0.7, "a tent"))
for (x, z, yaw, length) in [(-117, -32, 90, 12.0), (-120, 4, 90, 12.0)]:
    campana("Barricade", camp, "barricade", (x, 0, z, yaw), size=length)
    SOLIDS.append((x, z, length * 0.5 + 1.0, "a barricade"))
for (x, z) in [(-118, -14), (-116, 8)]:
    campana("FieldGun", camp, "field_gun", (x, 0, z, -90))
    SOLIDS.append((x, z, 2.0, "a field gun"))
for (x, z) in [(-132, -4), (-122, -18), (-124, 8), (-142, -38), (-130, 22)]:
    campana("GasLamp", camp, "gas_lamp", (x, 0, z))
thing("Campfire", camp, "bonfire", (-136, 0, 0))
vael("Cargo", camp, "cargo", (-148, 0, -4, 20))
vael("Cargo", camp, "cargo", (-128, 0, -38, 70))
vael("SupplyRack", camp, "supply_rack", (-140, 0, 32, 0))
vael("Banner", camp, "banner", (-126, 0, -6, 90), size=5.0)

# --- The bell towers: one bell for each god ---------------------------------------------------------
# (index, name, god, x, z, top, height, facing towards)
TOWERS = [
    (0, "Founders' Bell", "founders", -82.0, -26.0, T1[4], 17.0, (1, 0)),
    (1, "Bell of Thaleon", "thaleon", 88.0, 18.0, T1[4], 16.0, (-1, 0)),
    (2, "Bell of Venadora", "venadora", 46.0, -54.0, T2[4], 15.0, (0, 1)),
    (3, "Bell of Pelagros", "pelagros", 60.0, -24.0, T2[4], 15.0, (-1, 0)),
    (4, "Bell of Al'quimelea", "alquimelea", 34.0, 21.0, T3[4], 14.0, (-1, 0)),
]
belfries = group("Belfries")
for (i, title, god, x, z, top, high, look) in TOWERS:
    campana(title.replace("'", "").replace(" ", ""), belfries, "bell_tower", (x, top, z, facing(*look)), size=high, index=i, title=title, god=god)
    keep_out.append((x, z, 9.0, title))

# --- The Crown: the Carillon, its door to the east --------------------------------------------------
crown = group("TheCrown")
CARILLON = (24.0, -14.0)
campana("TheCarillon", crown, "carillon", (CARILLON[0], CROWN[4], CARILLON[1], -90))
for (x, z) in [(32, -22), (32, -6), (-8, -24), (-8, -4)]:
    campana("GasLamp", crown, "gas_lamp", (x, CROWN[4], z))
for (x, z) in [(-12, -14), (2, -26), (2, -2)]:
    fonta("Cypress", crown, "cypress", (x, CROWN[4], z), size=8.0)
keep_out.append((CARILLON[0] - 15, CARILLON[1], 24.0, "the Carillon"))

# --- The Great Face: the old gods, the Temple Beneath ----------------------------------------------
face = group("GreatFace")
FACE_Z = 30.6 # the foot of the Ringers' Walk's south wall, at the court's middle
campana("TempleBeneath", face, "temple_face", (COURT[0], COURT_Y, FACE_Z, 0), size=20.0, wide=10.0, on_ground=False)
# The old gods of the archipelago (FontaBuilder.GODS), carved standing at the face's foot: two in the
# court either side of the temple, two out on the Lower Ring, one fallen into the court.
for (x, y, z, variant) in [(-10, COURT_Y, 33.0, 1), (26, COURT_Y, 33.0, 4), (-22, T1[4], 27.5, 2), (49, T1[4], 24.0, 0)]:
    campana("Colossus", face, "colossus", (x, y, z, 0), size=26.0, variant=variant)
    SOLIDS.append((x, z, 26.0 / 5.2 * 1.4, "a colossus"))
    keep_out.append((x, z, 26.0 / 5.2 * 1.4 + 1.0, "a colossus"))
fonta("FallenGod", face, "fallen_god", (14, COURT_Y, 46, 200), size=9.0, variant=3)
for (x, z) in [(-4, 50), (0, 52), (-9, 42), (26, 46)]:
    fonta("BrokenColumn", face, "broken_column", (x, COURT_Y, z), size=4.0 + (x % 3))
for (x, z) in [(-12, 52), (28, 52)]:
    fonta("Column", face, "column", (x, COURT_Y, z), size=6.0)
fonta("Altar", face, "god_head", (2, COURT_Y, 44, 150), size=3.6, variant=1)
for (x, z) in [(-13, 47), (29, 41), (0, 54), (16, 54)]:
    campana("GasLamp", face, "gas_lamp", (x, COURT_Y, z))

# --- The bell-lifts ------------------------------------------------------------------------------------
lifts = group("BellLifts")
# (x, z, towards): standing at a wall's foot, facing it.
def lift_at(tier, a_deg, out):
    """A lift at a tier's wall's foot, `out` metres beyond its rim at angle a, facing the wall."""
    cx, cz, r, st, _top, _w = tier
    x, z = rim_point(tier, a_deg, out)
    nx, nz = math.cos(math.radians(a_deg)) / (r * st), math.sin(math.radians(a_deg)) / r
    n = math.hypot(nx, nz)
    return (round(x, 2), round(z, 2), (-nx / n, -nz / n))


# The Mooring Fields' lift up to the Lower Ring (north of the Kings' Stair), the Great Face's, the
# Foundry's up to the Ringers' Walk, and the one up to the Crown.
LIFTS = [lift_at(T1, 202, 4.6), (37.0, 28.4, (0, -1)), (32.0, -43.0, (0, 1)), (8.0, -35.0, (0, 1))]
for (x, z, look) in LIFTS:
    campana("BellLift", lifts, "bell_lift", (x, 0, z, facing(*look)))
    keep_out.append((x - look[0] * 2.0, z - look[1] * 2.0, 6.0, "a lift"))

# --- The Foundry, on the Founders' Quarter's north side -----------------------------------------------
foundry = group("Foundry")
campana("CastingHall", foundry, "foundry_hall", (-24, T2[4], -57, 0), size=22.0, wide=11.0)
for (x, z, h) in [(-38, -50, 22.0), (-8, -62, 24.0), (-14, -66, 18.0)]:
    campana("Chimney", foundry, "chimney", (x, T2[4], z), size=h)
for (x, z) in [(-4, -57)]:
    campana("Furnace", foundry, "furnace", (x, T2[4], z, -90))
campana("CastingPit", foundry, "casting_pit", (4, T2[4], -64), size=2.6)
keep_out.append((6, -62, 9.0, "the casting pit and its crane"))
vael("Crane", foundry, "crane", (10, T2[4], -60, 90), size=8.0)
for (x, z) in [(-40, -56), (-4, -54)]:
    campana("GasLamp", foundry, "gas_lamp", (x, T2[4], z))
keep_out.append((-20, -56, 22.0, "the Foundry"))

# --- The Harbour of the Tribes ---------------------------------------------------------------------
harbour = group("Harbour")
# Each run up the beach, its bow towards the mountain (turned a little off it, as they came in).
for (x, z, turn, s, tribe) in [(160, 26, -18, 26.0, "vael"), (128, 92, 14, 20.0, "fonta"), (68, -127, -12, 22.0, "thalys"),
                               (150, -56, 10, 14.0, "selva"), (158, -36, -8, 12.0, "selva")]:
    campana("WarShip", harbour, "war_ship", (x, 0, z, round(facing(-x, -z) + turn, 1)), size=s, tribe=tribe)
for (x, z, tribe) in [(136, 30, "vael"), (116, 86, "fonta"), (62, -112, "thalys"), (128, -60, "selva")]:
    campana("WarCamp", harbour, "war_camp", (x, 0, z), tribe=tribe)
for (x, z) in [(150, 50), (146, 72), (156, 0)]:
    vael("Wreck", harbour, "wreck", (x, 0, z, x * 3 % 360), size=9.0)

# --- The Terraces and the Hermitage Crag, over the Bell Bridge ------------------------------------
south = group("Terraces")
campana("BellBridge", south, "bell_bridge", (CRAG[0], T1[4], 97.0, 0), size=48.0, on_ground=False)
keep_out.append((CRAG[0], 97.0, 26.0, "the Bell Bridge"))
campana("HermitageChapel", south, "chapel", (CRAG[0] + 3, CRAG[4], CRAG[1] + 4, 180))
for (x, z) in [(CRAG[0] - 8, CRAG[1] + 2), (CRAG[0] + 9, CRAG[1] - 3)]:
    fonta("Cypress", south, "cypress", (x, CRAG[4], z), size=9.0)

# --- The Old Town: houses on every tier ------------------------------------------------------------
town = group("OldTown")
campana("BellFountain", town, "bell_fountain", (-80, T1[4], 6))
keep_out.append((-80, 6, 12.0, "the Fountain of Bells"))
for (x, z) in [(-72, -2), (-88, -2), (-72, 14), (-88, 14)]:
    campana("GasLamp", town, "gas_lamp", (x, T1[4], z))
vael("Bunting", town, "bunting", (-80, T1[4], 6, 90), size=18.0)
thing("Stall", town, "stall_red", (-90, 0, 4))
thing("Stall", town, "stall_blue", (-70, 0, 8))


def near_road(x, z, reach):
    for (_n, pts, width) in roads_made:
        for i in range(len(pts) - 1):
            ax, _ay, az = pts[i]
            bx, _by, bz = pts[i + 1]
            dx, dz = bx - ax, bz - az
            ll = dx * dx + dz * dz
            t = 0.0 if ll < 1e-6 else max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / ll))
            px, pz = ax + dx * t, az + dz * t
            if math.hypot(x - px, z - pz) < reach + width * 0.5:
                return True
    return False


def near_kept(x, z, reach):
    for (kx, kz, kr, _what) in keep_out:
        if math.hypot(x - kx, z - kz) < kr + reach:
            return True
    return False


houses = []


def house_row(tier, above, a0, a1, out, look_out, gap=(1.0, 3.0), storeys=(2, 4), seed=1):
    """Houses round `tier`, their middles `out` metres beyond the rim of `above` (its wall at their
    backs), or `out` metres inside `tier`'s own rim (negative) when above is None. They face out from
    the mountain, or in towards it."""
    rng = random.Random(seed)
    ref = above if above else tier
    cx, cz, r, st, _t, _w = ref
    ax, az = r * st + out, r + out
    a = a0
    step = 1 if a1 > a0 else -1
    while (a - a1) * step < 0:
        rad = math.radians(a)
        x, z = cx + ax * math.cos(rad), cz + az * math.sin(rad)
        # Facing along the ellipse's normal there.
        nx, nz = math.cos(rad) / ax, math.sin(rad) / az
        n = math.hypot(nx, nz)
        nx, nz = nx / n, nz / n
        if not look_out:
            nx, nz = -nx, -nz
        width = rng.uniform(5.5, 7.5)
        depth = rng.uniform(6.0, 7.0)
        reach = max(width, depth) * 0.5 + 0.6
        ok = inside(tier, x, z, 3.0 + depth * 0.5)
        # Clear of every higher tier's wall (the Ringers' Walk overhangs the Founders' Quarter in the
        # south), and of the roads' banks.
        for higher in (T1, T2, T3, CROWN):
            if higher[4] > tier[4] and inside(higher, x, z, -(higher[5] + reach + 0.8)):
                ok = False
        ok = ok and not near_road(x, z, reach + 3.6) and not near_kept(x, z, reach)
        ok = ok and all(math.hypot(x - hx, z - hz) > (reach + hr) * 0.92 for (hx, hz, hr) in houses)
        if ok:
            houses.append((x, z, reach))
            campana("House", town, "townhouse", (round(x, 2), tier[4], round(z, 2), round(facing(nx, nz), 1)),
                    size=round(width, 2), wide=round(depth, 2), index=rng.randint(*storeys), variant=rng.randint(0, 3))
        # On round the arc by a house and a lane.
        circ = math.hypot(ax * math.sin(rad), az * math.cos(rad))
        a += step * math.degrees((width + rng.uniform(*gap)) / max(circ, 1.0))


# The Lower Ring: a row with its backs to the upper tiers' walls, and a row facing out over the plain
# along the rampart walk.
house_row(T1, T2, -200, 160, 7.6, True, storeys=(3, 4), seed=11)
house_row(T1, None, -200, 160, -9.0, False, seed=12)
# The Lower Ring's south, where the Founders' Quarter does not reach: its backs to the Ringers' Walk.
house_row(T1, T3, 100, 165, 7.2, True, storeys=(3, 4), seed=13)
house_row(T1, T3, 15, 80, 7.2, True, storeys=(3, 4), seed=17)
# The Founders' Quarter: its backs to the Ringers' Walk's wall, and along its own rim.
house_row(T2, T3, -235, 5, 7.0, True, storeys=(3, 5), seed=14)
house_row(T2, None, -235, 5, -8.0, False, storeys=(2, 3), seed=15)
# Where the Lower Ring is wide (the west and the south), a middle row between the two, along a lane.
house_row(T1, None, -200, 160, -21.0, True, gap=(0.8, 2.4), storeys=(2, 4), seed=18)
house_row(T1, None, -200, 160, -31.0, False, gap=(0.8, 2.4), storeys=(3, 4), seed=19)
# The Founders' Quarter's north, round the Foundry, and a second row along its rim.
house_row(T2, None, -235, 5, -18.0, True, gap=(0.8, 2.4), storeys=(3, 4), seed=20)
# The Ringers' Walk: tall houses round the Crown.
house_row(T3, CROWN, -260, 50, 6.8, True, storeys=(3, 4), seed=16)

# --- The archipelago, far out at sea: the islands the party has crossed ---------------------------
far = group("Archipelago")
HORIZON = [(270, 120, 70.0), (260, -170, 80.0), (190, 260, 55.0), (-260, -210, 60.0), (40, -300, 90.0), (-320, 40, 75.0)]
STACKS = [(186, 60, 11.0), (-186, -80, 10.0), (100, -170, 9.0), (176, 120, 12.0)]
for (x, z, s) in HORIZON:
    fonta("HorizonIsle", far, "horizon_isle", (x, 0, z, x % 360), size=s, on_ground=False)
for (x, z, s) in STACKS:
    fonta("SeaStack", far, "sea_stack", (x, 0, z, x * 7 % 360), size=s, on_ground=False)

# --- Supplies ------------------------------------------------------------------------------------
loot = group("Loot")


def open_spot(tier, a_deg, out):
    """A spot round a tier `out` metres inside its rim (negative: beyond it, on what lies below), if it
    is open ground: on its tier, off the roads, clear of houses, walls and what is kept."""
    x, z = rim_point(tier, a_deg, -out)
    ok = height_at(x, z) == (tier[4] if out > 0 else PLAIN_Y) or (out <= 0 and height_at(x, z) <= T1[4])
    for higher in (T1, T2, T3, CROWN):
        if higher[4] > height_at(x, z) and inside(higher, x, z, -(higher[5] + 3.0)):
            ok = False
    if out > 0 and not inside(tier, x, z, 4.0):
        ok = False
    ok = ok and not near_road(x, z, 4.0) and not near_kept(x, z, 2.0)
    ok = ok and all(math.hypot(x - hx, z - hz) > hr + 2.0 for (hx, hz, hr) in houses)
    return (round(x, 1), round(z, 1)) if ok else None


def scatter(tier, angles, outs, kind, limit):
    placed = 0
    for a in angles:
        for o in outs:
            p = open_spot(tier, a, o)
            if p:
                spot(loot, kind, (p[0], 0, p[1]))
                placed += 1
                break
        if placed >= limit:
            break
    return placed


made = 0
made += scatter(T1, range(0, 360, 26), [-14, -18, -24], "loot", 9)       # the plain round the mountain
made += scatter(T1, range(8, 368, 34), [6, 9, 14], "loot", 8)            # the Lower Ring
made += scatter(T2, range(14, 374, 45), [5, 8, 11], "loot", 5)           # the Founders' Quarter
made += scatter(T3, range(20, 380, 60), [4, 6, 9], "loot", 4)            # the Ringers' Walk
made += scatter(CROWN, [0, 90, 180, 270], [3, 5], "loot", 2)             # the Crown
spot(loot, "loot", (COURT[0] - 6, 0, COURT[1] + 6))                     # the Temple Court
spot(loot, "loot", (CRAG[0] - 4, 0, CRAG[1] + 6))                       # the Hermitage
poi = scatter(T1, range(30, 390, 60), [8, 12], "poi", 6) + scatter(T2, [60, 240], [6, 9], "poi", 2)
print("loot spots:", made + 2, " points of interest:", poi)

# --- Names on the map screen ---------------------------------------------------------------------
places = group("Places")
for (x, z, text) in [(-100, 104, "Founders' Cove"), (-80, 6, "Fountain of Bells"), (CARILLON[0] - 10, CARILLON[1], "The Carillon"),
                     (-20, -56, "The Foundry"), (136, 20, "Harbour of the Tribes"),
                     (COURT[0], COURT[1], "Temple Court"), (CRAG[0], CRAG[1], "Hermitage")]:
    spot(places, "place", (x, 0, z), text=text)
for (x, z, text) in [(-136, -2, "Mooring Fields"), (-70, 40, "Lower Ring"), (40, -60, "Founders' Quarter"), (-20, 10, "Ringers' Walk"),
                     (8, 26, "The Great Face"), (60, 112, "The Terraces")]:
    spot(places, "region", (x, 0, z), text=text)

# --- Everything that grows: planted last, round all of the above ---------------------------------
fonta("Flora", ".", "flora", (0, 0, 0), size=162.0, on_ground=False)


# --- Checks ---------------------------------------------------------------------------------------
def check():
    bad = []
    for (name, pts, width) in roads_made:
        for i in range(len(pts) - 1):
            (ax, ay, az), (bx, by, bz) = pts[i], pts[i + 1]
            run = math.hypot(bx - ax, bz - az)
            grade = abs(by - ay) / max(run, 0.01)
            if grade > 0.24:
                bad.append("%s segment %d is too steep: %.2f" % (name, i, grade))
    # Roads that pass close to one another at different heights would carve each other away.
    for i, (na, pa, wa) in enumerate(roads_made):
        for j, (nb, pb, wb) in enumerate(roads_made):
            if j <= i or na == nb:
                continue
            for p in pa:
                for k in range(len(pb) - 1):
                    (ax, ay, az), (bx, by, bz) = pb[k], pb[k + 1]
                    dx, dz = bx - ax, bz - az
                    ll = dx * dx + dz * dz
                    t = 0.0 if ll < 1e-6 else max(0.0, min(1.0, ((p[0] - ax) * dx + (p[2] - az) * dz) / ll))
                    d = math.hypot(p[0] - (ax + dx * t), p[2] - (az + dz * t))
                    y = ay + (by - ay) * t
                    if d < (wa + wb) * 0.5 + 5.0 and abs(y - p[1]) > 1.5:
                        bad.append("%s meets %s at (%.0f, %.0f): %.1f m apart, %.1f m between their heights" % (na, nb, p[0], p[2], d, abs(y - p[1])))
    for (x, z, size, what) in SOLIDS:
        if near_road(x, z, size):
            bad.append("%s at (%.0f, %.0f) stands on a road" % (what, x, z))
    for (x, z, look) in LIFTS:
        if near_road(x, z, 7.0):
            bad.append("the lift at (%.0f, %.0f) stands on a road" % (x, z))
    for (i, title, god, x, z, top, high, look) in TOWERS:
        tier = {T1[4]: T1, T2[4]: T2, T3[4]: T3}[top]
        if not inside(tier, x, z, 2.5):
            bad.append("%s is not well inside its tier" % title)
        if near_road(x, z, 8.5):
            bad.append("%s stands on a road" % title)
    return bad


# The merchant ship's course (CampanaWar.MERCHANT_FROM, _TURN, _AGROUND): clear of every rock at sea.
MERCHANT = [(-224.0, 252.0), (-132.0, 214.0), (-110.0, 112.0)]


def merchant_clear():
    bad = []
    (ax, az), (bx, bz), (cx, cz) = MERCHANT
    for k in range(41):
        f = k / 40.0
        x = (1 - f) ** 2 * ax + 2 * (1 - f) * f * bx + f * f * cx
        z = (1 - f) ** 2 * az + 2 * (1 - f) * f * bz + f * f * cz
        for (sx, sz, size) in HORIZON + STACKS:
            if math.hypot(x - sx, z - sz) < size * 1.1 + 16.0:
                bad.append("the merchant's course passes the rock at (%.0f, %.0f)" % (sx, sz))
                break
    return bad


def write():
    out = ["[gd_scene load_steps=%d format=3]" % (len(SCRIPTS) + len(curves) + 1), ""]
    for path, sid in SCRIPTS:
        out.append('[ext_resource type="Script" path="res://scripts/map/%s.gd" id="%s"]' % (path, sid))
    out.append("")
    for c in curves:
        out.append(c)
        out.append("")
    out.append('[node name="Campanara" type="Node3D"]\nscript = ExtResource("root")\nplay_half = 196.0\nland_half = 204\nforest_wall = false\ngrass = 0.6\nroughness = 1.6\ncalm_radius = 120.0\nlook = "campanara"')
    out.append("")
    for n in nodes:
        out.append(n)
        out.append("")
    # The hollows tests/crawl.gd found and filled are not written here: carried over from the scene as it is.
    text = "\n".join(out)
    if os.path.exists(OUT):
        was = re.search(r"\nfills = PackedVector3Array\([^)]*\)", open(OUT).read())
        if was:
            text = text.replace('script = ExtResource("root")', 'script = ExtResource("root")' + was.group(0), 1)
    with open(OUT, "w") as f:
        f.write(text)
    print("wrote", OUT, len(nodes), "nodes,", len(houses), "houses")


ROADS_OUT = "scripts/campana_roads.gd"


def write_roads():
    """The roads' points for the game's code (CampanaRoads): the Ram's road, and the walk test."""
    joined = {}
    for (name, pts, _w) in roads_made:
        joined.setdefault(name, []).extend(pts if name not in joined else pts)
    lines = ["class_name CampanaRoads", "## Written by tools/make_campanara_map.py with maps/campanara.tscn: do not edit. Each road's",
             "## points (x, height, z), as cut into the land. The Processional Way runs on from one tier's ramp",
             "## to the next.", "", "const ROADS := {"]
    for name, pts in joined.items():
        lines.append('\t"%s": [%s],' % (name, ", ".join("Vector3(%g, %g, %g)" % p for p in pts)))
    lines.append("}")
    lines.append("")
    with open(ROADS_OUT, "w") as f:
        f.write("\n".join(lines))


if __name__ == "__main__":
    problems = check() + merchant_clear()
    for p in problems:
        print("CHECK:", p)
    write()
    write_roads()
    if problems and "--strict" in sys.argv:
        sys.exit(1)
