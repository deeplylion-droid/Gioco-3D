// Il vetro davanti alla camera (menu del titolo «Il vetro»): dove sta il pelo dell'acqua contro un vetro a
// `distanza_vetro` metri dall'obiettivo. Serve a underwater_post e a water_surface, che devono essere d'accordo al
// pixel su che cosa è sopra e che cosa è sotto. Con distanza_vetro = 0 (di serie) non cambia niente.
#ifndef WATER_VETRO_INC
#define WATER_VETRO_INC

/** Metri dalla camera al vetro contro cui batte l'acqua. 0 = spento: conta il piano vicino della camera. */
uniform float distanza_vetro = 0.0;
/** Pendenza del pelo (dy/dx, dy/dz) intorno alla camera: la nave che rolla. */
uniform vec2 pendenza = vec2(0.0);
/** Mezza altezza del menisco sul vetro (m). */
uniform float menisco = 0.0;
/** Quanto ingrandisce l'acqua dietro il vetro (1 = niente: il titolo la fa sull'immagine finita, campana compresa). */
uniform float rifrazione_vetro = 1.333;
/** Il filo di luce dove qualcosa buca il pelo, entro questa distanza dalla camera (m). */
uniform vec3 filo_colore = vec3(0.0);
uniform float filo_entro = 9.0;

// Il punto del vetro sotto il pixel: `ray_w` direzione nel mondo, `ray_vz` la sua z di vista (negativa).
vec3 punto_vetro(vec3 cam, vec3 ray_w, float ray_vz) {
	return cam + ray_w * (distanza_vetro / max(-ray_vz, 0.1));
}

// Quota del pelo contro il vetro: il livello, la pendenza, l'onda lunga e lo sciabordio.
float onda_sul_vetro(vec3 p, float t) {
	float o = 0.008 * sin(p.x * 2.1 + t * 1.7) + 0.006 * sin(p.z * 2.7 - t * 1.3);
	return o + 0.0035 * sin(p.x * 11.0 - t * 2.9) + 0.002 * sin(p.x * 23.0 + p.z * 9.0 + t * 4.3);
}
float pelo_sul_vetro(vec3 p, vec3 cam, float livello, float t) {
	return livello + dot(pendenza, p.xz - cam.xz) + onda_sul_vetro(p, t);
}
#endif
