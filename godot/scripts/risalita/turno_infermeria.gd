class_name TurnoInfermeria
extends Node3D
## «Il tuo turno» (squadra infermeria): il cuore della sala d'attesa. Sopra lo schermo un quadretto chiama i pazienti, uno per
## volta, col loro disegno e un campanello. Scappato l'agnello, la sua sedia resta vuota sotto una lucina, con un biglietto:
## l'omino arancione, la tua targhetta. Il quadretto passa in fretta tutti gli altri e si ferma su di te. E chiama. Nessuno ti
## dice di sederti: se lo fai (E),
## - ti chiamano ancora una volta, e la luce manca;
## - al buio qualcuno arriva coi piedini, e strappa un cerotto;
## - quando torna la luce hai la garza sull'occhio sinistro, la bambola del medico è sulle tue ginocchia, e ti ascolta il cuore.
## Ti alzi quando vuoi (muoviti): la luce batte una volta, e lei è di nuovo al suo posto. Facoltativo: non serve a niente e non
## tocca né l'enigma né i cerotti contati. Una volta sola. La sedia è quella dell'agnello: niente settima sedia (DECISIONI).
## Ritorno: [member attivo] falso.

signal seduto_finito

const QUADRETTO := Vector3(-0.05, 2.46, -3.2)
const LATO := 0.36
## Fra una chiamata e l'altra: prima, quando tocca a te, e passando gli altri (s).
const OGNI := 11.0
const OGNI_TU := 5.0
const OGNI_SVELTO := 0.75
const TU := 6
const AGNELLO := 5
## Gli occhi da seduto (m dal pavimento).
const OCCHI := 0.98
const SIEDI := 1.15
## I tempi da quando sei seduto (s).
const CHIAMA := 1.5
const BUIO := 2.7
const LUCE := 4.3
const BATTITO := 1.15
## Come i posti di SalaAttesa: 0 coniglio, 1 papera, 2 polpo, 3 elefante, 4 foca, 5 agnello, 6 tu.

static var attivo := true

var infermeria: Node3D
var sala: SalaAttesa
var quale := 0
var fatto := false
## Il giocatore è sulla sedia (dal momento in cui ci va).
var seduto := false
## Vero dalla luce che torna: la bambola è sulle ginocchia.
var visitato := false
var t := 0.0
## La lucina sulla sedia per l'orsetto guarito (RicoveroInfermeria, la prima volta).
var mostra_sedia := false

var _sedia: Interactable
var _mat: ShaderMaterial
var _giro := 1.0
var _prossima := 2.5
var _luce: SpotLight3D
var _filo: SpotLight3D
var _biglietto: MeshInstance3D
var _bambola: Node3D
var _casa_bambola: Transform3D
var _padre_bambola: Node3D
var _da := Vector3.ZERO
var _yaw_da := 0.0
var _chiamato := false
var _al_buio := false
var _si_alza := -1.0
var _cuore: AudioLoop
var _battito := 0.0


