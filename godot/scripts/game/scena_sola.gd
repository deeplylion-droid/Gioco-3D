class_name ScenaSola
extends Node3D
## Quando crede di essere sola (jilly-mente, sezione 4). Chi sta zitto abbastanza a lungo la vede smettere di recitare:
## affiora cantando, di profilo, immersa fino alle spalle, e fa una cosa sua. Se fai rumore si ferma tutto,
## nasconde il giocattolo, ti guarda e fa il sorriso che stava provando; poi l'avviso normale. Se resti zitto fino in
## fondo se ne va da sola.
## La chiama la mente (ordine &"sola", mente_lei.gd). A mano, per gli scatti e F9: ScenaSola.crea(acqua, marker, &"io_e_te").
## I gesti sono di jilly-corpo (assets/lei/gesti.json): qui gli oggetti, i tempi e che cosa succede se la scopri.

signal finita(vista_tutta: bool)

const PAPERELLA := "res://assets/models/enigma_giocattoli/paperella.glb"
const ARANCIONE := Color(1.0, 0.36, 0.05)

var acqua: AcquaDiLei
var marker: Node3D
var id: StringName
var colta := false

var _t := 0.0
var _papera: Node3D
var _bambola: Node3D
var _bordo := Vector3.ZERO
var _fuori := Vector3.BACK
var _passo := 0
var _passi: Array = []        # [secondo, Callable]
var _durata := 14.0
var _tw := {}
var _tutta := false


## Falso (null) se adesso non può affiorare lì.
static func crea(a: AcquaDiLei, m: Node3D, quale: StringName, durata := 14.0) -> ScenaSola:
	var s := ScenaSola.new()
	s.acqua = a
	s.marker = m
	s.id = quale
	s._durata = durata
	a.add_child(s)
	if not s._comincia():
		s.free()
		return null
	return s


func _comincia() -> bool:
	var g := GameState.player
	_trova_il_bordo(g)
	var guarda := _bordo
	if not acqua.affiora(marker, guarda):
		return false
	acqua.canta_affiorata = true
	var lei := AcquaDiLei._lei
	lei.bambola = 1.0
	lei.pausa.inclinata = 0.0
	lei.segui_con_la_testa(0.9, 1.0)
	_guarda(_bordo - _fuori * 0.1)
	match id:
		&"io_e_te":
			_io_e_te()
		_:
			_il_sorriso()
	return true


## Il bordo dell'acqua più comodo: lei gli sta davanti e il giocatore la vede di profilo.
func _trova_il_bordo(g: Node3D) -> void:
	var c := marker.global_position
	var p := acqua.pelo_a(marker)
	var meglio := -INF
	for k in 16:
		var d := Vector3.BACK.rotated(Vector3.UP, TAU * k / 16.0)
		for m in range(8, 20):
			var q := c + d * (m * 0.2)
			var r := PhysicsRayQueryParameters3D.create(Vector3(q.x, p + 1.2, q.z), Vector3(q.x, p - 0.3, q.z), Layers.WORLD)
			var u := get_world_3d().direct_space_state.intersect_ray(r)
			if u.is_empty():
				continue
			if (u.position as Vector3).y > p + 0.6 or (u.position as Vector3).y < p - 0.05:
				break
			# (voti: a due metri e poco più, e di profilo: si vede l'occhio che si stringe, il petto lo copre l'acqua)
			var voto := -absf(m * 0.2 - 2.3) * 2.0
			if g:
				var a_te := ((g.global_position - c) * Vector3(1, 0, 1)).normalized()
				voto -= absf(rad_to_deg(d.angle_to(a_te)) - 78.0) / 40.0
			if voto > meglio:
				meglio = voto
				_bordo = u.position
				_fuori = d
			break
	if meglio == -INF:
		_bordo = c + _fuori * 2.3
		_bordo.y = p


func _guarda(q: Vector3) -> void:
	AcquaDiLei._lei.set_meta(&"guarda_qui", q)


## Prima affiora, poi comincia il gesto (AFFIORATA s dopo).
const AFFIORATA := 2.0


