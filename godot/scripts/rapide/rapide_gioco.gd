class_name RapideGioco
extends Node3D
## Le rapide, il tramonto finto (build delle due ore): la zona intera, costruita dal codice in coordinate R. Dalla porta del
## pianerottolo L1 al balcone del pianerottolo T. Documento: docs/visione/reparti/rapide.md; scelte: consegne/rapide.md.
## Il sole scende solo se avanzi tu. Lei sta nell'acqua: fin dove la roccia è scura ci arriva (PiantaRapide.bagnato, lo
## stesso numero dello shader), dove è chiara no. Le scene (traghetto, notte, giro) stanno nei loro file.

signal pronta
## Il giocatore è arrivato a un punto della strada ([constant TAPPE]).
signal tappa(nome: StringName)

## Dove si va avanti: [nome, centro (R), raggio, quota del sole]. In ordine; una tappa vale anche per quelle prima.
const TAPPE := [
	[&"ingresso", Vector3(0.6, 0, 0), 1.6, 5.0], [&"pedana", Vector3(9.6, 0.6, 1.2), 2.6, 4.2], [&"passata_a", Vector3(19.3, -0.1, -1.7), 1.2, 3.2],
	[&"r5", Vector3(21.6, -0.2, -3.6), 1.3, 3.2], [&"bivio", Vector3(31.5, -0.5, -0.1), 1.9, 1.8], [&"meta", Vector3(35.0, 0.0, 9.0), 4.6, 1.3],
	[&"gola", Vector3(35.8, -0.9, 17.4), 1.7, 0.6], [&"gomito", Vector3(31.0, -1.8, 24.2), 1.7, 0.1], [&"fondo", Vector3(21.6, -2.7, 27.0), 1.8, 0.1]]
const SATURAZIONE := 1.48

var guscio: GuscioRapide
var sole: SoleFinto
## Nome della pozza -> AcquaDiLei (&"laguna_a", &"laguna_b", &"D1", &"D2", &"S1"...).
var specchi := {}
## Nome della pozza -> WaterTank (solo quelle della gola si svuotano).
var vasche := {}
var progresso := -1
var _env: Environment
var _in_acqua := 0.0
var _attesa := 4.0


func _ready() -> void:
	guscio = GuscioRapide.new()
	guscio.name = "Guscio"
	add_child(guscio)
	add_child(LuciRapide.zona())
	RegiaLuce.imposta_stato(&"rapide", &"viva", 0.0)
	guscio.prima_parte()
	_acque()
	await get_tree().physics_frame
	await get_tree().physics_frame
	guscio.seconda_parte()
	_specchi()
	sole = SoleFinto.new()
	sole.name = "Sole"
	sole.materiali = guscio.materiali_cielo()
	add_child(sole)
	pronta.emit()


# --- L'acqua -------------------------------------------------------------------------------------------------------

func _acque() -> void:
	# la laguna: due volumi da cui si beve e in cui si cammina a fatica
	for q in [["LagunaA", AABB(Vector3(11.7, -4.0, -6.8), Vector3(10.0, 3.05, 10.6))], ["LagunaB", AABB(Vector3(21.7, -5.2, -6.8), Vector3(11.0, 4.05, 9.0))]]:
		var v := WaterVolume.new()
		v.name = q[0]
		v.velocita_guado = 1.9
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[1].size
		f.shape = b
		f.position = q[1].get_center()
		v.add_child(f)
		add_child(v)
	var trasparente := StandardMaterial3D.new()
	trasparente.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trasparente.albedo_color = Color(0, 0, 0, 0)
	var p := PiantaRapide.pozze()
	for k in p:
		var q: Dictionary = p[k]
		var t := WaterTank.new()
		t.name = "Pozza%s" % k
		t.build_walls = false
		t.water_material = trasparente
		var fondo := 0.70 if q["quadrata"] else 2.2
		t.inner_size = Vector3(q["semi"].x * 2.0, fondo + 0.1, q["semi"].y * 2.0)
		t.fill = fondo / (fondo + 0.1)
		t.capacity_liters = 2.0 if q["quadrata"] else 60.0
		t.min_fill = 0.0 if q["quadrata"] else 0.9
		t.wave_amplitude = 0.0
		t.position = q["centro"] - Vector3.UP * fondo
		add_child(t)
		vasche[k] = t


