class_name FinaleCulla
extends Node3D
## «Tutti giù per terra»: il finale, dal clic della lanterna al titolo (docs/visione/DECISIONI.md, «Il finale, secondo per secondo»).
##
##   var f := FinaleCulla.nuovo()
##   stanza.add_child(f)          origine sul pavimento al centro del portello, -Z verso il fondo, +X a destra
##   await f.parti()              fa tutto, dalla girata al nero; alla fine emette [signal finito]
##
## Una fase per riga, ognuna col suo interruttore ([member spente]): una riga spenta si salta e le altre non se ne accorgono.
## F9 «Finale, passo per passo» parte da scenes/racconto/finale_passo.tscn.

signal fase_cambiata(fase: StringName)
signal finito

const FASI: Array[StringName] = [&"girata", &"foglio", &"girotondo", &"giu", &"barca", &"foto", &"culla", &"quiete", &"mani", &"tocchi", &"flash", &"fotografia"]
## Le fasi che si possono saltare (le altre servono per arrivare in fondo).
const SALTABILI: Array[StringName] = [&"foglio", &"girotondo", &"giu", &"foto", &"mani", &"tocchi", &"flash", &"fotografia"]

## La stanza (m), dal portello: mezza larghezza, muro di fondo, soffitto.
const MEZZA := 3.2
const FONDO := 9.5
const ALTA := 2.75
## Fin qui la stanza è un corridoio largo 2,8 m (il primo tratto della camera stagna).
const INIZIO := 3.0
## Dove sta chi gioca, e dove sta il centro della barca.
const TU := Vector3(0, 0, -4.1)
const BARCA := Vector3(0, 0, -7.45)
const RAGGIO := 0.93
## L'ombra piccola sta un passo più in fuori, così sul muro ci sta tutta intera (e le altre no).
const RAGGIO_OMBRA := 1.16
const LANTERNA := 9.5
## Un passo per nota: la ninna nanna va a 89,7 battiti, una nota ogni battito e mezzo.
const PASSO := 60.0 / 89.7 * 1.6
## Il vetro tondo in fondo: la cornice d'ottone (raggio 0,80) resta 2 cm sotto il soffitto, che sta a 2,75.
const OBLO := Vector3(0, 1.93, -9.44)
const FOGLIO_FOV := 55.0
const DB_MIEI := -4.0
const CALDA := Color(1.0, 0.66, 0.32)
const ROSA := Color(1.0, 0.30, 0.62)
const TURCHESE := Color(0.20, 0.95, 0.88)
## I posti accanto alla barca, tre per parte (x, z dal centro): cubo, agnellino, rosso, verde, viola, blu. L'agnellino sta a
## sinistra del cuscino, il verde (il guanto di gomma) a destra.
const POSTI := [Vector2(-1.02, -0.95), Vector2(-0.98, 0.42), Vector2(-1.06, -0.30), Vector2(1.00, 0.36), Vector2(1.06, -0.40), Vector2(1.02, -1.12)]
## Il semicerchio del foglio (x, z dal giocatore), prima di prendersi per mano.
const DAVANTI := [Vector2(-0.10, -1.35), Vector2(0.86, -1.55), Vector2(-1.15, -1.95), Vector2(1.62, -2.25), Vector2(-0.45, -2.55), Vector2(0.62, -2.75)]

const SUONI: Dictionary = preload("res://addons/audio/catalogo.gd").SUONI

static var spente := {}

var fase := &""
var attori: Array[AttoreFinale] = []
var barca: BarcaCulla
var foto: Node3D
## Da quanti secondi si è nella fase della barca coi comandi in mano.
var attesa := 0.0
## Per le prove: chi si sdraia da solo dopo tanti secondi (0: mai, aspetta il giocatore).
var da_solo := 0.0

var _anello: Node3D
var _ombra_piccola: MeshInstance3D
var _lanterna: OmniLight3D
var _lanterna_corpo: Node3D
var _lampada_barca: SpotLight3D
var _rosa: OmniLight3D
var _flash: SpotLight3D
var _mare: ShaderMaterial
var _teli: Array[ShaderMaterial] = []
var _nero: ColorRect
var _tanica: Node3D
var _foglio: DisegnoBambino
var _pl: Player
## Arrivare in fondo conta come partita finita (FotoNera.finita). Falso nelle prove.
var conta := true
var _velocita := []
var _vm: Node3D
var _uso: Interactable
var _usato := false
var _posa_letto := Transform3D()
var _a_letto := false
var _yaw0 := 0.0
var _pitch0 := 0.0
var _finestra := 0.0
var _giro := 0.0
var _tenuti := 0.0
var _chino := 0.0            # quanto si abbassano gli occhi, da sdraiati (rad)
var _rosa_vuole := 0.0


static func nuovo() -> FinaleCulla:
	var f := FinaleCulla.new()
	f.name = "FinaleCulla"
	return f


func _ready() -> void:
	_costruisci()


func _attiva(quale: StringName) -> bool:
	return not (quale in SALTABILI and spente.get(quale, false))


