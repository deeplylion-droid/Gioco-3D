class_name RicoveroInfermeria
extends Node3D
## «Non muori, ti ricovera» (squadra infermeria; con «Ti rimette a posto» è una cosa sola: stessa conta, stessi cerotti). Le
## prime tre volte che ti prende nelle pozze non riparti dalla porta: ti svegli sul lettino, con la coperta fino al mento e la
## stanza allagata fin quasi al materasso, che si svuota nella grata portandosi via la luce.
## - la prima: la tenda è chiusa, e sulla tela c'è l'ombra dell'agnello. Ti guarda, piega la testa, trotta via. La tua mano,
##   col cerotto nuovo, scosta la tenda: sulla sua sedia adesso c'è l'orsetto. Lui è guarito.
## - la seconda: le seggioline sono tutte intorno al letto;
## - la terza: mezzo schermo è coperto di garza, finché non la strappi (E).
## Poi basta: si riparte dall'ingresso delle pozze, come sempre. Il checkpoint non cambia mai: è quello delle pozze.
## Un tasto (salta, usa) la fa finire subito. Ritorno: [member attivo] falso.

const GRUPPO := &"ricovero_infermeria"
const VOLTE := 3
## Il pelo dell'acqua (m) e in quanto se ne va (s).
const ALTA := 0.62
const SVUOTA := 5.0
const LUNGA := 5.6
const CORTA := 2.4
const CAMPO := 64.0
## Il campo quando guardi l'orsetto, e quanto si allungano i teli chiusi.
const CAMPO_ORSO := 40.0
## Di quanto l'agnello dietro la tenda è girato di profilo (radianti).
const GIRATO := 0.45
const LUNGA_TELA := 1.27
## Quanto resta largo ogni telo quando la tenda è scostata (resta così finché la zona non si ricarica).
const RACCOLTA := 0.40
## Gli occhi sul cuscino, coordinate della stanza.
const OCCHI := Vector3(2.78, 1.13, 1.30)
const ROSA := Color(1.0, 0.36, 0.66)
## Dove ti ritrovi in piedi: [punto, verso dove guardi].
const IN_PIEDI := [Vector3(1.45, 0, 1.75), Vector3(-1.04, 0.6, 0.0)]
const IN_PIEDI_CERCHIO := [Vector3(0.62, 0, 0.95), Vector3(-2.2, 1.2, -3.2)]
## Le seggioline intorno al letto (x, z, gradi): quattro in prima fila, due dietro. L'orsetto è la quinta della lista, in
## prima fila. Restano liberi la porta sud e novanta centimetri fino alla nord.
const CERCHIO := [[1.92, 1.05, 82.0], [1.90, 1.48, 88.0], [1.50, 1.28, 80.0], [1.92, 2.34, 104.0], [1.88, 1.91, 95.0], [1.52, 0.84, 70.0]]
const AGNELLO := preload("res://assets/models/bambini/bambino_agnello_calmo.glb")
const GARZA := preload("res://shaders/infermeria/garza.gdshader")
const TELA := preload("res://shaders/infermeria/tela_tenda.gdshader")

static var attivo := true

var infermeria: Node3D
var in_corso := false
var t := 0.0
var volta := 0
## La garza sull'occhio sinistro c'è ancora.
var garza: MeshInstance3D

var _palp: Palpebre
var _durata := LUNGA
var _acqua: WaterTank
var _luce: OmniLight3D
var _controluce: SpotLight3D
var _agnello: Node3D
var _ap: AnimationPlayer
var _sagoma: Node3D
var _testa: Node3D
## I due teli della tenda: {nodo, posa, fuori (x dell'orlo fermo), dentro (x dell'orlo che scorre)}.
var _teli: Array[Dictionary] = []
var _varco := 0.0
var _coperta: MeshInstance3D
var _mano := 0
var _corre := false
var _garza_t := 0.0
var _strappo := -1.0


func _ready() -> void:
	add_to_group(GRUPPO)
	set_process(false)


