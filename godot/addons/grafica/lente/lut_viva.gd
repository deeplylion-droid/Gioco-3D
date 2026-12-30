class_name LutViva
extends Node
## I colori del gioco: una LUT calcolata sulla scheda, un grado per zona (gradi.json). La crea Grafica, una per tutto il
## gioco; si usa senza cercarla:
##
##   LutViva.grado(&"tunnel")            da qui comanda questo grado, sfumando in 2,5 s (o i secondi che vuoi)
##   LutViva.grado(&"")                  torna la scelta automatica (la zona del Regista, la meta &"grado" dell'Environment)
##   LutViva.lei(0.7)                    quanto il nero gira al vino: lo scrive SOLO Percezione
##   LutViva.viola(1.0)                  quanto c'è di nebbia viola: lo scrive SOLO NebbiaViola
##   ambiente.set_meta(&"grado", &"fiume")   il grado di un Environment, per chi ne ha uno suo
##
## Esposizione e contrasto del tone mapping non si toccano da qui: li scrive solo RegiaLuce. La luminosità, il contrasto
## e la saturazione delle Opzioni invece finiscono nella LUT (a 16 bit, prima del dither).
## Si ricalcola solo quando cambia qualcosa. Ritorno: «Color grading» nelle Opzioni, voce «Notte fredda».

const LATO := 64
const FILE_GRADI := "res://addons/grafica/lente/gradi.json"
const FILE_SHADER := "res://addons/grafica/lente/lut_viva.glsl"
const SFUMA := 2.5
## Il perno del contrasto: sotto scurisce, sopra schiarisce.
const PERNO := 0.42
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
## Quanto contano al massimo la nebbia viola e lei: la zona si riconosce sempre.
const VIOLA_MAX := 0.6
const LEI_MAX := 0.85
## Il grado per nome di zona (ZonaRegista.id). Una zona col nome uguale a un grado non serve scriverla.
const DI_ZONA := {
	&"spogliatoi": &"interni", &"cabine": &"interni", &"risveglio": &"interni", &"corridoio": &"interni",
	&"sala": &"sala_accesa", &"piscina": &"sala_accesa", &"sala_pompe": &"tecnici", &"rapide": &"rapide_tramonto",
	&"nanna": &"fiume", &"scala": &"fiume", &"quinte": &"camerini", &"teatro": &"camerini", &"vasca": &"show",
	&"premi": &"deposito", &"scarichi": &"torre_scarichi", &"acquari": &"sala_buio", &"condotte": &"tunnel",
	&"portello": &"finale", &"bambini": &"finale",
}

static var attiva: LutViva

## La LUT da mettere in Environment.adjustment_color_correction (null finché non è pronta).
var texture: Texture3D
## Il grado che comanda adesso.
var nome: StringName = &"sala_accesa"
## Le Opzioni: gamma della luminosità, contrasto e saturazione (li scrive Grafica).
var gamma := 1.0
var contrasto := 1.0
var saturazione := 1.0
## Quante volte è stata ricalcolata (per i test).
var calcoli := 0

var _gradi := {}                         # nome -> PackedFloat32Array(16)
var _scelto: StringName = &""
var _da := PackedFloat32Array()
var _ora := PackedFloat32Array()
var _k := 1.0
var _secondi := SFUMA
var _lei := 0.0
var _viola := 0.0
var _ultimo := PackedFloat32Array()
var _t_scelta := 0.0
var _rd: RenderingDevice
var _tex: RID
var _shader: RID
var _pipeline: RID
var _buffer: RID
var _set: RID
var _cpu := {}                           # senza compute: nome -> ImageTexture3D


## Da qui comanda il grado [param quale], sfumando in [param secondi]. Vuoto: torna la scelta automatica.
static func grado(quale: StringName, secondi := SFUMA) -> void:
	if attiva == null:
		return
	attiva._scelto = quale
	if quale == &"":
		attiva._t_scelta = 0.0
	else:
		attiva._vai(quale, secondi)


static func lei(quanto: float) -> void:
	if attiva:
		attiva._lei = clampf(quanto, 0.0, 1.0)


static func viola(quanto: float) -> void:
	if attiva:
		attiva._viola = clampf(quanto, 0.0, 1.0)


func _init() -> void:
	name = "LutViva"
	_leggi_gradi()
	_ora = _gradi[nome].duplicate()
	_da = _ora.duplicate()


func _enter_tree() -> void:
	attiva = self


func _ready() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	var f: RDShaderFile = load(FILE_SHADER)
	if f == null:
		_rd = null
		return
	var spirv := f.get_spirv()
	if spirv.compile_error_compute != "":
		push_error("LutViva: " + spirv.compile_error_compute)
		_rd = null
		return
	_ultimo = _stato()
	RenderingServer.call_on_render_thread(_prepara.bind(spirv, _dati(), _spinta()))


