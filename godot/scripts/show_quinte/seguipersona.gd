class_name Seguipersona
extends Node3D
## Il seguipersona dei bambini: un faro da teatro che qualcuno fa andare a mano, con una manovella e una dinamo. Lo usano le
## quinte e la vasca dello show. La luce, il colore e il carillon vengono dai giri della manovella: rallentano insieme.
##
##   faro.accendi(); faro.spegni(); faro.cala(1.5)        # clac; clac; la manovella si ferma piano
##   faro.punta(Vector3)                                   # dove guarda (nel mondo), con un po' di ritardo
##   faro.giri                                             # 0-1: quanto gira la manovella adesso
##   segnali: acceso_cambiato(bool), giri_cambiati(float)

signal acceso_cambiato(acceso: bool)
signal giri_cambiati(giri: float)

const CALDO := Color(1.0, 0.60, 0.29)
const BRACE := Color(1.0, 0.30, 0.06)

## Energia piena, mezzo angolo del cono, portata.
@export var energia := 9.0
@export var angolo := 10.5
@export var portata := 27.0
## Ritardo con cui insegue (s).
@export var ritardo := 0.35
## (è una lampada bianco-calda come le altre: si disegna al 40%)
var luce: SpotLight3D
## Il corpo del faro: cannone di lamiera, forcella e staffa che va indietro fino al muro (30 cm dietro la lente).
@export var corpo_faro := false
var _testa: Node3D
var acceso := false
var giri := 0.0
## 0-1: quanto il fascio prende il colore di lei. Sul telo c'è un colore per volta: quando arriva lei è il suo.
var tinta := 0.0
var suoni := true

var _voluti := 0.0
var _rapidita := 3.0
var _mira := Vector3.ZERO
var _voluta := Vector3.ZERO
var _lente: MeshInstance3D
var _mat_lente: StandardMaterial3D
var _t := 0.0
## Il carillon sulla stessa catena: riprende da dove si era fermato, mai da capo.
var _carillon: AudioStreamPlayer3D


func _ready() -> void:
	var gruppo := Node3D.new()
	gruppo.name = "Luci"
	add_child(gruppo)
	_testa = Node3D.new()
	_testa.name = "Testa"
	gruppo.add_child(_testa)
	luce = SpotLight3D.new()
	luce.name = "Fascio"
	luce.light_color = CALDO
	luce.light_energy = 0.0
	luce.spot_range = portata
	luce.spot_angle = angolo
	luce.spot_attenuation = 0.6
	luce.spot_angle_attenuation = 0.22
	luce.light_size = 0.03
	luce.shadow_enabled = true
	luce.shadow_bias = 0.04
	luce.light_volumetric_fog_energy = 1.2
	luce.visible = false
	luce.set_meta(&"risveglio_ignora", true)
	luce.set_meta("grafica_priorita_ombra", 0)
	_testa.add_child(luce)
	_lente = MeshInstance3D.new()
	_lente.name = "Lente"
	var c := CylinderMesh.new()
	c.top_radius = 0.115
	c.bottom_radius = 0.115
	c.height = 0.012
	_lente.mesh = c
	_lente.rotation.x = PI * 0.5
	_lente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat_lente = StandardMaterial3D.new()
	_mat_lente.albedo_color = Color(0.1, 0.09, 0.08)
	_mat_lente.roughness = 0.1
	_mat_lente.emission_enabled = true
	_mat_lente.emission = CALDO
	_mat_lente.emission_energy_multiplier = 0.0
	_lente.material_override = _mat_lente
	_testa.add_child(_lente)
	if corpo_faro:
		_fai_corpo(gruppo)
	_carillon = SuoniShow.continuo(self, "carillon_manovella")
	if _voluta == Vector3.ZERO:
		_voluta = global_position + global_basis * Vector3(0, 0, -10)
	_mira = _voluta


