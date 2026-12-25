class_name AffondoNero
extends Node
## Il nero in cui la sala entra in scena: per un fotogramma lungo (secondi, su un PC lento) il gioco è fermo e non si può
## disegnare niente. Il suono invece va avanti da solo: l'acqua si chiude sopra la testa e un cuore rallenta, da quando la
## schermata di caricamento comincia a scurirsi finché la sala si vede. Così è un nero voluto: stai affondando.

## Quello di audio; finché non arriva, il primo montaggio.
const SUONI := ["res://audio/interfaccia/affondo_nero.ogg", "res://audio/interfaccia/affondo.ogg"]
const CARICAMENTO := "res://scenes/ui/caricamento.tscn"
const SALA := "res://scenes/sala_principale.tscn"
const SFUMA := 1.4

static var acceso := true
var suona := false
var _p: AudioStreamPlayer
var _visto_caricamento := false
var _finisce := false


static func prepara(albero: SceneTree) -> AffondoNero:
	if not acceso:
		return null
	var a := albero.root.get_node_or_null(^"AffondoNero") as AffondoNero
	if a == null:
		a = AffondoNero.new()
		a.name = "AffondoNero"
		albero.root.add_child(a)
	return a


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_p = AudioStreamPlayer.new()
	_p.stream = load(SUONI[0] if ResourceLoader.exists(SUONI[0]) else SUONI[1])
	_p.bus = &"Effetti" if AudioServer.get_bus_index(&"Effetti") >= 0 else &"Master"
	add_child(_p)


func _process(_delta: float) -> void:
	var s := get_tree().current_scene
	var dove := s.scene_file_path if s else ""
	if dove == CARICAMENTO:
		_visto_caricamento = true
		# (il caricamento è finito: comincia a scurirsi)
		if not suona and int(s.get(&"fase")) == 1:
			suona = true
			_p.play()
	elif dove == SALA and not _finisce:
		# la prima volta che il nero si apre: il suono se ne va con lui
		if not Dissolvenza.presente(get_tree()) or Dissolvenza.di(get_tree()).opacita() < 0.9:
			_finisce = true
			var tw := create_tween()
			tw.tween_property(_p, ^"volume_db", -50.0, SFUMA)
			tw.tween_callback(queue_free)
	elif _visto_caricamento and dove.ends_with("menu_principale.tscn"):
		queue_free()
