class_name DoppioAcqua
extends Node3D
## Nell'acqua succede prima: per tutto l'avviso (3,5 s) il riflesso la mostra già mentre esce, capovolta, e sopra l'acqua
## non c'è nessuno. Quando esce davvero, la realtà la raggiunge e il doppio svanisce.
## È una copia di lei senza script né suoni, sullo strato 11: la vede solo la camera del riflesso. Figlio di LinguaAcqua,
## che lo chiama a ogni inizio di avviso. Solo dove lei esce intera, col giocatore vicino, mai nelle pozze opache.
## Interruttore: DoppioAcqua.attivo = false.

const STRATO := 1 << 10
const ANIM := &"inseguimento/sale_dall_acqua"
const FERMA := &"inseguimento/incombe"
## Quanto si vedono i suoi colori nello specchio. Uno specchio vero ne darebbe il 3%: non la vedrebbe nessuno.
const FORZA := 0.22
const DISTANZA := 9.0
## Nel riflesso resta più bassa di quella vera (m): il viso finisce dove guarda chi sta sul bordo, non fuori quadro.
const ABBASSA := 3.0
const PELLE := preload("res://addons/acqua/shaders/doppio_lei.gdshader")
## Oltre questa torbidità (1/m) l'acqua è un liquido opaco e non fa da specchio.
const TORBIDA := 2.0

static var attivo := true

var viewport: SubViewport
var camera: Camera3D
var in_corso := false
var _copia: Node3D
var _ap: AnimationPlayer
var _luce: OmniLight3D
var _massa: Node
var _pelli: Array[ShaderMaterial] = []
var _quanto := 0.0
var _via := false


## Vero se qui il doppio ha senso: acqua scura, lei intera, il giocatore vicino.
func puo(specchio: Node, massa: Node, occhi: Vector3, dove: Vector3) -> bool:
	return attivo and massa != null and specchio.get(&"modo") == 0 and massa.material != null \
			and (massa.style == null or massa.style.turbidity < TORBIDA) \
			and Vector2(occhi.x - dove.x, occhi.z - dove.z).length() < DISTANZA


## Comincia: [param lei] è quella vera (nascosta), [param dove] il punto d'uscita, [param verso] chi guarda.
func comincia(lei: Node3D, massa: Node, dove: Vector3, verso: Vector3, profonda := 5.0) -> void:
	_prepara(lei)
	if _copia == null or _ap == null or not _ap.has_animation(ANIM):
		return
	_massa = massa
	_copia.global_position = dove + Vector3.DOWN * ABBASSA
	for m in _pelli:
		m.set_shader_parameter(&"quota", massa.level + 0.01)
	var g := Vector3(verso.x, dove.y - ABBASSA, verso.z)
	if g.distance_to(_copia.global_position) > 0.1:
		_copia.look_at(g, Vector3.UP, true)
	_luce.position = Vector3(0.3, 4.2, 1.5)
	_ap.play(ANIM)
	_ap.seek(_parte(profonda), true)
	_ap.queue(FERMA)
	visible = true
	in_corso = true
	_via = false
	_quanto = 0.0
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	massa.material.set_shader_parameter(&"doppio_tex", viewport.get_texture())


## La realtà l'ha raggiunta (o l'avviso si è annullato): svanisce in [param secondi].
func finisci() -> void:
	_via = true


func _process(delta: float) -> void:
	if not in_corso:
		return
	if not is_instance_valid(_massa):
		_spegni()
		return
	_quanto = move_toward(_quanto, 0.0 if _via else 1.0, delta / (0.12 if _via else 0.6))
	_massa.material.set_shader_parameter(&"doppio", _quanto * FORZA)
	if _via and _quanto <= 0.0:
		_spegni()
		return
	_specchia()


func _spegni() -> void:
	in_corso = false
	visible = false
	if viewport:
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(_massa) and _massa.material:
		_massa.material.set_shader_parameter(&"doppio", 0.0)
	if _ap:
		_ap.stop()


