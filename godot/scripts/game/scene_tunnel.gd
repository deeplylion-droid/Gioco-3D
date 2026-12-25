class_name SceneTunnel
extends Node
## Le due scene di lei fuori dal vetro (squadra tunnel, build di stupore):
##  - LA PRIMA VOLTA CHE NON TI GUARDA (vetrata 1): sale da sotto la chiglia, ti affianca nuotando di profilo, passa sopra il
##    tetto, il canto si ferma prima dell'ultima nota; poi, lontano dietro di te, un punto rosa nel canale corre come una
##    miccia, e a [constant DISTANZA] metri l'acqua si gonfia (SalaSottomarino.insegui_da, com'è).
##  - LEI SI METTE IN MEZZO (galleria bassa dell'abisso, s 425): il nero si apre, è un occhio di quarantasei metri. Lei ti
##    dà le spalle, si mette fra te e quello e apre le braccia. Una volta a partita.
## Lei è una sola (LeiTunnel): qui si muove da fuori, stato FUORI.
##
## Indietro: SceneTunnel.entrata_di_vetro = false (riemerge dalla presa, 24 ottobre); SceneTunnel.occhio_abisso = false.

static var entrata_di_vetro := true
static var occhio_abisso := true

signal fuori_cominciata
signal miccia(s: float)
signal occhio_aperto
signal in_mezzo
signal occhio_chiuso

const DISTANZA := 18.0
## La prima scena: da dove a dove (s), quanto sta fuori dall'asse (m), la quota dell'origine sopra le banchine, quanto dura al
## più l'affiancata.
const FUORI_DA := 31.0
const FUORI_LATO := 8.6
const FUORI_QUOTA := -1.1
const FUORI_DURA := 11.0
const FUORI_FINO := 55.0
const MICCIA_V := 12.0
const MICCIA_LUNGA := 60.0
## La galleria dell'abisso.
const OCCHIO_S := 429.0
const OCCHIO_FINO := 442.0
const OCCHIO_DOVE := 431.5
const OCCHIO_LONTANO := 26.0
const MEZZO_LONTANO := 10.5

var sala: SalaSottomarino
## &"", &"arriva", &"affianca", &"sopra", &"silenzio", &"miccia", &"occhio".
var fase: StringName = &""
var occhio: OcchioMare
var _t := 0.0
var _s := 0.0
var _u := 0.0
var _y := 0.0
var _ciclo := 0.0
var _scia: OmniLight3D
var _luce_occhio: SpotLight3D
var _miccia_s := 0.0
var _posa := Transform3D.IDENTITY
var _lato := -1.0
var _v := 0.0
var _s_prima := 0.0
var _fretta := 1.0


## Vero se adesso lei è in una scena: il resto del tunnel (inseguimento, riemersione) aspetta.
func occupata() -> bool:
	return fase != &""


func _ready() -> void:
	_scia = OmniLight3D.new()
	_scia.name = "LuceMiccia"
	_scia.light_color = LeiTunnel.ROSA
	_scia.omni_range = 7.0
	_scia.shadow_enabled = false
	_scia.visible = false
	_scia.set_meta(&"risveglio_ignora", true)
	add_child(_scia)


func _process(delta: float) -> void:
	if sala == null or not sala.costruita or sala.lei_tunnel == null or sala.lei_tunnel.lei == null:
		return
	if sala.finito and fase != &"" and fase != &"occhio":
		azzera()                   # (il portello si chiude: niente scene fuori dal vetro sotto il finale)
		return
	if fase == &"":
		_guarda_se(delta)
	else:
		if delta > 0.0:
			# (chi corre vede la stessa scena, più svelta: finisce prima che finisca il vetro)
			_v = lerpf(_v, clampf((sala._s_bersaglio - _s_prima) / delta, 0.0, 8.0), 1.0 - exp(-2.0 * delta))
			_s_prima = sala._s_bersaglio
			_fretta = clampf(_v / 2.3, 1.0, 1.9)
		_t += delta * (_fretta if fase in [&"arriva", &"affianca", &"sopra"] else 1.0)
		match fase:
			&"arriva": _arriva(delta)
			&"affianca": _affianca(delta)
			&"sopra": _sopra(delta)
			&"silenzio": _silenzio()
			&"miccia": _miccia(delta)
			&"occhio":
				if _scudo:
					_tieni_in_mezzo(delta)
	_luce_nel_mare()


