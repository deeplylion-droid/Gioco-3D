class_name DepositoPremi
extends Node3D
## Il deposito dei premi, sotto il magazzino (docs/visione/reparti/tecnici_tessera.md, «LA ZONA NUOVA»): la stanza. Un anello
## senza ritorni: lo scivolo dei pacchi, il canyon sud, la sala col boccaporto, il covo, la passerella nord, il canyon nord, il
## montacarichi. Qui ci sono muri, pile, bancali, acqua, luci e ripari; il furto è di TesseraRubata, la discesa di
## ScivoloPacchi, la salita di Montacarichi, il caricamento di DepositoARichiesta.
## Coordinate del mondo (il nodo sta nell'origine). x cala verso ovest, z cresce verso sud.
## La luce è quella delle stanze di prima: poche lampade deboli, una pozza ogni sei metri e in mezzo il nero. Una storta a cono dove si
## arriva, una rossa in fondo al canyon, mezza ghirlanda sulla parete dei peluche, e in fondo alla passerella nord un neon blu che
## sfarfalla. Il rosa sale dal boccaporto solo quando lei passa davvero.
##
##  z 20,6 ┌───────┬───────────────────┬──E──┬ R1 ┬──H──┬ montacarichi
##         │ COVO  N passerella nord         │ R2 G───────┤
##         │       ├──┐ ┌───────────┐ ┌─────┴────N1──────┤
##         │  ┌────┤  │ │ BOCCAPORTO│W1│ B ────┐ Q2       │
##         │  │buco│ O│ └───────────┘ │C│P1│ A └──────────┤ bocca ◄ scivolo
##  z 30,2 └──┴────┴──┴──────S────────D─┘  └─L1──────────┘

## Quote: il fondo di cemento, il pelo dell'acqua, il piano dei bancali (dove si cammina), il soffitto.
const FONDO := -5.2
const ACQUA := -4.74
const PIANO := DepositoARichiesta.PIANO
const SOFFITTO := -0.35
const X0 := -43.2
const X1 := -18.6
const Z0 := DepositoARichiesta.Z0
const Z1 := 30.2
## Il muro dei peluche fra la sala e il covo (faccia est e ovest), il buco e la porta nord: [z da, z a, altezza].
const MURO_E := -36.65
const MURO_O := -36.95
const BUCO := [25.2, 26.8, 2.05]
const PORTA_N := [20.9, 22.1, 2.1]
## Il boccaporto (x0, z0, x1, z1), quanto è fondo e quanto sporge il suo bordo dai bancali.
const POZZO := [-34.6, 22.9, -30.8, 27.8]
const POZZO_FONDO := -9.2
const BORDO := 0.55
## Dove si cammina: [nome, x0, z0, x1, z1].
const STRADA := [
	["L1", -26.9, 27.5, -24.2, 30.0], ["A", -26.9, 25.2, -25.3, 27.5], ["B", -29.5, 25.2, -25.3, 26.8],
	["C", -29.5, 26.8, -28.1, 30.0], ["D", -31.0, 28.3, -28.1, 30.0], ["S", -36.3, 28.1, -31.0, 29.9],
	["O", -36.1, 23.1, -34.75, 29.9], ["buco", -37.0, 25.2, -36.6, 26.8], ["covo", -43.0, 20.8, -37.0, 30.0],
	["porta_n", -37.0, 20.9, -36.6, 22.1], ["N", -36.6, 20.8, -30.7, 22.7], ["E", -30.7, 20.8, -27.0, 22.3],
	["F", -28.4, 22.3, -27.0, 23.9], ["G", -27.0, 22.5, -23.8, 23.9], ["H", -23.8, 20.8, -20.4, 23.9],
]
## I muri di pile, pieni (x0, z0, x1, z1): il giocatore non ci passa.
const PILE := [
	["P1", -28.1, 26.8, -26.9, 30.2], ["Q2", -25.3, 24.0, -18.6, 27.5], ["N1", -30.7, 24.0, -25.3, 25.2],
	["W1", -30.7, 25.2, -29.5, 28.3], ["R1", -27.0, 20.6, -23.8, 22.5], ["R2", -30.7, 22.3, -28.4, 24.0],
	["K", -20.4, 22.35, -18.6, 24.0], ["B0", -36.65, 22.1, -35.2, 23.1],
]
## I ripari del nascondino, sulla passerella nord: [x, z, giro in gradi, quanti scatoloni alti]. Un riparo è 1,2 x 0,5 e copre
## chi sta accovacciato o in piedi. Sul lato sud due pile basse, che non coprono la parete a chi entra.
const RIPARI := [[-34.6, 22.35, 0.0, 4], [-32.0, 22.35, 0.0, 4]]
const PILE_BASSE := [[-34.45, 28.4, 0.0, 2], [-31.45, 28.4, 0.0, 2]]
const CARTONE := "res://assets/fiume_lento/texture/scatolone_pile.jpg"
const FILM := preload("res://shaders/risalita/film_estensibile.gdshader")
const LAMIERE := PezziShow.TA + "MetalPlates013"
const CEMENTO := PezziShow.TI + "cemento"
const LEGNO := PezziShow.TI + "legno_panca"
## Le texture dei muri: a pezzi si leggono in un thread prima di cominciare, se no il fotogramma dei muri le legge tutte insieme.
const TEXTURE := [LAMIERE + "_Color.jpg", LAMIERE + "_NormalGL.jpg", LAMIERE + "_Metalness-MetalPlates013_Roughness.jpg",
	CEMENTO + "_col.jpg", CEMENTO + "_nrm.jpg", CEMENTO + "_met-cemento_rgh.jpg", LEGNO + "_col.jpg", LEGNO + "_nrm.jpg", LEGNO + "_met-legno_panca_rgh.jpg"]
