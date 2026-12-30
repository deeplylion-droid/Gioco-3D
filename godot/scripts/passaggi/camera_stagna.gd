class_name CameraStagna
extends Node3D
## Il passaggio fra due zone (interfaccia, punto 10). Entri, e la porta ti si chiude alle spalle. Una stanzetta di ferro,
## l'acqua alle ginocchia, una lampada rossa. L'acqua scende dalla grata; la lampada diventa gialla: dove è asciutto lei non
## entra. Poi il volantino lo giri tu.
## L'ACQUA CHE CALA È LA BARRA DI CARICAMENTO: il livello è 1 meno l'avanzamento, e ci mette almeno 6 secondi. Se il disco è
## lento si ferma a dieci centimetri e gocciola.
##
##   var c := preload("res://scenes/passaggi/camera_stagna.tscn").instantiate() as CameraStagna
##   c.avanzamento = func(): return Zone.avanzamento(&"fiume")     # 0-1; senza, dura il minimo
##   c.chiusa.connect(func(): Zone.libera(&"interni"); Zone.prepara(&"fiume"))   # prima si libera, poi si carica
##
## Coordinate: l'origine al centro, sul piano delle due soglie. Si entra da +Z e si esce verso -Z. Il pavimento sta mezzo metro
## più giù, con due gradini per parte: è una vasca, e l'acqua non arriva mai alle soglie. Ingombro: [constant SCATOLA].
## Al massimo quattro in un capitolo, e ognuna ha una cosa sua: [member oblo], [member rosa], [member risale], o niente.

## La porta d'ingresso si è chiusa: qui si libera la zona di prima.
signal chiusa
## Asciutta: si può girare il volantino.
signal asciutta
## La porta d'uscita comincia ad aprirsi.
signal aperta

enum Fase { ATTESA, CHIUDE, CALA, ASCIUTTA, GIRA, APERTA }

const LARGA := 2.2
const LUNGA := 3.2
const ALTA := 2.5
const FONDO := -0.5
const GRADINO := 0.25
const MURO := 0.2
## Quanto spazio serve nel livello, muri compresi (senza il giro delle due porte, che si aprono in fuori: 1 m per parte).
const SCATOLA := AABB(Vector3(-1.3, -0.7, -1.8), Vector3(2.6, 3.4, 3.6))
const PIENA := -0.07
const VUOTA := FONDO - 0.03
## Dove si ferma se la zona non è pronta: dieci centimetri.
const FERMA := FONDO + 0.10
const MINIMO := 6.0
## Il gesto delle zone vere (mani): si tiene, non si preme.
const GIRO := 0.9

## Che cosa ha questa di suo.
@export var oblo := false
## Lei è stata qui: il rosa scende con l'acqua.
@export var rosa := false
## Quando sembra finita, per un istante l'acqua risale (una sola in tutto il gioco).
@export var risale := false

## Quanto è pronta la zona che viene, da 0 a 1.
var avanzamento := Callable()
var fase := Fase.ATTESA
var acqua: WaterBody

var _entrata: PortaDiCamera
var _uscita: PortaDiCamera
var _volantino: Interactable
var _lampada: OmniLight3D
var _vetro_lampada: StandardMaterial3D
var _luce_rosa: OmniLight3D
var _mat_oblo: ShaderMaterial
var _t := 0.0
var _giro := 0.0
var _livello := 0.0            # 0 piena, 1 vuota
var _risalita := -1.0
var _gorgoglio: Node
var _goccia := 0.0


func _ready() -> void:
	_costruisci()
	_entrata.chiusa.connect(func():
		fase = Fase.CALA
		_t = 0.0
		chiusa.emit())


## Si riparte da qui dentro o da oltre: la porta di dietro è chiusa, è asciutto, quella davanti è aperta.
func gia_passata() -> void:
	_entrata.chiudi(true)
	_livello = 1.0
	_quota(VUOTA)
	_colora(1.0)
	fase = Fase.APERTA
	_volantino.enabled = false
	_uscita.apri(true)


## Quanta acqua c'è, da 1 (alle ginocchia) a 0.
func quanta_acqua() -> float:
	return 1.0 - _livello


## Il pelo dell'acqua a [param y] metri dalla soglia.
func _quota(y: float) -> void:
	acqua.level = global_position.y + y
	acqua.target_level = acqua.level


## Il pelo, in metri dalla soglia.
func pelo() -> float:
	return acqua.level - global_position.y


func _pronta() -> float:
	return clampf(float(avanzamento.call()), 0.0, 1.0) if avanzamento.is_valid() else 1.0


func _dentro() -> bool:
	var g := GameState.player
	if not is_instance_valid(g) or not g.is_inside_tree():
		return false
	var p := to_local(g.global_position)
	# (tutto dentro: la porta non deve toccarlo)
	return absf(p.x) < LARGA * 0.5 and p.y > FONDO - 0.3 and p.y < 1.0 and p.z < LUNGA * 0.5 - 0.55 and p.z > -LUNGA * 0.5