func _exit_tree() -> void:
	if attiva == self:
		attiva = null
	if texture is Texture3DRD:
		(texture as Texture3DRD).texture_rd_rid = RID()
	texture = null
	if _rd:
		RenderingServer.call_on_render_thread(_libera.bind(_rd, [_set, _buffer, _pipeline, _shader, _tex]))


static func _libera(rd: RenderingDevice, rid: Array) -> void:
	for r in rid:
		if (r as RID).is_valid():
			rd.free_rid(r)


## Vero se i colori li fa la LUT viva (l'opzione «Color grading» è quella di serie).
func usata() -> bool:
	return false      # (i colori sono di nuovo le quattro voci di prima; il resto lo toglie la squadra luce)


func _process(delta: float) -> void:
	_t_scelta -= delta
	if _t_scelta <= 0.0 and _scelto == &"":
		_t_scelta = 0.25
		var g := _indovina()
		if g != &"" and g != nome:
			_vai(g, SFUMA)
	if _k < 1.0:
		_k = minf(_k + delta / maxf(_secondi, 0.001), 1.0)
	aggiorna()


## Ricalcola la LUT, se è cambiato qualcosa (la chiama _process; chi cambia le Opzioni in pausa la chiama a mano).
func aggiorna() -> void:
	var s := _stato()
	if s == _ultimo:
		return
	if _rd:
		if not _set.is_valid():
			return
		_ultimo = s
		calcoli += 1
		RenderingServer.call_on_render_thread(_calcola.bind(_dati(), _spinta()))
	else:
		_ultimo = s


func _vai(quale: StringName, secondi: float) -> void:
	if not _gradi.has(quale):
		push_warning("LutViva: grado sconosciuto «%s»" % quale)
		return
	if quale == nome and _k >= 1.0:
		return
	_da = _zona()                # si riparte da dove siamo: cambiando idea a metà non c'è uno scatto
	nome = quale
	_ora = _gradi[quale].duplicate()
	_secondi = secondi
	_k = 0.0 if secondi > 0.0 else 1.0


## La zona, quando nessuno l'ha detta: la meta dell'Environment, la scheda di RegiaLuce, la ZonaRegista, le zone della
## nebbia viola (tunnel, infermeria, sala), l'ultimo checkpoint, l'Environment stesso. Serve finché tutte le zone non chiamano [method grado] o non hanno la loro ZonaRegista.
func _indovina() -> StringName:
	var env: Environment = Grafica._trova_environment()
	if env and env.has_meta(&"grado"):
		return StringName(env.get_meta(&"grado"))
	var luce := RegiaLuce.scheda()
	if luce and _gradi.has(StringName(luce.grado)):
		return StringName(luce.grado)
	var reg := get_node_or_null(^"/root/Regista")
	if reg and reg.get(&"zona"):
		var id: StringName = reg.zona.id
		if _gradi.has(id):
			return id
		if DI_ZONA.has(id):
			return DI_ZONA[id]
	var nv: NebbiaViola = Grafica.nebbia_viola
	if nv:
		for z in nv.zone():
			var scr := (z as Node).get_parent().get_script() as Script
			var f_zona := scr.resource_path if scr else ""
			if f_zona.contains("sottomarino"):
				return &"tunnel"
			if f_zona.contains("infermeria"):
				return &"infermeria"
			if f_zona.contains("sala_principale"):
				return &"sala_buio" if GameState.luci == GameState.Luci.BLACKOUT else &"sala_accesa"
	if env and env.resource_path.contains("menu"):
		return &"menu"
	var g := di_checkpoint(String(GameState.snapshot.get("checkpoint", "")))
	if g != &"" and GameState.player:
		return g
	if env == null:
		return &""
	var f := env.resource_path
	if f.contains("menu"):
		return &"menu"
	if f.contains("ambiente_interni"):
		return &"interni"
	if f.contains("ambiente_sala"):
		return &"sala_buio" if GameState.luci == GameState.Luci.BLACKOUT else &"sala_accesa"
	return &""


## Il grado del posto dove porta il checkpoint [param percorso] (il suo percorso nel livello), o vuoto.
static func di_checkpoint(percorso: String) -> StringName:
	for x: Array in [["Rapide", &"rapide_tramonto"], ["Camerini", &"camerini"], ["Quinte", &"camerini"], ["Show", &"show"],
			["Deposito", &"deposito"], ["Stazione", &"stazione"], ["Pozze", &"pozze"], ["Infermeria", &"infermeria"], ["Fiume", &"fiume"], ["Sottomarin", &"tunnel"],
			["Torre", &"torre"], ["Condott", &"torre"], ["Inseguimento", &"torre"], ["Tecnici", &"tecnici"], ["Interni", &"interni"]]:
		if percorso.contains(x[0]):
			return x[1]
	return &""


