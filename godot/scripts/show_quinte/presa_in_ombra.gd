class_name PresaInOmbra
extends Node
## Morire nella fossa: niente fauce. Le braccia arrivano da dietro e ti sollevano col viso verso il telo; il faro si
## riaccende, e sul telo vedi la tua ombra con gli stivali per aria e la sua che la avvolge. Diventano una cosa sola. Poi
## due colpetti in testa, al buio, e ricominci dal segno. 3,2 s la prima volta, poi 1,1.
## Quando jilly-mente avrà la scena comune (morte_lei.gd), questa diventa un suo modo.

const INTERA := 3.2
const BREVE := 1.1

var regola: OmbraEsca
var _t := -1.0
var _dura := INTERA
var _da := Transform3D.IDENTITY
var _nero: ColorRect
var _x := 0.0


func _ready() -> void:
	process_priority = 1000
	set_process(false)
	var c := CanvasLayer.new()
	c.layer = 89
	add_child(c)
	_nero = ColorRect.new()
	_nero.color = Color(0, 0, 0, 0)
	_nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_nero)


func in_corso() -> bool:
	return _t >= 0.0


func comincia() -> void:
	var p := GameState.player
	if in_corso() or p == null or not is_instance_valid(p):
		return
	_t = 0.0
	var dove := "%s|%s" % [GameState.snapshot.get("scene", GameState._scene_path()), GameState.snapshot.get("checkpoint", "")]
	_dura = BREVE if GameState._morti_dove == dove and GameState.morti_al_checkpoint >= 1 else INTERA
	p.input_enabled = false
	_da = p.camera.global_transform
	_x = regola.x_ombra(p.global_position)
	regola.faro.punta(p.global_position + Vector3(0, 1.8, 0), true)
	regola.faro.accendi()
	regola.lei.vieni((clampf(_x, -5.0, 5.5) - 1.5) / LeiOmbra.ingrandisce(), 0.25 if _dura < 2.0 else 0.6)
	regola.lei.anima("abbraccio", 0.1)
	regola.lei.altezza_fissa = -1.25
	Audio.suona(&"atterraggio_acqua", p.global_position, -6.0, 0.7)
	set_process(true)


func _process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		set_process(false)
		return
	_t += delta
	var u := _t / _dura
	var su := smoothstep(0.04, 0.42, u)
	# la tua ombra coi piedi per aria
	regola.corpo.solleva = 0.95 * su
	regola.lei.sposta((clampf(_x, -5.0, 5.5) - 1.5 * (1.0 - smoothstep(0.35, 0.72, u))) / LeiOmbra.ingrandisce())
	regola.faro.punta(p.global_position + Vector3(0, 1.3 + 0.9 * su, 0))
	var telo := regola.teatro.to_global(Vector3(_x, 2.0 + 0.8 * su, TeatroOmbre.TELO_Z))
	var pos := _da.origin + Vector3(0, 0.75 * su, 0.25 * su) + Vector3(0.03 * sin(_t * 1.9), 0.02 * sin(_t * 2.7), 0.0)
	var guarda := Transform3D(Basis.looking_at(telo - pos, Vector3.UP), pos)
	p.camera.global_transform = _da.interpolate_with(guarda, smoothstep(0.0, 0.30, u))
	_nero.color.a = smoothstep(0.80, 0.97, u)
	if u >= 1.0:
		set_process(false)
		_t = -1.0
		regola.corpo.solleva = 0.0
		regola.lei.altezza_fissa = NAN
		regola.faro.spegni(false)
		SuoniShow.suona(regola, "grancassa", p.global_position + Vector3.UP, -10.0, 1.6)
		GameState.kill_player(&"ombra")
		# (la scena c'è già stata: nero subito, e niente urlo)
		var s := GameState._death_sequence
		if s and is_instance_valid(s):
			s.call_deferred(&"skip")
		var st: Variant = Audio.get(&"_stinger")
		if st is AudioStreamPlayer:
			(st as AudioStreamPlayer).stop()
