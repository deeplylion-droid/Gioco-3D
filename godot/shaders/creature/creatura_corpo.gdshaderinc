// La pelle dei bambini e dello squalo: le texture del modello, la FIRMA (la luce che li fa riconoscere al buio: piena da
// lontano, calata da vicino, così si vedono i materiali), l'ACQUA che cola, i TENTACOLI che si muovono (solo i Rivelati) e i
// BOZZI sotto la stoffa dell'agnellino. La usa FirmaLuce (scripts/creature/firma_luce.gd), che copia qui i materiali del GLB.
#include "res://shaders/creature/bagnato.gdshaderinc"

uniform sampler2D colore_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D orm_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D firma_tex : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D rivoli_tex : filter_linear, repeat_enable, hint_default_black;
uniform vec4 tinta : source_color = vec4(1.0);
uniform float ruvidita = 1.0;
uniform float metallo = 0.0;

group_uniforms firma;
uniform vec4 firma_colore : source_color = vec4(0.1, 0.85, 0.78, 1.0);
uniform float firma_lontano = 1.0;      // energia oltre [distanze.y]
uniform float firma_vicino = 0.35;      // quota sotto [distanze.x]
uniform vec2 distanze = vec2(4.0, 8.0);
uniform float firma_accesa : hint_range(0.0, 1.0) = 1.0;
uniform float respiro_s = 0.0;          // secondi di un respiro (0: ferma)
uniform float respiro_min = 0.6;
uniform float firma_bordo = 0.0;        // quanta luce in più di taglio

group_uniforms acqua;
uniform float bagnato : hint_range(0.0, 1.0) = 0.0;
uniform float bagnato_scuro = 0.75;     // quanto scurisce la stoffa zuppa (1: niente)
uniform float bagnato_ruvido = 0.18;    // la ruvidità dove scorre

group_uniforms vita;
uniform vec3 testa = vec3(0.0, 1.0, 0.0);   // il centro della testa nel mondo
uniform float testa_raggio = 0.2;           // fin qui niente si muove
uniform float tentacoli = 0.0;              // ampiezza (m)
uniform float allunga = 0.0;                // nell'ombra: di quanto escono di più (1: il doppio)
uniform float bozzi = 0.0;                  // ampiezza (m)

// seduto su un ripiano (quota nel mondo): la coda ci resta schiacciata sotto invece di reggerlo (ParetePeluche). -1000: niente
uniform float siede_su = -1000.0;

group_uniforms faccia_di_cera;
// La faccia del cubo (FacciaCera): -1 quella cotta nella texture; 0..7 una delle otto a pastello, sopra la piastrella pulita.
uniform int faccia = -1;
uniform float scioglie : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D facce_tex : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D pulita_tex : source_color, filter_linear_mipmap, repeat_disable, hint_default_white;
const vec4 ISOLA = vec4(512.0, 1816.0, 732.0, 2036.0) / 2048.0;    // il quadrato della faccia nella texture

varying vec3 corpo;

vec4 cera(vec2 f, vec2 dx, vec2 dy) {
	if (f.x < 0.01 || f.x > 0.99 || f.y < 0.01 || f.y > 0.99) {
		return vec4(0.0);
	}
	vec2 cella = vec2(float(faccia % 4), float(faccia / 4));
	return textureGrad(facce_tex, (cella + f) * vec2(0.25, 0.5), dx * vec2(0.25, 0.5), dy * vec2(0.25, 0.5));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 mosso = vec3(0.0);
	if (tentacoli > 0.0) {
		// (il campo è continuo nello spazio: i bordi delle isole UV si muovono insieme e la mesh non si apre)
		vec3 r = w - testa;
		float d = length(r);
		float k = smoothstep(testa_raggio, testa_raggio + 0.16, d) * smoothstep(-0.42, -0.30, r.y);
		float t = TIME * 1.15;
		mosso += r * k * allunga;
		mosso += k * (1.0 + allunga) * tentacoli * vec3(sin(t + r.y * 13.0 + r.x * 5.0), 0.45 * sin(t * 0.83 + r.x * 11.0), cos(t * 0.71 + r.y * 11.0 - r.z * 6.0));
	}
	if (bozzi > 0.0) {
		vec3 c = w - base;
		float t = TIME * 0.31;
		vec3 p1 = vec3(0.13 * sin(t), 0.46 + 0.10 * sin(t * 1.7), 0.16);
		vec3 p2 = vec3(0.12 * sin(t * 0.8 + 2.4), 0.38 + 0.12 * cos(t * 1.3), 0.15);
		vec3 q = transpose(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz))) * c;
		float g = exp(-dot(q - p1, q - p1) / 0.0028) + exp(-dot(q - p2, q - p2) / 0.0020);
		mosso += normalize(vec3(c.x, 0.0, c.z) + vec3(1e-4)) * g * bozzi;
	}
	if (tentacoli > 0.0 || bozzi > 0.0) {
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w + mosso, 1.0)).xyz;
	}
	corpo = transpose(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz))) * (w - base);
	if (siede_su > -999.0) {
		vec3 q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		q.y = max(q.y, siede_su);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(q, 1.0)).xyz;
	}
}

