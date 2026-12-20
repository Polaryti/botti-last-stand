#!/usr/bin/env python3
"""Writes maps/campanara.tscn: Campanara, the island of the bell-founders (docs/CAMPANARA.md, DEC-030).

    python3 tools/make_campanara_map.py          (from the project root)

The map is laid out here in code, so it can be read and changed in one place, then opened and moved
about in the Godot editor like any other map. North is -Z, west -X. The island is about 330 m across,
ringed by open sea; the land climbs from both coasts to the Carillon's hill in the middle. The battle's
front runs west to east, from the Brass Armada's camp to the tribes' beaches.

  Founders' Cove (south-west): where the merchant ship from Selvaria runs aground at the start.
  The Mooring Fields (west): the Armada's camp, its mooring masts, tents, barricades and guns, and the
    stage where the ferry Vespers comes alongside.
  The Old Town (centre-west): whitewashed houses round a square with a fountain of bells, and the Old
    Campanile (tower 0).
  The Carillon (centre, on the hill): the cathedral and its clock tower, the landmark, facing west.
  The Foundry (north): the casting hall, chimneys, furnaces, the pit with the half-cast bell, and the
    Foundry Belfry (tower 1).
  The Bell Ridge (north-east): windmills hung with bells, and the Ridge Belfry (tower 2).
  The Harbour of the Tribes (east): the tribes' ships burning on the beaches, their war camps, and
    the Harbour Belfry (tower 3).
  The Terraces (south): vines and olives on terraces, down to the Hermitage on the cliffs (tower 4).
"""
import math

OUT = "maps/campanara.tscn"

SCRIPTS = [
    ("map_root", "root"), ("map_level", "level"), ("map_hill", "hill"), ("map_road", "road"),
    ("map_fonta", "fonta"), ("map_campana", "campana"), ("map_vael", "vael"), ("map_spot", "spot"),
    ("map_house", "house"), ("map_thing", "thing"), ("map_field", "field"),
]

ISLE_R = 165.0
ISLE_WOBBLE = 0.035
# The shore, every 15 degrees round from the east towards the south (+Z): the Harbour's long beach in
# the east, the Terraces' cliffs in the south, Founders' Cove in the south-west, the Mooring Fields in
# the west, the Foundry's northern shore, and the Bell Ridge's in the north-east.
SHORE = [172, 168, 160, 152, 146, 142, 140, 146, 150, 156, 164, 168,
         172, 168, 162, 158, 152, 148, 146, 148, 152, 158, 164, 170]

# Heights, from the hills below (the sea is at -0.2).
CARILLON_Y = 13.0
TOWN_Y = 9.3
FOUNDRY_Y = 6.5
FIELDS_Y = 3.0

WHITE = "Color(0.86, 0.84, 0.78, 1)"
WHITE_B = "Color(0.82, 0.79, 0.72, 1)"
OCHRE = "Color(0.84, 0.72, 0.52, 1)"
TERRA = "Color(0.66, 0.33, 0.2, 1)"
TERRA_B = "Color(0.58, 0.28, 0.17, 1)"

nodes = []
curves = []
names = {}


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


def road(name, parent, points, width=3.2, cut=False, blend=None):
    """A road through (x, z) points, or (x, y, z) with cut: carved into the land at those heights."""
    cid = "Curve_%d" % (len(curves) + 1)
    pts = [(p[0], p[1] if len(p) == 3 else 0, p[-1]) for p in points]
    flat = ", ".join("0, 0, 0, 0, 0, 0, %s, %s, %s" % (num(p[0]), num(p[1]), num(p[2])) for p in pts)
    curves.append('[sub_resource type="Curve3D" id="%s"]\n_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d'
                  % (cid, flat, ", ".join("0" for _ in pts), len(pts)))
    lines = ['[node name="%s" type="Path3D" parent="%s"]' % (uniq(name), parent), 'script = ExtResource("road")',
             'curve = SubResource("%s")' % cid, "width = %s" % num(width)]
    if cut:
        lines.append("cut = true")
    if blend is not None:
        lines.append("cut_blend = %s" % num(blend))
    nodes.append("\n".join(lines))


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


