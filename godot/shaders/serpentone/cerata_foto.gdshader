// L'impermeabile della foto ricordo (corpo_foto.glb, M_cerata): cerata arancione bagnata, orli cuciti, chiusura a bottoni sul davanti.
// Il rovescio non prende luce: dentro il cappuccio è buio, e non c'è nessuno. UV: la stoffa stesa, in metri (x attorno, y dalla cima del
// cappuccio in giù); UV2: quanto manca all'orlo e al bordo del cappuccio, in metri. Le scrive tools/blender/corpo_foto.py.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
const vec3 ARANCIO = vec3(0.60, 0.098, 0.009);
const float COLLO = 0.36;             // dove comincia la chiusura (m dalla cima)
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// una riga di punti larga due millimetri a d metri dal bordo: quanto filo e quanto solco
vec2 cucita(float d, float lungo) {
	float r = abs(d) / 0.0011;
	return vec2(smoothstep(1.0, 0.5, r) * smoothstep(0.30, 0.42, abs(fract(lungo / 0.0075) - 0.5) + 0.12), smoothstep(2.6, 1.0, r));
}
void fragment() {
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		vec2 s = vec2(UV.x, 1.0 - UV.y), m = vec2(UV2.x, 1.0 - UV2.y);      // (il glTF conta la V dal basso)
		float n1 = texture(rumore, s * 1.7).r, n2 = texture(rumore, s * 7.3 + 0.37).r;
		vec3 c = ARANCIO * mix(0.80, 1.12, n1) * mix(0.94, 1.05, n2);
		c = mix(c, vec3(0.20, 0.060, 0.016), smoothstep(0.60, 0.86, n1 * 0.6 + n2 * 0.4) * 0.55);     // lo sporco
		float ruvida = mix(0.44, 0.17, smoothstep(0.40, 0.70, n1 * 0.7 + n2 * 0.3));                       // dove l'acqua ha steso un velo è lucida
		vec2 n = vec2(n2 - texture(rumore, s * 7.3 + vec2(0.375, 0.37)).r, 0.0) * 0.25;
		float metallo = 0.0;
		// le cuciture: l'orlo, il bordo del cappuccio, il mezzo del cappuccio, la patta davanti
		vec2 k = max(cucita(m.x - 0.018, s.x), cucita(m.y - 0.013, s.x + s.y));
		if (s.y > 0.055 && s.y < COLLO - 0.02) k = max(k, cucita(abs(s.x) - 0.004, s.y));
		if (s.y > COLLO) {
			k = max(k, cucita(s.x - 0.021, s.y));
			float bordo = s.x - 0.026;                                                                  // la patta, sovrapposta
			c *= 1.0 - 0.55 * smoothstep(0.004, 0.0, bordo) * step(0.0, bordo);
			n.x -= 0.5 * smoothstep(0.0016, 0.0, abs(bordo));
			vec2 q = vec2(s.x - 0.004, mod(s.y - COLLO - 0.030, 0.105) - 0.0525) / 0.0062;             // i bottoni a pressione
			float r = length(q);
			float bot = smoothstep(1.06, 0.94, r);
			c = mix(c, vec3(0.30, 0.29, 0.27) * mix(0.55, 1.0, n2), bot);
			metallo = bot;
			n = mix(n, q * 0.75 * smoothstep(0.35, 1.0, r), bot);
			c *= 1.0 - 0.5 * smoothstep(1.5, 1.05, r) * (1.0 - bot);
		}
		c = mix(c, c * 0.45, k.y * 0.7);
		c = mix(c, vec3(0.42, 0.33, 0.21), k.x * 0.8);
		// bagnato: gocce ferme sulla cerata
		vec2 g = s / 0.0085, cella = floor(g), a = h2(cella), p = fract(g) - 0.5 - (a - 0.5) * 0.45;
		float raggio = mix(0.10, 0.30, a.x * a.x) * step(0.50, a.y) * step(0.05, s.y), l = length(p) / max(raggio, 0.001);
		float goccia = step(0.001, raggio) * smoothstep(1.0, 0.85, l) * (1.0 - metallo);
		n = mix(n, p / max(raggio, 0.001) * 0.52, goccia);
		ALBEDO = c;
		ROUGHNESS = mix(mix(ruvida, 0.32, metallo), 0.06, goccia);
		METALLIC = metallo * 0.9;
		SPECULAR = 0.5;
		NORMAL_MAP = vec3(clamp(n, vec2(-0.98), vec2(0.98)) * 0.5 + 0.5, 1.0);
		CLEARCOAT = 0.35;
		CLEARCOAT_ROUGHNESS = 0.18;
	}
}