func _pg() -> Player:
	var p := GameState.player
	return p if p and is_instance_valid(p) else null


func _guarda_se(_d: float) -> void:
	var p := _pg()
	if p == null or not sala.attivo or sala.finito:
		return
	const STATO := preload("res://scripts/game/stato_tunnel.gd")
	if aspetta_il_vetro() and sala._s_bersaglio >= FUORI_DA:
		STATO.fuori_vista = true
		_comincia_fuori()
	elif occhio_abisso and not STATO.occhio_visto and sala._s_bersaglio >= OCCHIO_S and sala._s_bersaglio < OCCHIO_FINO - 4.0 \
			and sala.lei_stato in [SalaSottomarino.Lei.INSEGUE, SalaSottomarino.Lei.RESPINTA, SalaSottomarino.Lei.VIA] and not SalaSottomarino.vetrate.is_empty():
		STATO.occhio_visto = true
		_scena_occhio()


## Vero se la prima entrata nel tunnel deve ancora avvenire dal vetro (lei non riemerge dalla presa).
func aspetta_il_vetro() -> bool:
	const STATO := preload("res://scripts/game/stato_tunnel.gd")
	return entrata_di_vetro and not STATO.fuori_vista and not SalaSottomarino.vetrate.is_empty() and sala.lei_stato == SalaSottomarino.Lei.VIA \
			and sala.bersaglio == null and sala._s_bersaglio < FUORI_FINO + 10.0


## Ferma tutto (morte, ripartenza).
func azzera() -> void:
	fase = &""
	_scudo = false
	_scia.visible = false
	if occhio:
		occhio.aperto = 0.0
	if _luce_occhio:
		_luce_occhio.visible = false
	RenderingServer.global_shader_parameter_set("lei_mare", Vector4.ZERO)


# --- la prima volta che non ti guarda --------------------------------------------------------------------------------------

func _comincia_fuori() -> void:
	fase = &"arriva"
	_t = 0.0
	# (viene da sotto la chiglia, scavalca il tubo davanti a te e ti si mette accanto, dalla tua parte)
	var p := _pg()
	_lato = -1.0 if p == null or float(sala.proietta_vicino(p.global_position, sala._s_bersaglio)[1]) <= 0.0 else 1.0
	_s = sala._s_bersaglio + 17.0
	_u = -17.0
	_y = 7.5
	_ciclo = 0.0
	_v = 0.0
	_s_prima = sala._s_bersaglio
	sala.lei_tunnel.fuori(_transform(_s, _u, _y, Vector3.ZERO), &"nuota")
	fuori_cominciata.emit()


func _transform(s: float, u: float, y: float, verso: Vector3, rolla := 0.0) -> Transform3D:
	var p := sala._al(sala.punto(s), sala.destra(s), Vector2(u * _lato, sala.piano + y))
	var v := verso if verso.length() > 0.01 else sala.direzione(s)
	var b := Basis.looking_at(v.normalized(), Vector3.UP, true) * Basis(Vector3.BACK, rolla)
	return Transform3D(b, p)


## Nuota: la velocità segue la campana. Ritorna quanto spinge adesso (media 1).
func _spinta(delta: float) -> float:
	_ciclo = fmod(_ciclo + delta, 2.2)
	var x := _ciclo / 2.2
	return 0.55 + 1.75 * exp(-pow((x - 0.30) / 0.15, 2.0)) + 0.25 * (1.0 - x)


func _metti(verso: Vector3, delta: float, rolla := 0.0, molle := 3.0) -> void:
	var x := _transform(_s, _u, _y, verso, rolla)
	_posa.basis = _posa.basis.orthonormalized().slerp(x.basis.orthonormalized(), 1.0 - exp(-molle * delta)) if _t > 0.05 else x.basis
	_posa.origin = x.origin
	sala.lei_tunnel.sposta_fuori(_posa)