def house(parent, at, width, depth, height, ridge="x", walls=WHITE, roof=TERRA, north="", south="", east="", west=""):
    props = {"width": width, "depth": depth, "height": height, "ridge": ridge, "roof_rise": 1.6, "walls": walls, "roof": roof, "beams": False}
    for k, v in (("north", north), ("south", south), ("east", east), ("west", west)):
        if v:
            props[k] = v
    return node("House", parent, "house", at, **props)


# --- The land ------------------------------------------------------------------------------------
land = group("Land")
fonta("Isle", land, "isle", (0, 0, 0), size=ISLE_R, wide=ISLE_WOBBLE, shore="PackedFloat32Array(%s)" % ", ".join("%.1f" % r for r in SHORE), on_ground=False)
for (x, z, h, r) in [(4, 2, 13.0, 58.0), (-58, 6, 6.0, 36.0), (-118, 2, 3.0, 44.0), (6, -92, 6.5, 32.0),
                     (84, -70, 15.0, 30.0), (112, -42, 9.0, 22.0), (60, -30, 8.0, 30.0), (8, 78, 9.0, 42.0),
                     (-30, 116, 10.0, 18.0), (-40, 60, 5.0, 26.0), (56, 50, 7.0, 30.0), (100, 30, 4.0, 26.0),
                     (-80, -60, 5.0, 28.0), (40, -110, 4.0, 22.0)]:
    node("Rise", land, "hill", (x, 0, z), height=h, radius=r)
# Level ground: the Old Town's square, the Carillon's close, the Armada's camp, the Foundry's yard.
node("TownSquare", land, "level", (-52, TOWN_Y, 6), size="Vector2(26, 22)", blend=8.0)
node("Camp", land, "level", (-118, FIELDS_Y, 0), size="Vector2(40, 70)", blend=12.0)
node("FoundryYard", land, "level", (8, FOUNDRY_Y, -86), size="Vector2(44, 30)", blend=10.0)

# --- Roads ---------------------------------------------------------------------------------------
roads = group("Roads")
road("KingsRoad", roads, [(-140, 2), (-118, 2), (-92, 4), (-70, 6), (-52, 6), (-38, 5)], width=4.2)
# The climb from the Old Town to the Carillon's door, carved at an even grade into the hill.
road("CarillonClimb", roads, [(-40, 11.6, 5), (-30, 12.6, 4.5), (-21, 15.2, 4), (-14, 17.8, 4)], width=5.0, cut=True, blend=7.0)
road("CarillonWay", roads, [(18, 4), (40, 2), (66, 6), (92, 12), (120, 14)], width=3.6)
road("FoundryRoad", roads, [(-26, -6), (-18, -36), (-6, -62), (4, -76)])
road("RidgeRoad", roads, [(36, -8), (52, -30), (70, -52), (80, -60)])
road("SouthRoad", roads, [(-6, 22), (-2, 48), (6, 72), (-10, 98), (-30, 112)])
road("CoveRoad", roads, [(-112, 20), (-122, 42), (-136, 60)])
road("TownLane", roads, [(-52, 18), (-62, 34), (-74, 44)], width=2.6)
road("TownLane", roads, [(-64, -4), (-74, -22), (-82, -40)], width=2.6)
road("HarbourLane", roads, [(110, 14), (118, 36), (126, 58)], width=2.6)
# The processional way from the Harbour round the cathedral to its door: the Godsbreaker Ram's road.
road("ProcessionalWay", roads, [(112, 16), (84, 14), (56, 22), (32, 25), (8, 25), (-18, 19), (-19, 5), (-14, 4)], width=4.6)

# --- Founders' Cove: the merchant ship from Selvaria, run aground ----------------------------------
cove = group("FoundersCove")
# (the merchant ship itself sails in at the start and lies aground here: CampanaWar, Airship.KIND_MERCHANT)
fonta("ShoreCrates", cove, "shore_crates", (-138, 0, 62, 30))
for (x, z) in [(-136, 56), (-132, 60), (-140, 52), (-130, 54)]:
    spot(cove, "start", (x, 0, z))

