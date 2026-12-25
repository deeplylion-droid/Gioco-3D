class_name SogliaApertura
extends Node
## La prima volta che si entra nella sala: il lampo da nord, il silenzio, poi la traversata, una volta per partita.
## I tempi sono nel copione ([CopioneApertura], atti SOGLIA, TRAVERSATA, DOPO); qui solo chi fa che cosa. Non si toglie mai
## un comando: chi cammina, cammina. La monta la sala con [code]SogliaApertura.monta(self)[/code].
## Ritorno: Traversata.traversata = 0 (niente), 1 (solo il mare), 2 (tutto).

## Dentro la sala, oltre la saracinesca.
const DENTRO := AABB(Vector3(-19.5, -4.0, -23.5), Vector3(39.0, 12.0, 43.0))
## Dove si aspetta ancora che guardi in su, dopo l'ora scritta nel copione (s).
const ASPETTA_LO_SGUARDO := 6.0

var sala: Node3D
var traversata: Traversata
var copione: CopioneApertura
var fatta := false
var _attesa := -1.0


static func monta(livello: Node3D) -> SogliaApertura:
	var n := SogliaApertura.new()
	n.name = "SogliaApertura"
	n.sala = livello
	livello.add_child(n)
	return n


func _ready() -> void:
	add_to_group(&"persist")
	copione = CopioneApertura.new()
	add_child(copione)
	copione.su(&"lampo_nord", _lampo)
	# il mare sulle orecchie: l'ambiente tace finché la cupola è coperta (il suono della scena è un file solo)
	copione.su(&"colpo", func(): Audio.silenzio(15.5, -30.0))
	copione.su(&"traversata", func(): _attesa = 0.0)
	set_physics_process(not Game.is_automated())


func save_state() -> Dictionary:
	return {"fatta": fatta}


func load_state(d: Dictionary) -> void:
	fatta = bool(d.get("fatta", false))


func _physics_process(delta: float) -> void:
	if fatta or Traversata.traversata == 0:
		set_physics_process(false)
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not p.input_enabled:
		return
	var dentro := DENTRO.has_point(p.global_position)
	if copione.atto == &"" and _attesa < 0.0:
		# solo entrando dagli spogliatoi, all'inizio: da un checkpoint più avanti la scena è già passata
		if dentro and p.global_position.z > 15.5 and GameState.luci == GameState.Luci.PRIMA_DEL_RISVEGLIO:
			_prepara()
			copione.avvia(CopioneApertura.SOGLIA)
		return
	if _attesa >= 0.0:
		_attesa += delta
		if not dentro:
			return
		var su := Vista.guarda(Vector3(0.0, 14.0, -5.0), 45.0)
		if su or _attesa > ASPETTA_LO_SGUARDO:
			parti()


## Gli shader e le luci della traversata pronti prima, lontano dal momento.
func _prepara() -> void:
	if traversata:
		return
	traversata = Traversata.new()
	traversata.name = "Traversata"
	sala.add_child(traversata)
	traversata.bambola = sala.get_node_or_null(^"Vasca/Medusa") as Node3D
	traversata.prepara(sala.get_node(^"Sala") as Node3D, sala.get_viewport().find_world_3d().environment)
	traversata.finita.connect(_dopo)
	traversata.riscalda()


## Fa partire la traversata adesso (anche da F9 e dai test).
func parti() -> void:
	if fatta:
		return
	_prepara()
	fatta = true
	_attesa = -1.0
	set_physics_process(false)
	Regista.copione(&"traversata", true)
	Nave.grande_onda(-1)
	traversata.avvia()
	copione.avvia(CopioneApertura.TRAVERSATA)


func _dopo() -> void:
	Regista.copione(&"traversata", false)
	Regista.fatto(&"traversata", 3)
	Regista.meraviglia(&"traversata")
	copione.avvia(CopioneApertura.DOPO)
	traversata.queue_free.call_deferred()
	traversata = null


func _lampo() -> void:
	for l in get_tree().get_nodes_in_group(&"look_sala"):
		if l is LookSala and (l as LookSala).tempesta:
			(l as LookSala).tempesta.lampo_ora(1.4, 0.4, PI)
