// Liquido in un contenitore trasparente (finestrella del serbatoio sulla pistola ad acqua):
// si vede solo sotto la quota level_y (in coordinate del mondo), così il pelo dell'acqua
// resta orizzontale anche quando l'oggetto si inclina. depth_draw_always: con le facce interne disegnate
// (cull_disabled) e senza profondità scritta, alcuni triangoli interni finivano sopra quelli davanti e facevano
// una scaletta di righe chiare nel liquido.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 color : source_color = vec4(0.32, 0.72, 0.95, 0.88);
uniform float level_y = 0.0;
uniform float emission_energy = 0.35;
// Opacità minima (il tubicino del serbatoio la alza: si legge meglio sulla lancia).
uniform float opacita_min = 0.0;

// Lo sciabordio: pendenza del pelo (x, z del mondo) attorno a un centro (x, z del mondo). A zero il pelo è orizzontale.
uniform vec4 pelo = vec4(0.0);

// La profondità schiacciata della lancia in mano (LanceRig.CLIP_VICINO).
uniform float clip_vicino = 0.35;

varying float world_y;

void vertex() {
	Z_CLIP_SCALE = clip_vicino;
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_y = m.y - dot(m.xz - pelo.zw, pelo.xy);
}

void fragment() {
	if (world_y > level_y) {
		discard;
	}
	// Le facce interne (il "pelo" visto da sopra) un po' più chiare.
	float inner = FRONT_FACING ? 0.0 : 1.0;
	ALBEDO = mix(color.rgb, vec3(0.75, 0.92, 1.0), inner * 0.35);
	ALPHA = max(color.a, opacita_min);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	EMISSION = color.rgb * emission_energy;
}
