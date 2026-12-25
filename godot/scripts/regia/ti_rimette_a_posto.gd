class_name TiRimetteAPosto
extends Node3D
## Il risveglio dopo che ti ha preso: qualcuno ti ha riportato qui. Sta nel livello finché non si riparte di nuovo.
## - una scia di bava va dall'acqua più vicina fin dove comincia l'asciutto; da lì solo impronte piccole, fino a te; le
##   prime hanno ancora la sua luce addosso;
## - apri gli occhi da terra, con la mano davanti alla faccia e il cerotto nuovo ([method alzati]);
## - i piedini che scappano via, dietro.
## Senza acqua entro [constant LONTANO] m (o con un muro in mezzo) restano solo le impronte, dalla parte più libera.
## Chi cade nella torre: impronte e basta. Tutto si prepara a occhi chiusi, prima che [method DeathSequence.fade_in] apra.

const GUANTO := "res://assets/models/zaino/guanto/guanto_destro.glb"
const IMPRONTE := ["res://assets/storia_disegni/impronta_sx.png", "res://assets/storia_disegni/impronta_dx.png"]
const IMPRONTE_ORM := ["res://assets/storia_disegni/impronta_sx_orm.png", "res://assets/storia_disegni/impronta_dx_orm.png"]
const IMPRONTE_LUCE := ["res://assets/regia/impronta_sx_luce.png", "res://assets/regia/impronta_dx_luce.png"]
const IMPRONTA := Vector3(0.085, 0.10, 0.19)
const PASSO := 0.27
const LONTANO := 12.0
const ROSA := Color(1.0, 0.16, 0.55)
## Da terra: quanto è alto l'occhio, quanto è piegata la testa.
const OCCHIO := 0.27
const PIEGA := 1.02
const SGUARDO := -17.0
## La mano davanti agli occhi (da scatti_risveglio.gd): di lato, su, avanti; quanto il dorso guarda in su e verso di te;
## da che parte viene il braccio.
const DOVE_MANO := Vector3(0.045, 0.145, 0.215)
## Appena sveglio si mette a fuoco la mano: il campo è più stretto di così, poi torna il suo.
const CAMPO := 0.76
## La mano vera, rispetto alla camera piegata: dov'è il polso, dove vanno le dita, dove guarda il dorso.
const MANO_POLSO := Vector3(0.055, -0.105, -0.315)
const MANO_DITA := Vector3(-0.20, 0.86, -0.42)
const MANO_DORSO := Vector3(0.10, 0.40, 0.92)
const DORSO := Vector2(0.55, 0.80)
const BRACCIO := Vector3(0.95, 0.15, 0.20)
const ASSE_BRACCIO := Vector3(0.0, -0.63, 0.78)
## Le impronte sono decal: non devono stamparsi sul guanto.
const STRATO_MANO := 1 << 8   # (il 16 è dello squalo)

static var _corrente: TiRimetteAPosto

var giocatore: Player
## Da dove arrivano le impronte (verso orizzontale dal giocatore) e i punti, dal più lontano al più vicino.
var verso := Vector3.FORWARD
var acqua := Vector3.INF
var strada := PackedVector3Array()
var finito := false
var _mano: Node3D
var _luce: OmniLight3D
var _tw: Tween


## Prepara tutto intorno a [param p], che è appena stato messo al checkpoint. [param da_lei] falso per chi è caduto.
static func prepara(p: Player, da_lei := true) -> TiRimetteAPosto:
	if is_instance_valid(_corrente):
		_corrente.queue_free()
	var t := TiRimetteAPosto.new()
	t.name = "TiRimetteAPosto"
	t.giocatore = p
	p.get_parent().add_child(t)
	t.global_transform = Transform3D.IDENTITY
	_corrente = t
	t._trova_strada(da_lei)
	t._lascia_tracce(da_lei)
	return t


# --- La strada da cui sei arrivato -----------------------------------------------------------

func _trova_strada(da_lei: bool) -> void:
	var qui := giocatore.global_position
	if da_lei:
		acqua = _acqua_vicina(qui)
	if acqua != Vector3.INF:
		verso = acqua - qui
	else:
		# la direzione più libera, meglio alle spalle: da dove si veniva
		var meglio := -1.0
		var dietro := Basis(Vector3.UP, giocatore.yaw) * Vector3.BACK
		for i in 16:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
			var libero := minf(_libero(qui, d, 5.0), 5.0) + 0.6 * d.dot(dietro)
			if libero > meglio:
				meglio = libero
				verso = d
	verso.y = 0.0
	verso = verso.normalized() if verso.length() > 0.01 else Vector3.FORWARD


