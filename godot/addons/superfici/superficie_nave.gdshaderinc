// Gli agganci della nave viva per le superfici: tempo, pendenza e muri che piangono vengono da Nave (squadra atmosfera), la luce che
// accende i fili da LuceDiLei (squadra luce).
#ifndef SUPERFICIE_NAVE_INC
#define SUPERFICIE_NAVE_INC
#include "res://addons/grafica/nave/nave_comune.gdshaderinc"
global uniform vec4 lei_dove;       // xyz dove sta la sua luce, w quanto (0 spenta)
global uniform vec3 lei_rosa;       // il suo rosa
global uniform float lei_battito;   // il battito (0..1)

// il tempo della nave: si ferma quando il mare trattiene il fiato
float sup_tempo() {
	return nave_moto.w;
}
// quanto si spostano di lato i rivoli per ogni metro d'altezza, lungo l'asse orizzontale del muro
float sup_pende(vec3 asse) {
	return dot(nave_giu.xyz, asse) / max(-nave_giu.y, 0.2);
}
// velo d'acqua che piange dai muri, 0..1
float sup_velo(vec3 p, vec3 n, float px) {
	return nave_acqua.y > 0.0 ? nave_velo(p, n, nave_acqua.y, px).x : 0.0;
}
#endif
