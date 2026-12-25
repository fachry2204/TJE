shader_type sky;
// Dua foto langit (Poly Haven, CC0) yang bercampur menurut jam, ditambah langit malam.
uniform sampler2D siang : filter_linear, repeat_enable;
uniform sampler2D senja : filter_linear, repeat_enable;
uniform float sore = 0.0;
uniform float terang = 1.0;
uniform float kuat = 1.0;
uniform float mendung = 0.0;
uniform vec3 malam = vec3(0.05, 0.065, 0.12);

void sky() {
	vec3 a = min(textureLod(siang, SKY_COORDS, 0.0).rgb * 0.95, vec3(2.6));
	vec3 b = textureLod(senja, SKY_COORDS, 0.0).rgb * 0.7;
	b = b / (1.0 + 1.9 * max(b.r, max(b.g, b.b))) * vec3(1.12, 0.94, 0.78);  // silau diredam supaya warna senjanya tidak jadi putih
	float bawah = smoothstep(0.35, -0.1, EYEDIR.y);
	vec3 awan = mix(mix(a, b, sore), vec3(0.42, 0.45, 0.48), mendung * 0.9);
	// Langit kota yang berkabut asap: putih kekuningan di dekat cakrawala, biru pucat di atas.
	float asap = mix(0.72, 1.0, smoothstep(0.45, 0.02, EYEDIR.y));
	awan = mix(awan, mix(vec3(0.80, 0.83, 0.86), vec3(0.93, 0.91, 0.86), smoothstep(0.5, 0.0, EYEDIR.y)) * 0.85, asap * (1.0 - sore) * (1.0 - mendung));
	COLOR = awan * terang * kuat + malam * (0.6 + bawah * vec3(1.6, 1.2, 0.9)) * (1.0 - terang);
}