func costruisci(inf: Node3D, s: SalaAttesa) -> void:
	infermeria = inf
	sala = s
	add_to_group(&"persist")
	var cornice := StandardMaterial3D.new()
	cornice.albedo_color = Color(0.62, 0.66, 0.66)
	cornice.metallic = 0.55
	cornice.roughness = 0.42
	var scatola := MeshInstance3D.new()
	scatola.name = "QuadrettoTurno"
	var b := BoxMesh.new()
	b.size = Vector3(LATO + 0.05, LATO + 0.05, 0.07)
	scatola.mesh = b
	scatola.material_override = cornice
	scatola.position = QUADRETTO + Vector3(0, 0, 0.035)
	add_child(scatola)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/infermeria/quadretto_turno.gdshader")
	_mat.set_shader_parameter(&"disegni", load("res://assets/infermeria/texture/turni.png"))
	_mat.set_shader_parameter(&"luce", 0.0)
	var v := MeshInstance3D.new()
	v.name = "VetroTurno"
	var q := QuadMesh.new()
	q.size = Vector2(LATO, LATO)
	v.mesh = q
	v.material_override = _mat
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.position = Vector3(0, 0, 0.0365)
	scatola.add_child(v)
	# la sedia dell'agnello
	var perno := _perno()
	_sedia = Interactable.new()
	_sedia.name = "SiedersiQui"
	_sedia.prompt = "Siediti"
	_sedia.gesto = &"nessuno"
	_sedia.enabled = false
	var cs := CollisionShape3D.new()
	var sf := BoxShape3D.new()
	sf.size = Vector3(0.46, 0.50, 0.46)
	cs.shape = sf
	_sedia.add_child(cs)
	perno.add_child(_sedia)
	_sedia.position = Vector3(0, 0.40, 0)
	_sedia.interacted.connect(func(by: Node): siediti(by as Player))
	_biglietto = MeshInstance3D.new()
	_biglietto.name = "Biglietto"
	var bq := QuadMesh.new()
	bq.size = Vector2(0.16, 0.16)
	_biglietto.mesh = bq
	var bm := StandardMaterial3D.new()
	bm.albedo_texture = load("res://assets/racconto/targhetta_omino.png")
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bm.roughness = 0.8
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_biglietto.material_override = bm
	perno.add_child(_biglietto)
	# (steso sulla seduta, dritto per chi arriva da davanti)
	_biglietto.transform = Transform3D(Basis(Vector3.UP, 0.18) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.01, SalaAttesa.SEDUTA + 0.004, 0.04))
	_biglietto.visible = false
	_luce = SpotLight3D.new()
	_luce.name = "LuceTurno"
	_luce.light_color = Color(1.0, 0.86, 0.62)
	_luce.light_energy = 17.0
	_luce.spot_range = 4.0
	_luce.spot_angle = 17.0
	_luce.spot_angle_attenuation = 1.4
	_luce.light_volumetric_fog_energy = 0.9
	_luce.visible = false
	_luce.set_meta(&"risveglio_ignora", true)     # (si accende da sé, quando il quadretto chiama)
	add_child(_luce)
	# (da dietro la sedia: in piedi vedi la seduta col biglietto, da seduto prende in faccia chi hai sulle ginocchia)
	_luce.position = perno.position + Vector3(0.0, 2.93, 0.75)
	_luce.rotation.x = -PI * 0.5 + atan2(1.05, 2.5)
	# un filo di luce sul viso di lei quando ce l'hai sulle ginocchia: l'occhio e il bordo dei capelli, il resto resta buio
	_filo = SpotLight3D.new()
	_filo.name = "FiloDiLuce"
	_filo.light_color = Color(1.0, 0.84, 0.66)
	_filo.light_energy = 2.6
	_filo.light_specular = 2.0
	_filo.spot_range = 1.1
	_filo.spot_angle = 13.0
	_filo.spot_angle_attenuation = 1.6
	_filo.light_volumetric_fog_energy = 0.0
	_filo.visible = false
	add_child(_filo)
	_bambola = infermeria.find_child("BambolaMedico", true, false) as Node3D
	if _bambola:
		_padre_bambola = _bambola.get_parent() as Node3D
		_casa_bambola = _bambola.transform


func _perno() -> Node3D:
	return sala._perni[4]


## Tocca a te: l'agnello se n'è andato, la sua sedia è libera (nel ricovero ci sta l'orsetto).
func tocca_a_te() -> bool:
	return attivo and not fatto and sala.partito and not sala._in_corso and not (infermeria.get(&"orsetto") as Node3D).get_parent() == _perno()


func _giocatore() -> Player:
	var g := GameState.player
	return g if g and is_instance_valid(g) and g.is_inside_tree() else null


