class_name FotoRicordo
extends Node
## La foto ricordo (torre_inseguimento.md, sezione 4). Alla fine dell'anello una macchina ti ha fotografato: il flash in
## faccia era quello. In fondo al bacino un baracchino la stampa: sei tu, in quel secondo della tua partita, la testa dove
## guardavi davvero, la lancia dov'era, la tua acqua. Una mano alzata contro il flash ti copre la faccia. E lei è lì, con
## la guancia contro la tua tempia e una mano sulla tua spalla. In posa.
## La foto è un fotogramma vero: un mondo a parte con sei metri di tubo, il corpo del giocatore, lei e un faro.

signal scattata(immagine: Image)

const LATO := Vector2i(1024, 1024)
const CARTELLA := "user://foto_ricordo"
const CORPO := "res://assets/models/corpo/corpo_foto.glb"
const DIR := "res://assets/ambiente/serpentone/"

## Quello che si salva al flash (acqua: 0-1 e il colore; sguardo: gradi rispetto al tubo; parete: rad; lancia: gradi).
var dati := {"sguardo": 0.0, "su": 0.0, "parete": 0.0, "acqua": 0.6, "colore": Color(0.35, 0.75, 0.95), "corda": 22.0, "seme": 0}
var texture: ImageTexture
## L'ultima di questa partita (per il riepilogo).
static var ultima: ImageTexture

var _sv: SubViewport
var _lei: MedusaAffacciata


## Al flash: quello che stavi facendo in quel secondo.
func ricorda(p: Player, b: BinarioTubo, corda: float) -> void:
	var avanti := Player._heading(b.tangente(b.s))
	dati["sguardo"] = rad_to_deg(wrapf(p.yaw - avanti, -PI, PI))
	dati["su"] = rad_to_deg(p.pitch)
	dati["parete"] = b.th
	dati["corda"] = corda
	dati["seme"] = randi() % 1000
	if p.water_pack:
		dati["acqua"] = clampf(p.water_pack.tank_amount / p.water_pack.tank_capacity, 0.0, 1.0)


## Monta la scena, aspetta un fotogramma disegnato, e tiene la carta (il riquadro con il bordo di Polaroid).
func scatta() -> Image:
	_monta()
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return null
	_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return null
	await get_tree().process_frame
	if not is_inside_tree():
		return null
	var carta := await _stampa()
	_sv.queue_free()
	_sv = null
	if carta == null or carta.is_empty():
		return null
	texture = ImageTexture.create_from_image(carta)
	ultima = texture
	_salva(carta)
	FotoSpeciali.tieni(&"scivoli", carta)     # (nell'album: interfaccia)
	scattata.emit(carta)
	return carta


func _monta() -> void:
	_sv = SubViewport.new()
	_sv.name = "FotoRicordo"
	_sv.size = LATO
	_sv.own_world_3d = true
	_sv.msaa_3d = Viewport.MSAA_4X
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sv)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.22, 0.30)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.1
	we.environment = env
	_sv.add_child(we)
	# il tubo: sei metri dietro di te, avorio e turchese, bagnato
	var l := PackedVector3Array()
	for i in 40:
		l.append(Vector3(0.0, 0.0, -i * 0.5))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/serpentone/vetroresina.gdshader")
	m.set_shader_parameter(&"rumore", load(DIR + "rumore.jpg"))
	m.set_shader_parameter(&"colore_b", Color(0.16, 0.58, 0.60))
	m.set_shader_parameter(&"fuori", 0.25)
	m.set_shader_parameter(&"corsa_acqua", float(int(dati["seme"]) % 40))
	var tubo := MeshInstance3D.new()
	tubo.mesh = PezziSerpentone.tubo(l, 0.0, 18.0)
	tubo.material_override = m
	_sv.add_child(tubo)
	# il corpo, seduto in corsa verso l'obiettivo (che sta in alto davanti a lui)
	var perno := Node3D.new()
	_sv.add_child(perno)
	perno.position = Vector3(0, 0, -3.0)
	perno.rotation.z = -clampf(float(dati["parete"]), -0.7, 0.7) * 0.6
	var corpo := (load(CORPO) as PackedScene).instantiate() as Node3D
	perno.add_child(corpo)
	corpo.position.y = -BinarioTubo.RAGGIO
	vesti(corpo)
	_posa_corpo(corpo)
	_attrezzi(corpo)
	# lei: la guancia contro la tua tempia, una mano sulla tua spalla. Guarda l'obiettivo
	_lei = MedusaAffacciata.new()
	_lei.model = LeiOblo.MODELLO
	_lei.bell_material = LeiOblo.CAMPANA
	_lei.material_map = LeiOblo.MATERIALI.duplicate()
	_lei.animazioni_inseguimento = true
	_lei.gocce = false
	_sv.add_child(_lei)
	NastriPetto.su(_lei)
	var ap := _lei.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.stop()
		ap.active = false
	var sk := _lei.find_child("Skeleton3D", true, false) as Skeleton3D
	var st := StrozzaTubo.new()
	sk.add_child(st)
	sk.move_child(st, 0)
	if _lei._occhio:
		_lei._occhio.active = false
	for g: MeshInstance3D in _lei.find_children("*", "MeshInstance3D", true, false):
		g.extra_cull_margin = 6.0
	var cam := Camera3D.new()
	cam.fov = 47.0
	_sv.add_child(cam)
	cam.look_at_from_position(Vector3(0.10, 0.46, -0.74), Vector3(-0.06, -0.10, -3.05), Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(-7.0))
	cam.current = true
	_posa_lei(st, corpo, cam)
	# il flash, un filo a destra dell'obiettivo: piatto, bianco caldo, con le ombre dure
	var faro := SpotLight3D.new()
	faro.light_color = Color(1.0, 0.96, 0.88)
	faro.light_energy = 13.0
	faro.spot_range = 14.0
	faro.spot_angle = 52.0
	faro.spot_attenuation = 1.0
	faro.shadow_enabled = true
	faro.shadow_blur = 0.4
	_sv.add_child(faro)
	faro.look_at_from_position(cam.position + Vector3(0.16, 0.10, 0.0), Vector3(0, -0.2, -3.1), Vector3.UP)
	# dietro, il suo rosa
	var rosa := OmniLight3D.new()
	rosa.light_color = Serpentone.ROSA
	rosa.light_energy = 2.2
	rosa.omni_range = 6.0
	_sv.add_child(rosa)
	rosa.position = Vector3(0.0, 0.25, -4.7)


