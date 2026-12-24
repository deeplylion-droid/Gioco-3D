// Una Polaroid tenuta davanti agli occhi: prospettiva vera (un raggio per punto dello schermo contro il piano della carta),
// davanti la foto, dietro il suo pezzo di disegno. La carta è lucida: inclinandola la luce ci scivola sopra. Alla luce della
// sua acqua (rosa) compaiono i nastri. Un solo rettangolo a tutto schermo; la muove scripts/ui/photo_viewer.gd.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D foto : filter_linear_mipmap, repeat_disable;
uniform sampler2D retri : filter_linear_mipmap, repeat_disable;
uniform sampler2D nastri : filter_linear_mipmap, repeat_disable;
uniform vec4 ritaglio_retro = vec4(0.0, 0.0, 0.25, 0.25);   // posto e misura nel foglio dei retri
uniform vec4 ritaglio_nastri = vec4(0.0);                   // zero: questa foto non ne ha
uniform mat3 giro = mat3(1.0);                              // da carta a occhio
uniform vec3 centro = vec3(0.0, 0.0, 1.62);                 // dove sta la carta (l'altezza della carta vale 1)
uniform float mezzo_campo = 0.4;                            // tangente di mezzo campo, in verticale
uniform float rosa : hint_range(0.0, 1.0) = 0.0;
uniform float tempo = 0.0;
uniform float buio : hint_range(0.0, 1.0) = 0.7;            // quanto si spegne il mondo dietro
uniform float comparsa : hint_range(0.0, 1.0) = 1.0;

const float LARGA = 1024.0 / 1245.0;
const vec4 RIQUADRO = vec4(0.051, 0.061, 0.947, 0.799);

void fragment() {
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec3 d = normalize(vec3((SCREEN_UV.x - 0.5) * 2.0 * asp * mezzo_campo, (0.5 - SCREEN_UV.y) * 2.0 * mezzo_campo, 1.0));
	vec3 n = giro * vec3(0.0, 0.0, -1.0);                    // la normale del davanti, verso l'occhio
	float dn = dot(d, n);
	float t = dot(centro, n) / (abs(dn) < 0.0001 ? 0.0001 : dn);
	vec3 q = transpose(giro) * (d * t - centro);             // il punto, sulla carta
	vec2 uv = vec2(q.x / LARGA + 0.5, 0.5 - q.y);
	bool davanti = dn < 0.0;
	// i bordi, morbidi di un pixel, con gli angoli appena tondi
	vec2 b = abs(uv - 0.5) * vec2(LARGA, 1.0);
	vec2 e = b - vec2(LARGA, 1.0) * 0.5 + 0.012;
	float dist = length(max(e, vec2(0.0))) - 0.012;
	float px = max(fwidth(dist), 0.0005);
	float dentro = t > 0.0 ? clamp(0.5 - dist / px, 0.0, 1.0) : 0.0;
	// un'ombra larga dietro la carta, e il mondo che si abbassa
	float ombra = exp(-max(dist, 0.0) * 7.0) * 0.35;
	vec3 col = vec3(0.0);
	if (dentro > 0.0) {
		vec3 c;
		float lucido;
		if (davanti) {
			c = texture(foto, uv).rgb;
			vec2 p = (uv - RIQUADRO.xy) / (RIQUADRO.zw - RIQUADRO.xy);
			float in_foto = step(0.0, p.x) * step(p.x, 1.0) * step(0.0, p.y) * step(p.y, 1.0);
			lucido = mix(0.25, 1.0, in_foto);
			c *= vec3(0.90, 0.885, 0.86);
			if (rosa > 0.001) {
				// la luce della tanica viene dal basso a destra: scalda la carta e la rende onesta
				float cade = 0.55 + 0.45 * clamp(1.0 - length(uv - vec2(0.80, 1.0)) * 0.75, 0.0, 1.0);
				c = mix(c, c * vec3(1.02, 0.60, 0.78) * 0.92, rosa * 0.75 * cade);
				if (ritaglio_nastri.z > 0.0) {
					float nas = texture(nastri, ritaglio_nastri.xy + clamp(p, vec2(0.004), vec2(0.996)) * ritaglio_nastri.zw).r * in_foto;
					float vivo = 0.82 + 0.18 * sin(tempo * 1.6 + p.x * 9.0 - p.y * 14.0);
					c = mix(c, c * 0.35 + vec3(0.92, 0.22, 0.52) * 0.80, min(nas * 1.25, 1.0) * rosa * vivo * 0.95);
				}
			}
		} else {
			vec2 u = vec2(1.0 - uv.x, uv.y);
			c = texture(retri, ritaglio_retro.xy + clamp(u, vec2(0.003), vec2(0.997)) * ritaglio_retro.zw).rgb;
			lucido = 0.35;
			c = mix(c, c * vec3(1.10, 0.72, 0.88), rosa * 0.5);
		}
		// la luce della stanza sulla carta lucida: una finestra lunga che scivola quando la inclini
		vec3 nn = davanti ? n : -n;
		vec3 r = reflect(d, nn);
		float riga = smoothstep(0.20, 0.0, abs(r.x * 0.8 + r.y * 0.6 + 0.30)) * 0.10 + smoothstep(0.55, 0.0, length(r.xy - vec2(-0.45, 0.60))) * 0.10;
		float luce = 0.80 + 0.32 * clamp(dot(nn, normalize(vec3(-0.35, 0.65, -0.70))), 0.0, 1.0);
		col = c * luce + vec3(1.0, 0.98, 0.94) * riga * lucido;
	}
	float a = mix(clamp(buio + ombra, 0.0, 1.0), 1.0, dentro) * comparsa;
	COLOR = vec4(mix(vec3(0.0), col, dentro), a);
}
