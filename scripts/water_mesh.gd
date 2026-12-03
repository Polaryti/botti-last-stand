class_name WaterMesh
## Sea geometry only. Keep the seabed heights where they affect the water colour
## and foam. Merge fully deep cells into strips with a constant depth.

const DEEP_DEPTH := 2.0 # beyond the deepest colour, foam or transparency transition in tide_sea
const QUAD := [0, 1, 2, 0, 2, 3]


static func build(terrain: Terrain, step: float, low: float, high: float, horizon: Array[Rect2]) -> ArrayMesh:
	var half := float(terrain.half_extent)
	var side := int(half * 2.0 / step)
	var stride := side + 1
	var beds := PackedFloat32Array()
	beds.resize(stride * stride)
	for z in stride:
		for x in stride:
			beds[z * stride + x] = terrain.ground_height(x * step - half, z * step - half)

	var deep_bed := low - DEEP_DEPTH
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wet := false
	for z in side:
		var start := -1
		for x in side:
			var i := z * stride + x
			var heights := Vector4(beds[i], beds[i + 1], beds[i + stride + 1], beds[i + stride])
			if maxf(maxf(heights.x, heights.y), maxf(heights.z, heights.w)) <= deep_bed:
				if start < 0:
					start = x
				wet = true
				continue
			if start >= 0:
				_add_quad(st, _cell_rect(start, x, z, step, half), Vector4.ONE * deep_bed)
				start = -1
			if minf(minf(heights.x, heights.y), minf(heights.z, heights.w)) <= high + 0.05:
				_add_quad(st, _cell_rect(x, x + 1, z, step, half), heights)
				wet = true
		if start >= 0:
			_add_quad(st, _cell_rect(start, side, z, step, half), Vector4.ONE * deep_bed)
	if not wet and horizon.is_empty():
		return null
	for rect: Rect2 in horizon:
		_add_quad(st, rect, Vector4.ONE * deep_bed)
	return st.commit()


static func _cell_rect(from: int, to: int, z: int, step: float, half: float) -> Rect2:
	return Rect2(from * step - half, z * step - half, (to - from) * step, step)


static func _add_quad(st: SurfaceTool, rect: Rect2, heights: Vector4) -> void:
	var a := rect.position
	var b := rect.end
	var corners := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	for k: int in QUAD:
		var c: Vector2 = corners[k]
		st.set_uv2(Vector2(heights[k], 0.0))
		st.add_vertex(Vector3(c.x, 0.0, c.y))
