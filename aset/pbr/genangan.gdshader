shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Air tipis di aspal: tepi tak beraturan, memantulkan langit, dan beriak kena tetes hujan.
uniform float basah = 1.0;
uniform float hujan = 1.0;
uniform float keruh = 0.0; // 1 = air banjir berlumpur
varying vec3 dunia;

float acak(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float bising(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(acak(i), acak(i + vec2(1.0, 0.0)), f.x), mix(acak(i + vec2(0.0, 1.0)), acak(i + vec2(1.0)), f.x), f.y);
}
vec2 riak(vec2 p, float geser) {
	vec2 sel = floor(p + geser);
	vec2 d = fract(p + geser) - 0.3 - 0.4 * vec2(acak(sel), acak(sel + 7.0));
	float t = fract(TIME * 1.3 + acak(sel + 3.0));
	float r = length(d);
	float gelang = smoothstep(0.07, 0.0, abs(r - t * 0.3)) * (1.0 - t);
	return d / max(r, 0.001) * gelang;
}
void vertex() { dunia = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = bising(dunia.xz * 1.7) * 0.6 + bising(dunia.xz * 5.0) * 0.25;
	float isi = COLOR.a + n * 0.5 - mix(1.0, 0.42, basah);
	vec2 g = (riak(dunia.xz * 2.6, 0.0) + riak(dunia.xz * 3.7, 0.5)) * 0.35 * hujan;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(g.x, 1.0, g.y)), 0.0)).xyz);
	// Logam dengan warna mengikuti sudut pandang = pantulan air yang makin kuat dari samping.
	METALLIC = 1.0 - keruh * 0.75;
	ALBEDO = vec3(mix(0.22, 0.95, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5)));
	ALBEDO = mix(ALBEDO, mix(vec3(0.44, 0.34, 0.23) * (0.8 + n * 0.4), vec3(0.42, 0.40, 0.36), pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6)), keruh);
	ROUGHNESS = 0.05;
	ALPHA = smoothstep(0.0, 0.12, isi) * mix(0.92, 0.98, keruh);
}