# ------------------------------------------------------------------ la scena
func _costruisci() -> void:
	_anello = Node3D.new()
	_anello.name = "Girotondo"
	_anello.position = TU
	add_child(_anello)
	for i in 6:
		var a := AttoreFinale.crea(i)
		a.visible = false
		a.position = TU + Vector3(DAVANTI[i].x, 0, DAVANTI[i].y)
		add_child(a)
		_voltati(a, TU)
		attori.append(a)
	_ombra_piccola = OmbreBambini.crea(&"balena", Vector2(0.30, 0.44), true)
	_ombra_piccola.visible = false
	_anello.add_child(_ombra_piccola)
	# la lanterna per terra, sotto i tuoi occhi: ogni ombra cade esattamente dietro al suo bambino
	_lanterna_corpo = _crea_lanterna()
	_lanterna_corpo.position = TU + Vector3(0, 0, 0)
	add_child(_lanterna_corpo)
	_lanterna = OmniLight3D.new()
	_lanterna.light_color = CALDA
	_lanterna.omni_range = 11.0
	_lanterna.omni_attenuation = 0.5
	_lanterna.light_energy = 0.0
	_lanterna.shadow_enabled = true
	_lanterna.shadow_bias = 0.03
	_lanterna.shadow_blur = 1.4
	_lanterna.light_size = 0.035
	_lanterna.position = TU + Vector3(0, 0.17, 0)
	add_child(_lanterna)
	barca = BarcaCulla.new()
	barca.name = "Barca"
	barca.position = BARCA
	barca.visible = false
	add_child(barca)
	# la seconda lanterna: appesa al soffitto fra le due corde, un cono sul lenzuolo
	_lampada_barca = SpotLight3D.new()
	_lampada_barca.light_color = CALDA.lerp(Color.WHITE, 0.15)
	_lampada_barca.light_energy = 0.0
	_lampada_barca.spot_range = 5.0
	_lampada_barca.spot_angle = 58.0
	_lampada_barca.spot_attenuation = 0.8
	_lampada_barca.shadow_enabled = true
	_lampada_barca.position = BARCA + Vector3(0.0, 2.58, 0.35)
	_lampada_barca.rotation.x = -PI / 2.0
	add_child(_lampada_barca)
	_rosa = OmniLight3D.new()
	_rosa.light_color = ROSA
	_rosa.light_energy = 0.0
	_rosa.omni_range = 5.5
	_rosa.omni_attenuation = 0.9
	add_child(_rosa)
	_flash = SpotLight3D.new()
	_flash.light_color = Color(0.92, 0.96, 1.0)
	_flash.light_energy = 0.0
	_flash.spot_range = 14.0
	_flash.spot_angle = 56.0
	_flash.spot_attenuation = 0.35
	_flash.shadow_enabled = true
	add_child(_flash)
	_teli_bianchi()
	_barchette()
	_oblo()
	_tanica = _crea_tanica()
	_tanica.visible = false
	add_child(_tanica)
	foto = FotoNera.oggetto()
	FotoNera.in_mano(foto)
	foto.visible = false
	add_child(foto)
	var cl := CanvasLayer.new()
	cl.layer = 44     # (sotto la Lente: dopo il flash, sul nero resta l'impronta delle ombre)
	_nero = ColorRect.new()
	_nero.color = Color(0, 0, 0, 0)
	_nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_nero)
	add_child(cl)
	_uso = Interactable.new()
	_uso.name = "Letto"
	_uso.enabled = false
	_uso.prompt = tr("Sdraiati")
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.5, 0.9, 2.9)
	forma.shape = b
	_uso.add_child(forma)
	_uso.position = BARCA + Vector3(0, 0.95, 0)
	_uso.interacted.connect(func(_chi: Node): _usato = true)
	add_child(_uso)


func _crea_lanterna() -> Node3D:
	var n := Node3D.new()
	n.name = "Lanterna"
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.10, 0.09, 0.08)
	ferro.metallic = 0.7
	ferro.roughness = 0.5
	var vetro := StandardMaterial3D.new()
	vetro.albedo_color = Color(0.3, 0.2, 0.1)
	vetro.emission_enabled = true
	vetro.emission = CALDA
	vetro.emission_energy_multiplier = 0.0
	n.set_meta(&"vetro", vetro)
	for p: Array in [[0.055, 0.03, 0.015, ferro], [0.040, 0.10, 0.08, vetro], [0.050, 0.02, 0.14, ferro], [0.018, 0.03, 0.165, ferro]]:
		var c := CylinderMesh.new()
		c.bottom_radius = p[0]
		c.top_radius = float(p[0]) * (0.86 if p[3] == vetro else 0.8)
		c.height = p[1]
		c.radial_segments = 20
		var m := MeshInstance3D.new()
		m.mesh = c
		m.position.y = p[2]
		m.material_override = p[3]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	return n


## La tanica appesa. Se la squadra meccaniche dà la sua (WaterPack.copia_appesa) si usa quella; origine sulla cinghia.
func _crea_tanica() -> Node3D:
	var n := Node3D.new()
	n.name = "Tanica"
	var acqua := StandardMaterial3D.new()
	acqua.albedo_color = Color(0.20, 0.05, 0.11, 0.80)
	acqua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	acqua.roughness = 0.12
	acqua.emission_enabled = true
	acqua.emission = ROSA
	acqua.emission_energy_multiplier = 0.0
	n.set_meta(&"acqua", acqua)
	var gomma: Material = Superfici.materiale("gomma", "finale", {"proiezione": 1})
	var plastica: Material = Superfici.materiale("plastica", "finale", {"tinta": Color(0.55, 0.20, 0.05), "proiezione": 1})
	var pezzi := [[CapsuleMesh.new(), Vector3(0, -0.36, 0), acqua], [CylinderMesh.new(), Vector3(0, -0.165, 0), plastica], [CylinderMesh.new(), Vector3(0, -0.56, 0), plastica], [TorusMesh.new(), Vector3(0, -0.075, 0), gomma]]
	(pezzi[0][0] as CapsuleMesh).radius = 0.085
	(pezzi[0][0] as CapsuleMesh).height = 0.42
	for i: int in [1, 2]:
		var c := pezzi[i][0] as CylinderMesh
		c.top_radius = 0.075 if i == 1 else 0.092
		c.bottom_radius = 0.092 if i == 1 else 0.080
		c.height = 0.075
	(pezzi[3][0] as TorusMesh).inner_radius = 0.062
	(pezzi[3][0] as TorusMesh).outer_radius = 0.076
	for p: Array in pezzi:
		var m := MeshInstance3D.new()
		m.mesh = p[0]
		m.position = p[1]
		m.material_override = p[2]
		if p[0] is TorusMesh:
			m.rotation.x = PI / 2.0
		n.add_child(m)
	return n


