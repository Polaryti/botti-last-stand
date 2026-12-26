class_name TitellaLand
## Titella (docs/TITELLA.md): where everything is in the ruined opera house. The stage is north (-Z), the street doors
## south. One floor everywhere, so that whoever walks goes by the height of the ground: the stage is high, the stalls
## climb away from it, and the galleries stand along both sides of them with a ramp at each end.

const HALF := Vector2(30.0, 40.0) # of the shell, inside: across, and from the middle to the street doors
const BACK := -32.0 # the wall behind the stage
const STAGE := 1.4 # how high its boards are
const STAGE_HALF := 14.0
const STAGE_FROM := -30.0
const STAGE_TO := -6.0 # the footlights, and the great arch
const PIT := Rect2(-10.0, -5.2, 20.0, 4.2) # the orchestra's (x, z)
const PIT_DEEP := -1.1
const RAKE_FROM := 2.0
const RAKE_TO := 24.0
const FOYER := 2.4 # how high the back of the stalls is, and the foyer behind it
const GALLERY := 4.4
const GALLERY_IN := 18.0 # from here out to the wall it is land (the land has a height every 2 m)
const GALLERY_FRONT := 16.9 # and from here to there a floor laid over the slope (MapTitella._gallery)
const GALLERY_OUT := 27.0
const SKY := 16.0 # nobody flies higher than this over the stalls

## The three knots that hold the great cross up: the Workshop, the Wardrobe, the Foyer.
const KNOTS := [Vector3(-22.0, 0.0, -20.0), Vector3(22.0, 0.0, -20.0), Vector3(0.0, FOYER, 33.0)]
const KNOT_NAMES := ["The Workshop", "The Wardrobe", "The Foyer"]
const CALL := Vector3(0.0, STAGE, -17.0) # where everyone stands when the play begins
## Where the golden scissors may lie.
const SCISSORS := [Vector3(0.0, PIT_DEEP, -3.0), Vector3(-22.5, GALLERY, 13.0), Vector3(22.5, GALLERY, 13.0), Vector3(0.0, STAGE, -24.0)]
const LAMPS := 10 # footlights there is room for


static func height(x: float, z: float, _n: float) -> float:
	var ax := absf(x)
	# The stage, and the ramps down to the wings.
	if z >= STAGE_FROM and z <= STAGE_TO:
		if ax <= STAGE_HALF:
			return STAGE
		if z > -27.0 and z < -11.0:
			return STAGE * (1.0 - smoothstep(0.0, 1.0, (ax - STAGE_HALF) / 3.4)) if ax < STAGE_HALF + 3.4 else 0.0
		return 0.0
	# The pit, with a slope up out of it at each end.
	if z > PIT.position.y and z < PIT.end.y and ax < PIT.end.x + 3.0:
		return PIT_DEEP * (1.0 - clampf((ax - PIT.end.x) / 3.0, 0.0, 1.0))
	if z <= STAGE_TO:
		return 0.0
	var rake := FOYER * clampf((z - RAKE_FROM) / (RAKE_TO - RAKE_FROM), 0.0, 1.0)
	if ax >= GALLERY_IN - 0.01 and ax < GALLERY_OUT + 6.0:
		# Up from beside the stage, along, and down into the foyer.
		if z < 5.0:
			return GALLERY * clampf((z + 4.5) / 9.5, 0.0, 1.0)
		if z < RAKE_TO + 0.5:
			return GALLERY
		return lerpf(GALLERY, FOYER, clampf((z - RAKE_TO - 0.5) / 5.5, 0.0, 1.0))
	return rake


static func colour(x: float, z: float, h: float, fine: float, broad: float, steep: float) -> Color:
	var ax := absf(x)
	if ax > HALF.x + 1.5 or z > HALF.y + 1.5 or z < BACK - 1.5:
		return Color(0.055, 0.075, 0.075).lerp(Color(0.1, 0.12, 0.1), fine * 0.6 + broad * 0.3) # the drowned garden round it
	var tone := Color(0.24, 0.17, 0.12) # boards
	if z > STAGE_TO and z < RAKE_TO and ax < GALLERY_FRONT:
		tone = Color(0.34, 0.07, 0.08) if ax < 1.6 or ax > 14.0 or z < RAKE_FROM + 1.0 and h > -0.2 else Color(0.2, 0.13, 0.1)
	elif z >= RAKE_TO and ax < GALLERY_IN + 1.0:
		var check := posmod(floori(x / 2.0) + floori(z / 2.0), 2)
		tone = Color(0.44, 0.4, 0.36) if check == 0 else Color(0.2, 0.17, 0.18)
	elif ax > GALLERY_FRONT and z > STAGE_TO:
		tone = Color(0.3, 0.08, 0.1)
	tone = tone.darkened(0.22 * fine).lerp(Color(0.16, 0.15, 0.14), broad * 0.35) # dust, and rain
	return tone.lerp(Color(0.13, 0.1, 0.09), smoothstep(0.5, 0.9, steep))


## Inside the walls, with this much to spare.
static func keep_in(at: Vector3, room := 1.0) -> Vector3:
	return Vector3(clampf(at.x, -HALF.x + room, HALF.x - room), at.y, clampf(at.z, BACK + room, HALF.y - room))


static func start(n: int) -> Vector3:
	var a := TAU * n / 4.0 + PI * 0.25
	return CALL + Vector3(cos(a), 0, sin(a)) * 3.2


## A footlight, along the edge of the stage.
static func footlight(n: int, of: int) -> Vector3:
	return Vector3((n - (of - 1) * 0.5) * 2.3, STAGE, STAGE_TO - 0.55)
