class_name ManiStrada
extends Node
## La strada resta addosso (documento mani, sezione 7): la sinistra che si appoggia al muro da sola quando vai piano, le
## impronte che restano, le mani che si bagnano e si asciugano, la mano che passa sulla faccia quando riemergi.

## Indietro.
static var appoggio := true
static var impronte := true

## Sotto questa velocità la mano cerca il muro (m/s); fino a questa distanza dagli occhi (m), a sinistra.
const VEL := 2.2
const PORTATA := 0.72
## La mano resta piantata per questi metri di cammino, poi fa il suo «passo».
const STRISCIA := 0.45
const ASCIUGA := 80.0
const MANO_ASCIUGA := 45.0
const MASSIME := 12
const TEX := "res://assets/models/corpo/impronta.png"
const TEX_RILIEVO := "res://assets/models/corpo/impronta_rilievo.png"
const TEX_ORM := "res://assets/models/corpo/impronta_orm.png"
const TEX_LUCE := "res://assets/models/corpo/impronta_luce.png"
## Di quanto la mano sta davanti agli occhi (m): così si vede entrare dal bordo sinistro.
const DAVANTI := 0.74

var corpo: Corpo
var _attaccata := false
var _punto := Vector3.ZERO
var _n := Vector3.ZERO
var _pausa := 1.0
var _decal: Array[Decal] = []
var _prossima := 0
var _sott_acqua := false
var _altra := false
var _camminato := 0.0
var _strisciata := 0.0


func _init(c: Corpo = null) -> void:
	corpo = c
	process_priority = 30


func _process(dt: float) -> void:
	var p := corpo.player
	if p == null or not Corpo.attivo:
		return
	_bagna(p, dt)
	_faccia(p)
	_muro(p, dt)


# --- Bagnato ------------------------------------------------------------------------------------------------------------

func _bagna(p: Player, dt: float) -> void:
	var b := corpo.bagnato
	var w := corpo.pack
	if w and w.is_sucking:
		b = minf(1.0, b + dt * 0.35)
	elif w and w.is_spraying:
		b = minf(maxf(b, 0.45), b + dt * 0.18)
	if p.is_in_water(1.05) or p.is_sliding:
		b = 1.0
	elif p.is_in_water(0.75):
		b = maxf(b, 0.8)
	b = maxf(0.0, b - dt / MANO_ASCIUGA)
	corpo.bagnato = b


## Riemergi, e la mano passa sulla faccia: porta via lei le gocce dall'obiettivo.
func _faccia(p: Player) -> void:
	var sotto := false
	var cam := p.camera.global_position
	for area in p.sensor.get_overlapping_areas():
		if area is WaterVolume and (area as WaterVolume).get_surface_height() > cam.y + 0.02:
			sotto = true
	if _sott_acqua and not sotto and p.input_enabled and corpo.mano(Corpo.SINISTRA).libera() and not p.is_on_ladder() and not corpo.gesti.in_corso:
		ManiRisveglio.asciuga_faccia(corpo)
	_sott_acqua = sotto


# --- Il muro ------------------------------------------------------------------------------------------------------------

func _muro(p: Player, dt: float) -> void:
	var g := corpo.mano(Corpo.SINISTRA)
	_pausa = maxf(0.0, _pausa - dt)
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	var agisce := corpo._fermo < 0.4
	var puo := appoggio and p.input_enabled and v < VEL and p.is_on_floor() and not p.is_sliding and not agisce \
			and not corpo.gesti.in_corso and corpo._ozio_fase < 0.0 and (p.interactor == null or p.interactor.current == null)
	if _attaccata:
		var occhi := p.get_eye_position()
		var d := _punto - occhi
		var avanti := p.get_aim_basis() * Vector3.FORWARD
		var lungo := Vector3(d.x, 0.0, d.z).dot(Vector3(avanti.x, 0.0, avanti.z).normalized())
		if not puo or Vector3(d.x, 0, d.z).length() > 1.16 or v < 0.1 and _camminato > 6.0:
			_stacca(0.45)
		elif v > 0.7:
			# il muro scorre sotto le dita: la mano resta con te e striscia
			var prima := _punto
			if _cerca(p, DAVANTI - 0.05):
				_punto = prima.lerp(_punto, 1.0 - exp(-14.0 * dt)) + (p.velocity - _n * p.velocity.dot(_n)) * dt * exp(-14.0 * dt)
				_strisciata += v * dt
				if _strisciata > 1.6:
					_strisciata = 0.0
					_impronta()
			else:
				_punto = prima
				_stacca(0.4)
		elif lungo < DAVANTI - STRISCIA:
			# il passo della mano: si stacca, si riposa più avanti
			_impronta()
			if not _cerca(p, DAVANTI):
				_stacca(0.4)
			else:
				_posa(0.30)
		_camminato = _camminato + dt if v < 0.1 else 0.0
		return
	# (solo se si cammina piano davvero, o se ci si ferma accanto al muro col buio addosso)
	if puo and _pausa <= 0.0 and g.libera() and v > 0.25 and _cerca(p, DAVANTI):
		_attaccata = true
		_camminato = 0.0
		_posa(0.42)