# --- The Mooring Fields: the Brass Armada's camp --------------------------------------------------
camp = group("MooringFields")
for (x, z, h) in [(-128, -34, 15.0), (-138, 18, 16.0), (-112, 44, 14.0)]:
    campana("MooringMast", camp, "mooring_mast", (x, 0, z), size=h)
campana("BoardingStage", camp, "boarding_stage", (-104, 0, -18, 0))
for (x, z, yaw, s) in [(-130, -8, 90, 6.0), (-124, -16, 90, 6.0), (-132, 30, 0, 7.0), (-120, 30, 0, 6.0), (-108, 32, 0, 6.0),
                       (-142, -20, 90, 6.5), (-118, -40, 180, 6.0), (-104, 52, 0, 5.5)]:
    campana("Tent", camp, "tent", (x, 0, z, yaw), size=s)
for (x, z, yaw, length) in [(-92, -24, 90, 22.0), (-92, 30, 90, 22.0), (-96, 52, 120, 12.0), (-96, -46, 60, 12.0)]:
    campana("Barricade", camp, "barricade", (x, 0, z, yaw), size=length)
for (x, z) in [(-100, -12), (-100, 18), (-104, 40)]:
    campana("FieldGun", camp, "field_gun", (x, 0, z, -90))
for (x, z) in [(-122, 4), (-110, -6), (-110, 12), (-134, 0), (-118, 22)]:
    campana("GasLamp", camp, "gas_lamp", (x, 0, z))
thing("Campfire", camp, "bonfire", (-126, 0, 6))
vael("Cargo", camp, "cargo", (-136, 0, -4, 20))
vael("Cargo", camp, "cargo", (-116, 0, -26, 70))
vael("SupplyRack", camp, "supply_rack", (-128, 0, 38, 0))
vael("Banner", camp, "banner", (-120, 0, -2, 90), size=5.0)

# --- The Old Town ----------------------------------------------------------------------------------
town = group("OldTown")
campana("OldCampanile", town, "bell_tower", (-52, 0, -8, 0), size=16.0, index=0, title="Old Campanile")
campana("BellFountain", town, "bell_fountain", (-52, 0, 10))
# The square's houses, their doors on the square; and the lanes' houses down the hill.
for (x, z, yaw, w, d, h, walls, roof) in [
        (-68, -2, 90, 7.5, 6.0, 5.0, WHITE, TERRA), (-68, 12, 90, 6.5, 6.0, 4.4, OCHRE, TERRA_B),
        (-36, -2, -90, 7.0, 6.0, 4.8, WHITE_B, TERRA), (-36, 12, -90, 7.5, 6.5, 5.2, WHITE, TERRA_B),
        (-60, 24, 180, 7.0, 5.5, 4.2, WHITE, TERRA), (-44, 24, 180, 6.5, 6.0, 4.6, OCHRE, TERRA),
        (-78, 34, 150, 6.0, 5.0, 4.0, WHITE_B, TERRA_B), (-70, 48, 160, 6.5, 5.5, 4.2, WHITE, TERRA),
        (-86, 50, 120, 5.5, 5.0, 3.8, OCHRE, TERRA), (-56, 40, 200, 6.0, 5.0, 4.0, WHITE, TERRA_B),
        (-80, -16, 60, 6.5, 5.5, 4.4, WHITE, TERRA), (-86, -32, 70, 6.0, 5.0, 4.0, WHITE_B, TERRA_B),
        (-66, -26, 20, 7.0, 6.0, 4.6, OCHRE, TERRA), (-40, -20, -20, 6.5, 5.5, 4.2, WHITE, TERRA),
        (-28, 26, -120, 6.0, 5.0, 4.0, WHITE_B, TERRA), (-24, -14, -70, 6.0, 5.5, 4.2, WHITE, TERRA_B)]:
    house(town, (x, 0, z, yaw), w, d, h, "x", walls, roof, south="door:0, window:-2.2, window:2.2", north="window:0", east="window:0", west="window:0")
