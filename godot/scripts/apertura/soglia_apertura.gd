class_name SogliaApertura
extends Node
## La traversata, una volta per partita: comincia quando finiscono i tredici secondi di [SogliaSala] (la porta, il lampo da nord,
## i neon, il lampione, il silenzio: sono suoi). I tempi sono nel copione ([CopioneApertura]); qui solo chi fa che cosa. Non si toglie mai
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
var _lucine: Node3D
## Secondi da quando può partire; -9: aspetta la fine della soglia.
var _attesa := -9.0


static func monta(livello: Node3D) -> SogliaApertura:
	var n := SogliaApertura.new()
	n.name = "SogliaApertura"
	n.sala = livello
	livello.add_child(n)
	return n


func _ready() -> void:
	add_to_group(&"persist")
	if not Game.is_automated():
		GameState.player_died.connect(func(_causa) -> void: SecondaVolta.preso())
	copione = CopioneApertura.new()
	add_child(copione)
	# il mare sulle orecchie: l'ambiente tace finché la cupola è coperta (il suono della scena è un file solo)
	copione.su(&"colpo", func():
		Audio.silenzio(15.5, -30.0)
		Nave.spinta(5.5, 2.4)
		Nave.colpo.emit(1.0)
		RegiaCamera.colpo(Vector3(-0.3, -1.0, 0.0), 1.2, 2.0))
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
	if traversata == null:
		if dentro and p.global_position.z > 12.0 and GameState.luci == GameState.Luci.PRIMA_DEL_RISVEGLIO:
			_prepara()
			var soglia := sala.get_node_or_null(^"Gioco/SogliaSala") as SogliaSala
			if soglia and soglia.attiva and not soglia.fatta:
				soglia.tempo.connect(func(cosa: StringName) -> void:
					if cosa == &"fine":
						_attesa = 0.0)
			else:
				_attesa = -4.0      # (la soglia è già passata, ripartendo da un checkpoint: quattro secondi e arriva)
		return
	if _attesa < 0.0 and _attesa > -5.0 and _attesa != -9.0:
		_attesa += delta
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
	# le quindici lucine della piscina le porta il mare: prima non ci sono
	_lucine = sala.find_child("Medusine", true, false) as Node3D
	if _lucine:
		_lucine.visible = false
	traversata.spenta.connect(func() -> void:
		traversata.queue_free()
		traversata = null)
	traversata.riscalda()


## Fa partire la traversata adesso (anche da F9 e dai test).
func parti() -> void:
	if fatta:
		return
	_prepara()
	fatta = true
	_attesa = -9.0
	set_physics_process(false)
	Regista.copione(&"traversata", true)
	_tieni(true)
	# la nave pende e non torna; al colpo si raddrizza di schianto (la grande onda di Nave è spenta: Nave.onde_grandi)
	Nave.spinta(-4.5, 4.4)
	traversata.avvia()
	copione.avvia(CopioneApertura.TRAVERSATA)


func _dopo() -> void:
	Regista.copione(&"traversata", false)
	Regista.fatto(&"traversata", 3)
	Regista.meraviglia(&"traversata")
	_tieni(false)
	if is_instance_valid(_lucine):
		_lucine.visible = true
	copione.avvia(CopioneApertura.DOPO)
	if Traversata.traversata >= 2:
		Traversata.impronte(sala)


## Niente lampi a caso e niente respiro della cupola mentre il vetro è del mare.
func _tieni(si: bool) -> void:
	for l in get_tree().get_nodes_in_group(&"look_sala"):
		if l is LookSala and (l as LookSala).tempesta:
			(l as LookSala).tempesta.automatica = not si
	var c := sala.get_node_or_null(^"Gioco/Campana")
	if c:
		c.set(&"tenuta", si)
