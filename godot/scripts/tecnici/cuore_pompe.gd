class_name CuorePompe
extends Node3D
## Il cuore della nave (build di stupore, tecnici 2): attorno alle turbine tre insegne di lamiera a lampadine, da
## giostra (la goccia sulla blu, il sole che sorge sulla gialla, il cuore sulla rossa: l'ordine giusto), il cavedio con
## la griglia da cui scende il faro, e la fila della gita: le orme dipinte, sei paia di stivaletti di gomma e l'ultimo
## posto, da grande, vuoto. Le pompe avviate battono insieme, a 120 come la sigla: una, due, poi è un battito.
## Sta sotto Tecnici, con le coordinate della sala pompe (glTF); lo crea tecnici.gd. Modelli: tools/blender/tecnici_cuore.py.
## Per toglierlo: Tecnici.cuore_della_nave = false.

## Un colpo del cuore: quante pompe battono adesso e i battiti al minuto (per il regista e l'audio).
signal battito(pompe: int, bpm: float)

const DOVE := "res://assets/tecnici/cuore/"
const BPM := 120.0
## Nell'ordine delle pompe della logica: blu, gialla, rossa.
const NOMI := ["goccia", "sole", "cuore"]
const COLORI := {"goccia": Color(0.62, 0.80, 1.0), "sole": Color(1.0, 0.74, 0.34), "cuore": Color(1.0, 0.42, 0.26)}
const CENTRI := {"goccia": Vector3(3.5, 1.9, -0.55), "sole": Vector3(-5.5, 1.7, -0.55), "cuore": Vector3(-1.0, 2.1, -0.55)}
## Gli stivaletti: turchese, panna, rosso, verde, viola, blu (i bambini, nell'ordine della fila: il primo è davanti).
const TINTE := [Color("12a394"), Color("e6d3a8"), Color("b8130f"), Color("1f7a2c"), Color("5d2a92"), Color("173f9e")]
## La fila (locale di Tecnici): dal primo, vicino alle pompe, all'ultimo bambino, e il posto da grande.
## In diagonale verso il cuore: dal posto da grande, di fianco all'ultimo, si vedono tutti e sei uno accanto all'altro.
const FILA_DA := Vector3(39.3, 0.0, -2.45)
const FILA_A := Vector3(42.25, 0.0, -0.5)
## Dove guardano in fila: il cuore.
const VERSO := Vector3(-0.834, 0.0, -0.552)
const POSTO_GRANDE := Vector3(43.6, 0.0, -1.4)
## Accanto alla porta, contro il muro (locale di Tecnici): dove si ritrovano alla fine.
const ALLA_PORTA := Vector3(45.75, 0.0, -0.55)

var insegne := {}            # nome -> {materiale, luce, accesa (0..1), meta}
var stivaletti: MultiMeshInstance3D
var _sala: Node3D
var _t := 0.0
var _colpi := {}             # nome -> quanto resta del colpo (1 -> 0)
var _ultimo := -1
var _pose: Array[Transform3D] = []
var _energia := 1.0
var _voci: Array[AudioStreamPlayer3D] = []


## Prima dei materiali della sala: il soffitto col buco del cavedio al posto di quello intero.
static func buca_soffitto(sala: Node3D) -> void:
	var mi := sala.get_node_or_null(^"SALA_struttura") as MeshInstance3D
	var nuova := load(DOVE + "sala_struttura_cavedio.res") as ArrayMesh
	if mi == null or nuova == null or mi.mesh == nuova:
		return
	for s in nuova.get_surface_count():
		nuova.surface_set_material(s, mi.mesh.surface_get_material(s))
	mi.mesh = nuova


