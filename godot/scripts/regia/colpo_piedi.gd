class_name ColpoPiedi
extends Colpo
## Colpo 8, «Sei paia di piedi». La tessera è verde, la serranda sale piano. A venti centimetri: dall'altra parte sei paia di
## piedi piccoli, bagnati, in fila, le punte verso di te. A sessanta si inceppa. Un secondo. Si girano tutti insieme. La
## serranda scivola giù con un colpo; quando riparte non c'è nessuno, solo sei file di impronte che se ne vanno.
## La serranda (dei tecnici) si apre come sempre: qui se ne guida il primo pezzo.

const BAMBINI := ["res://scenes/creature/bambino_cubo.tscn", "res://scenes/creature/bambino_agnello.tscn"]
## Chi sta dove, da sinistra: i due modelli che ci sono, mai due agnellini vicini.
const FILA := [0, 0, 1, 0, 1, 0]
const PIEDE := ["res://assets/storia_disegni/impronta_sx.png", "res://assets/storia_disegni/impronta_dx.png"]
const PIEDE_ORM := ["res://assets/storia_disegni/impronta_sx_orm.png", "res://assets/storia_disegni/impronta_dx_orm.png"]
const SALE := 0.18           # m/s
const INCEPPA := 0.60        # m

var serranda: PoweredDoor
var _fila: Array[Node3D] = []
var _luce: OmniLight3D
var _orme: Array[Decal] = []
var _preparata := false


func prepara() -> void:
	acceso = serranda != null


func _process(_delta: float) -> void:
	if not acceso or serranda == null or in_corso or fatto():
		return
	var g := giocatore()
	if g == null or not Regista.attivo:
		return
	var d := g.global_position.distance_to(serranda.global_position)
	if not _preparata and d < 14.0 and GameState.luci == GameState.Luci.BLACKOUT and serranda.open_amount <= 0.0:
		_metti_in_fila()
	if d < 7.0 and serranda.open_amount <= 0.0:
		annuncia()
	if serranda.open_amount > 0.0 and serranda.open_amount < 0.12:
		if _preparata and tenta():
			return
		saltato = true


func pronta() -> bool:
	return _preparata


## Prima, a serranda chiusa: i sei, la luce fredda dietro di loro, le impronte.
func _metti_in_fila() -> void:
	_preparata = true
	global_transform = serranda.global_transform
	for i in FILA.size():
		var b := (load(BAMBINI[FILA[i]]) as PackedScene).instantiate() as Node3D
		b.set(&"segue_con_la_testa", false)
		b.set(&"gira_il_corpo", false)
		b.set(&"occhio_segue", false)
		add_child(b)
		b.position = Vector3(-0.86 + i * 0.345, 0.0, -0.58 - 0.05 * (i % 2))
		# (il davanti del bambino è +Z, verso il magazzino: le punte verso di te; nessuno perfettamente dritto)
		b.rotation.y = Regista.caso(&"piedi_%d" % i).randf_range(-0.16, 0.16)
		_fila.append(b)
	_luce = OmniLight3D.new()
	_luce.position = Vector3(0.3, 0.35, -2.3)
	_luce.light_color = Color(0.55, 0.72, 0.95)
	_luce.light_energy = 0.9
	_luce.omni_range = 3.6
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)
	var g := RandomNumberGenerator.new()
	g.seed = 8
	for i in FILA.size():
		var verso := Vector3(0, 0, -1).rotated(Vector3.UP, lerpf(1.15, -1.15, i / 5.0))
		var da := Vector3(-0.86 + i * 0.345, 0.0, -0.58)
		for k in 6:
			var s := k % 2
			var d := Decal.new()
			d.texture_albedo = load(PIEDE[s])
			d.texture_orm = load(PIEDE_ORM[s])
			d.size = Vector3(0.085, 0.10, 0.19)
			d.modulate = Color(0.012, 0.015, 0.02, 0.95 - k * 0.11)
			d.visible = false
			add_child(d)
			var lato := verso.cross(Vector3.UP).normalized()
			d.position = da + verso * (0.12 + k * 0.30) + lato * (-0.055 if s == 0 else 0.055)
			d.basis = Basis.looking_at(verso, Vector3.UP).rotated(Vector3.UP, g.randf_range(-0.1, 0.1))
			_orme.append(d)


func _apri_a(altezza: float) -> void:
	var tutto := maxf(serranda.open_offset.y, 0.1)
	var k := clampf(altezza / tutto, 0.0, 1.0)
	# (la porta ammorbidisce da sé: si cerca il valore che dà questa altezza)
	var a := 0.0
	var b := 1.0
	for i in 18:
		var m := (a + b) * 0.5
		if m * m * (3.0 - 2.0 * m) < k:
			a = m
		else:
			b = m
	serranda.open_amount = b
	var p := serranda.get(&"_panel") as Node3D
	if p:
		p.position = Vector3(0, serranda.size.y * 0.5, 0) + serranda.open_offset * k
	if serranda.has_method(&"_aggiorna_modello"):
		serranda.call(&"_aggiorna_modello")


func parte() -> void:
	if not _preparata:
		_metti_in_fila()
	serranda.set_physics_process(false)
	_lancia(Corpo.Lancia.UNA_MANO)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(_apri_a, 0.03, INCEPPA, INCEPPA / SALE)
	t.tween_callback(func(): Audio.suona(&"porta_chiusa", serranda, -8.0, 0.8))
	t.tween_interval(0.95)
	t.tween_callback(_si_girano)
	t.tween_interval(0.85)
	t.tween_method(_apri_a, INCEPPA, 0.03, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		Audio.suona(&"porta_chiusa", serranda, 2.0, 0.7)
		_via())
	t.tween_interval(0.9)
	t.tween_callback(_riparte)
	_tw = t


var _tw: Tween


## Tutti insieme, sullo stesso piede.
func _si_girano() -> void:
	for i in _fila.size():
		var b := _fila[i]
		create_tween().tween_property(b, ^"rotation:y", b.rotation.y + PI * (1.0 if i % 2 == 0 else -1.0), 0.42).set_trans(Tween.TRANS_SINE)
	for i in 3:
		Audio.suona(&"bagnato_a_terra", to_global(Vector3(-0.6 + i * 0.6, 0.0, -0.6)), 4.0)


## A serranda giù: nessuno.
func _via() -> void:
	for b in _fila:
		b.queue_free()
	_fila.clear()
	for d in _orme:
		d.visible = true
	create_tween().tween_property(_luce, ^"light_energy", 0.0, 6.0)


## La lancia si abbassa da sola: davanti ai piedi non ci deve stare niente.
func _lancia(come: int) -> void:
	var g := giocatore()
	var corpo := Corpo.di(g) if g else null
	if corpo:
		corpo.lancia(come)


func _riparte() -> void:
	_lancia(Corpo.Lancia.AUTO)
	serranda.set_physics_process(true)
	fine()


func pulisci() -> void:
	if _tw:
		_tw.kill()
	for b in _fila:
		b.queue_free()
	_fila.clear()
	_lancia(Corpo.Lancia.AUTO)
	if is_instance_valid(serranda):
		serranda.set_physics_process(true)


func scena_di_prova(g: Player) -> void:
	_metti_in_fila()
	g.teleport(serranda.to_global(Vector3(0.0, 0.05, 2.4)), serranda.global_rotation.y)
	g.set_look(serranda.global_rotation.y, deg_to_rad(-22.0))