func _arriva(delta: float) -> void:
	var k := clampf(_t / 5.4, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, k)
	var prima := _transform(_s, _u, _y, Vector3.ZERO).origin
	_s = lerpf(_s, sala._s_bersaglio + lerpf(17.0, 3.4, e), 1.0 - exp(-2.2 * delta))
	var a := lerpf(0.62, PI, e)
	_u = -cos(a) * lerpf(20.0, FUORI_LATO, e)
	_y = FUORI_QUOTA + sin(a) * 10.6
	_spinta(delta)
	var v := _transform(_s, _u, _y, Vector3.ZERO).origin - prima
	_metti(v.normalized().slerp(sala.direzione(_s), smoothstep(0.72, 1.0, k)) if v.length() > 1e-4 else Vector3.ZERO, delta, 0.0)
	if k >= 1.0:
		fase = &"affianca"
		_t = 0.0


## Ti sta accanto, di profilo. Se ti fermi si ferma, se corri tiene il passo. Non ti guarda mai.
func _affianca(delta: float) -> void:
	var meta := sala._s_bersaglio + 2.4
	var sp := _spinta(delta)
	var d := meta - _s
	_s += clampf(d * 1.6, -0.6, 8.0) * delta * sp
	_y = FUORI_QUOTA + 0.18 * sin(_t * 0.9)
	_u = FUORI_LATO + 0.25 * sin(_t * 0.6)
	_metti(Vector3.ZERO, delta, 0.06 * sin(_t * 0.8))
	if _t > FUORI_DURA or sala._s_bersaglio > FUORI_FINO - 7.0 * (_fretta - 1.0):
		fase = &"sopra"
		_t = 0.0


## Sale e ti passa sopra: i nastri scorrono sul tetto uno per uno.
func _sopra(delta: float) -> void:
	const DURA := 5.4
	var k := clampf(_t / DURA, 0.0, 1.0)
	var prima := _posa.origin
	var a := PI * smoothstep(0.0, 1.0, k)
	var alto := sala.chiave - sala.piano + 2.4
	_u = cos(a) * (FUORI_LATO + 1.5 * k)
	_y = lerpf(FUORI_QUOTA, alto, sin(minf(a, PI * 0.5))) if a < PI * 0.5 else lerpf(alto, alto + 9.0, smoothstep(0.5, 1.0, k))
	_s = lerpf(_s, sala._s_bersaglio + lerpf(2.4, -5.0, k), 1.0 - exp(-2.0 * delta))
	_spinta(delta)
	var v := _transform(_s, _u, _y, Vector3.ZERO).origin - prima
	_metti(v if v.length() > 1e-3 else Vector3.ZERO, delta, 0.0, 4.0)
	if k > 0.72:
		sala.lei_tunnel._canta(false)          # il canto si ferma prima dell'ultima nota
	if k >= 1.0:
		sala.lei_tunnel.via()
		fase = &"silenzio"
		_t = 0.0


func _silenzio() -> void:
	if _t < 2.0:
		return
	fase = &"miccia"
	_t = 0.0
	_miccia_s = maxf(sala._s_bersaglio - MICCIA_LUNGA, 0.5)
	_scia.visible = true
	_scia.light_energy = 0.0
	miccia.emit(_miccia_s)


## Sotto il pelo del canale un punto rosa corre verso di te.
func _miccia(delta: float) -> void:
	_miccia_s += MICCIA_V * delta
	var p := sala.punto(_miccia_s)
	_scia.global_position = Vector3(p.x, sala.acqua - 0.12, p.z)
	_scia.light_energy = 2.4 * smoothstep(0.0, 0.8, _t) * (0.85 + 0.15 * sin(_t * 23.0))
	if sala.mare:
		sala.mare.accendi_miccia(_miccia_s, smoothstep(0.0, 0.8, _t))
	if _miccia_s >= sala._s_bersaglio - DISTANZA:
		_scia.visible = false
		if sala.mare:
			sala.mare.accendi_miccia(_miccia_s, 0.0)
		fase = &""
		sala.insegui_da(_miccia_s)
		sala.lei_riemersa.emit()