## Il punto d'acqua più vicino che si raggiunge a piedi (bordo della vasca compreso), o INF.
func _acqua_vicina(qui: Vector3) -> Vector3:
	var spazio := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var palla := SphereShape3D.new()
	palla.radius = LONTANO
	q.shape = palla
	q.transform.origin = qui
	q.collision_mask = Layers.WATER_VOLUMES
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var meglio := Vector3.INF
	for r in spazio.intersect_shape(q, 32):
		var a := r.collider as Node3D
		if a == null or a.is_in_group(&"zona_bagnata"):
			continue
		for f in a.get_children():
			var cs := f as CollisionShape3D
			if cs == null or cs.shape == null or cs.disabled:
				continue
			var s := cs.global_transform * cs.shape.get_debug_mesh().get_aabb()
			var p := qui.clamp(s.position, s.end)
			p.y = s.end.y
			var d := Vector2(p.x - qui.x, p.z - qui.z).length()
			if d < 1.2 or d > LONTANO or absf(p.y - qui.y) > 1.6:
				continue
			if meglio != Vector3.INF and d >= Vector2(meglio.x - qui.x, meglio.z - qui.z).length():
				continue
			# (il muretto della vasca, appena prima dell'acqua, va bene; un muro vero no)
			if _libero(qui, (p - qui) * Vector3(1, 0, 1), d) > d - 1.0:
				meglio = p
	return meglio


## Quanti metri liberi da [param da] verso [param dir], a due altezze.
func _libero(da: Vector3, dir: Vector3, lungo: float) -> float:
	var spazio := get_world_3d().direct_space_state
	var d := dir.normalized()
	var minimo := lungo
	for h in [0.35, 1.0]:
		var q := PhysicsRayQueryParameters3D.create(da + Vector3.UP * h, da + Vector3.UP * h + d * lungo, Layers.WORLD)
		q.exclude = [giocatore.get_rid()]
		var u := spazio.intersect_ray(q)
		if not u.is_empty():
			minimo = minf(minimo, (u.position - q.from).length())
	return minimo


## Il pavimento sotto [param p], o INF se non c'è (o è un gradino troppo alto).
func _pavimento(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.8, Layers.WORLD)
	q.exclude = [giocatore.get_rid()]
	var u := get_world_3d().direct_space_state.intersect_ray(q)
	return u.position if not u.is_empty() and (u.normal as Vector3).y > 0.75 else Vector3.INF


# --- Le tracce -------------------------------------------------------------------------------

func _lascia_tracce(da_lei: bool) -> void:
	var qui := giocatore.global_position
	var lungo := 4.2
	if acqua != Vector3.INF:
		lungo = Vector2(acqua.x - qui.x, acqua.z - qui.z).length()
	else:
		lungo = clampf(_libero(qui, verso, 4.6) - 0.3, 0.8, 4.2)
	# l'asciutto comincia a due terzi della strada, mai a meno di 1,6 m da te
	var asciutto := lungo
	if acqua != Vector3.INF:
		asciutto = clampf(lungo * 0.62, minf(1.6, lungo), 4.4)
		if lungo - asciutto > 0.5:
			var b := BavaRosa.new()
			var punti := PackedVector3Array()
			var n := maxi(3, int((lungo - asciutto) / 0.4))
			var lato := verso.cross(Vector3.UP)
			for i in n + 1:
				var k := float(i) / n
				var d := lerpf(lungo, asciutto - 0.15, k)
				punti.append(qui + verso * d + lato * sin(k * 4.0 + 0.7) * 0.13 * (1.0 - k * 0.5))
			b.punti = punti
			b.larghezza = 0.36
			b.passo_luci = 1.4
			b.energia_luci = 0.35
			b.emissione = 0.8
			b.portata_luci = 1.7
			b.seme = GameState.morti_totali + 3
			b.set_meta(&"risveglio_ignora", true)
			add_child(b)
	# le impronte vengono verso di te; le ultime due sono pari: si è fermato lì, a guardarti
	var arrivo := 0.62
	var quante := maxi(2, int((asciutto - arrivo) / PASSO))
	var lato_p := verso.cross(Vector3.UP).normalized()
	for k in quante + 2:
		var pari := k >= quante
		var d := arrivo if pari else lerpf(asciutto, arrivo + 0.12, float(k) / maxf(quante - 1, 1))
		var sinistro := k % 2 == 0
		var largo := 0.062 if pari else 0.052
		var dove := _pavimento(qui + verso * d + lato_p * (largo if sinistro else -largo))
		if dove == Vector3.INF:
			continue
		_impronta(dove, -verso, sinistro, (1.0 - float(k) / (quante + 1)) if da_lei else 0.0, 0.94 if pari else 0.8)
		strada.append(dove)
	if strada.is_empty():
		strada.append(qui + verso * 0.6)