func _gesto(nome: StringName, passi: Dictionary) -> void:
	var lei := AcquaDiLei._lei
	_passi = [[AFFIORATA, func() -> void:
		lei.bambola = 0.0
		lei.gesto(nome, &"affacciata", 0.5)]]
	var segni := _segni_di(nome)
	for k: String in passi:
		_passi.append([AFFIORATA + float(segni.get(k, 0.0)), passi[k]])
	_passi.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	_durata = AFFIORATA + float(_gesti().get(String(nome), {}).get("durata", 14.0)) + 0.4


static var _tutti := {}


static func _gesti() -> Dictionary:
	if _tutti.is_empty():
		_tutti = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lei/gesti.json"))
	return _tutti


static func _segni_di(nome: StringName) -> Dictionary:
	return _gesti().get(String(nome), {}).get("segni", {})


## Si guarda nell'acqua e prova il sorriso dello spot: lo lascia andare, lo rifà, troppo; la terza volta viene da solo, e
## prova anche il saluto. Il viso lo muove la clip.
func _il_sorriso() -> void:
	_gesto(&"prova_sorriso", {})


## Una paperella con un filo arancione al collo, il colore del tuo giubbotto, e una bambolina di sé stessa che l'abbraccia.
## La paperella è nella sua mano destra, la bambolina nella sinistra: le segue finché non le lascia.
func _io_e_te() -> void:
	_papera = _fai_papera()
	acqua.add_child(_papera)
	_papera.visible = false
	_bambola = _fai_bambola()
	add_child(_bambola)
	_bambola.visible = false
	_gesto(&"io_e_te", {
		"paperella_su": func() -> void: _in_mano[_papera] = "mano.R"; _papera.visible = true,
		"bambolina_su": func() -> void: _in_mano[_bambola] = "mano.L"; _bambola.visible = true,
		"asciuga": func() -> void: _in_mano.erase(_bambola); _bambola.visible = false,
		"paperella_lascia": func() -> void: _in_mano.erase(_papera); _posa_la_papera(),
	})
	# (salgono con la mano, già da sott'acqua)
	_passi.append([AFFIORATA + 0.7, func() -> void: _in_mano[_papera] = "mano.R"; _papera.visible = true])
	_passi.append([AFFIORATA + 6.4, func() -> void: _in_mano[_bambola] = "mano.L"; _bambola.visible = true])
	_passi.append([AFFIORATA + 13.6, func() -> void: _in_mano.erase(_bambola); _bambola.visible = false])
	_passi.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])


var _in_mano := {}


func _segui_le_mani() -> void:
	if _in_mano.is_empty():
		return
	var lei := AcquaDiLei._lei
	var sk := acqua._scheletro()
	for n: Node3D in _in_mano:
		if not is_instance_valid(n):
			continue
		var i := sk.find_bone(_in_mano[n])
		var m := lei.global_transform * (lei.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(i))
		var dita := (m.basis.orthonormalized() * Vector3.UP).normalized()
		# (dentro il palmo, dritta: tocca il bordo coi piedi quando la mano la appoggia)
		var q := m.origin + dita * 0.09
		q.y = maxf(q.y - 0.09, _bordo.y if (q - _bordo).dot(_fuori) > -0.05 else acqua.pelo_a(marker) - 0.7)
		n.global_position = q
		n.global_basis = Basis.looking_at(lei.global_basis.z.cross(Vector3.UP) * (1.0 if n == _papera else -1.0), Vector3.UP, true)


func _posa_la_papera() -> void:
	var q := _papera.global_position
	var r := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.5, q + Vector3.DOWN * 0.6, Layers.WORLD)
	var u := get_world_3d().direct_space_state.intersect_ray(r)
	if u.is_empty() or absf((u.position as Vector3).y - _bordo.y) > 0.1:
		q = _bordo + _fuori * 0.12 + _fuori.cross(Vector3.UP) * 0.3
	else:
		q = u.position
	_muovi(_papera, q, 0.12)
	Audio.suona(&"gomma_tocca", q, -10.0)


## Un movimento per volta per ogni oggetto: quello nuovo ferma quello di prima.
func _tween(n: Node3D) -> Tween:
	if _tw.has(n) and _tw[n]:
		(_tw[n] as Tween).kill()
	_tw[n] = n.create_tween()
	return _tw[n]


func _muovi(n: Node3D, meta: Vector3, secondi: float) -> void:
	_tween(n).tween_property(n, ^"global_position", meta, secondi).set_trans(Tween.TRANS_SINE)


