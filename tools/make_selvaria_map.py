#!/usr/bin/env python3
"""Writes maps/selvaria.tscn: Selvaria, the forest island of Venadora, goddess of the hunt (docs/SELVARIA.md).

    python3 tools/make_selvaria_map.py          (from the project root)

The map is laid out here in code, so it can be read and changed in one place, then opened and moved
about in the Godot editor like any other map. North is -Z. The island is about 280 m across, ringed by
open sea, an old forest of oak and beech over rolling land that climbs to the north.

  The Landing (south): the beach where the ship from Thalys lies.
  The Heart Oak (the middle): Venadora's vast oak in a glade, where every path meets.
  The five hunting lodges, the sanctuaries, in a ring round it:
    0 the Lakeside Boathouse (north-west), on the lake where the stream rises;
    1 the Ruined Tower (north-east), on the beech height;
    2 the Gorge Lodge (east), over the falls where the stream drops into its gorge;
    3 the Charcoal Burners' Clearing (south-west);
    4 the Hermit's Cave (south-east), in a crag.
  The Trophy Hall (north): a sunken hunting palace in the hills.
  The stream runs from the lake east across the north of the island, falls into its gorge and reaches
  the sea in the east. It is shallow enough to wade anywhere.
"""
import math

OUT = "maps/selvaria.tscn"

SCRIPTS = [
    ("map_root", "root"), ("map_level", "level"), ("map_hill", "hill"), ("map_road", "road"),
    ("map_fonta", "fonta"), ("map_selva", "selva"), ("map_spot", "spot"), ("map_house", "house"),
    ("map_tower", "tower"), ("map_wall", "wall"), ("map_thing", "thing"),
]

ISLE_R = 140.0
ISLE_WOBBLE = 0.04
# The shore, every 15 degrees round from the east towards the south (+Z): the stream's mouth in the
# east, the crags in the south-east, the Landing's cove in the south, the charcoal shore in the
# south-west, the lake's hills in the north-west, the northern cliffs and the beech height's shore.
SHORE = [134, 128, 140, 146, 140, 128, 116, 128, 140, 144, 138, 142,
         146, 140, 134, 142, 150, 146, 140, 144, 150, 146, 140, 138]

# Heights, measured from the land these hills make (tests/zz probes, Dec 2026).
GLADE_Y = 8.0
LAKE_FLOOR_Y = 7.0
LAKE_DEPTH = 0.35
HALL_FLOOR_Y = 15.5 # (on a terrace above the hill round it; it was sunk to 7, and you could drop in and be trapped)
CRAG_TOP_Y = 17.0
BRIDGE_Y = 11.0

# The stream's course: its bed's height at each point, falling from the lake to the sea, with the falls
# into the gorge between the fourth and fifth points from the end. It starts inside the lake, its water
# a few centimetres under the lake's (MapSelva.STREAM_DEPTH over the bed), so the two meet without a
# strip of bank between them and without flickering where they overlap.
STREAM = [(-56, LAKE_FLOOR_Y - 0.03, -53.5), (-46, LAKE_FLOOR_Y - 0.12, -50), (-26, 6.85, -46), (-4, 6.8, -42), (16, 6.7, -39), (40, 6.6, -30), (60, 6.4, -22),
          (74, 6.2, -14), (82, 6.0, -10), (88, 2.0, -5), (100, 1.0, 4), (120, 0.2, 18), (146, -0.9, 26)]

nodes = []
curves = []
names = {}
roads_2d = []  # every path's points (x, z), to keep thickets off them


def uniq(base):
    names[base] = names.get(base, 0) + 1
    return base if names[base] == 1 else "%s%d" % (base, names[base])


def num(v):
    return ("%.5f" % v).rstrip("0").rstrip(".") if abs(v) > 1e-9 else "0"


# A piece's local +Z points to (-sin(yaw), cos(yaw)) on the map: the numbers below are the basis by rows.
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


