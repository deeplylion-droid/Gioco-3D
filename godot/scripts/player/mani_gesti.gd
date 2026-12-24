class_name GestiMani
extends Node
## I gesti: la mano va all'oggetto, lo tocca, e solo allora succede la cosa (Interactable.interact).
## Interactor chiama [method esegui]; se torna falso l'interazione resta quella di prima, subito.
## La logica degli oggetti, i salvataggi e i test che chiamano interact() non cambiano.

## Indietro: false = le cose si prendono col pensiero, come nella 0.6.1.
static var attivi := true
## Nei test automatici i gesti sono spenti (premere E deve agire subito), tranne in quelli dei gesti.
static var forza_nei_test := false

## Per tipo: secondi fino al contatto, secondi dopo, dita prima, dita al contatto, quanto il polso sta indietro dalle dita.
const TIPI := {
	&"terra": [0.35, 0.50, &"tesa", &"pinza", 0.145],
	&"prendi": [0.25, 0.42, &"tesa", &"pinza", 0.145],
	&"stacca": [0.25, 0.45, &"tesa", &"foglio", 0.150],
	&"cassetto": [0.25, 0.85, &"tesa", &"uncino", 0.125],
	&"rotella": [0.16, 0.14, &"pinza", &"pinza", 0.140],
	&"tessera": [0.55, 0.50, &"pinza", &"pinza", 0.150],
	&"maniglione": [0.35, 0.75, &"tesa", &"barra", 0.095],
	&"lastra": [0.45, 0.70, &"foglio", &"aperta", 0.155],
	&"tocca": [0.24, 0.30, &"tesa", &"appoggio", 0.165],
}

signal contatto(oggetto: Interactable)
signal finito(oggetto: Interactable)

var corpo: Corpo
var in_corso := false
var _id := 0
var _toccato := false
var _oggetto: Interactable
var _in_mano: Node3D
var _verso := Vector3.ZERO
var _passo_t := 0.0
var _volte: Array[float] = []


func _init(c: Corpo = null) -> void:
	corpo = c


## Che gesto vuole un oggetto: il suo campo «gesto», o quello del suo tipo.
static func tipo_di(o: Interactable, normale: Vector3) -> StringName:
	if o.gesto != &"":
		return o.gesto
	if o is CassettoSchedario:
		return &"cassetto"
	if o is LettoreTessera:
		return &"tessera"
	if o is PortaManiglione:
		return &"maniglione"
	if o is Negatoscopio:
		return &"lastra"
	if o is PackPickup:
		return &"prendi"
	if o is Collectible:
		return &"terra" if normale.y > 0.6 else &"stacca"
	if o is Pickup:
		return &"terra" if normale.y > 0.6 else &"prendi"
	return &"tocca"


func esegui(o: Interactable, punto: Vector3, normale: Vector3) -> bool:
	if not attivi or not Corpo.attivo or corpo.player == null or (Game.is_automated() and not forza_nei_test):
		return false
	if o.gesto == &"nessuno":
		return false
	if in_corso:
		# il gesto di prima non ha ancora toccato: E un'altra volta non fa niente
		return true
	var g := corpo.mano(Corpo.SINISTRA)
	if not g.libera() and corpo._ozio_fase < 0.0:
		return false
	corpo._ozio_fase = -1.0
	_fai(o, punto, normale.normalized() if normale.length() > 0.1 else Vector3.UP)
	return true


## S, il getto o un colpo interrompono fino al contatto. Dopo, la cosa è fatta.
func interrompi() -> void:
	if in_corso and not _toccato:
		_chiudi(0.25)


func _physics_process(dt: float) -> void:
	if not in_corso:
		return
	var p := corpo.player
	if not _toccato and (not p.input_enabled or Input.is_action_pressed(&"move_back") or Input.is_action_pressed(&"spray") \
			or not is_instance_valid(_oggetto) or _oggetto.is_queued_for_deletion()):
		interrompi()
		return
	if _passo_t > 0.0:
		# mezzo passo verso la cosa, mai attraverso i muri
		_passo_t -= dt
		var m := _verso * dt / 0.25
		if not p.test_move(p.global_transform, m):
			p.global_position += m


func _svelto() -> float:
	var ora := Time.get_ticks_msec() * 0.001
	_volte = _volte.filter(func(t: float) -> bool: return ora - t < 60.0)
	_volte.append(ora)
	var k := 1.0
	# alla terza volta in un minuto dura la metà; con lei fuori dall'acqua è tutto più svelto
	if _volte.size() >= 3:
		k = 2.0
	elif corpo.paura > 0.5:
		k = 1.6
	return k


