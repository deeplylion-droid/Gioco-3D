class_name Campana
extends Node3D
## La cupola della sala è la campana di lei (docs/visione/reparti/sala.md, sezione 4), e la luna della sala è il suo respiro.
## - Chi entra trova la luna di sempre, ferma (SalaDiPrima). Superata la vasca una nuvola la copre, in [constant COPRE] secondi; quando si
##   riapre viene da nord, bassa, e ogni sei battiti di lei a riposo ([constant RIPOSO], 6,5 s) la ragnatela dei costoloni si accende
##   sul fondo della piscina e cammina. La cupola è quella di sempre: niente rosa, è solo il primo sospetto.
## - Dopo: la stessa luce, allo stesso passo, è rosa e scende nei costoloni dall'oculo al bordo. È l'unico interruttore della
##   stanza, e ce l'ha lei: testa sotto la cupola respira; quando sta per uscire si accendono i costoloni dalla sua parte;
##   mezzo secondo prima che esca è tutto spento. Affacciata alla fossa resta a metà, col fiato trattenuto; quando se ne va,
##   un'ultima espirazione e la cupola muore.
## - Una volta sola per partita, col portone che si apre: la cupola è un occhio, ti trova e si chiude come i gatti.
## La luce sul pavimento è sempre la stessa direzionale (luce_luna di sala_luci.glb): nessuna luce in più.
##
## Per le altre squadre: [method comanda] (&"sotto", &"fuori", &"trattiene", &"" = da sola) vince su quello che la campana
## capisce da [AcquaDiLei]; [member accesa] (0-1) dice quanta luce c'è; i segnali sono per l'audio.
## Indietro: [member attiva] falso rimette la luna e la cupola della 0.6.1.

## Comincia un respiro: la luce parte dall'oculo e in [param scende] secondi è al bordo.
signal respiro(scende: float)
signal primo_respiro
## La luce si è spenta perché sta per uscire.
signal spenta
signal ultimo_respiro(secondi: float)
signal occhio_si_apre
signal occhio_ti_trova
signal occhio_si_chiude
signal occhio_chiuso

enum Occhio { MAI, OMBRA, APRE, ASPETTA, TROVA, CHIUDE, FATTO }

## Un respiro a riposo: sei battiti del cuore di lei (55 al minuto).
const RIPOSO := 6.545
## Quanto ci mette la nuvola a coprire la luna di prima, e la luna nuova a venire fuori (s).
const COPRE := 3.0
const SCOPRE := 2.5
## Il più svelto: mai più di un respiro ogni 2,4 s.
const SVELTO := 2.6
const CENTRO := Vector3(0.0, 17.0, -5.0)
const RAGGIO := 13.0
const LUNA_COLORE := Color(0.55, 0.70, 1.0)
const FERRO := preload("res://assets/shaders/sala/campana_ferro.gdshader")
const VETRO := preload("res://assets/shaders/sala/campana_vetro.gdshader")

@export var attiva := true
## Il nodo coi GLB della sala (ci sono luce_luna e la cupola) e quello di LookSala (la tempesta).
@export var sala: NodePath = ^"../../Sala"
@export var luci: NodePath = ^"../../LuciSala"
@export var lei_al_buio: NodePath = ^"../LeiSalaAlBuio"
@export var lei_sbuca: NodePath = ^"../LeiSbuca"
@export var portone: NodePath = ^"../PortoneTorre"
@export_group("Luna")
## Da dove viene: da nord e a 51 gradi (0,25 · -1 · 0,18 fino alla 0.6.1: la pozza finiva sulla vasca di lei).
@export var direzione := Vector3(0.12, -1.0, 0.80)
@export var luna_bassa := 0.3
@export var luna_alta := 1.5
## Quanti secondi del respiro la nuvola è aperta, e di quanti gradi gira intanto (le ombre camminano di due metri).
@export var luna_aperta := 3.5
@export var luna_cammina := 5.2
@export_group("Rosa")
## (a 0,75, al colmo, il pavimento era due volte più chiaro che nella 0.6.1)
@export var rosa_forza := 0.45
## La luna che resta dopo il blackout fra un respiro e l'altro.
@export var luna_al_buio := 0.12
## Da quando sei nella sala al buio al primo respiro (s).
@export var primo_dopo := 2.5
@export_group("Occhio")
@export var occhio := true
## Quanto aspetta che ti volti, prima di chiudersi lo stesso (s).
@export var pazienza := 14.0
## Dove la luce butta la tua ombra: il portone.
@export var mira_portone := Vector3(20.0, 1.6, -15.0)

