class_name EventiQuinte
extends Node3D
## I sei punti del Regista nelle quinte: cose piccole che succedono quasi mai, una per volta. Il se e il quando li decide lui.
## In platea solo prima dello spettacolo e dopo che il sipario si è aperto: mai mentre conta la regola dell'ombra.

var show: QuinteShow
var _lampada: OmniLight3D
var _bulbo: StandardMaterial3D


## Tutto in coordinate del mondo (il nodo sta a -ORIGINE, come i camerini).
func prepara(q: QuinteShow) -> void:
	show = q
	var l := q.camerini.lampada_costumi
	_lampada = l[0]
	_bulbo = l[1]
	# qualcuno sposta una gruccia, in mezzo ai costumi
	_punto(&"camerini_gruccia", &"suono", 2, Vector3(-37.2, 1.9, 46.9), 2.0, 9.0).partito.connect(
			func() -> void: _suona("attaccapanni", Vector3(-37.2, 1.9, 46.9), -7.0, 0.92))
	# dietro la terza porta bassa, un colpo di tosse piccolo
	_punto(&"camerini_tosse", &"suono", 2, Vector3(-24.5, 0.7, 43.9), 2.0, 9.0).partito.connect(
			func() -> void: _suona("tosse", Vector3(-24.5, 0.7, 43.9), -13.0, 1.2))
	# la lampadina dei costumi esita e torna: la luce non manca mai del tutto
	_punto(&"camerini_esita", &"luce", 1, _lampada.global_position, 1.0, 8.0).partito.connect(_esita)
	# una nota sola, in fondo al corridoio, quando le lampadine si sono spente dietro di te
	var nota := _punto(&"camerini_nota", &"suono", 1, Vector3(-19.5, 1.4, 42.4), 5.0, 20.0)
	nota.sguardo = PuntoRegista.Sguardo.FUORI_VISTA
	nota.partito.connect(func() -> void: _suona("nota_carillon", Vector3(-19.5, 1.4, 42.4), -9.0, 0.75))
	# la lamiera del tuono, sul fondo del palco, si muove con la nave
	var lamiera := _punto(&"teatro_lamiera", &"suono", 2, Vector3(-57.5, 2.2, 23.6), 5.0, 24.0)
	lamiera.condizione = _platea_quieta
	lamiera.partito.connect(func() -> void: _suona("lamiera_tuono", Vector3(-57.5, 2.2, 23.6), -14.0, 0.8))
	# una nota bassa dalla fossa, come uno strumento rimasto giù
	var fossa := _punto(&"teatro_fossa", &"suono", 1, Vector3(-51.5, -0.6, 29.0), 3.0, 14.0)
	fossa.condizione = _platea_quieta
	fossa.partito.connect(func() -> void: _suona("nota_carillon", Vector3(-51.5, -0.6, 29.0), -12.0, 0.5))


func _punto(id: StringName, famiglia: StringName, forza: int, dove: Vector3, vicino: float, lontano: float) -> PuntoRegista:
	var p := PuntoRegista.crea(id, famiglia, forza)
	p.vicino = vicino
	p.lontano = lontano
	add_child(p)
	p.global_position = dove
	return p


func _suona(nome: String, dove: Vector3, db: float, tono: float) -> void:
	SuoniShow.suona(self, nome, dove, db, tono)


func _platea_quieta() -> bool:
	return show.stato_recita != 1 and (show.stato_recita == 0 or show.sipario.fase == SiparioBagnato.Fase.FINITO)


func _esita() -> void:
	var piena := _lampada.light_energy
	var viva := _bulbo.emission_energy_multiplier
	var t := create_tween()
	for v: float in [0.45, 0.9, 0.35, 0.35, 0.8, 1.0]:
		t.tween_method(func(k: float) -> void:
			_lampada.light_energy = piena * k
			_bulbo.emission_energy_multiplier = viva * k, v, v, 0.01)
		t.tween_interval(0.13 + 0.12 * v)
