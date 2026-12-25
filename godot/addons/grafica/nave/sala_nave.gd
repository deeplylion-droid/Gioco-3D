class_name SalaNave
extends Node3D
## La sala principale sulla nave: gli oblò danno sul mare, dalle otto lastre rotte della cupola scendono otto colonne di
## pioggia, e la zona dice a Nave quanta tempesta c'è (di più dopo il blackout). La crea LookSala con gli altri effetti.
##
## Per le altre squadre: SalaNave.arrivo(i) dove tocca terra adesso la colonna i (suono, schizzi), e
## SalaNave.sotto_pioggia(punto) quanto ci si è sotto, da 0 a 1 (lo zaino che tamburella, la pelle bagnata).

## I buchi veri della cupola (misurati sul modello, tools/blender/ambiente_sala.py): centro, larghezza della lastra, e la
## quota dove arriva l'acqua (pavimento, fondo della piscina o pelo della pozza).
const BUCHI := [
	[Vector3(6.89, 15.65, -10.66), 1.75, -0.39], [Vector3(1.04, 14.53, -15.60), 2.09, 0.0],
	[Vector3(-3.24, 17.26, -8.95), 1.0, -0.67], [Vector3(-3.95, 17.26, -8.24), 1.0, -0.79],
	[Vector3(-12.20, 13.22, -3.80), 2.41, 0.0], [Vector3(-6.76, 14.53, 3.24), 2.09, -1.5],
	[Vector3(1.04, 14.53, 5.60), 2.09, 0.0], [Vector3(1.96, 17.73, -2.61), 0.61, -1.5],
]
const PROFONDO := 1.6
const STRISCE := 320
const SCHIZZI := 40
const FORZA := 0.35
const FORZA_AL_BUIO := 0.65

const OBLO := preload("res://addons/grafica/nave/oblo_mare.gdshader")
const PIOGGIA := preload("res://addons/grafica/nave/pioggia_buco.gdshader")
const VELO := preload("res://addons/grafica/nave/velo_pioggia.gdshader")
const SPRUZZI := preload("res://addons/grafica/nave/spruzzi_pioggia.gdshader")
const CERCHI := preload("res://addons/grafica/nave/cerchi_pioggia.gdshader")

## La radice della sala (dove stanno gli oblò).
var sala: Node3D
var zona: ZonaNave
var onda: OndaSala
var fascio: Fascio
## La condensa sugli oblò (vetri_appannati.gd): si pulisce col palmo o col getto.
var vetri: Node3D
var _pioggia: MultiMeshInstance3D
var _cerchi: MultiMeshInstance3D
var _velo: MultiMeshInstance3D
var _spruzzi: MultiMeshInstance3D
var _nebbie: Array[FogVolume] = []
var _giu := Vector3.ZERO
var _tocco := 0.0
var _fogli: Array[MeshInstance3D] = []
var _chiusi := false
var _fossa: LeiSbuca


func _ready() -> void:
	_oblo()
	_colonne()
	_teli()
	onda = OndaSala.new()
	onda.sala = sala
	add_child(onda)
	_aggancia_fossa.call_deferred()
	zona = ZonaNave.crea(&"sala", Vector3(0, 7.5, -2.0), Vector3(41, 21, 45), FORZA, 0.5)
	if GameState.luci == GameState.Luci.BLACKOUT:
		zona.forza = FORZA_AL_BUIO
	add_child(zona)
	GameState.luci_cambiate.connect(func(fase: GameState.Luci):
		zona.cambia_forza(FORZA_AL_BUIO if fase == GameState.Luci.BLACKOUT else FORZA))
	# Quanta parete asciutta c'è davvero sopra il pelo: la pozza ha il bordo un metro e mezzo più su.
	for b in [["AcquaPozza", 0.2], ["AcquaVascaArrivo", 0.13]]:
		for a in get_tree().root.find_children(b[0], "WaterBody", true, false):
			(a as WaterBody).bordo_libero = b[1]


## Dove tocca terra adesso la colonna [param i].
static func arrivo(i: int) -> Vector3:
	var b: Array = BUCHI[i]
	var g: Vector3 = Nave.giu
	return b[0] + g * ((b[0].y - b[2]) / maxf(-g.y, 0.2))


