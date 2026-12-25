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
	# gli interni (0.8.0): qui la mano resta sulla cosa ([member Interactable.mano_su]) finché la cosa si muove
	&"carta": [0.30, 0.86, &"tesa", &"foglio", 0.150],
	&"maniglia": [0.30, 0.42, &"tesa", &"uncino", 0.105],
	&"fischietto": [0.30, 0.60, &"tesa", &"pinza", 0.145],
	&"specchio": [0.32, 0.80, &"tesa", &"aperta", 0.150],
	&"fiocco": [0.32, 0.30, &"tesa", &"pinza", 0.145],
	&"telo": [0.40, 0.85, &"tesa", &"foglio", 0.150],
	&"paperella": [0.48, 1.50, &"tesa", &"pinza", 0.145],
	&"volantino": [0.34, 0.0, &"tesa", &"barra", 0.095],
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
var _passo_dura := 0.25
var _nascosto: Node3D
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
		var m := _verso * dt / _passo_dura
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
	if tipo == &"tessera" and not (p_ha(o as LettoreTessera)):
		tipo = &"tocca"
	var su := o.mano_su if is_instance_valid(o.mano_su) and o.mano_su.is_inside_tree() else null
	if su:
		punto = _presa_su(tipo, su, punto)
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
	_verso = piano.normalized() * minf(lontano, 1.6 if tipo == &"volantino" else 0.90)
	_passo_dura = maxf(0.25, _verso.length() / 2.6)
	_passo_t = _passo_dura if lontano > 0.03 else 0.0
	corpo.camera_corpo.china = clampf(-d.y - 0.52, 0.0, 0.95)
	if tipo == &"volantino":
		_volantino(o, su, id)
		return
	var avanti := piano.normalized() if piano.length() > 0.05 else p.get_aim_basis() * Vector3.FORWARD
	var dita_dir := (-n * 0.9 + avanti * 0.25 + Vector3.UP * 0.12).normalized()
	var dorso := Vector3.UP
	match tipo:
		&"paperella":
			dita_dir = (avanti * 0.62 - Vector3.UP * 0.80).normalized()
			dorso = Vector3.UP * 0.62 + avanti * 0.80
		&"fischietto":
			dita_dir = (avanti * 0.92 - Vector3.UP * 0.35).normalized()
			dorso = Vector3.UP
		&"carta", &"fiocco", &"telo":
			dita_dir = (avanti * 0.80 + Vector3.UP * 0.45).normalized()
			dorso = Vector3.UP * 0.5 - avanti * 0.4
		&"maniglia":
			dita_dir = (avanti * 0.94 - Vector3.UP * 0.15).normalized()
			dorso = Vector3.UP
		&"specchio":
			dita_dir = (avanti * 0.40 + Vector3.UP * 0.90).normalized()
			dorso = -avanti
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
	var segue: Node3D = su if su and tipo != &"telo" else o
	var ogg_l := segue.global_transform.affine_inverse() * punto
	var chi := segue.get_instance_id()
	var ultimo: Array[Vector3] = [punto]
	var meta := func() -> Transform3D:
		var viva := instance_from_id(chi) as Node3D
		if viva and viva.is_inside_tree():
			ultimo[0] = viva.global_transform * ogg_l
		var q := ultimo[0]
		return Transform3D(Corpo.base_mano(dita_dir, dorso), q - dita_dir * arretra)
	var parte := meta
	if tipo == &"specchio":
		parte = _passata(meta, avanti, {"k": 0.0})
	elif tipo == &"tessera":
		_tessera_in_mano(o as LettoreTessera)
		parte = func() -> Transform3D: return (meta.call() as Transform3D).translated(Vector3.UP * 0.08)
	g.vai(parte, dati[2], float(dati[0]) / k, false, Vector3(0.0, 0.03, 0.03))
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
	if tipo in [&"carta", &"maniglia", &"fischietto", &"specchio", &"fiocco", &"telo", &"paperella"]:
		await _interni(tipo, o, su, meta, avanti, id, float(dati[1]))
		return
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
	if _in_mano and tipo != &"tessera":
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
			t.origin.y += 0.08 - 0.15 * smoothstep(0.0, 1.0, float(giu["k"]))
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
	corpo.scala.lascia_volantino()
	corpo.mano(Corpo.SINISTRA).lascia(durata)
	if not corpo.mano(Corpo.DESTRA).libera():
		corpo.mano(Corpo.DESTRA).lascia(durata)
		corpo.lancia(Corpo.Lancia.AUTO)
	if is_instance_valid(_nascosto):
		_nascosto.visible = true
	_nascosto = null
	if _in_mano:
		var m := _in_mano
		_in_mano = null
		get_tree().create_timer(durata * 0.7, false).timeout.connect(func() -> void:
			if is_instance_valid(m):
				m.queue_free())
	finito.emit(_oggetto if is_instance_valid(_oggetto) else null)