func _specchi() -> void:
	# la laguna: un punto su ogni gradino degli scogli, con la mano rivolta alla cima
	var l: Dictionary = PiantaRapide.dati()["laguna"]
	_specchio(&"laguna_a", float(l["a"]), _uscite_scogli(["R1", "R2", "R3", "R4", "R5"], float(l["a"])), [])
	_specchio(&"laguna_b", float(l["b"]), _uscite_scogli(["F0"], float(l["b"])), [])
	var p := PiantaRapide.pozze()
	for k in p:
		var q: Dictionary = p[k]
		var punti: Array[Transform3D] = []
		var n := 1 if q["quadrata"] else 9
		for i in n:
			var a := TAU * i / n
			var d := Vector3(cos(a), 0, sin(a))
			if q["quadrata"]:
				# verso la strada: il punto della gola più vicino
				d = _verso_la_strada(q["centro"])
			var bordo: Vector3 = q["centro"] + Vector3(d.x * (q["semi"].x + 0.06), 0, d.z * (q["semi"].y + 0.06))
			bordo.y = maxf(guscio.a_terra(bordo.x + d.x * 0.12, bordo.z + d.z * 0.12, bordo.y + 1.2), q["centro"].y)
			punti.append(Transform3D(Basis.looking_at(-d, Vector3.UP), bordo))
		_specchio(k, q["centro"].y, punti, [vasche[k]])


func _verso_la_strada(c: Vector3) -> Vector3:
	var s := PiantaRapide.strada("GOLA")
	var meglio := Vector3.RIGHT
	var dm := INF
	for i in s.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(c, s[i], s[i + 1])
		var v := Vector3(q.x - c.x, 0, q.z - c.z)
		if v.length() > 0.05 and v.length() < dm:
			dm = v.length()
			meglio = v
	return (Vector3(signf(meglio.x), 0, 0) if absf(meglio.x) > absf(meglio.z) else Vector3(0, 0, signf(meglio.z)))


