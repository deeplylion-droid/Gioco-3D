// L'alone di fiato e le due impronte sull'oblò: la tua, piccola, dentro la sua. Un quadrato a filo del vetro.
// Le mani sono capsule (a.xy, b.xy) nello spazio del quadrato, in metri, col loro raggio.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;

const int N = 18;
uniform vec4 mia[18];
uniform float mia_r[18];
uniform vec4 sua[18];
uniform float sua_r[18];
uniform vec2 lato = vec2(1.2);
uniform float raggio_vetro = 0.6;
uniform vec2 centro = vec2(0.0);
// Quanto è cresciuto l'alone (m), quanto si vede, quanto la mano è appoggiata (preme), quanto resta dell'impronta.
uniform float alone = 0.0;
uniform float appanna = 0.0;
uniform float preme = 0.0;
uniform float impronta = 0.0;
uniform float impronta_sua = 0.0;

float ru(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float capsula(vec2 p, vec4 s, float r) {
	vec2 pa = p - s.xy, ba = s.zw - s.xy;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, -1.0) * lato;
	if (length(p) > raggio_vetro - 0.012) {
		discard;
	}
	float n = ru(p * 9.0) * 0.6 + ru(p * 31.0) * 0.3 + ru(p * 140.0) * 0.1;
	float dm = 9.0, ds = 9.0;
	for (int i = 0; i < N; i++) {
		dm = min(dm, capsula(p, mia[i], mia_r[i]));
		ds = min(ds, capsula(p, sua[i], sua_r[i]));
	}
	// il vapore: fitto attorno alla mano, a chiazze verso il bordo, con le goccioline
	float d = max(dm, 0.0);
	float fog = smoothstep(alone, alone * 0.25, d + (n - 0.5) * 0.09) * appanna;
	fog *= 0.55 + 0.6 * n;
	// dove la pelle tocca il vapore non c'è; tolta la mano, resta la sagoma pulita con l'orlo bagnato
	float tocco = smoothstep(0.0012, -0.0025, dm);
	fog *= 1.0 - tocco * max(preme, impronta);
	float orlo = smoothstep(0.0035, 0.0, abs(dm)) * impronta * (0.5 + n);
	// la sua: grande, unta, opaca, dall'altra parte
	float suo = smoothstep(0.004, -0.012, ds) * impronta_sua * (0.35 + 0.65 * n) * 0.5 + smoothstep(0.007, 0.0, abs(ds)) * impronta_sua * 0.35;
	float a = clamp(fog * 0.62 + orlo * 0.5 + suo * (1.0 - tocco * preme), 0.0, 0.85);
	ALBEDO = mix(vec3(0.62, 0.68, 0.72), vec3(0.42, 0.34, 0.44), clamp(suo, 0.0, 1.0));
	ALPHA = a;
	ROUGHNESS = mix(0.55, 0.12, clamp(orlo, 0.0, 1.0));
	SPECULAR = 0.4;
	BACKLIGHT = vec3(0.45, 0.30, 0.38);
}
