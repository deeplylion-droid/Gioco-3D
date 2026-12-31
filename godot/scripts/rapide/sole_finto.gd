class_name SoleFinto
extends Node3D
## Il sole delle rapide: una lampada di cinque metri dietro la tela, appesa a una catena. Un orologio che va solo se vai tu.
## Scende a scatti col progresso ([method scendi_a]), pende con la nave, cade una volta sola ([method cadi]).
## Due sole luci (scelta dell'autore, 30 dicembre: «il primo, poi il secondo»). Finché è su è un tramonto che muore: una brace, che accende
## quello che le sta davanti e lascia il resto in sagoma. Caduto, il faro è spento: ogni tanto prova a ripartire ([method prova]), un secondo
## di rosso, si vede tutto e chi c'è, e poi di nuovo nero.

signal scattato(quota: float)
signal caduto
## Il faro caduto prova a riaccendersi ([param secondi]: quanto dura il colpo).
signal prova_iniziata(secondi: float)

const QUOTE := {&"inizio": 5.0, &"pedana": 4.2, &"passata_a": 3.2, &"bivio": 1.8, &"agnellino": 1.3, &"gola": 0.6, &"seconda": 0.1}
const DISCO := 3.9
## La brace: quanto accende (piena col sole alto, poi sempre meno), fin dove, di che colore. Il colpo del faro caduto è molto più forte, e largo:
## dura un secondo, ed è l'unica volta che si vede tutta la zona.
const LUCE := 8.0
const LUCE_BASSA := 5.5
const LUCE_PROVA := 22.0
const PORTATA := 26.0
## Nel colpo la luce arriva dappertutto, fino alla terrazza che è a quaranta metri: per un secondo si vede tutto, e chi c'è.
const PORTATA_PROVA := 60.0
const TELA_PROVA := 1.6
const ROSSO := Color(1.0, 0.28, 0.06)
const ROSSO_BASSO := Color(1.0, 0.17, 0.035)
const PERNO := 12.0
## Spento il sole, resta la notte che entra dal boccaporto dietro la tela: fredda, appena quanto basta a staccare le sagome. Gli occhi ci
## mettono qualche secondo ad abituarsi, e ogni colpo di luce li acceca di nuovo.
const LUNA := 1.8
const ABITUA := 5.0
const ABITUA_DOPO := 2.4
## Che cosa si vede controluce nel lampo: la catena tesa, il bambino che la tira, il bambino in piedi con la catena rotta.
const PASSERELLA_BASSA := 0.85    # dove poggia i piedi: le stesse quote della passerella in cielo_rapide.gdshaderinc
const PASSERELLA_ALTA := 4.6
const POSA_CATENA := 0.6
const POSA_TIRA := 1.0
const POSA_IN_PIEDI := 2.0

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
var _prova := 0.0
var _tw_prova: Tween
var _lampo := 0.0
var _tw_lampo: Tween
var _luce_lampo: OmniLight3D
var _luce_luna: OmniLight3D
## Quanto gli occhi si sono abituati al buio (0-1), e quanto si è al chiuso (dentro il vulcano la luce del boccaporto non arriva).
var occhi := 0.0
var chiuso := 0.0
var _al_buio := 0.0
var _sagoma := Vector4(5.6, 0.0, 0.0, 1.0)      # w: +1, il busto va via dal sole (tira lui)


func _ready() -> void:
	var s: Array = PiantaRapide.dati()["SOLE"]
	var c := PiantaRapide.centro()
	angolo = atan2(float(s[1]) - c.y, float(s[0]) - c.x)
	luce = SpotLight3D.new()
	luce.name = "LuceSole"
	luce.shadow_enabled = true
	luce.spot_range = PORTATA
	luce.spot_angle = 60.0
	luce.spot_angle_attenuation = 0.35
	luce.spot_attenuation = 1.0
	luce.light_size = 0.35
	luce.light_volumetric_fog_energy = 1.2
	luce.shadow_bias = 0.04
	luce.shadow_normal_bias = 1.0
	luce.light_specular = 0.6
	luce.set_meta(&"risveglio_ignora", true)
	add_child(luce)
	# il freddo del lampo sulla roccia: viene da dietro la tela, dal boccaporto
	_luce_lampo = OmniLight3D.new()
	_luce_lampo.name = "LuceLampo"
	_luce_lampo.light_color = Color(0.60, 0.76, 1.0)
	_luce_lampo.omni_range = 34.0
	_luce_lampo.omni_attenuation = 0.8
	_luce_lampo.light_specular = 0.3
	_luce_lampo.visible = false
	_luce_lampo.set_meta(&"risveglio_ignora", true)
	add_child(_luce_lampo)
	_luce_luna = OmniLight3D.new()
	_luce_luna.name = "LuceBoccaporto"
	_luce_luna.light_color = Color(0.45, 0.62, 1.0)
	_luce_luna.omni_range = 40.0
	_luce_luna.omni_attenuation = 0.8
	_luce_luna.light_specular = 0.25
	_luce_luna.light_volumetric_fog_energy = 0.6
	_luce_luna.visible = false
	_luce_luna.set_meta(&"risveglio_ignora", true)
	add_child(_luce_luna)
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
	_ferma_prova()
	quota = q
	_meta = q
	_t = 1.0
	notte = n
	forza = 1.0 - n
	occhi = n
	_al_buio = 0.0
	_applica()