# --- Gli interni ---------------------------------------------------------------------------------------------------------

func p_ha(l: LettoreTessera) -> bool:
	return l != null and corpo.player.has_method(&"has_item") and bool(corpo.player.call(&"has_item", l.oggetto))


## Dove la mano prende la cosa vera.
func _presa_su(tipo: StringName, su: Node3D, punto: Vector3) -> Vector3:
	var m := su as MeshInstance3D
	var bb := m.get_aabb() if m else AABB()
	match tipo:
		&"carta":
			# il bordo dalla parte della mano, a metà: la carta si vede tutta
			var destra := corpo.player.get_aim_basis().x
			var orlo := -0.085 * signf((su.global_basis.x).dot(destra))
			return su.global_transform * Vector3(bb.get_center().x + orlo, bb.position.y + bb.size.y * 0.55, bb.end.z)
		&"fiocco":
			# il capo del nastro che pende sotto il nodo, dalla parte di chi tira
			var verso := su.global_basis.inverse() * (corpo.player.get_eye_position() - su.global_position)
			verso = Vector3(verso.x, 0.0, verso.z).normalized()
			return su.global_transform * (bb.get_center() * Vector3(1, 0, 1) + verso * bb.size.z * 0.40 + Vector3.UP.cross(verso) * -0.10 + Vector3.UP * bb.size.y * 0.58)
		&"telo":
			# il bordo di sotto, dalla parte di chi guarda
			var da := su.global_basis.inverse() * (corpo.player.get_eye_position() - su.global_position)
			return su.global_transform * Vector3(clampf(da.x, bb.position.x, bb.end.x), bb.position.y + bb.size.y * 0.25, clampf(da.z, bb.position.z, bb.end.z))
		&"specchio":
			return punto
		&"maniglia":
			# la punta della leva, non la rosetta
			var c := bb.get_center()
			return su.global_transform * (bb.end * 0.35 + c * 0.65 if bb.size.length() > 0.02 else Vector3.ZERO)
	return su.global_transform * bb.get_center()


func _ancora(id: int) -> bool:
	return id == _id and in_corso


## Il palmo sul vetro appannato: un arco da sinistra a destra, il palmo sempre contro il vetro.
func _passata(meta: Callable, avanti: Vector3, giro: Dictionary) -> Callable:
	var lato := avanti.cross(Vector3.UP).normalized()
	return func() -> Transform3D:
		var x := lerpf(-0.44, 0.12, smoothstep(0.0, 1.0, float(giro["k"])))
		var t: Transform3D = meta.call()
		t.origin += lato * x + Vector3.UP * (0.07 - x * x * 0.45)
		t.basis = Basis(avanti, x * 0.9) * t.basis
		return t


