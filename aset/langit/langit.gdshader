shader_type sky;
// Dua foto langit (Poly Haven, CC0) yang bercampur menurut jam, ditambah langit malam.
uniform sampler2D siang : filter_linear, repeat_enable;
uniform sampler2D senja : filter_linear, repeat_enable;
uniform float sore = 0.0;
uniform float terang = 1.0;
uniform float kuat = 1.0;
uniform float mendung = 0.0;
uniform vec3 malam = vec3(0.02, 0.03, 0.07);

void sky() {
	vec3 a = min(textureLod(siang, SKY_COORDS, 0.0).rgb * 0.95, vec3(2.6));
	vec3 b = min(textureLod(senja, SKY_COORDS, 0.0).rgb * 0.62, vec3(2.6));
	float bawah = smoothstep(0.35, -0.1, EYEDIR.y);
	vec3 awan = mix(mix(a, b, sore), vec3(0.42, 0.45, 0.48), mendung * 0.9);
	COLOR = awan * terang * kuat + malam * (0.6 + bawah * vec3(1.6, 1.2, 0.9)) * (1.0 - terang);
}
