// LA LENTE: l'unico passaggio a schermo intero del gioco (prototipo, provato su Godot 4.7.2).
// I colori non si toccano qui: li fa la LUT viva nel tone mapping. Qui: nitidezza, bordi, condensa, pelo d'acqua sull'occhio,
// immagine che resta negli occhi dopo il lampo, dither finale. Le gocce sono un MultiMesh 2D subito sopra (goccia_occhi.gdshader).
shader_type canvas_item;
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D morbida : filter_linear_mipmap, repeat_disable;  // schermo a 480x270 coi mipmap (DrawableTexture2D), aggiornata solo se serve
uniform sampler2D retina : filter_linear_mipmap, repeat_disable;   // il fotogramma del lampo a 320x180 (DrawableTexture2D)
uniform sampler2D rumore : filter_linear, repeat_enable;
uniform float aspetto = 1.7778;
uniform float nitidezza : hint_range(0.0, 1.0) = 0.25;
uniform float bordi : hint_range(0.0, 1.0) = 0.18;
uniform float condensa : hint_range(0.0, 1.0) = 0.0;
uniform vec2 condensa_da = vec2(0.0, 1.0);
uniform float retina_eta = 99.0;            // secondi dal lampo
uniform float retina_forza : hint_range(0.0, 1.0) = 0.0;
uniform float retina_media = 0.05;          // luminosita' media del fotogramma del lampo
uniform bool pelo = false;                  // l'occhio a meta' nell'acqua
uniform vec2 pelo_su = vec2(0.0, -1.0);     // dove sta "fuori dall'acqua" sullo schermo
uniform float pelo_quota = 0.0;             // -1..1: 0 = l'acqua taglia l'occhio a meta'
uniform vec3 pelo_tinta = vec3(0.30, 0.42, 0.40);
const vec3 L = vec3(0.2126, 0.7152, 0.0722);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 A = vec2(aspetto, 1.0);
	vec2 off = vec2(0.0);
	float sotto = 0.0;
	float menisco = 0.0;
	float riga = 0.0;
	if (pelo) {
		vec2 p = (uv - 0.5) * 2.0 * A;
		vec2 lungo = vec2(-pelo_su.y, pelo_su.x);
		float s = dot(p, lungo);
		float onda = 0.045 * sin(s * 2.1 + TIME * 1.7) + 0.02 * sin(s * 5.3 - TIME * 2.6) + 0.05 * (texture(rumore, vec2(s * 0.12, TIME * 0.05)).r - 0.5);
		float d = dot(p, pelo_su) - pelo_quota * 1.2 - onda;       // > 0 fuori
		sotto = smoothstep(0.012, -0.012, d);
		menisco = exp(-abs(d) * 22.0);
		riga = smoothstep(0.035, 0.0, abs(d - 0.012));
		off += pelo_su / A * (menisco * 0.05 * sign(d)) * -1.0;
		off += vec2(sin(uv.y * 21.0 + TIME * 1.6), cos(uv.x * 17.0 - TIME * 1.3)) * 0.0045 * sotto;
	}
	vec3 c = texture(schermo, uv + off).rgb;
	float nz = 0.0;
	float nebbia = 0.0;
	if (condensa > 0.0) {
		nz = texture(rumore, uv * A * 1.6).r * 0.6 + texture(rumore, uv * A * 5.3).r * 0.4;
		nebbia = smoothstep(1.25 - condensa * 0.75, 1.85 - condensa * 0.75, dot((uv - 0.5) * 2.0, condensa_da) + nz * 0.9) * smoothstep(0.0, 0.15, condensa);
	}
	float nudo = (1.0 - nebbia) * (1.0 - sotto);
	if (nitidezza > 0.0 && nudo > 0.01) {
		vec3 n = texture(schermo, uv + off - vec2(0.0, px.y)).rgb; vec3 s = texture(schermo, uv + off + vec2(0.0, px.y)).rgb;
		vec3 e = texture(schermo, uv + off + vec2(px.x, 0.0)).rgb; vec3 o = texture(schermo, uv + off - vec2(px.x, 0.0)).rgb;
		float gmin = min(c.g, min(min(n.g, s.g), min(e.g, o.g))); float gmax = max(c.g, max(max(n.g, s.g), max(e.g, o.g)));
		float w = -sqrt(clamp(min(gmin, 1.0 - gmax) / max(gmax, 0.004), 0.0, 1.0)) * 0.2 * nitidezza;
		c = mix(c, clamp((c + (n + s + e + o) * w) / (1.0 + 4.0 * w), 0.0, 1.0), nudo);
	}
	if (nebbia > 0.0) {
		vec3 m = textureLod(morbida, uv, 1.0 + nebbia * 2.0).rgb;
		c = mix(c, m * 0.85 + vec3(dot(m, vec3(0.3, 0.6, 0.1))) * 0.10 + 0.006, nebbia);
	}
	if (sotto > 0.0) {
		vec3 m = textureLod(morbida, uv + off, 2.6).rgb;
		c = mix(c, m * (pelo_tinta * 1.9) + pelo_tinta * 0.035, sotto * 0.92);
	}
	if (pelo) {
		// il menisco: una lama chiara che raccoglie le luci della stanza
		vec3 m = textureLod(morbida, uv + pelo_su / A * 0.10, 3.0).rgb;
		c += riga * (m * 2.4 + 0.02);
		c *= 1.0 - 0.35 * menisco * (1.0 - riga);
	}
	if (retina_forza > 0.0) {
		float sf = 1.0 + retina_eta * 0.7; float v = 0.0; vec2 r = vec2(1.0 / 320.0, 1.0 / 180.0) * sf;
		for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) { v += dot(textureLod(retina, uv + vec2(float(x), float(y)) * r, 0.6).rgb, L); } }
		float segno = smoothstep(retina_media * 0.75, retina_media * 2.6, v / 9.0);
		float pos = exp(-retina_eta / 0.55);
		float neg = smoothstep(0.35, 1.0, retina_eta) * exp(-max(retina_eta - 1.0, 0.0) / 0.9);
		c += (vec3(0.62, 0.66, 0.50) * pos * 0.34 + vec3(0.16, 0.30, 0.22) * neg * 0.30) * segno * retina_forza * (1.0 - dot(c, L));
		c *= 1.0 - 0.35 * neg * segno * retina_forza;
	}
	vec2 d0 = (uv - 0.5) * A;
	c *= 1.0 - smoothstep(0.45, 1.05, length(d0)) * bordi;
	float a1 = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float a2 = fract(52.9829189 * fract(dot(FRAGCOORD.yx + 17.3, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(c + (a1 + a2 - 1.0) / 255.0, 1.0);
}