## Il letto che ti aspetta, o null (non nelle pozze, dalla quarta volta, o l'infermeria non c'è).
static func pronto(causa: StringName) -> RicoveroInfermeria:
	if not attivo or causa != &"medusa_sotto" or preload("res://scripts/game/stato_lei.gd").ricoveri >= VOLTE:
		return null
	var albero := Engine.get_main_loop() as SceneTree
	var r := albero.get_first_node_in_group(GRUPPO) as RicoveroInfermeria
	var g := GameState.player
	if r == null or g == null or not is_instance_valid(g) or not r.is_inside_tree() or r.infermeria.get(&"sala_attesa") == null \
			or not bool(r.infermeria.get(&"costruita")) or r.global_position.distance_to(g.global_position) > 16.0:
		return null
	return r


# --- La scena -------------------------------------------------------------------------------------------------------

## Tutto a occhi chiusi, poi si aprono. Finisce quando hai di nuovo i comandi.
func sveglia(palp: Palpebre) -> void:
	var stato := preload("res://scripts/game/stato_lei.gd")
	stato.ricoveri += 1
	volta = stato.ricoveri
	_palp = palp
	_durata = LUNGA if volta == 1 else CORTA
	in_corso = true
	t = 0.0
	_mano = 0
	_corre = false
	_allestisci()
	var g := GameState.player
	g.input_enabled = false
	var posto: Array = IN_PIEDI if volta == 1 else IN_PIEDI_CERCHIO
	var qui: Vector3 = infermeria.to_global(posto[0])
	var verso: Vector3 = infermeria.to_global(posto[1]) - qui
	g.teleport(qui + Vector3.UP * 0.02, atan2(-verso.x, -verso.z), 0.0)
	var con_lancia := g.water_pack != null and g.water_pack.equipped
	if con_lancia and g.water_pack.view_model:
		g.water_pack.view_model.visible = false
	var corpo := Corpo.di(g) if Corpo.attivo else null
	if corpo:
		corpo.lancia(Corpo.Lancia.APPESA)
	_inquadra(0.0)
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	Audio.suona(&"cerotto_strappo")
	Audio.suona(&"stanza_si_svuota", infermeria.to_global(Vector3(0.9, 0.1, 1.35)))
	palp.luce_meta = 0.0
	set_process(true)
	palp.apri(1.15 if volta == 1 else 0.7, volta == 1)
	while in_corso and is_inside_tree():
		await get_tree().process_frame
	# un battito di ciglia, e sei in piedi
	palp.chiudi(0.12)
	await get_tree().create_timer(0.16, false).timeout
	if not is_inside_tree() or not is_instance_valid(g):
		return
	RegiaCamera.lascia(&"ricovero", 0.0)
	_finisci_scena()
	if corpo and is_instance_valid(corpo):
		corpo.mano(Corpo.DESTRA).lascia(0.2)
		corpo.lancia(Corpo.Lancia.AUTO)
	if con_lancia:
		g.water_pack.set_equipped(true, true)
	if garza:
		garza.reparent(g.camera, false)
	palp.apri(0.4)
	g.input_enabled = true
	_porta_si_apre()
	while is_inside_tree() and palp.visible:
		await get_tree().process_frame


## La testa: guarda la giostrina, poi la tenda, poi quello che c'è dietro; nelle volte corte subito le sedie.
func _inquadra(k: float) -> void:
	var occhi := OCCHI + Vector3(0.0, 0.006 * sin(k * 1.6), 0.0)
	var guarda: Vector3
	var rollio := 0.0
	var campo := CAMPO
	if volta == 1:
		var a := smoothstep(0.75, 1.55, k)
		var b := smoothstep(3.95, 4.75, k)
		guarda = Vector3(2.62, 2.25, 2.25).lerp(Vector3(2.0, 1.10, 1.84), a).lerp(Vector3(-1.04, 0.52, 0.90), b)
		rollio = lerpf(0.16, 0.0, smoothstep(0.6, 2.0, k))
		# (si tira su a sedere: davanti alla flebo e allo schienale)
		occhi += Vector3(-0.26, 0.24, 0.80) * smoothstep(3.5, 4.8, k)
		campo = lerpf(CAMPO, CAMPO_ORSO, smoothstep(4.2, 5.3, k))
	else:
		occhi += Vector3(-0.16, 0.24, 0.40) * smoothstep(-0.4, 0.9, k)
		guarda = Vector3(2.3, 1.7, 2.6).lerp(Vector3(1.70, 0.68, 1.75), smoothstep(0.1, 0.9, k))
		rollio = lerpf(0.10, 0.0, smoothstep(0.0, 1.0, k))
	var posa := Transform3D(Basis.looking_at((guarda - occhi).normalized(), Vector3.UP), occhi)
	posa.basis = posa.basis * Basis(Vector3.BACK, rollio)
	RegiaCamera.scena(&"ricovero", infermeria.global_transform * posa, campo)