## La nuvola resta chiusa (la tiene la soglia, finché non tocca alla luna).
var tenuta := false
## Quanta luce rosa c'è adesso nella cupola (0-1).
var accesa := 0.0
## L'occhio c'è già stato (si salva).
var visto := false
var fase_occhio := Occhio.MAI

var _luna: DirectionalLight3D
var _tempesta: Node
var _ferro: MeshInstance3D
var _vetro: MeshInstance3D
var _m_ferro: Array[ShaderMaterial] = []
var _m_vetro: ShaderMaterial
var _prima_ferro: Array = []
var _prima_vetro: Array = []
var _vestita := false
var _luna_prima: Array = []
var _luna_tempesta := 0.0
var _cambio := -1.0     # il passaggio dalla luna di prima (s); -1 non è ancora il momento
var _luna_piena := 0.0

var _t := 0.0          # dentro il respiro (s)
var _dura := RIPOSO    # quanto dura questo respiro
var _comando := &""
var _tappo := 0.0      # 1 respira, 0 spenta
var _meta := 0.0       # 1 fiato trattenuto: accesa a metà, ferma
var _attenta := 0.0
var _scorre := 0.0
var _in_sala := 0.0
var _cominciato := false
var _finale := -1.0    # l'ultima espirazione (s passati)
var _morta := false
var _to := 0.0
var _guardata := 0.0
var _pupilla := Vector2.ZERO
var _pupilla_r := 4.4
var _asse := Vector2.RIGHT
var _palpebra := 0.94


func _ready() -> void:
	add_to_group(&"persist")
	add_to_group(&"campana")
	# (prima LookSala, in differita, regola le luci; poi qui)
	CodaSala.dopo(self, _prepara)
	var s := get_node_or_null(lei_sbuca)
	if s:
		s.connect(&"andata_via", esala)
	var p := get_node_or_null(portone)
	if p:
		p.connect(&"apertura_iniziata", _al_portone)


func _prepara() -> void:
	var r := get_node_or_null(sala)
	if r == null:
		return
	_luna = r.find_child("luce_luna", true, false) as DirectionalLight3D
	_ferro = r.find_child("sala_cupola_ferro", true, false) as MeshInstance3D
	_vetro = r.find_child("sala_cupola_vetro", true, false) as MeshInstance3D
	if _luna:
		_luna_piena = _luna.light_energy
	if SalaDiPrima.adesso() >= SalaDiPrima.Tempo.PISCINA:
		_cambio = COPRE + SCOPRE      # (si riparte da dopo)
	var l := get_node_or_null(luci)
	if l:
		_tempesta = l.get(&"tempesta")
		if _tempesta:
			var ms: Array[ShaderMaterial] = []
			ms.assign(_specchi)
			_tempesta.materiali = _tempesta.materiali + ms


func _luna_nostra() -> void:
	if not _luna_prima.is_empty() or _luna == null:
		return
	_luna_prima = [_luna.global_basis, _luna_piena, _luna.light_color, _luna.light_angular_distance,
			_luna.shadow_opacity, _luna.light_volumetric_fog_energy, _luna.visible]
	# la ragnatela deve leggersi anche senza lampo: ombra piena, bordo morbido solo da lontano
	_luna.light_angular_distance = 0.15
	_luna.shadow_opacity = 1.0
	_luna.shadow_enabled = true


## Chi dirige la scena dice cosa fa lei: &"sotto" (respira), &"fuori" (buio), &"trattiene" (a metà, ferma), &"" da sola.
func comanda(cosa: StringName) -> void:
	_comando = cosa


## L'ultima espirazione: dal bordo all'oculo in [param secondi], poi la cupola è morta.
func esala(secondi := 8.0) -> void:
	if _morta or _finale >= 0.0 or GameState.luci != GameState.Luci.BLACKOUT:
		return
	_finale = 0.0
	_dura = secondi
	ultimo_respiro.emit(secondi)


