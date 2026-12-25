class_name ScenaGiostra
extends Node3D
## Un teatrino della giostra del fiume (docs/visione/reparti/risalita_fiume.md, 4 e 7): i bambini l'hanno rifatta a modo loro,
## coi giubbotti dei naufraghi e i secchielli da spiaggia, e raccontano la loro giornata. Ogni scena ha sette posti; il settimo è
## da adulto. Questa è la base: il posto sulla sponda, la roccia che gli lascia il palco, il relè che scatta, le luci, la fermata
## della corrente, la variante del giro. Le scene: FestaGiostra, ColazioneGiostra, BagnettoGiostra.
## Il sistema del nodo: +Z verso l'acqua, +X a destra di chi guarda dalla ciambella girato verso la scena, origine sull'orlo
## della banchina.

const F := preload("res://scripts/risalita/fiume_gioco.gd")
const DIR := "res://assets/fiume_stupore/"
const CHI := GalleriaNanna.CHI

## Il tratto, i metri fra cui la scena è viva, dove la corrente si ferma e per quanto (solo al primo giro).
var tratto := &"Giusto2"
var s_da := 11.0
var s_ferma := 18.5
var durata := 9.0
var s_fino := 25.0
## L'angolo sull'anello (gradi) e quanto palco si libera dalla roccia (gradi ai lati).
var angolo := 224.0
var largo := 9.5

var casa: Node3D
var fiume: FiumeLento
var viva := false
var t := 0.0
var ferma := false
var t_ferma := 0.0
## Il giro per cui è vestita la scena (0: il primo).
var vestita := -1
var _pupazzi: Array[Node3D] = []
var _mat_visi: Array[BaseMaterial3D] = []
var _luci: Array[Light3D] = []
var _suonati := {}


func costruisci() -> void:
	var p := F.anello(angolo, F.R + F.W * 0.5)
	var fuori := Vector3(p.x, 0.0, p.z).normalized()
	transform = Transform3D(Basis(Vector3.UP.cross(-fuori).normalized(), Vector3.UP, -fuori), p)
	# la fermata è dove la ciambella passa proprio davanti
	var tr := fiume.get_node(NodePath(tratto)) as TrattoFiume
	var meglio := INF
	for k in int(tr.lunghezza() * 4.0):
		var q := to_local(tr.punto(k * 0.25))
		if absf(q.x) < meglio and q.z > 0.0 and q.z < 6.0:
			meglio = absf(q.x)
			s_fino += k * 0.25 - s_ferma
			s_da += k * 0.25 - s_ferma
			s_ferma = k * 0.25
	_libera_il_palco()
	_metti()
	visible = false
	# (durata 0: la scena si vede passando, senza sosta. Il giro intero deve stare sotto i due minuti: tests/test_tempo_fiume.gd)
	if durata > 0.0:
		fiume.fermate.append({"id": StringName("scena_" + String(name)), "tratto": tratto, "s": s_ferma, "durata": durata, "giri": 0})
	fiume.fermata.connect(func(id: StringName, inizio: bool) -> void:
		if id == StringName("scena_" + String(name)):
			ferma = inizio
			t_ferma = 0.0
			_fermata(inizio))


## Le rocce della sponda di fuori davanti al palco (e quello che ci sta appeso) lasciano il posto alla scena.
func _libera_il_palco() -> void:
	for c in casa.get_children():
		var n := c as Node3D
		if n == null or n == self or n is MultiMeshInstance3D:
			continue
		var nome := String(n.name)
		if not (nome.begins_with("roccia") or nome.begins_with("liane") or nome.begins_with("lampada") or nome.begins_with("Lampada") or nome.begins_with("scaletta")):
			continue
		# (le scalette stanno sull'orlo dell'acqua, un palmo più in qua)
		if _sul_palco(n.position * (1.02 if nome.begins_with("scaletta") else 1.0)):
			n.visible = false
			n.set_meta(&"scena", true)
	var corpo: StaticBody3D = casa._collisioni
	for c in corpo.get_children():
		var f := c as CollisionShape3D
		if f and f.shape is BoxShape3D and (f.shape as BoxShape3D).size.y > 4.0 and (f.shape as BoxShape3D).size.z < 0.6 and _sul_palco(f.position):
			f.disabled = true