func _impronta(dove: Vector3, dir: Vector3, sinistro: bool, luce: float, forza: float) -> void:
	posa_impronta(self, dove, dir, sinistro, luce, forza)


## Un'impronta piccola e bagnata sotto [param padre], anche per gli altri colpi. [param luce] 0-1: la bava sotto i piedi.
static func posa_impronta(padre: Node3D, dove: Vector3, dir: Vector3, sinistro: bool, luce := 0.0, forza := 0.9) -> Decal:
	var d := Decal.new()
	var i := 0 if sinistro else 1
	d.texture_albedo = load(IMPRONTE[i])
	d.texture_orm = load(IMPRONTE_ORM[i])
	d.size = IMPRONTA
	d.modulate = Color(0.03, 0.033, 0.036, forza)
	d.albedo_mix = 1.0
	if luce > 0.03:
		# la bava sotto i piedi, che si consuma un passo dopo l'altro
		d.texture_emission = load(IMPRONTE_LUCE[i])
		d.modulate = Color(ROSA.r, ROSA.g, ROSA.b, forza).lerp(d.modulate, 1.0 - luce)
		d.emission_energy = 1.1 * luce * luce + 0.10 * luce
	d.cull_mask = 0xfffff & ~STRATO_MANO
	d.distance_fade_enabled = true
	d.distance_fade_begin = 16.0
	d.distance_fade_length = 4.0
	padre.add_child(d)
	d.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP).rotated(Vector3.UP, randf_range(-0.12, 0.12)), dove)
	return d


# --- Da terra --------------------------------------------------------------------------------

## Ti svegli steso, con la guancia sulle piastrelle, girato verso da dove ti hanno portato. [param lento] la prima volta
## della partita. Restituisce i secondi; i comandi tornano un po' prima.
func alzati(lento: bool, occhi_chiusi := 0.0) -> float:
	var p := giocatore
	var fermo := occhi_chiusi + (1.5 if lento else 0.75)
	var su := 1.25 if lento else 0.9
	var yaw_da := atan2(-verso.x, -verso.z)
	var yaw_a := p.yaw
	p.input_enabled = false
	var pack := p.water_pack
	var con_lancia := pack != null and pack.equipped
	if con_lancia and pack.view_model:
		pack.view_model.visible = false
	var cam := p.camera
	var alto := p.get_eye_position().y - p.global_position.y
	var campo := cam.fov
	p.set_look(yaw_da, deg_to_rad(SGUARDO))
	# (la camera la muove solo RegiaCamera: qui le si dice a ogni fotogramma dove sta la testa, da terra in su)
	var posa := func(giu: float, piega: float, zoom: float) -> void:
		var testa := Transform3D(p.get_aim_basis(), p.get_eye_position())
		RegiaCamera.scena(&"risveglio_da_terra", testa * Transform3D(Basis(Vector3.BACK, piega), testa.basis.inverse() * Vector3(0.0, giu, 0.0)), campo * zoom)
	posa.call(OCCHIO - alto, PIEGA, CAMPO)
	# (la mano vera della squadra mani; senza il corpo, il guanto della 0.6.1 posato in terra)
	var corpo := Corpo.di(p) if Corpo.attivo else null
	if corpo:
		corpo.lancia(Corpo.Lancia.APPESA)
		corpo.mano(Corpo.DESTRA).vai(Transform3D(Corpo.base_mano(MANO_DITA, MANO_DORSO), MANO_POLSO), &"riposo", 0.01, true)
	else:
		_metti_la_mano(p.global_position)
	if acqua != Vector3.INF:
		_luce_che_se_ne_va(occhi_chiusi + (0.75 if lento else 0.35))
	_tw = create_tween()
	_tw.tween_method(func(_k: float): if is_instance_valid(p) and not GameState.is_dying: posa.call(OCCHIO - alto, PIEGA, CAMPO), 0.0, 1.0, fermo)
	_tw.tween_callback(func():
		_scappano()
		if is_instance_valid(corpo):
			corpo.mano(Corpo.DESTRA).lascia(0.55))
	_tw.tween_method(func(k: float):
		if not is_instance_valid(p) or GameState.is_dying:
			return
		# prima la testa si stacca da terra, poi ci si gira verso la strada
		p.set_look(lerp_angle(yaw_da, yaw_a, smoothstep(0.25, 1.0, k)), deg_to_rad(lerpf(SGUARDO, 0.0, k)) - 0.22 * sin(PI * smoothstep(0.1, 0.9, k)))
		posa.call((OCCHIO - alto) * (1.0 - smoothstep(0.0, 0.92, k)), PIEGA * (1.0 - smoothstep(0.0, 0.7, k)), lerpf(CAMPO, 1.0, smoothstep(0.0, 0.8, k))),
		0.0, 1.0, su).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_callback(func():
		finito = true
		if is_instance_valid(_mano):
			_mano.queue_free()
		if is_instance_valid(corpo):
			corpo.lancia(Corpo.Lancia.AUTO)
		RegiaCamera.lascia(&"risveglio_da_terra", 0.15)
		if not is_instance_valid(p) or GameState.is_dying:
			return
		p.input_enabled = true
		if con_lancia:
			pack.set_equipped(true, true))
	return fermo + su


