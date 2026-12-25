class_name Fosfene
extends CanvasLayer
## Il fosfene del risveglio (build di stupore, tecnici, sezione 4): quando la festa si taglia, negli occhi resta la
## stanza, ferma, e dentro gli stivaletti ci sono i bambini. È attaccato allo schermo: girando la testa viene con te.
## [method prendi] sull'ultimo fotogramma acceso: l'immagine dello schermo a 480 × 270 e, nello stesso istante, le
## sagome dei sei viste dalla stessa camera (un piccolo mondo a parte, un SubViewport per tre bambini: un canale ciascuno).
## [method mostra] lo fa vivere per tre secondi: diritto (loro neri), rovesciato, poi solo loro, che si spengono uno
## alla volta; l'ultimo è l'agnellino, e un istante prima di sparire si volta.
## Una volta sola in tutto il gioco. Con «riduci i lampi»: metà opacità e niente inversione.

signal finito

const LATO := Vector2i(480, 270)
const LIVELLO := 49          # sotto il post-processing (50)
const FORZA := 0.24
const MODELLI := "res://assets/models/bambini/"
const SAGOME := "res://assets/tecnici/cuore/sagome_bambini.glb"
## Nell'ordine della fila: chi è, e quando si spegne (0 il primo). L'agnellino, secondo in fila, è l'ultimo.
const CHI := ["cubo", "agnello", "rosso", "verde", "viola", "blu"]
const SI_SPENGONO := [4, 5, 1, 3, 0, 2]
## Il canale di ognuno nella sua vista (l'agnellino nel rosso, come quello voltato).
const CANALE := [1, 0, 2, 0, 1, 2]

var pronto := false
## Secondi dall'inizio di [method mostra] (-1: fermo).
var t := -1.0
var _rett: ColorRect
var _mat: ShaderMaterial
var _nodi: Array[Node] = []


func _ready() -> void:
	layer = LIVELLO
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://addons/grafica/fosfene.gdshader")
	_rett = ColorRect.new()
	_rett.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rett.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rett.material = _mat
	_rett.visible = false
	add_child(_rett)
	set_process(false)


## Prende l'immagine: chiamare sull'ultimo fotogramma acceso. [param posti]: dove stanno i sei (nel mondo, il +Z verso
## dove guardano). Torna quando l'immagine è presa (la luce si può tagliare): un fotogramma.
func prendi(posti: Array[Transform3D], nascondi: Array[CanvasItem] = []) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or posti.size() < 6:
		return
	var viste := _prepara_viste(cam, _allarga(cam.global_position, posti))
	var visti: Array[CanvasItem] = []
	for c in nascondi:
		if is_instance_valid(c) and c.visible:
			c.visible = false
			visti.append(c)
	# (senza renderer, nei test, frame_post_draw non arriva)
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
	for c in visti:
		if is_instance_valid(c):
			c.visible = true
	if not is_inside_tree():
		return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		img = Image.create_empty(LATO.x, LATO.y, false, Image.FORMAT_RGB8)
	img.resize(LATO.x, LATO.y, Image.INTERPOLATE_BILINEAR)
	_mat.set_shader_parameter("stanza", ImageTexture.create_from_image(img))
	_mat.set_shader_parameter("sagome_a", viste[0].get_texture())
	_mat.set_shader_parameter("sagome_b", viste[1].get_texture())
	_mat.set_shader_parameter("voltato", viste[2].get_texture())
	_nodi.append_array(viste)
	pronto = true


## Quanto è largo ognuno, per metà (m), col suo cappello.
const MEZZO := 0.27


## In fila di sbieco gli ultimi si coprivano e a destra restava una macchia sola: visti da [param occhio] ognuno si sposta di
## lato, girando attorno a chi guarda, finché accanto a quello più vicino c'è posto per tutti e due.
static func _allarga(occhio: Vector3, posti: Array[Transform3D]) -> Array[Transform3D]:
	var out := posti.duplicate()
	var ordine := range(posti.size())
	var dista := func(i: int) -> float: return Vector2(posti[i].origin.x - occhio.x, posti[i].origin.z - occhio.z).length()
	ordine.sort_custom(func(a: int, b: int) -> bool: return dista.call(a) < dista.call(b))
	var angolo := func(q: Vector3) -> float: return atan2(q.x - occhio.x, q.z - occhio.z)
	var verso := signf(wrapf(angolo.call(posti[ordine[-1]].origin) - angolo.call(posti[ordine[0]].origin), -PI, PI))
	if is_zero_approx(verso):
		verso = 1.0
	for k in range(1, ordine.size()):
		var i: int = ordine[k]
		var j: int = ordine[k - 1]
		var prima := wrapf(angolo.call(posti[i].origin) - angolo.call((out[j] as Transform3D).origin), -PI, PI) * verso
		var serve := MEZZO / maxf(dista.call(i), 0.6) + MEZZO / maxf(dista.call(j), 0.6)
		var a: float = angolo.call((out[j] as Transform3D).origin) + verso * maxf(prima, serve)
		var d: float = dista.call(i)
		out[i] = Transform3D(posti[i].basis, Vector3(occhio.x + sin(a) * d, posti[i].origin.y, occhio.z + cos(a) * d))
	return out


