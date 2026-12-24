class_name ScenaSola
extends Node3D
## Quando crede di essere sola (jilly-mente, sezione 4). Chi sta zitto abbastanza a lungo la vede smettere di recitare:
## affiora cantando, di tre quarti da dietro, immersa fino alle spalle, e fa una cosa sua. Se fai rumore si ferma tutto,
## nasconde il giocattolo, ti guarda e fa il sorriso che stava provando; poi l'avviso normale. Se resti zitto fino in
## fondo se ne va da sola.
## La chiama la mente (ordine &"sola", mente_lei.gd). A mano, per gli scatti e F9: ScenaSola.crea(acqua, marker, &"io_e_te").
## Le clip vere sono di jilly-corpo; finché mancano la posa è «affacciata», con testa, palpebra e pupilla.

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
	if not acqua.affiora(marker, guarda, 0.72, _clip(), 2.2):
		return false
	acqua.canta_affiorata = true
	var lei := AcquaDiLei._lei
	lei.bambola = 1.0
	lei.pausa.inclinata = 0.0
	lei.segui_con_la_testa(0.9, 1.0)
	_guarda(_bordo + Vector3.DOWN * 0.25 - _fuori * 0.7)
	match id:
		&"io_e_te":
			_io_e_te()
		_:
			_il_sorriso()
	return true


func _clip() -> String:
	return "inseguimento/" + {&"il_sorriso": "prova_sorriso", &"io_e_te": "io_e_te", &"la_nota": "prova_nota", &"la_nanna": "nanna"}.get(id, "affiora")


## Il bordo dell'acqua più comodo: lei gli sta davanti e il giocatore la vede di tre quarti da dietro.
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
			# (voti: a due metri e poco più, e girata di circa 130 gradi rispetto a te)
			var voto := -absf(m * 0.2 - 2.3) * 2.0
			if g:
				var a_te := ((g.global_position - c) * Vector3(1, 0, 1)).normalized()
				voto -= absf(rad_to_deg(d.angle_to(a_te)) - 125.0) / 40.0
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


## Si guarda nell'acqua e prova il sorriso dello spot: lo lascia andare, lo rifà, troppo; la terza volta viene da solo.
func _il_sorriso() -> void:
	var v := AcquaDiLei._lei.volto
	v.salti = Vector2(1.0, 2.0)
	_passi = [
		[3.2, func() -> void: v.sorriso(0.55, 0.9)],
		[5.0, func() -> void: v.sorriso(0.0, 0.25)],
		[6.4, func() -> void: v.sorriso(1.0, 0.4); v.pupilla(0.8, 0.4)],
		[7.6, func() -> void: v.sorriso(0.0, 0.6); v.pupilla(1.2, 0.6)],
		[9.0, func() -> void: v.palpebra_lenta()],
		[11.4, func() -> void: v.sorriso(0.8, 1.6); AcquaDiLei._lei.pausa.inclinata = 1.0; AcquaDiLei._lei.pausa.adesso()],
	]


## Una paperella con un filo arancione al collo, il colore del tuo giubbotto, e una bambolina di sé stessa che l'abbraccia.
func _io_e_te() -> void:
	_papera = _fai_papera()
	acqua.add_child(_papera)
	_papera.global_position = _bordo - _fuori * 0.05 + _fuori.cross(Vector3.UP) * 0.38
	_papera.global_basis = Basis.looking_at(_fuori.cross(Vector3.UP), Vector3.UP, true)
	_bambola = _fai_bambola()
	add_child(_bambola)
	var acq := Vector3(_bordo.x, acqua.pelo_a(marker), _bordo.z) - _fuori * 0.42
	_bambola.global_position = acq + Vector3.DOWN * 0.5
	_bambola.global_basis = Basis.looking_at(_fuori, Vector3.UP, true)
	_guarda(_papera.global_position + Vector3.UP * 0.15)
	var lato := -_fuori.cross(Vector3.UP)
	var a := _papera.global_position
	_passi = [
		[3.0, func() -> void: _salta(a + lato * 0.13)],
		[3.7, func() -> void: _salta(a + lato * 0.26)],
		[4.4, func() -> void: _salta(a + lato * 0.38)],
		[6.0, func() -> void: _muovi(_bambola, acq + Vector3.UP * 0.02, 1.6)],
		[8.2, func() -> void: _muovi(_bambola, acq + _fuori * 0.24 + Vector3.UP * 0.06, 1.0); AcquaDiLei._lei.pausa.inclinata = 1.0],
		[9.2, func() -> void: AcquaDiLei._lei.volto.palpebra_lenta()],
		[11.6, func() -> void: _insieme(a + lato * 0.38, acq)],
		[14.6, func() -> void: _torna(a, acq)],
		[16.4, func() -> void: _guarda(_papera.global_position + Vector3.UP * 0.1); AcquaDiLei._lei.volto.sorriso(0.6, 1.0)],
	]


