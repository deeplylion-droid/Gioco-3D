// L'occhio di gelatina dei peluche dell'infermeria («La sala d'attesa»): una goccia mezza trasparente della gelatina di
// lei con dentro l'iride e la pupilla. L'iride è dipinta su un piano interno (parallasse) e segue la camera quanto dice
// `segue`: 0 guarda dritto, 1 guarda te. Il modello è una semisfera di raggio 1 con +Z verso fuori (UV non servono).
shader_type spatial;

uniform vec3 gelatina : source_color = vec3(0.95, 0.42, 0.68);
uniform vec3 iride_a : source_color = vec3(0.86, 0.18, 0.50);
uniform vec3 iride_b : source_color = vec3(0.36, 0.05, 0.22);
uniform float segue : hint_range(0.0, 1.0) = 0.0;
/** Luce propria: non deve sembrare una lucina (al più 0,4). */
uniform float luce : hint_range(0.0, 0.4) = 0.10;
uniform float pupilla = 0.36;
/** Dove guarda quando non segue la camera (piano dell'iride, -1..1). */
uniform vec2 fissa = vec2(0.0);

varying vec3 v_loc;
varying vec3 v_cam;

void vertex() {
	v_loc = VERTEX;
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 v = normalize(v_loc - v_cam);
	// rifrazione nella goccia, poi il piano dell'iride appena sotto la superficie
	vec3 n = normalize(v_loc + vec3(0.0, 0.0, 0.15));
	vec3 r = refract(v, n, 0.74);
	float t = (0.12 - v_loc.z) / min(r.z, -0.05);
	vec2 q = v_loc.xy + r.xy * t;
	vec3 d = normalize(v_cam);
	vec2 centro = mix(fissa * 0.3, clamp(d.xy * 0.62, vec2(-0.42), vec2(0.42)), segue);
	vec2 p = (q - centro) / 0.62;
	float l = length(p);
	float a = atan(p.y, p.x);
	float raggi = 0.5 + 0.5 * sin(a * 23.0 + sin(a * 7.0) * 2.0);
	raggi = mix(raggi, 0.5 + 0.5 * sin(a * 41.0 + 1.3), 0.4);
	vec3 ir = mix(iride_a, iride_b, smoothstep(0.45, 1.0, l) * 0.8 + raggi * 0.22);
	ir = mix(ir, vec3(0.012, 0.0, 0.01), 1.0 - smoothstep(pupilla - 0.05, pupilla + 0.05, l));
	float dentro = 1.0 - smoothstep(0.92, 1.05, l);
	vec3 bianco = vec3(0.80, 0.70, 0.74);
	vec3 col = mix(bianco, ir, dentro);
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	col = mix(col, gelatina, 0.16 + 0.6 * bordo);
	ALBEDO = col;
	ROUGHNESS = 0.06;
	SPECULAR = 0.65;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.03;
	EMISSION = (ir * dentro * step(pupilla, l) * 0.7 + gelatina * bordo * 0.6) * luce;
}