## La catena corre: in mezzo secondo è giù.
func cadi() -> void:
	if _in_caduta:
		return
	_in_caduta = true
	_ferma_prova()
	var da := quota
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		quota = lerpf(da, -3.4, k * k)
		_applica(), 0.0, 1.0, 0.5)
	tw.tween_callback(func() -> void:
		notte = 1.0
		forza = 0.0
		occhi = 0.0
		_al_buio = -ABITUA_DOPO
		_applica()
		caduto.emit())


## Caduto, qualcuno lo tira su, uno scatto alla volta, spento: si sente la catena, e si vede solo quando prova a ripartire.
func torna_su(scatti := 6, ogni := 2.4) -> void:
	_in_caduta = false
	if quota < -3.2:
		quota = -3.2
	var tw := create_tween()
	for i in scatti:
		tw.tween_interval(ogni)
		tw.tween_callback(func() -> void:
			_da = quota
			_meta = minf(quota + 0.75, SU_DI_NUOVO)
			_t = 0.0
			scattato.emit(_meta))


## Fin dove lo ritirano su: mezzo sole sopra l'orizzonte dipinto.
const SU_DI_NUOVO := 1.3


## Il faro caduto prova a ripartire: un colpo di tosse, si accende, tiene, muore. [param secondi] in tutto. Due accensioni e basta, mai più di
## tre al secondo; con «riduci i lampi» un chiarore solo, metà e lento.
func prova(secondi := 1.2) -> void:
	if notte < 0.5:
		return
	_ferma_prova()
	secondi = clampf(secondi, 0.8, 1.5)
	_tw_prova = create_tween()
	if bool(Grafica.valore("riduci_lampi")):
		secondi *= 2.2
		_tw_prova.tween_method(_metti_prova, 0.0, 0.5, secondi * 0.45).set_trans(Tween.TRANS_SINE)
		_tw_prova.tween_method(_metti_prova, 0.5, 0.0, secondi * 0.55).set_trans(Tween.TRANS_SINE)
	else:
		_tw_prova.tween_method(_metti_prova, 0.0, 0.40, 0.07)
		_tw_prova.tween_method(_metti_prova, 0.40, 0.06, 0.16)
		_tw_prova.tween_method(_metti_prova, 0.06, 1.0, 0.14)
		_tw_prova.tween_method(_metti_prova, 1.0, 0.82, secondi - 0.67)
		_tw_prova.tween_method(_metti_prova, 0.82, 0.0, 0.30)
	prova_iniziata.emit(secondi)


## Quanto è acceso il colpo adesso (0-1; gli scatti e i test lo mettono a mano).
func _metti_prova(k: float) -> void:
	_prova = k
	# dentro il disco, in piedi sulla passerella, c'è chi lo tira su: la testa quadrata, la catena in mano
	if _lampo <= 0.0:
		_sagoma.x = 1.3
		_sagoma.y = PASSERELLA_BASSA - quota
		_sagoma.z = POSA_IN_PIEDI if k > 0.0 else 0.0
	_applica()


func _ferma_prova() -> void:
	if _tw_prova:
		_tw_prova.kill()
		_tw_prova = null
	_prova = 0.0


## Un lampo dietro la tela, 0-1; [param posa] che cosa c'è controluce (0 niente).
func lampo(quanto: float, posa := 0.0) -> void:
	_lampo = quanto
	_sagoma.z = posa if quanto > 0.0 else 0.0
	# (in piedi non sta appeso al sole, che ormai è a terra: sta sulla passerella, alla quota di prima)
	# (sempre sopra le rocce; in piedi più a sud e in alto, dove si vede anche dalla gola)
	_sagoma.x = 5.6 if posa < 1.5 else 11.0
	_sagoma.y = (PASSERELLA_BASSA if posa < 1.5 else PASSERELLA_ALTA) - quota
	_luce_lampo.light_energy = 2.0 * quanto
	_luce_lampo.visible = quanto > 0.01
	_applica()