# --- lei si mette in mezzo --------------------------------------------------------------------------------------------------

func _fai_occhio() -> void:
	if occhio:
		return
	occhio = OcchioMare.nuovo(46.0, 23.0)
	sala.add_child(occhio)
	var s := OCCHIO_DOVE
	var fuori := -sala.destra(s)
	var qui := sala._al(sala.punto(s), sala.destra(s), Vector2(-(sala.muro + 1.4), sala.piano + 0.85))
	occhio.metti(qui + fuori * OCCHIO_LONTANO + Vector3.UP * 0.9, -fuori)
	_luce_occhio = SpotLight3D.new()
	_luce_occhio.name = "LuceOcchio"
	_luce_occhio.light_color = Color(1.0, 0.27, 0.45)
	_luce_occhio.spot_range = 34.0
	_luce_occhio.spot_angle = 34.0
	_luce_occhio.spot_attenuation = 0.4
	_luce_occhio.shadow_enabled = true
	_luce_occhio.visible = false
	_luce_occhio.set_meta(&"risveglio_ignora", true)
	sala.add_child(_luce_occhio)
	_luce_occhio.look_at_from_position(qui + fuori * 22.0 + Vector3.UP * 1.0, qui)


func _scena_occhio() -> void:
	fase = &"occhio"
	_t = 0.0
	_fai_occhio()
	var lt := sala.lei_tunnel
	# il canto si è spento da solo, e non è una carica
	lt._canta(false)
	Audio.silenzio(12.0, -60.0)
	var da_s := sala.lei_s
	sala.lei_stato = SalaSottomarino.Lei.VIA
	lt.via()
	lt._canta(false)
	await _dorme(1.1)
	if not _viva():
		return
	occhio.pupilla = 0.42
	occhio.guarda(occhio.global_position + occhio.global_basis.z * 20.0 + occhio.global_basis.x * 9.0, 0.0)
	occhio.apri(1.0, 2.0)
	_luce_occhio.visible = true
	_luce_occhio.light_energy = 0.0
	create_tween().tween_property(_luce_occhio, "light_energy", 5.0, 2.0)
	occhio_aperto.emit()
	await _dorme(1.9)
	if not _viva():
		return
	# ti ha trovato
	occhio.guarda(_occhi(), 0.35)
	await _dorme(0.25)
	occhio.stringi(0.19, 0.4)
	await _dorme(0.9)
	if not _viva():
		return
	# qualcosa di piccolo passa davanti al vetro, da fuori. È lei
	var s := OCCHIO_DOVE
	var fuori := -sala.destra(s)
	var qui := sala._al(sala.punto(s), sala.destra(s), Vector2(-(sala.muro + 1.4), sala.piano))
	# (davanti all'iride, non alla pupilla: sul nero le braccia sparirebbero)
	var lato := sala.direzione(s)
	var posto := _fra_te_e_quello()
	var parte := qui + fuori * 7.0 + lato * 15.0 + Vector3.UP * -4.5
	lt.fuori(Transform3D(Basis.looking_at(posto - parte, Vector3.UP, true), parte), &"nuota")
	lt._canta(false)
	lt.quanta_luce(0.06)             # (in controluce: davanti all'occhio è una sagoma, resta accesa la campana)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		posto = _fra_te_e_quello()
		var p := parte.lerp(posto, k)
		var verso := (posto - parte).normalized().lerp(fuori, smoothstep(0.55, 1.0, k))
		verso.y *= 1.0 - k
		lt.sposta_fuori(Transform3D(Basis.looking_at(verso.normalized(), Vector3.UP, true), p)), 0.0, 1.0, 1.7) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(1.15, false).timeout.connect(func() -> void: if _viva(): lt.clip(&"in_mezzo_apre", 0.25))
	await tw.finished
	if not _viva():
		return
	_scudo = true               # (e ci resta: se cammini, si sposta con te)
	in_mezzo.emit()
	await _dorme(0.55)
	if not _viva():
		return
	lt.clip(&"in_mezzo", 0.3)
	occhio.guarda(posto + Vector3.UP * 4.0, 0.6)
	occhio.stringi(0.23, 0.8)
	await _dorme(2.5)
	if not _viva():
		return
	occhio.guarda(_occhi(), 0.5)
	occhio.stringi(0.17, 0.5)
	await _dorme(1.6)
	if not _viva():
		return
	occhio.chiudi(1.1)
	create_tween().tween_property(_luce_occhio, "light_energy", 0.0, 1.0)
	occhio_chiuso.emit()
	# le braccia le tremano ancora un momento
	await _dorme(1.7)
	_scudo = false
	if not _viva():
		return
	_luce_occhio.visible = false
	# poi si volta verso di te, e la fauce è di nuovo aperta
	lt._canta(true)
	lt.quanta_luce(1.0, 0.8)
	lt._anima("insegue_aperta", 0.45)
	var b0 := lt.global_transform
	var verso_te := (_occhi() - b0.origin)
	verso_te.y = 0.0
	var b1 := Basis.looking_at(verso_te.normalized(), Vector3.UP, true)
	var via := b0.origin + verso_te.normalized() * 3.0 - Vector3.UP * 9.0
	var tv := create_tween()
	tv.tween_method(func(k: float) -> void: lt.sposta_fuori(Transform3D(b0.basis.orthonormalized().slerp(b1, k), b0.origin)), 0.0, 1.0, 0.9) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tv.tween_interval(0.5)
	tv.tween_method(func(k: float) -> void: lt.sposta_fuori(Transform3D(b1, b0.origin.lerp(via, k * k))), 0.0, 1.0, 1.0)
	await tv.finished
	if not _viva():
		return
	lt.via()
	fase = &""
	sala.insegui_da(maxf(minf(sala._s_bersaglio - DISTANZA, da_s + 40.0), 0.5))