func _process(delta: float) -> void:
	if not attiva:
		_rimetti()
		return
	if _luna == null or SalaDiPrima.adesso() < SalaDiPrima.Tempo.PISCINA:
		return
	_cambio = COPRE + SCOPRE if GameState.luci == GameState.Luci.BLACKOUT else maxf(_cambio, 0.0) + delta
	if _cambio < COPRE:
		_luna.light_energy = _luna_piena * (1.0 - smoothstep(0.0, COPRE, _cambio))
		return
	_luna_nostra()
	if _tempesta and &"energia_luna" in _tempesta and float(_tempesta.get(&"energia_luna")) > 0.0:
		# (una luna sola: nella sala è questa, la direzionale della Tempesta resta per i lampi; accordo con luce)
		_luna_tempesta = float(_tempesta.get(&"energia_luna"))
		_tempesta.set(&"energia_luna", 0.0)
	delta *= Nave.ritmo
	if GameState.luci == GameState.Luci.BLACKOUT:
		_vesti()
		if fase_occhio != Occhio.MAI and fase_occhio != Occhio.FATTO:
			_muovi_occhio(delta)
		else:
			_muovi_rosa(delta)
	else:
		_spoglia()
		_azzera()
		_t = 0.0 if tenuta else fmod(_t + delta, RIPOSO)
		_metti_luna(_t)


# --- La luna -----------------------------------------------------------------------------------

## Quanto è aperta la nuvola al tempo [param t] del respiro (0-1): si apre in fretta, si richiude piano.
func nuvola(t: float) -> float:
	var k := t / luna_aperta
	return smoothstep(0.0, 0.34, k) * (1.0 - smoothstep(0.52, 1.0, k))


func _metti_luna(t: float) -> void:
	var k := nuvola(t)
	for m: ShaderMaterial in _specchi:
		m.set_shader_parameter(&"chiarore", lerpf(0.55, 1.6, k))
	_luna.visible = true
	_luna.light_color = LUNA_COLORE
	_luna.light_energy = lerpf(luna_bassa, luna_alta, k) * clampf((_cambio - COPRE) / SCOPRE, 0.0, 1.0)
	_luna.light_volumetric_fog_energy = lerpf(0.4, 0.6, k)
	_gira_luna(direzione, clampf(t / luna_aperta, 0.0, 1.0) - 0.5)


## [param quanto] da -0,5 a 0,5: quanto ha camminato in questo respiro. Con la nave pende anche la gabbia delle ombre.
func _gira_luna(verso: Vector3, quanto: float) -> void:
	var d := verso.normalized().rotated(Vector3.UP, deg_to_rad(luna_cammina * quanto))
	d = (d + Vector3(Nave.giu.x, 0.0, Nave.giu.z) * 0.5).normalized()
	_luna.global_basis = Basis.looking_at(d, Vector3.UP)


# --- Il respiro rosa ---------------------------------------------------------------------------

func _acqua() -> AcquaDiLei:
	var n := get_node_or_null(lei_al_buio)
	return n.get(&"acqua") as AcquaDiLei if n else null