func _process(delta: float) -> void:
	var corrente := float(infermeria.get(&"corrente"))
	var acceso := attivo and not fatto and (infermeria.get(&"interruttore") as WaterButton).powered
	var tu := acceso and tocca_a_te()
	_mat.set_shader_parameter(&"luce", 0.62 * corrente if acceso or seduto else 0.0)
	_sedia.enabled = tu and not seduto
	_biglietto.visible = tu and not seduto
	_luce.visible = mostra_sedia or acceso and (tu or seduto) and quale == TU
	_filo.visible = visitato and _bambola != null and _bambola.get_parent() == _perno()
	if _giro < 1.0:
		_giro = minf(1.0, _giro + delta / 0.35)
		_mat.set_shader_parameter(&"giro", _giro)
	if seduto:
		_da_seduto(delta)
		return
	if not acceso or corrente < 0.9:
		return
	_prossima -= delta
	if tu and quale != TU and _prossima > OGNI_SVELTO:
		_prossima = OGNI_SVELTO
	if _prossima > 0.0:
		return
	if tu:
		if quale == TU:
			_campanello(-6.0)
		else:
			_mostra(quale + 1 if quale + 1 != AGNELLO else TU)
			_campanello(-14.0 if quale != TU else -4.0)
		_prossima = OGNI_TU if quale == TU else OGNI_SVELTO
	else:
		# (chiama loro, e nessuno si alza)
		var n := (quale + 1) % TU
		_mostra(0 if n == AGNELLO and sala.partito else n)
		_campanello(-12.0)
		_prossima = OGNI


func _mostra(chi: int) -> void:
	_mat.set_shader_parameter(&"da", float(quale))
	quale = chi
	_mat.set_shader_parameter(&"a", float(chi))
	_giro = 0.0
	_mat.set_shader_parameter(&"giro", 0.0)


func _campanello(db: float) -> void:
	Audio.suona(&"turno_campanello", infermeria.to_global(QUADRETTO), db)


# --- Seduto ---------------------------------------------------------------------------------------------------------

func siediti(p: Player) -> void:
	if p == null or seduto or not tocca_a_te():
		return
	seduto = true
	visitato = false
	t = -SIEDI
	_chiamato = false
	_al_buio = false
	_si_alza = -1.0
	_da = p.global_position
	_yaw_da = p.yaw
	if quale != TU:
		_mostra(TU)
	p.set_physics_process(false)
	p.velocity = Vector3.ZERO
	p.siedi(OCCHI, SIEDI)
	var corpo := Corpo.di(p) if Corpo.attivo else null
	if corpo:
		corpo.lancia(Corpo.Lancia.APPESA)
	Audio.suona(&"foglio", _biglietto.global_position, -6.0)


## Il punto dei piedi da seduto e dove guarda la sedia.
func _posto() -> Vector3:
	return infermeria.to_global(_perno().position + _perno().basis * Vector3(0, 0, 0.06))


func _da_seduto(delta: float) -> void:
	var p := _giocatore()
	if p == null or GameState.is_dying:
		_libera(p)
		return
	t += delta
	if _si_alza >= 0.0:
		_si_alza += delta / 0.7
		p.global_position = _posto().lerp(_da, smoothstep(0.0, 1.0, _si_alza))
		p.reset_physics_interpolation()
		if _si_alza >= 1.0:
			_libera(p)
		return
	if t < 0.0:
		# ci si gira e ci si cala giù, verso lo schermo
		var k := smoothstep(0.0, 1.0, 1.0 + t / SIEDI)
		var fronte := infermeria.global_basis * _perno().basis * Vector3.BACK
		p.global_position = _da.lerp(_posto(), k)
		p.set_look(lerp_angle(_yaw_da, atan2(-fronte.x, -fronte.z), k), lerpf(p.pitch, 0.10, k * 0.2))
		p.reset_physics_interpolation()
		return
	if t > CHIAMA and not _chiamato:
		_chiamato = true
		_campanello(-2.0)
	if t > BUIO and not _al_buio:
		_al_buio = true
		_visita(p)
	if visitato:
		_batte(delta)
	# (al buio non ci si alza)
	if (not _al_buio or visitato and t > LUCE + 0.8) and p.input_enabled \
			and (Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.5 or Input.is_action_just_pressed(&"jump")):
		_alzati(p)