## La tua mano, abbandonata davanti agli occhi, col cerotto appena messo: quello che ha lei di te è sul dorso.
func _metti_la_mano(qui: Vector3) -> void:
	_mano = Node3D.new()
	_mano.name = "Mano"
	add_child(_mano)
	var g := (load(GUANTO) as PackedScene).instantiate() as Node3D
	_mano.add_child(g)
	# (il centro del guanto nell'origine del nodo)
	var centro := Vector3(0.0171, -0.2479, 0.5220)
	g.position = -centro
	var c := Cerotti.su(g)
	var manica := c.find_child("manica", true, false) as Node3D
	if manica:
		manica.visible = true
	# il braccio viene dal petto, che è dalla parte dei piedi: con la testa piegata è il basso dello schermo. Il dorso
	# guarda il soffitto e un po' te. (nel guanto: il dorso è +X, il braccio esce da ASSE_BRACCIO)
	var lato := verso.cross(Vector3.UP).normalized()
	var dorso := (Vector3.UP * DORSO.x - verso * DORSO.y).normalized()
	var braccio := (lato * BRACCIO.x - verso * BRACCIO.y + Vector3.DOWN * BRACCIO.z)
	braccio = (braccio - dorso * braccio.dot(dorso)).normalized()
	var a := ASSE_BRACCIO.normalized()
	var suo := Basis(Vector3.RIGHT, a, Vector3.RIGHT.cross(a))
	var mondo := Basis(dorso, braccio, dorso.cross(braccio))
	_mano.global_transform = Transform3D(mondo * suo.inverse(), qui + verso * DOVE_MANO.z + lato * DOVE_MANO.x + Vector3.UP * DOVE_MANO.y)
	for n in _mano.find_children("*", "GeometryInstance3D", true, false):
		Strati.metti(n as GeometryInstance3D, STRATO_MANO | 1)


## Era ancora qui: la sua luce ti sta sopra la mano, poi si allontana lungo la scia e torna nell'acqua.
func _luce_che_se_ne_va(fra: float) -> void:
	_luce = OmniLight3D.new()
	_luce.light_color = Color(1.0, 0.52, 0.66)
	_luce.light_energy = 0.85
	_luce.omni_range = 1.5
	_luce.omni_attenuation = 1.1
	_luce.light_volumetric_fog_energy = 0.4
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)
	var qui := giocatore.global_position
	var da := qui + verso * 0.30 + Vector3.UP * 0.62 + verso.cross(Vector3.UP) * -0.18
	_luce.global_position = da
	var lungo := Vector2(acqua.x - qui.x, acqua.z - qui.z).length()
	var tw := create_tween()
	tw.tween_interval(fra)
	tw.tween_method(func(k: float):
		_luce.global_position = da.lerp(qui + verso * (lungo + 0.6) + Vector3.UP * lerpf(0.5, -0.4, k * k), k)
		_luce.omni_range = lerpf(1.5, 2.6, k)
		_luce.light_energy = lerpf(0.85, 1.1, k) * (1.0 - smoothstep(0.86, 1.0, k)), 0.0, 1.0, clampf(lungo / 3.2, 0.9, 2.2)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(_luce.queue_free)


## I piedini che se ne vanno di corsa, da dietro la tua testa: non li vedi mai.
func _scappano() -> void:
	var dietro := -verso
	for i in 7:
		var dove := giocatore.global_position + dietro * (0.7 + i * 0.62)
		get_tree().create_timer(i * 0.135, false).timeout.connect(func():
			if is_inside_tree():
				Audio.suona(&"passo_bambino_muta", dove, 3.0 - i * 0.6))