func _interni(tipo: StringName, o: Interactable, su: Node3D, meta: Callable, avanti: Vector3, id: int, dopo: float) -> void:
	var g := corpo.mano(Corpo.SINISTRA)
	var chi := o.get_instance_id()
	match tipo:
		&"carta":
			# la striscia viene giù con la mano, che la lascia andare quando si stacca
			_fallo(chi)
			await _aspetta(dopo)
			if _ancora(id):
				g.posa(&"tesa")
				_chiudi(0.45)
			return
		&"maniglia":
			# due scosse: è chiusa. La mano resta lì un momento, poi si ritira
			_fallo(chi)
			await _aspetta(dopo)
			if not _ancora(id):
				return
			_chiudi(0.40)
			# un secondo dopo, da dentro, la girano: il corpo se ne accorge
			await _aspetta(1.45)
			if is_instance_valid(su) and su.is_inside_tree() and corpo.player.get_eye_position().distance_to(su.global_position) < 1.9:
				corpo.spavento(0.55, 3.0)
			return
		&"specchio":
			var giro := {"k": 0.0}
			_fallo(chi)
			corpo.bagnato = maxf(corpo.bagnato, 0.6)
			g.vai(_passata(meta, avanti, giro), &"aperta", 0.0)
			while float(giro["k"]) < 1.0:
				await get_tree().process_frame
				if not is_inside_tree():
					return
				if not _ancora(id):
					return
				giro["k"] = minf(1.0, float(giro["k"]) + get_process_delta_time() / dopo)
			_chiudi(0.45)
			return
		&"fiocco":
			# un capo del fiocco fra pollice e indice: tira verso di sé, e il telo viene via
			var tira := {"k": 0.0}
			g.vai(func() -> Transform3D:
				var t: Transform3D = meta.call()
				var q := smoothstep(0.0, 1.0, float(tira["k"]))
				t.origin += (-avanti * 0.20 - Vector3.UP * 0.12) * q
				return t, &"pinza", 0.0)
			var fatto := false
			while float(tira["k"]) < 1.0:
				await get_tree().process_frame
				if not is_inside_tree():
					return
				if not _ancora(id):
					return
				tira["k"] = minf(1.0, float(tira["k"]) + get_process_delta_time() / dopo)
				if not fatto and float(tira["k"]) > 0.45:
					fatto = true
					_fallo(chi)
			g.posa(&"tesa")
			await _aspetta(0.12)
			if _ancora(id):
				_chiudi(0.50)
			return
		&"telo":
			# il lembo fra le dita: si alza piano, si ferma a metà (che cosa c'è sotto?), e poi via tutto. Il telo lo muove
			# chi ha la scena: [signal contatto] arriva quando la mano lo prende, e da lì ci sono [param dopo] secondi
			var alza := {"k": 0.0}
			g.vai(func() -> Transform3D:
				var t: Transform3D = meta.call()
				var q := float(alza["k"])
				var su_ := 0.14 * smoothstep(0.0, 0.35, q) + 0.26 * smoothstep(0.62, 1.0, q)
				t.origin += Vector3.UP * su_ - avanti * (0.05 * smoothstep(0.0, 0.35, q) + 0.16 * smoothstep(0.62, 1.0, q))
				return t, &"foglio", 0.0)
			_fallo(chi)
			while float(alza["k"]) < 1.0:
				await get_tree().process_frame
				if not is_inside_tree():
					return
				if not _ancora(id):
					return
				alza["k"] = minf(1.0, float(alza["k"]) + get_process_delta_time() / dopo)
			g.posa(&"tesa")
			_chiudi(0.50)
			return
		&"fischietto":
			# si prende, si porta alla bocca (sotto il bordo dello schermo), si suona, si rimette al suo posto
			_afferra(su if su else o)
			if su:
				_nascosto = su
				su.visible = false
			g.vai(Transform3D(Corpo.base_mano(Vector3(0.55, 0.42, 0.72), Vector3(-0.55, 0.55, -0.25)), Vector3(-0.085, -0.20, -0.235)), &"pinza", 0.34, true, Vector3(0.0, 0.0, -0.05))
			corpo.camera_corpo.china = 0.0
			await g.arrivata
			if not _ancora(id):
				return
			_fallo(chi)
			await _aspetta(dopo)
			if not _ancora(id):
				return
			if is_instance_valid(su) and corpo.player.get_eye_position().distance_to(su.global_position) < 1.15:
				g.vai(meta, &"pinza", 0.36, false, Vector3(0.0, 0.02, 0.02))
				await g.arrivata
				if not _ancora(id):
					return
			if _in_mano:
				_in_mano.queue_free()
				_in_mano = null
			g.posa(&"tesa")
			_chiudi(0.40)
			return
		&"paperella":
			# si raccoglie, si guarda, si stringe una volta, e va in tasca
			_afferra(su if su else o)
			_fallo(chi)
			corpo.camera_corpo.china = 0.0
			# sul palmo, in piedi, che ti guarda
			g.vai(Transform3D(Corpo.base_mano(Vector3(0.30, 0.22, -0.92), Vector3(-0.30, -0.92, -0.10)), Vector3(-0.175, -0.215, -0.27)), &"riposo", 0.55, true, Vector3(0.0, 0.04, 0.0))
			if _in_mano and _in_mano.get_child_count() > 0:
				var papera := _in_mano.get_child(0) as Node3D
				var presa := papera.transform
				var seduta := Transform3D(Basis(Vector3.BACK, PI), Vector3(0.0, -0.030, -0.088))
				papera.create_tween().tween_method(func(q: float) -> void: papera.transform = presa.interpolate_with(seduta, q), 0.0, 1.0, 0.42)
			await _aspetta(0.80)
			if not _ancora(id):
				return
			corpo.suona(&"paperella", null, -8.0)
			if _in_mano:
				# la gomma cede fra le dita
				var gomma := _in_mano
				var tw := gomma.create_tween()
				tw.tween_method(func(q: float) -> void: _schiaccia(gomma, q), 0.0, 1.0, 0.09)
				tw.tween_method(func(q: float) -> void: _schiaccia(gomma, q), 1.0, 0.0, 0.22)
			await _aspetta(dopo - 0.80)
			if _ancora(id):
				_chiudi(0.45)


