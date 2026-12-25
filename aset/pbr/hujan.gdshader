shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Tetes hujan tegak menghadap kamera. Yang berada di bawah atap tidak digambar, jadi tempat teduh benar-benar kering.
uniform vec4 atap[24]; // x min, z min, x maks, z maks
uniform float tinggi[24];
uniform int jumlah = 0;
varying vec3 dunia;

void vertex() {
	vec3 samping = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	dunia = MODEL_MATRIX[3].xyz + samping * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(samping, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(cross(samping, vec3(0.0, 1.0, 0.0)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	for (int i = 0; i < jumlah; i++) {
		vec4 a = atap[i];
		if (dunia.y < tinggi[i] && dunia.x > a.x && dunia.x < a.z && dunia.z > a.y && dunia.z < a.w) {
			discard;
		}
	}
	ALBEDO = vec3(0.8, 0.86, 0.92);
	ALPHA = 0.38;
}
