class_name Montacarichi
extends Node3D
## Il montacarichi del deposito: dal canyon nord al muro ovest del magazzino, a due passi dal lettore. Si sale in otto
## secondi, piano, con la grata sotto i piedi, e parte da solo quando ci si sta sopra. All'inizio la cabina è in alto: la cala
## l'argano sulla passerella (ArganoMontacarichi), solo mentre lo si gira, [constant CHIAMATA] secondi in tutto. Se si molla resta
## a mezz'aria con le sue lampadine da festa accese, e ci resta anche se si muore.

signal parte
signal arrivato_su

## Il vano (x0, z0, x1, z1) e le due porte (z da, z a, altezza).
const VANO := [-20.3, 20.75, -18.6, 22.25]
const PORTA := [20.9, 22.1, 2.1]
const GIU := DepositoPremi.PIANO
const SU := 0.0
const FONDO := DepositoPremi.FONDO
const DURATA := 8.0
## Quanto bisogna girare l'argano (s): più di quanto lascia la prima conta di lei, così ci si nasconde almeno una volta.
const CHIAMATA := 11.0
const ALTA := 2.25

enum Stato { FERMO_GIU, SALE, FERMO_SU, SCENDE }

var stato := Stato.FERMO_SU
var _cabina: AnimatableBody3D
var _dentro: Area3D
var _t := 0.0
var _k := 1.0            # 0 giù, 1 su
var _porte: Array[AnimatableBody3D] = []
var _aperte := [0.0, 0.0]
var _motore: Node
## Vero se è salito col giocatore: solo allora in alto si apre.
var _portato := false
var _festa: OmniLight3D
var _lampadine: StandardMaterial3D


