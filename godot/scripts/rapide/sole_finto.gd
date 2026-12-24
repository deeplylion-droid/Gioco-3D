class_name SoleFinto
extends Node3D
## Il sole delle rapide: una lampada di cinque metri dietro la tela, appesa a una catena. Un orologio che va solo se vai tu.
## Scende a scatti col progresso ([method scendi_a]), pende con la nave, cade una volta sola ([method cadi]).

signal scattato(quota: float)
signal caduto

const QUOTE := {&"inizio": 5.0, &"pedana": 4.2, &"passata_a": 3.2, &"bivio": 1.8, &"agnellino": 1.3, &"gola": 0.6, &"seconda": 0.1}
const DISCO := 3.9
const PERNO := 12.0

var quota := 5.0
var forza := 1.0
var notte := 0.0
## I materiali che leggono il cielo (tela, roccia, acqua): ricevono gli stessi numeri nello stesso fotogramma.
var materiali: Array[ShaderMaterial] = []
var luce: SpotLight3D
var angolo := 0.0
var _meta := 5.0
var _da := 5.0
var _t := 1.0
var _durata := 0.12
var _in_caduta := false
var _lampo := 0.0
var _sagoma := Vector4(3.1, -3.0, 0.0, -1.0)


func _ready() -> void:
	var s: Array = PiantaRapide.dati()["SOLE"]
	var c := PiantaRapide.centro()
	angolo = atan2(float(s[1]) - c.y, float(s[0]) - c.x)
	luce = SpotLight3D.new()
	luce.name = "jilly_sole"
	luce.shadow_enabled = true
	luce.spot_range = 52.0
	luce.spot_angle = 60.0
	luce.spot_angle_attenuation = 0.35
	luce.spot_attenuation = 0.30
	luce.light_size = 0.35
	luce.light_volumetric_fog_energy = 0.45
	luce.shadow_bias = 0.04
	luce.shadow_normal_bias = 1.0
	luce.light_specular = 0.6
	luce.set_meta(&"risveglio_ignora", true)
	add_child(luce)
	RegiaLuce.ruolo(luce, &"chiave")
	_applica()


## Il sole scende di uno scatto fino a [param q] (mai su). Vero se si è mosso.
func scendi_a(q: float) -> bool:
	if q >= _meta - 0.001 or _in_caduta or notte > 0.0:
		return false
	_da = quota
	_meta = q
	_t = 0.0
	scattato.emit(q)
	return true


## Subito a [param q], senza scatto (checkpoint, scatti).
func metti(q: float, n := 0.0) -> void:
	quota = q
	_meta = q
	_t = 1.0
	notte = n
	forza = 1.0 - n
	_applica()


## La catena corre: in mezzo secondo è giù.
func cadi() -> void:
	if _in_caduta:
		return
	_in_caduta = true
	var da := quota
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		quota = lerpf(da, -3.4, k * k)
		_applica(), 0.0, 1.0, 0.5)
	tw.tween_callback(func() -> void:
		notte = 1.0
		forza = 0.06
		_applica()
		caduto.emit())


## Dopo il giro: qualcuno lo tira su, uno scatto alla volta, fino a mezzo sole. Una luce fioca.
func torna_su() -> void:
	_in_caduta = false
	quota = -3.2
	var tw := create_tween()
	for i in 6:
		tw.tween_interval(2.4)
		tw.tween_callback(func() -> void:
			_da = quota
			_meta = quota + 0.75
			_t = 0.0
			scattato.emit(_meta))
	tw.parallel().tween_property(self, ^"forza", 0.35, 12.0)
	tw.parallel().tween_property(self, ^"notte", 0.55, 12.0)


## Un lampo dietro la tela, 0-1; [param posa] 1: il bambino tira la catena, 2: è in piedi.
func lampo(quanto: float, posa := 0) -> void:
	_lampo = quanto
	_sagoma.z = float(posa) if quanto > 0.0 else 0.0
	_applica()


func ora() -> float:
	return clampf((4.4 - quota) / 4.0, 0.0, 1.0)


func _process(delta: float) -> void:
	if _t < 1.0:
		_t = minf(_t + delta / _durata, 1.0)
		# (uno scatto di catena: parte di colpo, passa oltre di poco e torna)
		var k := 1.0 - pow(1.0 - _t, 3.0) + 0.06 * sin(_t * PI)
		quota = lerpf(_da, _meta, k)
	_applica()


func _applica() -> void:
	if luce == null:
		return
	var o := ora()
	var pende := tan(deg_to_rad(clampf(Nave.u * 1.5, -1.5, 1.5))) * PERNO if Nave.attiva else 0.0
	var a := angolo + pende / 21.5
	var c := PiantaRapide.centro()
	var r := 21.0
	luce.position = Vector3(c.x + cos(a) * r, quota, c.y + sin(a) * r)
	var mira := Vector3(17.0, minf(0.2, quota - 1.2), 3.0)
	luce.basis = Basis.looking_at(mira - luce.position, Vector3.UP)
	luce.light_color = Color(1.0, 0.55, 0.20).lerp(Color(1.0, 0.36, 0.085), smoothstep(0.0, 0.9, o))
	luce.light_energy = lerpf(44.0, 22.0, o) * forza * (1.0 if notte < 0.5 else 0.0)
	luce.visible = luce.light_energy > 0.01
	for m in materiali:
		m.set_shader_parameter(&"rap_sole", Vector4(angolo, quota, DISCO, forza))
		m.set_shader_parameter(&"rap_ora", o)
		m.set_shader_parameter(&"rap_notte", notte)
		m.set_shader_parameter(&"rap_lampo", _lampo)
		m.set_shader_parameter(&"rap_pende", pende)
		m.set_shader_parameter(&"rap_sagoma", _sagoma)
