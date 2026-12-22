shader_type canvas_item;
// Schwarzes Wasser: träge Wellenlinien, Schaumsaum am Rand der Maske
uniform float foam = 1.0;
uniform float alpha = 1.0;
uniform vec4 deep : source_color = vec4(0.018, 0.035, 0.06, 1.0);
uniform vec4 mid : source_color = vec4(0.045, 0.085, 0.125, 1.0);
uniform vec4 hi : source_color = vec4(0.16, 0.30, 0.36, 1.0);
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 m = texture(TEXTURE, UV);
	if (m.a < 0.5) discard;
	vec2 p = floor(wp);
	float t = floor(TIME * 7.0) / 7.0;
	float r = floor(p.y / 5.0);
	float q = fract(sin(r * 91.7) * 437.5);
	float x = p.x + sin(t * 0.4 + r * 1.3) * 5.0 + t * (2.0 + q * 3.0) + q * 200.0;
	float w = sin(x * (0.06 + q * 0.05)) + sin(x * 0.023 + r + t * 0.3);
	float big = sin(p.x * 0.031 + t * 0.12 + sin(p.y * 0.05) * 1.5) + sin(p.y * 0.06 - t * 0.1 + p.x * 0.01);
	vec3 c = mix(deep.rgb, mid.rgb, big > 0.9 ? 0.8 : (big > 0.2 ? 0.4 : 0.0));
	float ln = mod(p.y + floor(sin(p.x * 0.11 + r) * 1.4), 5.0);
	if (ln < 1.0 && w > 1.15) c = hi.rgb * (w > 1.6 ? 1.0 : 0.62);
	if (foam > 0.5 && m.r < 0.95) {
		float f = m.r + 0.10 * sin(t * 1.6 + p.x * 0.2 + p.y * 0.16);
		if (f < 0.14) c = vec3(0.35, 0.46, 0.46);
		else if (f < 0.3) c = mix(c, hi.rgb, 0.5);
	}
	COLOR = vec4(c, alpha);
}
