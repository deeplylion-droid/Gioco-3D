// Lo scivolo nel cielo: vetroresina vecchia che lascia passare la luce. Asciutto è una sagoma; dopo il blackout ci scorre
// l'acqua, e quando lei ci passa dentro si vede la sua luce e, contro la plastica, un'ombra lunga con le braccia avanti.
// UV.x = giro (0 in basso, 0,5 in cima), UV.y = metri lungo il tubo. COLOR: r giunti e ferro, g bordo spezzato, b interno.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
uniform vec3 tinta : source_color = vec3(0.42, 0.05, 0.045);
uniform vec3 rosa : source_color = vec3(1.0, 0.20, 0.58);
uniform vec3 cuore : source_color = vec3(1.0, 0.70, 0.84);
uniform float raggio = 0.86;
uniform float lei_a = -100.0;     // dove sta lei nel tubo (m)
uniform float lei_quanto = 0.0;   // 0 non c'è, 1 ci passa
uniform float acqua = 0.0;        // 0 asciutto, 1 scorre
varying vec3 vista;
varying vec3 lungo;

float gobba(float x, float a, float b, float s) { return smoothstep(a - s, a + s, x) * (1.0 - smoothstep(b - s, b + s, x)); }

void vertex() {
	COLOR = COLOR;
}

void fragment() {
	float s = 1.0 - UV.y;       // (il glTF gira la v)
	float giro = UV.x;
	vec3 N = NORMAL;
	// l'asse del tubo nello schermo: da come cambiano i metri lungo la superficie
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ds = vec2(dFdx(s), dFdy(s));
	vec3 n0 = normalize(cross(px, py));
	vec3 asse = normalize(cross(py, n0) * ds.x + cross(n0, px) * ds.y + vec3(1e-6));
	float t = nave_moto.w;
	// sporco: colature dall'alto, alghe in basso, opaco dove il sole l'ha cotto
	float alto = abs(giro - 0.5) * 2.0;           // 0 in cima, 1 sul fondo
	float col = nave_rumore(vec2(s * 5.0, giro * 3.0)) * nave_rumore(vec2(s * 17.0, giro * 5.0 + 3.0));
	float macchie = nave_fbm3(vec2(s * 0.9, giro * 7.0));
	float sporco = mix(1.0, 0.5, smoothstep(0.4, 0.8, macchie) * 0.6) * mix(1.0, 0.6, smoothstep(0.22, 0.5, col) * (1.0 - alto * 0.5));
	vec3 base = tinta * sporco;
	base = mix(base, vec3(0.03, 0.045, 0.02), smoothstep(0.72, 1.0, alto) * smoothstep(0.4, 0.7, macchie) * 0.7);
	base = mix(base, tinta * 0.35, COLOR.r);
	base = mix(base, tinta * 1.5 + 0.10, COLOR.g);   // la fibra strappata è chiara
	ALBEDO = base;
	ROUGHNESS = mix(0.16, 0.5, smoothstep(0.3, 0.8, macchie)) + 0.15 * COLOR.r;
	SPECULAR = 0.5;
	// la vetroresina lascia passare la tempesta
	BACKLIGHT = tinta * 0.8 * (1.0 - COLOR.r) * sporco;

	// lei dentro
	float x = (s - lei_a) / 1.35;                  // davanti a lei positivo (scende)
	float luce = exp(-(((x - 0.55) / 1.05) * ((x - 0.55) / 1.05))) + 0.55 * exp(-abs(x) / 2.2) + 0.25 * exp(-max(-x, 0.0) / 5.0) * step(x, 0.0);
	// la sagoma sta sull'asse, a metà fra le pareti: si guarda di quanto il punto è fuori dall'asse, visto da qui
	vec3 V = normalize(-VERTEX);
	vec3 su_schermo = normalize(cross(V, asse));
	float h = dot(N, su_schermo) * raggio;         // m sopra o sotto l'asse
	float verso_noi = dot(N, V);
	float nuoto = 0.05 * sin(x * 3.4 + t * 7.0);
	h = h / 1.35 - nuoto + 0.07;
	float ah = abs(h);
	// la testa coi capelli tirati indietro dalla corsa
	float testa = 1.0 - smoothstep(0.80, 1.15, length(vec2((x - 0.26 + 0.12 * step(x, 0.26) * (0.26 - x)) / (x > 0.26 ? 0.20 : 0.42), h / 0.23)));
	float busto = gobba(x, -0.75, 0.16, 0.08) * (1.0 - smoothstep(0.0, 0.06, ah - mix(0.13, 0.20, gobba(x, -0.1, 0.16, 0.12))));
	float braccia = gobba(x, 0.1, 1.22, 0.06) * (1.0 - smoothstep(0.0, 0.05, abs(ah - 0.11 + 0.05 * x) - 0.030));
	float gonna = gobba(x, -1.35, -0.6, 0.14) * (1.0 - smoothstep(0.0, 0.10, ah - 0.20 - 0.22 * smoothstep(-0.5, -1.2, x)));
	float nastri = gobba(x, -3.6, -1.1, 0.4) * smoothstep(0.50, 0.66, nave_rumore(vec2(h * 11.0 + sin(x * 2.2 + t * 4.0) * 0.8, x * 0.7 + t * 1.5)))
			* (1.0 - smoothstep(0.30, 0.55, ah));
	float ombra = clamp(max(max(testa, busto), max(braccia, max(gonna, nastri * 0.75))), 0.0, 1.0) * smoothstep(0.05, 0.35, verso_noi);
	float plastica = (0.55 + 0.45 * sporco) * (1.0 - 0.94 * COLOR.r);
	vec3 dentro = mix(rosa, cuore, clamp(luce * 0.75, 0.0, 1.0)) * mix(vec3(1.0), tinta * 2.2 + 0.2, 0.30);
	// un velo d'acqua sul fondo: riflessi che corrono
	float filo = acqua * smoothstep(0.45, 0.95, alto) * smoothstep(0.45, 0.8, nave_rumore(vec2(giro * 60.0, s * 1.6 - t * 5.0)));
	EMISSION = plastica * (dentro * luce * (1.0 - 0.93 * ombra) * lei_quanto * 1.9 + rosa * filo * 0.035);
}