func _prepara(lei: Node3D) -> void:
	if _copia and is_instance_valid(_copia):
		return
	var ap := lei.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		return
	# il modello com'è, senza script, segnali e gruppi: niente canto, niente gocce, nessuno la conta come lei
	_copia = Node3D.new()
	_copia.name = "Copia"
	add_child(_copia)
	var corpo := ap.get_parent().duplicate(0) as Node3D
	_copia.add_child(corpo)
	for n in corpo.find_children("*", "", true, false) + [corpo]:
		if n is GeometryInstance3D:
			Strati.metti(n as GeometryInstance3D, STRATO)   # solo la camera del riflesso
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if n is MeshInstance3D and n.mesh:
				for i in n.mesh.get_surface_count():
					var suo: Material = n.material_override if n.material_override else n.get_active_material(i)
					n.set_surface_override_material(i, _pelle(suo))
				n.material_override = null
			if String(n.name).contains("Cornea"):
				n.visible = false       # è vetro: qui coprirebbe l'occhio
		elif n is Light3D or n is AudioStreamPlayer3D or n is GPUParticles3D or n is CollisionObject3D:
			n.queue_free()
	_ap = corpo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_luce = OmniLight3D.new()
	_luce.light_color = Color(1.0, 0.78, 0.88)
	_luce.light_energy = 3.0
	_luce.omni_range = 7.0
	_luce.layers = STRATO      # strati: fuori scena (la camera dello specchio vede solo questo, lampade comprese)
	_luce.light_cull_mask = STRATO   # strati: fuori scena
	_luce.shadow_enabled = false
	_luce.light_volumetric_fog_energy = 0.0
	_copia.add_child(_luce)
	viewport = SubViewport.new()
	viewport.name = "Specchio"
	viewport.size = [Vector2i(480, 270), Vector2i(720, 405), Vector2i(960, 540)][clampi(WaterManager.quality, 0, 2)]
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X if WaterManager.quality > 0 else Viewport.MSAA_2X
	viewport.use_hdr_2d = true
	viewport.positional_shadow_atlas_size = 0
	viewport.audio_listener_enable_3d = false
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	camera = Camera3D.new()
	camera.cull_mask = STRATO
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.3, 0.4)
	env.ambient_light_energy = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	camera.environment = env
	viewport.add_child(camera)
	camera.current = true
	process_priority = 100000


func _pelle(suo: Material) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PELLE
	if suo is BaseMaterial3D:
		var b := suo as BaseMaterial3D
		if b.albedo_texture:
			m.set_shader_parameter(&"colore_tex", b.albedo_texture)
		m.set_shader_parameter(&"colore", b.albedo_color)
		m.set_shader_parameter(&"ruvida", b.roughness)
		if b.emission_enabled and b.emission_texture:
			m.set_shader_parameter(&"luce_tex", b.emission_texture)
			m.set_shader_parameter(&"luce", minf(b.emission_energy_multiplier, 1.5))
	elif suo is ShaderMaterial:
		# i materiali di lei (assets/models/medusa): stessi nomi per tutti
		var t: Variant = suo.get_shader_parameter(&"tex_colore")
		if t == null:
			t = suo.get_shader_parameter(&"tex_calmo")      # l'occhio
		if t is Texture2D:
			m.set_shader_parameter(&"colore_tex", t)
		else:
			m.set_shader_parameter(&"colore", Color(0.9, 0.35, 0.6))    # la campana, che è vetro rosa
		var l: Variant = suo.get_shader_parameter(&"tex_luce")
		if l is Texture2D:
			m.set_shader_parameter(&"luce_tex", l)
			m.set_shader_parameter(&"luce", 0.8)
	_pelli.append(m)
	return m


## Il tempo della salita da cui parte anche quella vera (AcquaDiLei: nascosta a [param profonda] m sotto il pelo).
func _parte(profonda: float) -> float:
	var a := _ap.get_animation(ANIM)
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_POSITION_3D and String(a.track_get_path(i)).ends_with(":radice"):
			var n := a.track_get_key_count(i)
			var su: float = (a.track_get_key_value(i, n - 1) as Vector3).y
			for k in n:
				if (a.track_get_key_value(i, k) as Vector3).y >= su - profonda:
					return a.track_get_key_time(i, k)
	return 0.0


func _specchia() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	# chi guarda non vede mai la copia
	c.cull_mask &= ~STRATO
	var t := c.global_transform
	var p := t.origin
	p.y = 2.0 * _massa.level - p.y
	var bx := t.basis.x
	var by := t.basis.y
	var bz := t.basis.z
	bx.y = -bx.y
	by.y = -by.y
	bz.y = -bz.y
	camera.global_transform = Transform3D(Basis(-bx, by, bz), p)
	camera.fov = c.fov
	camera.near = c.near
	camera.far = c.far
	camera.keep_aspect = c.keep_aspect
