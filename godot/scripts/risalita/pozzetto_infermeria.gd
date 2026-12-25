class_name PozzettoInfermeria
extends Node3D
## La grata nel pavimento dell'infermeria, dove cammini entrando, e quello che ci passa sotto (squadra infermeria):
## - «Passa sotto la grata»: appoggiata la radiografia, una luce rosa sale dal pozzetto e le ombre delle sbarre corrono su
##   tutta la stanza, dalla porta da cui sei entrato a quella da cui uscirai. A metà si fermano: dietro le sbarre un occhio ti
##   guarda per 2 s. Poi riprende e va di là. Una volta sola, [constant DURATA] s; la grata la ferma, qui è sicuro.
## - «La cassaforte risponde»: a ogni scatto di rotella una nocca batte da sotto, ogni volta un po' più vicina alla grata.
##   Quando manca uno scatto solo e ti fermi, batte lei per prima.
## Origine al centro della grata, sul pavimento. Ritorno: [member passa_sotto] e [member risponde] falsi.

const LATO := 0.60
const FONDO := 0.90
const DURATA := 6.0
const ROSA := Color(1.0, 0.36, 0.66)
## Quanto resta della luce della stanza mentre passa.
const PENOMBRA := 0.34

static var passa_sotto := true
static var risponde := true

## Verso della corsa (dalla porta sud alla nord), nel piano.
var verso := Vector3(-0.55, 0.0, -0.84)
var infermeria: Node3D
var passata := false
var in_corso := false

var _luce: OmniLight3D
var _occhio: MeshInstance3D
var _perno: Node3D
var _t := 0.0
var _voce: Node
var _cassa: CassaforteRotelle
var _fermo := 0.0
var _anticipata := false
var _nocche := 0


func costruisci(inf: Node3D, mat_muri: Material, neg: Negatoscopio, cassa: CassaforteRotelle) -> void:
	infermeria = inf
	_cassa = cassa
	add_to_group(&"persist")
	var scuro := StandardMaterial3D.new()
	scuro.albedo_color = Color(0.10, 0.11, 0.11)
	scuro.metallic = 0.7
	scuro.roughness = 0.35
	# il pozzetto: quattro pareti e l'acqua nera in fondo
	var h := LATO * 0.5
	for d in [[Vector3(LATO + 0.1, FONDO, 0.05), Vector3(0, -FONDO * 0.5 - 0.02, -h - 0.025)], [Vector3(LATO + 0.1, FONDO, 0.05), Vector3(0, -FONDO * 0.5 - 0.02, h + 0.025)],
			[Vector3(0.05, FONDO, LATO), Vector3(-h - 0.025, -FONDO * 0.5 - 0.02, 0)], [Vector3(0.05, FONDO, LATO), Vector3(h + 0.025, -FONDO * 0.5 - 0.02, 0)]]:
		_box(d[0], d[1], mat_muri, "ParetePozzetto")
	var acqua := StandardMaterial3D.new()
	acqua.albedo_color = Color(0.004, 0.007, 0.008)
	acqua.roughness = 0.04
	acqua.metallic_specular = 0.8
	_box(Vector3(LATO, 0.02, LATO), Vector3(0, -FONDO, 0), acqua, "AcquaPozzetto")
	_grata(scuro)
	_luce = OmniLight3D.new()
	_luce.name = "LuceSottoLaGrata"
	_luce.light_color = ROSA
	_luce.omni_range = 7.5
	_luce.omni_attenuation = 0.7
	_luce.shadow_enabled = true
	_luce.shadow_bias = 0.02
	_luce.shadow_normal_bias = 0.3
	_luce.light_energy = 0.0
	_luce.light_volumetric_fog_energy = 2.5
	_luce.set_meta(&"grafica_priorita_ombra", 0)
	_luce.set_meta(&"risveglio_ignora", true)
	_luce.visible = false
	add_child(_luce)
	neg.radiografia_appoggiata.connect(passa)
	cassa.girata.connect(_su_girata)


func _box(size: Vector3, pos: Vector3, m: Material, nome: String) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.name = nome
	mi.material_override = m
	mi.position = pos
	add_child(mi)


## La grata: la cornice, dodici sbarre da 2 cm e due traverse, una mesh sola, a filo del pavimento.
func _grata(m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := LATO * 0.5
	var pezzi := []
	for s in [-1.0, 1.0]:
		pezzi.append([Vector3(LATO + 0.06, 0.03, 0.04), Vector3(0, -0.015, s * (h + 0.01))])
		pezzi.append([Vector3(0.04, 0.03, LATO + 0.06), Vector3(s * (h + 0.01), -0.015, 0)])
		pezzi.append([Vector3(0.014, 0.022, LATO), Vector3(s * 0.1, -0.024, 0)])
	var n := 11
	for i in n:
		pezzi.append([Vector3(LATO, 0.026, 0.018), Vector3(0, -0.013, lerpf(-h, h, (i + 0.5) / n))])
	for p in pezzi:
		var b := BoxMesh.new()
		b.size = p[0]
		st.append_from(b, 0, Transform3D(Basis.IDENTITY, p[1]))
	var mi := MeshInstance3D.new()
	mi.name = "Grata"
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)