func _physics_process(delta: float) -> void:
	_t += delta
	match fase:
		Fase.ATTESA:
			if _dentro():
				fase = Fase.CHIUDE
				_entrata.chiudi()
		Fase.CALA:
			_cala(delta)
		Fase.ASCIUTTA, Fase.GIRA:
			_gira(delta)


func _cala(delta: float) -> void:
	var tempo := smoothstep(0.0, 1.0, _t / MINIMO)
	var vuole := minf(tempo, _pronta())
	# (senza zona pronta non finisce mai di svuotarsi: dieci centimetri, e gocciola)
	if _pronta() < 1.0:
		vuole = minf(vuole, inverse_lerp(PIENA, VUOTA, FERMA))
	var prima := _livello
	_livello = move_toward(_livello, maxf(_livello, vuole), delta / 3.0)
	_quota(lerpf(PIENA, VUOTA, _livello))
	var corre := (_livello - prima) / maxf(delta, 0.0001)
	acqua.set_flow(0, to_global(Vector3(0, 0, 0.1)), 0.9, clampf(corre * 3.0, 0.0, 1.0), 0.8, 0.05)
	if corre > 0.02 and not is_instance_valid(_gorgoglio):
		_gorgoglio = Audio.crea_loop(&"scarico_loop", self)
	if is_instance_valid(_gorgoglio):
		_gorgoglio.set(&"volume", clampf(corre * 6.0, 0.0, 1.0))
	elif corre < 0.02:
		_goccia -= delta
	if corre <= 0.02 and _livello > 0.3:
		_goccia -= delta
		if _goccia <= 0.0:
			_goccia = randf_range(0.7, 1.6)
			Audio.suona(&"goccia_acqua", to_global(Vector3(randf_range(-0.6, 0.6), FONDO, 0.1)))
	_luce_rosa.light_energy = 0.35 * (1.0 - _livello) if rosa else 0.0
	_colora(smoothstep(0.86, 1.0, _livello))
	if oblo:
		_mat_oblo.set_shader_parameter(&"luci", 1.0 - smoothstep(0.6, 4.0, _t))
		_mat_oblo.set_shader_parameter(&"livello", smoothstep(4.0, 7.5, _t))
		_mat_oblo.set_shader_parameter(&"rosa", (_t - 6.2) / 2.0 if _t > 6.2 and _t < 8.2 else -1.0)
	if _livello >= 0.999 and _t >= MINIMO:
		if risale and _risalita < 0.0:
			_risalita = 0.0
		if _risalita >= 0.0 and _risalita < 1.0:
			_su_e_giu(delta)
			return
		fase = Fase.ASCIUTTA
		if is_instance_valid(_gorgoglio):
			_gorgoglio.queue_free()
		acqua.clear_flow(0)
		_volantino.enabled = true
		Audio.suona(&"rele_clac", _volantino)
		asciutta.emit()


## Un palmo d'acqua torna su, si ferma, e se ne va. Non succede niente. La lampada ci mette un attimo in più.
func _su_e_giu(delta: float) -> void:
	_risalita = minf(_risalita + delta / 2.6, 1.0)
	var su := sin(PI * _risalita)
	_quota(lerpf(VUOTA, FONDO + 0.16, su * su))
	_colora(1.0 - su)


func _gira(delta: float) -> void:
	var g := GameState.player
	var tiene := fase == Fase.GIRA and is_instance_valid(g) and Input.is_action_pressed(&"interact") \
			and g.global_position.distance_to(_volantino.global_position) < 2.2
	if fase == Fase.GIRA and not tiene:
		fase = Fase.ASCIUTTA
	_giro = move_toward(_giro, 1.0 if tiene else 0.0, delta / (GIRO if tiene else 0.4))
	_uscita.gira_volantino(_giro)
	if _giro >= 1.0:
		fase = Fase.APERTA
		_volantino.enabled = false
		_uscita.apri()
		aperta.emit()


## La lampada della lingua dei colori: rossa finché c'è acqua, gialla all'asciutto.
func _colora(k: float) -> void:
	var c := Color(1.0, 0.13, 0.07).lerp(Color(1.0, 0.72, 0.30), k)
	_lampada.light_color = c
	_lampada.light_energy = lerpf(2.6, 3.2, k)
	_vetro_lampada.emission = c


# --- La stanza ---------------------------------------------------------------------------------

