shader_type spatial;
render_mode unshaded, shadows_disabled;
// Papan LED titik-titik. Satu piksel gambar = satu lampu; dari jauh titiknya melebur supaya tidak berkedip.
uniform sampler2D tulisan : filter_linear_mipmap, repeat_enable;
uniform vec2 titik; // lampu yang terlihat: kolom, baris
uniform float lebar; // kolom di gambar tulisan
uniform float laju = 0.0; // kolom per detik
uniform vec3 warna : source_color;
uniform vec3 latar : source_color;

void fragment() {
	vec2 p = UV * titik + vec2(floor(TIME * laju), 0.0);
	vec2 ukuran = vec2(lebar, titik.y);
	float jauh = smoothstep(0.3, 0.7, max(fwidth(UV.x) * titik.x, fwidth(UV.y) * titik.y));
	float dekat = textureLod(tulisan, (floor(p) + 0.5) / ukuran, 0.0).r * smoothstep(0.62, 0.36, length(fract(p) - 0.5));
	ALBEDO = latar + warna * 1.25 * mix(dekat, texture(tulisan, p / ukuran).r, jauh);
}