## Un lampo intero: un colpo di 0,12 s, un attimo di buio, uno più debole che si spegne. Con «riduci i lampi» un chiarore solo, lento.
func lampeggia(posa: float) -> void:
	if _tw_lampo:
		_tw_lampo.kill()
	_tw_lampo = create_tween()
	if bool(Grafica.valore("riduci_lampi")):
		_tw_lampo.tween_method(lampo.bind(posa), 0.0, 0.45, 0.5)
		_tw_lampo.tween_method(lampo.bind(posa), 0.45, 0.0, 0.9)
		return
	_tw_lampo.tween_callback(lampo.bind(1.0, posa))
	_tw_lampo.tween_interval(0.12)
	_tw_lampo.tween_callback(lampo.bind(0.0, posa))
	_tw_lampo.tween_interval(0.09)
	_tw_lampo.tween_method(lampo.bind(posa), 0.75, 0.0, 0.34)


## Vero mentre il faro prova a ripartire o c'è un lampo: gli altri battiti di luce aspettano (mai più di tre colpi al secondo, tutti insieme).
func in_colpo() -> bool:
	return _prova > 0.0 or _lampo > 0.0


func ora() -> float:
	return clampf((4.4 - quota) / 4.0, 0.0, 1.0)


func _process(delta: float) -> void:
	if _t < 1.0:
		_t = minf(_t + delta / _durata, 1.0)
		# (uno scatto di catena: parte di colpo, passa oltre di poco e torna)
		var k := 1.0 - pow(1.0 - _t, 3.0) + 0.06 * sin(_t * PI)
		quota = lerpf(_da, _meta, k)
	if notte > 0.5:
		if maxf(_prova, _lampo) > 0.3:
			_al_buio = 0.0
			occhi = minf(occhi, 0.25)
		_al_buio += delta
		if _al_buio > 0.0:
			occhi = minf(occhi + delta / ABITUA, 1.0)
	_applica()


func _applica() -> void:
	if luce == null:
		return
	var o := ora()
	var pende := tan(deg_to_rad(clampf(Nave.u * 1.5, -1.5, 1.5))) * PERNO if Nave.attiva else 0.0
	# (il disco pende con la nave; la luce no: se si muove, le ombre di tutta la roccia si rifanno a ogni fotogramma)
	var a := angolo
	var c := PiantaRapide.centro()
	var r := 21.0
	luce.position = Vector3(c.x + cos(a) * r, quota, c.y + sin(a) * r)
	var mira := Vector3(17.0, minf(0.2, quota - 1.2), 3.0)
	_luce_lampo.position = Vector3(c.x + cos(a) * 19.0, 5.5, c.y + sin(a) * 19.0)
	_luce_luna.position = _luce_lampo.position
	var luna := notte * smoothstep(0.0, 1.0, occhi)
	_luce_luna.light_energy = LUNA * luna * (1.0 - chiuso)
	_luce_luna.visible = _luce_luna.light_energy > 0.01
	luce.basis = Basis.looking_at(mira - luce.position, Vector3.UP)
	luce.light_color = ROSSO.lerp(ROSSO_BASSO, smoothstep(0.0, 0.9, o))
	luce.light_energy = lerpf(LUCE, LUCE_BASSA, o) * forza if notte < 0.5 else LUCE_PROVA * _prova
	luce.visible = luce.light_energy > 0.01
	# (la portata si tocca solo quando cambia: a ogni cambio l'ombra si ridisegna)
	var fin_dove := PORTATA if notte < 0.5 else PORTATA_PROVA
	if luce.spot_range != fin_dove:
		luce.spot_range = fin_dove
		luce.spot_attenuation = 1.0 if notte < 0.5 else 0.6
		luce.light_volumetric_fog_energy = 1.2 if notte < 0.5 else 0.5
	# (nel colpo la tela si rivede tutta, per un secondo)
	var acceso := maxf(forza, _prova * TELA_PROVA)
	var buio := notte * (1.0 - _prova)
	for m in materiali:
		m.set_shader_parameter(&"rap_sole", Vector4(angolo, quota, DISCO, acceso))
		m.set_shader_parameter(&"rap_ora", o)
		m.set_shader_parameter(&"rap_notte", buio)
		m.set_shader_parameter(&"rap_luna", luna)
		m.set_shader_parameter(&"rap_lampo", _lampo)
		m.set_shader_parameter(&"rap_prova", _prova)
		m.set_shader_parameter(&"rap_pende", pende)
		m.set_shader_parameter(&"rap_sagoma", _sagoma)