func _muovi_rosa(delta: float) -> void:
	if _morta or visto:
		accesa = 0.0
		_scrivi(0.0, 0.0, 0.0)
		_luna_rosa(0.0)
		return
	var a := _acqua()
	var cosa := _comando if _comando != &"" else _capisci(a, delta)
	if _finale >= 0.0:
		_finale += delta
		var k := clampf(_finale / _dura, 0.0, 1.0)
		_scrivi(1.0 - smoothstep(0.0, 0.95, k), lerpf(0.8, 0.35, k) * (1.0 - smoothstep(0.85, 1.0, k)), 1.0 - k)
		_luna_rosa(0.55 * (1.0 - smoothstep(0.0, 0.9, k)))
		if k >= 1.0:
			_morta = true
			_finale = -1.0
		return
	match cosa:
		&"sotto", &"arriva":
			_tappo = move_toward(_tappo, 1.0, delta / 0.5)
		&"spegne":
			_tappo = move_toward(_tappo, 0.0, delta / maxf(a.spegnimento * 0.9 if a else 0.9, 0.1))
			if _tappo <= 0.0 and _cominciato and accesa > 0.0:
				spenta.emit()
		&"fuori":
			_tappo = move_toward(_tappo, 0.0, delta / 0.12)
		_:
			_tappo = move_toward(_tappo, 0.0, delta / 1.5)
	_meta = move_toward(_meta, 1.0 if cosa == &"trattiene" else 0.0, delta / 0.8)
	_attenta = move_toward(_attenta, 1.0 if cosa in [&"arriva", &"spegne"] else 0.0, delta / 0.9)
	if cosa == &"trattiene":
		_tappo = 1.0
	if _tappo <= 0.0:
		# (il prossimo comincia dall'inizio, dall'oculo)
		_t = 0.0
		if not cosa in [&"sotto", &"arriva"]:
			accesa = 0.0
			_scrivi(0.0, 0.0, 0.0)
			_luna_rosa(0.0)
			return
	if _t == 0.0 and _meta <= 0.0:
		_dura = lerpf(RIPOSO, SVELTO, clampf(a.vicinanza if a else 0.0, 0.0, 1.0)) if cosa != &"arriva" else SVELTO
		respiro.emit(scende())
		if not _cominciato:
			_cominciato = true
			primo_respiro.emit()
	_t += delta * (1.0 - _meta)
	if _t >= _dura:
		_t = 0.0
	if a and a.punto_luce != Vector3.ZERO:
		var v := Vector2(a.punto_luce.x - CENTRO.x, a.punto_luce.z - CENTRO.z)
		if v.length() > 0.5:
			_verso = _verso.slerp(v.normalized(), 1.0 - exp(-delta * 3.0)) if _verso.length() > 0.5 else v.normalized()
	var e := respiro_a(_t, _dura)
	var apre := lerpf(e[0], 1.0, _meta)
	var forza := lerpf(e[1], 0.42, _meta) * _tappo
	accesa = apre * forza
	_scrivi(apre, forza, e[2])
	# (attenta: la luce viene solo dalla sua parte, sul pavimento ne arriva meno)
	_luna_rosa(accesa * lerpf(1.0, 0.45, _attenta))


## Quanto ci mette la luce ad arrivare al bordo (s).
func scende() -> float:
	return minf(1.8, _dura * 0.36)


## Il respiro al tempo [param t] di [param dura] s: [quanto è scesa la luce, quanto è accesa, dov'è l'onda].
func respiro_a(t: float, dura: float) -> Array:
	var su := minf(1.8, dura * 0.36)
	var fine := dura * 0.93
	var giu := clampf((t - su - dura * 0.08) / (fine - su - dura * 0.08), 0.0, 1.0)
	var scesa := 1.0 - pow(1.0 - clampf(t / su, 0.0, 1.0), 1.6)
	return [scesa * (1.0 - giu * giu * (3.0 - 2.0 * giu)), smoothstep(0.0, su * 0.4, t) * (1.0 - 0.55 * giu),
			scesa * 1.15 if giu <= 0.0 else 1.15 * (1.0 - giu)]


