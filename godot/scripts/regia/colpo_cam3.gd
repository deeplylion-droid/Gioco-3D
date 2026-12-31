class_name ColpoCam3
extends Colpo
## Colpo 3, «CAM 3». Parte la seconda pompa e il monitor fa clic: una stanza buia dall'alto, un uomo di spalle col giubbotto
## arancione e uno zaino. Alzi la lancia, la alza. Sei tu. Accanto a te un bambino con la testa a cubo tiene il tubo del tuo
## zaino. Ti volti: nessuno. Nell'angolo da cui ti riprende c'è una telecamera di carta, a pastello. Sul monitor il bambino
## saluta; neve.
## Il corpo del giocatore (CorpoOmbra) e il bambino stanno dove sta il giocatore, ma solo su [constant STRATO]: li vede la
## telecamera, non i suoi occhi. Il monitor si ridisegna 8 volte al secondo, solo mentre lo si può guardare.

const CORPO := "res://scripts/player/mani_corpo_ombra.gd"
const BAMBINO := "res://scenes/creature/bambino_cubo.tscn"
const CARTA := "res://assets/regia/telecamera_di_carta.png"
## Lo strato fuori vista: non lo disegnano la camera del giocatore, i riflessi dell'acqua e le sue catture. (Era 1 << 11, che la camera del
## giocatore disegna: per nove secondi si aveva il proprio braccio davanti agli occhi.)
const STRATO := Strati.PREPARA
const LATO := Vector2i(320, 240)
const AL_SECONDO := 8.0
const DURATA := 9.0
const ESPOSIZIONE := 3.2

var monitor: MonitorCrt
var risveglio: Node
## Dove sta chi guarda il monitor (a terra), e il punto del muro da cui lo riprende ([method _trova_il_muro]).
var angolo := Vector3.ZERO
var guarda := Vector3.ZERO

var _vista: SubViewport
var _cam: Camera3D
var _corpo: Node3D
var _bimbo: Node3D
var _immagine: TextureRect
var _tex_prima: Texture2D
var _carta: MeshInstance3D
var _normale := Vector3.FORWARD
var _t := 0.0
var _scatto := 0.0
var _fase := 0.0


func prepara() -> void:
	acceso = monitor != null and risveglio != null and ResourceLoader.exists(CORPO)
	if not acceso:
		return
	await get_tree().physics_frame
	if not _trova_il_muro():
		acceso = false
		return
	_carta = _telecamera_di_carta()
	_carta.visible = false
	if risveglio.has_signal(&"pompa_avviata"):
		risveglio.connect(&"pompa_avviata", func(i: int):
			if i == 0:
				_monta()
			elif i == 1 and _vista:
				await aspetta(1.2)
				tenta())


## Il muro alle spalle di chi guarda il monitor, in alto: il primo che si incontra, fra 2 e 7 metri, dritto o di sbieco.
func _trova_il_muro() -> bool:
	var tubo := monitor.get_node_or_null(monitor.luce_path) as Node3D
	if tubo == null:
		return false
	var fuori := (guarda - tubo.global_position) * Vector3(1, 0, 1)
	var spazio := get_world_3d().direct_space_state
	var da := guarda + Vector3.UP * 2.05
	# (le tre insegne delle pompe non hanno collisione: il foglio non ci deve finire dentro, né loro davanti alla ripresa)
	var insegne: Array[AABB] = []
	var cuore := monitor.get_node_or_null(^"../../../CuorePompe")     # (Tecnici/Logica/SalaPompe/Monitor)
	if cuore:
		for n in cuore.find_children("INSEGNA*", "MeshInstance3D", true, false):
			insegne.append(Vista.ingombro(n as Node3D))
	for su: float in [1.35, 1.9, 0.9]:
		for giro in [0.35, -0.35, 0.6, -0.6, 0.0, 0.85, -0.85]:
			var q := PhysicsRayQueryParameters3D.create(da, da + fuori.normalized().rotated(Vector3.UP, giro) * 7.0 + Vector3.UP * su, Layers.WORLD)
			var u := spazio.intersect_ray(q)
			if u.is_empty() or absf((u.normal as Vector3).y) >= 0.1 or (u.position as Vector3).distance_to(da) <= 2.0:
				continue
			var qui: Vector3 = u.position
			if insegne.any(func(b: AABB): return b.grow(0.3).has_point(qui) or b.intersects_segment(qui, guarda + Vector3.UP * 0.9) != null):
				continue
			_normale = u.normal
			angolo = qui + _normale * 0.003
			return true
	return false