## L'occhio: la sola mesh del bulbo di lei, senza scheletro, girata all'insù. Nasce la prima volta che serve.
func _metti_occhio() -> void:
	if _perno:
		return
	var m := LeiOblo.MODELLO.instantiate()
	var o := m.find_child("Medusa_Occhio", true, false) as MeshInstance3D
	_perno = Node3D.new()
	_perno.name = "OcchioSotto"
	add_child(_perno)
	_occhio = MeshInstance3D.new()
	_occhio.mesh = o.mesh
	var mat := LeiOblo.MATERIALI["M_occhio_bulbo"] as ShaderMaterial
	mat = mat.duplicate() as ShaderMaterial
	mat.set_shader_parameter(&"luce_propria", 0.9)
	_occhio.material_override = mat
	_occhio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bb := o.mesh.get_aabb()
	# (grande quasi quanto la grata, appena sotto le sbarre)
	var k := 0.56 / maxf(bb.size.x, 0.01)
	_occhio.scale = Vector3.ONE * k
	_occhio.position = -bb.get_center() * k
	_occhio.extra_cull_margin = 1.0
	_perno.add_child(_occhio)
	_perno.visible = false
	m.free()


## Passa sotto (una volta): vedi in cima.
func passa() -> void:
	if not passa_sotto or passata or in_corso:
		return
	passata = true
	in_corso = true
	_t = 0.0
	_metti_occhio()
	_perno.visible = true
	_perno.add_to_group(AcquaDiLei.LEI_IN_SCENA)
	_luce.visible = true
	_voce = Audio.suona(&"orecchio_nenia", global_position + Vector3.DOWN * 0.4, 4.0)


## Dov'è nella corsa al secondo [param t]: da -1 (porta sud) a 1 (porta nord), ferma in mezzo.
static func corsa(t: float) -> float:
	if t < 2.0:
		return lerpf(-1.0, 0.0, 1.0 - pow(1.0 - t / 2.0, 1.7))
	if t < 4.0:
		return 0.0
	return pow((t - 4.0) / 2.0, 1.6)


func _process(delta: float) -> void:
	_anticipa(delta)
	if not in_corso:
		return
	_t += delta
	var k := corsa(_t)
	var su := smoothstep(0.0, 0.7, _t) * (1.0 - smoothstep(5.1, DURATA, _t))
	var respiro := 0.88 + 0.12 * sin(_t * 5.6)
	# (30 cm di qua e di là, 40 cm sotto: le ombre delle sbarre corrono per tutta la stanza)
	_luce.position = verso * 0.31 * k + Vector3(0, -0.41 + 0.02 * sin(_t * 2.1), 0)
	_luce.light_energy = 6.5 * su * respiro
	infermeria.set(&"corrente", lerpf(1.0, PENOMBRA, su))
	var g := GameState.player
	var guarda := Vector3.UP
	if g and is_instance_valid(g):
		guarda = (to_local(g.get_eye_position()) - Vector3(0, -0.5, 0)).normalized()
	# l'occhio arriva con la luce, si ferma, ti trova, e va via; mai oltre 38 gradi (dietro ci sarebbe il resto)
	guarda = Vector3.UP.slerp(guarda, clampf(deg_to_rad(38.0) / maxf(Vector3.UP.angle_to(guarda), 0.01), 0.0, 1.0) * smoothstep(1.7, 2.4, _t))
	_perno.position = verso * 0.75 * k + Vector3(0, -0.40, 0)
	var z := guarda.normalized()
	var x := Vector3.UP.cross(verso).normalized()
	_perno.basis = Basis(x, z.cross(x).normalized(), z).orthonormalized()
	if is_instance_valid(_voce) and _voce is AudioStreamPlayer3D:
		(_voce as AudioStreamPlayer3D).volume_db = lerpf(-45.0, 4.0, 1.0 - smoothstep(1.4, 2.1, _t) + smoothstep(3.9, 4.6, _t))
	if _t >= DURATA:
		in_corso = false
		_perno.visible = false
		_perno.remove_from_group(AcquaDiLei.LEI_IN_SCENA)
		_luce.visible = false
		infermeria.set(&"corrente", 1.0)


# --- La cassaforte risponde -----------------------------------------------------------------------------------------

## Quanti scatti mancano al codice.
func mancano() -> int:
	var m := 0
	for i in _cassa.codice.size():
		m += (_cassa.codice[i] - _cassa.cifre[i] + 10) % 10
	return m


func _su_girata(_i: int, _cifra: int) -> void:
	_fermo = 0.0
	_anticipata = false
	if not risponde or _cassa.aperta_ora:
		return
	_nocche += 1
	var n := _nocche
	await get_tree().create_timer(randf_range(0.45, 0.65), false).timeout
	if is_inside_tree() and not _cassa.aperta_ora:
		_nocca(clampf(n / 12.0, 0.0, 1.0))


func _nocca(vicina: float) -> void:
	# (parte da sotto la porta delle pozze e arriva alla grata)
	var da := Vector3(-3.1, -1.2, -4.4)
	Audio.suona(&"lei_nocca", to_global(da.lerp(Vector3(0, -0.3, 0), vicina)), lerpf(-7.0, 1.0, vicina))


func _anticipa(delta: float) -> void:
	if not risponde or _nocche == 0 or _anticipata or _cassa.aperta_ora:
		return
	_fermo += delta
	if _fermo >= 1.4:
		_anticipata = true
		if mancano() == 1:
			_nocca(1.0)


# --- Checkpoint -----------------------------------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {"passata": passata}


func load_state(data: Dictionary) -> void:
	passata = bool(data.get("passata", false))
