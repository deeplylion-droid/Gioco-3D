class_name CorridoioVivo
extends Node3D
## Il corridoio dello scafo che si torce e l'acqua che va e viene (docs/visione/reparti/interni.md, intervento 2). La prima volta
## aspetta che tu guardi lungo il corridoio da più di 8 m: un gemito lungo, il fondo si torce di cinque gradi e scivola di
## un palmo, e da sotto la porta viene avanti una lama d'acqua nera che ti lascia davanti una paperella. Poi l'acqua torna
## con ogni rollio, e una torsione forte non torna prima di 30 s. Niente si muove davvero: collisioni ferme.
## Si spegne con [member torsione] e [member velo] a falso (e la torsione col tremolio della camera spento nelle opzioni).

signal torto

const GRADI := 5.0
const PALMO := 0.25
const DURATA := 5.2
const PAUSA := 30.0
const FRONTE_MIN := 1.4
const FRONTE_MAX := 6.4
const ALTO_MAX := 0.07

@export var torsione := true
@export var velo := true

var fatte := 0
## Per gli scatti e le prove: se non è NAN, la fase della torsione è ferma (0..1).
var fase_ferma := NAN
var _interni: Node3D
var _strato: CanvasLayer
var _mat: ShaderMaterial
var _t := -1.0
var _riposo := 0.0
var _acqua: MeshInstance3D
var _mat_acqua: ShaderMaterial
var _fronte := FRONTE_MIN
var _papera: Node3D
var _papera_ferma := false
var _spinta := 0.0


func prepara(interni: Node3D, ambienti: Node3D, origine: Vector3) -> void:
	_interni = interni
	_strato = CanvasLayer.new()
	_strato.name = "TorsioneSchermo"
	_strato.layer = 0
	add_child(_strato)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://addons/grafica/interni/torsione.gdshader")
	r.material = _mat
	_strato.add_child(r)
	_strato.visible = false
	if velo:
		var pm := PlaneMesh.new()
		pm.size = Vector2(8.0, 2.60)
		pm.subdivide_width = 60
		pm.subdivide_depth = 20
		_mat_acqua = ShaderMaterial.new()
		_mat_acqua.shader = load("res://addons/grafica/interni/velo_acqua.gdshader")
		_mat_acqua.set_shader_parameter(&"rumore", load(KitInterni.SHT + "rumore.png"))
		_mat_acqua.set_shader_parameter(&"origine", origine)
		pm.material = _mat_acqua
		_acqua = MeshInstance3D.new()
		_acqua.name = "VeloAcqua"
		_acqua.mesh = pm
		_acqua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_acqua.custom_aabb = AABB(Vector3(-4, -0.05, -1.3), Vector3(8, 0.15, 2.6))
		interni.add_child(_acqua)
		_acqua.position = Vector3(4.0, 0.0, -1.3)
	var base := ambienti.find_child("paperella", true, false) as Node3D
	if base:
		_papera = base.duplicate() as Node3D
		_papera.name = "PaperellaVelo"
		_papera.visible = false
		interni.add_child(_papera)
		_papera.position = Vector3(0.6, base.position.y, -1.5)
	add_to_group(&"persist")


func _process(delta: float) -> void:
	if _interni == null:
		return
	_riposo = maxf(0.0, _riposo - delta)
	var p := GameState.player
	var q := _interni.to_local(p.global_position) if p else Vector3(99, 0, 0)
	var nel_corridoio := q.x > -0.3 and q.x < 22.5 and q.z > -2.9 and q.z < 0.4
	if _acqua:
		_acqua.visible = nel_corridoio or absf(q.z + 3.0) < 4.0
	if torsione and bool(Grafica.valore("oscillazione_camera")) and _t < 0.0 and _riposo <= 0.0 and nel_corridoio and p.input_enabled and _guarda_il_fondo(p, q):
		comincia()
	if _t >= 0.0 or not is_nan(fase_ferma):
		_t = maxf(_t, 0.0) + delta
		var f := _t / DURATA if is_nan(fase_ferma) else fase_ferma
		_torci(p, f)
		if f >= 1.0 and is_nan(fase_ferma):
			_t = -1.0
			_riposo = PAUSA
			_strato.visible = false
	_onda(delta)