def road(name, parent, points, width=2.6, cut=False, draw=True, blend=None):
    cid = "Curve_%d" % (len(curves) + 1)
    pts = [(p[0], p[1] if len(p) == 3 else 0, p[-1]) for p in points]
    flat = ", ".join("0, 0, 0, 0, 0, 0, %s, %s, %s" % (num(p[0]), num(p[1]), num(p[2])) for p in pts)
    curves.append('[sub_resource type="Curve3D" id="%s"]\n_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d'
                  % (cid, flat, ", ".join("0" for _ in pts), len(pts)))
    lines = ['[node name="%s" type="Path3D" parent="%s"]' % (uniq(name), parent), 'script = ExtResource("road")', 'curve = SubResource("%s")' % cid]
    lines.append("width = %s" % num(width))
    if cut:
        lines.append("cut = true")
    if not draw:
        lines.append("draw = false")
    if blend is not None:
        lines.append("cut_blend = %s" % num(blend))
    nodes.append("\n".join(lines))
    if draw:
        roads_2d.append([(p[0], p[2]) for p in pts])


def spot(parent, kind, at, text=None):
    props = {"kind": kind}
    if text:
        props["text"] = text
    node(kind.capitalize(), parent, "spot", at, **props)


def fonta(name, parent, kind, at, **props):
    return node(name, parent, "fonta", at, kind=kind, **props)


def selva(name, parent, kind, at, **props):
    return node(name, parent, "selva", at, kind=kind, **props)


def seg_dist(p, a, b):
    ax, az = a
    bx, bz = b
    px, pz = p
    dx, dz = bx - ax, bz - az
    t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / max(dx * dx + dz * dz, 1e-6)))
    return math.hypot(px - (ax + dx * t), pz - (az + dz * t))


def dist_to_lines(p, lines):
    best = 1e9
    for line in lines:
        for i in range(len(line) - 1):
            best = min(best, seg_dist(p, line[i], line[i + 1]))
    return best


# --- The land ------------------------------------------------------------------------------------
land = group("Land")
fonta("Isle", land, "isle", (0, 0, 0), size=ISLE_R, wide=ISLE_WOBBLE, shore="PackedFloat32Array(%s)" % ", ".join("%.1f" % r for r in SHORE), on_ground=False)
# The long rise from the Landing to the northern hills, and the swells and heights across it.
for (x, z, h, r) in [(0, -30, 9.0, 70.0), (54, -88, 9.0, 26.0), (-28, -104, 8.0, 22.0), (-96, -20, 5.0, 26.0),
                     (78, -40, 5.0, 24.0), (-40, 30, 3.0, 30.0), (40, 40, 3.5, 26.0), (-70, -84, 6.0, 20.0),
                     (92, -6, 8.0, 16.0), (8, -116, 9.0, 22.0), (40, -122, 6.0, 16.0)]:
    node("Rise", land, "hill", (x, 0, z), height=h, radius=r)
# The gorge's height in the east (the stream cuts its gorge through it), the northern cliffs, and the
# Hermit's crag in the south-east.
fonta("HermitsCrag", land, "mesa", (74, CRAG_TOP_Y, 86), size=13.0, wide=5.0, stretch=1.3, on_ground=False)
fonta("SeaCrag", land, "mesa", (100, 12.0, 66), size=9.0, wide=4.0, on_ground=False)
# The glade round the Heart Oak, levelled.
node("HeartGlade", land, "level", (0, GLADE_Y, 2), size="Vector2(46, 46)", blend=10.0)
# The stream, and its lake.
selva("Lake", land, "lake", (-64, LAKE_FLOOR_Y, -56), size=36.0, wide=LAKE_DEPTH, on_ground=False)
selva("Stream", land, "stream", (0, 0, 0), wide=3.2, on_ground=False,
      course="PackedVector3Array(%s)" % ", ".join("%s, %s, %s" % (num(x), num(y), num(z)) for (x, y, z) in STREAM))