## La testa girata da che parte guardavi, la mano contro il flash.
func _posa_corpo(corpo: Node3D) -> void:
	var sk := corpo.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return
	var gira := clampf(float(dati["sguardo"]), -55.0, 55.0)
	var su := clampf(float(dati["su"]), -20.0, 25.0)
	var t := sk.find_bone("testa")
	if t >= 0:
		sk.set_bone_pose_rotation(t, sk.get_bone_rest(t).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, deg_to_rad(gira * 0.7)) * Quaternion(Vector3.RIGHT, deg_to_rad(-su * 0.5)))


## I materiali del corpo: la cerata arancione delle maniche (squadra mani), il guanto, la pelle, il cappuccio che tiene il
## viso in ombra.
static func vesti(corpo: Node3D) -> void:
	const C := "res://assets/models/corpo/"
	var fatti := {}
	for mi: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var o := mi.mesh.surface_get_material(s)
			var nome := o.resource_name if o else ""
			if not fatti.has(nome):
				var m := StandardMaterial3D.new()
				m.uv1_triplanar = true
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.roughness = 0.4
				match nome:
					"M_giacca":
						m.albedo_texture = load(C + "manica_colore.jpg")
						m.normal_enabled = true
						m.normal_texture = load(C + "manica_normali.png")
						m.normal_scale = 1.3
						m.albedo_color = Color(1.0, 0.74, 0.58)
						m.uv1_scale = Vector3.ONE * 2.6
						m.roughness = 0.46
					"M_guanto":
						m.albedo_texture = load(C + "guanto_colore.jpg")
						m.uv1_scale = Vector3.ONE * 3.0
						m.roughness = 0.75
					"M_pelle":
						m.albedo_color = Color(0.74, 0.50, 0.40)
						m.subsurf_scatter_enabled = true
						m.subsurf_scatter_strength = 0.25
						m.roughness = 0.38
					"M_viso":
						m.albedo_color = Color(0.05, 0.03, 0.03)
						m.roughness = 0.8
					"M_pantaloni":
						m.albedo_color = Color(0.045, 0.055, 0.085)
						m.normal_enabled = true
						m.normal_texture = load(C + "manica_normali.png")
						m.normal_scale = 1.2
						m.uv1_scale = Vector3.ONE * 3.0
						m.roughness = 0.62
					_:
						m.albedo_color = Color(0.02, 0.02, 0.022)
						m.roughness = 0.2
				fatti[nome] = m
			mi.set_surface_override_material(s, fatti[nome])


