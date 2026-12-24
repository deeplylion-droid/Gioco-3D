class_name OrdineSala
extends Node3D
## Ha riordinato (docs/visione/reparti/sala.md, interventi 6 e 8). Prima del blackout la sala è una festa finita male, con metà
## delle cartacce di un tempo; i fogli bianchi sono barchette di carta con la prua al mare, e una, arancione, va dalla parte
## opposta. Al blackout, quando sei di sotto, qualcuno mette in ordine: per terra nemmeno un foglio (una pila sola,
## pareggiata, con sopra una paperella perché non volino), la palma caduta in piedi, gli sdrai accatastati contro la porta
## da cui eri entrato e legati col cordone di velluto, con un fiocco. La piscina che avevi vuotato è piena fino all'orlo,
## e la flotta ci galleggia. Niente si muove mai con te davanti: succede tutto nel buio del blackout, dalla sala pompe.
## Indietro: [member attivo] e [member piena] falsi.

const PIENA := preload("res://assets/shaders/sala/piscina_piena.gdshader")
## Quello che è per terra: metà via da subito, tutto via dopo.
const CARTACCE := ["det_foglio_", "det_carta_accartocciata_", "det_piastrella_rotta_"]
## E dopo, anche questi.
const VETRI := ["det_vetri_rotti_", "det_mucchio_piastrelle_", "det_pannello_controsoffitto"]
## Gli sdrai del mucchio (quello di mezzo a est, il 22, resta al suo posto) e dove vanno: due cataste contro la porta.
const SDRAI := ["ogg_lettino_plastica_21", "ogg_lettino_plastica_23", "ogg_lettino_plastica_24",
		"ogg_lettino_plastica_25", "ogg_lettino_plastica_73", "ogg_lettino_plastica_74"]
const CATASTA := Vector3(0.0, 0.0, 18.85)
const CATASTA_LARGA := 0.53      # mezza distanza fra le due cataste (m)
const CATASTA_PASSO := 0.34      # ognuno coi piedi sul lettino di sotto (alto 34 cm)
## Sull'ultimo sdraio di destra, in cima: si vede da dove rientri.
const PILA := Vector3(-0.53, 1.02, 18.42)
const PALMA_DRITTA := Vector3(9.3, 0.0, -10.4)
## La piscina in pianta (x da -7 a 7, z da -13,2 a 5) e la quota dell'acqua: a filo dell'orlo.
const PISCINA := Rect2(-7.0, -13.2, 14.0, 18.2)
const PELO := -0.14
const RIVA := -12.65             # dove l'acqua finisce sulla spiaggia (z)
const RIVA_MURO := -11.85        # fin dove si entra coi piedi: la strada della spiaggia (z -12,75) resta libera
const BARCHE := 14

@export var attivo := true
@export var piena := true
@export var sala: NodePath = ^"../../Sala"
@export var cielo: NodePath = ^"../../CieloSala"
@export var campana: NodePath = ^"../Campana"
@export var polaroid: NodePath = ^"../../Polaroid/Polaroid05"

var fatto := false
var barche: Array[Node3D] = []
var acqua: MeshInstance3D
var _prima := {}            # nodo -> Transform3D
var _spenti: Array[Node3D] = []
var _nuovi: Node3D
var _t := 0.0


func _ready() -> void:
	if not attivo:
		return
	_dimezza()
	_flotta()
	GameState.luci_cambiate.connect(_su_luci)
	_su_luci.call_deferred(GameState.luci)


func _su_luci(f: GameState.Luci) -> void:
	if f == GameState.Luci.BLACKOUT and not fatto:
		riordina()
	elif f == GameState.Luci.PRIMA_DEL_RISVEGLIO and fatto:
		disfa()


func _dettagli(inizi: Array) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	var d := get_node_or_null(String(sala) + "/Dettagli")
	if d:
		for n in d.get_children():
			if n is GeometryInstance3D and inizi.any(func(i: String) -> bool: return String(n.name).begins_with(i)):
				out.append(n)
	return out


