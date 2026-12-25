class_name BagninoInFila
extends Node3D
## Il bagnino in coda per il fiume, come uno del parco: di spalle, sul lato della corsia dove una transenna è caduta e ci si passa. Non fa niente
## (SqualoDiSpalle). Un minuto dopo è in acqua con te. Una volta a partita. Innesto nella zona «fiume» (coordinate del fiume).
## Per toglierlo: BagninoInFila.attivo = false, o --senza-innesti=40_bambini_squalo_in_fila.

const F := preload("res://scripts/risalita/fiume_gioco.gd")
## Quanto dentro la fila (m dall'ingresso) e quanto a destra dell'asse (m), dalla parte della transenna caduta: non tocca le transenne
## in nessun momento del respiro e a sinistra ci si passa andando dritti. In mezzo alla corsia (0,05) ci si scivolava accanto e si
## restava incastrati fra lui e la transenna dopo (tests/test_bagnino_in_fila.gd, tests/test_strada.gd).
const LUNGO := 11.7
const DI_LATO := 0.8

static var attivo := true

var squalo: SqualoDiSpalle


static func posto() -> Transform3D:
	var da := Vector3(F.INGRESSO_X, 0, F.Z0 + 1.0)
	var dir := (Vector3(F.FINE_FILA.x, 0, F.FINE_FILA.z) - da).normalized()
	var lato := Vector3(-dir.z, 0, dir.x)
	return Transform3D(Basis.looking_at(dir, Vector3.UP, true), da + dir * LUNGO + lato * DI_LATO)


func _ready() -> void:
	if not attivo or RegiaBambini.bagnino_passato:
		return
	squalo = SqualoDiSpalle.new()
	squalo.name = "BagninoDiSpalle"
	squalo.transform = posto()
	add_child(squalo)
	squalo.passato.connect(func() -> void: RegiaBambini.bagnino_passato = true)
	var fl := get_parent().get_node_or_null(^"FiumeLento")
	if fl:
		# (sei già sulla ciambella: qualunque strada tu abbia fatto, appena non lo vedi non c'è più)
		fl.connect(&"salito", func() -> void:
			RegiaBambini.bagnino_passato = true
			if is_instance_valid(squalo):
				squalo.congeda())
