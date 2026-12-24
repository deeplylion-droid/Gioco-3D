class_name GolaRapide
extends Node3D
## Quattro porte: nella gola ci sono quattro pozze larghe un metro. Aspirando si svuotano, la grata tossisce e lei non può più uscire
## di lì. Dietro di te l'agnellino riapre la prima; poi basta. Chiusa la quarta (o arrivati in fondo) cade il sole.

signal chiusa(nome: StringName)

const ORDINE: Array[StringName] = [&"S1", &"S2", &"S3", &"S4"]
const RIAPRE := 6.0

var zona: RapideGioco
var stato := {}            # nome -> &"piena", &"chiusa", &"torna"
var _riaperta := false
var _attesa := -1.0


func prepara(z: RapideGioco) -> void:
	zona = z
	for k in ORDINE:
		stato[k] = &"piena"
		var q := (z.vasche[k] as Node3D).position
		var fondo := -INF
		for d: Vector2 in [Vector2.ZERO, Vector2(0.34, 0.34), Vector2(-0.34, 0.34), Vector2(0.34, -0.34), Vector2(-0.34, -0.34), Vector2(0.34, 0), Vector2(-0.34, 0), Vector2(0, 0.34), Vector2(0, -0.34)]:
			fondo = maxf(fondo, z.guscio.a_terra(q.x + d.x, q.z + d.y, q.y + 0.5))
		q.y = fondo - 0.026
		var g := z.guscio.modello("griglia_scolo", q, 0.0)
		g.scale = Vector3(0.72, 0.25, 0.72)
		(z.vasche[k] as WaterTank).level_changed.connect(_livello.bind(k))


func chiuse() -> int:
	var n := 0
	for k in ORDINE:
		n += 1 if stato[k] == &"chiusa" else 0
	return n


func _livello(fill: float, k: StringName) -> void:
	var t: WaterTank = zona.vasche[k]
	var pelo := zona.guscio.get_node_or_null("Acqua_%s" % k) as Node3D
	if pelo:
		pelo.position.y = t.position.y + t.get_level()
		pelo.visible = fill > 0.03
	if fill <= 0.2 and stato[k] == &"piena":
		stato[k] = &"chiusa"
		var a: AcquaDiLei = zona.specchi[k]
		a.lascia()
		a.abilitata = false
		t.drain_time = 3.5
		t.leak_rate = 0.3
		zona.guscio.aggiorna_pozze(_attive())
		Audio.suona(&"vasca_svuotata", t, 0.0, 1.0)
		chiusa.emit(k)
		if k == &"S2" and stato[&"S1"] == &"chiusa" and not _riaperta:
			_riaperta = true
			_attesa = 2.5


func _attive() -> Dictionary:
	var out := {}
	for k in ORDINE:
		out[k] = 0.0 if stato[k] == &"chiusa" else 1.0
	return out


func _physics_process(delta: float) -> void:
	if _attesa <= 0.0:
		return
	_attesa -= delta
	if _attesa <= 0.0:
		# un cigolio alle spalle: l'acqua torna su
		var t: WaterTank = zona.vasche[&"S1"]
		Audio.suona(&"cancello_ruota", t, 0.0, 1.2)
		Audio.suona(&"passo_agnellino", t, -4.0, 1.3)
		t.leak_rate = 0.0
		stato[&"S1"] = &"torna"
		var tw := create_tween()
		tw.tween_property(t, ^"fill", 0.875, RIAPRE)
		tw.tween_callback(func() -> void:
			stato[&"S1"] = &"piena"
			(zona.specchi[&"S1"] as AcquaDiLei).abilitata = true
			zona.guscio.aggiorna_pozze(_attive()))


## Tutte chiuse (ripartenze dalla notte in poi).
func finita() -> void:
	for k in ORDINE:
		_riaperta = true
		(zona.vasche[k] as WaterTank).fill = 0.0