var _scudo := false


## Il posto di lei: sulla linea fra i tuoi occhi e l'iride (non la pupilla: sul nero le braccia sparirebbero).
func _fra_te_e_quello() -> Vector3:
	var e := occhio.global_position + occhio.global_basis.x * 5.3
	var o := _occhi()
	var v := (e - o).normalized()
	return o + v * MEZZO_LONTANO - Vector3.UP * 3.05


func _tieni_in_mezzo(delta: float) -> void:
	var lt := sala.lei_tunnel
	var p := lt.global_position.lerp(_fra_te_e_quello(), 1.0 - exp(-3.0 * delta))
	var v := occhio.global_position - p
	v.y = 0.0
	lt.sposta_fuori(Transform3D(Basis.looking_at(v.normalized(), Vector3.UP, true), p))


func _occhi() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam:
		return cam.global_position
	var p := _pg()
	return p.get_eye_position() if p else sala._al(sala.punto(OCCHIO_DOVE), sala.destra(OCCHIO_DOVE), Vector2(-7.0, sala.piano + 1.0))


func _viva() -> bool:
	return is_inside_tree() and fase == &"occhio"


func _dorme(secondi: float) -> void:
	await get_tree().create_timer(secondi, false).timeout


## La sua luce nel mare: le cose fuori dal vetro (scafo, gusci, riflessi sull'acqua) si accendono di rosa vicino a lei.
func _luce_nel_mare() -> void:
	var lt := sala.lei_tunnel
	var v := Vector4.ZERO
	if lt.stato != LeiTunnel.Stato.VIA:
		var p := lt.global_position + lt.global_basis.y * 2.8
		v = Vector4(p.x, p.y, p.z, 0.75 if lt.stato == LeiTunnel.Stato.FUORI else 0.45)
	RenderingServer.global_shader_parameter_set("lei_mare", v)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("lei_mare", Vector4.ZERO)
