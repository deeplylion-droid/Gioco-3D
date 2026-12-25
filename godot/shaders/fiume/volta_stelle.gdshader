// La Galleria della nanna (GalleriaNanna): soffitto e muri dipinti di blu notte, scrostati, e le stelline fosforescenti da
// cameretta che si accendono a onda. La mappa (stelle_cameretta.png): R luce, G quale stella, B macchie della vernice.
// Lo stesso piano e la stessa mappa stanno in acqua_fiume.gdshader: il riflesso è calcolato, non disegnato due volte.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D stelle_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 stelle_piano = vec4(-41.0, 2.6, 0.0966, 0.0439);
uniform vec3 fosforo : source_color = vec3(0.62, 1.0, 0.46);
uniform float forza = 0.0;
/** Fin dove è arrivata l'onda che le accende (z locale del fiume, m). */
uniform float onda = -10.0;
uniform vec3 vernice : source_color = vec3(0.035, 0.055, 0.16);
uniform vec3 sotto : source_color = vec3(0.17, 0.16, 0.15);
/** Muro: la mappa si legge lungo il muro e in altezza, con meno stelle verso il basso. */
uniform bool muro = false;
uniform float alto = 3.3;
uniform mat4 al_fiume = mat4(1.0);

varying vec3 p;
varying vec3 nl;

void vertex() {
	p = (al_fiume * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nl = NORMAL;
}

void fragment() {
	vec2 uv = (p.xz - stelle_piano.xy) * stelle_piano.zw;
	float quanto = 1.0;
	if (muro) {
		float lungo = abs(nl.x) > 0.5 ? p.z : p.x + 60.0;
		uv = vec2(p.y * stelle_piano.z + floor(p.x) * 0.31, lungo * stelle_piano.w);
		quanto = smoothstep(alto * 0.35, alto * 0.75, p.y);
	}
	// (lontano le stelline sono più piccole di un pixel: si legge la mappa un po' più nitida e si alza quello che il filtro spegne)
	vec2 px = uv * vec2(textureSize(stelle_tex, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	vec3 m = texture(stelle_tex, uv, -1.0).rgb;
	m.r = min(m.r * (1.0 + 0.75 * lod), 1.2);
	vec3 grana = texture(stelle_tex, uv * 5.3 + 0.37).rgb;
	float scrosta = smoothstep(0.70, 0.76, m.b * 0.62 + grana.b * 0.38 + (muro ? smoothstep(0.9, 0.0, p.y) * 0.22 : 0.0));
	// ogni stella si accende quando l'onda la passa, con uno sfarfallio breve, poi respira appena
	float da = onda - p.z - m.g * 1.6;
	float acc = smoothstep(0.0, 0.7, da) * (da < 1.4 ? step(0.35, fract(da * 5.0 + m.g * 7.0)) * 0.7 + 0.3 : 1.0);
	float vivo = 0.86 + 0.14 * sin(TIME * (0.5 + m.g) + m.g * 40.0);
	ALBEDO = mix(vernice * (0.65 + 0.7 * grana.b), sotto, scrosta) + fosforo * m.r * 0.10 * quanto;
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
	EMISSION = fosforo * m.r * forza * acc * vivo * quanto;
}