func _ready() -> void:
	add_to_group(&"persist")
	var ferro := Superfici.materiale("metallo_grezzo", "deposito")
	var giallo := Superfici.materiale("vernice_gialla", "deposito")
	var muro := DepositoPremi.pelle("lamiere_rivettate")
	var x0: float = VANO[0]
	var z0: float = VANO[1]
	var x1: float = VANO[2]
	var z1: float = VANO[3]
	var corpo := StaticBody3D.new()
	corpo.name = "Vano"
	add_child(corpo)
	const S := 0.08
	# il vano: nord, sud, est sotto il pavimento del magazzino, ovest sopra la porta di sotto, il cielo
	_box(corpo, Vector3(x0 - S, GIU, z0 - S), Vector3(-18.0, ALTA + 0.12, z0), muro)
	_box(corpo, Vector3(x0 - S, GIU, z1), Vector3(-18.0, ALTA + 0.12, z1 + S), muro)
	# (quello di fronte alla porta di sotto scende fino al fondo della fossa: con la cabina su restava una fessura di 14 cm)
	_box(corpo, Vector3(x1, FONDO, z0), Vector3(-18.3, -0.02, z1), muro)
	_box(corpo, Vector3(x1, -0.02, z0), Vector3(-17.98, 0.0, z1), ferro)
	_box(corpo, Vector3(x0 - S, GIU + float(PORTA[2]), z0), Vector3(x0, ALTA + 0.12, z1), muro)
	_box(corpo, Vector3(x0 - S, ALTA + 0.12, z0 - S), Vector3(-18.22, ALTA + 0.2, z1 + S), muro)
	for d in [[z0, PORTA[0]], [PORTA[1], z1]]:
		_box(corpo, Vector3(x0 - S, GIU, d[0]), Vector3(x0, GIU + float(PORTA[2]), d[1]), muro)
		_box(corpo, Vector3(-18.6, 0.0, d[0]), Vector3(-17.98, float(PORTA[2]), d[1]), muro)
	# (l'architrave è di due lastre: in mezzo sale il cancello)
	_box(corpo, Vector3(-18.6, float(PORTA[2]), z0), Vector3(-18.21, ALTA + 0.12, z1), muro)
	_box(corpo, Vector3(-18.09, float(PORTA[2]), z0), Vector3(-17.98, ALTA, z1), muro)
	# le cornici gialle, sotto e sopra
	for q in [[x0 - S - 0.03, x0 - S, GIU], [-17.98, -17.94, 0.0]]:
		for d in [[float(PORTA[0]) - 0.12, PORTA[0], 0.0, PORTA[2]], [PORTA[1], float(PORTA[1]) + 0.12, 0.0, PORTA[2]], [float(PORTA[0]) - 0.12, float(PORTA[1]) + 0.12, PORTA[2], float(PORTA[2]) + 0.12]]:
			_box(corpo, Vector3(q[0], q[2] + float(d[2]), d[0]), Vector3(q[1], q[2] + float(d[3]), d[1]), giallo, false)
	# le guide: due per la cabina, due per il cancello di sotto
	var xm := (x0 + x1) * 0.5
	for d in [[z0, z0 + 0.02], [z1 - 0.02, z1]]:
		_box(corpo, Vector3(xm - 0.04, FONDO, d[0]), Vector3(xm + 0.04, ALTA + 0.1, d[1]), ferro, false)
	for d in [[float(PORTA[0]) - 0.04, float(PORTA[0]) + 0.006], [float(PORTA[1]) - 0.006, float(PORTA[1]) + 0.04]]:
		_box(corpo, Vector3(x0 - S - 0.09, GIU, d[0]), Vector3(x0 - S - 0.03, GIU + float(PORTA[2]) * 2.0, d[1]), ferro, false)
	_cabina = AnimatableBody3D.new()
	_cabina.name = "Cabina"
	_cabina.set_meta(&"superficie", &"grata")
	_cabina.position = Vector3((x0 + x1) * 0.5, GIU, (z0 + z1) * 0.5)
	add_child(_cabina)
	var w := (x1 - x0) * 0.5 - 0.02
	var d2 := (z1 - z0) * 0.5 - 0.02
	# la grata: barre fitte e quattro traverse, si vede sotto
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var barra := BoxMesh.new()
	barra.size = Vector3(0.006, 0.03, d2 * 2.0)
	var n := int(w * 2.0 / 0.035)
	for i in n + 1:
		st.append_from(barra, 0, Transform3D(Basis.IDENTITY, Vector3(-w + i * w * 2.0 / n, -0.015, 0)))
	var trav := BoxMesh.new()
	trav.size = Vector3(w * 2.0, 0.05, 0.03)
	for i in 4:
		st.append_from(trav, 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.055, -d2 + 0.03 + i * (d2 * 2.0 - 0.06) / 3.0)))
	# il telaio: quattro montanti, i corrimano e la traversa in cima
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var m := BoxMesh.new()
			m.size = Vector3(0.05, 2.1, 0.05)
			st.append_from(m, 0, Transform3D(Basis.IDENTITY, Vector3(sx * (w - 0.03), 1.05, sz * (d2 - 0.03))))
	for sz in [-1.0, 1.0]:
		for y in [0.5, 1.0, 2.075]:
			var c := BoxMesh.new()
			c.size = Vector3(w * 2.0 - 0.06, 0.05 if y > 2.0 else 0.03, 0.05 if y > 2.0 else 0.03)
			st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0, y, sz * (d2 - 0.03))))
	var mi := MeshInstance3D.new()
	mi.name = "Grata"
	mi.mesh = st.commit()
	mi.material_override = Superfici.nudo("metallo_grezzo")
	_cabina.add_child(mi)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(w * 2.0, 0.08, d2 * 2.0)
	f.shape = b
	f.position.y = -0.04
	_cabina.add_child(f)
	_dentro = Area3D.new()
	_dentro.name = "Dentro"
	_dentro.collision_layer = 0
	_dentro.collision_mask = Layers.PLAYER
	var fa := CollisionShape3D.new()
	var ba := BoxShape3D.new()
	ba.size = Vector3(0.7, 1.6, 0.9)
	fa.shape = ba
	fa.position.y = 0.9
	_dentro.add_child(fa)
	_cabina.add_child(_dentro)
	# i due cancelli a sbarre, che scendono dall'alto
	for q in [[x0 - S - 0.06, GIU], [-18.15, 0.0]]:
		var a := AnimatableBody3D.new()
		a.name = "Cancello%d" % _porte.size()
		a.sync_to_physics = false
		add_child(a)
		a.position = Vector3(q[0], q[1], (z0 + z1) * 0.5)
		var sg := SurfaceTool.new()
		sg.begin(Mesh.PRIMITIVE_TRIANGLES)
		var largo: float = float(PORTA[1]) - float(PORTA[0])
		for i in 9:
			var s := BoxMesh.new()
			s.size = Vector3(0.022, float(PORTA[2]) - 0.02, 0.022)
			sg.append_from(s, 0, Transform3D(Basis.IDENTITY, Vector3(0, float(PORTA[2]) * 0.5, -largo * 0.5 + 0.02 + i * (largo - 0.04) / 8.0)))
		for y in [0.06, 0.75, 1.45, float(PORTA[2]) - 0.05]:
			var s := BoxMesh.new()
			s.size = Vector3(0.03, 0.05, largo - 0.01)
			sg.append_from(s, 0, Transform3D(Basis.IDENTITY, Vector3(0, y, 0)))
		var mg := MeshInstance3D.new()
		mg.mesh = sg.commit()
		mg.material_override = Superfici.nudo("metallo_grezzo")
		a.add_child(mg)
		var fg := CollisionShape3D.new()
		var bg := BoxShape3D.new()
		bg.size = Vector3(0.05, PORTA[2], largo)
		fg.shape = bg
		fg.position.y = float(PORTA[2]) * 0.5
		a.add_child(fg)
		_porte.append(a)
	_luci_da_festa(w, d2)
	_metti()