func _process(delta: float) -> void:
	_vai_garza(delta)
	if not in_corso:
		_scola(delta)
		if _acqua == null and garza == null:
			set_process(false)
		return
	t += delta
	_scola(delta)
	_inquadra(t)
	if t > 0.5 and (Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"skip") \
			or volta < VOLTE and Input.is_action_just_pressed(&"interact")):
		in_corso = false
		return
	if volta == 1:
		_ombra()
		_scosta()
	if t >= _durata:
		in_corso = false


## L'ombra sulla tela: ti guarda, piega la testa, trotta via.
func _ombra() -> void:
	if _agnello == null:
		return
	if t > 1.35 and _ap and _ap.current_animation == "fermo_vivo":
		_ap.play("inclina_testa", 0.25)
	if t > 2.75 and not _corre:
		_corre = true
		if _ap:
			_ap.play("corsa", 0.12)
		for i in 9:
			var dove := infermeria.to_global(Vector3(1.0 - 0.36 * i, 0.05, 1.5 - 0.5 * i))
			get_tree().create_timer(i * 0.13, false).timeout.connect(func():
				if is_inside_tree():
					Audio.suona(&"passo_bambino_muta", dove, 2.0 - i * 0.7))
	if _sagoma:
		# (ti guarda, respira; poi piega la testa da una parte)
		_testa.rotation.z = 0.40 * smoothstep(1.45, 2.0, t) + 0.02 * sin(t * 3.0)
	if _corre:
		# (verso la porta delle pozze: sulla tela l'ombra scappa di lato e cresce)
		var k := t - 2.75
		_agnello.position = Vector3(1.72 - 0.75 * k, 0.0, 1.98 - 2.6 * k)
		_agnello.rotation.y = lerp_angle(PI * 0.5 + GIRATO, PI * 1.06, smoothstep(0.0, 0.22, k))
		_sagoma.position = _agnello.position + Vector3.UP * 0.05 * absf(sin(k * 13.0))
		_sagoma.rotation.z = -0.16 * smoothstep(0.0, 0.2, k)
		if k > 1.2:
			_agnello.visible = false
			_sagoma.visible = false
			_controluce.light_energy = maxf(0.0, 5.5 * (1.0 - (k - 1.2) / 0.5))


## La tua mano, col cerotto, tira la tenda.
func _scosta() -> void:
	var g := GameState.player
	var corpo := Corpo.di(g) if g and Corpo.attivo else null
	if _mano == 0 and t > 0.3:
		_mano = 1
		if corpo:
			corpo.mano(Corpo.DESTRA).vai(infermeria.global_transform * Transform3D(Corpo.base_mano(Vector3(-0.35, 0.05, 0.9), Vector3.UP), Vector3(2.60, 0.93, 1.52)), &"riposo", 0.01)
	if _mano == 1 and t > 3.25:
		_mano = 2
		if corpo:
			corpo.mano(Corpo.DESTRA).vai(_presa_tenda, &"pinza", 0.38)
	if _mano == 2 and t > 3.65:
		_mano = 3
		Audio.suona(&"tenda_scorre", infermeria.to_global(Vector3(2.3, 1.6, 1.6)))
	if _mano == 3 and corpo and t > 4.2:
		_mano = 4
		corpo.mano(Corpo.DESTRA).lascia(0.4)
	_apri_tela(smoothstep(3.65, 4.40, t))


## L'orlo della tenda dove la prendi, che scorre via con lei.
func _presa_tenda() -> Transform3D:
	var z := lerpf(1.52, 1.82, smoothstep(3.65, 4.40, t))
	return infermeria.global_transform * Transform3D(Corpo.base_mano(Vector3(-0.75, 0.25, 0.35), Vector3(0.3, 0.5, -0.8)), Vector3(2.47, 1.16, z))