## Cosa sta facendo lei, dalla sua acqua: finché la testa è sotto la cupola respira.
func _capisci(a: AcquaDiLei, delta: float) -> StringName:
	var s := get_node_or_null(lei_sbuca) as LeiSbuca
	if s:
		if s.fase == LeiSbuca.Fase.FINITA:
			_morta = true
			return &""
		if s.fase in [LeiSbuca.Fase.SBUCA, LeiSbuca.Fase.GUARDA, LeiSbuca.Fase.SCIVOLA]:
			return &"trattiene"
		if s.fase == LeiSbuca.Fase.PRESA:
			return &"fuori"
	# nello scivolo la luce è la sua, una sola: la cupola aspetta che sia caduta nella vasca
	var sc := gioco_scivolo()
	if sc and sc.in_corso():
		return &"sotto" if sc.fase == ArrivaDalloScivolo.Fase.RIDE and sc._t > 0.9 else &""
	# il nascondino (TiCerca): testa sotto respira, occhio fuori è buio; l'ultimo secondo sotto si spegne
	var gioco := get_node_or_null(lei_al_buio)
	var cerca := gioco.get(&"cerca") as TiCerca if gioco else null
	if cerca and cerca.in_corso() and a and cerca.stato != TiCerca.Stato.ADDOSSO:
		match cerca.stato:
			TiCerca.Stato.SOTTO:
				return &"spegne" if cerca._durata - cerca._t < a.spegnimento + a.silenzio else &"sotto"
			TiCerca.Stato.FUORI, TiCerca.Stato.RIDE:
				return &"fuori"
	if a == null:
		return &""
	match a.fase:
		AcquaDiLei.Fase.ARRIVA:
			return &"arriva"
		AcquaDiLei.Fase.SPEGNE:
			return &"spegne"
		AcquaDiLei.Fase.SILENZIO, AcquaDiLei.Fase.ESCE, AcquaDiLei.Fase.SU, AcquaDiLei.Fase.PRESA:
			return &"fuori"
	if not (a.in_giro() or a.fase in [AcquaDiLei.Fase.CALMA, AcquaDiLei.Fase.SCENDE]):
		_in_sala = 0.0
		return &""
	_in_sala += delta
	return &"sotto" if _cominciato or _in_sala >= primo_dopo else &""


func gioco_scivolo() -> ArrivaDalloScivolo:
	var n := get_node_or_null(lei_al_buio)
	return n.get(&"scivolo") as ArrivaDalloScivolo if n else null


func _luna_rosa(quanto: float) -> void:
	for m: ShaderMaterial in _specchi:
		m.set_shader_parameter(&"chiarore", 0.45)
	_luna.visible = true
	_luna.light_color = LUNA_COLORE.lerp(LuceDiLei.colore, clampf(quanto * 6.0, 0.0, 1.0))
	_luna.light_energy = luna_al_buio * (1.0 - clampf(quanto * 3.0, 0.0, 1.0)) + rosa_forza * quanto
	_luna.light_volumetric_fog_energy = lerpf(0.4, 0.55, clampf(quanto, 0.0, 1.0))
	_gira_luna(direzione, clampf(_t / _dura, 0.0, 1.0) - 0.5)


# --- L'occhio ----------------------------------------------------------------------------------

func _al_portone() -> void:
	if occhio and attiva and not visto and fase_occhio == Occhio.MAI and GameState.luci == GameState.Luci.BLACKOUT:
		fase_occhio = Occhio.OMBRA
		_to = 0.0
		_guardata = 0.0


## Per gli scatti e i test: l'occhio in una sua fase, a un suo istante.
func posa_occhio(fase: Occhio, quando: float) -> void:
	_vesti()
	fase_occhio = fase
	_to = quando
	_muovi_occhio(0.0)