# --- The paths: game trails between the lodges, all meeting at the Heart Oak ---------------------------
paths = group("Paths")
TRAILS = {"LandingTrail": [(4, 104), (2, 80), (-2, 54), (0, 26)], "LakeTrail": [(-20, -10), (-38, -22), (-56, -30)],
          "TowerTrail": [(8, -20), (20, -40), (34, -60), (48, -76)], "GorgeTrail": [(22, 0), (46, 0), (64, 2)],
          "CharcoalTrail": [(-20, 18), (-48, 36), (-76, 52)], "HermitTrail": [(18, 20), (40, 46), (60, 70)],
          "HallTrail": [(-74, -74), (-50, -86), (-30, -82)], "NorthTrail": [(-22, -82), (0, -94), (20, -98), (42, -90)],
          "WestTrail": [(-80, 46), (-102, 18), (-96, -12), (-74, -32)], "ShoreTrail": [(52, 90), (30, 102), (10, 104)],
          "EastTrail": [(76, 8), (84, 36), (74, 66)], "BeechTrail": [(98, -14), (84, -46), (62, -76)]}
for trail_name, trail_points in TRAILS.items():
    road(trail_name, paths, trail_points)

# --- The Landing ---------------------------------------------------------------------------------
landing = group("Landing")
fonta("Ship", landing, "sailboat", (14, 0, 118, 176), size=26.0)
fonta("ShoreCrates", landing, "shore_crates", (-4, 0, 102, 15))
fonta("ShoreCrates", landing, "shore_crates", (14, 0, 100, -30))
for (x, z) in [(-2, 98), (4, 96), (-6, 94), (8, 94)]:
    spot(landing, "start", (x, 0, z))

# --- The Heart Oak --------------------------------------------------------------------------------
heart = group("HeartOak")
selva("TheHeartOak", heart, "heart_oak", (0, 0, -2), size=26.0)
selva("HeartGladeOpen", heart, "glade", (0, 0, 2), size=44.0)

# --- The hunting lodges: the sanctuaries, weathered timber under moss-grown roofs, antlers over the doors
lodges = group("Lodges")
# 0 The Lakeside Boathouse, on the lake's south shore: a deck from the bank out over the water, a jetty
# beyond, and the lodge on the deck (DEC-027). The deck is flush with the bank where you come onto it.
DECK_Y = 8.2
selva("BoathouseDeck", lodges, "boathouse", (-60, DECK_Y, -40, 0), size=12.0, wide=12.0, opening="Vector2(9, 2.2)", on_ground=False)
node("Boathouse", lodges, "house", (-63.5, DECK_Y, -45, 0), width=5.0, depth=6.0, height=3.0, walls="Color(0.33, 0.24, 0.16, 1)", roof="Color(0.22, 0.27, 0.18, 1)", south="door:0", north="door:0:2.4:2.4", east="window:0", on_ground=False, level_ground=False)
selva("BoathouseHearth", lodges, "sanctuary", (-56.5, DECK_Y, -44), lodge=0, title="Lakeside Boathouse", on_ground=False)
# 1 The Ruined Tower on the beech height.
selva("RuinedTower", lodges, "ruined_tower", (54, 0, -92), size=24.0, wide=3.8)
# Its stair of fallen stone, climbing round it from the south to its broken top: a lookout (DEC-027).
selva("TowerStair", lodges, "tower_stair", (54, 0, -92, 0), size=24.0, wide=3.8)
for (x, z, yaw, length, openings) in [(46, -86, 0, 10.0, "door:0.5:2.6:2.4"), (62, -86, 0, 6.0, ""), (44, -94, 90, 8.0, "")]:
    node("TowerWall", lodges, "wall", (x, 0, z, yaw), length=length, height=2.6, merlons=False, openings=openings)