func _fai_papera() -> Node3D:
	var n := Node3D.new()
	n.name = "PaperellaColFilo"
	var m := (load(PAPERELLA) as PackedScene).instantiate() as Node3D
	n.add_child(m)
	for c in m.find_children("*", "CollisionObject3D", true, false):
		c.free()
	var s := 0.55
	m.scale = Vector3.ONE * s
	var b := AABB()
	for g: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var bb := g.transform * g.get_aabb()
		b = bb if b.size == Vector3.ZERO else b.merge(bb)
	m.position.y = -b.position.y * s
	var filo := MeshInstance3D.new()
	filo.name = "FiloArancione"
	var t := TorusMesh.new()
	var collo := b.size.x * s * 0.26
	t.inner_radius = collo
	t.outer_radius = collo + 0.007
	t.rings = 24
	t.ring_segments = 6
	filo.mesh = t
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ARANCIONE
	mat.roughness = 0.9
	filo.material_override = mat
	filo.position = Vector3(0, b.size.y * s * 0.56, b.size.z * s * 0.10)
	filo.rotation.x = 0.18
	n.add_child(filo)
	return n


func _fai_bambola() -> Node3D:
	var n := Node3D.new()
	n.name = "Bambolina"
	var m := (LeiOblo.MODELLO as PackedScene).instantiate() as Node3D
	m.scale = Vector3.ONE * 0.062
	n.add_child(m)
	for g: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return n


func _physics_process(delta: float) -> void:
	_t += delta
	if acqua.fase != AcquaDiLei.Fase.AFFIORA or not is_instance_valid(AcquaDiLei._lei):
		_chiudi()
		return
	_segui_le_mani()
	if colta:
		return
	while _passo < _passi.size() and _t >= float(_passi[_passo][0]):
		(_passi[_passo][1] as Callable).call()
		_passo += 1
	if _t >= _durata:
		finisci()


## Resta zitta fino in fondo: se ne va, e sul bordo resta la paperella.
func finisci() -> void:
	if colta:
		return
	colta = true
	_tutta = true
	finita.emit(true)
	acqua.immergi(1.8)


## L'hai vista. Si ferma tutto in 0,16 s; il giocattolo sparisce dietro la schiena; la pupilla è un punto. Ti guarda. Poi fa
## il sorriso che stava provando. Il canto si spegne, e torna sotto: da lì comincia l'avviso.
func ti_ha_visto() -> void:
	if colta:
		return
	if not is_instance_valid(AcquaDiLei._lei):
		return
	colta = true
	acqua.canta_affiorata = false
	var lei := AcquaDiLei._lei
	lei.volto.pupilla(0.55, 0.16)
	lei.volto.fermo = true
	lei.pausa.immobile = 0.9
	lei.bambola = 1.0
	# (il giocattolo sparisce dietro la schiena in un gesto solo)
	var nascosto := not lei.gesto(&"nasconde_dietro", &"affacciata", 0.05).is_empty() and _papera != null
	if nascosto:
		get_tree().create_timer(0.23, false).timeout.connect(func() -> void:
			_in_mano.clear()
			for n in [_papera, _bambola]:
				if n and is_instance_valid(n):
					n.visible = false)
	else:
		_in_mano.clear()
	for n in ([] if nascosto else [_papera, _bambola]):
		if n and is_instance_valid(n):
			_muovi(n, Vector3(marker.global_position.x, acqua.pelo_a(marker) - 0.6, marker.global_position.z), 0.22)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(lei):
			return
		if lei.has_meta(&"guarda_qui"):
			lei.remove_meta(&"guarda_qui")
		lei.pausa.adesso())
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void:
		if is_instance_valid(lei):
			lei.volto.sorriso(1.0, 1.1))
	tw.tween_interval(1.4)
	tw.tween_callback(func() -> void: acqua.immergi(0.5))
	finita.emit(false)


func _chiudi() -> void:
	var lei := AcquaDiLei._lei
	if is_instance_valid(lei):
		if lei.has_meta(&"guarda_qui"):
			lei.remove_meta(&"guarda_qui")
		if lei.volto:
			lei.volto.sorriso(0.0, 0.01)
			lei.volto.salti = Vector2(2.0, 4.0)
	# (la paperella resta sul bordo se la scena è finita bene: è figlia dello specchio, non mia)
	if _papera and is_instance_valid(_papera) and not _tutta:
		_papera.queue_free()
	queue_free()
