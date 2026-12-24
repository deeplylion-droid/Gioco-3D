// luce ambiente con una direzione: si vede solo nella mappa di radianza (AT_CUBEMAP_PASS), lo sfondo resta nero
shader_type sky;
uniform vec3 alto : source_color = vec3(0.10, 0.17, 0.22);
uniform vec3 basso : source_color = vec3(0.02, 0.015, 0.02);
uniform vec3 lato : source_color = vec3(0.0);
uniform vec3 lato_dir = vec3(1.0, 0.1, 0.0);
uniform float energia = 1.0;
void sky() {
	if (AT_CUBEMAP_PASS) {
		float k = EYEDIR.y * 0.5 + 0.5;
		vec3 c = mix(basso, alto, k * k);
		c += lato * pow(max(dot(EYEDIR, normalize(lato_dir)), 0.0), 2.0);
		COLOR = c * energia;
	} else {
		COLOR = vec3(0.0);
	}
}