## I due teli, da accostati e lunghi fin sotto il pelo dell'acqua ([param k] 0) a scostati e corti com'erano (1).
func _apri_tela(k: float) -> void:
	for q in _teli:
		var fuori: float = q["fuori"]
		var dentro: float = q["dentro"]
		var largo := lerpf((_varco + 0.03 * signf(dentro - fuori) - fuori) / (dentro - fuori), RACCOLTA, k)
		(q["nodo"] as Node3D).transform = Transform3D(Basis.from_scale(Vector3(largo, lerpf(LUNGA_TELA, 1.0, k), 1.0)), Vector3(fuori * (1.0 - largo), 0.0, 0.0)) * (q["posa"] as Transform3D)


# --- L'acqua --------------------------------------------------------------------------------------------------------

func _allaga() -> void:
	_acqua = WaterTank.new()
	_acqua.name = "AcquaRicovero"
	_acqua.build_walls = false
	_acqua.inner_size = Vector3(6.36, ALTA, 6.36)
	_acqua.max_fill = 1.0
	_acqua.capacity_liters = 100.0
	_acqua.accepts_water = false
	_acqua.suckable = false
	_acqua.wave_amplitude = 0.012
	_acqua.drain_time = SVUOTA
	_acqua.fill = 1.0
	var scarico := PowerSource.new()
	scarico.name = "Scarico"
	_acqua.add_child(scarico)
	var giu: Array[PowerSource] = [scarico]
	_acqua.drain_sources = giu
	infermeria.add_child(_acqua)
	_acqua.remove_from_group(&"persist")
	_acqua.set_mix(WaterMix.pura(WaterMix.ROSA))
	var pelo := EnigmaPozze.ACQUA.instantiate()
	pelo.name = "Acqua"
	pelo.set(&"tank", _acqua)
	pelo.set(&"capture_env_cubemap", false)
	pelo.set(&"simulate_ripples", false)
	pelo.set(&"style", EnigmaPozze.STILI[WaterMix.ROSA])
	_acqua.add_child(pelo)
	var wm := get_node_or_null(^"/root/WaterManager")
	if wm and wm.has_method(&"unregister_body"):
		wm.call(&"unregister_body", pelo)
	var buco := ScaricoPozza.new()
	_acqua.add_child(buco)
	buco.visible = false
	buco.position = Vector3(0.9, 0.0, 1.35)
	scarico.powered = true
	_luce = OmniLight3D.new()
	_luce.name = "LuceRicovero"
	_luce.light_color = ROSA
	_luce.omni_range = 6.5
	_luce.omni_attenuation = 0.8
	_luce.light_volumetric_fog_energy = 1.2
	_luce.set_meta(&"risveglio_ignora", true)
	infermeria.add_child(_luce)
	_luce.position = Vector3(0.9, ALTA + 0.25, 1.35)


## La luce se ne va con l'acqua, giù per la grata.
func _scola(_delta: float) -> void:
	if _acqua == null or not is_instance_valid(_acqua):
		_acqua = null
		return
	var f := _acqua.fill
	_luce.position.y = lerpf(-0.25, ALTA + 0.25, f)
	_luce.light_energy = 1.9 * smoothstep(0.0, 0.6, f)
	if f <= 0.004:
		_acqua.queue_free()
		_acqua = null
		_luce.queue_free()
		_luce = null


# --- La stanza ------------------------------------------------------------------------------------------------------

func _allestisci() -> void:
	var sala := infermeria.get(&"sala_attesa") as SalaAttesa
	sala.siedi_al_suo_posto(infermeria.get(&"orsetto") as Node3D)
	if volta >= 2:
		sala.in_cerchio(CERCHIO)
	var anta := infermeria.get(&"_anta_nord") as Node3D
	if anta:
		infermeria.set(&"_apertura_nord", -1.0)
		infermeria.set(&"_arrivo_nord", 0.0)
		anta.rotation_degrees.y = 0.0
	var turno := infermeria.get(&"turno") as TurnoInfermeria
	if turno and volta == 1:
		turno.mostra_sedia = true
	_allaga()
	_metti_coperta()
	_taglia_tenda()
	if volta == 1:
		_metti_ombra()
	else:
		_apri_tela(1.0)
	if volta == VOLTE:
		_metti_garza()


func _porta_si_apre() -> void:
	infermeria.call(&"_apri_porta_nord", true)