func _salta(meta: Vector3) -> void:
	var da := _papera.global_position
	var tw := _tween(_papera)
	tw.tween_method(func(k: float) -> void:
		_papera.global_position = da.lerp(meta, k) + Vector3.UP * 0.055 * sin(PI * k), 0.0, 1.0, 0.34)
	tw.tween_callback(func() -> void: Audio.suona(&"gomma_tocca", meta, -14.0))
	_guarda(meta + Vector3.UP * 0.12)


## Un movimento per volta per ogni oggetto: quello nuovo ferma quello di prima.
func _tween(n: Node3D) -> Tween:
	if _tw.has(n) and _tw[n]:
		(_tw[n] as Tween).kill()
	_tw[n] = n.create_tween()
	return _tw[n]


func _muovi(n: Node3D, meta: Vector3, secondi: float) -> void:
	_tween(n).tween_property(n, ^"global_position", meta, secondi).set_trans(Tween.TRANS_SINE)


## Vanno sotto insieme.
func _insieme(a: Vector3, acq: Vector3) -> void:
	var giu := acq + Vector3.DOWN * 0.55
	var tw := _tween(_papera)
	tw.tween_property(_papera, ^"global_position", (a + acq) * 0.5 + Vector3.UP * 0.05, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_papera, ^"global_position", giu + _fuori * 0.16, 1.1).set_trans(Tween.TRANS_SINE)
	var tb := _tween(_bambola)
	tb.tween_interval(0.5)
	tb.tween_property(_bambola, ^"global_position", giu, 1.2).set_trans(Tween.TRANS_SINE)
	_guarda(acq + Vector3.DOWN * 0.2)


## La rimette sul bordo, bagnata.
func _torna(a: Vector3, acq: Vector3) -> void:
	var tw := _tween(_papera)
	tw.tween_property(_papera, ^"global_position", acq + Vector3.UP * 0.12, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_papera, ^"global_position", a, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: Audio.suona(&"gomma_tocca", a, -12.0))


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
	if acqua.fase != AcquaDiLei.Fase.AFFIORA:
		_chiudi()
		return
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
	colta = true
	acqua.canta_affiorata = false
	var lei := AcquaDiLei._lei
	lei.volto.pupilla(0.55, 0.16)
	lei.volto.fermo = true
	lei.pausa.immobile = 0.9
	for n in [_papera, _bambola]:
		if n and is_instance_valid(n):
			_muovi(n, Vector3(marker.global_position.x, acqua.pelo_a(marker) - 0.6, marker.global_position.z), 0.22)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		if lei.has_meta(&"guarda_qui"):
			lei.remove_meta(&"guarda_qui")
		lei.pausa.adesso())
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void: lei.volto.sorriso(1.0, 1.1))
	tw.tween_interval(1.4)
	tw.tween_callback(func() -> void: acqua.immergi(0.5))
	finita.emit(false)


func _chiudi() -> void:
	var lei := AcquaDiLei._lei
	if lei and is_instance_valid(lei):
		if lei.has_meta(&"guarda_qui"):
			lei.remove_meta(&"guarda_qui")
		if lei.volto:
			lei.volto.sorriso(0.0, 0.01)
			lei.volto.salti = Vector2(2.0, 4.0)
	# (la paperella resta sul bordo se la scena è finita bene: è figlia dello specchio, non mia)
	if _papera and is_instance_valid(_papera) and not _tutta:
		_papera.queue_free()
	queue_free()