func _guarda_il_fondo(p: Player, q: Vector3) -> bool:
	if fatte > 0:
		# le altre volte solo coi colpi di mare grossi, e più deboli
		if absf(RollioInterni.angolo()) < 2.4:
			return false
	return q.x > 8.0 and p.get_aim_direction().x < -0.965


func comincia() -> void:
	fatte += 1
	_t = 0.0
	Audio.suona(&"nave_gemito", _interni.to_global(Vector3(2.0, 1.6, -1.3)), 2.0 if fatte == 1 else -4.0, 0.82)
	if fatte == 1:
		_spinta = 1.0
		if _papera:
			_papera.visible = true
	torto.emit()


## Il fondo gira da una parte, passa oltre, torna. [param f] da 0 a 1.
func _torci(p: Player, f: float) -> void:
	if p == null or p.camera == null:
		return
	var cam := p.camera
	var vp := cam.get_viewport().get_visible_rect().size
	var fuga_m := cam.global_position + _interni.global_basis * Vector3(-60.0, 0, 0)
	if cam.is_position_behind(fuga_m):
		_strato.visible = false
		return
	_strato.visible = true
	var onda := sin(f * TAU * 1.12) * sin(PI * clampf(f, 0.0, 1.0)) * (1.0 if fatte <= 1 else 0.45) * 1.35
	var s := cam.unproject_position(fuga_m)
	_mat.set_shader_parameter(&"fuga", s / vp)
	_mat.set_shader_parameter(&"focale", vp.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5))
	_mat.set_shader_parameter(&"giro", deg_to_rad(GRADI) * onda)
	_mat.set_shader_parameter(&"scivola", Vector2(PALMO * onda, -0.08 * absf(onda)))
	_mat.set_shader_parameter(&"fondo", clampf(_interni.to_local(cam.global_position).x, 8.0, 16.0))


func _onda(delta: float) -> void:
	if _acqua == null:
		return
	# la nave pende verso est: l'acqua viene avanti da sotto la porta
	var g := RollioInterni.angolo()
	_spinta = move_toward(_spinta, 0.0, delta / 9.0)
	var mira := lerpf(FRONTE_MIN, FRONTE_MAX, clampf(maxf((g + 0.6) / 3.4, _spinta * 1.15), 0.0, 1.0))
	var prima := _fronte
	_fronte = lerpf(_fronte, mira, 1.0 - exp(-delta * (0.75 if mira > _fronte else 0.5)))
	var viva := clampf(absf(_fronte - prima) / maxf(delta, 0.001) / 1.2, 0.0, 1.0)
	_mat_acqua.set_shader_parameter(&"fronte", _fronte)
	_mat_acqua.set_shader_parameter(&"alto", minf(ALTO_MAX, 0.016 + 0.0065 * _fronte))
	_mat_acqua.set_shader_parameter(&"viva", viva)
	if _papera and _papera.visible and not _papera_ferma:
		# galleggia sull'orlo finché l'acqua viene avanti; quando si ritira resta lì
		if _fronte - 0.45 > _papera.position.x:
			_papera.position.x = _fronte - 0.45
			_papera.rotation.y += delta * 0.8
		elif mira < _fronte - 0.6 and _papera.position.x > 4.0:
			_papera_ferma = true


func save_state() -> Dictionary:
	return {"fatte": fatte, "papera": _papera.position.x if _papera and _papera.visible else -1.0}


func load_state(d: Dictionary) -> void:
	fatte = int(d.get("fatte", 0))
	var x := float(d.get("papera", -1.0))
	if _papera and x > 0.0:
		_papera.visible = true
		_papera.position.x = x
		_papera_ferma = true