selva("TowerHearth", lodges, "sanctuary", (54, 0, -80), lodge=1, title="Ruined Tower")
# 2 The Gorge Lodge on the south bank, over the falls; a fallen tree across the gorge.
# Its lookout: a deck from the ridge out over the gorge's drop, above the falls (DEC-027).
node("LookoutLanding", lodges, "level", (79.0, 11.6, -2.5, 0), size="Vector2(3, 3)", blend=3.0, on_ground=False)
selva("GorgeLookout", lodges, "lookout", (80.5, 11.6, -2.5, 90), size=6.0, wide=4.0, on_ground=False)
node("GorgeLodge", lodges, "house", (70, 0, 4, 20), width=10.0, depth=7.0, height=3.2, walls="Color(0.33, 0.24, 0.16, 1)", roof="Color(0.22, 0.27, 0.18, 1)", west="door:0", north="window:-2, window:2")
selva("GorgeHearth", lodges, "sanctuary", (78, 0, 0), lodge=2, title="Gorge Lodge")
# The falls, where the stream drops into the gorge (the fourth and third points from the stream's end).
node("Falls", lodges, "selva", (0, 0, 0), kind="falls", wide=3.2, on_ground=False,
     course="PackedVector3Array(%s)" % ", ".join("%s, %s, %s" % (num(p[0]), num(p[1]), num(p[2])) for p in STREAM[-5:-3]))
fonta("FallenTreeBridge", lodges, "rope_bridge", (93, 0, -1, 36.9), size=22.0, on_ground=False)
# Level landings at each end, flush with the deck: the gorge's banks slope to its rim, and a deck that
# starts above sloping ground leaves a lip nobody can step onto.
# Each is centred on the deck's line, just past its end, so the way onto it is level from every side.
for (x, z) in [(87.6, 6.2), (98.5, -8.4)]:
    node("BridgeLanding", lodges, "level", (x, BRIDGE_Y, z, 36.9), size="Vector2(7, 7)", blend=3.0, on_ground=False)
# 3 The Charcoal Burners' Clearing: log piles, stumps and the burners' hut round their clamp.
node("BurnersHut", lodges, "house", (-98, 0, 50, 30), width=6.0, depth=5.0, height=2.8, walls="Color(0.33, 0.24, 0.16, 1)", roof="Color(0.4, 0.36, 0.24, 1)", east="door:0")
selva("CharcoalHearth", lodges, "sanctuary", (-86, 0, 60), lodge=3, title="Charcoal Burners' Clearing")
# The clamp, smouldering; its smoke drifts east and hides you as a thicket does (DEC-027).
selva("CharcoalClamp", lodges, "charcoal_clamp", (-90, 0, 46, 0), size=7.0)
for (x, z, yaw) in [(-80, 52, 20), (-94, 64, 80), (-82, 68, 140)]:
    node("LogPile", lodges, "thing", (x, 0, z, yaw), kind="log_pile")
for (x, z) in [(-76, 60), (-90, 72), (-100, 62), (-78, 44), (-96, 42), (-72, 66)]:
    node("Stump", lodges, "thing", (x, 0, z, x * 11 % 360), kind="stump")
# 4 The Hermit's Cave in the crag.
# A chamber of boulders against the crag's foot, its mouth to the south-west, the hearth inside (DEC-027).
selva("HermitsCave", lodges, "hermit_cave", (59, 0, 73, 135), size=8.0)
selva("HermitHearth", lodges, "sanctuary", (59, 0, 73), lodge=4, title="Hermit's Cave")
# Antlers over the lodges' doors, facing out (each worked out from its house's size and turn).
for (x, z, yaw) in [(65.25, 5.73, -70), (-95.36, 48.47, 120), (55.3, 69.3, 135)]:
    selva("LodgeAntlers", lodges, "lodge_antlers", (x, 0, z, yaw))
selva("LodgeAntlers", lodges, "lodge_antlers", (-63.5, DECK_Y, -41.95, 0), on_ground=False)