func _costruisci() -> void:
	var ferro := _pelle("vernice", Color(0.36, 0.40, 0.38))
	var ruggine := _pelle("antiruggine", Color(0.33, 0.28, 0.24))
	var zinco := _pelle("zinco", Color(0.42, 0.44, 0.44))
	var x := LARGA * 0.5
	var z := LUNGA * 0.5
	var su := ALTA
	var vano := PortaStagna.LARGO + PortaStagna.FASCIA * 2.0
	var alto_vano := PortaStagna.ALTO + PortaStagna.FASCIA
	var muri: Array = [
		# pavimento e soffitto
		[Vector3(LARGA + 2 * MURO, MURO, LUNGA + 2 * MURO), Vector3(0, FONDO - MURO * 0.5, 0), ruggine],
		[Vector3(LARGA + 2 * MURO, MURO, LUNGA + 2 * MURO), Vector3(0, su + MURO * 0.5, 0), ferro],
		# i fianchi
		[Vector3(MURO, su - FONDO, LUNGA + 2 * MURO), Vector3(-x - MURO * 0.5, (su + FONDO) * 0.5, 0), ferro],
		[Vector3(MURO, su - FONDO, LUNGA + 2 * MURO), Vector3(x + MURO * 0.5, (su + FONDO) * 0.5, 0), ferro]]
	for s: float in [-1.0, 1.0]:
		var zm := s * (z + MURO * 0.5)
		var spalla := (LARGA - vano) * 0.5
		for l: float in [-1.0, 1.0]:
			muri.append([Vector3(spalla, su, MURO), Vector3(l * (vano + spalla) * 0.5, su * 0.5, zm), ferro])
		muri.append([Vector3(vano, su - alto_vano, MURO), Vector3(0, (su + alto_vano) * 0.5, zm), ferro])
		# sotto la soglia, e i due gradini
		muri.append([Vector3(LARGA, -FONDO, MURO), Vector3(0, FONDO * 0.5, zm), ruggine])
		muri.append([Vector3(LARGA, GRADINO, 0.34), Vector3(0, FONDO + GRADINO * 0.5, s * (z - 0.17)), ruggine])
	var corpo := StaticBody3D.new()
	corpo.name = "Muri"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	add_child(corpo)
	for m in muri:
		_pezzo(corpo, m[0], m[1], m[2])
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = m[0]
		f.shape = b
		f.position = m[1]
		corpo.add_child(f)
	# le nervature dei fianchi, saldate ai muri
	for zz: float in [-0.8, 0.0, 0.8]:
		for l: float in [-1.0, 1.0]:
			_pezzo(self, Vector3(0.07, su - FONDO, 0.05), Vector3(l * (x - 0.035), (su + FONDO) * 0.5, zz), ferro)
	# il segno dell'acqua: una riga di calcare dove si ferma sempre
	for l: float in [-1.0, 1.0]:
		_pezzo(self, Vector3(0.004, 0.035, LUNGA), Vector3(l * (x - 0.002), PIENA, 0), zinco)
	# la grata: un pozzetto con otto sbarre
	_pezzo(self, Vector3(0.62, 0.012, 0.62), Vector3(0, FONDO + 0.006, 0.1), _nero())
	for i in 8:
		_pezzo(self, Vector3(0.025, 0.02, 0.62), Vector3(-0.28 + 0.08 * i, FONDO + 0.02, 0.1), zinco)
	for l: float in [-1.0, 1.0]:
		_pezzo(self, Vector3(0.66, 0.024, 0.03), Vector3(0, FONDO + 0.012, 0.1 + l * 0.325), zinco)
	# il tubo che porta via l'acqua: dal soffitto al pavimento, con le staffe
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.055
	tubo.bottom_radius = 0.055
	tubo.height = su - FONDO
	tubo.radial_segments = 20
	_mesh(self, tubo, Vector3(-x + 0.09, (su + FONDO) * 0.5, 0.42), ruggine)
	for y: float in [0.1, 1.3, 2.2]:
		_pezzo(self, Vector3(0.10, 0.04, 0.14), Vector3(-x + 0.05, y, 0.42), zinco)
	_porte()
	_luci(zinco)
	_metti_acqua()
	if oblo:
		_metti_oblo(zinco)


func _porte() -> void:
	_uscita = PortaDiCamera.new()
	_uscita.name = "Uscita"
	_uscita.position = Vector3(0, 0, -LUNGA * 0.5)
	add_child(_uscita)
	_entrata = PortaDiCamera.new()
	_entrata.name = "Entrata"
	_entrata.position = Vector3(0, 0, LUNGA * 0.5)
	_entrata.rotation.y = PI
	add_child(_entrata)
	_entrata.apri(true)
	_volantino = Interactable.new()
	_volantino.name = "Volantino"
	_volantino.prompt = "Gira (tieni premuto)"
	_volantino.gesto = &"volantino"
	_volantino.mano_su = _uscita.ruota_davanti()
	_volantino.enabled = false
	_volantino.position = Vector3(0, PortaStagna.ALTO * 0.55, -LUNGA * 0.5 - PortaStagna.MURO - 0.02)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.6, 0.6, 0.35)
	f.shape = b
	_volantino.add_child(f)
	add_child(_volantino)
	_volantino.interacted.connect(func(_by):
		if fase == Fase.ASCIUTTA:
			fase = Fase.GIRA
			Audio.suona(&"cancello_ruota", _volantino, -4.0))


