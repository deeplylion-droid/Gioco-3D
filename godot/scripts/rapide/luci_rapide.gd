class_name LuciRapide
extends RefCounted
## Le schede di luce delle rapide (RegiaLuce): il tramonto (classe L), la notte (N per tre secondi, poi B).

static func scheda(stato: StringName) -> SchedaLuce:
	var s := SchedaLuce.new()
	s.fuoco = 70.0
	s.fuoco_sfuma = 30.0
	match stato:
		&"viva":
			s.classe = SchedaLuce.Classe.L
			s.grado = &"tramonto"
			# il riempimento è il cielo dipinto: petrolio dall'alto, un'ombra calda dalla roccia
			s.alto = Color(0.105, 0.095, 0.125)
			s.basso = Color(0.115, 0.055, 0.024)
			s.energia = 0.85
			s.esposizione = 1.15
			s.contrasto = 1.12
			s.nebbia = 0.0022
		&"nera":
			s.classe = SchedaLuce.Classe.N
			s.grado = &"notte"
			s.alto = Color(0.012, 0.018, 0.028)
			s.basso = Color(0.004, 0.004, 0.006)
			s.energia = 0.4
			s.esposizione = 1.3
			s.nebbia = 0.004
		_:
			s.classe = SchedaLuce.Classe.B
			s.grado = &"notte"
			s.alto = Color(0.035, 0.055, 0.085)
			s.basso = Color(0.060, 0.018, 0.010)
			s.energia = 0.8
			s.esposizione = 1.35
			s.contrasto = 1.08
			s.nebbia = 0.007
	return s


static func zona() -> ZonaLuce:
	var z := ZonaLuce.new()
	z.name = "ZonaLuce_rapide"
	z.zona = &"rapide"
	z.priorita = 3
	z.scatole = [AABB(Vector3(0.4, -7.0, -10.6), Vector3(46.0, 17.0, 44.5))]
	for s in [&"viva", &"nera", &"morta"]:
		z.schede[s] = scheda(s)
	return z