func _leggi_gradi() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE_GRADI))
	for k: String in j:
		if k.begins_with("_"):
			continue
		var d: Dictionary = j[k]
		var n: Array = d["nero"]
		var o: Array = d["ombre"]
		var l: Array = d["luci"]
		_gradi[StringName(k)] = PackedFloat32Array([
			n[0] / 255.0, n[1] / 255.0, n[2] / 255.0, 0.0,
			d["contrasto"], PERNO, 0.0, 0.0,
			o[0], o[1], o[2], d["larghezza"],
			l[0], l[1], l[2], d["saturazione"]])


func nomi() -> Array:
	return _gradi.keys()


## I parametri della zona adesso, a metà strada fra il grado di prima e quello nuovo.
func _zona() -> PackedFloat32Array:
	if _k >= 1.0:
		return _ora.duplicate()
	var k := smoothstep(0.0, 1.0, _k)
	var out := PackedFloat32Array()
	out.resize(16)
	for i in 16:
		out[i] = lerpf(_da[i], _ora[i], k)
	return out


## I pesi di zona, viola e lei. La somma è 1.
func _pesi() -> Vector3:
	var v := _viola * VIOLA_MAX
	var l := _lei * LEI_MAX
	return Vector3((1.0 - v) * (1.0 - l), v * (1.0 - l), l)


func _dati() -> PackedFloat32Array:
	return _zona() + (_gradi[&"viola"] as PackedFloat32Array) + (_gradi[&"lei_vicina"] as PackedFloat32Array)


func _spinta() -> PackedFloat32Array:
	var p := _pesi()
	return PackedFloat32Array([p.x, p.y, p.z, 0.0, gamma, float(LATO), contrasto, saturazione])


## Tutto quello da cui dipende la LUT, coi pesi arrotondati: sotto un trecentesimo non si vede, e non si ricalcola.
func _stato() -> PackedFloat32Array:
	var p := _pesi()
	var s := _zona()
	s.append_array([snappedf(p.x, 0.003), snappedf(p.y, 0.003), snappedf(p.z, 0.003), gamma, contrasto, saturazione])
	return s


func _prepara(spirv: RDShaderSPIRV, dati: PackedFloat32Array, spinta: PackedFloat32Array) -> void:
	_shader = _rd.shader_create_from_spirv(spirv)
	if not _shader.is_valid():
		return
	_pipeline = _rd.compute_pipeline_create(_shader)
	var tf := RDTextureFormat.new()
	tf.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	tf.texture_type = RenderingDevice.TEXTURE_TYPE_3D
	tf.width = LATO
	tf.height = LATO
	tf.depth = LATO
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	_tex = _rd.texture_create(tf, RDTextureView.new(), [])
	_buffer = _rd.storage_buffer_create(dati.size() * 4, dati.to_byte_array())
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u.binding = 0
	u.add_id(_tex)
	var u2 := RDUniform.new()
	u2.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	u2.binding = 1
	u2.add_id(_buffer)
	_set = _rd.uniform_set_create([u, u2], _shader, 0)
	_calcola(dati, spinta)
	_pronta.call_deferred()


func _calcola(dati: PackedFloat32Array, spinta: PackedFloat32Array) -> void:
	if not _set.is_valid():
		return
	_rd.buffer_update(_buffer, 0, dati.size() * 4, dati.to_byte_array())
	var cl := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(cl, _pipeline)
	_rd.compute_list_bind_uniform_set(cl, _set, 0)
	_rd.compute_list_set_push_constant(cl, spinta.to_byte_array(), 32)
	@warning_ignore("integer_division")
	_rd.compute_list_dispatch(cl, LATO / 8, LATO / 8, LATO / 8)
	_rd.compute_list_end()


func _pronta() -> void:
	if not is_inside_tree():
		return
	var t := Texture3DRD.new()
	t.texture_rd_rid = _tex
	texture = t
	Grafica.aggiorna_colori()


## La stessa formula dello shader per un colore, col grado [param g] (i 16 numeri di [method parametri]).
static func colora(c: Color, g: PackedFloat32Array) -> Color:
	var v := Vector3(c.r, c.g, c.b)
	var l := v.dot(LUMA)
	var x := Vector3.ZERO
	for i in 3:
		x[i] = g[5] * pow(maxf(v[i], 0.0) / g[5], g[4])
		if x[i] > 0.7:
			x[i] = 0.7 + 0.3 * (1.0 - exp(-(x[i] - 0.7) / 0.3))
	var lx := x.dot(LUMA)
	x = Vector3(lx, lx, lx).lerp(x, g[15])
	var k := 1.0 - smoothstep(0.0, g[11], l)
	var out := Color(0, 0, 0)
	for i in 3:
		x[i] = maxf(x[i] * lerpf(g[12 + i], g[8 + i], k), 0.0)
		out[i] = clampf(g[i] + x[i] * (1.0 - g[i]), 0.0, 1.0)
	return out


func parametri(quale: StringName) -> PackedFloat32Array:
	return _gradi.get(quale, _ora)