## Quanto [param p] è sotto una delle colonne (0-1).
static func sotto_pioggia(p: Vector3) -> float:
	if not Nave.pioggia_dentro:
		return 0.0
	var quanto := 0.0
	var g: Vector3 = Nave.giu
	for b in BUCHI:
		if p.y >= b[0].y:
			continue
		var c: Vector3 = b[0] + g * ((b[0].y - p.y) / maxf(-g.y, 0.2))
		var fuori := maxf(absf(p.x - c.x) - b[1] * 0.5, absf(p.z - c.z) - PROFONDO * 0.5)
		quanto = maxf(quanto, 1.0 - smoothstep(-0.2, 0.25, fuori))
	return quanto * Nave.pioggia


## Un campione di ogni shader della nave viva, per il riscaldamento (RiscaldamentoShader.effetti_campione).
static func campioni() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var q := QuadMesh.new()
	var piano := PlaneMesh.new()
	for f in ["pioggia_buco", "velo_pioggia", "cerchi_pioggia", "spruzzi_pioggia", "aria_vicina", "fiato", "perle", "oblo_mare", "lama_onda", "fascio"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://addons/grafica/nave/%s.gdshader" % f)
		var g: GeometryInstance3D
		if f in ["oblo_mare", "fascio", "lama_onda"]:
			g = MeshInstance3D.new()
			(g as MeshInstance3D).mesh = Fascio.cono(1.0, 0.4) if f == "fascio" else (piano if f == "lama_onda" else q)
		else:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = f in ["pioggia_buco", "spruzzi_pioggia", "aria_vicina", "fiato", "perle"]
			mm.mesh = piano if f == "cerchi_pioggia" else q
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D.IDENTITY)
			if mm.use_custom_data:
				mm.set_instance_custom_data(0, Color(0.5, 0.5, 0.5, 0.1))
			g = MultiMeshInstance3D.new()
			(g as MultiMeshInstance3D).multimesh = mm
			g.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
		g.name = "Nave_" + f
		g.material_override = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		out.append(g)
	return out


func _oblo() -> void:
	if sala == null:
		return
	var o := sala.find_child("sala_obloi", true, false) as MeshInstance3D
	if o == null:
		return
	var m := ShaderMaterial.new()
	m.shader = OBLO
	m.set_shader_parameter("cieco", Vector2(0.0, -3.5))   # a est, dietro, c'è la torre degli scivoli
	for i in o.mesh.get_surface_count():
		var mat := o.mesh.surface_get_material(i)
		if mat and mat.resource_name == "M_amb_vetro_oblo":
			o.set_surface_override_material(i, m)
	vetri = preload("res://addons/grafica/nave/vetri_appannati.gd").new()
	vetri.name = "VetriAppannati"
	vetri.mat = m
	add_child(vetri)
	# Il soffitto e le pareti alte sono fogli a una faccia sola: la luce del lampo li attraversava da fuori, e la sala
	# restava tagliata da una diagonale (collaudo del 24 dicembre). Finché c'è il lampo fanno ombra
	# dalle due facce, ed entra solo dalla cupola e dagli oblò; la luna in calma resta quella tarata.
	for nome in ["sala_soffitto", "sala_pareti_alte"]:
		var p := sala.find_child(nome, true, false) as MeshInstance3D
		if p:
			_fogli.append(p)
	# I muri hanno i fori veri: senza l'ombra dei vetri il lampo radente stampa i dischi sul pavimento.
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## L'ombra sulla cupola, una volta sola per partita: un lampo dall'alto stampa sul fondo della piscina la gabbia dei
## costoloni, e fra i costoloni nove nastri larghi un metro che abbracciano tutta la cupola. Chi alza la testa vede buio.
## La chiama il Regista (o jilly-mente) col giocatore nella piscina; falso se è già successa o se non si può.
func ombra_sulla_cupola() -> bool:
	if Regista.visto(&"sala_ombra_cupola") or not Nave.attiva or not Regista.chiedi(&"sala_ombra_cupola"):
		return false
	var o := _cosa_fuori()
	add_child(o)
	Nave.svela(o, 0.14)
	Nave.fulmine(1.3, 0.6, false)
	Regista.fatto(&"sala_ombra_cupola", 2)
	get_tree().create_timer(1.0, false).timeout.connect(o.queue_free)
	return true


