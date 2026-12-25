class_name DepositoARichiesta
extends Node3D
## Il deposito dei premi si costruisce quando si esce dall'infermeria (ordine [constant DA]) e si toglie dopo la serranda: un
## passo per fotogramma, nascosto, poi disegnato una volta fuori vista. Apre i due vani nel muro ovest del magazzino (bocca
## dello scivolo e montacarichi) e tiene il furto (TesseraRubata), che c'è sempre. Lo mette RisalitaGioco.
## Per tornare com'era: RisalitaGioco.deposito_attivo = false.

const ZONA := &"deposito"
const DA := 140
const A := 169
## Dentro: la stanza, lo scivolo e il montacarichi.
const SOTTO := AABB(Vector3(-43.6, -9.6, 20.2), Vector3(25.4, 9.3, 10.4))
## Il magazzino, da cui si vedono la bocca e il montacarichi.
const MAGAZZINO := AABB(Vector3(-21.0, -0.3, 13.0), Vector3(9.5, 4.0, 32.0))

var tessera: TesseraRubata
var stanza: DepositoPremi
var scivolo: ScivoloPacchi
var montacarichi: Montacarichi
var argano: ArganoMontacarichi
var _radice: Node3D
var _costruendo := false
var _aperto_il_muro := false


func _ready() -> void:
	AttesaZone.non_pronta(ZONA)
	tessera = TesseraRubata.new()
	tessera.name = "Tessera"
	add_child(tessera)
	if Engine.has_meta(&"risalita_subito"):
		_costruisci(false)
	elif GameState.is_restoring():
		var pos: Array = (GameState.snapshot.get("player", {}) as Dictionary).get("position", [])
		if pos.size() == 3 and dentro(Vector3(pos[0], pos[1], pos[2])):
			_costruisci(false)
	_aggancia.call_deferred()


static func dentro(p: Vector3) -> bool:
	return SOTTO.has_point(p)


## Il giocatore è nel deposito, o ne è appena tornato con la tessera: le stanze di prima non servono più.
func stanze_di_prima_via(p: Vector3) -> bool:
	return dentro(p)


func lavori_in_corso() -> bool:
	return _costruendo


func _aggancia() -> void:
	if not _aperto_il_muro:
		_apri_il_muro()
	var l := _tecnici()
	if l:
		var let := l.get_node_or_null(^"Logica/LettoreTessera") as LettoreTessera
		if let:
			tessera.attacca(let)


func _tecnici() -> Node3D:
	# (la sala non è sempre la scena corrente: negli strumenti sta sotto un altro nodo)
	var n := get_parent()
	while n:
		var t := n.get_node_or_null(^"Tecnici") as Node3D
		if t:
			return t
		n = n.get_parent()
	return null


func _serve() -> bool:
	var o := int(GameState.snapshot.get("order", -1))
	# (un salvataggio della 0.7.0 ha 160 alla serranda: lì il lettore è già aperto)
	if tessera.lettore and tessera.lettore.aperto:
		return false
	# (nel magazzino con la tessera in tasca serve comunque, qualunque checkpoint abbia preso: se no il lettore non si apre)
	var p := GameState.player
	if p and is_instance_valid(p) and MAGAZZINO.has_point(p.global_position) and p.has_item(TesseraRubata.TESSERA):
		return true
	return o >= DA and o < A