# --- The Trophy Hall: a hunting palace on a terrace in the northern hills -------------------------------
hall = group("TrophyHall")
# The terrace: its floor and an apron round its walls, level, above all the hill near it (Mario, 14 Dec
# 2026: it was sunk into the hill, and you could drop in over a wall and be trapped).
node("HallFloor", hall, "level", (-28, HALL_FLOOR_Y, -106), size="Vector2(32, 26)", blend=6.0, on_ground=False)
# Its walls stand on the terrace, far more than a jump: nobody gets in but by the gate (tests/dev_features.gd
# "_selvaria" measures them against the ground outside). (x0, x1) or (z0, z1) along each side, and the height.
HALL_HIGH = 7.5
HALL_WALLS = [
    ("N", -114.5, [(-39.5, -33.75, HALL_HIGH), (-33.75, -28.0, HALL_HIGH), (-28.0, -22.25, HALL_HIGH), (-22.25, -16.5, HALL_HIGH)]),
    ("W", -39.5, [(-114.5, -108.83, HALL_HIGH), (-108.83, -103.17, HALL_HIGH), (-103.17, -97.5, HALL_HIGH)]),
    ("E", -16.5, [(-114.5, -108.83, HALL_HIGH), (-108.83, -103.17, HALL_HIGH), (-103.17, -97.5, HALL_HIGH)]),
    ("S", -97.5, [(-39.5, -34.0, HALL_HIGH), (-34.0, -28.5, HALL_HIGH), (-23.5, -16.5, HALL_HIGH)]),
]
for (side, line, stretches) in HALL_WALLS:
    for (a, b, h) in stretches:
        mid, length = (a + b) / 2.0, abs(b - a) + 0.6
        at = (mid, HALL_FLOOR_Y, line, 0) if side in "NS" else (line, HALL_FLOOR_Y, mid, 90)
        selva("HallWall", hall, "hall_wall", at, size=length, wide=h, on_ground=False)
# Over the gate, the wall goes on above an opening just taller than the gate's crown of antlers.
selva("HallWall", hall, "hall_wall", (-26, HALL_FLOOR_Y, -97.5, 0), size=5.6, wide=9.5, opening="Vector2(5, 6.8)", on_ground=False)
# The way up: a ramp of earth from the trail to the gap in the south wall.
road("HallWay", hall, [(-26, 12.6, -82), (-26, HALL_FLOOR_Y, -95)], 4.0, cut=True, draw=False, blend=3.0)
roads_2d.append([(-26, -84), (-26, -99)])
selva("HallOpen", hall, "clearing", (-28, 0, -106), size=28.0)
selva("HallWayOpen", hall, "clearing", (-26, 0, -90), size=8.0)
# Its gate, in the gap (SelvaHall): a Thrall trophy on each of its pegs opens it (DEC-025).
selva("HallGate", hall, "trophy_hall", (-26, HALL_FLOOR_Y, -97.5, 0))

# The lodges (MapSelva sanctuaries), which snares and thickets keep away from.
SANCT = [(-56.5, -44), (54, -80), (78, 0), (-86, 60), (59, 73)]

# --- Springboughs: snares set beside the trails, each noose laid across its path ----------------------
# Each stands SNARE_OFF metres to one side of a trail, facing it (+Z), so that its noose (SelvaMind.LOOP_AHEAD
# in front of it) lies on the trail's middle. Never near a lodge, the glade, the Landing or a thicket.
snares = group("Springboughs")
SNARE_OFF = 2.4
SNARE_SITES = [("LandingTrail", 1, 0.5, 1), ("LakeTrail", 0, 0.6, -1), ("TowerTrail", 1, 0.5, 1), ("TowerTrail", 2, 0.4, -1),
               ("GorgeTrail", 0, 0.7, 1), ("CharcoalTrail", 1, 0.4, -1), ("HermitTrail", 1, 0.5, 1), ("HallTrail", 0, 0.5, 1),
               ("NorthTrail", 1, 0.5, -1), ("WestTrail", 1, 0.5, 1), ("EastTrail", 0, 0.6, -1), ("BeechTrail", 1, 0.5, 1)]