## Le lampadine attorno al cielo della cabina e lungo i montanti: si accendono quando si muove.
func _luci_da_festa(w: float, d2: float) -> void:
	_lampadine = StandardMaterial3D.new()
	_lampadine.resource_name = "lampadine_montacarichi"
	_lampadine.albedo_color = Color(0.20, 0.14, 0.08)
	_lampadine.emission_enabled = true
	_lampadine.emission = Color(1.0, 0.62, 0.26)
	_lampadine.emission_energy_multiplier = 0.0
	var s := SphereMesh.new()
	s.radius = 0.02
	s.height = 0.04
	s.radial_segments = 8
	s.rings = 4
	var posti: Array[Transform3D] = []
	for sx in [-1.0, 1.0]:
		for i in 9:
			posti.append(Transform3D(Basis.IDENTITY, Vector3(sx * (w - 0.03), 0.2 + 0.23 * i, 0) + Vector3(sx * 0.026, 0, -(d2 - 0.03))))
			posti.append(Transform3D(Basis.IDENTITY, Vector3(sx * (w - 0.03), 0.2 + 0.23 * i, 0) + Vector3(sx * 0.026, 0, d2 - 0.03)))
	for i in 8:
		for sz in [-1.0, 1.0]:
			posti.append(Transform3D(Basis.IDENTITY, Vector3(lerpf(-w + 0.12, w - 0.12, i / 7.0), 2.045, sz * (d2 - 0.03))))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s
	mm.instance_count = posti.size()
	for i in posti.size():
		mm.set_instance_transform(i, posti[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "LampadineFesta"
	mi.multimesh = mm
	mi.material_override = _lampadine
	mi.set_meta(&"trasformazioni", posti)
	_cabina.add_child(mi)
	_festa = OmniLight3D.new()
	_festa.name = "Festa"
	_festa.light_color = Color(1.0, 0.62, 0.30)
	_festa.omni_range = 5.0
	_festa.light_energy = 0.0
	_festa.visible = false
	_festa.position = Vector3(0, 1.7, 0)
	_festa.set_meta(&"risveglio_ignora", true)
	_cabina.add_child(_festa)


func _box(corpo: Node3D, lo: Vector3, hi: Vector3, m: Material, urto := true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Superfici.scatola(hi - lo)
	mi.material_override = m
	mi.position = (lo + hi) * 0.5
	mi.name = "Pezzo_%d" % corpo.get_child_count()
	corpo.add_child(mi)
	if urto:
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = hi - lo
		f.shape = b
		f.position = mi.position
		corpo.add_child(f)


func _metti() -> void:
	_cabina.position.y = lerpf(GIU, SU, smoothstep(0.0, 1.0, _k))
	for i in 2:
		# (aperto: il cancello sta nella parete sopra la porta, alto quanto basta per passare)
		_porte[i].position.y = (GIU if i == 0 else SU) + float(_aperte[i]) * (float(PORTA[2]) - 0.02)
		_porte[i].get_child(1).disabled = _aperte[i] > 0.6


func _physics_process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	var su_di_me := _dentro.overlaps_body(p)
	match stato:
		Stato.FERMO_GIU:
			_t = _t + delta if su_di_me and not GameState.is_dying else 0.0
			if _t > 0.7:
				_vai(Stato.SALE)
		Stato.SALE:
			if _aperte[0] <= 0.0:
				_k = minf(1.0, _k + delta / DURATA)
			if _k >= 1.0:
				_portato = true
				_vai(Stato.FERMO_SU)
				arrivato_su.emit()
		Stato.FERMO_SU:
			pass    # (lo cala l'argano)
		Stato.SCENDE:
			pass    # (scende solo in [method cala])
	var vuole := [1.0 if stato == Stato.FERMO_GIU else 0.0, 1.0 if stato == Stato.FERMO_SU and _portato else 0.0]
	for i in 2:
		_aperte[i] = move_toward(_aperte[i], vuole[i], delta / 0.9)
	var festa := 0.0 if stato == Stato.FERMO_SU else 0.75 + 0.25 * signf(sin(Engine.get_physics_frames() * 0.13))
	_lampadine.emission_energy_multiplier = 5.0 * festa
	_festa.light_energy = 1.8 * festa
	_festa.visible = festa > 0.0
	_metti()


func chiamabile() -> bool:
	return stato == Stato.FERMO_SU or stato == Stato.SCENDE


## Quanto manca (1 in alto, 0 arrivato).
func manca() -> float:
	return _k


## L'argano gira: la cabina scende di [param secondi] di manovella.
func cala(secondi: float) -> void:
	if not chiamabile():
		return
	if stato == Stato.FERMO_SU:
		_portato = false
		_vai(Stato.SCENDE)
	elif not is_instance_valid(_motore):
		_motore = Audio.suona(&"montacarichi_loop", _cabina, -6.0)
	if _aperte[1] > 0.0:
		return
	_k = maxf(0.0, _k - secondi / CHIAMATA)
	if _k <= 0.0:
		_vai(Stato.FERMO_GIU)
		_ricorda()


## L'argano è fermo: la cabina resta a mezz'aria.
func molla() -> void:
	if stato != Stato.SCENDE:
		return
	if is_instance_valid(_motore):
		_motore.call(&"stop")
	_motore = null
	Audio.suona(&"cancello_fine", _cabina.global_position, -8.0, 1.2)
	_ricorda()


## Morire non la riporta su: nell'istantanea del checkpoint si aggiorna solo lei.
func _ricorda() -> void:
	var cose: Variant = GameState.snapshot.get("objects")
	if cose is Dictionary:
		cose[GameState.persist_key(self)] = save_state()


func _vai(s: Stato) -> void:
	stato = s
	_t = 0.0
	var dove := _cabina.global_position
	match s:
		Stato.SALE, Stato.SCENDE:
			Audio.suona(&"cancello_ruota", dove, -4.0)
			_motore = Audio.suona(&"montacarichi_loop", _cabina, -6.0)
			parte.emit()
		_:
			if is_instance_valid(_motore):
				_motore.call(&"stop")
			_motore = null
			Audio.suona(&"cancello_fine", dove, -4.0)


func save_state() -> Dictionary:
	return {"su": stato == Stato.FERMO_SU and _portato, "k": 0.0 if stato in [Stato.SALE, Stato.FERMO_GIU] else _k}


func load_state(s: Dictionary) -> void:
	# (dov'era arrivata; in alto è aperta solo se ci si è già saliti)
	_portato = bool(s.get("su", false))
	_k = 1.0 if _portato else clampf(float(s.get("k", 1.0)), 0.0, 1.0)
	stato = Stato.FERMO_SU if _k >= 1.0 else (Stato.FERMO_GIU if _k <= 0.0 else Stato.SCENDE)
	_aperte = [1.0 if stato == Stato.FERMO_GIU else 0.0, 1.0 if _portato else 0.0]
	_metti()