void fragment() {
	vec4 c = texture(colore_tex, UV) * tinta;
	vec4 orm = texture(orm_tex, UV);
	float cera_qui = 0.0;
	if (faccia >= 0) {
		vec2 q = (UV - ISOLA.xy) / (ISOLA.zw - ISOLA.xy);
		if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
			c.rgb = texture(pulita_tex, q).rgb * tinta.rgb;
			// (nella texture la faccia è coricata: il su va verso +x; la sinistra di chi guarda è y piccolo)
			vec2 f = vec2(0.5 + (q.y - 0.528) * 0.84, 0.44 - (q.x - 0.63) * 0.84);
			vec2 dx = dFdx(f);
			vec2 dy = dFdy(f);
			vec4 w = cera(f, dx, dy) * (1.0 - smoothstep(0.35, 1.0, scioglie) * 0.75);
			if (scioglie > 0.0) {
				// cola: ogni colonna scende di quanto vuole lei, e lascia la riga
				float n = sin(f.x * 61.0) * 0.5 + sin(f.x * 137.0 + 1.3) * 0.3 + sin(f.x * 23.0 + 0.7) * 0.2;
				float lungo = scioglie * (0.26 + 0.24 * n);
				for (int k = 1; k <= 9; k++) {
					float u = float(k) / 9.0;
					vec2 g = vec2(f.x + 0.007 * sin(f.y * 34.0 + f.x * 20.0) * scioglie, f.y - lungo * u);
					vec4 z = cera(g, dx, dy);
					z.a *= (1.0 - 0.45 * u) * smoothstep(0.0, 0.25, scioglie);
					w = z.a > w.a ? z : w;
				}
			}
			c.rgb = mix(c.rgb, w.rgb, w.a);
			cera_qui = w.a;
		}
	}
	ALBEDO = c.rgb;
	ROUGHNESS = orm.g * ruvidita;
	METALLIC = orm.b * metallo;
	NORMAL_MAP = texture(normale_tex, UV).rgb;
	// (la cera è liscia e un poco lucida; sopra i suoi tratti le fughe non brillano)
	ROUGHNESS = mix(ROUGHNESS, 0.38, cera_qui);
	float lontano = length(VERTEX);
	if (bagnato > 0.0 && lontano < 9.0) {
		float goccia;
		vec4 r = rivoli_su(rivoli_tex, corpo, TIME, goccia);
		float quanto = bagnato * (1.0 - smoothstep(6.0, 9.0, lontano));
		// di taglio verso l'alto l'acqua si ferma: i rivoli stanno sulle parti dritte
		float scorre = clamp(r.r * 0.75 + goccia, 0.0, 1.0) * quanto;
		ALBEDO *= mix(1.0, bagnato_scuro, quanto * (0.55 + 0.45 * r.r));
		ROUGHNESS = mix(ROUGHNESS, bagnato_ruvido, scorre);
		SPECULAR = mix(0.5, 0.65, scorre);
	}
	float e = firma_lontano * mix(firma_vicino, 1.0, smoothstep(distanze.x, distanze.y, lontano)) * firma_accesa;
	if (respiro_s > 0.0) {
		e *= mix(respiro_min, 1.0, 0.5 - 0.5 * cos(6.2831853 * TIME / respiro_s));
	}
	if (e > 0.0) {
		// (rosso: la firma vera; verde: la stessa più grossa, per quando un tratto è più stretto di un pixel)
		vec2 mm = texture(firma_tex, UV).rg;
		float k = smoothstep(6.0, 11.0, lontano);
		float m = mix(mm.r, mm.g, k) * mix(1.0, 1.8, smoothstep(8.0, 18.0, lontano));
		float taglio = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.5);
		m *= 1.0 - cera_qui;
		EMISSION = firma_colore.rgb * m * e * (1.0 + firma_bordo * taglio);
	}
}