## Nove nastri stesi fuori dal vetro e un corpo sulla cima: solo ombra, mai visibili.
static func _cosa_fuori() -> MeshInstance3D:
	var c := Vector3(0.0, -0.114, -5.0)
	var r := 18.35
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a0 := TAU * k / 9.0 + 0.3
		var prima := [Vector3.ZERO, Vector3.ZERO]
		for i in 41:
			var t := i / 40.0
			var phi := lerpf(0.02, 0.86, t)
			var th := a0 + 0.55 * sin(t * 3.0 + k * 1.7) + 0.12 * sin(t * 9.0 + k)
			var w := lerpf(0.85, 0.16, pow(t, 0.8)) * (1.0 + 0.18 * sin(t * 30.0 + k * 2.0))
			var p := c + Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th)) * r
			var lato := Vector3(-sin(th), 0.0, cos(th)) * w
			if i > 0:
				for v: Vector3 in [prima[0], prima[1], p + lato, prima[0], p + lato, p - lato]:
					st.add_vertex(v)
			prima = [p - lato, p + lato]
	for i in 48:
		var b0 := TAU * i / 48.0
		var b1 := TAU * (i + 1) / 48.0
		st.add_vertex(c + Vector3.UP * (r + 0.3))
		st.add_vertex(c + Vector3(cos(b0) * 3.1, r - 0.1, sin(b0) * 2.6))
		st.add_vertex(c + Vector3(cos(b1) * 3.1, r - 0.1, sin(b1) * 2.6))
	var mi := MeshInstance3D.new()
	mi.name = "OmbraSullaCupola"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


## Il mare trattiene il fiato (FiatoDelMare), una volta sola per partita, nella sala al buio. [param lei] è la sua testa o
## la sua luce: il rosa delle gocce parte da lì. Falso se è già successo o se non si può.
static func trattieni_il_fiato(lei: Node3D, secondi := 6.0) -> bool:
	if not Nave.fiato or not Nave.attiva or Nave.ritmo < 1.0 or lei == null or not lei.is_inside_tree() \
			or Regista.visto(&"sala_fiato"):
		return false
	var f := FiatoDelMare.new()
	f.lei = lei
	f.secondi = secondi
	lei.get_tree().root.add_child(f)
	Regista.fatto(&"sala_fiato", 3)
	return true


## Finché la mente di lei non lo comanda da sé: alla fossa, la prima volta che la vedi bene. Nei secondi in cui il mare è
## fermo non può prenderti.
func _aggancia_fossa() -> void:
	for n in get_tree().root.find_children("*", "LeiSbuca", true, false):
		var l := n as LeiSbuca
		l.vista.connect(func():
			if GameState.luci == GameState.Luci.BLACKOUT and l.medusa and trattieni_il_fiato(l.medusa):
				_fossa = l)
		l.spruzzata.connect(Nave.respinta)
		l.andata_via.connect(_onda_dopo)


## Lei se n'è andata offesa: poco dopo arriva la grande onda (se il giocatore è ancora in sala, e quando si può).
func _onda_dopo() -> void:
	await get_tree().create_timer(14.0, false).timeout
	for i in 20:
		if not is_inside_tree() or Nave.zona != zona or Nave.grande_onda():
			return
		await get_tree().create_timer(2.0, false).timeout


## Le pulci di mare dove la luce tocca terra, e un cono di luce solo, quello del lampione sulla vasca di lei.
func _vive() -> void:
	for z in [[Vector3(10.2, 0.0, -11.8), Vector2(3.0, 3.0)], [Vector3(-11.4, 0.0, -5.0), Vector2(3.0, 1.6)]]:
		add_child(PulciDiMare.crea(z[0], z[1]))
	var lampione := sala.find_child("luce_lampione", true, false) as SpotLight3D if sala else null
	if lampione:
		fascio = Fascio.metti(lampione, 5.0, 1.5, 0.22)


## I due teli con la mascotte, appesi coi cavi alla trave a 10,9 m: pendono coi cavi, il faretto e la sua luce.
func _teli() -> void:
	if sala == null:
		return
	for i in 2:
		var perno := Vector3(-5.6 if i == 0 else 5.6, 10.9, 9.8)
		for n in sala.find_children("*cartellone_mascotte_%d*" % i, "Node3D", true, false):
			if n is MeshInstance3D and not (n.get_parent() is MeshInstance3D):
				Nave.appendi(n, sala.global_transform * perno, 5.6, 6.0)
		for l in sala.find_children("luce_cartellone*", "Light3D", true, false):
			if signf((l as Node3D).position.x) == signf(perno.x):
				Nave.appendi(l, sala.global_transform * perno, 5.6, 6.0)


