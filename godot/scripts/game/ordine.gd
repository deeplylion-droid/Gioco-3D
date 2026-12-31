class_name OrdineSala
extends Node3D
## Ha riordinato (docs/visione/reparti/sala.md, interventi 6 e 8). Chi entra trova la sala di sempre, una festa finita male, con tutte le
## sue cartacce; superata la vasca, nella piscina e dai bimbi ne resta una sì e una no: le altre se ne vanno mentre nessuno le guarda
## (SalaDiPrima; dei fogli si occupa la flotta). Al blackout, quando sei di sotto, qualcuno mette in ordine: per terra nemmeno un foglio (una pila sola,
## pareggiata, con sopra una paperella perché non volino), la palma caduta in piedi, gli sdrai accatastati contro la porta
## da cui eri entrato e legati col cordone di velluto, con un fiocco. Niente si muove mai con te davanti: succede tutto nel buio del blackout, dalla sala pompe.
## Indietro: [member attivo] e [member piena] falsi.

const PIENA := preload("res://assets/shaders/sala/piscina_piena.gdshader")
## Quello che è per terra: via tutto.
const CARTACCE := ["det_foglio_", "det_carta_accartocciata_", "det_piastrella_rotta_"]
## E dopo, anche questi.
const VETRI := ["det_vetri_rotti_", "det_mucchio_piastrelle_", "det_pannello_controsoffitto"]
## Gli sdrai del mucchio (quello di mezzo a est, il 22, resta al suo posto) e dove vanno: due cataste contro la porta.
const SDRAI := ["ogg_lettino_plastica_21", "ogg_lettino_plastica_23", "ogg_lettino_plastica_24",
		"ogg_lettino_plastica_25", "ogg_lettino_plastica_73", "ogg_lettino_plastica_74"]
const CATASTA := Vector3(-0.36, 0.0, 18.85)   # di lato: l'anta della porta stagna, aperta, sporge fino a x 0,87
const CATASTA_LARGA := 0.53      # mezza distanza fra le due cataste (m)
## Il contorno vero dei sei lettini impilati (dal centro della catasta, x e z) alle due altezze del cordone: misurato sulle mesh. Prima il
## cordone era un rettangolo a occhio e stava staccato di 3,5 cm (collaudo del 25 dicembre). Se cambia la pila, si rimisura.
const GIRI := {
	0.76: [Vector2(-0.9860, 0.5350), Vector2(-0.9290, -0.8470), Vector2(-0.9240, -0.8620), Vector2(-0.9140, -0.8790), Vector2(-0.9010, -0.8880), Vector2(-0.8860, -0.8940), Vector2(-0.2170, -0.9090), Vector2(0.2110, -0.9090), Vector2(0.8810, -0.8950), Vector2(0.9070, -0.8840), Vector2(0.9170, -0.8720), Vector2(0.9260, -0.8560), Vector2(0.9860, 0.5380), Vector2(0.9810, 0.7600), Vector2(0.9680, 0.8630), Vector2(0.9640, 0.8740), Vector2(0.9540, 0.8810), Vector2(-0.9410, 0.8810), Vector2(-0.9600, 0.8770), Vector2(-0.9660, 0.8690), Vector2(-0.9810, 0.7590)],
	0.83: [Vector2(-0.9860, 0.6210), Vector2(-0.9860, 0.5280), Vector2(-0.9290, -0.8520), Vector2(-0.9190, -0.8720), Vector2(-0.9110, -0.8820), Vector2(-0.8860, -0.8950), Vector2(-0.2320, -0.9090), Vector2(0.2120, -0.9090), Vector2(0.8810, -0.8950), Vector2(0.8980, -0.8900), Vector2(0.9100, -0.8830), Vector2(0.9230, -0.8660), Vector2(0.9280, -0.8500), Vector2(0.9860, 0.5260), Vector2(0.9860, 0.6170), Vector2(0.9800, 0.7750), Vector2(0.9650, 0.8780), Vector2(0.9520, 0.8990), Vector2(0.9380, 0.9110), Vector2(0.9140, 0.9260), Vector2(0.8500, 0.9353), Vector2(-0.8460, 0.9353), Vector2(-0.9080, 0.9280), Vector2(-0.9380, 0.9110), Vector2(-0.9540, 0.8950), Vector2(-0.9680, 0.8690), Vector2(-0.9810, 0.7740)],
}
const CATASTA_PASSO := 0.34      # ognuno coi piedi sul lettino di sotto (alto 34 cm)
## Sull'ultimo sdraio di destra, in cima: si vede da dove rientri.
const PILA := Vector3(-0.89, 1.02, 18.42)
const PALMA_DRITTA := Vector3(9.3, 0.0, -10.4)
## La piscina in pianta (x da -7 a 7, z da -13,2 a 5) e la quota dell'acqua: a filo dell'orlo.
const PISCINA := Rect2(-7.0, -13.2, 14.0, 18.2)
const PELO := -0.14
const PAPERE := ["ogg_paperella_gigante_0", "ogg_paperella_gigante_1"]
## Dove stanno, vicino alla riva: ci si passa accanto a due metri, andando e tornando dagli acquari.
const PAPERE_POSTI := [Vector2(-2.4, -10.7), Vector2(3.6, -10.5)]
const PESCA := 0.14              # quanta paperella sta sott'acqua
const RIVA := -12.65             # dove l'acqua finisce sulla spiaggia (z)
const RIVA_MURO := -11.85        # fin dove si entra coi piedi: la strada della spiaggia (z -12,75) resta libera