func _sul_palco(p: Vector3) -> bool:
	var r := Vector2(p.x, p.z).length()
	var g := fposmod(rad_to_deg(atan2(p.x, -p.z)), 360.0)
	return r > F.R + F.W * 0.5 and absf(rad_to_deg(angle_difference(deg_to_rad(g), deg_to_rad(angolo)))) < largo


## Le cose della scena: la fa ogni scena.
func _metti() -> void:
	pass


## [param g] = 0 il primo giro; 1: sulla settima sedia c'è un giubbotto da adulto col secchio senza faccia; 2: il secchio ha due
## occhi, e i pupazzi sono un metro più vicini; 3 o più: la scena è già accesa e ti stanno già guardando.
func _vesti(_g: int) -> void:
	pass


## Scatta il relè: la scena parte.
func _parte() -> void:
	pass


func _fermata(_inizio: bool) -> void:
	pass


func _vive(_delta: float) -> void:
	pass


func _spegni() -> void:
	pass


func _physics_process(delta: float) -> void:
	if fiume == null or not casa.costruita:
		return
	var qui := fiume.a_bordo() and StringName(fiume.tratto.name) == tratto and not fiume._nel_nero
	var g := mini(fiume.giri, 3)
	# (si riveste a scena spenta, mai in vista)
	if not viva and vestita != g:
		vestita = g
		_vesti(g)
	var vicino := qui and fiume.s > s_da - 9.0 and fiume.s < s_fino + 6.0
	visible = vicino or viva
	if qui and not viva and fiume.s > (s_da if g < 3 else s_da - 8.0) and fiume.s < s_fino:
		viva = true
		t = 0.0
		_suonati.clear()
		_parte()
	elif viva and (not qui or fiume.s > s_fino):
		viva = false
		ferma = false
		_spegni()
		# (chi viene morso dopo riparte da qui, non dall'imbarco: non deve riguardare lo spettacolo)
		if qui and fiume.s > s_fino:
			fiume.ripresa_tratto = fiume.get_node(NodePath(tratto)) as TrattoFiume
			fiume.ripresa_s = s_fino
	if viva:
		t += delta
		if ferma:
			t_ferma += delta
		_vive(delta)


func _una_volta(chiave: String, nome: StringName, dove := Vector3(0, 1.0, -2.5), db := 0.0, tono := 1.0) -> Node:
	if _suonati.has(chiave):
		return null
	_suonati[chiave] = true
	return Audio.suona(nome, to_global(dove), db, tono)


# --- i pezzi comuni --------------------------------------------------------------------------------------------

