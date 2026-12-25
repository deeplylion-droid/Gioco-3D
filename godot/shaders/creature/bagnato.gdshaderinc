// L'acqua addosso alle creature: rivoli che colano lungo il corpo e gocce che ci corrono dentro. Due letture di texture.
// (tex: R altezza->bagnato, vedi assets_src/bambini/firme/rivoli.py; i canali su disco sono bagnato, altezza, corsa)
// p: posizione sul corpo in metri (y in alto, l'asse del corpo in x=z=0); n: normale nello stesso spazio.
vec4 rivoli_su(sampler2D tex, vec3 p, float tempo, out float goccia) {
	float a = atan(p.x, p.z) / 6.2831853;
	vec2 uv = vec2(a * 3.0, -p.y * 1.15);
	// il salto di atan dietro la schiena: derivate di p.y, non dell'angolo
	vec4 t = textureLod(tex, uv, 0.0);
	goccia = smoothstep(0.80, 0.98, fract(t.b - tempo * 0.16)) * t.g;
	return t;
}
