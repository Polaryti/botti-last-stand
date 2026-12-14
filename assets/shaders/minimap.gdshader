shader_type canvas_item;
// The minimap (MapPanel.follow): everything drawn on it, cut to a rounded square.

uniform vec2 box = vec2(160.0);
uniform float radius = 14.0;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 q = abs(local - box * 0.5) - (box * 0.5 - radius);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}
