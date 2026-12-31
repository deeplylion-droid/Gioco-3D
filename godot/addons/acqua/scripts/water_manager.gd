@tool
extends Node
## Gestore globale dell'acqua (autoload "WaterManager").
##
## - aggiorna il tempo comune degli shader (`water_time`), cosi' script e shader restano sincronizzati;
## - tiene la tabella delle masse d'acqua (`water_bodies_tex`): ogni WaterBody occupa 5 texel
##   (rettangolo xz, livello, livello bagnato, colori del volume, pendenza). Tutti i materiali che includono
##   `water_common.gdshaderinc` la usano per caustiche, linea bagnata e sott'acqua;
## - tiene gli impatti delle gocce sui pavimenti (`water_drops_tex`) per i cerchi nelle pozzanghere;
## - gestisce il livello di qualita' (basso/medio/alto) e lo comunica agli altri nodi.

signal quality_changed(quality: int)

enum Quality { LOW, MEDIUM, HIGH }

const MAX_BODIES := 48
const TEXELS_PER_BODY := 5
const MAX_DROPS := 24
const MAX_GLOWS := 4
const TIME_ROLLOVER := 3600.0
## Quanto sotto il fondo di una massa d'acqua (m) un punto conta ancora come "dentro" (get_body_at).
const BELOW_BOTTOM := 0.5

## Livello di qualita' corrente (0 basso, 1 medio, 2 alto).
var quality: int = Quality.HIGH:
	set(value):
		quality = clampi(value, Quality.LOW, Quality.HIGH)
		RenderingServer.global_shader_parameter_set("water_quality", quality)
		quality_changed.emit(quality)

## La lingua dell'acqua: quello che il pelo dice di lei (LinguaAcqua).
var lingua: LinguaAcqua

## Tempo comune dell'acqua, in secondi (ricomincia da zero ogni ora).
var time := 0.0
## Se falso il tempo dell'acqua e' fermo (utile per screenshot identici).
var time_running := true

var _bodies: Array[Node] = []
var _body_img: Image
var _body_tex: ImageTexture
var _bodies_dirty := true

var _drop_img: Image
var _drop_tex: ImageTexture
## Le gocce ancora vive, la più vecchia per prima. Lo shader ne guarda solo tante quante sono: prima erano sempre ventiquattro letture per ogni punto di
## pavimento o muro bagnato, anche quando non cadeva niente (ne erano vive una o due).
var _gocce: Array[Color] = []
## Quanto dura il cerchio di una goccia (s): lo stesso numero di water_drop_rings in water_common.gdshaderinc.
const GOCCIA_VIVA := 1.4
var _drops_dirty := false

var _glows: Array[Node] = []
var _glow_img: Image
var _glow_tex: ImageTexture