## La tenda è una mesh sola col suo binario: la tela si stacca, così scorre e il binario resta. Il materiale nuovo lascia
## passare la luce (le ombre di chi sta dietro sono ombre vere).
func _taglia_tenda() -> void:
	var tenda := infermeria.get(&"tenda") as Node3D
	var mi := tenda.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var a := mi.mesh.surface_get_arrays(0)
	# (i conti nello spazio della tenda, in metri: la mesh ha le sue unità)
	var v: PackedVector3Array = tenda.global_transform.affine_inverse() * mi.global_transform * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# (il varco fra i due teli: il tratto più lungo senza stoffa)
	var pieno := PackedByteArray()
	pieno.resize(100)
	for i in range(0, ind.size(), 3):
		if v[ind[i]].y > -0.3:
			continue
		var da := minf(v[ind[i]].x, minf(v[ind[i + 1]].x, v[ind[i + 2]].x))
		var fino := maxf(v[ind[i]].x, maxf(v[ind[i + 1]].x, v[ind[i + 2]].x))
		for k in range(clampi(int((da + 1.0) * 50.0), 0, 99), clampi(int((fino + 1.0) * 50.0), 0, 99) + 1):
			pieno[k] = 1
	var lungo := 0
	var corsa := 0
	for k in range(5, 95):
		corsa = 0 if pieno[k] else corsa + 1
		if corsa > lungo:
			lungo = corsa
			_varco = (k + 1 - corsa * 0.5) / 50.0 - 1.0
	# il binario, il telo dalla parte dei piedi e quello dalla parte della testa
	var pezzi := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i in range(0, ind.size(), 3):
		var c := (v[ind[i]] + v[ind[i + 1]] + v[ind[i + 2]]) / 3.0
		var b: PackedInt32Array = pezzi[0 if c.y > -0.055 else (1 if c.x < _varco else 2)]
		b.append(ind[i])
		b.append(ind[i + 1])
		b.append(ind[i + 2])
	var mat := mi.get_active_material(0) as BaseMaterial3D
	var tm := ShaderMaterial.new()
	tm.shader = TELA
	tm.set_shader_parameter(&"colore", mat.albedo_texture)
	tm.set_shader_parameter(&"tinta", mat.albedo_color)
	for k in 3:
		if (pezzi[k] as PackedInt32Array).is_empty():
			continue
		var b := a.duplicate()
		b[Mesh.ARRAY_INDEX] = pezzi[k]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		if k == 0:
			mi.mesh = m
			mi.material_override = mat
			continue
		var x0 := INF
		var x1 := -INF
		for i in pezzi[k]:
			if v[i].y > -0.5:
				continue          # (la fettuccia in alto passa anche sopra il varco)
			x0 = minf(x0, v[i].x)
			x1 = maxf(x1, v[i].x)
		var tela := MeshInstance3D.new()
		tela.name = "Telo%d" % k
		tela.mesh = m
		tela.material_override = tm
		tela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tenda.add_child(tela)
		tela.global_transform = mi.global_transform
		_teli.append({"nodo": tela, "posa": tela.transform, "fuori": x0 if k == 1 else x1, "dentro": x1 if k == 1 else x0})
	_apri_tela(0.0)


## Per le prove: quanto è largo il varco fra i teli adesso (m).
func varco_tenda() -> float:
	if _teli.size() < 2:
		return -1.0
	var x := []
	for q in _teli:
		x.append(((q["nodo"] as Node3D).transform * (q["posa"] as Transform3D).affine_inverse() * Vector3(q["dentro"], 0, 0)).x)
	return absf(x[0] - x[1])


## L'agnello vero dietro la tenda e la luce bassa che ne fa un'ombra grande.
func _metti_ombra() -> void:
	_agnello = AGNELLO.instantiate() as Node3D
	_agnello.name = "AgnelloDietro"
	infermeria.add_child(_agnello)
	_agnello.position = Vector3(1.72, 0.0, 1.98)
	# (di tre quarti: sulla tela si staccano il muso, le corna e le orecchie)
	_agnello.rotation.y = PI * 0.5 + GIRATO
	# (la sua ombra vera è una palla di lana: la fa la sagoma, come nel teatro d'ombre)
	for m: MeshInstance3D in _agnello.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_metti_sagoma()
	_ap = _agnello.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _ap:
		_ap.play("fermo_vivo")
	_controluce = SpotLight3D.new()
	_controluce.name = "Controluce"
	_controluce.light_color = Color(1.0, 0.62, 0.72)
	_controluce.light_energy = 5.5
	_controluce.spot_range = 5.0
	_controluce.spot_angle = 48.0
	_controluce.spot_attenuation = 0.6
	_controluce.shadow_enabled = true
	_controluce.shadow_bias = 0.03
	_controluce.shadow_blur = 0.5
	_controluce.light_volumetric_fog_energy = 0.6
	_controluce.set_meta(&"risveglio_ignora", true)
	_controluce.set_meta(&"grafica_priorita_ombra", 0)
	infermeria.add_child(_controluce)
	# (all'altezza della testa: più in basso il corpo si allargava, e l'ombra era una gobba)
	_controluce.position = Vector3(-0.75, 1.02, 2.30)
	_controluce.look_at_from_position(_controluce.global_position, infermeria.to_global(Vector3(2.3, 1.15, 1.92)))


