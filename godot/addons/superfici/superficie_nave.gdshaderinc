// I tre agganci della nave viva per le superfici. Finche' i globali di Nave non ci sono stanno fermi qui; la squadra atmosfera
// li riempie (velo, giu', tempo) e la squadra luce accende i fili di lei, senza toccare superficie.gdshaderinc.
#ifndef SUPERFICIE_NAVE_INC
#define SUPERFICIE_NAVE_INC
// il tempo della nave (nave_moto.w)
float sup_tempo() {
	return TIME;
}
// quanto pendono i rivoli: spostamento di lato per metro di discesa (da nave_giu)
float sup_pende(vec3 lungo_muro) {
	return 0.0;
}
// velo d'acqua che piange dai muri, 0..1 (atmosfera: velo())
float sup_velo(vec3 p, vec3 n) {
	return 0.0;
}
// la luce di lei: xyz dove, w quanto. E' l'UNICA cosa che accende i fili: con w = 0 restano carne scura.
vec4 sup_lei() {
	return vec4(0.0);
}
#endif