func _muovi_occhio(delta: float) -> void:
	_to += delta
	var cam := get_viewport().get_camera_3d()
	var chi := cam.global_position if cam else mira_portone
	var v := Vector2(chi.x - CENTRO.x, chi.z - CENTRO.z)
	if fase_occhio != Occhio.CHIUDE and v.length() > 1.0:
		_asse = v.normalized()
	var quanto := 1.0     # la luce sul portone
	match fase_occhio:
		Occhio.OMBRA:
			# solo la luce: rosa, bassa, alle tue spalle, e la tua ombra davanti
			quanto = smoothstep(0.0, 1.1, _to)
			_palpebra = 0.97
			_pupilla_r = 4.4
			_pupilla = Vector2.ZERO
			if _to >= 1.3:
				_passa(Occhio.APRE)
				occhio_si_apre.emit()
		Occhio.APRE:
			var k := clampf(_to / 0.8, 0.0, 1.0)
			_palpebra = lerpf(0.97, -0.86, 1.0 - pow(1.0 - k, 2.4))
			if k >= 1.0:
				_passa(Occhio.ASPETTA)
		Occhio.ASPETTA:
			# non ti ha ancora visto: la pupilla larga, che respira appena
			_pupilla_r = 4.4 + 0.12 * sin(_to * 1.9)
			if _la_guardi(cam):
				_guardata += delta
			if _guardata >= 0.45:
				_passa(Occhio.TROVA)
				occhio_ti_trova.emit()
			elif _to >= pazienza or chi.x > 20.5:
				_passa(Occhio.CHIUDE)
				occhio_si_chiude.emit()
		Occhio.TROVA:
			var k := smoothstep(0.0, 1.0, clampf(_to / 0.55, 0.0, 1.0))
			_pupilla_r = lerpf(4.4, 3.2, k)
			# (non più di 1,8 m: l'oculo resta dentro, se no le pupille sono due)
			_pupilla = _asse * 1.8 * smoothstep(0.0, 1.0, clampf((_to - 0.12) / 0.3, 0.0, 1.0))
			if _to >= 1.9:
				_passa(Occhio.CHIUDE)
				occhio_si_chiude.emit()
		Occhio.CHIUDE:
			# come i gatti: piano fino alla mezzaluna, che resta un attimo; poi via
			var k := clampf(_to / 1.6, 0.0, 1.0)
			_palpebra = lerpf(-0.86, 0.8, k * k * (3.0 - 2.0 * k))
			if _to > 2.3:
				_palpebra = lerpf(0.8, 1.0, clampf((_to - 2.3) / 0.5, 0.0, 1.0))
			quanto = 1.0 - smoothstep(0.2, 2.6, _to)
			if _to >= 2.9:
				_passa(Occhio.FATTO)
				visto = true
				_morta = true
				occhio_chiuso.emit()
				_scrivi(0.0, 0.0, 0.0)
				_luna_rosa(0.0)
				return
	accesa = quanto
	_scrivi_occhio(1.0 if fase_occhio != Occhio.OMBRA else 0.0)
	_luna.light_color = LuceDiLei.colore
	_luna.light_energy = luna_al_buio + 1.65 * quanto
	_luna.light_volumetric_fog_energy = 0.12 * quanto   # (la pupilla deve restare nera)
	_luna.global_basis = Basis.looking_at((mira_portone - CENTRO).normalized(), Vector3.UP)


func _passa(f: Occhio) -> void:
	fase_occhio = f
	_to = 0.0


func _la_guardi(cam: Camera3D) -> bool:
	if cam == null:
		return false
	return -cam.global_basis.z.dot((CENTRO - cam.global_position).normalized()) > 0.78


# --- I materiali -------------------------------------------------------------------------------

var _verso := Vector2.ZERO


func _vesti() -> void:
	if _vestita or _ferro == null or _vetro == null:
		return
	_vestita = true
	_m_ferro.clear()
	_prima_ferro.clear()
	for i in _ferro.mesh.get_surface_count():
		var prima := _ferro.get_active_material(i)
		_prima_ferro.append(_ferro.get_surface_override_material(i))
		var m := ShaderMaterial.new()
		m.shader = FERRO
		if prima is BaseMaterial3D:
			var b := prima as BaseMaterial3D
			m.set_shader_parameter(&"tinta", b.albedo_texture)
			m.set_shader_parameter(&"orm", b.metallic_texture if b.metallic_texture else b.roughness_texture)
			m.set_shader_parameter(&"rilievo", b.normal_texture)
		else:
			# (il materiale delle Superfici)
			m.set_shader_parameter(&"liscio", 1.0)
			if prima is ShaderMaterial and (prima as ShaderMaterial).get_shader_parameter(&"tinta") is Color:
				m.set_shader_parameter(&"vernice", (prima as ShaderMaterial).get_shader_parameter(&"tinta"))
		_ferro.set_surface_override_material(i, m)
		_m_ferro.append(m)
	_m_vetro = ShaderMaterial.new()
	_m_vetro.shader = VETRO
	_prima_vetro.clear()
	for i in _vetro.mesh.get_surface_count():
		_prima_vetro.append(_vetro.get_surface_override_material(i))
		_vetro.set_surface_override_material(i, _m_vetro)
	if _tempesta and not _m_vetro in _tempesta.materiali:
		_tempesta.materiali = _tempesta.materiali + ([_m_vetro] as Array[ShaderMaterial])


