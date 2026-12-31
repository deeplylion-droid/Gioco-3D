shader_type spatial;
// L'acciaio dei tornelli: quarant'anni di cloro e di mani bagnate. Le texture e il colore sono quelli del modello, e resta metallo scuro
// che prende il rosso; qui cambia come riflette:
// - lucido dove spingono le mani, graffiato e un po' opaco dove non lo tocca nessuno, con un'ombra bruna di ruggine;
// - il calcare in righe sottili sotto il cappello, e un orlo sugli ultimi centimetri, dove il pavimento è bagnato;
// - qualche riga d'acqua ancora viva, che luccica.
// Sei letture di texture (tre sono quelle che il materiale faceva già).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D colature : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec2 mani = vec2(0.80, 1.40);         // fra che altezze lo si spinge (m dal pavimento)
uniform float quanto_mani : hint_range(0.0, 1.0) = 0.0;   // 1 il rotore, 0,3 il telaio
uniform float calcare : hint_range(0.0, 2.0) = 0.8;
uniform float ossido : hint_range(0.0, 2.0) = 0.8;

varying vec3 pm;      // nello spazio dell'oggetto, in metri: il rotore gira, e lo sporco gira con lui
varying float piano;  // 1 dove guarda in alto o in basso: lì niente colature, solo macchie

void vertex() {
	pm = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	piano = smoothstep(0.5, 0.8, abs(normalize(NORMAL).y));
}

void fragment() {
	vec3 alb = texture(albedo_tex, UV).rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	float alto = pm.y;
	float lungo = pm.x * 0.8 + pm.z * 0.6;
	float macchie = texture(rumore, vec2(lungo * 0.9, pm.y * 0.55 + (pm.z * 0.8 - pm.x * 0.6) * 0.9 * piano)).r;
	float righe = mix(texture(colature, vec2(lungo * 1.9, clamp(1.0 - alto * 0.46, 0.02, 0.98))).r, 0.25 + macchie * 0.7, piano);
	float graffi = texture(colature, UV * 5.0).r - 0.62;
	float tocco = smoothstep(mani.x, mani.x + 0.18, alto) * smoothstep(mani.y, mani.y - 0.18, alto) * quanto_mani * smoothstep(0.30, 0.55, macchie + 0.18);
	float o = clamp(smoothstep(0.46, 0.70, macchie) * ossido * (1.0 - tocco), 0.0, 1.0);
	float k = smoothstep(0.82, 0.93, righe) * smoothstep(1.35, 2.1, alto) * 0.6;
	k = max(k, smoothstep(0.24, 0.02, alto) * smoothstep(0.50, 0.85, righe * 0.7 + macchie * 0.4));
	k = clamp(k * calcare, 0.0, 1.0);
	float acqua = smoothstep(0.86, 0.95, righe) * smoothstep(2.2, 0.9, alto) * (1.0 - k);
	alb = mix(alb, alb * vec3(0.60, 0.46, 0.37), o * 0.5);
	alb = mix(alb * (1.0 + 0.12 * tocco), vec3(0.30, 0.32, 0.30), k * 0.5);
	ALBEDO = alb;
	METALLIC = orm.b * (1.0 - o * 0.10) * (1.0 - k * 0.5);
	float r = orm.g + graffi * 0.22 + o * 0.14;
	r = mix(r, 0.72, k * 0.7);
	r = mix(r, 0.18 + graffi * 0.10, tocco * 0.8);
	ROUGHNESS = clamp(mix(r, 0.08, acqua * 0.8), 0.06, 1.0);
	SPECULAR = 0.5;
	NORMAL_MAP = mix(texture(normal_tex, UV).rgb, vec3(0.5, 0.5, 1.0), acqua * 0.5);
}