func _schiaccia(tieni: Node3D, k: float) -> void:
	for c in tieni.get_children():
		if c is MeshInstance3D:
			if not c.has_meta(&"larga"):
				c.set_meta(&"larga", c.transform.basis)
			(c as MeshInstance3D).transform.basis = (c.get_meta(&"larga") as Basis) * Basis.from_scale(Vector3(1.0 - 0.16 * k, 1.0 + 0.08 * k, 1.0 + 0.04 * k))


func _aspetta(quanto_: float) -> void:
	if quanto_ > 0.0:
		await get_tree().create_timer(quanto_, false).timeout


## La cosa succede adesso.
func _fallo(chi: int) -> void:
	var o := instance_from_id(chi) as Interactable
	if o and not o.is_queued_for_deletion():
		o.interact(corpo.player)
		contatto.emit(o)


## Due mani sul volantino vero: da qui le porta ManiScala, che le lascia quando la ruota si ferma.
func _volantino(o: Interactable, su: Node3D, id: int) -> void:
	var ruota: Node3D = su if su else o
	corpo.scala.su_volantino(ruota, float(ruota.get_meta(&"raggio", 0.17)), ruota.get_meta(&"asse", Vector3.BACK))
	var chi := o.get_instance_id()
	await corpo.mano(Corpo.SINISTRA).arrivata
	if not _ancora(id):
		return
	_toccato = true
	_id += 1
	in_corso = false
	corpo.camera_corpo.china = 0.0
	_fallo(chi)
	finito.emit(instance_from_id(chi) as Interactable)


## La keycard fra pollice e indice, prima di strisciarla.
func _tessera_in_mano(l: LettoreTessera) -> void:
	var tieni := Node3D.new()
	tieni.name = "InMano"
	var c := MeshInstance3D.new()
	c.name = "Tessera"
	var b := BoxMesh.new()
	b.size = Vector3(0.054, 0.0009, 0.0856)
	c.mesh = b
	var bianca := StandardMaterial3D.new()
	bianca.albedo_color = Color(0.9, 0.9, 0.88)
	bianca.roughness = 0.4
	c.material_override = LanceRig.materiale_vicino(bianca)
	tieni.add_child(c)
	var faccia := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.0856, 0.054)
	faccia.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tessera/texture/tessera_%s.png" % ("2" if l.oggetto != &"keycard" else "1"))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = 0.3
	faccia.material_override = LanceRig.materiale_vicino(m)
	faccia.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0.0, 0.0007, 0.0))
	c.add_child(faccia)
	for v: MeshInstance3D in [c, faccia]:
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Strati.metti(v, 2)
	c.transform = Transform3D(Basis.IDENTITY, Vector3(0.012, -0.034, -0.158))
	corpo.add_child(tieni)
	# (subito al suo posto: se no per un fotogramma sta negli occhi)
	tieni.transform = corpo.braccia[Corpo.SINISTRA].polso
	_in_mano = tieni


## L'oggetto preso resta in mano (una copia: quello vero lo toglie la sua logica) e se ne va con lei.
func _afferra(o: Node3D) -> void:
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
	# (subito al suo posto: se no per un fotogramma sta negli occhi)
	tieni.transform = corpo.braccia[Corpo.SINISTRA].polso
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