func _luci(zinco: Material) -> void:
	_vetro_lampada = StandardMaterial3D.new()
	_vetro_lampada.albedo_color = Color(0.9, 0.85, 0.8)
	_vetro_lampada.emission_enabled = true
	_vetro_lampada.emission_energy_multiplier = 2.6
	_pezzo(self, Vector3(0.16, 0.05, 0.34), Vector3(0, ALTA - 0.025, 0.1), zinco)
	var v := CapsuleMesh.new()
	v.radius = 0.045
	v.height = 0.26
	var mv := _mesh(self, v, Vector3(0, ALTA - 0.09, 0.1), _vetro_lampada)
	mv.rotation_degrees.x = 90.0
	for i in 4:
		_mesh(self, _anello(), Vector3(0, ALTA - 0.09, 0.0025 + 0.065 * i), zinco).rotation_degrees.x = 90.0
	_lampada = OmniLight3D.new()
	_lampada.name = "Lampada"
	_lampada.position = Vector3(0, ALTA - 0.28, 0.1)
	_lampada.omni_range = 5.0
	_lampada.shadow_enabled = true
	add_child(_lampada)
	_colora(0.0)
	_luce_rosa = OmniLight3D.new()
	_luce_rosa.name = "Rosa"
	_luce_rosa.light_color = Color(1.0, 0.302, 0.659)
	_luce_rosa.light_energy = 0.35 if rosa else 0.0
	_luce_rosa.omni_range = 2.4
	_luce_rosa.position = Vector3(0, FONDO + 0.12, 0.1)
	_luce_rosa.visible = rosa
	add_child(_luce_rosa)


func _metti_acqua() -> void:
	acqua = WaterBody.new()
	acqua.name = "Acqua"
	acqua.size = Vector2(LARGA, LUNGA)
	# (il pelo e il fondo della WaterBody sono quote del mondo)
	acqua.bottom = global_position.y + FONDO
	acqua.max_level = global_position.y + PIENA
	acqua.env_box_min = global_position + Vector3(-1.1, FONDO, -1.6)
	acqua.env_box_max = global_position + Vector3(1.1, ALTA, 1.6)
	acqua.capture_env_cubemap = false
	var s := WaterStyle.new()
	s.turbidity = 1.1
	s.onde_forza = 0.2
	if rosa:
		s.scatter_color = Color(0.62, 0.16, 0.38)
		s.scatter_ambient = 0.09
	else:
		s.scatter_color = Color(0.10, 0.26, 0.24)
	acqua.style = s
	add_child(acqua)
	_quota(PIENA)


func _metti_oblo(zinco: Material) -> void:
	# sul muro da cui sei entrato, accanto alla porta: guarda verso la zona che hai lasciato
	var c := Vector3(0.84, 1.52, LUNGA * 0.5 - 0.004)
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.30)
	_mat_oblo = ShaderMaterial.new()
	_mat_oblo.shader = load("res://shaders/acqua_oblo.gdshader")
	var v := _mesh(self, q, c, _mat_oblo)
	v.rotation.y = PI
	var a := TorusMesh.new()
	a.inner_radius = 0.145
	a.outer_radius = 0.19
	a.rings = 32
	a.ring_segments = 10
	var g := _mesh(self, a, c, zinco)
	g.rotation_degrees.x = 90.0
	for i in 6:
		var b := CylinderMesh.new()
		b.top_radius = 0.011
		b.bottom_radius = 0.011
		b.height = 0.02
		b.radial_segments = 6
		_mesh(self, b, c + Vector3(sin(i * TAU / 6.0), cos(i * TAU / 6.0), 0) * 0.168 + Vector3(0, 0, -0.024), zinco).rotation_degrees.x = 90.0


static func _anello() -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = 0.058
	t.outer_radius = 0.066
	t.rings = 16
	t.ring_segments = 5
	return t


func _pelle(strato: String, colore: Color) -> Material:
	var m := Superfici.materiale(strato, "", {"tinta": colore})
	if m:
		return m
	var s := StandardMaterial3D.new()
	s.albedo_color = colore
	s.metallic = 0.3
	s.roughness = 0.6
	return s


func _nero() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.01, 0.012, 0.012)
	return m


func _pezzo(padre: Node3D, misure: Vector3, dove: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = misure
	return _mesh(padre, b, dove, m)


func _mesh(padre: Node3D, mesh: Mesh, dove: Vector3, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.position = dove
	i.material_override = m
	padre.add_child(i)
	return i