snare_at = []
for (trail, seg, t, side) in SNARE_SITES:
    (ax, az), (bx, bz) = TRAILS[trail][seg], TRAILS[trail][seg + 1]
    length = math.hypot(bx - ax, bz - az)
    nx, nz = -(bz - az) / length * side, (bx - ax) / length * side
    mx, mz = ax + (bx - ax) * t, az + (bz - az) * t
    x, z = mx + nx * SNARE_OFF, mz + nz * SNARE_OFF
    if any(math.hypot(x - sx, z - sz) < 15 for (sx, sz) in SANCT) or math.hypot(x, z - 2) < 30 or math.hypot(x - 4, z - 100) < 16:
        continue
    yaw = math.degrees(math.atan2(-nx, -nz))  # its +Z, (sin, cos) of the yaw (xf), points back at the trail: (-nx, -nz)
    snare_at.append((x, z))
    selva("Springbough", snares, "springbough", (round(x, 2), 0, round(z, 2), round(yaw, 2)))

# --- Thickets: undergrowth to hide in, beside every trail and through the woods -------------------------
thickets = group("Thickets")
STREAM_2D = [(x, z) for (x, _y, z) in STREAM]
placed = []


def thicket_ok(x, z, size):
    if math.hypot(x, z) > ISLE_R - 16:
        return False
    if math.hypot(x, z - 2) < 30:
        return False  # the glade
    if dist_to_lines((x, z), roads_2d) < size * 0.5 + 2.2:
        return False
    if seg_dist((x, z), STREAM_2D[0], STREAM_2D[0]) < 24 or dist_to_lines((x, z), [STREAM_2D]) < size * 0.5 + 3.0:
        return False
    if any(math.hypot(x - sx, z - sz) < 13 for (sx, sz) in SANCT):
        return False
    if math.hypot(x + 28, z + 106) < 18 or math.hypot(x - 14, z - 110) < 22:
        return False  # the Trophy Hall and the Landing
    if any(math.hypot(x - sx, z - sz) < size * 0.5 + 3.0 for (sx, sz) in snare_at):
        return False  # a Springbough's knot
    return all(math.hypot(x - px, z - pz) > (size + ps) * 0.5 + 4 for (px, pz, ps) in placed)


# The parts of the forest (SelvaFlora.ZONES, DEC-027) differ in cover: the Beech Height is open under its
# high canopy, with few thickets; the Yew Dark and the Old Oak Wood are thick with them. (Centres and
# reaches as in SelvaFlora.ZONES; tests/dev_features.gd checks the thickets fall where meant.)
OPEN = [((52, -78), 44)]
DENSE = [((-30, -98), 40), ((-104, -6), 32), ((-4, 30), 56)]


def in_parts(x, z, parts):
    return any(math.hypot(x - cx, z - cz) < r for ((cx, cz), r) in parts)


