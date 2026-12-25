// Passi di luce: dove lei è passata l'acqua è rimasta viva, e a ogni passo si apre un anello rosa che muore in poco più di
// un secondo. Usa le gocce dell'addon dell'acqua (WaterManager.add_drop_ring): con la forza oltre 2 la goccia è un passo
// nell'acqua viva (PassiDiLuce). Va incluso dopo water_common.gdshaderinc, e vuole le globali lei_rosa e lei_battito.
// In una superficie bagnata:  EMISSION += passi_di_luce(wp.xz) * bagnato;
global uniform vec3 lei_rosa;

vec3 passi_di_luce(vec2 p) {
	float luce = 0.0;
	for (int i = 0; i < 24; i++) {
		// (niente salti nel ciclo: su qualche scheda video costano il driver; le gocce che non contano valgono zero)
		vec4 d = texelFetch(water_drops_tex, ivec2(i, 0), 0);
		float eta = water_time - d.z;
		float vale = float(i < water_drop_count) * step(2.0, d.w) * step(0.0, eta) * step(eta, 1.3);
		float r = length(p - d.xy);
		float raggio = 0.05 + max(eta, 0.0) * 0.42;
		float muore = clamp(1.0 - eta / 1.3, 0.0, 1.0);
		float a = (r - raggio) / 0.035;
		float anello = exp(-min(a * a, 60.0));
		float dentro = (1.0 - smoothstep(0.0, raggio, r)) * 0.35;
		luce += vale * (anello + dentro) * muore * muore * (d.w - 2.0);
	}
	return lei_rosa * min(luce, 2.5);
}