## La sagoma che fa l'ombra: due pezzi piatti voltati verso il lume, il corpo e la testa (che si piega). Non si vede.
func _metti_sagoma() -> void:
	_sagoma = Node3D.new()
	_sagoma.name = "SagomaAgnello"
	infermeria.add_child(_sagoma)
	_sagoma.position = _agnello.position
	_sagoma.rotation.y = PI * 0.5
	_sagoma.scale = Vector3.ONE * 1.12
	var corpo := SurfaceTool.new()
	corpo.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ellisse(corpo, Vector2(0, 0.47), Vector2(0.155, 0.23))
	for q: float in [-1.0, 1.0]:
		_ellisse(corpo, Vector2(q * 0.075, 0.16), Vector2(0.050, 0.17))
		_ellisse(corpo, Vector2(q * 0.185, 0.47), Vector2(0.045, 0.15), q * 0.35)
	_ellisse(corpo, Vector2(0, 0.70), Vector2(0.06, 0.08))
	_pezzo(corpo, _sagoma)
	_testa = Node3D.new()
	_testa.position.y = 0.74
	_sagoma.add_child(_testa)
	var testa := SurfaceTool.new()
	testa.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ellisse(testa, Vector2(0, 0.17), Vector2(0.125, 0.17))                 # il muso
	for i in 7:
		var a := lerpf(0.35, PI - 0.35, i / 6.0)
		_ellisse(testa, Vector2(cos(a) * 0.105, 0.245 + sin(a) * 0.10), Vector2(0.055, 0.055))      # i ricci
	for q: float in [-1.0, 1.0]:
		_ellisse(testa, Vector2(q * 0.225, 0.125), Vector2(0.115, 0.038), q * -0.42)               # le orecchie, giù
		# le corna: due anelli, col buco
		var c := Vector2(q * 0.185, 0.275)
		for i in 20:
			var a0 := PI * 0.5 + q * (PI * 0.62 - i * TAU * 0.80 / 20.0)
			var a1 := a0 - q * TAU * 0.80 / 20.0
			var g0 := lerpf(0.030, 0.012, i / 20.0)
			var g1 := lerpf(0.030, 0.012, (i + 1) / 20.0)
			var v := [c + Vector2.from_angle(a0) * (0.064 - g0), c + Vector2.from_angle(a0) * (0.064 + g0),
					c + Vector2.from_angle(a1) * (0.064 + g1), c + Vector2.from_angle(a1) * (0.064 - g1)]
			for k in [0, 1, 2, 0, 2, 3]:
				testa.add_vertex(Vector3(v[k].x, v[k].y, 0.0))
	_pezzo(testa, _testa)


func _ellisse(st: SurfaceTool, c: Vector2, r: Vector2, gira := 0.0) -> void:
	for i in 24:
		var a := (Vector2.from_angle(TAU * i / 24.0) * r).rotated(gira)
		var b := (Vector2.from_angle(TAU * (i + 1) / 24.0) * r).rotated(gira)
		for q in [Vector2.ZERO, a, b]:
			st.add_vertex(Vector3(c.x + q.x, c.y + q.y, 0.0))