func _fai_corpo(gruppo: Node3D) -> void:
	var p := PezziShow.new()
	var f := PezziShow.ferro()
	p.tubo(Vector3(0, 0, 0.0), Vector3(0, 0, 0.30), 0.135, f, 20)
	p.tubo(Vector3(0, 0, -0.012), Vector3(0, 0, 0.03), 0.148, PezziShow.ottone(), 20)
	p.tubo(Vector3(0, 0, 0.30), Vector3(0, 0, 0.36), 0.135, f, 20, 0.07)
	for k in 5:
		p.tubo(Vector3(0, 0, 0.09 + k * 0.045), Vector3(0, 0, 0.10 + k * 0.045), 0.145, f, 20)
	p.chiudi(_testa, "Cannone", false)
	# la forcella e la staffa, ferme: escono dalla cabina
	var q := PezziShow.new()
	for s: float in [-1.0, 1.0]:
		q.box(Vector3(0.012, 0.24, 0.04), Vector3(s * 0.156, -0.08, 0.14), f, &"")
	q.box(Vector3(0.325, 0.014, 0.05), Vector3(0, -0.195, 0.14), f, &"")
	q.tubo(Vector3(0, -0.195, 0.14), Vector3(0, -0.27, 0.14), 0.02, f, 10)
	q.box(Vector3(0.07, 0.05, 0.34), Vector3(0, -0.29, 0.17), f, &"")
	q.chiudi(gruppo, "Forcella", false)


func accendi() -> void:
	if not acceso:
		acceso = true
		if suoni:
			Audio.suona(&"faro_acceso", global_position)
		acceso_cambiato.emit(true)
	giri = maxf(giri, 0.55)
	_voluti = 1.0
	_rapidita = 3.0


## Di colpo: clac.
func spegni(col_suono := true) -> void:
	if acceso and suoni and col_suono:
		Audio.suona(&"faro_acceso", global_position, 0.0, 0.7)
	giri = 0.0
	_voluti = 0.0
	_suona()
	_applica()
	if acceso:
		acceso = false
		acceso_cambiato.emit(false)


## La manovella si ferma in [param secondi]: la luce diventa arancione, poi un filo.
func cala(secondi := 1.5) -> void:
	_voluti = 0.0
	_rapidita = 1.0 / maxf(secondi, 0.05)


## La manovella perde un giro (il primo avviso).
func inceppa(quanto := 0.35) -> void:
	giri = maxf(giri - quanto, 0.15)


func punta(dove: Vector3, subito := false) -> void:
	_voluta = dove
	if subito:
		_mira = dove


func _process(delta: float) -> void:
	_t += delta
	_mira = _mira.lerp(_voluta, 1.0 - exp(-delta * 3.0 / maxf(ritardo, 0.01)))
	if luce and _mira.distance_to(global_position) > 0.2:
		_testa.look_at(_mira, Vector3.UP)
	var prima := giri
	giri = move_toward(giri, _voluti, delta * _rapidita)
	if not is_equal_approx(prima, giri):
		giri_cambiati.emit(giri)
	if acceso and giri <= 0.0 and _voluti <= 0.0:
		acceso = false
		acceso_cambiato.emit(false)
	_suona()
	_applica()


## Il suono è la manovella: rallenta e scende di tono coi giri; ferma, tace subito.
func _suona() -> void:
	if _carillon == null or not suoni:
		return
	if giri > 0.03:
		if not _carillon.playing:
			_carillon.play()
		_carillon.stream_paused = false
		_carillon.pitch_scale = 0.30 + 0.70 * giri
		_carillon.volume_db = linear_to_db(clampf(giri * 1.6, 0.05, 1.0)) - 4.0 + Audio.ALZA_COSE
	elif _carillon.playing and not _carillon.stream_paused:
		_carillon.stream_paused = true


func _applica() -> void:
	if luce == null:
		return
	# una lampadina a dinamo: ai giri bassi la luce cala molto più in fretta dei giri, e diventa brace
	var k := pow(giri, 2.2)
	var tremolio := 1.0 + 0.035 * sin(_t * 21.0) + 0.025 * sin(_t * 47.0 + 1.0)
	luce.light_color = BRACE.lerp(CALDO, smoothstep(0.15, 0.85, giri)).lerp(LeiOmbra.ROSA, 0.85 * tinta)
	# (il 40% vale per il bianco-caldo: quando va a brace o prende il colore di lei non lo è più, e senza questo rallentando si accendeva)
	var quanto := 1.0 if VarianteLuci.is_bianca(luce.light_color) else VarianteLuci.FATTORE_VARIANTE
	luce.light_energy = energia * k * tremolio * quanto
	luce.visible = k > 0.002
	_mat_lente.emission = luce.light_color
	_mat_lente.emission_energy_multiplier = 9.0 * k * quanto