## Sul fianco di ogni scoglio, sei punti attorno: dove c'è roccia sotto la riga del sale (la cerca un raggio).
func _uscite_scogli(nomi: Array, pelo: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for s in ["CUBO", "ALTA"]:
		for q in PiantaRapide.dati()[s]:
			if q["n"] not in nomi:
				continue
			for i in 7:
				var a := TAU * i / 7.0
				var d := Vector3(cos(a), 0, sin(a))
				for r: float in [0.05, 0.2, 0.35, 0.5]:
					var c := Vector3(q["p"][0], 0, q["p"][1]) + d * (float(q["r"]) + r)
					var y := guscio.a_terra(c.x, c.z, 1.4)
					if y > pelo - 0.35 and y < pelo + 0.42:
						out.append(Transform3D(Basis.looking_at(d, Vector3.UP), Vector3(c.x, maxf(y, pelo + 0.02), c.z)))
						break
	return out


func _specchio(nome: StringName, pelo: float, punti: Array[Transform3D], acque: Array) -> void:
	var a := AcquaDiLei.new()
	a.name = "Lei_%s" % nome
	a.modo = AcquaDiLei.Modo.MANO
	a.portata_mano = float(PiantaRapide.dati()["PRESA"])
	a.zona_raggio = 7.0
	a.zona_dislivello = 4.0
	a.chiave_zona = StringName("rapide_%s" % nome)
	add_child(a)
	a.pelo = global_position.y + pelo
	var lista: Array[Node3D] = []
	for i in punti.size():
		var m := Marker3D.new()
		m.name = "Uscita%d" % i
		a.add_child(m)
		m.transform = punti[i]
		lista.append(m)
	a.punti_uscita = lista
	var vs: Array[Node3D] = []
	vs.assign(acque)
	a.acque = vs
	specchi[nome] = a


# --- Ogni passo -----------------------------------------------------------------------------------------------------

## I piedi del giocatore in coordinate R (o INF).
func piedi() -> Vector3:
	var p := GameState.player
	return to_local(p.global_position) if p and is_instance_valid(p) else Vector3.INF


func _physics_process(delta: float) -> void:
	if sole == null:
		return
	var p := piedi()
	if p == Vector3.INF or not AABB(Vector3(-1, -7, -11), Vector3(48, 17, 46)).has_point(p):
		return
	_avanza(p)
	_mente(p, delta)
	_scrivi_lei()


func _avanza(p: Vector3) -> void:
	for i in range(TAPPE.size() - 1, progresso, -1):
		var t: Array = TAPPE[i]
		if Vector2(p.x - t[1].x, p.z - t[1].z).length() < t[2] and absf(p.y - t[1].y) < 1.6:
			progresso = i
			sole.scendi_a(t[3])
			tappa.emit(t[0])
			return


## La mappa per il cervello di lei (Lei, jilly_mente): finché non c'è, qui il minimo. Il rumore (SensoDiLei) e l'acqua la
## chiamano allo specchio più vicino; prende solo chi sta sulla roccia scura.
func _mente(p: Vector3, delta: float) -> void:
	var g := GameState.player
	var scuro := PiantaRapide.bagnato(p, _pozze_piene()) and p.x > 11.4
	var dentro := g.is_in_water(0.1)
	_in_acqua = _in_acqua + delta if dentro else 0.0
	for k in specchi:
		(specchi[k] as AcquaDiLei).letale = scuro
	if GameState.is_dying:
		return
	_attesa -= delta * (2.5 if dentro else 1.0 if scuro else 0.25)
	if SensoDiLei.udito() >= SensoDiLei.VIENE and scuro:
		_attesa -= delta * 3.0
	if _attesa <= 0.0:
		var a := specchio_vicino(p)
		if a and a.chiama():
			_attesa = randf_range(9.0, 14.0)
		else:
			_attesa = 1.0


func _pozze_piene() -> Dictionary:
	var out := {}
	var p := PiantaRapide.pozze()
	for k in p:
		if not p[k]["quadrata"] or (vasche[k] as WaterTank).fill > 0.2:
			out[k] = p[k]
	return out


## Lo specchio da cui può arrivare a chi sta in [param p] (o null: qui non ci arriva).
func specchio_vicino(p: Vector3, entro := 3.0) -> AcquaDiLei:
	var meglio: AcquaDiLei = null
	var dm := entro
	for k in specchi:
		var a: AcquaDiLei = specchi[k]
		if vasche.has(k) and PiantaRapide.pozze()[k]["quadrata"] and (vasche[k] as WaterTank).fill <= 0.2:
			continue
		for m in a.punti_uscita:
			var d := Vector2(m.position.x - p.x, m.position.z - p.z).length()
			if d < dm:
				dm = d
				meglio = a
	return meglio


## La luce di lei negli shader dell'acqua e della roccia.
func _scrivi_lei() -> void:
	var a := AcquaDiLei.chi_la_usa()
	var dove := Vector3(0, -90, 0)
	var k := 0.0
	var quiete := 0.0
	if a and a in specchi.values() and AcquaDiLei._luce and AcquaDiLei._luce.visible:
		dove = to_local(AcquaDiLei._luce.global_position)
		k = AcquaDiLei._luce.light_energy / AcquaDiLei.LUCE_SOTTO
		quiete = 1.0 if a.fase in [AcquaDiLei.Fase.SPEGNE, AcquaDiLei.Fase.SILENZIO] else 0.0
	for m in [guscio.m_acqua, guscio.m_roccia]:
		m.set_shader_parameter(&"lei", dove)
		m.set_shader_parameter(&"lei_luce", k)
	guscio.m_acqua.set_shader_parameter(&"mosso", quiete)


# --- Il colore del tramonto ------------------------------------------------------------------------------------------

## L'AgX spegne gli arancioni. Finché non c'è il grado «tramonto» della post-camera, qui la saturazione sale.
func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or sole == null:
		return
	var env := cam.environment if cam.environment else cam.get_world_3d().environment
	if env == null:
		return
	var dentro := RegiaLuce.zona == &"rapide"
	if not dentro and _env == null:
		return
	var base := float(Grafica.valore("saturazione"))
	var k := (1.0 - 0.6 * sole.notte) if dentro else 0.0
	var ora := move_toward(env.adjustment_saturation, base * lerpf(1.0, SATURAZIONE, k), delta * 1.2)
	env.adjustment_saturation = ora
	_env = env if dentro or not is_equal_approx(ora, base) else null


func _exit_tree() -> void:
	RegiaLuce.imposta_stato(&"rapide", &"")
	if _env:
		_env.adjustment_saturation = float(Grafica.valore("saturazione"))