# Variabili globali degli shader usate dall'addon: nome, tipo, valore iniziale.
# Se il progetto non le dichiara in project.godot ([shader_globals]) le registra l'autoload
# all'avvio, prima che si carichi la scena (nel gioco basta l'autoload; per vedere l'acqua anche
# nell'editor conviene dichiararle: vedi README).
const GLOBALS := [
	["water_time", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0],
	["water_body_count", RenderingServer.GLOBAL_VAR_TYPE_INT, 0],
	["water_bodies_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, null],
	["water_caustics_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER3D, "res://addons/acqua/textures/caustics_3d.png"],
	["water_noise_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, "res://addons/acqua/textures/noise_rgba.png"],
	["water_ripple_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, null],
	["water_ripple_rect", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
	["water_drops_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, null],
	["water_drop_count", RenderingServer.GLOBAL_VAR_TYPE_INT, 0],
	["water_quality", RenderingServer.GLOBAL_VAR_TYPE_INT, 2],
	["water_glow_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, null],
	["water_glow_count", RenderingServer.GLOBAL_VAR_TYPE_INT, 0],
	["water_onde_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER3D, "res://addons/acqua/textures/onde_3d.png"],
	["water_lei_velo", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0],
	["water_rimbalzo_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, null],
	["water_mappa_tex", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, null],
	["water_mappa_box", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
	["water_lei", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 0, 1.7, 0)],
	["water_lei_stato", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 0, -1000, 0)],
]


static var _globals_registered := false


static func register_globals() -> void:
	if _globals_registered:
		return
	_globals_registered = true
	for g in GLOBALS:
		var gname: String = g[0]
		if ProjectSettings.has_setting("shader_globals/" + gname):
			continue
		var value = g[2]
		if value is String:
			value = load(value)
		RenderingServer.global_shader_parameter_add(gname, g[1], value)


func _enter_tree() -> void:
	process_priority = -1000
	register_globals()
	_body_img = Image.create_empty(MAX_BODIES * TEXELS_PER_BODY, 1, false, Image.FORMAT_RGBAF)
	_body_tex = ImageTexture.create_from_image(_body_img)
	_drop_img = Image.create_empty(MAX_DROPS, 1, false, Image.FORMAT_RGBAF)
	for i in MAX_DROPS:
		_drop_img.set_pixel(i, 0, Color(0.0, 0.0, -1000.0, 0.0))
	_drop_tex = ImageTexture.create_from_image(_drop_img)
	_glow_img = Image.create_empty(MAX_GLOWS * 2, 1, false, Image.FORMAT_RGBAF)
	_glow_tex = ImageTexture.create_from_image(_glow_img)
	_rimb_img = Image.create_empty(MAX_BODIES, 1, false, Image.FORMAT_RGBAF)
	_rimb_tex = ImageTexture.create_from_image(_rimb_img)
	_mappa_img = Image.create_empty(MAPPA_LATO * (MAPPA_FOGLI + 1), MAPPA_LATO, false, Image.FORMAT_R8)
	_mappa_tex = ImageTexture.create_from_image(_mappa_img)
	RenderingServer.global_shader_parameter_set("water_rimbalzo_tex", _rimb_tex)
	RenderingServer.global_shader_parameter_set("water_mappa_tex", _mappa_tex)
	RenderingServer.global_shader_parameter_set("water_glow_tex", _glow_tex)
	RenderingServer.global_shader_parameter_set("water_glow_count", 0)
	RenderingServer.global_shader_parameter_set("water_bodies_tex", _body_tex)
	RenderingServer.global_shader_parameter_set("water_drops_tex", _drop_tex)
	RenderingServer.global_shader_parameter_set("water_drop_count", 0)
	RenderingServer.global_shader_parameter_set("water_body_count", 0)
	RenderingServer.global_shader_parameter_set("water_quality", quality)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	lingua = LinguaAcqua.new()
	lingua.name = "Lingua"
	add_child(lingua)
	var gs := get_node_or_null("/root/GameState")
	if gs and gs.has_signal("luci_cambiate"):
		gs.connect("luci_cambiate", func(_f = null): rifai_riflessi(1.0))


func _process(delta: float) -> void:
	if time_running:
		# il mare che trattiene il fiato (Nave.trattieni) ferma anche l'acqua di dentro
		var nave := get_node_or_null("/root/Nave")
		time = fmod(time + delta * (float(nave.ritmo) if nave else 1.0), TIME_ROLLOVER)
	_giro_masse -= delta
	if _giro_masse <= 0.0:
		_giro_masse = 0.25
		if _bodies.size() > MAX_BODIES:
			_scegli_masse()
		# (una vasca può spostarsi o cambiare misura dopo essersi registrata: WaterTankLink la copia dal gioco)
		var forme := []
		for b in _scelte:
			if is_instance_valid(b):
				forme.append(b.get_rect())
		if forme != _mappa_forme:
			_mappa_forme = forme
			_mappa_centro = Vector3.INF
	RenderingServer.global_shader_parameter_set("water_time", time)
	if _bodies_dirty:
		_update_body_table()
	_aggiorna_mappa()
	# (chi è caduto dopo l'ora di adesso è di prima che l'orologio ricominciasse da capo)
	while not _gocce.is_empty() and (time - _gocce[0].b > GOCCIA_VIVA or time < _gocce[0].b):
		_gocce.pop_front()
		_drops_dirty = true
	if _drops_dirty:
		for i in _gocce.size():
			_drop_img.set_pixel(i, 0, _gocce[i])
		if not _gocce.is_empty():
			_drop_tex.update(_drop_img)
		RenderingServer.global_shader_parameter_set("water_drop_count", _gocce.size())
		_drops_dirty = false
	_update_glow_table()
	_update_active_ripples()


# --- masse d'acqua ---------------------------------------------------------------------------

func register_body(body: Node) -> void:
	if body not in _bodies:
		_bodies.append(body)
		_scegli_masse()


func unregister_body(body: Node) -> void:
	_bodies.erase(body)
	_scegli_masse()


func mark_bodies_dirty() -> void:
	_bodies_dirty = true


func get_bodies() -> Array[Node]:
	return _bodies


## Restituisce la massa d'acqua che contiene il punto (in pianta), o null. Le masse d'acqua con il
## fondo piu' alto del punto (di oltre [constant BELOW_BOTTOM]) non contano: un tunnel o un pozzo
## che passa sotto una vasca non e' dentro la vasca.
func get_body_at(world_pos: Vector3, margin := 0.0) -> Node:
	for b in _bodies:
		if is_instance_valid(b) and b.contains_xz(world_pos, margin) and world_pos.y >= b.bottom - BELOW_BOTTOM:
			return b
	return null


## Vero se il punto e' sotto la superficie di una massa d'acqua (onde comprese).
func is_underwater(world_pos: Vector3) -> bool:
	var b := get_body_at(world_pos)
	return b != null and world_pos.y < b.get_surface_height(world_pos) and world_pos.y > b.bottom - 0.05


var _scelte: Array[Node] = []
var _giro_masse := 0.0


## Le masse che gli shader vedono: tutte se ci stanno, se no le [constant MAX_BODIES] più vicine a chi guarda (quelle
## nascoste per ultime). Restano nell'ordine in cui si sono registrate: dove due si sovrappongono vince sempre la stessa.
func _scegli_masse() -> void:
	_scelte.clear()
	for b in _bodies:
		if is_instance_valid(b):
			_scelte.append(b)
	_bodies_dirty = true
	if _scelte.size() <= MAX_BODIES:
		return
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null:
		_scelte.resize(MAX_BODIES)
		return
	var p := cam.global_position
	var lontane := {}
	for b in _scelte:
		lontane[b] = distanza_massa(b, p) + (0.0 if b.is_visible_in_tree() else 1000.0)
	var ordine := _scelte.duplicate()
	ordine.sort_custom(func(x, y): return lontane[x] < lontane[y])
	ordine.resize(MAX_BODIES)
	_scelte = _scelte.filter(func(b): return b in ordine)


## Quanti metri ci sono da [param p] alla massa d'acqua [param b] (0 sopra il suo pelo).
static func distanza_massa(b: Node, p: Vector3) -> float:
	var r: Rect2 = b.get_rect()
	return p.distance_to(Vector3(clampf(p.x, r.position.x, r.end.x), clampf(p.y, b.bottom, b.level),
			clampf(p.z, r.position.y, r.end.y)))


func _update_body_table() -> void:
	_bodies_dirty = false
	var count := 0
	for b in _scelte:
		if not is_instance_valid(b):
			continue
		var rows: Array = b.get_shader_rows()
		for j in TEXELS_PER_BODY:
			_body_img.set_pixel(count * TEXELS_PER_BODY + j, 0, rows[j])
		var luce: Color = (b.luce_media + b.luce_ricordo) * (b.rimbalzo if not b.is_empty() else 0.0)
		_rimb_img.set_pixel(count, 0, Color(luce.r, luce.g, luce.b, b.rimbalzo_portata))
		count += 1
	_body_tex.update(_body_img)
	_rimb_tex.update(_rimb_img)
	RenderingServer.global_shader_parameter_set("water_body_count", count)


# --- la mappa: quale acqua è la più vicina a ogni muro ---------------------------------------

const MAPPA_LATO := 256
const MAPPA_METRI := 128.0
## Quanto oltre il bordo di una vasca un punto è ancora "suo" (m): il margine più largo che gli shader chiedono, più un
## quadretto. Dentro, il conto esatto lo fa lo shader.
const MAPPA_MARGINE := 0.7
## Acque una sopra l'altra (piani diversi, vasca nella vasca): ognuna sul suo foglio della mappa, al più tante così.
const MAPPA_FOGLI := 4
## Fin dove un muro sente un'acqua (m): oltre, la mappa dice "nessuna".
const MAPPA_ORLO := 7.0

var _rimb_img: Image
var _rimb_tex: ImageTexture
var _mappa_img: Image
var _mappa_tex: ImageTexture
var _mappa_centro := Vector3.INF
var _mappa_scelte: Array[Node] = []
var _mappa_forme := []


## Ridisegna la mappa quando chi guarda si è spostato di 4 m o le masse sono cambiate. È una striscia di fogli da
## [constant MAPPA_LATO] quadretti: il primo dice l'acqua più vicina (per le vene sui muri), gli altri quali acque coprono
## il punto. Nei quadretti il numero dell'acqua nella tabella più uno; 0 nessuna. Così lo shader guarda una o due acque e
## non tutte: quante ce ne sono non conta più.
func _aggiorna_mappa() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null:
		return
	var p := cam.global_position
	if p.distance_to(_mappa_centro) < 4.0 and _mappa_scelte == _scelte:
		return
	_mappa_centro = p
	_mappa_scelte = _scelte.duplicate()
	var passo := MAPPA_METRI / MAPPA_LATO
	var o := Vector2(snappedf(p.x - MAPPA_METRI * 0.5, passo), snappedf(p.z - MAPPA_METRI * 0.5, passo))
	_mappa_img.fill(Color(0, 0, 0))
	# le acque dello stesso piano per ultime: dove due orli si toccano vince quella al piano di chi guarda
	var ordine := range(_scelte.size())
	ordine = ordine.filter(func(i): return is_instance_valid(_scelte[i]))
	ordine.sort_custom(func(x, y): return absf(_scelte[x].level - p.y) > absf(_scelte[y].level - p.y))
	for giro in [MAPPA_ORLO, MAPPA_ORLO * 0.5, MAPPA_ORLO * 0.2, 0.0]:
		for i in ordine:
			_mappa_riempi(0, _quadretti(_scelte[i].get_rect().grow(giro), o, passo), i)
	# ogni acqua sul primo foglio libero nei suoi quadretti, ma dopo quelle registrate prima che le stanno davvero sopra o
	# sotto: lì lo shader le trova nell'ordine di registrazione, come quando le girava tutte
	var fogli := 1
	var messe: Array = []      # [quadretti, foglio, rettangolo]
	for i in _scelte.size():
		if not is_instance_valid(_scelte[i]):
			continue
		var vero: Rect2 = _scelte[i].get_rect().grow(0.15)
		var q := _quadretti(_scelte[i].get_rect().grow(MAPPA_MARGINE), o, passo)
		var foglio := 0
		var presi := {}
		for m in messe:
			if (m[0] as Rect2i).intersects(q):
				presi[int(m[1])] = true
				if (m[2] as Rect2).intersects(vero):
					foglio = maxi(foglio, int(m[1]) + 1)
		while presi.has(foglio):
			foglio += 1
		if foglio >= MAPPA_FOGLI:
			push_warning("WaterManager: più di %d acque una sopra l'altra, %s non prende caustiche" % [MAPPA_FOGLI, _scelte[i].name])
			continue
		messe.append([q, foglio, vero])
		fogli = maxi(fogli, foglio + 1)
		_mappa_riempi(foglio + 1, q, i)
	_mappa_tex.update(_mappa_img)
	RenderingServer.global_shader_parameter_set("water_mappa_box", Vector4(o.x, o.y, MAPPA_METRI, float(fogli)))


static func _quadretti(r: Rect2, o: Vector2, passo: float) -> Rect2i:
	var da := Vector2i(((r.position - o) / passo).floor())
	return Rect2i(da, Vector2i(((r.end - o) / passo).ceil()) - da).intersection(Rect2i(0, 0, MAPPA_LATO, MAPPA_LATO))


func _mappa_riempi(foglio: int, q: Rect2i, i: int) -> void:
	if q.has_area():
		_mappa_img.fill_rect(Rect2i(q.position + Vector2i(foglio * MAPPA_LATO, 0), q.size), Color((i + 1) / 255.0, 0, 0))


## Quali acque lo shader guarda in un punto (i test).
func acque_della_mappa(p: Vector3) -> Array[Node]:
	var q := Vector2i(((Vector2(p.x, p.z) - (Vector2(_mappa_centro.x, _mappa_centro.z) - Vector2.ONE * MAPPA_METRI * 0.5)
			.snappedf(MAPPA_METRI / MAPPA_LATO)) / (MAPPA_METRI / MAPPA_LATO)).floor())
	var out: Array[Node] = []
	if Rect2i(0, 0, MAPPA_LATO, MAPPA_LATO).has_point(q):
		for f in MAPPA_FOGLI:
			var i := roundi(_mappa_img.get_pixel(q.x + (f + 1) * MAPPA_LATO, q.y).r * 255.0) - 1
			if i >= 0:
				out.append(_mappa_scelte[i])
	return out


# --- gocce sui pavimenti ---------------------------------------------------------------------

## Registra l'impatto di una goccia: lo shader delle superfici bagnate disegna un cerchio
## che si allarga dal punto (solo dove c'e' una pozzanghera o il pavimento e' bagnato).
func add_drop_ring(world_pos: Vector3, strength := 1.0) -> void:
	if _gocce.size() >= MAX_DROPS:
		_gocce.pop_front()
	_gocce.append(Color(world_pos.x, world_pos.z, time, strength))
	_drops_dirty = true


# --- luci dentro l'acqua (per esempio la campana della medusa) -------------------------------

func register_glow(light: Node) -> void:
	if light not in _glows:
		_glows.append(light)


func unregister_glow(light: Node) -> void:
	_glows.erase(light)


## Registra una luce gia' esistente (per esempio le luci subacquee dei GLB) come luce immersa:
## il volume d'acqua intorno brilla e le superfici non le applicano le caustiche.
func register_underwater_light(light: Light3D, glow_strength := 2.0, glow_radius := 5.0) -> void:
	light.set_meta("water_glow_strength", glow_strength)
	light.set_meta("water_glow_radius", glow_radius)
	register_glow(light)


func _glow_rows_for_light(l: Light3D) -> Array:
	var p := l.global_position
	var c := l.light_color * l.light_energy * float(l.get_meta("water_glow_strength", 2.0))
	var r: float = l.get("omni_range") if "omni_range" in l else 5.0
	# la portata negativa dice agli shader che è la luce di lei
	if l.has_meta("water_glow_lei"):
		r = -r
	return [Color(p.x, p.y, p.z, float(l.get_meta("water_glow_radius", 5.0))), Color(c.r, c.g, c.b, r)]


## Le luci immerse sono al massimo [constant MAX_GLOWS]: prima quella di lei, poi le accese più vicine.
func _ordina_luci() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() else null
	_glows = _glows.filter(func(g): return is_instance_valid(g))
	if cam == null:
		return
	var p := cam.global_position
	var d := {}
	for g in _glows:
		d[g] = -1.0 if g.has_meta("water_glow_lei") else g.global_position.distance_to(p)
	_glows.sort_custom(func(x, y): return d[x] < d[y])


## Le luci sono cambiate: fra [param attesa] secondi le vasche vicine rifanno la loro cubemap, una alla volta, così
## l'acqua non riflette lampade spente.
func rifai_riflessi(attesa := 0.0) -> void:
	_giro_riflessi += 1
	var mio := _giro_riflessi
	if attesa > 0.0:
		await get_tree().create_timer(attesa, false).timeout
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null or DisplayServer.get_name() == "headless":
		return
	for b in _scelte.duplicate():
		if mio != _giro_riflessi:
			return
		if is_instance_valid(b) and b.has_method("rifai_riflessi") and b.is_visible_in_tree() \
				and is_instance_valid(cam) and distanza_massa(b, cam.global_position) < 30.0:
			await b.rifai_riflessi()


var _giro_riflessi := 0


func _update_glow_table() -> void:
	var count := 0
	if _glows.size() > MAX_GLOWS and Engine.get_process_frames() % 15 == 0:
		_ordina_luci()
	for g in _glows:
		if count >= MAX_GLOWS:
			break
		# (al cambio di scena una luce può essere già fuori dall'albero: la sua posizione non esiste più)
		if not is_instance_valid(g) or not g.is_inside_tree() or not g.is_visible_in_tree():
			continue
		var rows: Array = g.get_glow_rows() if g.has_method("get_glow_rows") else _glow_rows_for_light(g)
		_glow_img.set_pixel(count * 2, 0, rows[0])
		_glow_img.set_pixel(count * 2 + 1, 0, rows[1])
		count += 1
	_glow_tex.update(_glow_img)
	RenderingServer.global_shader_parameter_set("water_glow_count", count)


# --- simulazione "attiva" per le caustiche ---------------------------------------------------

var _active_ripple_body: Node = null


## Le caustiche dei materiali delle vasche usano una sola simulazione alla volta: quella della
## vasca che contiene la camera o, se nessuna, della piu' vicina.
func _update_active_ripples() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null or _bodies.is_empty():
		return
	var p := cam.global_position
	var best: Node = null
	var best_d := INF
	for b in _bodies:
		if not is_instance_valid(b) or b.ripple_sim == null:
			continue
		var r: Rect2 = b.get_rect()
		var cx := clampf(p.x, r.position.x, r.end.x)
		var cz := clampf(p.z, r.position.y, r.end.y)
		var d := Vector2(p.x - cx, p.z - cz).length()
		if d < best_d:
			best_d = d
			best = b
	if best != _active_ripple_body or (best and Engine.get_process_frames() % 30 == 0):
		_active_ripple_body = best
		if best:
			var r: Rect2 = best.get_rect()
			RenderingServer.global_shader_parameter_set("water_ripple_tex", best.ripple_sim.texture)
			RenderingServer.global_shader_parameter_set("water_ripple_rect", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		else:
			RenderingServer.global_shader_parameter_set("water_ripple_rect", Vector4.ZERO)