func _spoglia() -> void:
	if not _vestita:
		return
	_vestita = false
	for i in _prima_ferro.size():
		_ferro.set_surface_override_material(i, _prima_ferro[i])
	for i in _prima_vetro.size():
		_vetro.set_surface_override_material(i, _prima_vetro[i])
	for m: ShaderMaterial in _specchi:
		m.set_shader_parameter(&"forza", 0.0)
		m.set_shader_parameter(&"iride", 0.0)
	if _tempesta:
		_tempesta.materiali = _tempesta.materiali.filter(func(m: ShaderMaterial) -> bool: return m != _m_vetro)


func _azzera() -> void:
	_tappo = 0.0
	_meta = 0.0
	_attenta = 0.0
	_in_sala = 0.0
	_finale = -1.0
	_cominciato = false
	_morta = false
	accesa = 0.0


func _rimetti() -> void:
	_spoglia()
	if _luna and not _luna_prima.is_empty():
		_luna.global_basis = _luna_prima[0]
		_luna.light_energy = _luna_prima[1]
		_luna.light_color = _luna_prima[2]
		_luna.light_angular_distance = _luna_prima[3]
		_luna.shadow_opacity = _luna_prima[4]
		_luna.light_volumetric_fog_energy = _luna_prima[5]
		_luna.visible = _luna_prima[6]
		if _tempesta and _luna_tempesta > 0.0:
			_tempesta.set(&"energia_luna", _luna_tempesta)
		_luna_prima.clear()


func _tutti() -> Array:
	return (_m_ferro as Array) + [_m_vetro] + _specchi


## Un'acqua che riflette la cupola (pozza_cupola, la piscina piena): respira e guarda con lei, e si accende coi lampi.
func aggiungi_specchio(m: ShaderMaterial) -> void:
	_specchi.append(m)
	if _tempesta:
		_tempesta.materiali = _tempesta.materiali + ([m] as Array[ShaderMaterial])


func togli_specchio(m: ShaderMaterial) -> void:
	_specchi.erase(m)
	if _tempesta:
		_tempesta.materiali = _tempesta.materiali.filter(func(q: ShaderMaterial) -> bool: return q != m)


var _specchi: Array = []


func _scrivi(apre: float, forza: float, fronte: float) -> void:
	if not _vestita:
		return
	_scorre = fmod(_scorre + get_process_delta_time(), 4096.0)
	for m: ShaderMaterial in _tutti():
		m.set_shader_parameter(&"apre", apre)
		m.set_shader_parameter(&"forza", forza)
		m.set_shader_parameter(&"fronte", fronte)
		m.set_shader_parameter(&"scorre", _scorre)
		m.set_shader_parameter(&"attenta", _attenta)
		m.set_shader_parameter(&"verso_lei", _verso if _verso != Vector2.ZERO else Vector2.RIGHT)
		m.set_shader_parameter(&"iride", 0.0)


func _scrivi_occhio(k: float) -> void:
	for m: ShaderMaterial in _tutti():
		m.set_shader_parameter(&"forza", 0.0)
		m.set_shader_parameter(&"iride", k)
		m.set_shader_parameter(&"pupilla", _pupilla)
		m.set_shader_parameter(&"pupilla_r", _pupilla_r)
		m.set_shader_parameter(&"asse", _asse)
		m.set_shader_parameter(&"palpebra", _palpebra)


## Per gli scatti: la cupola nel respiro al tempo [param t] (di [param dura] s), senza aspettare lei.
func posa_respiro(t: float, dura := RIPOSO, attenzione := 0.0, verso := Vector2.RIGHT) -> void:
	_vesti()
	_luna_nostra()
	_t = t
	_dura = dura
	_attenta = attenzione
	_verso = verso.normalized()
	var e := respiro_a(t, dura)
	accesa = e[0] * e[1]
	_scrivi(e[0], e[1], e[2])
	_luna_rosa(accesa * lerpf(1.0, 0.45, attenzione))


func save_state() -> Dictionary:
	return {"visto": visto, "morta": _morta}


func load_state(data: Dictionary) -> void:
	visto = bool(data.get("visto", false))
	_azzera()
	_morta = bool(data.get("morta", false))
	fase_occhio = Occhio.FATTO if visto else Occhio.MAI