## Acceso con la 0.8.0 (direttore creativo, 25 dicembre). Indietro: falso.
static var gioco := true
@export var attivo := true
## Il piano d'acqua a filo dell'orlo. Spento (coordinatore, 25 dicembre): l'acqua che torna è quella vera, dopo la fossa, di
## RicordoSala; la flotta la vara racconto.
@export var piena := false
@export var sala: NodePath = ^"../../Sala"
@export var cielo: NodePath = ^"../../CieloSala"
@export var campana: NodePath = ^"../Campana"
@export var polaroid: NodePath = ^"../../Polaroid/Polaroid05"

var fatto := false
var _flotta: MultiMeshInstance3D
var _arancione: Node3D
var _a_terra: Array[Transform3D] = []
var _in_acqua: Array[Transform3D] = []
var acqua: MeshInstance3D
## Le due paperelle grandi, in piedi vicino alla riva, e la paperella sulla pila: le usa RitorniSala.
var papere: Array[Node3D] = []
var fermacarte: MeshInstance3D
var _su := {}               # paperella -> la normale di quello che ha sotto
var _prima := {}            # nodo -> Transform3D
var _spenti: Array[Node3D] = []
var _nuovi: Node3D
var _t := 0.0


func _ready() -> void:
	if not attivo or not gioco:
		return
	_dimezza()
	GameState.luci_cambiate.connect(_su_luci)
	GameState.player_respawned.connect(_fuori_di_li)
	CodaSala.dopo(self, _su_luci.bind(GameState.luci))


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


func _dimezza() -> void:
	for g in _dettagli(CARTACCE):
		var mm := g as MultiMeshInstance3D
		if mm == null or String(mm.name).begins_with("det_foglio_"):
			continue
		var tutte: Array = mm.get_meta(&"trasformazioni", []).duplicate()
		for i in range(1, tutte.size(), 2):
			var o: Vector3 = tutte[i].origin
			if SalaDiPrima.oltre(o):
				SalaDiPrima.scambia(AABB(o - Vector3.ONE * 0.15, Vector3.ONE * 0.3), SalaDiPrima.Tempo.PISCINA, SalaDiPrima.togli_copia.bind(mm, i, tutte[i]))


# --- La flotta ---------------------------------------------------------------------------------

## La flotta di barchette di carta è di racconto (innesti/sala/30_racconto_flotta.tscn): qui, a piscina piena, la si mette in
## acqua, sparsa, tutte ancora con la prua dalla stessa parte e l'arancione dall'altra.
func _vara_la_flotta() -> void:
	var livello := get_node_or_null(^"../..")
	if livello == null:
		return
	_flotta = livello.find_child("Flotta", true, false) as MultiMeshInstance3D
	_arancione = livello.find_child("BarchettaArancione", true, false) as Node3D
	_a_terra.clear()
	_in_acqua.clear()
	if _flotta == null:
		return
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	var tr: Array = _flotta.get_meta(&"trasformazioni", [])
	for i in tr.size():
		_a_terra.append(tr[i])
		var posto := Vector3.INF
		for prova in 40:
			var q := Vector3(caso.randf_range(-6.2, 6.2), PELO - 0.015, caso.randf_range(-10.6, 4.2))
			if _in_acqua.all(func(t: Transform3D) -> bool: return t.origin.distance_to(q) > 0.95) \
					and PAPERE_POSTI.all(func(v: Vector2) -> bool: return v.distance_to(Vector2(q.x, q.z)) > 0.8):
				posto = q
				break
		if posto == Vector3.INF:
			posto = Vector3(caso.randf_range(-6.2, 6.2), PELO - 0.015, caso.randf_range(-10.6, 4.2))
		_in_acqua.append(Transform3D((tr[i] as Transform3D).basis, posto))
	_flotta.custom_aabb = AABB(Vector3(-20, -1, -24), Vector3(40, 3, 44))
	_flotta.set_meta(&"trasformazioni", _in_acqua.duplicate())
	# (in acqua dondola sempre: la sua ombra sull'acqua scura non si vede, e farebbe rifare quelle di ogni lampada lì vicino)
	if not _flotta.has_meta(&"ombra_a_terra"):
		_flotta.set_meta(&"ombra_a_terra", _flotta.cast_shadow)
	_flotta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_muovi_flotta()
	if _arancione:
		_sposta(_arancione, Transform3D(_arancione.global_basis, Vector3(1.1, PELO - 0.015, -10.9)))


