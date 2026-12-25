class_name ContaTorre
extends Node
## La conta (torre_inseguimento.md, intervento 8). L'occhio si è appena staccato dall'oblò. Silenzio. Poi un colpo sullo
## scafo, lassù, e si spegne un piano di luci. Un altro, più giù. Dieci colpi, e il buio scende verso di te: sta contando,
## come a nascondino. Al nono restano la bocca del tubo e il pozzo; al decimo solo il pozzo. Se sei ancora lì, arriva.
## Figlia di SalaTorre ([member SalaTorre.conta]); imboccato il tubo, la conta finisce e il gioco è acchiapparella.

signal colpo(n: int)
signal finita

const COLPI := 10
const ALTO := 14.0
const BASSO := -18.0
## Il primo intervallo e l'ultimo (s): accelera piano.
const INTERVALLO := Vector2(1.25, 0.95)
## Quanto aspetta dopo che lei si è staccata dall'oblò, e quanto al fondo se il giocatore non l'ha mai guardata.
const SILENZIO := 1.6
const SENZA_OCCHIO := 14.0
## Dopo il decimo: l'avviso intero (il rosa che sale nella vasca del fondo).
const AVVISO := 3.5

var torre: Node3D
var n := 0
var in_corso := false
var _t := 0.0
var _al_fondo := 0.0
var _luci: Array[Dictionary] = []
var _rosa: OmniLight3D
var _chiusa := false


## Lei si è staccata dall'oblò: tocca a te scappare.
func comincia() -> void:
	if in_corso or _chiusa:
		return
	in_corso = true
	_t = SILENZIO
	n = 0
	_raccogli()


## Il giocatore è nel tubo.
func chiudi() -> void:
	_chiusa = true
	in_corso = false
	if _rosa:
		_rosa.light_energy = 0.0


## Le luci della torre col loro piano (1 in cima, 9 in fondo; 10: la bocca del tubo). Il rosa del pozzo non si tocca.
func _raccogli() -> void:
	_luci.clear()
	for l: Light3D in torre.get_node(^"Luci").find_children("*", "Light3D", true, false):
		_luci.append({"luce": l, "piano": piano_di(l.global_position.y - torre.global_position.y)})
	# i vetri accesi delle lampade si spengono con le loro luci
	for m: MeshInstance3D in torre.get_node(^"Luci").find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override if m.material_override else (m.mesh.surface_get_material(0) if m.mesh and m.mesh.get_surface_count() > 0 else null)
		if mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
			_luci.append({"mesh": m, "piano": piano_di(m.global_position.y - torre.global_position.y)})


static func piano_di(y: float) -> int:
	return clampi(1 + int((ALTO - y) / ((ALTO - BASSO) / 9.0)), 1, 9)


func _physics_process(delta: float) -> void:
	var p := GameState.player
	if _chiusa or p == null or not is_instance_valid(p) or GameState.is_dying:
		return
	if not in_corso:
		_al_fondo = _al_fondo + delta if p.global_position.y < torre.global_position.y - 17.0 else 0.0
		if _al_fondo > SENZA_OCCHIO:
			comincia()
		return
	_t -= delta
	if n >= COLPI:
		if _rosa:
			_rosa.light_energy = 7.0 * smoothstep(AVVISO, 0.4, _t)
		if _t <= 0.0:
			in_corso = false
			_chiusa = true
			finita.emit()
		return
	if _t <= 0.0:
		n += 1
		_t = lerpf(INTERVALLO.x, INTERVALLO.y, float(n) / COLPI) if n < COLPI else AVVISO
		_batti()


func _batti() -> void:
	# il colpo scende con il buio, da sopra la testa fin dietro il muro
	var p := GameState.player
	var y := lerpf(ALTO, BASSO, float(n - 1) / (COLPI - 1))
	Audio.suona(&"nave_colpo_lontano", Vector3(torre.global_position.x + 40.0, torre.global_position.y + y, p.global_position.z), 3.0, 0.72)
	for d in _luci:
		if int(d["piano"]) == n:
			_spegni(d)
	if n == COLPI:
		_accendi_vasca()
	colpo.emit(n)


## Spenta in un attimo, come staccata dalla corrente (non visible: gli altri la possono riaccendere con le ripartenze).
func _spegni(d: Dictionary) -> void:
	if d.has("luce") and is_instance_valid(d["luce"]):
		var l: Light3D = d["luce"]
		var tw := l.create_tween()
		tw.tween_property(l, "light_energy", l.light_energy * 1.6, 0.04)
		tw.tween_property(l, "light_energy", 0.0, 0.10)
		tw.tween_callback(func(): l.visible = false)
	elif d.has("mesh") and is_instance_valid(d["mesh"]):
		(d["mesh"] as MeshInstance3D).visible = false


func _accendi_vasca() -> void:
	var v: Dictionary = torre.get("dati")["vasca_fondo"]
	var r: Array = v["rett"]
	_rosa = OmniLight3D.new()
	_rosa.light_color = Serpentone.ROSA
	_rosa.light_energy = 0.0
	_rosa.omni_range = 9.0
	_rosa.light_volumetric_fog_energy = 3.0
	_rosa.set_meta(&"risveglio_ignora", true)
	add_child(_rosa)
	_rosa.global_position = torre.global_transform * Vector3((r[0] + r[2]) / 2.0, float(v["acqua"]) + 0.25, -(r[1] + r[3]) / 2.0)
