shader_type canvas_item;
// A soft copy of a picture's shape in one colour, spread by radius pixels: Qt's Glow and DropShadow. The picture
// keeps its size; the copy reaches past its rectangle.
uniform vec4 color : source_color = vec4(1.0);
uniform float radius = 8.0;
varying vec2 at;

void vertex() {
	VERTEX += (UV - 0.5) * 4.0 * radius;
	at = VERTEX;
}

void fragment() {
	// The grown rectangle's size, from how fast at and UV change across a pixel (works turned and scaled)
	vec2 grown = vec2(length(vec2(dFdx(at.x), dFdy(at.x))) / max(length(vec2(dFdx(UV.x), dFdy(UV.x))), 1e-6),
			length(vec2(dFdx(at.y), dFdy(at.y))) / max(length(vec2(dFdx(UV.y), dFdy(UV.y))), 1e-6));
	vec2 size = max(grown - 4.0 * radius, vec2(1.0));
	vec2 uv = (UV - 0.5) * grown / size + 0.5;
	float sum = 0.0;
	float total = 0.0;
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			vec2 o = vec2(float(x), float(y)) / 3.0;
			float w = exp(-2.0 * dot(o, o));
			vec2 p = uv + o * radius * 1.4 / size;
			vec2 inside = step(vec2(0.0), p) * step(p, vec2(1.0));
			sum += textureLod(TEXTURE, p, 0.0).a * inside.x * inside.y * w;
			total += w;
		}
	}
	COLOR = vec4(color.rgb, color.a * sum / total);
}