const ZONA := "deposito"
const CALDO := Color(1.0, 0.66, 0.34)
const ROSA := Color(1.0, 0.30, 0.62)

var costruzione_a_pezzi := false
var costruita := false
## Il materiale del film: chi muove una luce dietro i muri scrive qui i suoi «lumi».
var film: ShaderMaterial
var acqua: WaterBody
var lampada: Node3D
var rosa: OmniLight3D
## Quanto brilla il rosa di lei che passa (0..1): gira sotto i bancali, cinque secondi e mezzo ogni [constant OGNI]. In mezzo, niente rosa.
var passa := 0.0
const OGNI := 31.0
## Falso mentre conta lei (ContaDeposito): è fuori, sotto i bancali non passa più niente.
var lei_passa := true
var _corpo: StaticBody3D
var _legno: ShaderMaterial
var _t := 0.0
var _quanti := 0
var premi: SalaPremi
var covo: CovoDeposito
var checkpoint_tessera: Checkpoint


func _ready() -> void:
	if not costruzione_a_pezzi:
		_costruisci()


func costruisci_a_pezzi() -> void:
	if costruita:
		return
	for r: String in TEXTURE:
		Game.carica_in_thread(r)
	while TEXTURE.any(func(r: String) -> bool: return Game.stato_thread(r) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		await _pausa()
	var tenute := TEXTURE.map(func(r: String) -> Resource:
		return ResourceLoader.load_threaded_get(r) if Game.stato_thread(r) == ResourceLoader.THREAD_LOAD_LOADED else load(r))
	await _costruisci()
	tenute.clear()


func _pausa() -> void:
	if costruzione_a_pezzi:
		if not is_inside_tree():
			await tree_entered
		await get_tree().process_frame
		# (anche dopo: la partenza può cambiare proprio in quel fotogramma, e il pezzo che segue chiede i posti nel mondo)
		if not is_inside_tree():
			await tree_entered


func _costruisci() -> void:
	_corpo = StaticBody3D.new()
	_corpo.name = "Muri"
	add_child(_corpo)
	film = ShaderMaterial.new()
	film.shader = FILM
	film.resource_name = "film_estensibile"
	film.set_shader_parameter(&"cartone", load(CARTONE))
	# (bancali grigi e fradici: la riga della lampada sta nell'acqua fra le assi)
	_legno = PezziShow.bagnato("legno_bancali", LEGNO, Color(1.15, 1.08, 0.98), 1.6, 0.55, 0.95)
	_guscio()
	await _pausa()
	_bancali()
	await _pausa()
	_pile()
	await _pausa()
	_boccaporto()
	_ripari()
	await _pausa()
	_acque()
	_luci()
	await _pausa()
	premi = SalaPremi.new()
	premi.name = "Sala"
	add_child(premi)
	await _pausa()
	covo = CovoDeposito.new()
	covo.name = "Covo"
	add_child(covo)
	await _pausa()
	_checkpoint()
	costruita = true


# --- pezzi -------------------------------------------------------------------------------------------------

## I pezzi grandi (muri, soffitto, fondo, travi, scaffali) hanno le texture delle stanze di prima con un'acqua sola che ci cola: la pelle della
## nave (Superfici) legge fino a diciannove texture per punto, e qui riempirebbe lo schermo. I ferri piccoli se la tengono. Tre texture per
## tutti, con le tinte che tengono il colore medio di prima. (Il nome dice la materia ai passi e al getto: Materie.)
static func pelle(ricetta: String) -> Material:
	match ricetta:
		"lamiere_rivettate":
			return PezziShow.bagnato("dep_lamiere", LAMIERE, Color(0.95, 0.99, 0.99), 2.0, 0.2, 0.85, 0.8)
		"vernice_gialla":
			return PezziShow.bagnato("dep_lamiere_gialle", LAMIERE, Color(1.24, 1.12, 0.50), 1.3, 0.2, 0.85, 0.7)
		"tubo":
			return PezziShow.bagnato("dep_travi_ferro", LAMIERE, Color(1.05, 1.13, 1.10), 1.0, 0.0, 0.85, 0.5)
		"cemento":
			return PezziShow.bagnato("dep_cemento", CEMENTO, Color(1.21, 1.19, 1.19), 2.0, 0.3, 0.95, 0.6)
		"cemento_bagnato":
			return PezziShow.bagnato("dep_fondo_cemento", CEMENTO, Color(1.02, 1.0, 1.02), 2.5, 0.85, 0.7)
		"legno_panca":
			return PezziShow.bagnato("dep_legno", LEGNO, Color(1.2, 1.1, 0.98), 1.2, 0.0, 0.9, 0.4)
	return Superfici.materiale(ricetta, ZONA)


## Una scatola col materiale di [param ricetta] ([method pelle]) o [param mat], e la sua collisione.
func _box(size: Vector3, pos: Vector3, ricetta: String, collisione := true, mat: Material = null, padre: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Superfici.scatola(size) if mat == null else _scatola_liscia(size)
	mi.material_override = mat if mat else pelle(ricetta)
	if mi.material_override == null:
		mi.material_override = Superfici.nudo(ricetta)
	mi.position = pos
	_quanti += 1
	mi.name = "%s_%d" % [ricetta, _quanti]
	padre.add_child(mi)
	if collisione:
		_forma(size, pos)
	return mi


func _scatola_liscia(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _forma(size: Vector3, pos: Vector3, corpo: CollisionObject3D = _corpo) -> void:
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	f.shape = s
	f.position = pos
	corpo.add_child(f)


func _da_a(lo: Vector3, hi: Vector3, ricetta: String, collisione := true, mat: Material = null) -> MeshInstance3D:
	return _box(hi - lo, (lo + hi) * 0.5, ricetta, collisione, mat)


## Un muro lungo z sulla fascia [param x0]-[param x1], coi vuoti [z da, z a, sotto, sopra].
func _muro_z(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, buchi: Array, ricetta: String) -> void:
	var z := z0
	for b in buchi:
		if b[0] > z:
			_da_a(Vector3(x0, y0, z), Vector3(x1, y1, b[0]), ricetta)
		if b[2] > y0:
			_da_a(Vector3(x0, y0, b[0]), Vector3(x1, b[2], b[1]), ricetta)
		if b[3] < y1:
			_da_a(Vector3(x0, b[3], b[0]), Vector3(x1, y1, b[1]), ricetta)
		z = b[1]
	if z < z1:
		_da_a(Vector3(x0, y0, z), Vector3(x1, y1, z1), ricetta)


func _guscio() -> void:
	const S := 0.3
	var m := "lamiere_rivettate"
	# i muri lunghi, quello del covo a ovest; a est il vano del montacarichi e la canna dello scivolo passano nel muro
	_da_a(Vector3(X0 - S, FONDO, Z0 - S), Vector3(X1, SOFFITTO, Z0), m)
	_da_a(Vector3(X0 - S, FONDO, Z1), Vector3(X1, SOFFITTO, Z1 + S), m)
	_da_a(Vector3(X0 - S, FONDO, Z0), Vector3(X0, SOFFITTO, Z1), m)
	_da_a(Vector3(X1, FONDO, Montacarichi.VANO[3] + 0.08), Vector3(X1 + 0.25, SOFFITTO, Z1 + S), m)
	# il muro dei peluche, col buco e la porta nord
	_muro_z(MURO_O, MURO_E, Z0, Z1, FONDO, SOFFITTO, [
			[PORTA_N[0], PORTA_N[1], PIANO, PIANO + float(PORTA_N[2])], [BUCO[0], BUCO[1], PIANO, PIANO + float(BUCO[2])]], m)
	# la lamiera attorno alla bocca dello scivolo
	var bz := ScivoloPacchi.Z
	var r := ScivoloPacchi.LATO * 0.5
	_muro_z(-24.2, -24.1, 27.5, Z1, FONDO, SOFFITTO, [[bz - r, bz + r, PIANO, PIANO + r * 2.0]], "vernice_gialla")
	# (dallo scivolo si esce e basta)
	_forma(Vector3(0.1, r * 2.0, r * 2.0), Vector3(-24.15, PIANO + r, bz), _ringhiera())
	# il fondo, bucato dal boccaporto, e il soffitto coi due vani (montacarichi e scivolo)
	_lastra(FONDO - 0.3, FONDO, [[POZZO[0], POZZO[1], POZZO[2], POZZO[3]]], "cemento_bagnato")
	_lastra(SOFFITTO, SOFFITTO + 0.3, [[Montacarichi.VANO[0] - 0.08, Z0, X1, Montacarichi.VANO[3] + 0.08], ScivoloPacchi.VANO], "cemento")
	# le travi del ponte, da nord a sud, una ogni due metri e mezzo, con le ali
	for x in [-41.5, -39.0, -33.9, -31.4, -28.8, -26.2]:
		_da_a(Vector3(x - 0.02, SOFFITTO - 0.30, Z0), Vector3(x + 0.02, SOFFITTO, Z1), "tubo", false)
		_da_a(Vector3(x - 0.09, SOFFITTO - 0.32, Z0), Vector3(x + 0.09, SOFFITTO - 0.30, Z1), "tubo", false)


## Un solaio fra [param y0] e [param y1] su tutta la stanza, coi buchi [x0, z0, x1, z1] (che non si toccano).
func _lastra(y0: float, y1: float, buchi: Array, ricetta: String) -> void:
	var xs := [X0, X1]
	for b in buchi:
		for x in [b[0], b[2]]:
			if x > X0 and x < X1 and not xs.has(x):
				xs.append(x)
	xs.sort()
	for i in xs.size() - 1:
		var zs := []
		for b in buchi:
			if b[0] < xs[i + 1] - 0.001 and b[2] > xs[i] + 0.001:
				zs.append([b[1], b[3]])
		zs.sort_custom(func(a, b): return a[0] < b[0])
		var z := Z0
		for v in zs + [[Z1, Z1]]:
			if v[0] > z + 0.001:
				_da_a(Vector3(xs[i], y0, z), Vector3(xs[i + 1], y1, v[0]), ricetta)
			z = maxf(z, v[1])


static func _dentro(x: float, z: float, r: Array, m := 0.0) -> bool:
	return x > r[0] - m and x < r[2] + m and z > r[1] - m and z < r[3] + m


## Quanto dista dalla strada (0 dentro).
static func dalla_strada(x: float, z: float) -> float:
	var d := INF
	for s in STRADA:
		d = minf(d, Vector2(maxf(maxf(s[1] - x, x - s[3]), 0.0), maxf(maxf(s[2] - z, z - s[4]), 0.0)).length())
	return d


## Il pavimento: file di bancali, quattro uno sull'altro, coi vuoti fra le assi da cui si vede l'acqua. Si cammina su una
## lastra piana a filo delle assi.
func _bancali() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const L := 1.2
	const P := 1.0
	for k in 4:
		var y := FONDO + k * 0.15
		var alto := 0.125 if k == 3 else 0.15      # (sotto non ci sono le assi, e i travetti si toccano: stanno sott'acqua)
		for z in [-0.45, 0.0, 0.45]:
			_scatola(st, Vector3(L - 0.01, alto, 0.09), Vector3(0, y + alto * 0.5, z))
		if k == 3:
			for i in 7:
				_scatola(st, Vector3(0.125, 0.025, P - 0.01), Vector3(-0.53 + i * 0.1767, y + 0.1375, 0))
		else:
			_scatola(st, Vector3(L - 0.01, 0.025, 0.1), Vector3(0, y + 0.1375, -0.45))
			_scatola(st, Vector3(L - 0.01, 0.025, 0.1), Vector3(0, y + 0.1375, 0.45))
	st.generate_tangents()
	st.set_material(_legno)
	var mesh := st.commit()
	var posti: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 814
	var nx := 20
	var nz := 9
	for i in nx:
		for j in nz:
			var x := X0 + (i + 0.5) * (X1 - X0) / nx
			var z := Z0 + (j + 0.5) * (Z1 - Z0) / nz
			if dalla_strada(x, z) > 1.3 or _dentro(x, z, POZZO, 0.62) or (x > -20.8 and z < 22.5) or (x > MURO_O - 0.55 and x < MURO_E + 0.55 and not _soglia(z)):
				continue
			posti.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.012, 0.012)), Vector3(x, 0, z)))
	_multi("Bancali", mesh, posti)
	# dove un bancale intero non ci sta: il tavolato ai due lati del boccaporto e la soglia del montacarichi
	for r in [[-35.83, 22.75, -34.74, 28.05], [-30.67, 22.75, -29.68, 28.05]]:
		_da_a(Vector3(r[0], FONDO, r[1]), Vector3(r[2], PIANO, r[3]), "legno_panca", false)
	_da_a(Vector3(-20.67, FONDO, Z0), Vector3(-20.39, PIANO, 22.52), "metallo_grezzo", false)
	# (la lastra: tutta la stanza meno il pozzo; dove ci sono le pile non si arriva)
	var p := POZZO
	for r in [[X0, Z0, p[0], Z1], [p[2], Z0, X1, Z1], [p[0], Z0, p[2], p[1]], [p[0], p[3], p[2], Z1]]:
		_forma(Vector3(r[2] - r[0], PIANO - FONDO, r[3] - r[1]), Vector3((r[0] + r[2]) * 0.5, (FONDO + PIANO) * 0.5, (r[1] + r[3]) * 0.5), _pavimento())