## Al buio: i piedini, il cerotto. Poi la luce, e lei è lì.
func _visita(p: Player) -> void:
	var lampi := Grafica.fattore_lampi() < 0.99
	Audio.suona(&"corrente_salta", infermeria.to_global(Vector3(0.4, 2.4, -3.0)), -10.0)
	await _corrente(0.0, 0.35 if lampi else 0.04)
	for i in 5:
		if not is_inside_tree():
			return
		Audio.suona(&"passo_bambino_muta", infermeria.to_global(Vector3(0.15, 0.1, -2.0).lerp(_perno().position + Vector3(0.1, 0.1, -0.35), i / 4.0)), -3.0 + i)
		await get_tree().create_timer(0.17, false).timeout
	if not is_inside_tree():
		return
	Audio.suona(&"cerotto_strappo")
	if not is_instance_valid(p) or not seduto:
		await _corrente(1.0, 0.05)
		return
	(infermeria.get(&"ricovero") as RicoveroInfermeria).benda()
	if _bambola:
		_bambola.reparent(_perno(), false)
		_bambola.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.10) * Basis.from_scale(Vector3.ONE * 1.4), Vector3(-0.09, SalaAttesa.SEDUTA + 0.13, 0.50))
		var viso := _bambola.global_position + Vector3.UP * 0.34
		_filo.look_at_from_position(viso + infermeria.global_basis * Vector3(0.34, 0.30, 0.52), viso)
		# (al buio la testa ti si abbassa: quando torna la luce la guardi negli occhi)
		p.look_at_point(_bambola.global_position + Vector3.UP * 0.40)
	while is_inside_tree() and seduto and t < LUCE:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	visitato = true
	fatto = true
	_battito = 0.0
	Audio.quadro(&"fonendoscopio", 0.25)
	_cuore = Audio.crea_loop_2d(&"orecchio_cuore_loop", self, -4.0, &"Testa" if AudioServer.get_bus_index(&"Testa") >= 0 else &"Interfaccia")
	if _cuore:
		_cuore.dall_inizio = true
		_cuore.volume = 1.0
	await _corrente(1.0, 0.35 if lampi else 0.05)


## Il tuo cuore: il joypad lo batte, e accelera.
func _batte(delta: float) -> void:
	var fretta := lerpf(1.0, 1.5, smoothstep(LUCE + 1.0, LUCE + 5.0, t))
	if _cuore and is_instance_valid(_cuore):
		_cuore.tono = fretta
	_battito -= delta * fretta
	if _battito <= 0.0:
		_battito += BATTITO
		Vibrazione.vibra(0.3, 0.5, 0.10, "cuore")


func _alzati(p: Player) -> void:
	_si_alza = 0.0
	p.alzati()
	if not visitato:
		return
	_smetti_cuore()
	# la luce batte una volta, e la bambola è di nuovo al suo posto
	await _corrente(0.0, 0.25 if Grafica.fattore_lampi() < 0.99 else 0.03)
	_a_casa()
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.14, false).timeout
	if is_inside_tree():
		_corrente(1.0, 0.05)


func _a_casa() -> void:
	if _bambola and is_instance_valid(_bambola) and is_instance_valid(_padre_bambola) and _bambola.get_parent() != _padre_bambola:
		_bambola.reparent(_padre_bambola, false)
		_bambola.transform = _casa_bambola


func _smetti_cuore() -> void:
	Audio.quadro(&"fonendoscopio", 0.5, false)
	if _cuore and is_instance_valid(_cuore):
		_cuore.queue_free()
	_cuore = null


func _corrente(k: float, secondi: float) -> void:
	var tw := create_tween()
	tw.tween_property(infermeria, ^"corrente", k, secondi)
	await tw.finished


## Di nuovo in piedi (o preso, o ripartito): tutto com'era.
func _libera(p: Player) -> void:
	if not seduto:
		return
	seduto = false
	visitato = false
	_si_alza = -1.0
	_smetti_cuore()
	if p and is_instance_valid(p):
		p.alzati()
		p.set_physics_process(true)
		var corpo := Corpo.di(p) if Corpo.attivo else null
		if corpo:
			corpo.lancia(Corpo.Lancia.AUTO)
	_prossima = OGNI_TU
	seduto_finito.emit()


func _exit_tree() -> void:
	if seduto:
		_libera(_giocatore())


# --- Checkpoint -----------------------------------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {"fatto": fatto}


func load_state(d: Dictionary) -> void:
	if seduto:
		_libera(_giocatore())
	_a_casa()
	infermeria.set(&"corrente", 1.0)
	fatto = bool(d.get("fatto", false))
