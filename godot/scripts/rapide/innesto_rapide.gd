class_name InnestoRapide
extends Node3D
## Mette le rapide nella sala principale: un nodo solo, nell'origine della sala. I file si caricano nel thread dal risveglio
## (GameState.luci BLACKOUT), la zona si costruisce a pezzi, AttesaZone &"rapide" dice quando è pronta (la porta di L1 la chiede), e
## si libera quando il giocatore è lontano dopo averla passata. Non tocca niente della sala: la porta in L1, quella in T e la paratia
## sulla rampa F2 le mette la squadra dei tecnici. Con [member attive] falso non succede niente (come prima della 0.8.0).

const SCENA := "res://scenes/rapide/rapide.tscn"
const RISORSE := ["res://assets/rapide/roccia_rapide.glb", "res://assets/rapide/corpo_rapide.glb", "res://assets/rapide/fenicottero.glb", "res://assets/rapide/alture.png",
	"res://assets/rapide/shader/tela_rapide.gdshader", "res://assets/rapide/shader/roccia_rapide.gdshader", "res://assets/rapide/shader/pozza_rapide.gdshader",
	"res://assets/rapide/shader/onda.gdshader", "res://assets/rapide/shader/gorgo.gdshader", "res://assets/rapide/shader/gomma_tesa.gdshader", "res://assets/rapide/shader/seta.gdshader",
	"res://assets/rapide/shader/fenicottero.gdshader", "res://assets/fiume_lento/palma_finta.glb", "res://assets/fiume_lento/totem_tiki.glb", "res://assets/fiume_lento/fiori.glb",
	"res://assets/fiume_lento/corallo.glb", "res://assets/fiume_lento/scimmia.glb", "res://assets/fiume_lento/pappagallo.glb", "res://assets/fiume_lento/tartaruga.glb",
	"res://assets/fiume_lento/capanna_tiki.glb", "res://assets/fiume_lento/liane.glb", "res://assets/fiume_lento/corrimano_bambu.glb", "res://assets/fiume_lento/griglia_scolo.glb",
	"res://assets/fiume_lento/pallone.glb", "res://assets/fiume_lento/mat_cemento.tres", "res://scenes/creature/bambino_agnello.tscn", SCENA]
## Oltre questa distanza dal volume della zona, dopo il giro, si libera (m).
const LONTANO := 14.0
const VOLUME := AABB(Vector3(9.4, -12.5, 41.0), Vector3(46.0, 17.0, 46.0))

@export var attive := true
var rapide: RapideGioco
var _chiesti := false
var _tenuti: Array[Resource] = []
var _passata := false


func _ready() -> void:
	AttesaZone.non_pronta(&"rapide")


func _process(_d: float) -> void:
	if not attive or _passata:
		return
	if rapide:
		var p := GameState.player
		if p and rapide.giro and rapide.giro.fase == GiroRapide.Fase.FATTO:
			var q := p.global_position
			if q.distance_to(q.clamp(VOLUME.position, VOLUME.end)) > LONTANO:
				_passata = true
				GameState.parcheggia(rapide)
				rapide.queue_free()
				rapide = null
		return
	if GameState.luci != GameState.Luci.BLACKOUT:
		return
	if not _chiesti:
		_chiesti = true
		for f in RISORSE:
			ResourceLoader.load_threaded_request(f)
		return
	for f in RISORSE:
		if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	for f in RISORSE:
		_tenuti.append(ResourceLoader.load_threaded_get(f))
	rapide = (load(SCENA) as PackedScene).instantiate() as RapideGioco
	rapide.name = "Rapide"
	rapide.a_pezzi = true
	rapide.position = PiantaRapide.ORIGINE
	add_child(rapide)
	await rapide.pronta
	GameState.ripristina(rapide)
	AttesaZone.pronta(&"rapide")
	_tenuti.clear()