## Lo zaino sulla schiena e la lancia nella destra, quelli veri del gioco; la tanica col livello e il colore di allora.
func _attrezzi(corpo: Node3D) -> void:
	var zaino := (load("res://assets/models/zaino/zaino_opzione2/zaino_opzione2.gltf") as PackedScene).instantiate() as Node3D
	corpo.add_child(zaino)
	var sch := corpo.find_child("Schiena", true, false) as Node3D
	if sch:
		var su := sch.global_basis.orthonormalized()
		# (Y del modello lungo la schiena, il davanti contro il busto)
		var y := su.y if absf(su.y.y) > absf(su.z.y) else su.z
		y = y if y.y > 0.0 else -y
		var z := (Vector3.BACK - y * Vector3.BACK.dot(y)).normalized()
		zaino.global_transform = Transform3D(Basis(y.cross(z), y, z), sch.global_position - y * 0.12 - z * 0.24)
	var presa := corpo.find_child("Presa", true, false) as Node3D
	var lancia := (load("res://scenes/player/lance/lancia_c1.tscn") as PackedScene).instantiate() as Node3D
	corpo.add_child(lancia)
	if presa:
		var g := deg_to_rad(clampf(float(dati["sguardo"]), -40.0, 40.0) * 0.4)
		var b := Basis(Vector3.UP, PI + 0.22 + g) * Basis(Vector3.RIGHT, 0.24)
		lancia.global_transform = Transform3D(b.scaled(Vector3.ONE * 0.75), presa.global_position - b * Vector3(0.0028, -0.235, 0.49) * 0.75)
	# il segno di lei al polso sinistro: la frustata di puntini rosa, accesa
	var polso := corpo.find_child("Polso", true, false) as Node3D
	if polso:
		var pal := SphereMesh.new()
		pal.radius = 0.0058
		pal.height = 0.0116
		pal.radial_segments = 10
		pal.rings = 5
		var mp := StandardMaterial3D.new()
		mp.albedo_color = Serpentone.ROSA
		mp.emission_enabled = true
		mp.emission = Serpentone.ROSA
		mp.emission_energy_multiplier = 2.4
		pal.material = mp
		var y := polso.global_basis.y.normalized()
		var x := y.cross(Vector3.BACK).normalized()
		for i in 13:
			var a := lerpf(-1.9, 1.9, i / 12.0)
			var pt := MeshInstance3D.new()
			pt.mesh = pal
			corpo.add_child(pt)
			pt.global_position = polso.global_position + (x * sin(a) + x.cross(y) * cos(a) * -1.0) * 0.035 + y * (0.004 + 0.018 * sin(i * 1.1) * 0.5 - 0.02 * absf(a) * 0.5)
			pt.scale = Vector3.ONE * (0.7 + 0.6 * absf(sin(i * 2.3)))
	if lancia.has_method(&"set_level"):
		lancia.call(&"set_level", float(dati["acqua"]))


func _posa_lei(st: StrozzaTubo, corpo: Node3D, cam: Camera3D) -> void:
	var viso := corpo.find_child("Tempia", true, false) as Node3D
	var spalla := corpo.find_child("Spalla", true, false) as Node3D
	var tempia := viso.global_position if viso else Vector3(-0.1, -0.05, -3.0)
	var sp := spalla.global_position if spalla else Vector3(0.18, -0.25, -3.0)
	st.modo = StrozzaTubo.Modo.APERTE
	st.tempo = float(dati["seme"])
	var z := (cam.global_position - tempia)
	z.y = 0.0
	z = z.normalized()
	var b := Basis(Vector3.UP.cross(z), Vector3.UP, z)
	# il centro del suo viso (3,93 m sopra l'origine, 11 cm avanti) accanto e un poco dietro alla tua tempia
	var centro := tempia + b.x * -0.33 + Vector3.UP * 0.05 - z * 0.12
	st.posto = Transform3D(b, Vector3.ZERO)
	st.posto.origin = centro - b * Vector3(0.0, 3.86, 0.36)
	st.foto = 1.0
	st.apertura = 0.0
	st.guida = 1.0
	# la destra (.R sta a -x di lei) lontana, sulla parete; la sinistra (.L, +x) ti passa dietro e si posa sulla spalla
	st.guida_polso = [sp + b.x * 0.045 + Vector3.UP * 0.165 - z * 0.03, centro + Vector3(0, -0.42, 0) - b.x * 0.30 + z * 0.25]
	st.guida_dir = [(z * 0.86 - Vector3.UP * 0.42 + b.x * 0.16).normalized(), (z * 0.4 + Vector3.UP * 0.9).normalized()]
	st.guida_dorso = [(Vector3.UP * 0.90 + z * 0.42).normalized(), -z]
	st.guida_dita = [0.36, 0.12]
	st.bersaglio = cam.global_position
	_lei.global_position = centro
	var vivo: Object = CorpoLei.di(_lei)
	if vivo:
		vivo.call(&"stato", &"tenera", 0.0)


## La stampa: la foto nella cornice delle Polaroid (1024 x 1245), in un secondo passaggio.
func _stampa() -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(1024, 1245)
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var r := ColorRect.new()
	r.size = Vector2(1024, 1245)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/serpentone/stampa_foto.gdshader")
	m.set_shader_parameter(&"foto", _sv.get_texture())
	m.set_shader_parameter(&"rumore", load(DIR + "rumore.jpg"))
	m.set_shader_parameter(&"seme", float(int(dati["seme"]) % 97))
	r.material = m
	sv.add_child(r)
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return null
	await RenderingServer.frame_post_draw
	var im := sv.get_texture().get_image()
	sv.queue_free()
	return im


func _salva(carta: Image) -> void:
	DirAccess.make_dir_recursive_absolute(CARTELLA)
	var nome := "%s/foto_%s.jpg" % [CARTELLA, Time.get_datetime_string_from_system().replace(":", "-")]
	carta.save_jpg(nome, 0.92)
