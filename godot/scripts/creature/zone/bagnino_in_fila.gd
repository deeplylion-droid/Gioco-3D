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
const DI_LATO := 0.95

## La transenna caduta alla sua destra: l'ha scostata lui passando. Sta dritta lungo la fila, col bordo vicino a tanto dall'asse (m): di fianco a lui
## restano almeno 90 cm veri, dalla pelle al ferro (richiesta del direttore creativo; test_bagnino_in_fila).
const SCOSTATA := 1.72
## Le due transenne in piedi prima e dopo, sullo stesso lato: aperte a cerniera di tanto (gradi) attorno al loro capo lontano.
const APERTE := 20.0

static var attivo := true

## Dove stava lui, quando non c'è più, resta la sua sedia che dondola (richiesta del direttore creativo): si vede dal molo, voltandosi.
static var con_la_sedia := true

var squalo: SqualoDiSpalle
var sedia: SediaBagnino


static func posto() -> Transform3D:
	var da := Vector3(F.INGRESSO_X, 0, F.Z0 + 1.0)
	var dir := (Vector3(F.FINE_FILA.x, 0, F.FINE_FILA.z) - da).normalized()
	var lato := Vector3(-dir.z, 0, dir.x)
	return Transform3D(Basis.looking_at(dir, Vector3.UP, true), da + dir * LUNGO + lato * DI_LATO)


func _ready() -> void:
	if not attivo or RegiaBambini.bagnino_passato:
		return
	if not scosta():
		push_warning("BagninoInFila: le transenne attorno a lui non sono più dove erano")
	squalo = SqualoDiSpalle.new()
	squalo.name = "BagninoDiSpalle"
	squalo.transform = posto()
	add_child(squalo)
	squalo.andato.connect(_lascia_la_sedia)
	squalo.passato.connect(func() -> void: RegiaBambini.bagnino_passato = true)
	var fl := get_parent().get_node_or_null(^"FiumeLento")
	if fl:
		# (sei già sulla ciambella: qualunque strada tu abbia fatto, appena non lo vedi non c'è più)
		fl.connect(&"salito", func() -> void:
			RegiaBambini.bagnino_passato = true
			if is_instance_valid(squalo):
				squalo.congeda())


## (chiamata mentre non lo si guarda: compare fuori vista)
func _lascia_la_sedia() -> void:
	if con_la_sedia:
		sedia = SediaBagnino.new()
		sedia.name = "SediaBagnino"
		sedia.transform = posto()
		add_child(sedia)


## Si è fatto largo: scosta la transenna caduta alla sua destra e apre a cerniera le due in piedi, prima e dopo, con le loro collisioni. Vero se le ha
## trovate tutte e tre; se il fiume cambia e non ci sono, quelle che mancano restano com'erano.
func scosta() -> bool:
	var casa := get_parent() as Node3D
	var asse := posto()
	asse.origin += asse.basis.x * DI_LATO      # (l'asse della fila)
	var forme := casa.get_node_or_null(^"Collisioni")
	var fatti := 0
	for n: Node in casa.get_children() + (forme.get_children() if forme else []):
		var t := n as Node3D
		var forma := (t as CollisionShape3D).shape as BoxShape3D if t is CollisionShape3D else null
		if t == null or not (String(t.name).begins_with("transenna") or (forma and forma.size.is_equal_approx(Vector3(2.0, 1.2, 0.2)))):
			continue
		var l := asse.affine_inverse() * t.position
		var destra := -l.x
		if t.transform.basis.y.normalized().y < 0.2:
			if absf(l.z) > 1.5 or destra < 0.9 or destra > 2.4:
				continue
			# (coricata: il suo «su» diventa il «fuori» della fila; la quota da terra resta quella che aveva)
			var fuori := -asse.basis.x
			var lungo := asse.basis.z * signf(asse.basis.z.dot(t.transform.basis.x))
			var y := t.position.y
			t.transform = Transform3D(Basis(lungo, fuori, lungo.cross(fuori)), asse * Vector3(-(SCOSTATA + (0.6 if forma else 0.0)), 0.0, l.z))
			t.position.y = y
		else:
			if absf(l.z) < 1.0 or absf(l.z) > 2.9 or absf(destra - 0.85) > 0.15:
				continue
			var perno := asse * Vector3(l.x, l.y, l.z + signf(l.z))
			var giro := Basis(Vector3.UP, deg_to_rad(APERTE) * signf(l.z))
			t.transform = Transform3D(giro * t.transform.basis, perno + giro * (t.position - perno))
		fatti += 1
	return fatti == 6
