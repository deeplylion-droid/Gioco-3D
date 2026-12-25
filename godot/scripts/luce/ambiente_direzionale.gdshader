// Il riempimento con un verso: una tinta dall'alto e una dal basso, solo per la luce ambiente (lo sfondo resta nero).
// I colori li scrive RegiaLuce dalla SchedaLuce della zona.
shader_type sky;

uniform vec3 regia_alto = vec3(0.0);
uniform vec3 regia_basso = vec3(0.0);

void sky() {
	COLOR = vec3(0.0);
	if (AT_CUBEMAP_PASS) {
		float k = EYEDIR.y * 0.5 + 0.5;
		COLOR = mix(regia_basso, regia_alto, k * k);
	}
}
