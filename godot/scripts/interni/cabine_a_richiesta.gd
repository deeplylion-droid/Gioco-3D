class_name CabineARichiesta
extends Node3D
## Le cabine dietro la porta stagna del corridoio: il corridoio con la carta a conchiglie, le porte che seguono il mare, i due grandi
## che dormono con la foto sul comodino, la biancheria in fondo. È un vicolo facoltativo: si entra e si torna dalla porta stagna,
## che resta aperta.
## Sono dieci megabyte di modello, ventuno texture e quattro lampade che chi tira dritto non vede: si leggono in un thread quando si
## comincia a girare il volantino, si preparano nascoste, un passo per fotogramma, e la porta si apre quando ci sono. Prima di
## allora non pesano niente. Le lampade si accendono con loro, e si spengono quando chi gioca se n'è andato negli spogliatoi.

signal pronte

const SCENA := "res://assets/interni/cabine.gltf"
## La loro scatola, nello spazio degli interni.
const DOVE := AABB(Vector3(-1.95, -0.2, -13.15), Vector3(5.0, 2.7, 12.8))
## Oltre questa distanza dalla porta stagna (m) non si vedono: si spengono, luci e tutto.
const LONTANO := 9.0

enum Stato { VIA, IN_LETTURA, IN_COSTRUZIONE, CI_SONO }

var stato := Stato.VIA
var modello: Node3D
var porte: PorteMare
var _interni: Node3D
var _ambienti: Node3D
var _stoffa: StoffaInterni
var _t := 0.0


func prepara(interni: Node3D, ambienti: Node3D, stoffa: StoffaInterni) -> void:
	_interni = interni
	_ambienti = ambienti
	_stoffa = stoffa
	# (gli strumenti che vogliono tutto, come il giro delle camere e il controllo di posizionamento, le trovano subito)
	if Engine.has_meta(&"cabine_subito"):
		CodaSala.dopo(self, metti_subito)


func ci_sono() -> bool:
	return stato == Stato.CI_SONO


## Il volantino comincia a girare: si leggono.
func chiedi() -> void:
	if stato != Stato.VIA:
		return
	stato = Stato.IN_LETTURA
	if Game.stato_thread(SCENA) != ResourceLoader.THREAD_LOAD_IN_PROGRESS and Game.carica_in_thread(SCENA) != OK:
		metti_subito()


## Tutto adesso, in un colpo: una ripartenza con la porta aperta (a schermo nero) e le prove.
func metti_subito() -> void:
	if stato == Stato.CI_SONO or stato == Stato.IN_COSTRUZIONE:
		return
	stato = Stato.IN_COSTRUZIONE
	_entra((load(SCENA) as PackedScene).instantiate() as Node3D)
	for passo: Callable in _passi():
		passo.call()
	_finito()


func _process(delta: float) -> void:
	if stato == Stato.IN_LETTURA:
		match Game.stato_thread(SCENA):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				pass
			ResourceLoader.THREAD_LOAD_LOADED:
				_costruisci(ResourceLoader.load_threaded_get(SCENA) as PackedScene)
			_:
				metti_subito()
	elif stato == Stato.CI_SONO:
		_t -= delta
		if _t <= 0.0:
			_t = 0.4
			_guarda_se_servono()


func _costruisci(scena: PackedScene) -> void:
	if scena == null:
		stato = Stato.VIA
		metti_subito()
		return
	stato = Stato.IN_COSTRUZIONE
	var m := scena.instantiate() as Node3D
	m.visible = false
	await get_tree().process_frame
	if not is_inside_tree():
		m.free()
		return
	_entra(m)
	for passo: Callable in _passi():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		passo.call()
	# (una volta fuori vista, a porta ancora chiusa: le pipeline si compilano adesso)
	await RiscaldamentoShader.disegna_fuori_vista(m, get_viewport())
	if is_inside_tree():
		_finito()


func _entra(m: Node3D) -> void:
	modello = m
	modello.name = "Cabine"
	_ambienti.add_child(modello)


## I passi della costruzione, nell'ordine.
func _passi() -> Array[Callable]:
	return [
		func() -> void:
			MaterialiInterni.vesti_cabine(modello, _ambienti)
			KitInterni.applica(modello, _interni.global_position),
		func() -> void:
			KitInterni.facce(modello)
			_foto(),
		func() -> void:
			KitInterni.accendi_cabine(modello)
			_riflessi(),
		func() -> void:
			porte = PorteMare.new()
			porte.name = "PorteMare"
			_interni.add_child(porte)
			porte.prepara(modello)
			_stoffa.aggiungi_cabine(modello)
			var tocca := _interni.get_node_or_null(^"Tocca") as ToccaInterni
			if tocca:
				tocca.aggiungi_cabine(modello),
		func() -> void:
			UnificaMateriali.unifica(modello)
			for l in _interni.get_children():
				if l is LookInterni:
					(l as LookInterni).aggiungi_stanza(modello),
	]


func _finito() -> void:
	modello.visible = true
	stato = Stato.CI_SONO
	# (le porte che si erano già aperte in una partita salvata)
	GameState.ripristina(porte)
	pronte.emit()


## Chi se n'è andato non le vede più: niente disegni, luci e ombre finché non torna verso la porta.
func _guarda_se_servono() -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	var q := _interni.to_local(p.global_position)
	var vicino := DOVE.grow(0.3).has_point(q) or (q.z > -3.0 and q.distance_to(Vector3(0.0, q.y, -1.3)) < LONTANO)
	if modello.visible != vicino:
		modello.visible = vicino
	# (e chi è qui dentro non vede gli spogliatoi e lo stanzino, che stanno dietro i muri: si spengono loro, con le loro otto lampade)
	var qui := vicino and DOVE.has_point(q) and q.z < -2.4
	for nome in [^"Spogliatoi", ^"Stanzino"]:
		var s := _ambienti.get_node_or_null(nome) as Node3D
		if s and s.visible == qui:
			s.visible = not qui


## La Polaroid sul comodino dei due grandi, appoggiata alla lampada: si guarda e basta, non è fra le sedici da raccogliere.
func _foto() -> void:
	var f := (load("res://assets/models/polaroid/polaroid.glb") as PackedScene).instantiate() as Node3D
	f.name = "FotoComodino"
	modello.add_child(f)
	var mi := f.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mi.set_surface_override_material(0, PolaroidPhoto._front_material(1))
	if mi.mesh.get_surface_count() > 1:
		mi.set_surface_override_material(1, PolaroidPhoto._back_material())
	# in piedi sul piede della lampada, la schiena contro lo stelo (2,63; 10,025), girata verso chi entra
	var verso := Vector3(-1.0, 0.0, 0.45).normalized()
	var a := deg_to_rad(15.0)
	var su := Vector3.UP * cos(a) - verso * sin(a)
	var n := verso * cos(a) + Vector3.UP * sin(a)
	var base := Vector3(2.63, 0.552, -10.025) + verso * 0.040
	f.global_transform = modello.global_transform * Transform3D(Basis(n.cross(su), n, su), base + su * 0.0535)


func _riflessi() -> void:
	var s := ReflectionProbe.new()
	s.name = "RiflessiCabine"
	s.size = Vector3(1.7, 2.4, 12.5)
	s.box_projection = true
	s.interior = true
	s.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	modello.add_child(s)
	s.position = Vector3(-0.95, 1.2, -6.75)
