class_name PresaInOmbra
extends Node
## La presa nella fossa: niente fauce. Le braccia arrivano da dietro e ti sollevano col viso verso il telo; il faro si
## riaccende, e sul telo vedi la tua ombra con gli stivali per aria e la sua che la avvolge. Diventano una cosa sola,
## mentre ti si chiudono gli occhi. Poi è «ti rimette a posto» come dappertutto (DeathSequence, presa dolce: niente urlo,
## la ninna nanna, il cerotto). 2,4 s la prima volta, poi 1,1.
## La camera la muove RegiaCamera (nessun altro ci scrive).

const INTERA := 2.4
const BREVE := 1.1
const NOME := &"presa_in_ombra"

var regola: OmbraEsca
var _t := -1.0
var _dura := INTERA
var _da := Transform3D.IDENTITY
var _x := 0.0
var _fatta := false


func _ready() -> void:
	set_process(false)


func in_corso() -> bool:
	return _t >= 0.0 and not _fatta


func comincia() -> void:
	var p := GameState.player
	if in_corso() or p == null or not is_instance_valid(p):
		return
	_t = 0.0
	_fatta = false
	_dura = BREVE if GameState.morti_al_checkpoint >= 1 and GameState._morti_dove == _dove() else INTERA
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


func _dove() -> String:
	return "%s|%s" % [GameState.snapshot.get("scene", GameState._scene_path()), GameState.snapshot.get("checkpoint", "")]


func _process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		_smetti()
		return
	_t += delta
	var u := minf(_t / _dura, 1.0)
	var su := smoothstep(0.04, 0.48, u)
	# la tua ombra coi piedi per aria, la sua che le si chiude intorno
	regola.corpo.solleva = 0.95 * su
	regola.lei.sposta((clampf(_x, -5.0, 5.5) - 1.5 * (1.0 - smoothstep(0.35, 0.85, u))) / LeiOmbra.ingrandisce())
	regola.faro.punta(p.global_position + Vector3(0, 1.3 + 0.9 * su, 0))
	var telo := regola.teatro.to_global(Vector3(_x, 2.0 + 0.8 * su, TeatroOmbre.TELO_Z))
	# (ti cullano: un dondolio largo, mai un tremito)
	var pos := _da.origin + Vector3(0.05 * sin(_t * 1.6), 0.75 * su, 0.25 * su)
	var guarda := Transform3D(Basis.looking_at(telo - pos, Vector3.UP), pos)
	RegiaCamera.scena(NOME, _da.interpolate_with(guarda, smoothstep(0.0, 0.36, u)), 0.0, 0.12)
	if u >= 1.0 and not _fatta:
		_fatta = true
		_prende()
	if _t > _dura + 6.0:
		_smetti()


## Il conto è quello di tutte le prese, ma qui è sempre la presa dolce (la terza di fila, per DeathSequence).
func _prende() -> void:
	var vere := GameState.morti_al_checkpoint if GameState._morti_dove == _dove() else 0
	GameState._morti_dove = _dove()
	GameState.morti_al_checkpoint = maxi(vere, 2)
	GameState.kill_player(&"medusa")
	GameState.morti_al_checkpoint = vere + 1


func _smetti() -> void:
	_t = -1.0
	_fatta = false
	set_process(false)
	RegiaCamera.lascia(NOME, 0.0)
	if is_instance_valid(regola) and regola.corpo:
		regola.corpo.solleva = 0.0
		regola.lei.altezza_fissa = NAN