## Tre viste piccole, ognuna col suo mondo vuoto e la stessa camera: 0 i primi tre bambini, 1 gli altri tre,
## 2 l'agnellino voltato verso chi guarda. Si disegnano una volta sola.
func _prepara_viste(cam: Camera3D, posti: Array[Transform3D]) -> Array[SubViewport]:
	var out: Array[SubViewport] = []
	for quale in 3:
		var sv := SubViewport.new()
		sv.size = LATO
		sv.own_world_3d = true
		sv.msaa_3d = Viewport.MSAA_4X
		sv.positional_shadow_atlas_size = 0
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(sv)
		var c := Camera3D.new()
		c.fov = cam.fov
		c.keep_aspect = cam.keep_aspect
		c.near = cam.near
		c.far = 60.0
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color.BLACK
		e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
		c.environment = e
		sv.add_child(c)
		c.global_transform = cam.global_transform
		c.current = true
		out.append(sv)
	var quattro := (load(SAGOME) as PackedScene).instantiate()
	for i in 6:
		var modello: Node3D
		if CHI[i] in ["cubo", "agnello"]:
			modello = (load(MODELLI + CHI[i] + "_calmo.glb") as PackedScene).instantiate() as Node3D
		else:
			modello = quattro.find_child("SAGOMA_" + CHI[i], true, false) as Node3D
			modello.get_parent().remove_child(modello)
			modello.owner = null
		_metti(out[i / 3], modello, posti[i], CANALE[i])
		if CHI[i] == "agnello":
			var v := (cam.global_position - posti[i].origin) * Vector3(1, 0, 1)
			var girato := (load(MODELLI + "agnello_calmo.glb") as PackedScene).instantiate() as Node3D
			_metti(out[2], girato, Transform3D(Basis(Vector3.UP, atan2(v.x, v.z)), posti[i].origin), 0)
	quattro.free()
	return out


## Una sagoma: solo il suo canale, sommato (una dietro l'altra restano tutte intere).
func _metti(padre: Node, n: Node3D, dove: Transform3D, canale: int) -> void:
	padre.add_child(n)
	n.global_transform = dove
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = true
	m.disable_fog = true
	m.albedo_color = [Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1)][canale]
	var mesh: Array = n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		mesh.append(n)
	for g in mesh:
		(g as GeometryInstance3D).material_override = m


## Tre secondi. [param riduci]: l'opzione «riduci i lampi».
func mostra(riduci := false) -> void:
	if not pronto:
		finito.emit()
		return
	t = 0.0
	_mat.set_meta(&"riduci", riduci)
	_rett.visible = true
	set_process(true)
	_aggiorna()


func _process(delta: float) -> void:
	t += delta
	if t >= 3.0:
		set_process(false)
		_rett.visible = false
		t = -1.0
		for n in _nodi:
			if is_instance_valid(n):
				n.queue_free()
		_nodi.clear()
		pronto = false
		finito.emit()
		return
	_aggiorna()


## Quanto si vede di ogni cosa al secondo [param s]: {positivo, negativo, loro, si_volta, vivi[6]}.
static func curva(s: float, riduci := false) -> Dictionary:
	var f := FORZA * (0.5 if riduci else 1.0)
	var out := {}
	out["positivo"] = f * smoothstep(0.0, 0.10, s) * (1.0 - smoothstep(0.75, 1.55, s)) * lerpf(1.0, 0.75, clampf(s, 0.0, 1.0))
	out["negativo"] = 0.0 if riduci else f * 1.15 * smoothstep(1.15, 1.6, s) * (1.0 - smoothstep(1.75, 2.35, s))
	out["loro"] = f * (0.5 if riduci else 1.25) * smoothstep(1.2, 1.7, s) * (1.0 - 0.25 * smoothstep(2.0, 3.0, s))
	out["si_volta"] = 1.0 if s >= 2.72 else 0.0
	var vivi: Array[float] = []
	for i in 6:
		var q: float = 1.85 + 0.17 * SI_SPENGONO[i] if SI_SPENGONO[i] < 5 else 2.93
		vivi.append(1.0 - smoothstep(q - 0.07, q + 0.07, s))
	out["vivi"] = vivi
	return out


func _aggiorna() -> void:
	var c := curva(t, bool(_mat.get_meta(&"riduci", false)))
	for k in ["positivo", "negativo", "loro", "si_volta"]:
		_mat.set_shader_parameter(k, c[k])
	var v: Array[float] = c["vivi"]
	# (l'agnellino sta nel rosso della prima vista, come quello voltato nella terza)
	_mat.set_shader_parameter("vivi_a", Vector3(v[1], v[0], v[2]))
	_mat.set_shader_parameter("vivi_b", Vector3(v[3], v[4], v[5]))
	_mat.set_shader_parameter("sfoca", 1.0 + t * 0.7)
