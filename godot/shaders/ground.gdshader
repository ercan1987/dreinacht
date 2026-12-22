shader_type canvas_item;
// Form aus der Maske, Farbe aus einer nahtlosen Textur in Weltkoordinaten
uniform sampler2D tex : repeat_enable, filter_nearest;
uniform vec4 rim : source_color = vec4(0.02, 0.025, 0.05, 1.0);
uniform float rim_amt = 0.6;
uniform vec2 shift = vec2(0.0);
uniform vec4 tint : source_color = vec4(1.0);
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 m = texture(TEXTURE, UV);
	if (m.a < 0.5) discard;
	vec3 c = texture(tex, (floor(wp) + 0.5 + shift) / 128.0).rgb * tint.rgb;
	float e = m.r < 0.16 ? 1.0 : (m.r < 0.3 ? 0.45 : 0.0);
	COLOR = vec4(mix(c, rim.rgb, e * rim_amt), 1.0);
}