## Alla prima pompa: camera, corpo e bambino pronti, spenti.
func _monta() -> void:
	if _vista:
		return
	_vista = SubViewport.new()
	_vista.name = "Cam3"
	_vista.size = LATO
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vista.positional_shadow_atlas_size = 0
	_vista.world_3d = get_viewport().world_3d
	add_child(_vista)
	_cam = Camera3D.new()
	# (stretta su chi guarda: lo schermo è piccolo, e la figura deve leggersi da due metri. E più esposta: una telecamera vede al buio)
	_cam.fov = 36.0
	var luce := CameraAttributesPractical.new()
	luce.exposure_multiplier = ESPOSIZIONE
	_cam.attributes = luce
	_cam.far = 14.0
	# (non vede le mani del viewmodel, strato 2)
	_cam.cull_mask = (0xfffff & ~2) | STRATO
	_vista.add_child(_cam)
	_cam.global_transform = Transform3D(Basis.looking_at((guarda + Vector3.UP * 0.9 - angolo).normalized(), Vector3.UP), angolo + _normale * 0.10)
	_corpo = (load(CORPO) as GDScript).new() as Node3D
	_corpo.set(&"solo_ombra", false)
	add_child(_corpo)
	_bimbo = (load(BAMBINO) as PackedScene).instantiate() as Node3D
	_bimbo.set(&"segue_con_la_testa", false)
	_bimbo.set(&"gira_il_corpo", false)
	add_child(_bimbo)
	for r in [_corpo, _bimbo]:
		for n in r.find_children("*", "GeometryInstance3D", true, false):
			Strati.metti(n as GeometryInstance3D, STRATO)
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corpo.visible = false
	_bimbo.visible = false


func _telecamera_di_carta() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.44, 0.32)
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(CARTA)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	# (un filo di luce propria, come gli altri pastelli al buio: nell'angolo non c'è una lampada)
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.22
	m.material_override = mat
	add_child(m)
	m.global_transform = Transform3D(Basis.looking_at(-_normale, Vector3.UP), angolo)
	m.name = "TelecameraDiCarta"
	return m


func pronta() -> bool:
	var g := giocatore()
	return _vista != null and g != null and g.global_position.distance_to(guarda) < 9.0 and GameState.luci == GameState.Luci.PRIMA_DEL_RISVEGLIO \
			and not monitor.mostra_neve_attiva()


func parte() -> void:
	_t = 0.0
	_corpo.visible = true
	_bimbo.visible = true
	if not Vista.vede(_carta):
		_carta.visible = true
	var img := monitor.find_children("*", "TextureRect", true, false)
	if img.is_empty():
		fine()
		return
	_immagine = img[0] as TextureRect
	_tex_prima = _immagine.texture
	_immagine.texture = _vista.get_texture()
	Audio.suona(&"neon_clic", monitor.get_node_or_null(monitor.luce_path), 2.0)
	_scatta()


func _process(delta: float) -> void:
	if not in_corso or _vista == null:
		return
	var g := giocatore()
	if g == null:
		return
	_t += delta
	if not _carta.visible and not Vista.vede(_carta):
		_carta.visible = true
	_scatto += delta
	if _scatto >= 1.0 / AL_SECONDO:
		_segui(g, _scatto)
		_scatto = 0.0
		_scatta()
	if _t >= DURATA:
		_neve()


func _segui(g: Player, dt: float) -> void:
	var v := Vector2(g.velocity.x, g.velocity.z).length()
	_fase += v * dt / 0.75
	_corpo.global_transform = Transform3D(Basis(Vector3.UP, g.yaw), g.global_position)
	var mira := g.water_pack != null and (g.water_pack.is_spraying or g.water_pack.is_sucking)
	_corpo.call(&"posa", &"mira" if mira else (&"cammina" if v > 0.3 else &"fermo"), _fase, clampf(v / 2.0, 0.0, 1.0) if v > 0.3 else 1.0)
	# il bambino sta mezzo passo dietro di te, a sinistra, e tiene il tubo; alla fine guarda in camera
	var dietro := Vector3(sin(g.yaw), 0.0, cos(g.yaw))
	var lato := dietro.cross(Vector3.UP)
	var meta := g.global_position + dietro * 0.52 + lato * 0.30
	_bimbo.global_position = meta if _bimbo.global_position.distance_to(meta) > 2.0 else _bimbo.global_position.lerp(meta, 0.6)
	var voluto := g.yaw + PI
	if _t > DURATA - 3.2:
		var a := angolo - _bimbo.global_position
		voluto = atan2(a.x, a.z)
	_bimbo.global_rotation.y = lerp_angle(_bimbo.global_rotation.y, voluto, 0.5)


func _scatta() -> void:
	var g := giocatore()
	var tubo := monitor.get_node_or_null(monitor.luce_path) as Node3D
	if g == null or tubo == null or not Vista.vede_punto(tubo.global_position):
		return
	_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	var composta := monitor.get_node_or_null(^"Telecamera") as SubViewport
	if composta:
		composta.render_target_update_mode = SubViewport.UPDATE_ONCE


func _neve() -> void:
	in_corso = false
	Audio.suona(&"neon_clic", monitor.get_node_or_null(monitor.luce_path), 2.0)
	monitor.mostra_neve()
	pulisci()
	finito.emit()


## La telecamera di carta resta: è lei che ti riprende.
func pulisci() -> void:
	if _immagine and _tex_prima:
		_immagine.texture = _tex_prima
	if _corpo:
		_corpo.visible = false
		_bimbo.visible = false


func scena_di_prova(g: Player) -> void:
	_monta()
	g.teleport(guarda, 0.0)
	var tubo := monitor.get_node_or_null(monitor.luce_path) as Node3D
	if tubo:
		g.look_at_point(tubo.global_position)