## Una parete a sinistra, libera e liscia, a portata di mano.
func _cerca(p: Player, davanti: float) -> bool:
	var spazio := p.get_world_3d().direct_space_state
	var y := Basis(Vector3.UP, p.yaw)
	# un po' sotto gli occhi: la mano sta in basso a sinistra nella vista, mai sopra metà schermo
	var da := p.get_eye_position() + Vector3.DOWN * 0.34
	var primo := Vector3.ZERO
	for q in [davanti, davanti + 0.16, davanti - 0.12]:
		var verso := y * Vector3(-PORTATA, 0.0, 0.0)
		var r := PhysicsRayQueryParameters3D.create(da + y * Vector3(0.0, 0.0, -float(q)), da + y * Vector3(0.0, 0.0, -float(q)) + verso, Layers.WORLD, [p.get_rid()])
		var h := spazio.intersect_ray(r)
		if h.is_empty() or absf((h.normal as Vector3).y) > 0.2 or (y.x).dot(h.normal) < 0.55:
			return false
		if primo == Vector3.ZERO:
			primo = h.position
			_n = h.normal
		elif absf((h.position - primo).dot(_n)) > 0.025 or (h.normal as Vector3).dot(_n) < 0.97:
			return false      # uno spigolo, una tubatura: la mano non ci sta
	var occhi := p.get_eye_position()
	if Vector2(primo.x - occhi.x, primo.z - occhi.z).length() > 1.02:
		return false
	_punto = primo
	return true


func _posa(durata: float) -> void:
	var p := corpo.player
	var avanti := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
	avanti = (avanti - _n * avanti.dot(_n)).normalized()
	var dita := (avanti * 0.80 + Vector3.UP * 0.60).normalized()
	var dove := func() -> Transform3D:
		return Transform3D(Corpo.base_mano(dita, _n), _punto + _n * 0.0242 - dita * 0.075)
	corpo.mano(Corpo.SINISTRA).vai(dove, &"appoggio", durata, false, Vector3(0.05, 0.02, 0.02))
	corpo.mano(Corpo.SINISTRA).occupa_davanti = false
	_suono.call_deferred(durata)


func _suono(dopo: float) -> void:
	await get_tree().create_timer(dopo, false).timeout
	if _attaccata:
		corpo.suona(&"palmo_muro", _punto, -14.0 + 5.0 * corpo.bagnato, 1.0 - 0.12 * corpo.bagnato)


func _stacca(durata: float) -> void:
	_impronta()
	_attaccata = false
	_pausa = 1.0
	corpo.mano(Corpo.SINISTRA).lascia(durata)


# --- Le impronte ---------------------------------------------------------------------------------------------------------

func _impronta() -> void:
	if not impronte or not ResourceLoader.exists(TEX) or corpo.bagnato < 0.06 and corpo.segno_forza() < 0.12:
		return
	var d: Decal
	if _decal.size() < MASSIME:
		d = Decal.new()
		d.texture_albedo = load(TEX)
		d.texture_normal = load(TEX_RILIEVO)
		d.texture_orm = load(TEX_ORM)
		d.size = Vector3(0.25, 0.06, 0.25)
		d.upper_fade = 0.02
		d.lower_fade = 0.02
		d.cull_mask = 1
		d.distance_fade_enabled = true
		d.distance_fade_begin = 9.0
		d.distance_fade_length = 3.0
		get_tree().current_scene.add_child(d)
		_decal.append(d)
	else:
		_prossima = (_prossima + 1) % MASSIME
		d = _decal[_prossima]
		if not is_instance_valid(d):
			_decal.clear()
			return
	var t := corpo.global_transform * corpo.braccia[Corpo.SINISTRA].polso
	var su := (_n if _n != Vector3.ZERO else t.basis.y).normalized()
	var dita := -t.basis.z
	dita = (dita - su * dita.dot(su)).normalized()
	# la texture ha le dita in su (-Z del decal) e il pollice a destra
	d.global_transform = Transform3D(Basis(su.cross(-dita).normalized(), su, -dita), _punto)
	# bagnata davvero: scura, lucida (la texture orm) e col bordo d'acqua in rilievo, che prende la luce
	var acqua := clampf(corpo.bagnato * 1.5, 0.45, 0.97)
	var scura := Color(0.035, 0.045, 0.055, acqua)
	d.albedo_mix = 0.88
	var tw := d.create_tween()
	if d.has_meta(&"asciuga") and is_instance_valid(d.get_meta(&"asciuga")):
		(d.get_meta(&"asciuga") as Tween).kill()
	d.set_meta(&"asciuga", tw)
	if corpo.segno_forza() > 0.12:
		# col segno sveglio, per sei secondi, sono rosa
		d.texture_emission = load(TEX_LUCE)
		d.emission_energy = 0.9
		d.modulate = Color(1.0, 0.10, 0.34, acqua)
		tw.tween_property(d, ^"emission_energy", 0.0, 6.0)
		tw.parallel().tween_property(d, ^"modulate", scura, 6.0)
	else:
		d.emission_energy = 0.0
		d.modulate = scura
		tw.tween_interval(6.0)
	# poi asciuga piano: resta un'ombra a lungo, e alla fine niente
	tw.tween_property(d, ^"modulate:a", acqua * 0.45, ASCIUGA * 0.45)
	tw.tween_property(d, ^"modulate:a", 0.0, ASCIUGA * 0.55)


## L'impronta che non è tua: più grande, fra le tue (una volta sola: la chiede il regista).
func impronta_di_lei(dove: Vector3, normale: Vector3) -> void:
	if _altra or not ResourceLoader.exists(TEX):
		return
	_altra = true
	var d := Decal.new()
	d.texture_albedo = load(TEX)
	d.size = Vector3(0.62, 0.08, 0.62)
	d.modulate = Color(0.07, 0.04, 0.07, 0.9)
	d.albedo_mix = 0.8
	d.cull_mask = 1
	get_tree().current_scene.add_child(d)
	var n := normale.normalized()
	var su := (Vector3.UP - n * n.y).normalized()
	d.global_transform = Transform3D(Basis(n.cross(-su).normalized() * -1.0, n, -su), dove)