## Uno dei sei: il giubbotto da bambino imbottito sul manico di scopa, col suo secchiello per testa ([param viso]: 1 occhi
## aperti davanti, -1 chiusi). [param scala]: ognuno la sua altezza.
func pupazzo(i: int, scala := 1.0, viso := 1.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Pupazzo_" + String(CHI[i])
	var c := (load(DIR + "pupazzo.glb") as PackedScene).instantiate() as Node3D
	c.name = "Corpo"
	c.scale = Vector3.ONE * scala
	n.add_child(c)
	var te := Node3D.new()
	te.name = "Testa"
	te.position = Vector3(0, 1.10 * scala, 0)
	n.add_child(te)
	var s := GalleriaNanna.testa(i, load(DIR + "secchielli_visi.jpg"), _mat_visi)
	# (il viso con gli occhi aperti guarda -X nel secchiello, i chiusi +X: qui davanti è +Z)
	s.rotation.y = PI * 0.5 * viso
	s.scale = Vector3.ONE * 1.12
	te.add_child(s)
	_pupazzi.append(n)
	return n


func faretto(pos: Vector3, verso: Vector3, colore: Color, energia: float, portata: float, angolo_f := 40.0, ombra := false) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.name = "RibaltaGialla"      # (il nome colorato la tiene fuori dal 40% delle luci bianche)
	l.light_color = colore
	l.spot_range = portata
	l.spot_angle = angolo_f
	l.spot_attenuation = 0.9
	l.light_energy = 0.0
	l.shadow_enabled = ombra
	l.set_meta(&"energia", energia)
	l.set_meta(&"risveglio_ignora", true)
	add_child(l)
	l.look_at_from_position(to_global(pos), to_global(verso), Vector3.UP if absf((verso - pos).normalized().y) < 0.95 else Vector3.BACK)
	l.visible = false
	_luci.append(l)
	return l


## Le luci della scena a [param k] (0-1).
func luci_a(k: float) -> void:
	for l in _luci:
		l.visible = k > 0.001
		l.light_energy = float(l.get_meta(&"energia")) * k


## I barattoli con la lampadina, in fila sull'orlo del palco.
func ribalta(xs: Array) -> void:
	var glb := load(DIR + "barattolo_luce.glb") as PackedScene
	for x: float in xs:
		var b := glb.instantiate() as Node3D
		b.name = "Barattolo"
		b.position = Vector3(x, 0.0, -0.42)
		b.rotation.y = PI * 0.5 + 0.25 * sin(x * 3.0)
		add_child(b)


static func _rumore() -> NoiseTexture2D:
	if _rum == null:
		var f := FastNoiseLite.new()
		f.seed = 7
		f.frequency = 0.012
		_rum = NoiseTexture2D.new()
		_rum.width = 256
		_rum.height = 256
		_rum.seamless = true
		_rum.noise = f
	return _rum


static var _rum: NoiseTexture2D


## Il telo di lenzuoli cuciti, teso dietro la scena, e i due pali che lo reggono.
func telo(largo_t: float, alto: float, z: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fiume/telo_controluce.gdshader")
	m.set_shader_parameter(&"rumore", _rumore())
	var mi := MeshInstance3D.new()
	mi.name = "Telo"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 36
	for i in n:
		for k: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u: float = float(i + k[0]) / n
			var x := (u - 0.5) * largo_t
			var zz := -absf(u - 0.5) * -1.6 + 0.06 * sin(u * 38.0)
			st.set_uv(Vector2(u, 1.0 - k[1]))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(x, 0.02 + k[1] * alto, zz))
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position.z = z
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var legno := StandardMaterial3D.new()
	legno.albedo_color = Color(0.16, 0.11, 0.07)
	legno.roughness = 0.9
	for lato in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.name = "PaloTelo"
		var c := CylinderMesh.new()
		c.top_radius = 0.035
		c.bottom_radius = 0.045
		c.height = alto + 0.12
		c.radial_segments = 8
		p.mesh = c
		p.material_override = legno
		p.position = Vector3(lato * largo_t * 0.5, (alto + 0.12) * 0.5, z + 0.8)
		add_child(p)
	return m


## Le quinte nere ai lati e il cielo scuro sopra: dal canale si vede solo il palco.
func quinte(largo_q: float, alto: float, fondo: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.018, 0.016, 0.018)
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lato in [-1.0, 1.0]:
		var q := MeshInstance3D.new()
		q.name = "Quinta"
		var b := BoxMesh.new()
		b.size = Vector3(0.05, alto, fondo)
		q.mesh = b
		q.material_override = m
		q.transform = Transform3D(Basis(Vector3.UP, lato * 0.16), Vector3(lato * largo_q * 0.5, alto * 0.5, -0.5 - fondo * 0.5))
		add_child(q)


func _exit_tree() -> void:
	if fiume and is_instance_valid(fiume):
		fiume.fermate = fiume.fermate.filter(func(f: Dictionary) -> bool: return f.id != StringName("scena_" + String(name)))
