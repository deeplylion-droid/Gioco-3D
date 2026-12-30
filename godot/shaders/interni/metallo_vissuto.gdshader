shader_type spatial;
// L'acciaio dei tornelli: quarant'anni di cloro e di mani bagnate. Le texture e il colore sono quelli del modello; qui cambia come riflette:
// - lucido dove spingono le mani, opaco e macchiato dove non lo tocca nessuno;
// - il calcare cola dal cappello e risale dal pavimento bagnato, opaco e un po' più chiaro;
// - qualche riga d'acqua ancora viva, che luccica.
// Cinque letture di texture (tre sono quelle che il materiale faceva già).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rumore : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D colature : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec2 mani = vec2(0.80, 1.40);         // fra che altezze lo si spinge (m dal pavimento)
uniform float quanto_mani : hint_range(0.0, 1.0) = 0.0;   // 1 il rotore, 0,3 il telaio
uniform float calcare : hint_range(0.0, 2.0) = 1.0;
uniform float ossido : hint_range(0.0, 2.0) = 1.0;

varying vec3 pm;      // nello spazio dell'oggetto, in metri: il rotore gira, e lo sporco gira con lui
varying vec3 nm;

void vertex() {
	pm = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	nm = normalize(NORMAL);
}

void fragment() {
	vec3 alb = texture(albedo_tex, UV).rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	float alto = pm.y;
	float lungo = pm.x * 0.8 + pm.z * 0.6;
	float macchie = texture(rumore, vec2(lungo * 0.9, pm.y * 0.55)).r;
	float righe = texture(colature, vec2(lungo * 1.9, clamp(1.0 - alto * 0.46, 0.02, 0.98))).r;
	float tocco = smoothstep(mani.x, mani.x + 0.18, alto) * smoothstep(mani.y, mani.y - 0.18, alto) * quanto_mani * smoothstep(0.30, 0.55, macchie + 0.18);
	// l'ossido: opaco, meno metallo
	float o = clamp(smoothstep(0.38, 0.66, macchie) * ossido * (1.0 - tocco), 0.0, 1.0);
	// il calcare: cola dal cappello, risale da terra, si posa su quello che guarda in alto
	float k = smoothstep(0.55, 0.80, righe) * (0.35 + 0.65 * smoothstep(1.55, 2.1, alto));
	k = max(k, smoothstep(0.42, 0.0, alto) * smoothstep(0.35, 0.75, righe * 0.6 + macchie * 0.5));
	k = max(k, smoothstep(0.6, 0.95, nm.y) * smoothstep(0.35, 0.6, macchie) * 0.8);
	k = clamp(k * calcare * (1.0 - tocco), 0.0, 1.0);
	float acqua = smoothstep(0.86, 0.95, righe) * smoothstep(2.2, 0.9, alto) * (1.0 - k);
	float luce = dot(alb, vec3(0.30, 0.59, 0.11));
	alb = mix(alb, vec3(luce) * vec3(0.92, 0.95, 0.93) + 0.03, o * 0.35);
	alb = mix(alb, vec3(0.46, 0.48, 0.45), k * 0.42);
	ALBEDO = alb;
	METALLIC = orm.b * (1.0 - o * 0.45) * (1.0 - k * 0.75);
	float r = mix(orm.g, 0.60, o * 0.75);
	r = mix(r, 0.80, k * 0.75);
	r = mix(r, 0.17, tocco * 0.8);
	ROUGHNESS = clamp(mix(r, 0.08, acqua * 0.8), 0.05, 1.0);
	SPECULAR = 0.5;
	NORMAL_MAP = mix(texture(normal_tex, UV).rgb, vec3(0.5, 0.5, 1.0), acqua * 0.5);
}