func _pezzo(st: SurfaceTool, padre: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	padre.add_child(m)


## La coperta: sotto ci sei tu, dal mento ai piedi.
func _metti_coperta() -> void:
	var lz := infermeria.get(&"lenzuolo") as Node3D
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 28
	var nz := 44
	for i in nz + 1:
		var w := float(i) / nz                    # 0 al mento, 1 oltre i piedi
		for j in nx + 1:
			var u := float(j) / nx * 2.0 - 1.0
			var x := u * 0.44
			var z := lerpf(1.52, 2.84, w)
			var corpo := 0.24 * exp(-pow(x / 0.20, 4.0)) * lerpf(1.0, 0.55, smoothstep(0.0, 0.6, w))
			var gambe := 0.13 * (exp(-pow((x - 0.09) / 0.075, 2.0)) + exp(-pow((x + 0.09) / 0.075, 2.0)))
			var piedi := 0.10 * exp(-pow((w - 0.90) / 0.05, 2.0)) * (exp(-pow((x - 0.10) / 0.055, 2.0)) + exp(-pow((x + 0.10) / 0.055, 2.0)))
			var h := lerpf(corpo, gambe, smoothstep(0.35, 0.6, w)) + piedi
			h *= 1.0 - smoothstep(0.94, 1.0, w)
			h += 0.012 * sin(x * 31.0 + z * 9.0) * sin(z * 13.0 - x * 4.0) + 0.007 * sin(x * 57.0 - z * 23.0)
			var y := 0.70 + maxf(h, 0.004)
			# (l'orlo cade di fianco al materasso)
			y -= 0.17 * smoothstep(0.37, 0.44, absf(x))
			st.set_uv(Vector2(x, z) * 3.0)
			st.add_vertex(Vector3(2.75 + x, y, z))
	for i in nz:
		for j in nx:
			var a := i * (nx + 1) + j
			for k in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	_coperta = MeshInstance3D.new()
	_coperta.name = "CopertaRicovero"
	_coperta.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.60, 0.69, 0.72)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_coperta.material_override = m
	infermeria.add_child(_coperta)
	if lz:
		lz.visible = false


func _finisci_scena() -> void:
	for n in [_coperta, _agnello, _sagoma, _controluce]:
		if n and is_instance_valid(n):
			n.queue_free()
	_coperta = null
	_agnello = null
	_sagoma = null
	_controluce = null
	var lz := infermeria.get(&"lenzuolo") as Node3D
	if lz:
		lz.visible = true
	_apri_tela(1.0)
	RegiaCamera.lascia(&"ricovero", 0.0)


# --- La garza -------------------------------------------------------------------------------------------------------

## La garza da sola, fuori dal risveglio (TurnoInfermeria): si strappa allo stesso modo.
func benda() -> void:
	if garza and is_instance_valid(garza):
		return
	_metti_garza()
	set_process(true)


## Un foglio di garza a 6 cm dall'occhio sinistro, attaccato alla camera.
func _metti_garza() -> void:
	var g := GameState.player
	garza = MeshInstance3D.new()
	garza.name = "Garza"
	var q := QuadMesh.new()
	q.size = Vector2(0.115, 0.17)
	garza.mesh = q
	var m := ShaderMaterial.new()
	m.shader = GARZA
	garza.material_override = m
	garza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.camera.add_child(garza)
	garza.position = Vector3(-0.060, 0.0, -0.075)
	garza.rotation = Vector3(0.0, 0.22, 0.05)
	_garza_t = 0.0
	_strappo = -1.0


## Resta finché non la strappi (E), al più otto secondi: poi cade da sé.
func _vai_garza(delta: float) -> void:
	if garza == null or not is_instance_valid(garza):
		garza = null
		return
	_garza_t += delta
	if _strappo < 0.0 and (_garza_t > 0.6 and Input.is_action_just_pressed(&"interact") or _garza_t > _durata + 8.0):
		_strappo = 0.0
		Audio.suona(&"cerotto_strappo")
		Vibrazione.vibra(0.4, 0.2, 0.12, "garza")
	if _strappo >= 0.0:
		_strappo += delta / 0.38
		(garza.material_override as ShaderMaterial).set_shader_parameter(&"strappo", clampf(_strappo, 0.0, 1.0))
		garza.position.x = -0.060 - 0.10 * _strappo * _strappo
		garza.rotation.y = 0.22 + 1.3 * _strappo
		if _strappo >= 1.0:
			garza.queue_free()
			garza = null


func _exit_tree() -> void:
	if garza and is_instance_valid(garza):
		garza.queue_free()
	garza = null
	if in_corso:
		in_corso = false
		RegiaCamera.lascia(&"ricovero", 0.0)
