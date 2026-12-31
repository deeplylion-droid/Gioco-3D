class_name LuminoNotte
extends Node3D
## Il lumino da notte: una medusa di plastica nella presa, all'altezza del ginocchio. Lei ha capito che hai paura del buio, e
## ti lascia la luce accesa. Undici lungo la strada, spente da anni. Dopo il blackout, quando sei fermo al buio, *clic*: si
## accende quella accanto a te, dalla parte giusta. Non mente mai: indica la strada, che è anche quella che porta da lei.
## Col getto si spegne; dietro il muro qualcuno sospira, e la prossima la trovi già accesa, con un cerotto sopra.
## Quando accenderli lo decide GuidaLumini. Il dietro del nodo (-Z) sta contro il muro, +Z guarda la stanza.
## ([constant attivi] falso: restano spente per sempre.)

signal acceso_cambiato(si: bool)
## Il giocatore l'ha spenta col getto (l'audio: il sospiro dietro il muro).
signal spenta_col_getto

const GRUPPO := &"lumini"
const MODELLO := preload("res://assets/lumino/lumino.glb")
const CUPOLA := preload("res://scripts/luce/lumino_cupola.gdshader")
const ENERGIA := 0.55
const PORTATA := 2.4
const SALE := 0.9          # s per accendersi: un colpo, poi sale piano come una lampadina vecchia
const GETTO := 0.25        # s di getto che la spengono

## (spenti nella 0.7.0, accesi dalla 0.8.0: decisione del direttore)
static var attivi := true

## L'ordine lungo la strada (0 la prima): la guida non torna mai indietro.
@export var ordine := 0
## Solo da vedere: niente luce vera (la fila lunga nel tunnel).
@export var solo_vetro := false
## Accesa dall'inizio.
@export var acceso := false
@export var col_cerotto := false

var colore := ColoriLuce.LEI:
	set(v):
		colore = v
		_scrivi()
var spenta_da_te := false
var _quanto := 0.0
var _t := -1.0
var _getto := 0.0
var _mat: ShaderMaterial
var _luce: OmniLight3D
var _cerotto: Node3D


## Ne mette una su un muro: [param pos] nel mondo, un palmo davanti al muro e a 45 cm da terra; [param verso] è dove guarda
## (fuori dal muro). Si appoggia da sé alla superficie che si vede. Gli ordini lungo la strada (undici in tutto):
## 0 scala della sala pompe, 1 corridoio del personale, 2 magazzino dei gonfiabili (tecnici); 3-4 rapide e raccordo; 5-6 fiume;
## 7 infermeria; 8 scala di servizio; 9 camerini; 10 torre. La fila del tunnel è a parte ([member solo_vetro]).
static func metti(genitore: Node3D, pos: Vector3, verso: Vector3, quale: int) -> LuminoNotte:
	var l := LuminoNotte.new()
	l.name = "Lumino%02d" % quale
	l.ordine = quale
	genitore.add_child(l)
	l.global_transform = Transform3D(Basis.looking_at(-verso, Vector3.UP), pos)
	if not Posa.fissa_al_muro(l, verso):
		l.queue_free()
		return null
	return l


func _ready() -> void:
	add_to_group(GRUPPO)
	add_to_group(&"persist")
	var m := MODELLO.instantiate() as Node3D
	add_child(m)
	_mat = ShaderMaterial.new()
	_mat.shader = CUPOLA
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name == &"Cupola":
			(mi as MeshInstance3D).material_override = _mat
		elif mi.name == &"Acqua":
			(mi as MeshInstance3D).visible = false      # la disegna la cupola, che è opaca
		else:
			_a_faccia_sola(mi as MeshInstance3D)
	if not solo_vetro:
		_luce = OmniLight3D.new()
		_luce.omni_range = PORTATA
		_luce.omni_attenuation = 0.9
		_luce.light_volumetric_fog_energy = 0.0
		_luce.light_specular = 0.6
		# (un palmo davanti e più in basso: deve cadere sul gradino, non bruciare la sua plastica)
		_luce.position = Vector3(0, -0.02, 0.24)
		_luce.visible = false
		_luce.set_meta(&"risveglio_ignora", true)
		RegiaLuce.ruolo(_luce, &"accento")
		add_child(_luce)
		var h := WaterHitbox.new()
		h.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.16, 0.16, 0.10)
		cs.shape = b
		cs.position = Vector3(0, 0.02, 0.05)
		h.add_child(cs)
		add_child(h)
		h.water_hit.connect(_colpita)
	if col_cerotto:
		_metti_cerotto()
	_quanto = 1.0 if acceso else 0.0
	_scrivi()
	set_process(false)