func _muovi_flotta() -> void:
	if _flotta == null or not is_instance_valid(_flotta):
		return
	for i in _in_acqua.size():
		var t: Transform3D = _in_acqua[i]
		var b := Basis(Vector3.RIGHT, 0.05 * sin(_t * 1.1 + i)) * Basis(Vector3.BACK, 0.06 * sin(_t * 0.9 + i * 1.7)) * t.basis
		_flotta.multimesh.set_instance_transform(i, Transform3D(b, t.origin + Vector3(0.0, 0.006 * sin(_t * 1.4 + i * 1.3), 0.0)))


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
	_papere()
	_fuori_di_li()


## Gli sdraio sono vuoti dentro: chi stesse proprio lì mentre arrivano ci resterebbe chiuso (giocando non può: è di sotto). Un passo verso la sala.
func _fuori_di_li() -> void:
	var p := GameState.player as Player if GameState.player and is_instance_valid(GameState.player) else null
	if p and fatto and absf(p.global_position.y) < 2.0 and Rect2(CATASTA.x - 1.4, CATASTA.z - 1.4, 2.8, 2.8).has_point(Vector2(p.global_position.x, p.global_position.z)):
		p.teleport(Vector3(CATASTA.x, 0.0, CATASTA.z - 2.0), p.yaw, p.pitch)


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
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: float in GIRI:
		# teso: l'asse corre fuori dal contorno del suo raggio, quindi tocca a filo, e sugli spigoli gira tondo
		var teso := Geometry2D.offset_polygon(PackedVector2Array(GIRI[y]), 0.021, Geometry2D.JOIN_ROUND)[0]
		var giro := PackedVector3Array()
		for q in teso:
			giro.append(CATASTA + Vector3(q.x, y, q.y))
		giro.append(giro[0])
		_corda(st, giro, 0.021)
	var nodo := CATASTA + Vector3(0.0, 0.76, -0.927)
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
	# un filo di luce calda sul fiocco, niente ombre (squadra luce, dal collaudo): nel buio è la cosa che racconta
	var filo := RegiaLuce.chiave(_nuovi, nodo + Vector3(0.55, 1.35, -1.75), nodo, Color(1.0, 0.66, 0.34), 5.0,
			{"ruolo": &"accento", "cono": 26.0, "portata": 4.0, "attenuazione": 0.6, "ombra": false})
	filo.name = "FiloSulFiocco"
	filo.spot_angle_attenuation = 3.0      # (senza bordo: non è un faro da palco)
	filo.set_meta(&"risveglio_ignora", true)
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
	# la risma: fogli a mazzetti, pareggiati a mano (qualcuno sporge di qualche millimetro), e sopra un foglio vero
	var alto := 0.11
	var blocco := MeshInstance3D.new()
	blocco.name = "pila_di_fogli"
	blocco.mesh = _risma(Vector3(0.30, alto, 0.42), 27)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.66, 0.65, 0.60)
	m.vertex_color_use_as_albedo = true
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
		fermacarte = p
		var k := 1.5
		p.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.75).scaled(Vector3.ONE * k), PILA + Vector3(0.0, alto + 0.0045 - papera.get_aabb().position.y * k, 0.0))