## Metà delle cartacce via già dal primo atto: ne resta una sì e una no.
func _dimezza() -> void:
	for g in _dettagli(CARTACCE):
		var mm := g as MultiMeshInstance3D
		if mm == null or not mm.has_meta(&"trasformazioni"):
			continue
		var tutte: Array = mm.get_meta(&"trasformazioni")
		var restano: Array[Transform3D] = []
		for i in range(0, tutte.size(), 2):
			restano.append(tutte[i])
		var nuovo := MultiMesh.new()
		nuovo.transform_format = MultiMesh.TRANSFORM_3D
		nuovo.mesh = mm.multimesh.mesh
		nuovo.instance_count = restano.size()
		for i in restano.size():
			nuovo.set_instance_transform(i, restano[i])
		mm.multimesh = nuovo
		mm.set_meta(&"trasformazioni", restano)


# --- La flotta ---------------------------------------------------------------------------------

## Le barchette di carta: stanno dove stavano dei fogli (posti già controllati), tutte con la prua a ovest, al mare; quella
## arancione, davanti alla porta, va dalla parte opposta.
func _flotta() -> void:
	var mesh := mesh_barca()
	var bianca := _carta(Color(0.80, 0.80, 0.76))
	var arancio := _carta(Color(1.0, 0.36, 0.05))
	var posti: Array[Vector3] = [Vector3(-1.75, 0.0, 15.6)]
	var fogli := _dettagli(["det_foglio_3", "det_foglio_1"])
	for g in fogli:
		for t: Transform3D in (g.get_meta(&"trasformazioni") if g.has_meta(&"trasformazioni") else []):
			var p := t.origin
			if absf(p.y) < 0.02 and posti.size() < BARCHE and posti.all(func(q: Vector3) -> bool: return q.distance_to(p) > 2.2):
				posti.append(p + Vector3(0.24, 0.0, 0.2))
	for i in posti.size():
		var b := MeshInstance3D.new()
		b.name = "barchetta_%d" % i
		b.mesh = mesh
		b.material_override = arancio if i == 0 else bianca
		b.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, PI if i == 0 else 0.0).scaled(Vector3.ONE * 1.6), Vector3(posti[i].x, 0.0, posti[i].z))
		barche.append(b)


static func _carta(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = c * 0.5
	return m


## La barchetta che tutti hanno piegato da piccoli: scafo a doppia punta e vela in mezzo. Prua verso -X, 38 cm.
static func mesh_barca() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prua := Vector3(-0.125, 0.085, 0.0)
	var poppa := Vector3(0.115, 0.078, 0.0)
	for l in [-1.0, 1.0]:
		var a := Vector3(-0.055, 0.0, 0.018 * l)      # la chiglia piatta
		var b := Vector3(0.055, 0.0, 0.018 * l)
		var c := Vector3(-0.018, 0.058, 0.043 * l)    # il bordo, che si allarga in mezzo
		var d := Vector3(0.022, 0.058, 0.043 * l)
		for tri in [[prua, a, c], [a, b, d], [a, d, c], [b, poppa, d]]:
			_tri(st, tri, l > 0.0)
		# la vela, piegata in due
		_tri(st, [Vector3(-0.056, 0.036, 0.004 * l), Vector3(0.056, 0.036, 0.004 * l), Vector3(0.0, 0.122, 0.0)], l > 0.0)
	_tri(st, [Vector3(-0.055, 0.0, -0.018), Vector3(0.055, 0.0, 0.018), Vector3(-0.055, 0.0, 0.018)], true)
	_tri(st, [Vector3(-0.055, 0.0, -0.018), Vector3(0.055, 0.0, -0.018), Vector3(0.055, 0.0, 0.018)], true)
	st.generate_normals()
	return st.commit()


static func _tri(st: SurfaceTool, t: Array, gira: bool) -> void:
	for i in ([0, 2, 1] if gira else [0, 1, 2]):
		st.add_vertex(t[i])


# --- L'ordine ----------------------------------------------------------------------------------

## Tutto in ordine, in una volta. Si può disfare ([method disfa]: si riparte da prima del blackout).
func riordina() -> void:
	var s := get_node_or_null(sala)
	if fatto or s == null:
		return
	fatto = true
	_nuovi = Node3D.new()
	_nuovi.name = "Riordinato"
	add_child(_nuovi)
	for g in _dettagli(CARTACCE + VETRI):
		if g.visible:
			g.visible = false
			_spenti.append(g)
	_accatasta(s)
	_pila(s)
	var c := get_node_or_null(cielo) as CieloSala
	if c and c.palma_caduta:
		_sposta(c.palma_caduta, Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * CieloSala.PALMA_SCALA), PALMA_DRITTA))
	if piena:
		_riempi()


