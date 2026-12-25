// Il riflesso che dice la verità (LabirintoCieli): un velo a pelo d'acqua che riflette per calcolo la quinta di fronte. Stesso cielo, stesse
// nuvole; ma dove sulla tela c'è il sole, nell'acqua c'è un occhio.
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, shadows_disabled;

uniform sampler2D cielo : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 sole = vec2(0.5, 0.2);
uniform vec3 muro;
uniform vec3 verso;
uniform vec3 lungo;
uniform float piede = 0.0;
uniform vec2 inizio = vec2(0.0);
uniform float larga = 2.58;
uniform float alta = 2.7;
uniform float forza = 0.55;

varying vec3 mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// il pelo si muove appena
	vec2 on = vec2(sin(mondo.x * 7.0 + TIME * 1.3) + sin(mondo.z * 11.0 - TIME * 0.9), sin(mondo.z * 8.0 + TIME * 1.1)) * 0.012;
	vec3 d = normalize(mondo - CAMERA_POSITION_WORLD);
	vec3 r = normalize(reflect(d, normalize(vec3(on.x, 1.0, on.y))));
	float verso_muro = -dot(r, verso);
	float t = dot(mondo - muro, verso) / max(verso_muro, 0.001);
	vec3 p = mondo + r * t;
	vec2 uv = vec2(dot(p - vec3(inizio.x, 0.0, inizio.y), lungo) / larga, 1.0 - (p.y - piede) / alta);
	float dentro = step(0.0, verso_muro) * smoothstep(0.0, 0.03, uv.y) * (1.0 - smoothstep(0.97, 1.0, uv.y));
	vec3 c = textureLod(cielo, uv, 2.0).rgb;
	// l'occhio al posto del sole: bianco, iride rosa a raggi, pupilla; il battito lo stringe
	vec2 e = vec2((fract(uv.x) - sole.x) * larga, (uv.y - sole.y) * alta) / 0.34;
	float a = length(e);
	float raggi = 0.75 + 0.25 * sin(atan(e.y, e.x) * 26.0);
	float pupilla = 0.27 + 0.03 * sin(TIME * 2.4);
	vec3 occhio = mix(vec3(0.95, 0.80, 0.84), vec3(0.95, 0.22, 0.52) * raggi, 1.0 - smoothstep(0.60, 0.66, a));
	occhio = mix(occhio, vec3(0.02, 0.0, 0.02), 1.0 - smoothstep(pupilla, pupilla + 0.04, a));
	c = mix(c * 0.55, occhio, 1.0 - smoothstep(0.92, 1.0, a));
	float fresnel = 0.25 + 0.75 * pow(1.0 - clamp(-d.y, 0.0, 1.0), 2.0);
	ALBEDO = c * 0.55;
	ALPHA = dentro * fresnel * forza;
}