for (x, z) in [(-62, 0), (-42, 0), (-62, 18), (-42, 18), (-66, 30), (-74, -12), (-30, 6), (-78, 42)]:
    campana("GasLamp", town, "gas_lamp", (x, 0, z))
for (x, z, yaw) in [(-58, -14, 0), (-46, 20, 0), (-72, 40, 60)]:
    vael("Laundry", town, "laundry", (x, 0, z, yaw), size=6.0)
vael("Bunting", town, "bunting", (-52, 0, 2, 0), size=20.0)
thing("Cart", town, "cart", (-40, 0, 16))
thing("Stall", town, "stall_red", (-60, 0, 14))
thing("Stall", town, "stall_blue", (-44, 0, 2))
campana("Barricade", town, "barricade", (-30, 0, -6, 90), size=8.0)
campana("Barricade", town, "barricade", (-34, 0, 30, 60), size=8.0)

# --- The Carillon ----------------------------------------------------------------------------------
cathedral = group("Carillon")
campana("TheCarillon", cathedral, "carillon", (-4, 0, 4, 90))
for (x, z) in [(-12, -10), (6, -14), (22, -14), (36, -12), (12, 34), (28, 34), (-4, 34)]:
    fonta("Cypress", cathedral, "cypress", (x, 0, z), size=10.0)
for (x, z) in [(-14, -2), (-14, 10)]:
    campana("GasLamp", cathedral, "gas_lamp", (x, 0, z))

# --- The Foundry -----------------------------------------------------------------------------------
foundry = group("Foundry")
campana("CastingHall", foundry, "foundry_hall", (14, 0, -98, 0), size=26.0, wide=13.0)
for (x, z, h) in [(2, -108, 20.0), (26, -108, 22.0), (38, -92, 16.0)]:
    campana("Chimney", foundry, "chimney", (x, 0, z), size=h)
for (x, z) in [(4, -88, ), (22, -88)]:
    campana("Furnace", foundry, "furnace", (x, 0, z, 0))
campana("CastingPit", foundry, "casting_pit", (12, 0, -74), size=3.0)
campana("SteamPipes", foundry, "steam_pipes", (-4, 0, -80, 90), size=16.0)
campana("FoundryBelfry", foundry, "bell_tower", (-18, 0, -96, 0), size=18.0, index=1, title="Foundry Belfry")
vael("Crane", foundry, "crane", (34, 0, -76, -90), size=9.0)
vael("Cargo", foundry, "cargo", (-10, 0, -70, 10))
for (x, z) in [(-8, -86), (30, -84), (12, -64)]:
    campana("GasLamp", foundry, "gas_lamp", (x, 0, z))

# --- The Bell Ridge --------------------------------------------------------------------------------
ridge = group("BellRidge")
campana("RidgeBelfry", ridge, "bell_tower", (82, 0, -62, 45), size=15.0, index=2, title="Ridge Belfry")
for (x, z, yaw) in [(68, -92, 160), (102, -60, 220), (112, -30, 250)]:
    campana("WindBells", ridge, "wind_bells", (x, 0, z, yaw))

# --- The Harbour of the Tribes ---------------------------------------------------------------------
harbour = group("Harbour")
campana("HarbourBelfry", harbour, "bell_tower", (126, 0, 6, 90), size=17.0, index=3, title="Harbour Belfry")
for (x, z, yaw, s, tribe) in [(156, 30, 80, 26.0, "vael"), (140, 84, 40, 20.0, "fonta"), (116, -122, 150, 22.0, "thalys"),
                              (156, -34, 100, 14.0, "selva"), (160, -14, 95, 12.0, "selva")]:
    campana("WarShip", harbour, "war_ship", (x, 0, z, yaw), size=s, tribe=tribe)
for (x, z, tribe) in [(132, 34, "vael"), (106, 80, "fonta"), (96, -110, "thalys"), (128, -50, "selva")]:
    campana("WarCamp", harbour, "war_camp", (x, 0, z), tribe=tribe)