func _process(_delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or Game.uscendo:
		return
	if not _aperto_il_muro:
		_apri_il_muro()
	if tessera.lettore == null:
		_aggancia()
	var pos := p.global_position
	if _radice == null:
		if _serve() or dentro(pos):
			_costruisci(true)
		return
	if _costruendo:
		return
	if not _serve() and not dentro(pos) and not MAGAZZINO.has_point(pos) and not Engine.has_meta(&"risalita_subito"):
		_togli()
		return
	var si := dentro(pos) or MAGAZZINO.has_point(pos)
	if _radice.visible != si:
		_radice.visible = si


func _costruisci(a_pezzi: bool) -> void:
	_costruendo = true
	_radice = Node3D.new()
	_radice.name = "Zona"
	_radice.visible = not a_pezzi
	GameState.in_costruzione(_radice)
	add_child(_radice)
	var r := _radice
	stanza = DepositoPremi.new()
	stanza.name = "Stanza"
	stanza.costruzione_a_pezzi = a_pezzi
	r.add_child(stanza)
	if a_pezzi:
		await stanza.costruisci_a_pezzi()
		if not _vivo(r):
			return
	scivolo = ScivoloPacchi.new()
	scivolo.name = "Scivolo"
	r.add_child(scivolo)
	if a_pezzi:
		await get_tree().process_frame
		if not _vivo(r):
			return
	montacarichi = Montacarichi.new()
	montacarichi.name = "Montacarichi"
	r.add_child(montacarichi)
	argano = ArganoMontacarichi.new()
	argano.name = "Argano"
	argano.montacarichi = montacarichi
	r.add_child(argano)
	argano.position = Vector3(-33.35, DepositoPremi.PIANO + 1.15, DepositoPremi.Z0)
	if a_pezzi:
		await RiscaldamentoShader.disegna_fuori_vista(r, get_viewport())
		if not _vivo(r):
			return
	GameState.ripristina(r)
	tessera.scivolo = scivolo
	tessera.entra(stanza)
	tessera._concilia()
	var c := ContaDeposito.monta(stanza, tessera)
	if c:
		c.argano = argano
		c.conta.cerca.connect(stanza.premi.tradisci)
	_costruendo = false
	AttesaZone.pronta(ZONA)


## (senza tipo: r può essere già stato liberato)
func _vivo(r: Variant) -> bool:
	return is_instance_valid(r) and r.is_inside_tree() and r == _radice


func _togli() -> void:
	GameState.parcheggia(_radice)
	tessera.esce()
	tessera.scivolo = null
	_radice.queue_free()
	_radice = null
	stanza = null
	scivolo = null
	montacarichi = null
	AttesaZone.non_pronta(ZONA)


# --- il muro del magazzino ---------------------------------------------------------------------------------

## I due vani nel muro ovest (coordinate di Tecnici: x = z del mondo - 1,36; y = quota + 9,05): nella mesh del raccordo e
## nella collisione. Via lo scaffale davanti a ognuno e quello che stava sulla strada.
const VANI := [[ScivoloPacchi.Z - ScivoloPacchi.LARGA * 0.5 - 1.36, 9.05, ScivoloPacchi.Z + ScivoloPacchi.LARGA * 0.5 - 1.36, 9.05 + ScivoloPacchi.ALTA],
		[20.75 - 1.36, 9.05, 22.25 - 1.36, 9.05 + 2.25]]
const VIA := ["scaffale_0_0", "scaffale_3_0", "ArredoRisalita/G_mag_4", "ArredoRisalita/G_mag_16", "mucchio_gonfiabili_2"]
const SPOSTA := {"ArredoRisalita/G_mag_0": 0.3, "ArredoRisalita/G_mag_1": 0.3, "ArredoRisalita/G_mag_2": 0.3, "ArredoRisalita/G_mag_3": 0.3}


func _apri_il_muro() -> void:
	var t := _tecnici()
	var racc := t.get_node_or_null(^"Ambienti/Raccordo") as Node3D if t else null
	if racc == null or not racc.is_inside_tree():
		return
	_aperto_il_muro = true
	var s := racc.get_node_or_null(^"RACCORDO_struttura") as MeshInstance3D
	if s:
		var nuova := TagliaMuro.taglia(s.mesh as ArrayMesh, VANI, 17.85, 18.35)
		for k in nuova.get_surface_count():
			nuova.surface_set_material(k, s.mesh.surface_get_material(k))
		s.mesh = nuova
	var corpo := StaticBody3D.new()
	corpo.name = "MuroMagazzinoCoiVani"
	racc.add_child(corpo)
	for nome in ["mag_muro_o_alto_col", "mag_muro_o_basso_col"]:
		var c := racc.get_node_or_null(nome)
		for f in c.find_children("*", "CollisionShape3D", true, false) if c else []:
			(f as CollisionShape3D).set_deferred(&"disabled", true)
	var x := 18.84
	for v in [VANI[1], VANI[0]]:
		_pezzo(corpo, x, v[0], 9.05, 12.45)
		_pezzo(corpo, v[0], v[2], v[3], 12.45)
		x = v[2]
	_pezzo(corpo, x, 29.14, 9.05, 12.45)
	for nome in VIA:
		_togli_oggetto(racc, racc.get_node_or_null(nome) as MeshInstance3D, 0.0)
	for nome in SPOSTA:
		_togli_oggetto(racc, racc.get_node_or_null(nome) as MeshInstance3D, SPOSTA[nome])


func _pezzo(corpo: StaticBody3D, a: float, b: float, y0: float, y1: float) -> void:
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(b - a, y1 - y0, 0.3)
	f.shape = s
	f.position = Vector3((a + b) * 0.5, (y0 + y1) * 0.5, 18.15)
	corpo.add_child(f)


## Un oggetto del magazzino spostato di [param dx] lungo il muro, o tolto (0), con la sua collisione.
func _togli_oggetto(racc: Node3D, m: MeshInstance3D, dx: float) -> void:
	if m == null:
		return
	var box := m.global_transform * m.get_aabb()
	var suoi := []
	for f: CollisionShape3D in racc.find_children("*", "CollisionShape3D", true, false):
		if f.shape == null or f.get_parent().name == &"MuroMagazzinoCoiVani":
			continue
		var a := f.global_transform * f.shape.get_debug_mesh().get_aabb()
		if a.size.length() < 3.5 and a.get_center().distance_to(box.get_center()) < 0.35 and box.grow(0.5).encloses(a):
			suoi.append(f)
	for f: CollisionShape3D in suoi:
		if is_zero_approx(dx):
			f.set_deferred(&"disabled", true)
		else:
			f.position.x += dx
	if is_zero_approx(dx):
		m.visible = false
		m.queue_free()
	else:
		m.position.x += dx
