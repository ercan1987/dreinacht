shader_type canvas_item;
// Dunkelheit mit gerasterten Lichtkegeln, Nebel, Vignette und Farbstimmung
uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform vec2 res = vec2(384.0, 216.0);
uniform vec2 cam = vec2(0.0);
uniform vec3 amb = vec3(0.3, 0.34, 0.45);
uniform int n = 0;
uniform vec4 lp[32];
uniform vec4 lc[32];
uniform vec4 room = vec4(-9999.0, -9999.0, 9999.0, 9999.0);
uniform float fog = 0.0;
uniform vec3 fogc = vec3(0.2, 0.25, 0.3);
uniform float flash = 0.0;
uniform float under = 0.0;
uniform float doom = 0.0;
float bay(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int i = q.x + q.y * 4;
	int b[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(b[i]) + 0.5) / 16.0 - 0.5;
}
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = floor(SCREEN_UV * res) + 0.5;
	vec2 suv = SCREEN_UV;
	if (under > 0.0) suv.x += sin(p.y * 0.12 + TIME * 2.0) * 0.0016 * under;
	vec3 col = texture(scr, suv).rgb;
	float b = bay(p);
	vec3 li = amb;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < n; i++) {
		vec2 d = (p - lp[i].xy) * vec2(1.0, 1.18);
		float a = clamp(1.0 - length(d) / lp[i].z, 0.0, 1.0);
		a = a * (1.6 - 0.6 * a);
		a = clamp(floor(a * 7.0 + b * 0.9 + 0.5) / 7.0, 0.0, 1.0);
		li += mix(lc[i].rgb, vec3(0.92), 0.24) * a * lp[i].w;
		glow += lc[i].rgb * a * a * lp[i].w;
	}
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	float br = clamp(max(li.r, max(li.g, li.b)), 0.0, 1.0);
	col = mix(vec3(lum) * vec3(0.8, 0.95, 1.2), col, 0.45 + 0.55 * br);
	col *= min(li, vec3(1.75));
	col += glow * 0.018;
	if (fog > 0.0) {
		vec2 w = (p + cam) / 46.0;
		float f = vn(w + vec2(TIME * 0.09, TIME * 0.02)) * 0.6 + vn(w * 2.1 - vec2(TIME * 0.06, 0.0)) * 0.4;
		f = clamp((f - 0.42) * 2.4, 0.0, 1.0);
		f = floor(f * 5.0 + b + 0.5) / 5.0;
		col = mix(col, fogc * (0.5 + 0.5 * br), f * fog);
	}
	col = mix(col, vec3(lum * 0.9, lum * 0.25, lum * 0.2) + col * 0.35, doom);
	vec2 v = (p / res - 0.5) * vec2(1.05, 1.0);
	float vg = clamp(1.18 - dot(v, v) * 1.55 + b * 0.05, 0.0, 1.0);
	col *= vg;
	if (p.x < room.x || p.y < room.y || p.x > room.z || p.y > room.w) col = vec3(0.008, 0.01, 0.016);
	col = mix(col, vec3(0.75, 0.82, 0.95), flash);
	COLOR = vec4(col, 1.0);
}