for (x, z) in [(146, 46), (138, 66), (150, 0)]:
    vael("Wreck", harbour, "wreck", (x, 0, z, x * 3 % 360), size=9.0)

# --- The Terraces and the Hermitage ----------------------------------------------------------------
south = group("Terraces")
fonta("VineTerraces", south, "terraces", (10, 0, 78), size=40.0, wide=2.2, on_ground=False)
for (x, z, w, d) in [(26, 64, 18, 12), (-12, 70, 16, 12), (30, 92, 16, 10)]:
    node("Vines", south, "field", (x, 0, z), size="Vector2(%d, %d)" % (w, d), crop="vines")
campana("HermitageChapel", south, "chapel", (-22, 0, 124, 160))
campana("HermitageBell", south, "bell_tower", (-36, 0, 118, 160), size=13.0, index=4, title="Hermitage")
for (x, z) in [(-14, 112), (-40, 130), (-26, 104)]:
    fonta("Cypress", south, "cypress", (x, 0, z), size=9.0)

# --- The archipelago, far out at sea: the islands the party has crossed ---------------------------
far = group("Archipelago")
for (x, z, s) in [(-270, 120, 70.0), (260, -150, 80.0), (190, 240, 55.0), (-230, -200, 60.0), (40, -290, 90.0), (-60, 280, 75.0)]:
    fonta("HorizonIsle", far, "horizon_isle", (x, 0, z, x % 360), size=s, on_ground=False)
for (x, z, s) in [(176, 60, 11.0), (-176, -70, 10.0), (90, -160, 9.0), (-120, 150, 12.0)]:
    fonta("SeaStack", far, "sea_stack", (x, 0, z, x * 7 % 360), size=s, on_ground=False)

# --- Supplies ------------------------------------------------------------------------------------
loot = group("Loot")
for (x, z) in [(-124, -6), (-112, 26), (-62, 4), (-44, 14), (-70, 40), (-80, -24), (-10, 16), (24, 0), (16, -80), (-4, -96),
               (78, -48), (96, -74), (110, 24), (118, -10), (6, 60), (28, 84), (-24, 110), (-130, 50), (50, -20), (60, 30)]:
    spot(loot, "loot", (x, 0, z))
for (x, z) in [(-100, 0), (-56, 30), (8, 30), (40, -60), (90, 0), (-20, 80), (60, 70), (-70, -50)]:
    spot(loot, "poi", (x, 0, z))

# --- Names on the map screen ---------------------------------------------------------------------
places = group("Places")
for (x, z, text) in [(-142, 64, "Founders' Cove"), (-52, 12, "Old Town"), (6, 4, "The Carillon"), (14, -88, "The Foundry"),
                     (130, 20, "Harbour of the Tribes"), (-104, -18, "Boarding Stage")]:
    spot(places, "place", (x, 0, z), text=text)
for (x, z, text) in [(-120, -4, "Mooring Fields"), (90, -80, "Bell Ridge"), (8, 84, "The Terraces"), (-30, 120, "Hermitage Cliffs")]:
    spot(places, "region", (x, 0, z), text=text)

# --- Everything that grows: planted last, round all of the above ---------------------------------
fonta("Flora", ".", "flora", (0, 0, 0), size=158.0, on_ground=False)


def write():
    out = ["[gd_scene load_steps=%d format=3]" % (len(SCRIPTS) + len(curves) + 1), ""]
    for path, sid in SCRIPTS:
        out.append('[ext_resource type="Script" path="res://scripts/map/%s.gd" id="%s"]' % (path, sid))
    out.append("")
    for c in curves:
        out.append(c)
        out.append("")
    out.append('[node name="Campanara" type="Node3D"]\nscript = ExtResource("root")\nplay_half = 196.0\nland_half = 204\nforest_wall = false\ngrass = 1.0\nroughness = 2.6\ncalm_radius = 36.0\nlook = "campanara"')
    out.append("")
    for n in nodes:
        out.append(n)
        out.append("")
    with open(OUT, "w") as f:
        f.write("\n".join(out))
    print("wrote", OUT, len(nodes), "nodes")


if __name__ == "__main__":
    write()
