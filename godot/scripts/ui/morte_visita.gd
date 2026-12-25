class_name MorteVisita
extends Node
## «La visita» (squadra infermeria, 24 dicembre): la morte nelle pozze, la prima volta. Ti prende alla caviglia, ti trascina
## guardando indietro la porta che si allontana, il colore della pozza ti copre gli occhi, e sotto il pavimento non c'è una
## stanza: c'è il mare, con la vetrata accesa sopra. Lei ti gira il viso con un dito, ti guarda in un occhio e poi
## nell'altro, ti copre il sinistro col pollice, si inclina per vedere come staresti. Poi la pelle cede.
## Dalla seconda morte di fila allo stesso checkpoint ([member breve]) restano 1,1 s: la presa, il viso già lì, nero.
## La fa partire DeathSequence quando la causa è &"medusa_sotto" (AcquaDiLei nel modo MANO, [member LeiPozze.scena_visita]);
## il suono è una traccia sola, coi tempi di qui (assets_src/audio/genera_infermeria.py, TEMPI).
## Il set (SottoLePozze) nasce nascosto con le pozze, 40 m più in basso.

## I tempi della scena (s).
const T_STRAPPI := 0.4
const T_SOTTO := 1.2
const T_SET := 1.4
const T_DITO := 2.7
const T_VISO := 3.4
const T_POLLICE := 4.7
const T_CEDE := 5.5
const T_FAUCE := 6.0
const T_NERO := 6.3
const DURATA := 7.0
## Quando si chiudono gli occhi e lei comincia a cantare (DeathSequence, «Ti rimette a posto»).
const CANTA := {"intera": 6.45, "breve": 1.09, "dolce": 0.62}
const CAMPO := 62.0
const SCHERMO := preload("res://shaders/pozze/visita_schermo.gdshader")

var breve := false
## Dalla terza volta di fila (GameState.presa_dolce): ti tira giù piano e ti si chiudono gli occhi. Niente viso, niente urlo.
var dolce := false
var t := 0.0
## Quanto è nero lo schermo (lo legge DeathSequence).
var nero := 0.0

var _acqua: AcquaDiLei
var _set: SottoLePozze
var _lei: MedusaAffacciata
var _cam_da := Transform3D.IDENTITY
var _q := Transform3D.IDENTITY
var _mat: ShaderMaterial
var _nel_set := false
var _fatti := {}
var _mano: Object
var _far := 0.0
var _aveva_lancia := false
var _env: Environment
var _sguardo := Vector2.ZERO


## La scena per la presa di [param acqua] sullo strato [param strato] (la DeathSequence).
static func comincia(strato: CanvasLayer, acqua: AcquaDiLei, breve_: bool, dolce_ := false) -> MorteVisita:
	var m := MorteVisita.new()
	m.name = "MorteVisita"
	m.breve = breve_ or dolce_
	m.dolce = dolce_
	m._acqua = acqua
	strato.add_child(m)
	return m


func _ready() -> void:
	# (dopo tutti, camera compresa: qui si mettono la posa di lei e il suo sguardo)
	process_priority = 800
	var p := GameState.player
	_cam_da = p.camera.global_transform
	_q = _acqua._punto.global_transform
	_set = _acqua.get_node_or_null(^"SottoLePozze") as SottoLePozze
	_lei = AcquaDiLei._lei
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SCHERMO
	r.material = _mat
	var c := _colore_pozza()
	_mat.set_shader_parameter(&"liquido", c)
	get_parent().add_child(r)
	get_parent().move_child(r, 0)
	if dolce:
		Audio.suona(&"tuffo", _q.origin, -6.0, 0.7)
	else:
		Audio.suona(&"lei_visita_breve" if breve else &"lei_visita")
	if not breve:
		var corpo := Corpo.di(p)
		if corpo:
			corpo.lancia(Corpo.Lancia.APPESA)
			_mano = corpo.mano(Corpo.SINISTRA)
			_mano.call(&"vai", _presa_mano, &"uncino", 0.22)


func _exit_tree() -> void:
	RegiaCamera.lascia(&"visita", 0.0)
	var p := GameState.player
	if _mano and is_instance_valid(_mano):
		_mano.call(&"lascia", 0.05)
	var corpo := Corpo.di(p) if p and is_instance_valid(p) else null
	if corpo:
		corpo.visible = true
		corpo.lancia(Corpo.Lancia.AUTO)
	if _far > 0.0 and p and is_instance_valid(p) and is_instance_valid(p.camera):
		p.camera.far = _far
		p.camera.environment = _env
		p.water_pack.set_equipped(_aveva_lancia, false)
	if is_instance_valid(_set):
		_set.spegni()


