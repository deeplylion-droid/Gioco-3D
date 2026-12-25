class_name ContiScheda
## I conti sulle schede della luce (SchedaLuce): mischiarle, copiarle, leggerne i guadagni. Li usa RegiaLuce.


## Mette in [param s] la via di mezzo fra [param a] e [param b] ([param k] 0..1). L'esposizione si sfuma in diaframmi.
static func mischia(s: SchedaLuce, a: SchedaLuce, b: SchedaLuce, k: float) -> void:
	s.classe = b.classe if k > 0.5 else a.classe
	s.grado = b.grado if k > 0.5 else a.grado
	s.alto = a.alto.lerp(b.alto, k)
	s.basso = a.basso.lerp(b.basso, k)
	s.energia = lerpf(a.energia, b.energia, k)
	s.senza_nebbia = lerpf(a.senza_nebbia, b.senza_nebbia, k)
	s.esposizione = exp(lerpf(log(maxf(a.esposizione, 0.01)), log(maxf(b.esposizione, 0.01)), k))
	s.contrasto = lerpf(a.contrasto, b.contrasto, k)
	s.nebbia = lerpf(a.nebbia, b.nebbia, k)
	s.fuoco = lerpf(a.fuoco, b.fuoco, k)
	s.fuoco_sfuma = lerpf(a.fuoco_sfuma, b.fuoco_sfuma, k)
	s.chiave = lerpf(a.chiave, b.chiave, k)
	s.contro = lerpf(a.contro, b.contro, k)
	s.accento = lerpf(a.accento, b.accento, k)
	s.pratica = lerpf(a.pratica, b.pratica, k)


static func copia(s: SchedaLuce, da: SchedaLuce) -> void:
	mischia(s, da, da, 1.0)


## Il guadagno di un ruolo (&"chiave", &"contro", &"accento", &"pratica").
static func guadagno(s: SchedaLuce, ruolo: StringName) -> float:
	match ruolo:
		&"chiave":
			return s.chiave
		&"contro":
			return s.contro
		&"accento":
			return s.accento
		&"pratica":
			return s.pratica
	return 1.0


## Quanto è chiara, per sapere se si va verso il buio (la sfumata è più lenta).
static func peso(s: SchedaLuce) -> float:
	return s.esposizione * s.energia * (s.alto.get_luminance() + s.basso.get_luminance())