func costruisci(sala: Node3D) -> void:
	_sala = sala
	position = sala.position
	var g := (load(DOVE + "cuore_pompe.glb") as PackedScene).instantiate() as Node3D
	var della_sala := _materiali_della_sala()
	var bulbo: Mesh = (g.find_child("LAMPADINA", true, false) as MeshInstance3D).mesh
	var posti: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DOVE + "cuore_pompe.json"))
	for m in g.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name == &"LAMPADINA":
			continue
		mi.get_parent().remove_child(mi)
		mi.owner = null
		add_child(mi)
		for s in mi.mesh.get_surface_count():
			var nome := mi.mesh.surface_get_material(s).resource_name
			if della_sala.has(nome):
				mi.set_surface_override_material(s, della_sala[nome])
			elif nome == "faro_vetro":
				var v := StandardMaterial3D.new()
				v.resource_name = nome
				v.albedo_color = Color(0.5, 0.56, 0.6)
				v.emission_enabled = true
				v.emission = LuciBuio.FREDDO
				v.emission_energy_multiplier = 0.0
				mi.set_surface_override_material(s, v)
				insegne["_faro"] = v
		if String(mi.name) == "CAVEDIO":
			mi.set_instance_shader_parameter(&"piani", Vector4.ONE * (global_position.y + 5.5))
		if String(mi.name) in ["CAVEDIO_faro", "CAVEDIO_ferri"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(mi.name).begins_with("INSEGNA"):
			# (la forma pronta da AnticipoSala)
			var corpo := StaticBody3D.new()
			corpo.name = String(mi.name) + "_col"
			var forma := CollisionShape3D.new()
			forma.shape = FormeTenute.trimesh(mi.mesh)
			corpo.add_child(forma)
			mi.add_child(corpo)
	g.free()
	for nome in NOMI:
		_lampadine(nome, bulbo, posti[nome])
	_orme()
	_fila()
	set_process(true)


## I materiali che la sala usa già, per nome: le insegne e il cavedio sono fatti delle stesse cose.
func _materiali_della_sala() -> Dictionary:
	var out := {}
	for mi in _sala.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for s in m3.mesh.get_surface_count():
			var orig := m3.mesh.surface_get_material(s)
			if orig and not out.has(orig.resource_name):
				out[orig.resource_name] = m3.get_active_material(s)
	return out


func _lampadine(nome: String, bulbo: Mesh, posti: Array) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/tecnici/lampadine.gdshader")
	mat.set_shader_parameter("colore", {"goccia": Color(1.0, 0.56, 0.22), "sole": Color(1.0, 0.45, 0.10), "cuore": Color(1.0, 0.34, 0.10)}[nome])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = bulbo
	mm.instance_count = posti.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nome)
	var tr: Array[Transform3D] = []
	for i in posti.size():
		var p := Vector3(posti[i][0], posti[i][1], posti[i][2])
		# (metà bruciate, mai più di due di fila)
		var seme := rng.randf()
		if i % 3 == 0:
			seme = 0.5 + seme * 0.5
		var x := Transform3D(Basis(Vector3.BACK, rng.randf() * TAU).scaled(Vector3.ONE * 1.35), p)
		tr.append(x)
		mm.set_instance_transform(i, x)
		mm.set_instance_custom_data(i, Color(float(i) / posti.size(), seme, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Lampadine_" + nome
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"trasformazioni", tr)
	add_child(mi)
	var l := OmniLight3D.new()
	l.name = "Luce_" + nome
	l.position = CENTRI[nome]
	l.light_color = Color(1.0, 0.55, 0.22) if nome != "goccia" else Color(1.0, 0.68, 0.40)
	l.omni_range = 6.5
	l.omni_attenuation = 1.4
	l.light_energy = 0.0
	l.light_volumetric_fog_energy = 0.8
	l.visible = false
	l.set_meta(&"risveglio_ignora", true)
	add_child(l)
	insegne[nome] = {"materiale": mat, "luce": l, "accesa": 0.0, "meta": 0.0, "tutte": 0.0}
	_colpi[nome] = 0.0


## La pompa [param i] (nell'ordine giusto) è partita o si è fermata.
func pompa(i: int, gira: bool) -> void:
	insegne[NOMI[i]]["meta"] = 1.0 if gira else 0.0


## La festa: tutte le lampadine, anche le bruciate.
func festa(si: bool, nome := "") -> void:
	for n in NOMI:
		if nome == "" or nome == n:
			insegne[n]["tutte"] = 1.0 if si else 0.0
			if si:
				insegne[n]["meta"] = 1.0


## Tutto spento di colpo (il taglio): anche il faro.
func spegni() -> void:
	for n in NOMI:
		insegne[n]["meta"] = 0.0
		insegne[n]["accesa"] = 0.0
		insegne[n]["tutte"] = 0.0
	_applica()


func faro(acceso: bool) -> void:
	if insegne.has("_faro"):
		(insegne["_faro"] as StandardMaterial3D).emission_energy_multiplier = 9.0 if acceso else 0.0


func quante_accese() -> int:
	return NOMI.filter(func(n): return insegne[n]["meta"] > 0.0).size()


func _process(delta: float) -> void:
	_t += delta * BPM / 60.0
	var b := int(floorf(_t))
	var accese := quante_accese()
	if b != _ultimo:
		_ultimo = b
		# in una battuta di quattro: la goccia sul primo, il sole sul secondo e sul terzo, il cuore tum-tum su tutti
		var q := b % 4
		for k in 3:
			if insegne[NOMI[k]]["meta"] > 0.0 and ((k == 0 and q == 0) or (k == 1 and q in [1, 2]) or (k == 2 and q in [0, 2])):
				_colpi[NOMI[k]] = 1.0
		if accese > 0 and q == 0:
			battito.emit(accese, BPM)
	for n in NOMI:
		var d: Dictionary = insegne[n]
		_colpi[n] = maxf(_colpi[n] - delta * 3.2, 0.0)
		d["accesa"] = move_toward(d["accesa"], d["meta"], delta * (1.6 if d["meta"] > 0.0 else 4.0))
	if accese > 0 or insegne["cuore"]["accesa"] > 0.0 or insegne["sole"]["accesa"] > 0.0 or insegne["goccia"]["accesa"] > 0.0:
		_applica()


func _applica() -> void:
	for n in NOMI:
		var d: Dictionary = insegne[n]
		var a: float = d["accesa"]
		var m: ShaderMaterial = d["materiale"]
		m.set_shader_parameter("accese", a)
		m.set_shader_parameter("tutte", d["tutte"])
		m.set_shader_parameter("energia", lerpf(3.0, 22.0, d["tutte"]))
		m.set_shader_parameter("battito", _t)
		m.set_shader_parameter("colpo", _colpi[n])
		var l: OmniLight3D = d["luce"]
		l.visible = a > 0.01
		l.light_energy = LuciBuio.finale(l.light_color, a * lerpf(1.5, 2.6, d["tutte"]) * (0.7 + 0.6 * float(_colpi[n])))


# --- La fila della gita ---------------------------------------------------------------------------------

func _orme() -> void:
	for i in 7:
		var d := Decal.new()
		d.name = "Orme_%d" % (i + 1)
		d.texture_albedo = load(DOVE + ("orme_grande.png" if i == 6 else "orme_bimbo.png"))
		var lato := 0.40 if i == 6 else 0.27
		d.size = Vector3(lato, 0.3, lato)
		d.albedo_mix = 0.85
		d.normal_fade = 0.6
		d.cull_mask = 1        # (solo il pavimento: sugli stivaletti la vernice si stampava addosso)
		add_child(d)
		# la punta della texture (-Z della decal) verso il cuore, a ovest
		d.position = (_posto(i) if i < 6 else POSTO_GRANDE) - _sala.position
		d.rotation.y = atan2(-VERSO.x, -VERSO.z) + (0.0 if i == 6 else [0.05, -0.07, 0.03, 0.08, -0.04, 0.02][i])


## Il posto del bambino [param i] nella fila (locale di Tecnici).
func _posto(i: int) -> Vector3:
	return FILA_DA.lerp(FILA_A, i / 5.0)


func _fila() -> void:
	var modello := (load(DOVE + "stivaletto.glb") as PackedScene).instantiate()
	var mesh := (modello if modello is MeshInstance3D else modello.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	var mat := (mesh.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.metallic = 0.0
	mat.metallic_texture = null
	mat.roughness_texture = null
	mat.roughness = 0.3
	mat.metallic_specular = 0.4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh.mesh
	mm.instance_count = 12
	stivaletti = MultiMeshInstance3D.new()
	stivaletti.name = "Stivaletti"
	stivaletti.multimesh = mm
	stivaletti.material_override = mat
	stivaletti.layers = 1 << 1   # strati: fuori scena (prima di add_child)
	add_child(stivaletti)
	stivaletti.position = -_sala.position      # (le posizioni si scrivono nelle coordinate di Tecnici)
	for i in 12:
		mm.set_instance_color(i, TINTE[i / 2])
	stivaletti.custom_aabb = AABB(Vector3(39.0, -0.1, -4.0), Vector3(7.2, 0.5, 6.5))
	fila()
	modello.free()


## In fila sulle orme, di spalle a chi sta all'ultimo posto: come li hanno lasciati.
func fila() -> void:
	for i in 6:
		_paio(i, _posto(i), VERSO)


## Tutti girati verso [param punto] (globale), e [param passi] metri più vicini.
func girati_verso(punto: Vector3, passi := 0.0) -> void:
	var p := (get_parent() as Node3D).to_local(punto) * Vector3(1, 0, 1)
	for i in 6:
		var v := p - _posto(i)
		var d := v.length()
		v = v.normalized() if d > 0.05 else Vector3.RIGHT
		_paio(i, _posto(i) + v * minf(passi, maxf(d - 0.75, 0.0)), v)


## In fila accanto alla porta, contro il muro, con le punte verso la stanza.
func alla_porta() -> void:
	for i in 6:
		_paio(i, ALLA_PORTA + Vector3(0.0, 0.0, -0.40 * i), Vector3.LEFT)


## Un paio: i piedi appena storti, come li lascia un bambino.
func _paio(i: int, dove: Vector3, verso: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + i
	var y := atan2(verso.x, verso.z)
	var lato := verso.cross(Vector3.UP)
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var b := Basis(Vector3.UP, y + deg_to_rad(rng.randf_range(-7.0, 7.0) - s * 6.0))   # (lo stesso stivaletto per i due piedi: specchiato, la MultiMesh lo disegna al rovescio)
		var x := Transform3D(b, dove + lato * s * rng.randf_range(0.058, 0.068) + verso * rng.randf_range(-0.012, 0.012))
		stivaletti.multimesh.set_instance_transform(i * 2 + k, x)
		while _pose.size() <= i * 2 + k:
			_pose.append(Transform3D.IDENTITY)
		_pose[i * 2 + k] = x
	stivaletti.set_meta(&"trasformazioni", _pose)


## Dove stanno le paia adesso (globali), per i test e per il fosfene.
func posti_delle_paia() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var g := (get_parent() as Node3D).global_transform
	for i in 6:
		out.append(g * Transform3D(_pose[i * 2].basis, (_pose[i * 2].origin + _pose[i * 2 + 1].origin) * 0.5))
	return out
