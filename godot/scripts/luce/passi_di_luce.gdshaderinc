// Passi di luce: dove lei è passata l'acqua è rimasta viva, e a ogni passo si apre un anello rosa che muore in poco più di
// un secondo. Usa le gocce dell'addon dell'acqua (WaterManager.add_drop_ring): con la forza oltre 2 la goccia è un passo
// nell'acqua viva (PassiDiLuce). Va incluso dopo water_common.gdshaderinc, e vuole le globali lei_rosa e lei_battito.
// In una superficie bagnata:  EMISSION += passi_di_luce(wp.xz) * bagnato;
global uniform vec3 lei_rosa;

vec3 passi_di_luce(vec2 p) {
	float luce = 0.0;
	for (int i = 0; i < 24; i++) {     // (niente continue ne' break: DECISIONI)
		if (i < water_drop_count) {
			vec4 d = texelFetch(water_drops_tex, ivec2(i, 0), 0);
			float eta = water_time - d.z;
			float r = length(p - d.xy);
			float raggio = 0.05 + eta * 0.42;
			if (d.w >= 2.0 && eta >= 0.0 && eta <= 1.3 && r <= raggio + 0.12) {
				float muore = 1.0 - eta / 1.3;
				float anello = exp(-(((r - raggio) / 0.035) * ((r - raggio) / 0.035)));
				float dentro = smoothstep(raggio, 0.0, r) * 0.35;
				luce += (anello + dentro) * muore * muore * (d.w - 2.0);
			}
		}
	}
	return lei_rosa * min(luce, 2.5);
}