## La plastica del modello è a due facce: con una sola usa uno shader che la sala ha già (il bilancio ne ammette 48).
static var _plastiche := {}


static func _a_faccia_sola(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
		if m == null:
			continue
		if not _plastiche.has(m):
			_plastiche[m] = m.duplicate()
			(_plastiche[m] as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_BACK
		mi.set_surface_override_material(s, _plastiche[m])


## *Clic.* [param subito]: già accesa, senza che si veda.
func accendi(subito := false) -> void:
	if acceso or not attivi:
		return
	acceso = true
	if subito:
		_quanto = 1.0
		_scrivi()
	else:
		_t = 0.0
		set_process(true)
		Audio.suona(&"neon_clic", global_position, -8.0, 1.25)
	acceso_cambiato.emit(true)


func spegni() -> void:
	if not acceso:
		return
	acceso = false
	_t = -1.0
	_quanto = 0.0
	_scrivi()
	set_process(false)
	acceso_cambiato.emit(false)


## La prossima dopo una spenta da te: accesa, e con un cerotto sopra.
func con_cerotto() -> void:
	if not col_cerotto:
		col_cerotto = true
		_metti_cerotto()
	accendi(true)


## Vira piano verso [param nuovo] (l'ultima: dal turchese dei bambini al rosa).
func vira(nuovo: Color, secondi: float) -> void:
	# (passando dal viola: dritto, a metà strada diventava grigio)
	var da := colore
	var mezzo := ColoriLuce.LEI_FERITA
	create_tween().tween_method(func(k: float) -> void:
		colore = da.lerp(mezzo, k * 2.0) if k < 0.5 else mezzo.lerp(nuovo, k * 2.0 - 1.0), 0.0, 1.0, secondi).set_trans(Tween.TRANS_SINE)


func _colpita(_litri: float, _punto: Vector3, _dir: Vector3) -> void:
	if not acceso:
		return
	_getto += get_physics_process_delta_time()
	if _getto > GETTO:
		_getto = 0.0
		spenta_da_te = true
		spegni()
		spenta_col_getto.emit()


func _process(delta: float) -> void:
	_t += delta
	# un tremolio nel primo decimo, poi sale
	var k := clampf(_t / SALE, 0.0, 1.0)
	_quanto = k * k * (3.0 - 2.0 * k)
	if _t < 0.12:
		_quanto = 0.25 if fmod(_t, 0.06) < 0.03 else 0.05
	_scrivi()
	if k >= 1.0:
		set_process(false)


func _scrivi() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter(&"acceso", _quanto * 1.5)
	_mat.set_shader_parameter(&"colore", colore)
	if _luce:
		_luce.light_color = colore
		_luce.light_energy = ENERGIA * _quanto
		_luce.visible = _quanto > 0.0


## Un cerotto storto sulla cupola, come quelli che lei mette a te.
func _metti_cerotto() -> void:
	_cerotto = Node3D.new()
	add_child(_cerotto)
	_cerotto.position = Vector3(0.026, 0.066, 0.046)
	_cerotto.rotation = Vector3(deg_to_rad(-34), deg_to_rad(30), deg_to_rad(-38))
	for p in [[Vector3(0.036, 0.0115, 0.0008), Color(0.86, 0.62, 0.48)], [Vector3(0.012, 0.0105, 0.0014), Color(0.93, 0.78, 0.66)]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		mi.mesh = b
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.albedo_color = p[1]
		m.roughness = 0.75
		mi.material_override = m
		_cerotto.add_child(mi)


func save_state() -> Dictionary:
	return {"acceso": acceso, "spenta_da_te": spenta_da_te, "cerotto": col_cerotto}


func load_state(d: Dictionary) -> void:
	spenta_da_te = bool(d.get("spenta_da_te", false))
	if bool(d.get("cerotto", false)) and not col_cerotto:
		col_cerotto = true
		_metti_cerotto()
	if bool(d.get("acceso", false)):
		accendi(true)
	else:
		spegni()