func _colonne() -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_pioggia = _multi(q, PIOGGIA, BUCHI.size() * STRISCE, true)
	var piano := PlaneMesh.new()
	piano.size = Vector2.ONE
	_cerchi = _multi(piano, CERCHI, BUCHI.size(), false)
	_velo = _multi(q, VELO, BUCHI.size(), false)
	_spruzzi = _multi(q, SPRUZZI, BUCHI.size() * SCHIZZI, true)
	for i in BUCHI.size():
		var b: Array = BUCHI[i]
		var alta: float = b[0].y - b[2]
		for k in STRISCE:
			var n := i * STRISCE + k
			_pioggia.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(b[1], alta, PROFONDO)), b[0]))
			_pioggia.multimesh.set_instance_custom_data(n, Color(caso.randf(), caso.randf(), caso.randf(), caso.randf()))
		for k in SCHIZZI:
			_spruzzi.multimesh.set_instance_transform(i * SCHIZZI + k, Transform3D(Basis.from_scale(Vector3(b[1], alta, PROFONDO)),
					Vector3(b[0].x, b[2], b[0].z)))
			_spruzzi.multimesh.set_instance_custom_data(i * SCHIZZI + k, Color(caso.randf(), caso.randf(), caso.randf(), caso.randf()))
		_velo.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(b[1], alta, PROFONDO)), b[0]))
		_cerchi.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(b[1] + 0.8, alta, 2.4)),
				Vector3(b[0].x, b[2] + 0.02, b[0].z)))
		var fv := FogVolume.new()
		fv.name = "Colonna%d" % i
		fv.shape = RenderingServer.FOG_VOLUME_SHAPE_CYLINDER
		fv.size = Vector3(b[1] + 0.6, alta, PROFONDO + 0.6)
		var fm := FogMaterial.new()
		fm.density = 0.035
		fm.albedo = Color(0.75, 0.82, 0.9)
		fm.edge_fade = 0.7
		fv.material = fm
		add_child(fv)
		_nebbie.append(fv)


func _multi(mesh: Mesh, shader: Shader, quante: int, coi_dati: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = coi_dati
	mm.mesh = mesh
	mm.instance_count = quante
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = shader
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.custom_aabb = AABB(Vector3(-15, -2.5, -18), Vector3(25, 21, 26))
	if shader == PIOGGIA:
		Strati.metti(mi, Tempesta.STRATO_NO_LAMPO)   # la luna la accendeva tutta: bacchette azzurre contro il nero
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	# Finché la Tempesta decide da sé i suoi lampi, pioggia e oblò si accendono con quelli.
	var look := get_parent() as LookSala
	if look and is_instance_valid(look.tempesta) and look.tempesta.intensita > 0.003 and not Nave.fulmini_da_soli:
		Nave.segna_lampo(look.tempesta.intensita, look.tempesta.luce.global_basis.z)
	if _fossa:
		if is_instance_valid(_fossa) and Nave.ritmo < 1.0:
			_fossa.in_vista_t = 0.0
		else:
			_fossa = null
	var lampeggia: bool = Nave.lampo_adesso > 0.003
	if lampeggia != _chiusi:
		_chiusi = lampeggia
		for p in _fogli:
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if lampeggia else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var piove := Nave.pioggia_dentro and Nave.pioggia > 0.0
	_pioggia.visible = piove
	_cerchi.visible = piove
	_velo.visible = piove
	_spruzzi.visible = piove
	var chiara: float = clampf(Nave.lampo_adesso * 1.5, 0.0, 1.0)
	for f in _nebbie:
		f.visible = piove and chiara > 0.02   # in calma niente nebbia: sembrava una tenda
		if f.visible:
			(f.material as FogMaterial).density = 0.05 * chiara
	if not piove:
		return
	if not Nave.giu.is_equal_approx(_giu):
		_giu = Nave.giu
		var gira := Basis(Quaternion(Vector3.DOWN, _giu))
		for i in _nebbie.size():
			_nebbie[i].transform = Transform3D(gira, (BUCHI[i][0] + arrivo(i)) * 0.5)
	# dove arriva nell'acqua, l'acqua si increspa
	_tocco -= delta * Nave.ritmo
	if _tocco <= 0.0:
		_tocco = 0.07
		for i in [5, 7]:
			var p := arrivo(i) + Vector3(randf_range(-0.5, 0.5) * BUCHI[i][1], 0.0, randf_range(-0.5, 0.5) * PROFONDO)
			var b := WaterManager.get_body_at(p) as WaterBody
			if b and not b.is_empty():
				b.add_impulse(p, 0.07, -0.008, 0.05)