func _fai(o: Interactable, punto: Vector3, n: Vector3) -> void:
	_id += 1
	var id := _id
	var tipo := tipo_di(o, n)
	var dati: Array = TIPI.get(tipo, TIPI[&"tocca"])
	var k := _svelto()
	in_corso = true
	_toccato = false
	_oggetto = o
	var p := corpo.player
	var g := corpo.mano(Corpo.SINISTRA)
	var occhi := p.get_eye_position()
	var d := punto - occhi
	var piano := Vector3(d.x, 0.0, d.z)
	# prima il passo (o il ginocchio), poi la mano: il braccio arriva a poco più di mezzo metro
	var lontano := maxf(0.0, piano.length() - 0.50)
	_verso = piano.normalized() * minf(lontano, 0.90)
	_passo_t = 0.25 if lontano > 0.03 else 0.0
	corpo.camera_corpo.china = clampf(-d.y - 0.52, 0.0, 0.95)
	var avanti := piano.normalized() if piano.length() > 0.05 else p.get_aim_basis() * Vector3.FORWARD
	var dita_dir := (-n * 0.9 + avanti * 0.25 + Vector3.UP * 0.12).normalized()
	var dorso := Vector3.UP
	match tipo:
		&"terra", &"prendi" when n.y > 0.6:
			dita_dir = (avanti * 0.62 - Vector3.UP * 0.80).normalized()
			dorso = (Vector3.UP * 0.62 + avanti * 0.80)
		&"stacca", &"lastra", &"tocca":
			dita_dir = (-n * 0.45 + Vector3.UP * 0.85).normalized() if absf(n.y) < 0.6 else (avanti * 0.8 - Vector3.UP * 0.55).normalized()
			dorso = n + Vector3.UP * 0.3
		&"cassetto":
			dita_dir = (-n * 0.95 - Vector3.UP * 0.25).normalized()
			dorso = Vector3.UP
		&"maniglione":
			dita_dir = (-n * 0.8 + Vector3.UP * 0.35).normalized()
			dorso = Vector3.UP + n * 0.4
	# (la sinistra arriva dal suo lato)
	dita_dir = (dita_dir + p.get_aim_basis().x * 0.18).normalized()
	var arretra: float = dati[4]
	var ogg_l := o.global_transform.affine_inverse() * punto
	var chi := o.get_instance_id()
	var ultimo: Array[Vector3] = [punto]
	var meta := func() -> Transform3D:
		var viva := instance_from_id(chi) as Node3D
		if viva and viva.is_inside_tree():
			ultimo[0] = viva.global_transform * ogg_l
		var q := ultimo[0]
		return Transform3D(Corpo.base_mano(dita_dir, dorso), q - dita_dir * arretra)
	g.vai(meta, dati[2], float(dati[0]) / k, false, Vector3(0.0, 0.03, 0.03))
	if tipo == &"maniglione":
		var lato := n.cross(Vector3.UP).normalized() * 0.30
		corpo.lancia(Corpo.Lancia.APPESA)
		corpo.mano(Corpo.DESTRA).vai(func() -> Transform3D: return Transform3D(Corpo.base_mano((dita_dir - p.get_aim_basis().x * 0.36).normalized(), dorso), punto + (lato if lato.dot(p.get_aim_basis().x) > 0.0 else -lato) - dita_dir * arretra), &"tesa", float(dati[0]) / k)
	await g.arrivata
	if id != _id or not in_corso:
		return
	# --- il contatto
	_toccato = true
	g.posa(dati[3])
	if tipo == &"maniglione":
		corpo.mano(Corpo.DESTRA).posa(&"barra")
	var foto := o is PolaroidPhoto and FotoInMano.attiva
	if tipo in [&"terra", &"prendi", &"stacca"] and not foto:
		_afferra(o)
	if is_instance_valid(o) and not o.is_queued_for_deletion():
		var cass := o as CassettoSchedario
		o.interact(p)
		contatto.emit(o)
		if foto:
			# da qui la mano è della foto
			_id += 1
			in_corso = false
			corpo.camera_corpo.china = 0.0
			finito.emit(null)
			return
		if cass and cass.aperto:
			_tira_cassetto(cass, g, dita_dir, arretra)
	if o is PackPickup or tipo == &"zaino":
		_zaino(g)
		return
	var dopo := float(dati[1]) / k
	if _in_mano:
		# se la porta via: verso di sé e giù
		corpo.camera_corpo.china = 0.0
		var fine := Transform3D(Corpo.base_mano(Vector3(0.35, 0.30, -0.9), Vector3(-0.5, 0.8, 0.3)), Vector3(-0.16, -0.24, -0.30))
		g.vai(fine, &"foglio" if tipo == &"stacca" else &"pinza", dopo * 0.6, true, Vector3(0.0, 0.03, 0.0))
		await get_tree().create_timer(dopo * 0.75, false).timeout
	elif tipo == &"tessera":
		var giu := {"k": 0.0}
		g.vai(func() -> Transform3D:
			giu["k"] = minf(float(giu["k"]) + get_process_delta_time() / 0.28, 1.0)
			var t: Transform3D = meta.call()
			t.origin.y -= 0.13 * smoothstep(0.0, 1.0, float(giu["k"]))
			return t, &"pinza", 0.05)
		await get_tree().create_timer(dopo, false).timeout
	else:
		await get_tree().create_timer(dopo, false).timeout
	if id == _id and in_corso:
		_chiudi(0.40 / k)