## Una risma di [param quanti] mazzetti, grande [param mis], col centro in mezzo: ognuno un po' girato, spostato e di un bianco suo.
static func _risma(mis: Vector3, quanti: int) -> ArrayMesh:
	var caso := RandomNumberGenerator.new()
	caso.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := mis.y / quanti
	for i in quanti:
		var fuori := 0.011 if caso.randf() < 0.18 else 0.003
		var g := Transform3D(Basis(Vector3.UP, deg_to_rad(caso.randf_range(-1.0, 1.0))),
				Vector3(caso.randf_range(-fuori, fuori), -mis.y * 0.5 + h * i, caso.randf_range(-fuori, fuori)))
		var x := mis.x * 0.5
		var z := mis.z * 0.5
		var su := h * 0.86     # (un filo d'ombra tra un mazzetto e l'altro)
		var tono := caso.randf_range(0.80, 1.0)
		st.set_color(Color(tono, tono, tono * caso.randf_range(0.93, 1.0)))
		for f in [[Vector3(-x, su, -z), Vector3(x, su, -z), Vector3(x, su, z), Vector3(-x, su, z)],
				[Vector3(-x, 0, z), Vector3(-x, su, z), Vector3(x, su, z), Vector3(x, 0, z)], [Vector3(x, 0, -z), Vector3(x, su, -z), Vector3(-x, su, -z), Vector3(-x, 0, -z)],
				[Vector3(x, 0, z), Vector3(x, su, z), Vector3(x, su, -z), Vector3(x, 0, -z)], [Vector3(-x, 0, -z), Vector3(-x, su, -z), Vector3(-x, su, z), Vector3(-x, 0, z)]]:
			st.set_normal(g.basis * ((f[2] - f[0]) as Vector3).cross(f[1] - f[0]).normalized())
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(g * (f[k] as Vector3))
	return st.commit()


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
	_vara_la_flotta.call_deferred()
	# la Polaroid che non avevi preso l'ha ripescata lei: sull'orlo, asciutta
	var p := get_node_or_null(polaroid) as Node3D
	if p and is_instance_valid(p) and p.is_inside_tree() and p.global_position.y < -0.3:
		_sposta(p, Transform3D(Basis.IDENTITY, Vector3(1.2, 0.02, -13.75)))


## Le due paperelle grandi stavano coricate sul fondo asciutto. Adesso sono in piedi sullo scivolo della spiaggia, a due metri dalla
## strada, girate verso la cupola (con l'acqua a filo dell'orlo, [member piena], galleggiano nello stesso posto).
func _papere() -> void:
	papere.clear()
	_su.clear()
	var s := get_node_or_null(sala)
	for n in PAPERE:
		var p := s.find_child(n, true, false) as MeshInstance3D if s else null
		if p == null or p.mesh == null:
			continue
		var v: Vector2 = PAPERE_POSTI[papere.size()]
		var k := p.global_basis.get_scale().x
		var sotto := p.mesh.get_aabb().position.y * k
		var dove := Vector3(v.x, PELO - sotto - p.mesh.get_aabb().size.y * k * PESCA, v.y)
		var su := Vector3.UP
		if not piena:
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v.x, 0.6, v.y), Vector3(v.x, -2.6, v.y), Layers.WORLD))
			if h.is_empty():
				continue
			su = h["normal"]
			dove = (h["position"] as Vector3) - su * sotto
		papere.append(p)
		_su[p] = su
		_sposta(p, Transform3D(Basis.from_scale(Vector3.ONE * k), dove))
		gira_papera(p, Vector3(0.0, 0.0, -3.0))


## Gira [param p] (dritta su quello che ha sotto, col muso a +Z) verso [param dove].
func gira_papera(p: Node3D, dove: Vector3) -> void:
	var su: Vector3 = _su.get(p, Vector3.UP)
	var avanti := (dove - p.global_position).slide(su).normalized()
	_sposta(p, Transform3D(Basis(su.cross(avanti), su, avanti).scaled(Vector3.ONE * p.global_basis.get_scale().x), p.global_position))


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
	if _flotta and is_instance_valid(_flotta) and not _a_terra.is_empty():
		for i in _a_terra.size():
			_flotta.multimesh.set_instance_transform(i, _a_terra[i])
		_flotta.set_meta(&"trasformazioni", _a_terra.duplicate())
		_flotta.cast_shadow = _flotta.get_meta(&"ombra_a_terra", _flotta.cast_shadow)
	_a_terra.clear()
	_in_acqua.clear()
	_flotta = null
	papere.clear()
	fermacarte = null
	if acqua:
		var c := get_node_or_null(campana)
		if c:
			c.call(&"togli_specchio", acqua.material_override)
		acqua = null
	if _nuovi:
		_nuovi.queue_free()
		_nuovi = null


## Le barchette in acqua dondolano col mare.
func _process(delta: float) -> void:
	if fatto and acqua != null and not _in_acqua.is_empty():
		_t += delta * Nave.ritmo
		_muovi_flotta()