func _teli_bianchi() -> void:
	var tex: Texture2D = load("res://assets/racconto/soffitto_bianco.png")
	# soffitto, due fianchi, fondo: [misura, posizione, base, spostamento, da dove arriva l'acqua (locale), quanto è lontano il centro]
	for t: Array in [
			[Vector2(MEZZA * 2.0, FONDO - INIZIO), Vector3(0, ALTA - 0.006, -(FONDO + INIZIO) * 0.5), Basis(Vector3.RIGHT, PI / 2.0), Vector2(0.13, 0.31), 1.0],
			[Vector2(FONDO - INIZIO, ALTA), Vector3(-MEZZA + 0.006, ALTA * 0.5, -(FONDO + INIZIO) * 0.5), Basis(Vector3.UP, PI / 2.0), Vector2(0.55, 0.12), 0.0],
			[Vector2(FONDO - INIZIO, ALTA), Vector3(MEZZA - 0.006, ALTA * 0.5, -(FONDO + INIZIO) * 0.5), Basis(Vector3.UP, -PI / 2.0), Vector2(0.21, 0.63), 0.0],
			[Vector2(MEZZA * 2.0, ALTA), Vector3(0, ALTA * 0.5, -FONDO + 0.012), Basis.IDENTITY, Vector2(0.77, 0.40), 0.0]]:
		var q := QuadMesh.new()
		q.size = t[0]
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/racconto/finale/soffitto_bianco.gdshader")
		m.set_shader_parameter(&"disegni", tex)
		m.set_shader_parameter(&"sposta", t[3])
		m.set_shader_parameter(&"bagnato", 0.0)
		m.set_meta(&"soffitto", t[4])
		if float(t[4]) > 0.5:
			m.set_shader_parameter(&"nasce", Vector3(0, float((t[0] as Vector2).y) * 0.5, 0))
			m.set_shader_parameter(&"lontano", (t[0] as Vector2).y * 1.02)
		else:
			m.set_shader_parameter(&"nasce", Vector3(0, -ALTA * 0.5 - 2.0, 0))
			m.set_shader_parameter(&"lontano", ALTA + 2.6)
		var arr := q.get_mesh_arrays()
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in uv.size():
			uv[i] = uv[i] * (t[0] as Vector2) / 4.6
		arr[Mesh.ARRAY_TEX_UV] = uv
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "Bianchi"
		mi.mesh = am
		mi.material_override = m
		mi.transform = Transform3D(t[2], t[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_teli.append(m)


## Per terra, lungo i muri, le loro barchette di carta: tutte con la prua al vetro tondo.
func _barchette() -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 8
	var flotta: GDScript = preload("res://scripts/racconto/sala/flotta.gd")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = flotta.barchetta(0.17)
	mm.instance_count = 34
	for i in mm.instance_count:
		var lato := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(lato * caso.randf_range(2.05, MEZZA - 0.18), 0.001, -caso.randf_range(INIZIO + 0.3, FONDO - 0.3))
		var verso := (Vector3(OBLO.x, 0, OBLO.z - 1.0) - p).normalized().rotated(Vector3.UP, caso.randf_range(-0.16, 0.16))
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(verso).scaled(Vector3.ONE * caso.randf_range(0.8, 1.15)), p))
	var m := MultiMeshInstance3D.new()
	m.name = "Barchette"
	m.multimesh = mm
	m.material_override = flotta._carta(Color(0.70, 0.68, 0.62))
	add_child(m)


func _oblo() -> void:
	var d := MeshInstance3D.new()
	d.name = "Luna"
	var q := QuadMesh.new()
	q.size = Vector2(1.12, 1.12)
	d.mesh = q
	_mare = ShaderMaterial.new()
	_mare.shader = preload("res://scripts/racconto/finale/luna_oblo.gdshader")
	_mare.set_shader_parameter(&"iride", load("res://assets/models/medusa/occhio_bulbo_calmo.png"))
	_mare.set_shader_parameter(&"forza", 0.0)
	d.material_override = _mare
	d.position = OBLO
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(d)
	# la cornice d'ottone coi dadi copre gli angoli del quadrato
	var ottone: Material = Superfici.materiale("ottone", "finale", {"tinta": Color(0.42, 0.31, 0.17), "proiezione": 1})
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anello := TorusMesh.new()
	anello.inner_radius = 0.50
	anello.outer_radius = 0.80
	anello.rings = 48
	anello.ring_segments = 12
	st.append_from(anello, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3(1, 1, 0.42)), Vector3.ZERO))
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var c := CylinderMesh.new()
		c.top_radius = 0.018
		c.bottom_radius = 0.022
		c.height = 0.03
		c.radial_segments = 6
		st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(cos(a) * 0.65, sin(a) * 0.65, 0.065)))
	var m := MeshInstance3D.new()
	m.name = "Cornice"
	m.mesh = st.commit()
	m.material_override = ottone
	m.position = OBLO + Vector3(0, 0, 0.0)
	add_child(m)


# ------------------------------------------------------------------ attrezzi
## La lancia via dalla vista (o di nuovo in mano): col corpo della squadra mani si appende, senza si nasconde.
func _lancia_via(si: bool) -> void:
	var c := Corpo.di(_pl)
	if c:
		c.lancia(Corpo.Lancia.APPESA if si else Corpo.Lancia.AUTO)
	if _vm:
		_vm.visible = not si


func _voltati(a: Node3D, verso: Vector3) -> void:
	var d := verso - a.position
	a.rotation.y = atan2(d.x, d.z)


func _metti_fase(f: StringName) -> void:
	fase = f
	fase_cambiata.emit(f)


func _dopo(s: float) -> void:
	await get_tree().create_timer(maxf(s, 0.001), false).timeout


## Un suono del finale: quello del catalogo se audio l'ha messo, se no il mio (res://audio/finale), se no un ripiego.
func _suona(nome: StringName, dove: Vector3, riserva := &"", db := 0.0, tono := 1.0) -> void:
	if SUONI.has(nome):
		Audio.suona(nome, to_global(dove), db)
		return
	var mio := "res://audio/finale/%s.ogg" % nome
	if ResourceLoader.exists(mio):
		var p := AudioStreamPlayer3D.new()
		p.stream = load(mio)
		p.volume_db = db + DB_MIEI
		p.unit_size = 4.0
		p.bus = &"Effetti"
		p.finished.connect(p.queue_free)
		add_child(p)
		p.position = dove
		p.play()
	elif riserva != &"":
		Audio.suona(riserva, to_global(dove), db, tono)


## Piedi fermi e sguardo libero.
func _fermo(si: bool) -> void:
	if _pl == null:
		return
	if si and _velocita.is_empty():
		_velocita = [_pl.walk_speed, _pl.run_speed, _pl.crouch_speed, _pl.jump_height]
		_pl.walk_speed = 0.0
		_pl.run_speed = 0.0
		_pl.crouch_speed = 0.0
		_pl.jump_height = 0.0
	elif not si and not _velocita.is_empty():
		_pl.walk_speed = minf(float(_velocita[0]), 1.9)
		_pl.run_speed = minf(float(_velocita[0]), 1.9)
		_pl.crouch_speed = float(_velocita[2])
		_velocita.clear()