func _sposta(n: Node3D, dove: Transform3D) -> void:
	if not _prima.has(n):
		_prima[n] = n.global_transform
	n.global_transform = dove


func _accatasta(s: Node) -> void:
	var alti := [0, 0]
	for i in SDRAI.size():
		var n := s.find_child(SDRAI[i], true, false) as Node3D
		if n == null:
			continue
		var q := i % 2
		var piano: int = alti[q]
		alti[q] += 1
		# lo schienale contro la porta, i piedi verso la sala; ognuno infilato in quello sotto, mai perfetti
		var giro := Basis(Vector3.UP, PI + deg_to_rad([0.0, 1.6, -1.2][piano] * (1 if q else -1)))
		_sposta(n, Transform3D(giro, CATASTA + Vector3(CATASTA_LARGA * (1 if q else -1), CATASTA_PASSO * piano, 0.0)))
	_cordone()


## Il cordone di velluto: due giri attorno alle cataste, e davanti un fiocco.
func _cordone() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.012, 0.03)
	m.roughness = 0.85
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.8
	var x := CATASTA_LARGA + 0.50
	var z0 := CATASTA.z - 0.99
	var z1 := CATASTA.z + 0.70
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in [0.76, 0.83]:
		var giro := PackedVector3Array()
		for k in 49:
			var a := TAU * k / 48.0
			# un rettangolo smussato, tirato sugli spigoli e molle davanti
			var v := Vector2(cos(a), sin(a))
			var e := 1.0 / pow(pow(absf(v.x), 6.0) + pow(absf(v.y), 6.0), 1.0 / 6.0)
			giro.append(Vector3(v.x * e * x, y - 0.03 * maxf(-v.y, 0.0) * (1.0 - v.x * v.x), lerpf(z0, z1, v.y * e * 0.5 + 0.5)))
		_corda(st, giro, 0.021)
	var nodo := Vector3(0.0, 0.76, z0 - 0.02)
	for l in [-1.0, 1.0]:
		var asola := PackedVector3Array()
		for k in 17:
			var a := PI * k / 16.0
			asola.append(nodo + Vector3(l * 0.30 * sin(a), 0.13 * sin(a * 2.0) - 0.04 * sin(a), -0.035 - 0.03 * sin(a)))
		_corda(st, asola, 0.020)
		_corda(st, PackedVector3Array([nodo + Vector3(0, 0, -0.04), nodo + Vector3(l * 0.05, -0.10, -0.06), nodo + Vector3(l * 0.10, -0.24, -0.05),
				nodo + Vector3(l * 0.14, -0.40, -0.045)]), 0.018)
	_corda(st, PackedVector3Array([nodo + Vector3(-0.03, 0.0, -0.045), nodo + Vector3(0.03, 0.0, -0.045)]), 0.042)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "cordone_col_fiocco"
	mi.mesh = st.commit()
	mi.material_override = m
	_nuovi.add_child(mi)


static func _corda(st: SurfaceTool, asse: PackedVector3Array, r: float) -> void:
	DettagliSala._tubo(st, asse, r, false, true)


## La pila dei fogli, pareggiata, con sopra una paperella.
func _pila(s: Node) -> void:
	var dett := _dettagli(["det_foglio_1", "det_paperella"])
	var foglio: Mesh
	var papera: Mesh
	for g in dett:
		var me: Mesh = (g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D else (g as MeshInstance3D).mesh
		if String(g.name).begins_with("det_foglio"):
			foglio = me
		else:
			papera = me
	if foglio == null:
		return
	# il blocco: un parallelepipedo di carta, e sopra due fogli veri
	var alto := 0.11
	var blocco := MeshInstance3D.new()
	blocco.name = "pila_di_fogli"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.30, alto, 0.42)
	blocco.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.61, 0.56)
	m.roughness = 0.95
	blocco.material_override = m
	_nuovi.add_child(blocco)
	blocco.global_position = PILA + Vector3(0.0, alto * 0.5, 0.0)
	var f := MeshInstance3D.new()
	f.name = "primo_foglio"
	f.mesh = foglio
	_nuovi.add_child(f)
	f.global_transform = Transform3D(Basis.from_scale(Vector3(0.82, 0.15, 1.2)), PILA + Vector3(0.0, alto, 0.0))
	if papera:
		var p := MeshInstance3D.new()
		p.name = "paperella_fermacarte"
		p.mesh = papera
		_nuovi.add_child(p)
		var k := 1.5
		p.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.75).scaled(Vector3.ONE * k), PILA + Vector3(0.0, alto + 0.0045 - papera.get_aabb().position.y * k, 0.0))