func _colore_pozza() -> Color:
	var lp := _acqua.get_parent() as LeiPozze
	var v: Vector3 = VetrataPozze.LUCE.get(lp._pozza_sotto(_q * Vector3(0, 0, -0.55)).get_meta(&"colore_pozza", ""), Vector3(0.9, 0.2, 0.4)) if lp else Vector3(0.9, 0.2, 0.4)
	return Color(v.x, v.y, v.z).linear_to_srgb()


static func _l(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


func _process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not is_instance_valid(_acqua):
		return
	t += delta
	_mat.set_shader_parameter(&"tempo", t)
	if breve:
		_breve(p)
		return
	if t < T_SET:
		_trascina()
	else:
		if not _nel_set:
			_entra(p)
		_sotto(p, delta)
	nero = 1.0 if t >= T_NERO else 0.0


# --- Sopra: ti trascina ---------------------------------------------------------------------------------------------

## Quanto sei già stato tirato verso la pozza (m dal punto della mano, fuori positivo): tre strappi con una pausa.
func _tirato() -> float:
	var z := 0.66
	for d in [[0.40, 0.24], [0.66, 0.27], [0.93, 0.42]]:
		z -= float(d[1]) * (1.0 - pow(1.0 - clampf((t - float(d[0])) / 0.17, 0.0, 1.0), 3.0))
	return z


func _lato() -> float:
	return lerpf(0.40, 0.14, _l(0.4, 1.2, t))


func _trascina() -> void:
	var cade := _l(0.0, 0.34, t)
	var z := _tirato()
	var y := lerpf(0.36, 0.26, _l(0.93, 1.2, t)) - 0.45 * _l(1.12, 1.4, t)
	var pos := _cam_da.origin.lerp(_q * Vector3(_lato(), y, z), cade * cade if t < 0.34 else 1.0)
	# cadi in avanti, la faccia sul grigliato; poi guardi dove vorresti andare: il muro e la porta
	var fuori := (_q.basis * Vector3(0.12, 0.13, 1.0)).normalized()
	var giu := (-_cam_da.basis.z * Vector3(1, 0, 1) + Vector3.DOWN * 1.5).normalized()
	var dir := (-_cam_da.basis.z).slerp(giu, _l(0.0, 0.22, t)).slerp(fuori, _l(0.20, 0.42, t))
	var strappo := 0.0
	for a in [0.40, 0.66, 0.93]:
		strappo += exp(-maxf(t - float(a), 0.0) * 9.0) * _l(float(a), float(a) + 0.03, t)
	dir = (dir + Vector3.DOWN * 0.16 * strappo).normalized()
	var su := (Vector3.UP + _q.basis.x * (0.30 * _l(0.1, 0.5, t) + 0.10 * strappo)).normalized()
	RegiaCamera.scena(&"visita", Transform3D(Basis.looking_at(dir, su), pos), CAMPO, 0.0)
	_mat.set_shader_parameter(&"sale", _l(T_SOTTO - 0.04, T_SET - 0.02, t))


## La mano sinistra che gratta il grigliato: resta un attimo dov'è, poi scivola col resto.
func _presa_mano() -> Transform3D:
	var z := lerpf(_tirato(), 0.66, 0.35) + 0.36
	var dove := _q * Vector3(_lato() + 0.17, 0.030, z)
	return Transform3D(Corpo.base_mano((_q.basis * Vector3(0.12, 0.0, 1.0)).normalized(), Vector3.UP), dove)


# --- Sotto ----------------------------------------------------------------------------------------------------------

func _entra(p: Player) -> void:
	_nel_set = true
	_far = p.camera.far
	_env = p.camera.environment
	p.camera.far = 25.0
	p.camera.environment = _set.ambiente()
	if _mano:
		_mano.call(&"lascia", 0.05)
	var corpo := Corpo.di(p)
	if corpo:
		corpo.visible = false
	_aveva_lancia = p.water_pack.equipped
	p.water_pack.set_equipped(false, false)
	_set.accendi(_q, _lei)


func _sotto(p: Player, delta: float) -> void:
	var s := t - T_SET
	# (il mouse muove ancora lo sguardo, di sei gradi)
	var m := Input.get_last_mouse_velocity() * 0.00002 if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Vector2.ZERO
	_sguardo = (_sguardo * exp(-delta * 0.8) - m).limit_length(deg_to_rad(6.0))
	var scende := 1.0 - pow(1.0 - clampf(s / (T_VISO - T_SET), 0.0, 1.0), 2.2)
	var fine := _set.occhi()
	var pos := fine.origin + Vector3.UP * (_set.scende * (1.0 - scende))
	# affondi di schiena guardando la pozza da cui sei caduto; poi il dito ti gira il viso verso di lei
	var su := Basis.looking_at(Vector3.UP, -(fine.basis * Vector3.FORWARD)) * Basis(Vector3.BACK, 0.35 * (1.0 - scende))
	var gira := _l(T_DITO, T_VISO + 0.05, t)
	var b := Basis(su.get_rotation_quaternion().slerp(fine.basis.get_rotation_quaternion(), gira))
	# il dito spinge un filo oltre, e torna
	b = b * Basis(Vector3.RIGHT, deg_to_rad(3.0) * sin(PI * clampf((t - T_VISO + 0.2) / 0.7, 0.0, 1.0)))
	# l'ultimo terzo di secondo: verso la fauce
	b = b * Basis(Vector3.RIGHT, -0.27 * _l(T_FAUCE - 0.02, T_FAUCE + 0.12, t))
	b = b * Basis(Vector3.UP, _sguardo.x) * Basis(Vector3.RIGHT, _sguardo.y)
	RegiaCamera.scena(&"visita", Transform3D(b, pos), CAMPO, 0.0)
	_mat.set_shader_parameter(&"sale", 1.0)
	_mat.set_shader_parameter(&"denso", 1.0 - _l(T_SET, T_SET + 0.55, t))
	_mat.set_shader_parameter(&"pollice", _l(T_POLLICE, T_POLLICE + 0.35, t) * (1.0 - _l(T_FAUCE - 0.14, T_FAUCE, t)))
	_set.aggiorna(s, delta)
	_occhio(fine)
	if t >= T_VISO + 0.46:
		_una(&"palpebra", func(): _lei.durata_chiusura = 0.11; _lei.durata_riapertura = 0.22; _lei.chiudi_occhio(0.10))
	if t >= T_CEDE:
		_una(&"pupilla", func(): _set.pupilla(0.5))
	if t >= T_FAUCE - 0.06:
		_una(&"vene", func(): _lei.attacca(0.18, &""))


## L'iride da un tuo occhio all'altro, due volte; col sinistro coperto resta sull'altro.
func _occhio(fine: Transform3D) -> void:
	var x := 0.0
	if t < T_POLLICE + 0.1:
		var k := fmod(maxf(t - T_VISO, 0.0), 0.62) / 0.62
		x = -1.0 if k < 0.5 else 1.0
	else:
		x = 1.0
	_set.sguardo(fine * Vector3(0.17 * x, 0.0, 0.0))


func _una(nome: StringName, cosa: Callable) -> void:
	if not _fatti.has(nome):
		_fatti[nome] = true
		cosa.call()


# --- Dalla seconda volta ---------------------------------------------------------------------------------------------

func _breve(p: Player) -> void:
	if t < 0.42:
		var y := lerpf(1.0, 0.0, _l(0.0, 0.3, t))
		var pos := _cam_da.origin.lerp(_q * Vector3(0.10, 0.22, 0.5 - 1.0 * _l(0.18, 0.42, t)), 1.0 - y)
		var dir := (-_cam_da.basis.z).slerp((_q.basis * Vector3(0.1, -0.2, 1.0)).normalized(), _l(0.05, 0.3, t))
		RegiaCamera.scena(&"visita", Transform3D(Basis.looking_at(dir, (Vector3.UP + _q.basis.x * 0.4).normalized()), pos), CAMPO, 0.0)
		_mat.set_shader_parameter(&"sale", _l(0.26, 0.42, t))
		return
	if dolce:
		_mat.set_shader_parameter(&"sale", 1.0)
		return
	if not _nel_set:
		_entra(p)
	# il viso già lì, che cede
	var fine := _set.occhi()
	var s := lerpf(4.32, 4.9, clampf((t - 0.42) / 0.62, 0.0, 1.0))
	var fauce := T_SET + s
	var b := fine.basis * Basis(Vector3.RIGHT, -0.27 * _l(T_FAUCE - 0.02, T_FAUCE + 0.12, fauce))
	RegiaCamera.scena(&"visita", Transform3D(b, fine.origin), CAMPO, 0.0)
	_mat.set_shader_parameter(&"denso", 1.0 - _l(0.42, 0.60, t))
	_set.aggiorna(s, 0.0)
	_set.sguardo(fine.origin)
	_una(&"vene", func(): _lei.attacca(0.4, &""))
	nero = 1.0 if t >= 1.08 else 0.0
