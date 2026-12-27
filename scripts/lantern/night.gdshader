shader_type canvas_item;
// Night over the clearing. The lit area is the rule, not a mood: its edge is the
// exact line a tower can shoot up to, so it is stepped and dithered, not blurred.

uniform vec4 lights[24]; // x, y, radius, strength, in 960x540 pixels
uniform int light_count = 0;
uniform vec4 beam_ends[11]; // from and to, in 960x540 pixels
uniform float beam_widths[11];
uniform int beam_count = 0;
uniform float dark = 1.0;
uniform float slant = 1.2;

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int v = ((x ^ y) & 1) * 8 + (y & 1) * 4 + (((x ^ y) >> 1) & 1) * 2 + ((y >> 1) & 1);
	return float(v) / 16.0;
}

void fragment() {
	vec2 p = floor(UV * vec2(960.0, 540.0));
	float lit = 0.0;
	for (int i = 0; i < light_count; i++) {
		vec2 d = (p - lights[i].xy) * vec2(1.0, slant);
		float edge = length(d) / max(lights[i].z, 1.0);
		if (edge < 1.0) {
			lit = max(lit, (0.55 + 0.75 * (1.0 - edge)) * lights[i].w);
		}
	}
	for (int i = 0; i < beam_count; i++) {
		vec2 tilt = vec2(1.0, slant);
		vec2 a = beam_ends[i].xy * tilt;
		vec2 along = beam_ends[i].zw * tilt - a;
		vec2 at = p * tilt - a;
		float edge = length(at - along * clamp(dot(at, along) / dot(along, along), 0.0, 1.0)) / beam_widths[i];
		if (edge < 1.0) {
			lit = max(lit, 0.55 + 0.75 * (1.0 - edge));
		}
	}
	float steps = 4.0;
	float band = clamp(floor(lit * steps + bayer(p) * 0.8) / steps, 0.0, 1.0);
	vec3 night = vec3(0.045, 0.055, 0.15);
	vec3 warm = vec3(1.0, 0.62, 0.25);
	COLOR = vec4(mix(night, warm, step(0.3, band)), dark * (band < 0.3 ? 0.84 : mix(0.30, 0.10, band)));
	if (band >= 0.3 && band < 0.8) {
		COLOR = vec4(vec3(0.20, 0.13, 0.20), dark * mix(0.58, 0.2, band));
	}
}