# --- La piscina piena --------------------------------------------------------------------------

func _riempi() -> void:
	acqua = MeshInstance3D.new()
	acqua.name = "PiscinaPiena"
	var pm := PlaneMesh.new()
	pm.size = Vector2(PISCINA.size.x - 0.02, PISCINA.end.y - RIVA + 0.45)
	pm.subdivide_width = 6
	pm.subdivide_depth = 8
	acqua.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = PIENA
	acqua.material_override = m
	acqua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	acqua.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_nuovi.add_child(acqua)
	acqua.global_position = Vector3(PISCINA.get_center().x, PELO, (PISCINA.end.y + RIVA - 0.45) * 0.5)
	var c := get_node_or_null(campana)
	if c:
		c.call(&"aggiungi_specchio", m)
	_riva()
	for i in barche.size():
		var fila := i / 5
		var q := Vector3(-4.6 + 2.2 * (i % 5) + 0.7 * (fila % 2), PELO - 0.02, 1.4 - 3.6 * fila + 0.5 * sin(i * 2.4))
		_sposta(barche[i], Transform3D(barche[i].global_basis, q))
	# la Polaroid che non avevi preso l'ha ripescata lei: sull'orlo, asciutta
	var p := get_node_or_null(polaroid) as Node3D
	if p and is_instance_valid(p) and p.is_inside_tree() and p.global_position.y < -0.3:
		_sposta(p, Transform3D(Basis.IDENTITY, Vector3(1.2, 0.02, -13.75)))


## L'acqua è sua: non ci si entra. Un muro invisibile basso lungo l'orlo, sul livello delle barriere come il cordone della vasca
## (il getto passa, il giocatore no).
func _riva() -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Riva"
	corpo.collision_layer = Layers.BARRIERS
	corpo.collision_mask = 0
	var x0 := PISCINA.position.x
	var x1 := PISCINA.end.x
	var z1 := PISCINA.end.y
	for b in [[Vector3((x0 + x1) * 0.5, 0.5, z1), Vector3(x1 - x0, 1.6, 0.1)], [Vector3((x0 + x1) * 0.5, 0.5, RIVA_MURO), Vector3(x1 - x0, 1.6, 0.1)],
			[Vector3(x0, 0.5, (z1 + RIVA_MURO) * 0.5), Vector3(0.1, 1.6, z1 - RIVA_MURO)], [Vector3(x1, 0.5, (z1 + RIVA_MURO) * 0.5), Vector3(0.1, 1.6, z1 - RIVA_MURO)]]:
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = b[1]
		f.shape = s
		corpo.add_child(f)
		f.position = b[0]
	_nuovi.add_child(corpo)


func disfa() -> void:
	fatto = false
	for n in _prima:
		if is_instance_valid(n):
			(n as Node3D).global_transform = _prima[n]
	_prima.clear()
	for g in _spenti:
		if is_instance_valid(g):
			g.visible = true
	_spenti.clear()
	if acqua:
		var c := get_node_or_null(campana)
		if c:
			c.call(&"togli_specchio", acqua.material_override)
		acqua = null
	if _nuovi:
		_nuovi.queue_free()
		_nuovi = null


## Le barchette in acqua: dondolano col mare, e piano piano si girano tutte dalla parte di lei.
func _process(delta: float) -> void:
	if not fatto or acqua == null:
		return
	_t += delta * Nave.ritmo
	for i in barche.size():
		var b := barche[i]
		var base := (_prima[b] as Transform3D).basis
		b.global_basis = Basis(Vector3.RIGHT, 0.05 * sin(_t * 1.1 + i)) * Basis(Vector3.BACK, 0.06 * sin(_t * 0.9 + i * 1.7)) * base \
				* Basis(Vector3.UP, 0.10 * sin(_t * 0.21 + i * 2.1))
		b.global_position.y = PELO - 0.02 + 0.006 * sin(_t * 1.4 + i * 1.3)