## Lo zaino addosso: la sinistra infila lo spallaccio, il peso arriva (la vista scende di 5 cm e torna), la fibbia, e due
## strette a vuoto al grilletto. I comandi ci sono sempre.
func _zaino(g: GuidaMano) -> void:
	var id := _id
	if _in_mano:
		_in_mano.queue_free()
		_in_mano = null
	corpo.camera_corpo.china = 0.0
	g.vai(Transform3D(Corpo.base_mano(Vector3(0.10, 0.85, 0.50), Vector3(-0.9, 0.2, -0.2)), Vector3(-0.155, -0.20, -0.215)), &"uncino", 0.45, true, Vector3(0.0, -0.03, -0.06))
	await g.arrivata
	corpo.suona(&"zaino_spallaccio", null, -4.0)
	corpo.camera_corpo.china = 0.05
	corpo._onda.colpo(Vector3(0.4, 0.0, 1.0))
	await get_tree().create_timer(0.22, false).timeout
	corpo.camera_corpo.china = 0.0
	await get_tree().create_timer(0.35, false).timeout
	corpo.suona(&"zaino_fibbia", null, -4.0)
	if id == _id:
		_chiudi(0.5)
	corpo.lancia(Corpo.Lancia.RIPOSO)
	await get_tree().create_timer(0.75, false).timeout
	corpo.stringi_grilletto()
	await get_tree().create_timer(0.27, false).timeout
	corpo.stringi_grilletto()
	await get_tree().create_timer(0.8, false).timeout
	corpo.lancia(Corpo.Lancia.AUTO)


func _chiudi(durata: float) -> void:
	_id += 1
	in_corso = false
	_passo_t = 0.0
	corpo.camera_corpo.china = 0.0
	corpo.mano(Corpo.SINISTRA).lascia(durata)
	if not corpo.mano(Corpo.DESTRA).libera():
		corpo.mano(Corpo.DESTRA).lascia(durata)
		corpo.lancia(Corpo.Lancia.AUTO)
	if _in_mano:
		var m := _in_mano
		_in_mano = null
		get_tree().create_timer(durata * 0.7, false).timeout.connect(func() -> void:
			if is_instance_valid(m):
				m.queue_free())
	finito.emit(_oggetto if is_instance_valid(_oggetto) else null)


## L'oggetto preso resta in mano (una copia: quello vero lo toglie la sua logica) e se ne va con lei.
func _afferra(o: Interactable) -> void:
	var fonte: Node = o.get(&"remove_node") if &"remove_node" in o and o.get(&"remove_node") else o
	if not (fonte is Node3D):
		return
	var polso := corpo.global_transform * corpo.braccia[Corpo.SINISTRA].polso
	var tieni := Node3D.new()
	tieni.name = "InMano"
	var n := 0
	for q in fonte.find_children("*", "MeshInstance3D", true, false) + ([fonte] if fonte is MeshInstance3D else []):
		var mi := q as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null or (mi.global_basis * mi.get_aabb().size).length() > 0.75:
			continue
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh
		c.material_override = LanceRig.materiale_vicino(mi.material_override) if mi.material_override else null
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k)
			if m:
				c.set_surface_override_material(k, LanceRig.materiale_vicino(m))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Strati.metti(c, 2)
		tieni.add_child(c)
		c.transform = polso.affine_inverse() * mi.global_transform
		n += 1
	if n == 0:
		tieni.free()
		return
	corpo.add_child(tieni)
	_in_mano = tieni


func _process(_dt: float) -> void:
	if _in_mano:
		_in_mano.transform = corpo.braccia[Corpo.SINISTRA].polso


## Due strappi: si ferma a metà, poi esce tutto insieme.
func _tira_cassetto(c: CassettoSchedario, g: GuidaMano, dita_dir: Vector3, arretra: float) -> void:
	var f := c._frontale
	var fine := c.corsa
	f.position.z = 0.0
	var tw := c.create_tween()
	tw.tween_property(f, ^"position:z", fine * 0.42, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.22)
	tw.tween_property(f, ^"position:z", fine, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var man := Vector3(0.0, c.maniglia_y, 0.02)
	var b := Corpo.base_mano(dita_dir, Vector3.UP)
	var chi := f.get_instance_id()
	var ultimo: Array[Vector3] = [f.global_transform * man]
	g.vai(func() -> Transform3D:
		var viva := instance_from_id(chi) as Node3D
		if viva and viva.is_inside_tree():
			ultimo[0] = viva.global_transform * man
		return Transform3D(b, ultimo[0] - dita_dir * arretra), &"uncino", 0.0)