func _soglia(z: float) -> bool:
	return (z > BUCO[0] - 0.4 and z < BUCO[1] + 0.4) or (z > PORTA_N[0] - 0.4 and z < PORTA_N[1] + 0.4)


func _pavimento() -> StaticBody3D:
	var c := get_node_or_null(^"Pavimento") as StaticBody3D
	if c == null:
		c = StaticBody3D.new()
		c.name = "Pavimento"
		c.set_meta(&"superficie", &"legno")
		add_child(c)
	return c


func _scatola(st: SurfaceTool, s: Vector3, c: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = s
	st.append_from(b, 0, Transform3D(Basis.IDENTITY, c))


func _multi(nome: String, mesh: Mesh, posti: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = posti.size()
	for i in posti.size():
		mm.set_instance_transform(i, posti[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.set_meta(&"trasformazioni", posti)
	add_child(mi)
	return mi


## L'unità: il bancale e il blocco di dodici scatoloni nel film (1,2 x 1,35 x 1,0; l'origine sotto, al centro).
func _unita(alta := 3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-0.45, 0.0, 0.45]:
		_scatola(st, Vector3(1.2, 0.125, 0.1), Vector3(0, 0.0625, z))
	for i in 7:
		_scatola(st, Vector3(0.12, 0.025, 1.0), Vector3(-0.54 + i * 0.18, 0.1375, 0))
	st.generate_tangents()
	st.set_material(_legno)
	var m := st.commit()
	var b := BoxMesh.new()
	b.size = Vector3(1.2, 0.4 * alta, 1.0)
	st = SurfaceTool.new()
	st.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.15 + 0.2 * alta, 0)))
	st.set_material(film)
	return st.commit(m)


## I muri di pile: file di unità alte tre, ognuna un po' storta e un po' fuori posto, ma senza vuoti da passare; solo
## quelle che si vedono dalla strada.
func _pile() -> void:
	var posti: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1997
	for b in PILE:
		var w: float = b[3] - b[1]
		var d: float = b[4] - b[2]
		# l'unità di lungo o di largo: come copre di più
		var a := [floorf((w + 0.04) / 1.2), floorf((d + 0.04) / 1.0)]
		var c := [floorf((w + 0.04) / 1.0), floorf((d + 0.04) / 1.2)]
		var gira: bool = c[0] * c[1] > a[0] * a[1]
		var n: Array = c if gira else a
		for i in int(n[0]):
			for j in int(n[1]):
				var x: float = b[1] + (i + 0.5) * w / n[0]
				var z: float = b[2] + (j + 0.5) * d / n[1]
				if dalla_strada(x, z) > 1.25:
					continue
				var libero_x: float = maxf(0.0, w / n[0] - (1.0 if gira else 1.2)) * 0.5
				var libero_z: float = maxf(0.0, d / n[1] - (1.2 if gira else 1.0)) * 0.5
				var dx := rng.randf_range(-1.0, 1.0) * minf(libero_x, 0.12)
				var dz := rng.randf_range(-1.0, 1.0) * minf(libero_z, 0.12)
				for k in 3:
					var g := (PI * 0.5 if gira else 0.0) + deg_to_rad(rng.randf_range(-1.6, 1.6)) + (PI if rng.randf() < 0.5 else 0.0)
					var sp := Vector3(dx + rng.randf_range(-0.02, 0.02) * k, 0, dz + rng.randf_range(-0.02, 0.02) * k)
					posti.append(Transform3D(Basis(Vector3.UP, g), Vector3(x, PIANO + k * 1.351, z) + sp))
		_forma(Vector3(w, SOFFITTO - PIANO, d), Vector3((b[1] + b[3]) * 0.5, (SOFFITTO + PIANO) * 0.5, (b[2] + b[4]) * 0.5))
	_multi("Pile", _unita(), posti)


## Il pozzo e il suo bordo d'acciaio; sopra il bordo non si passa.
func _boccaporto() -> void:
	var p := POZZO
	var alto := PIANO + BORDO
	const S := 0.08
	for lato in [[p[0] - S, p[1] - S, p[2] + S, p[1]], [p[0] - S, p[3], p[2] + S, p[3] + S], [p[0] - S, p[1], p[0], p[3]], [p[2], p[1], p[2] + S, p[3]]]:
		_da_a(Vector3(lato[0], POZZO_FONDO, lato[1]), Vector3(lato[2], alto, lato[3]), "vernice_rossa", false)
		var f := 0.05
		_da_a(Vector3(lato[0] - f, alto, lato[1] - f), Vector3(lato[2] + f, alto + 0.03, lato[3] + f), "tubo", false)
		_forma(Vector3(lato[2] - lato[0], SOFFITTO - PIANO, lato[3] - lato[1]), Vector3((lato[0] + lato[2]) * 0.5, (SOFFITTO + PIANO) * 0.5, (lato[1] + lato[3]) * 0.5), _ringhiera())
	_da_a(Vector3(p[0] - S, POZZO_FONDO - 0.1, p[1] - S), Vector3(p[2] + S, POZZO_FONDO, p[3] + S), "cemento", false)


## Il corpo che ferma solo chi cammina: sguardi, getti e luce passano sopra il bordo.
func _ringhiera() -> StaticBody3D:
	var c := get_node_or_null(^"BordoPozzo") as StaticBody3D
	if c == null:
		c = StaticBody3D.new()
		c.name = "BordoPozzo"
		c.collision_layer = Layers.BARRIERS
		add_child(c)
	return c


func _ripari() -> void:
	for gruppo in [["Ripari", RIPARI, 4], ["PileBasse", PILE_BASSE, 2]]:
		var posti: Array[Transform3D] = []
		for r in gruppo[1]:
			posti.append(Transform3D(Basis(Vector3.UP, deg_to_rad(r[2])), Vector3(r[0], PIANO, r[1])))
			var h: float = 0.15 + 0.4 * r[3]
			_forma(Vector3(1.2, h, 0.5) if is_zero_approx(r[2]) else Vector3(0.5, h, 1.2), Vector3(r[0], PIANO + h * 0.5, r[1]))
		# (mezza unità: la metà in profondità, scatoloni compresi)
		var u := _unita(gruppo[2])
		var st := ArrayMesh.new()
		for k in u.get_surface_count():
			var a := u.surface_get_arrays(k)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				v[i].z *= 0.5
			a[Mesh.ARRAY_VERTEX] = v
			st.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			st.surface_set_material(k, u.surface_get_material(k))
		_multi(gruppo[0], st, posti)


func _acque() -> void:
	acqua = WaterBody.new()
	acqua.name = "AcquaDeposito"
	acqua.size = Vector2(X1 - X0 - 0.02, Z1 - Z0 - 0.02)
	acqua.simulate_ripples = false
	acqua.capture_env_cubemap = false
	acqua.planar_reflection_on_high = false
	acqua.env_box_min = Vector3(X0, FONDO, Z0)
	acqua.env_box_max = Vector3(X1, SOFFITTO, Z1)
	acqua.bottom = POZZO_FONDO
	acqua.max_level = ACQUA
	acqua.style = load("res://scenes/tecnici/acqua_del_cuore.tres")
	acqua.level = ACQUA
	add_child(acqua)
	acqua.global_position = Vector3((X0 + X1) * 0.5, ACQUA, (Z0 + Z1) * 0.5)
	acqua.level = ACQUA


func _omni(nome: String, pos: Vector3, c: Color, e: float, raggio: float, ombra := false, padre: Node3D = self) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = nome
	l.position = pos
	l.light_color = c
	l.light_energy = e
	l.omni_range = raggio
	l.omni_attenuation = 1.3
	l.shadow_enabled = ombra
	l.light_specular = 0.6
	l.set_meta(&"risveglio_ignora", true)
	padre.add_child(l)
	return l


## Una lampada di smalto appesa a un filo.
func _lampada(nome: String, pos: Vector3, energia: float, ombra: bool) -> Node3D:
	var l := Node3D.new()
	l.name = nome
	l.position = pos
	add_child(l)
	var filo := _box(Vector3(0.012, 0.86, 0.012), Vector3(0, -0.43, 0), "gomma_nera", false, null, l)
	filo.name = "Filo"
	var piatto := MeshInstance3D.new()
	piatto.name = "Piatto"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.19
	cm.height = 0.13
	cm.cap_bottom = false
	piatto.mesh = cm
	var smalto := StandardMaterial3D.new()
	smalto.albedo_color = Color(0.12, 0.17, 0.16)
	smalto.roughness = 0.4
	smalto.cull_mode = BaseMaterial3D.CULL_DISABLED
	piatto.material_override = smalto
	piatto.position = Vector3(0, -0.90, 0)
	piatto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(piatto)
	var bulbo := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.07
	bulbo.mesh = sm
	var acceso := StandardMaterial3D.new()
	acceso.emission_enabled = true
	acceso.emission = CALDO
	acceso.emission_energy_multiplier = 5.0
	bulbo.material_override = acceso
	bulbo.position = Vector3(0, -0.93, 0)
	bulbo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(bulbo)
	# (il portalampada, dal piatto al bulbo)
	_box(Vector3(0.03, 0.09, 0.03), Vector3(0, -0.87, 0), "gomma_nera", false, null, l)
	var s := SpotLight3D.new()
	s.name = "Luce"
	s.position = Vector3(0, -0.90, 0)
	s.rotation_degrees.x = -90.0
	s.light_color = CALDO
	s.light_energy = energia
	s.spot_range = 7.0
	s.spot_angle = 64.0
	s.spot_angle_attenuation = 0.7
	s.shadow_enabled = ombra
	s.light_volumetric_fog_energy = 1.4
	s.set_meta(&"risveglio_ignora", true)
	l.add_child(s)
	return l


## Le luci: una lampada storta nel canyon sud che oscilla con la nave, una rossa in fondo, il caldo dal buco e dalla ghirlanda del covo, il
## neon blu della passerella nord, la spia del montacarichi. Dal boccaporto il rosa, solo quando passa lei.
func _luci() -> void:
	lampada = _lampada("LampadaStorta", Vector3(-26.2, SOFFITTO - 0.32, 26.1), 7.5, true)
	# nel canyon nord una sola, quasi spenta, dietro la svolta
	_lampada("LampadaNord", Vector3(-26.2, SOFFITTO - 0.32, 23.2), 5.0, false)
	_omni("LuceBuco", Vector3(-38.4, PIANO + 0.9, 26.3), CALDO, 3.0, 5.5)
	_omni("LuceCovo", Vector3(-41.2, PIANO + 2.2, 25.6), CALDO, 5.0, 6.0)
	# La stanza la racconta la luce che esce dal covo: la lama è larga come il buco, taglia i bancali e allunga i ripari, ed esce quando la
	# tenda di peluche cade. Dentro, un cerchio stretto sulla gabbia con la cassetta della tessera. (Scritte così si disegnano al 40%,
	# come ogni lampada bianca del gioco.)
	for q in [["LamaDalBuco", Vector3(-40.6, PIANO + 1.75, 26.15), Vector3(-33.5, PIANO, 25.6), 8.0, 34.0, 12.0, 1.0],
			["LuceCassa", Vector3(-40.7, -0.6, 25.2), Vector3(-42.5, PIANO + 1.5, 23.2), 7.0, 24.0, 7.0, 1.0]]:
		var l := SpotLight3D.new()
		l.name = q[0]
		l.light_color = CALDO
		l.light_energy = q[3]
		l.spot_angle = q[4]
		l.spot_range = q[5]
		l.spot_attenuation = q[6]
		l.spot_angle_attenuation = 0.6
		l.light_size = 0.03
		l.light_volumetric_fog_energy = 1.3
		l.shadow_enabled = true
		l.shadow_bias = 0.03
		l.set_meta(&"grafica_priorita_ombra", 1)
		l.set_meta(&"risveglio_ignora", true)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 14.0
		l.distance_fade_shadow = 12.0
		l.distance_fade_length = 4.0
		add_child(l)
		l.look_at_from_position(q[1], q[2], Vector3.UP)
	# il freddo: in fondo alla passerella nord un neon dei tecnici, appeso a due tiranti, che non riesce a restare acceso
	var n := PezziShow.neon(self, "NeonNord", Vector3(-28.7, PIANO + 3.25, 21.45), 0.0, Neon.Modalita.SFARFALLA, 3.2, 9.0, Color(0.55, 0.85, 1.0))
	(n.get_node(^"Luce") as OmniLight3D).omni_attenuation = 1.3
	for s: float in [-0.5, 0.5]:
		_box(Vector3(0.012, SOFFITTO - PIANO - 3.25 + 0.002, 0.012), Vector3(s, (SOFFITTO - PIANO - 3.25) * 0.5, 0), "metallo_grezzo", false, null, n)
	# e una rossa in fondo al canyon: dalla lampada storta si va verso di lei, e lì si gira
	PezziShow.rossa(self, "RossaCanyon", Vector3(-29.25, PIANO + 2.35, Z1), Vector3.FORWARD)
	rosa = _omni("RosaBoccaporto", Vector3(-32.9, ACQUA + 0.25, 25.3), ROSA, 0.0, 9.0, true)
	rosa.light_volumetric_fog_energy = 1.6
	_omni("SpiaMontacarichi", Vector3(-20.75, PIANO + 2.45, 21.5), Color(0.55, 1.0, 0.62), 0.75, 5.0)


func _process(delta: float) -> void:
	if film == null:
		return      # (sta ancora leggendo le texture dei muri)
	_t += delta
	_lei_passa()
	if lampada:
		lampada.rotation = Vector3(sin(_t * 0.62) * 0.09 + 0.05, 0, sin(_t * 0.47 + 1.0) * 0.12)


## Lei, prima della tessera, è solo il rosa che sale dal boccaporto e si infila fra le pile più vicine: niente di più
## (fra lo show e la conta ci vogliono quattro minuti di quiete).
func _lei_passa() -> void:
	var u := fmod(_t + OGNI - 9.0, OGNI)      # (la prima volta nove secondi dopo che la zona è accesa)
	passa = smoothstep(0.0, 1.4, u) * (1.0 - smoothstep(4.0, 5.6, u))
	if not lei_passa:
		passa = 0.0
		lume("b", Vector3(-32.9, PIANO + 0.2, 25.3), 2.6, ROSA, 0.0)
		if rosa:
			rosa.light_energy = move_toward(rosa.light_energy, 0.0, 0.05)
		return
	lume("b", Vector3(-30.9, PIANO + 0.1, 25.4), 2.2, ROSA, 1.6 * passa)
	if rosa:
		rosa.light_energy = 2.6 * passa
		rosa.visible = passa > 0.002


## Dove sono i «lumi» dietro i muri: [param quale] a, b o c.
func lume(quale: String, dove: Vector3, raggio: float, colore: Color, forza: float) -> void:
	film.set_shader_parameter("lume_%s_dove" % quale, Vector4(dove.x, dove.y, dove.z, raggio))
	film.set_shader_parameter("lume_%s" % quale, Vector3(colore.r, colore.g, colore.b) * forza)


## I checkpoint: in fondo allo scivolo, entrando nella sala, nel covo, con la tessera ripresa (gli ordini fra lo show, 159, e la serranda, 169).
func _checkpoint() -> void:
	var n := Node3D.new()
	n.name = "Checkpoint"
	add_child(n)
	for d in [["CheckpointCanyon", 162, Vector3(-26.1, PIANO, 28.8), Vector3(1.4, 2.2, 2.2), 0.0],
			["CheckpointPremi", 164, Vector3(-31.2, PIANO, 29.1), Vector3(1.0, 2.2, 1.6), 90.0],
			["CheckpointCovo", 166, Vector3(-38.0, PIANO, 26.0), Vector3(1.0, 2.2, 2.0), 90.0],
			["CheckpointTessera", 167, Vector3(-38.4, PIANO, 22.4), Vector3(0.1, 0.1, 0.1), 0.0]]:
		var c := Checkpoint.new()
		c.name = d[0]
		c.order = d[1]
		c.position = d[2] + Vector3.UP * 1.1
		_forma(d[3], Vector3.ZERO, c)
		var m := Marker3D.new()
		m.name = "Ripartenza"
		m.position = Vector3(0, -1.08, 0)
		m.rotation_degrees.y = d[4]
		c.add_child(m)
		c.spawn_point = m
		if d[1] == 167:
			# (non è un posto: lo fa scattare TesseraRubata quando la riprendi)
			c.monitoring = false
			checkpoint_tessera = c
		n.add_child(c)