# Beside the trails, alternating sides every 20 m or so, a few metres off.
k = 0
for line in list(roads_2d):
    for i in range(len(line) - 1):
        (ax, az), (bx, bz) = line[i], line[i + 1]
        length = math.hypot(bx - ax, bz - az)
        steps = max(1, int(length // 20))
        for s in range(steps):
            t = (s + 0.5) / steps
            side = 1 if k % 2 else -1
            k += 1
            size = 7.0 + (k * 37 % 5)
            nx, nz = -(bz - az) / length * side, (bx - ax) / length * side
            off = size * 0.5 + 3.0
            x, z = ax + (bx - ax) * t + nx * off, az + (bz - az) * t + nz * off
            if in_parts(x, z, OPEN) and k % 3 != 0:
                continue
            if thicket_ok(x, z, size):
                placed.append((x, z, size))
# Through the woods, off the trails: a loose grid with a little wander.
for gz in range(-120, 121, 26):
    for gx in range(-120, 121, 26):
        x = gx + ((gx * 7 + gz * 13) % 11) - 5
        z = gz + ((gx * 3 + gz * 5) % 9) - 4
        size = 8.0 + ((gx + gz) // 26 % 3) * 1.5
        if in_parts(x, z, OPEN):
            continue
        if thicket_ok(x, z, size):
            placed.append((x, z, size))
# The dense parts again, between the first grid's squares.
for gz in range(-107, 121, 26):
    for gx in range(-107, 121, 26):
        x = gx + ((gx * 5 + gz * 11) % 9) - 4
        z = gz + ((gx * 13 + gz * 3) % 7) - 3
        size = 7.5 + ((gx * 3 + gz) // 26 % 3) * 1.5
        if in_parts(x, z, DENSE) and thicket_ok(x, z, size):
            placed.append((x, z, size))
for (x, z, size) in placed:
    selva("Thicket", thickets, "thicket", (round(x, 1), 0, round(z, 1)), size=size)

# --- The archipelago, far out at sea -------------------------------------------------------------
far = group("Archipelago")
for (x, z, s) in [(-250, -60, 70.0), (220, -170, 80.0), (170, 220, 55.0), (-210, 190, 50.0), (-40, -260, 90.0)]:
    fonta("HorizonIsle", far, "horizon_isle", (x, 0, z, x % 360), size=s, on_ground=False)
for (x, z, s) in [(130, -70, 12.0), (-120, -80, 10.0), (-130, 70, 9.0), (130, 82, 11.0)]:
    selva("SeaStack", far, "sea_stack", (x, 0, z, x * 7 % 360), size=s, on_ground=False)

# --- Supplies ------------------------------------------------------------------------------------
loot = group("Loot")
for (x, z) in [(-56, -24), (-66, -30), (50, -76), (60, -84), (74, -4), (66, 10), (-82, 54), (-92, 66), (56, 82), (62, 72),
               (-28, -108), (-22, -102), (6, 18), (-8, -16), (10, 92), (-96, 0), (88, 40), (30, -96)]:
    spot(loot, "loot", (x, 0, z))
for (x, z) in [(0, 40), (-50, 0), (50, -40), (-40, -70), (40, 70), (-70, 20), (90, -60), (20, 60)]:
    spot(loot, "poi", (x, 0, z))

# --- Names on the map screen ---------------------------------------------------------------------
# Places, each a point with its name (MapPanel puts the names where they do not cover one another), and
# the parts of the forest (DEC-027), named once each across their middle in a fainter hand. The lodges
# are named too, so that a horn's "run for the ..." can be found on the map (MapPanel draws them as
# lodges, at the lodges themselves). The lake and the stream need no name: they are drawn.
places = group("Places")
for (x, z, text) in [(8, 104, "The Landing"), (0, 4, "The Heart Oak"), (-28, -106, "Trophy Hall"),
                     (-60, -46, "Lakeside Boathouse"), (54, -86, "Ruined Tower"), (72, 2, "Gorge Lodge"),
                     (-90, 56, "Charcoal Burners' Clearing"), (59, 73, "Hermit's Cave")]:
    spot(places, "place", (x, 0, z), text=text)
for (x, z, text) in [(-36, 42, "Old Oak Wood"), (76, -50, "Beech Height"), (-58, -112, "Yew Dark"),
                     (-86, -34, "Birch Marsh"), (88, 56, "Crag Heath"), (104, -24, "The Gorge")]:
    spot(places, "region", (x, 0, z), text=text)

# --- Everything that grows: planted last, round all of the above ---------------------------------
selva("Flora", ".", "flora", (0, 0, 0), size=150.0, on_ground=False)


def write():
    out = ["[gd_scene load_steps=%d format=3]" % (len(SCRIPTS) + len(curves) + 1), ""]
    for path, sid in SCRIPTS:
        out.append('[ext_resource type="Script" path="res://scripts/map/%s.gd" id="%s"]' % (path, sid))
    out.append("")
    for c in curves:
        out.append(c)
        out.append("")
    out.append('[node name="Selvaria" type="Node3D"]\nscript = ExtResource("root")\nplay_half = 170.0\nland_half = 176\nforest_wall = false\ngrass = 1.1\nroughness = 3.2\ncalm_radius = 40.0\nlook = "selvaria"')
    out.append("")
    for n in nodes:
        out.append(n)
        out.append("")
    with open(OUT, "w") as f:
        f.write("\n".join(out))
    print("wrote", OUT, len(nodes), "nodes,", len(placed), "thickets")


if __name__ == "__main__":
    write()