func _porta(dove: Vector3, secondi: float) -> void:
	var da := _pl.global_position
	var a := to_global(dove)
	a.y = da.y
	create_tween().tween_method(func(k: float):
		if is_instance_valid(_pl):
			_pl.global_position = da.lerp(a, k), 0.0, 1.0, secondi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Porta lo sguardo verso un punto (locale), senza strappi.
func _sguardo(punto: Vector3, secondi: float) -> void:
	var d := to_global(punto) - _pl.get_eye_position()
	var y0 := _pl.yaw
	var p0 := _pl.pitch
	var y1 := y0 + angle_difference(y0, atan2(-d.x, -d.z))
	var p1 := atan2(d.y, Vector2(d.x, d.z).length())
	var t := create_tween()
	t.tween_method(func(k: float): _pl.set_look(lerpf(y0, y1, k), lerpf(p0, p1, k)), 0.0, 1.0, secondi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished


func _guarda_dentro() -> bool:
	return (global_basis.inverse() * _pl.get_aim_direction()).z < -0.55


func _accendi_lanterna(energia: float) -> void:
	_lanterna.light_energy = energia
	(_lanterna_corpo.get_meta(&"vetro") as StandardMaterial3D).emission_energy_multiplier = 2.6 * energia / LANTERNA


## I sei in fila dietro al giocatore, per lo specchio del portello (squadra tunnel).
func sagome_per_lo_specchio(si: bool) -> void:
	for i in 6:
		attori[i].visible = si
		attori[i].position = TU + Vector3(-1.25 + 0.5 * i, 0, -1.7 - 0.12 * absf(i - 2.5)) if si else TU + Vector3(DAVANTI[i].x, 0, DAVANTI[i].y)
		_voltati(attori[i], Vector3.ZERO)


# ------------------------------------------------------------------ la partitura
## Dal silenzio dopo lo specchio al nero del titolo. [param da]: la fase da cui cominciare (F9, prove).
func parti(da := &"girata") -> void:
	_pl = GameState.player
	if _pl == null or not is_instance_valid(_pl):
		finito.emit()
		return
	_vm = _pl.get_node_or_null(^"Head/Camera3D/ViewModel") as Node3D
	FotoNera.tappa(&"finale")
	_senza_hud()
	sagome_per_lo_specchio(false)     # (dopo lo specchio tornano nel semicerchio, al buio, fino al clic)
	_prepara_fino_a(da)
	var i0 := maxi(FASI.find(da), 0)
	for i in range(i0, FASI.size()):
		if not is_inside_tree() or not is_instance_valid(_pl):
			return
		if _attiva(FASI[i]):
			_metti_fase(FASI[i])
			await call("_fase_" + String(FASI[i]))
		else:
			_salta(FASI[i])
	_metti_fase(&"fine")
	_senza_hud(false)
	if conta:
		FotoNera.finita()     # (chi ricomincia da qui in poi ha un'altra foto in tasca)
	finito.emit()


## Mette la scena com'è all'inizio della fase [param da].
func _prepara_fino_a(da: StringName) -> void:
	var n := FASI.find(da)
	if n <= 0:
		return
	for a in attori:
		a.visible = true
	_accendi_lanterna(LANTERNA)
	_lancia_via(not (n >= FASI.find(&"barca") and n < FASI.find(&"culla")))
	_pl.teleport(to_global(TU), global_rotation.y)
	_fermo(true)
	_pl.set_look(global_rotation.y, deg_to_rad(-13.0))
	if n >= FASI.find(&"girotondo"):
		_in_cerchio(0.0)
	if n >= FASI.find(&"giu"):
		_tenuti = 1.0
		_ombra_piccola.visible = true
		_in_cerchio(_angolo_buco() if n == FASI.find(&"giu") else 0.0)
	if n >= FASI.find(&"foto"):
		_salta(&"barca")
	if n >= FASI.find(&"quiete"):
		_salta(&"culla")
	if n >= FASI.find(&"mani"):
		_salta(&"quiete")


## Che cosa deve essere vero dopo una fase saltata.
func _salta(f: StringName) -> void:
	match f:
		&"barca":
			_ombra_piccola.visible = false
			_accendi_lanterna(2.4)
			barca.visible = true
			_lampada_barca.light_energy = 5.5
			_mare.set_shader_parameter(&"forza", 0.55)
			for i in 6:
				attori[i].mani(Vector3.ZERO, Vector3.ZERO, 0.0)
				attori[i].metti(&"giu", 0.0)
				attori[i].position = _posto(i)
				_voltati(attori[i], BARCA + Vector3(0, 0, 0.6))
			_fermo(false)
		&"culla":
			_a_letto = true
			_appendi()
			_yaw0 = _pl.yaw
			_pitch0 = _pl.pitch
			_pl.teleport(to_global(BARCA + Vector3(0, 0, 1.9)), global_rotation.y)
			_fermo(true)
			_guarda_dal_letto(0.0)
			_ti_guardano(0.1)
			_senza_hud()
		&"quiete":
			_mare.set_shader_parameter(&"pupilla", 0.85)
			barca.mare = 0.0
			barca.mani = 1.0
			for m in _teli:
				m.set_shader_parameter(&"bagnato", 1.0)


# --- 12: ti giri tu. Clic
func _fase_girata() -> void:
	_fermo(true)
	_pl.input_enabled = true
	var t := 0.0
	while t < 5.0 and not _guarda_dentro():
		if not is_inside_tree():
			return
		await get_tree().process_frame
		t += get_process_delta_time()
	if not _guarda_dentro():
		_sguardo(TU + Vector3(0, 0.95, -1.5), 1.6)
		await _dopo(1.2)
	_porta(TU, 1.9)
	await _dopo(1.7)
	_pl.input_enabled = false
	_sguardo(attori[0].position + Vector3(0.25, 0.85, 0), 0.9)
	for a in attori:
		a.visible = true
	_suona(&"finale_lanterna", TU, &"neon_clic")
	_accendi_lanterna(LANTERNA * (0.23 if _attiva(&"foglio") else 1.0))
	_lancia_via(true)
	if _attiva(&"foglio"):
		_prendi_il_foglio()
	await _dopo(2.2)


# --- 15: il foglio, com'è oggi. Sotto i tuoi occhi, intanto, si prendono per mano
func _prendi_il_foglio() -> void:
	var b := attori[0].bambino
	if b == null:
		return
	b.porge([] as Array[Node3D])
	_foglio = DisegnoBambino.new()
	_foglio.formato = DisegnoBambino.Formato.A4
	_foglio.nastri = false
	_foglio.disegno = load("res://assets/storia_disegni/disegno_dz.jpg")
	var mano := b.punto_foglio()
	(mano if mano else (b as Node3D)).add_child(_foglio)


func _fase_foglio() -> void:
	if _foglio == null:
		_prendi_il_foglio()
	var b := attori[0].bambino
	if b == null or _foglio == null:
		return
	b.porgi()
	await _dopo(2.4)
	b.guarda_il_foglio()
	var t := 0.0
	var giunti := false
	while t < 6.4:
		RegiaCamera.scena(&"finale_foglio", _sul_foglio(), FOGLIO_FOV, 1.6)
		if t > 2.2 and not giunti:
			giunti = true
			_in_cerchio(0.0, 1)
		if not is_inside_tree():
			return
		await get_tree().process_frame
		t += get_process_delta_time()
	_pl.set_look(global_rotation.y, deg_to_rad(-13.0))
	RegiaCamera.lascia(&"finale_foglio", 1.5)
	await _dopo(0.9)


func _sul_foglio() -> Transform3D:
	var c := _foglio.global_position
	var n := _foglio.global_basis.z.normalized()
	var alto := 0.297 * _foglio.global_basis.y.length()
	var pos := c + n * alto / 0.62 / (2.0 * tan(deg_to_rad(FOGLIO_FOV) * 0.5))
	return Transform3D(Basis.looking_at(c - pos, _foglio.global_basis.y.normalized()), pos)


# --- 28: il girotondo. Sette posti, sei bambini: nel buco, solo sul muro, un'ombra
## Mette i bambini in cerchio, girato di [param angolo]. Da [param da] in su (1: il cubo resta dov'è, col foglio).
func _in_cerchio(angolo: float, da := 0) -> void:
	_giro = angolo
	for i in range(da, 6):
		attori[i].position = TU + _nel_cerchio(i)
		_voltati(attori[i], TU)
	_ombra_piccola.position = _nel_cerchio(6) / RAGGIO * RAGGIO_OMBRA
	_ombra_piccola.rotation.y = atan2(-_ombra_piccola.position.x, -_ombra_piccola.position.z)


## Il posto [param i] (0-5 i bambini, 6 il buco, che nasce alle tue spalle): il cubo ti sta davanti.
func _nel_cerchio(i: int) -> Vector3:
	var ordine := [0, 1, 6, 2, 5, 3, 4]       # attorno a te, dal cubo verso destra... il buco sta fra il blu e il verde
	ordine = [0, 1, 3, 6, 5, 2, 4]
	var a := _giro + TAU * ordine.find(i) / 7.0
	return Vector3(sin(a), 0, -cos(a)) * RAGGIO


## Di quanto deve girare il cerchio perché il buco si fermi sul muro di lato che stai guardando.
func _angolo_buco() -> float:
	var d := global_basis.inverse() * _pl.get_aim_direction()
	var meta := (PI / 2.0 if d.x >= 0.0 else -PI / 2.0)
	var ora := TAU * 3.0 / 7.0
	var gira := angle_difference(ora, meta)
	return gira - TAU if gira > -PI * 0.7 else gira


func _tieniti_per_mano() -> void:
	# ognuno arriva a metà strada fra sé e i due vicini: le mani combaciano sempre
	var ordine := [0, 1, 3, 6, 5, 2, 4]
	for k in 7:
		var i: int = ordine[k]
		if i == 6:
			continue
		var io := attori[i].position
		var destra := TU + _nel_cerchio(ordine[(k + 6) % 7])
		var sinistra := TU + _nel_cerchio(ordine[(k + 1) % 7])
		# (chi guarda verso il centro ha alla sua sinistra il posto dopo, in senso orario visto dall'alto)
		var s := io.lerp(sinistra, 0.5) + Vector3(0, 0.68, 0)
		var d := io.lerp(destra, 0.5) + Vector3(0, 0.68, 0)
		var sx_piu := attori[i].transform.basis.x.dot(sinistra - io) > 0.0
		attori[i].mani(to_global(s if sx_piu else d), to_global(d if sx_piu else s), _tenuti)


func _fase_girotondo() -> void:
	_togli_il_foglio()
	create_tween().tween_method(_accendi_lanterna, _lanterna.light_energy, LANTERNA, 1.2)
	_in_cerchio(0.0)
	_ombra_piccola.visible = true
	for a in attori:
		a.guarda(_pl.get_eye_position() + Vector3.DOWN * 0.15, 0.6)
	create_tween().tween_property(self, "_tenuti", 1.0, 0.5)
	_pl.set_look(_pl.yaw, deg_to_rad(-13.0))
	_pl.input_enabled = true
	await _dopo(1.6)
	var da := _giro
	var fine := _angolo_buco()
	for passo in 7:
		if passo == 2:
			fine = _angolo_buco()
		if passo == 5:
			_colpo()
		var g0 := _giro
		var g1 := lerpf(da, fine, (passo + 1) / 7.0) if passo > 1 else da + (fine - da) * (passo + 1) / 7.0
		_suona(&"finale_piedini", TU, &"passo_bambino_muta", -8.0)
		for a in attori:
			a.clip(&"cammina", 0.3, 0.55)
		var tw := create_tween()
		tw.tween_method(func(k: float):
			_in_cerchio(lerpf(g0, g1, k))
			for a in attori:
				a.position.y = 0.022 * sin(PI * k), 0.0, 1.0, PASSO * 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await _dopo(PASSO)


func _togli_il_foglio() -> void:
	if _foglio:
		_foglio.visible = false
	var b := attori[0].bambino
	if b and b.modalita == Bambino.Modalita.PORGE:
		b.osserva()
		b.gira_il_corpo = false


func _colpo() -> void:
	Nave.spinta(2.0, 1.0)
	RegiaCamera.colpo(Vector3.RIGHT, 0.8, 1.5)
	_suona(&"finale_colpo_nave", BARCA, &"nave_colpo_lontano", 4.0)


# --- 34: giù tutti. La piccola è ancora in piedi. Come te
func _fase_giu() -> void:
	_suona(&"finale_giu", TU, &"passo_bambino_muta", -2.0, 0.7)
	for a in attori:
		a.clip(&"fermo_vivo", 0.2)
		a.anima(&"giu", 1.0, 0.42)
	create_tween().tween_property(self, "_tenuti", 0.0, 0.25)
	# gli occhi vanno da soli al muro dove una sagoma è rimasta su
	_pl.input_enabled = false
	_sguardo(TU + _nel_cerchio(6).normalized() * MEZZA + Vector3(0, 1.22, 0), 1.5)
	await _dopo(1.7)
	_pl.input_enabled = true
	await _dopo(2.9)


# --- 40: clic, in fondo
func _fase_barca() -> void:
	for t in 2:
		_lampada_barca.light_energy = 0.8
		await _dopo(0.05)
		_lampada_barca.light_energy = 0.0
		await _dopo(0.09)
	barca.visible = true
	_suona(&"finale_lanterna", BARCA + Vector3.UP * 2, &"neon_clic", 2.0)
	_lampada_barca.light_energy = 5.5
	create_tween().tween_method(func(v: float): _mare.set_shader_parameter(&"forza", v), 0.0, 0.55, 3.0)
	await _dopo(1.7)
	create_tween().tween_method(_accendi_lanterna, LANTERNA, 2.4, 2.5)
	_ombra_piccola.visible = false
	for i in 6:
		attori[i].metti(&"guarda", 0.0)
		attori[i].anima(&"giu", 0.0, 0.35)
		var a := attori[i]
		var via := 0.25 + 0.12 * i
		get_tree().create_timer(via, false).timeout.connect(func(): a.corri_a(_posto(i), BARCA + Vector3(0, 0, 0.6)))
	_suona(&"finale_piedini", TU, &"passo_bambino_muta", -4.0, 1.2)
	_fermo(false)
	_pl.input_enabled = true
	_lancia_via(false)
	await _dopo(2.6)


func _posto(i: int) -> Vector3:
	return BARCA + Vector3(POSTI[i].x, 0, POSTI[i].y)


# --- 43: la foto. Una volta, dieci secondi
func _fase_foto() -> void:
	var cam := _pl.camera
	foto.reparent(cam, false)
	foto.visible = true
	var giu := Transform3D(Basis(Vector3.RIGHT, -1.0), Vector3(-0.10, -0.26, -0.20))
	var su := Transform3D(Basis(Vector3.BACK, 0.05), Vector3(-0.012, -0.018, -0.18))
	_lancia_via(true)
	var corpo := Corpo.di(_pl)
	if corpo:
		corpo.mano(Corpo.SINISTRA).vai(PrimaInquadratura.polso(su), &"foglio", 0.8, true)
	var t := create_tween()
	t.tween_method(func(k: float): foto.transform = giu.interpolate_with(su, k), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_finestra", 1.0, 1.3)
	t.tween_interval(8.4)
	t.tween_property(self, "_finestra", 0.0, 0.9)
	t.tween_interval(0.5)
	t.tween_method(func(k: float): foto.transform = su.interpolate_with(giu, k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await t.finished
	foto.visible = false
	foto.reparent(self, false)
	if corpo:
		corpo.mano(Corpo.SINISTRA).lascia(0.4)
	FotoNera.in_mano(foto, false)      # (il materiale è lo stesso dell'album)
	_lancia_via(false)


# --- 55: in mezzo a loro. Appendi la pompa, ti sdrai. L'ultima cosa fuori posto eri tu
func _fase_culla() -> void:
	attesa = 0.0
	_usato = false
	_uso.enabled = true
	_senza_hud(false)
	var batte := 0
	while not _usato:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(_pl):
			return
		attesa += get_process_delta_time()
		if da_solo > 0.0 and attesa > da_solo:
			break
		if attesa > 20.0 and batte == 0:
			batte = 1
			_batti()
		elif attesa > 45.0 and batte == 1:
			batte = 2
			for a in attori:
				a.guarda(to_global(BARCA + Vector3(0, 0.7, 0.4)), 0.5)
		elif attesa > 90.0:
			break
	_uso.enabled = false
	_pl.input_enabled = false
	_senza_hud()
	_fermo(true)
	# la pompa al gancio con la balena
	_suona(&"appendi_pompa", BARCA + BarcaCulla.GANCIO, &"catena_tirata", -10.0)
	_lancia_via(true)
	_appendi()
	for a in attori:
		a.guarda(to_global(BARCA + Vector3(0, 0.9, 0.8)), 0.8)
	await _dopo(0.5)
	# seduto sul bordo, poi giù: due pose e una discesa sola
	var seduto := Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -0.62), BARCA + Vector3(0.18, 1.42, 0.62))
	var t := 0.0
	while t < 1.5:
		RegiaCamera.scena(&"finale_letto", global_transform * seduto, 62.0, 1.4)
		if not is_inside_tree():
			return
		await get_tree().process_frame
		t += get_process_delta_time()
	_pl.teleport(to_global(BARCA + Vector3(0, 0, 1.9)), global_rotation.y)
	_suona(&"finale_tela", BARCA, &"gonfiabile_libero", -8.0, 0.6)
	create_tween().tween_property(barca, "cede", 0.025, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var da := seduto
	_a_letto = true
	_yaw0 = _pl.yaw
	_pitch0 = _pl.pitch
	t = 0.0
	while t < 1.6:
		var k := ease(t / 1.6, -1.8)
		RegiaCamera.scena(&"finale_letto", (global_transform * da).interpolate_with(_dal_letto(), k), 66.0)
		if not is_inside_tree():
			return
		await get_tree().process_frame
		t += get_process_delta_time()
	_ti_guardano(1.2)
	_suona(&"finale_giusto", BARCA + Vector3.UP, &"giusto", -4.0)


func _batti() -> void:
	for i in 3:
		_suona(&"batte_materasso", _posto(1), &"gonfiabile_colpito", -10.0, 0.7)
		attori[1].anima(&"testa", 12.0, 0.1)
		await _dopo(0.22)
		attori[1].anima(&"testa", 0.0, 0.2)
		await _dopo(0.35)


func _appendi() -> void:
	# la tanica vera, con l'acqua che si ha davvero (squadra meccaniche); se no la mia
	var zaino: Object = _pl.get(&"water_pack") if _pl else null
	if zaino and zaino.has_method(&"copia_appesa"):
		var vera := zaino.call(&"copia_appesa") as Node3D
		if vera:
			_tanica.queue_free()
			_tanica = vera
			add_child(_tanica)
	_tanica.visible = true
	_rosa.position = Vector3.ZERO


## La posa degli occhi sul cuscino (mondo): i piedi, l'oblò, il soffitto. Lo sguardo resta tuo, un poco.
func _dal_letto() -> Transform3D:
	var dy := clampf(angle_difference(_yaw0, _pl.yaw), -0.85, 0.85)
	var dp := clampf(_pl.pitch - _pitch0, -0.45, 0.75)
	var b := Basis(Vector3.UP, dy) * Basis(Vector3.RIGHT, 0.27 - _chino + dp)
	return barca.posa(Transform3D(b, BarcaCulla.OCCHI))


## Niente mirino, aiuti né cerchi: resta solo la stanza. Tornano quando i comandi sono di chi gioca.
func _senza_hud(si := true) -> void:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n is Hud:
			(n as Hud).visible = not si


## I sei voltati verso il cuscino, gli occhi nei tuoi.
func _ti_guardano(secondi: float) -> void:
	for a in attori:
		_voltati(a, BARCA + Vector3(0, 0, 0.75))
		a.guarda(to_global(BARCA + BarcaCulla.OCCHI), secondi)
	# l'agnellino e chi gli sta di fronte si sporgono dentro, oltre il bordo
	for i: int in [1, 3]:
		attori[i].create_tween().tween_property(attori[i], "rotation:x", 0.24, secondi * 1.6).set_trans(Tween.TRANS_SINE)


func _guarda_dal_letto(_s: float) -> void:
	RegiaCamera.scena(&"finale_letto", _dal_letto(), 66.0)


# --- 62-64: la tempesta smette. Tutto a piombo; e sul soffitto escono, a centinaia
func _fase_quiete() -> void:
	_pl.input_enabled = true
	_suona(&"finale_quiete", BARCA, &"nave_gemito", -6.0, 0.5)
	if Nave.has_method(&"quiete"):
		Nave.call(&"quiete", 0.4)
	else:
		Nave.imposta_forza(0.0, 0.4)
	create_tween().tween_property(barca, "mare", 0.0, 0.4)
	create_tween().tween_property(barca, "mani", 1.0, 3.5)
	await _dopo(1.4)
	create_tween().tween_method(_accendi_lanterna, _lanterna.light_energy, 0.22, 3.0)
	create_tween().tween_property(_lampada_barca, "light_energy", 2.4, 3.0)
	# prima i muri, poi dal fondo dei piedi al soffitto sopra la testa
	for m in _teli:
		var soffitto := float(m.get_meta(&"soffitto")) > 0.5
		var tw := create_tween()
		tw.tween_interval(1.1 if soffitto else 0.0)
		tw.tween_method(func(v: float): m.set_shader_parameter(&"bagnato", v), 0.0, 1.0, 4.2 if soffitto else 2.6)
	await _dopo(3.4)
	# la luna si chiude e si riapre, piano. Ha una pupilla, adesso
	var l := create_tween()
	l.tween_method(func(v: float): _mare.set_shader_parameter(&"chiusa", v), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	l.tween_callback(func(): _mare.set_shader_parameter(&"pupilla", 0.85))
	l.tween_interval(0.35)
	l.tween_method(func(v: float): _mare.set_shader_parameter(&"chiusa", v), 1.0, 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	await _dopo(3.2)


# --- 70: resta; scappa
func _fase_mani() -> void:
	# a sinistra uno zoccolo di lana infila un bracciolo arancione; a destra un guanto ti chiude le dita su un pastello bianco
	var bracciolo := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.040
	t.outer_radius = 0.094
	bracciolo.mesh = t
	var g: Material = Superfici.materiale("plastica", "finale", {"tinta": Color(0.80, 0.27, 0.03), "proiezione": 1, "lucido": -0.2})
	bracciolo.material_override = g
	barca.dentro.add_child(bracciolo)
	var lana := attori[1]
	var guanto := attori[3]
	for a: AttoreFinale in [lana, guanto]:
		a.metti(&"presa", 0.0)
	var su := Vector3.DOWN * BarcaCulla.SOFFITTO
	var qui := Vector3(-0.300, 0.815, 0.30)
	var bordo := Vector3(-0.60, 1.02, 0.66)
	var pastello := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0045
	c.bottom_radius = 0.0055
	c.height = 0.075
	pastello.mesh = c
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.88, 0.86, 0.80)
	pastello.material_override = mb
	barca.dentro.add_child(pastello)
	create_tween().tween_property(self, "_chino", 0.30, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# le tue mani, aperte sulla coperta coi palmi in su: non fai niente, te lo fanno
	var c0 := Corpo.di(_pl)
	if c0:
		var palmo := Corpo.base_mano(Vector3(0.12, 0.05, -1.0).normalized(), Vector3.DOWN)
		var palmo2 := Corpo.base_mano(Vector3(-0.12, 0.05, -1.0).normalized(), Vector3.DOWN)
		c0.mano(Corpo.SINISTRA).vai(func() -> Transform3D: return barca.posa(Transform3D(palmo, Vector3(-0.300, 0.80, 0.36))), &"riposo", 0.9)
		c0.mano(Corpo.DESTRA).vai(func() -> Transform3D: return barca.posa(Transform3D(palmo2, Vector3(0.285, 0.80, 0.36))), &"riposo", 0.9)
	var chiusa := false
	var tempo := 0.0
	while tempo < 6.0:
		var k := smoothstep(0.0, 2.6, tempo)
		var r := smoothstep(2.8, 4.6, tempo)
		var via := smoothstep(5.2, 6.0, tempo)
		var p := bordo.lerp(qui, k)
		bracciolo.position = su + p
		bracciolo.basis = Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.BACK, 0.25)
		var mano := barca.punto(p + Vector3(-0.07, 0.02, 0.03))
		lana.mani(mano, mano, minf(1.0, tempo * 2.5) * (1.0 - via), 1.0, 1.0)
		var q := Vector3(0.60, 1.04, 0.42).lerp(Vector3(0.275, 0.835, 0.27), r)
		pastello.position = su + q
		pastello.basis = Basis(Vector3.BACK, 1.25)
		pastello.visible = r > 0.01
		if r > 0.9 and not chiusa and c0:
			chiusa = true
			c0.mano(Corpo.DESTRA).posa(&"pugno")
		var m2 := barca.punto(q + Vector3(0.05, 0.03, 0.0))
		guanto.mani(m2, m2, clampf((tempo - 2.4) * 2.0, 0.0, 1.0) * (1.0 - via))
		if not is_inside_tree():
			return
		await get_tree().process_frame
		tempo += get_process_delta_time()
	lana.metti(&"presa", 0.0)
	guanto.metti(&"presa", 0.0)
	create_tween().tween_property(self, "_chino", 0.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# --- 76: toc. Toc. Toc. Hai chiuso fuori lei, e ti sei portato dentro il suo mare
func _fase_tocchi() -> void:
	# le gocce sugli occhi si fermano (è qui), e al terzo colpo vengono verso di te
	if GocceOcchi.quante() < 10:
		GocceOcchi.bagna(10, 1.2)
	await _dopo(1.4)
	Percezione.trattieni(1.0)
	await _dopo(1.0)
	for i in 3:
		if i == 2:
			Percezione.verso_di_te(true)
		_suona(&"tre_colpi", BARCA + BarcaCulla.GANCIO + Vector3.DOWN * 0.3, &"gonfiabile_colpito", 2.0)
		_rosa_vuole = [0.5, 1.0, 1.8][i]
		if _tanica.has_method(&"batti"):
			_tanica.call(&"batti", [0.5, 0.75, 1.0][i])
		_tanica.position += Vector3(0.012, 0, 0)
		if i == 0:
			for a in attori:
				a.guarda(barca.punto(BarcaCulla.GANCIO + Vector3.DOWN * 0.3), 0.16)
				a.anima(&"testa", 14.0, 0.16)
		await _dopo(1.75 if i < 2 else 1.5)


# --- 82: il flash. Per un decimo, le ombre non hanno più le maschere
func _fase_flash() -> void:
	var allora: Array[StringName] = [&"squalo", &"margherita", &"berretto", &"ape", &"aquilone", &"fiocco"]
	var sagome: Array[Node3D] = []
	# il lampo arriva da dietro la tua testa; le sagome stanno dove stanno i sei, ma sono quelle di allora
	var da := BARCA + Vector3(0, 0.97, 1.30)
	_flash.position = da
	_flash.look_at(to_global(BARCA + Vector3(0, 1.75, -2.0)))
	for i in 6:
		attori[i].ombra(false)
		if i == 0:
			continue
		var o := OmbreBambini.crea([&"", &"margherita", &"berretto", &"squalo", &"aquilone", &"ape"][i], Vector2(0.20, 0.52))
		o.position = _posto(i) * Vector3(0.93, 1, 1)
		add_child(o)
		_voltati(o, da)
		sagome.append(o)
	allora.clear()
	var mano := OmbreBambini.mano_grande()
	mano.position = da + Vector3(-0.17, 0.37, -0.80)
	mano.rotation.z = -0.22
	add_child(mano)
	sagome.append(mano)
	for g: GeometryInstance3D in barca.find_children("Corde*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rosa_vuole = 0.0
	_rosa.light_energy = 0.0
	_lampada_barca.light_energy = 0.0
	_accendi_lanterna(0.0)
	# (due fotogrammi perché le ombre nuove ci siano già quando arriva la luce)
	_flash.light_energy = 0.01
	await get_tree().process_frame
	await get_tree().process_frame
	_suona(&"finale_flash", BARCA + Vector3(0, 1.2, 1.4), &"faro_acceso", 4.0, 1.6)
	_flash.light_energy = 11.0
	RegiaCamera.ferma(0.12)
	Pupilla.ferisci(1.5)
	await _dopo(0.12)
	_nero.color.a = 1.0
	_flash.light_energy = 0.0
	Lente.retina(1.0)
	for n in sagome:
		n.queue_free()


# --- 84-92: è nera. È la prima inquadratura del gioco
func _fase_fotografia() -> void:
	_nero.color.a = 1.0
	Percezione.verso_di_te(false)
	Percezione.libera()
	GocceOcchi.asciuga()
	_pl.input_enabled = false
	_a_letto = false
	await _dopo(1.6)
	_suona(&"finale_motorino", BARCA)
	await _dopo(1.7)
	# tutto via: restano la mano, la foto e un lumino
	for n: Node3D in [_anello, barca, _lanterna_corpo, _tanica]:
		n.visible = false
	for a in attori:
		a.visible = false
	for l: Light3D in [_lanterna, _lampada_barca, _rosa, _flash]:
		l.light_energy = 0.0
	for m in _teli:
		m.set_shader_parameter(&"bagnato", 0.0)
	_mare.set_shader_parameter(&"forza", 0.0)
	var quadro := PrimaInquadratura.nuova()
	quadro.position = Vector3(0, 1.2, -5.2)
	add_child(quadro)
	RegiaCamera.lascia(&"finale_letto", 0.0)
	RegiaCamera.scena(&"finale_foto", quadro.camera(), quadro.CAMPO)
	quadro.prendi(_pl)
	quadro.lumino(TURCHESE.lerp(Color.WHITE, 0.25), 0.34, 1.4)
	create_tween().tween_property(_nero, "color:a", 0.0, 1.2)
	await _dopo(3.2)
	quadro.lumino(ROSA.lerp(Color.WHITE, 0.2), 0.42, 1.8)
	quadro.arriva_lei(_pl, 1.6)
	await _dopo(3.4)
	_suona(&"finale_nota", Vector3(0, 1.2, -5.2), &"", 0.0)
	await _dopo(1.6)
	var t := create_tween()
	t.tween_property(_nero, "color:a", 1.0, 0.7)
	await t.finished
	RegiaCamera.lascia(&"finale_foto", 0.0)
	quadro.lascia(_pl)
	quadro.queue_free()


# ------------------------------------------------------------------ ogni fotogramma
func _process(delta: float) -> void:
	if fase in [&"foglio", &"girotondo", &"giu"]:
		_tieniti_per_mano()
	if _tanica.visible:
		var g := barca.posa(Transform3D(Basis(Vector3.UP, -0.5), BarcaCulla.GANCIO))
		# (la tanica pende a piombo dal suo gancio, e torna dritta dopo ogni colpo)
		_tanica.global_position = g.origin
		_tanica.global_basis = global_basis * Basis(Vector3.BACK, -barca.dentro.rotation.z * 0.6)
		_rosa.global_position = g.origin + Vector3.DOWN * 0.36
		if _rosa_vuole > 0.0 or _rosa.light_energy > 0.001:
			var batte := 0.62 + 0.38 * LuceDiLei.onda(fmod(Time.get_ticks_msec() * 0.001 * 1.1, 1.0))
			_rosa.light_energy = lerpf(_rosa.light_energy, _rosa_vuole * batte, 1.0 - exp(-delta * 9.0))
			if _tanica.has_meta(&"acqua"):
				(_tanica.get_meta(&"acqua") as StandardMaterial3D).emission_energy_multiplier = _rosa.light_energy * 1.6
			for m in _teli:
				m.set_shader_parameter(&"rosa", _rosa.light_energy * 0.20)
	if _a_letto and is_instance_valid(_pl) and fase != &"culla":
		RegiaCamera.scena(&"finale_letto", _dal_letto(), 66.0)
	if foto.visible and is_instance_valid(_pl):
		var base := Basis(Vector3.UP, global_rotation.y)
		FotoNera.finestra(_finestra, base, _pl.camera)
