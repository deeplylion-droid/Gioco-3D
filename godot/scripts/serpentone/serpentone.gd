class_name Serpentone
extends Node3D
## Il Serpentone: i tubi dell'inseguimento allungati (docs/visione/reparti/torre_inseguimento.md, interventi 1, 2, 7, 11).
## I primi metri e gli ultimi di ogni tubo sono quelli di sempre; dietro una tenda di gomma, al nero, il giocatore passa
## nel tubo nuovo, che sta [constant LONTANO] metri più in là, e in fondo torna. Dentro si scivola su un binario
## ([BinarioTubo]); quello che succede lo dice la partitura (assets/ambiente/serpentone/partitura.json).
## Lo crea [SalaInseguimento] ([member SalaInseguimento.serpentone]); senza, tornano i tubi di prima.

signal entrato(tubo: String)
signal uscito(tubo: String)
signal evento(nome: String, tratto: Dictionary)
## Lei ti ha preso nel tubo ([param abbraccio]: in fondo, a braccia aperte). Si riparte da soli, senza ricaricare.
signal preso(abbraccio: bool)
signal ripartito(s: float)

## Le scene della 0.8.0 (decisione del direttore, 24 dicembre), un interruttore per una. Falso: quella scena torna com'era nella 0.7.0.
## La lampada davanti al viso di lei. Falso (DECISIONI 38): la luce le viene da dentro, dallo stato del corpo (CorpoLei).
const LAMPADA_VISO := false
const FARO := 2.6
const LUCE_DENTRO := 1.6
const IRIDE := 1.4
const ANELLO := true     ## l'anello di vetro sul mare
const BRACCIA := true    ## lei a braccia aperte in fondo allo scivolo
const SALUTO := true     ## lei alla grata: bussa e chiede «ancora?»
const CONTA := true      ## conta fino a dieci e la torre si spegne un piano per volta
const TEMPESTA := true   ## la lanterna di vetro e la pioggia nella torre
const FOTO := true       ## il flash nel tubo e il baracchino della foto ricordo
const DIR := "res://assets/ambiente/serpentone/"
const LONTANO := Vector3(1200.0, 420.0, 0.0)
const FRA_TUBI := Vector3(420.0, 0.0, 0.0)
## Quanto tubo si disegna davanti e dietro (m).
const VISTA := 62.0
const ROSA := Color(1.0, 0.24, 0.55)
## Lo strato delle mesh di lei che non fanno ombra nella sua luce (solo le mani la fanno).
const STRATO_LEI := 1 << 9

## Falso: lei nei tubi non entra (come prima del 24 dicembre).
@export var lei_nei_tubi := true

var sala: Node3D
var partitura := {}
var tubi := {}                       ## nome del tubo vecchio -> dizionario del tubo
var corsa: Corsa
var corda := CordaLei.new()
var binario: BinarioTubo
var ora := {}                        ## il tubo in cui si è adesso
var lei: MedusaAffacciata
var strozza: StrozzaTubo
var luce: SpotLight3D
var alone: OmniLight3D
var viso: OmniLight3D
var corpo: Node3D
## Il tempo dei tentativi: quante volte si è entrati nei tubi (per gli avvisi più lunghi la prima volta).
var entrate := 0
## Secondi dall'evento in corso.
var t_evento := 0.0
var ultimo_evento := ""

var fondo: FondoScivolo
var anello: AnelloMare
var ombrello: OmbrelloLei
## La foto ricordo (il flash alla fine dell'anello).
var foto: FotoRicordo
var hitbox: WaterHitbox
## Di spalle (intervento 5): falso, si resta girati in avanti e lei non affonda.
@export var spalle := true
## L'affondo in corso: da quando (s, -1 niente), quanto dura la finestra, e se è già finito.
var affondo_t := -1.0
var _finestra := 1.8
var _in_faccia := 0.0
var _respinta := 0.0
var _gira := 0.0
var _gonfiabile: Node3D
const AVVISO := 0.95         ## il canto muore, poi mezzo secondo di silenzio
const LITRI_FACCIA := 0.35
## Secondi da quando ti ha preso (-1: no).
var presa_t := -1.0
var _abbraccio := false
var _riparti_s := 0.0
var _riparti_v := 4.0
var _riparti_acqua := 10.0
const PRESA_DURA := 1.35

var _pezzi: PezziSerpentone
var _acqua_m := 0.0
var _segno_acqua := 1.0
var _acqua_k := 1.0
var _fianco := 0.0
var _uguali := 0.0
var _affondi := 0
var _davanti_s := 0.0
var _davanti_via := 0.0
var _voce: Node
var _voce_t := 0.0


static func risorse() -> Array:
	return [NastriPetto.MESH, DIR + "serpentone_tubi.res", DIR + "rumore.jpg", "res://shaders/serpentone/vetroresina.gdshader",
			"res://shaders/serpentone/tenda.gdshader", "res://shaders/serpentone/corsa_schermo.gdshader"]


## Un materiale per ogni shader nuovo, per il riscaldamento (RiscaldamentoShader.materiali, da SalaTorre): a metà corsa
## non si compila niente.
static func materiali_campione() -> Array[Material]:
	var out: Array[Material] = []
	for n in ["vetroresina", "tenda", "giunto", "scarico", "acrilico", "mare_notte", "muro_pioggia", "fiancata", "alone_fondo", "vetro_lanterna", "pioggia_vuoto", "niente", "schermo_foto"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/serpentone/%s.gdshader" % n)
		m.set_shader_parameter(&"rumore", load(DIR + "rumore.jpg"))
		out.append(m)
	return out


## Parte da un tratto (le partenze di prova di F9 e i test): il giocatore è già sdraiato nel tubo.
func parti_da(p: Player, tubo: String, tratto: String) -> void:
	for nome in tubi:
		var d: Dictionary = tubi[nome]
		if d["nome"] != tubo:
			continue
		for tr: Dictionary in d["dati"]["tratti"]:
			if tr["nome"] == tratto:
				entra(p, nome, float(d["inizio"]) + float(tr["s0"]) + 0.1, 9.0)
				return


## I passi della costruzione (SalaInseguimento li mette nella sua coda, uno per fotogramma).
func passi() -> Array:
	var out: Array = [_leggi]
	for i in 4:
		out.append(func(): _tubo(i))
	if BRACCIA: out.append(func():
		fondo = FondoScivolo.new()
		fondo.serp = self
		fondo.tubo = tubi["ins_A_tubo_3"]
		(fondo.tubo["radice"] as Node3D).add_child(fondo)
		fondo.costruisci())
	if ANELLO: out.append(func():
		anello = AnelloMare.new()
		anello.serp = self
		anello.tubo = tubi["ins_A_tubo_1"]
		(anello.tubo["radice"] as Node3D).add_child(anello)
		anello.costruisci()
		anello.visible = false)
	out.append_array([_corpo_ombra, _lei_crea, _lei_luci, func():
		corsa = Corsa.new()
		add_child(corsa)])
	return out


func _leggi() -> void:
	partitura = JSON.parse_string(FileAccess.get_file_as_string(DIR + "partitura.json"))
	if ResourceLoader.exists(DIR + "serpentone_tubi.res"):
		_pezzi = load(DIR + "serpentone_tubi.res")
	if _pezzi == null or _pezzi.firma != PezziSerpentone.firma_di(partitura):
		push_warning("Serpentone: le mesh dei tubi non sono di questa partitura, si rifanno (tools/serpentone_cuoci.gd)")
		_pezzi = null
	_uguali = 1.0 if bool(Corsa.opzione("riduci_lampi", false)) else 0.0


## Il tubo [param i] della partitura: la linea, le mesh coi materiali di ogni tratto e le due tende.
func _tubo(i: int) -> void:
	var g: Dictionary = partitura["tubi"][i]
	var vecchia := BinarioTubo.ricampiona(_linea_vecchia(String(g["tubo"])))
	var entra := int(float(g["sipario"]) / BinarioTubo.PASSO)
	var esce := vecchia.size() - 1 - int(float(g["uscita"]) / BinarioTubo.PASSO)
	var dopo := vecchia.slice(esce)
	if g.has("moncone"):
		dopo = PackedVector3Array()
		var ma := Vector3(g["moncone"][0][0], g["moncone"][0][1], g["moncone"][0][2])
		var mb := Vector3(g["moncone"][1][0], g["moncone"][1][1], g["moncone"][1][2])
		dopo = sala.global_transform * BinarioTubo.ricampiona(PackedVector3Array([ma, mb]))
	var locale := BinarioTubo.linea_da_tratti(g["tratti"], Transform3D.IDENTITY)
	var radice := Node3D.new()
	radice.name = String(g["nome"])
	add_child(radice)
	# (girato come il tubo di sempre al sipario: di là si guarda dalla stessa parte)
	var dir := vecchia[entra] - vecchia[entra - 1]
	radice.global_transform = Transform3D(Basis(Vector3.UP, Player._heading(dir)), LONTANO + FRA_TUBI * i)
	var nuova := PackedVector3Array()
	for p in locale:
		nuova.append(radice.global_transform * p)
	var d := {"nome": g["nome"], "tubo": g["tubo"], "indice": i, "radice": radice, "dati": g, "mesh": [], "materiali": [],
			"prima": vecchia.slice(0, entra + 1), "nuova": nuova, "dopo": dopo}
	d["inizio"] = entra * BinarioTubo.PASSO
	d["fine"] = d["inizio"] + (nuova.size() - 1) * BinarioTubo.PASSO
	var pezzi: Array = _pezzi.mesh[g["nome"]] if _pezzi else PezziSerpentone.pezzi_di(g["tratti"], locale)
	for tr: Dictionary in g["tratti"]:
		var m := materiale(tr, g["colori"])
		d["materiali"].append(m)
	for q: Array in pezzi:
		var mi := MeshInstance3D.new()
		mi.mesh = q[2]
		var k := 0
		while k < g["tratti"].size() - 1 and float(g["tratti"][k]["s1"]) <= float(q[0]) + 0.01:
			k += 1
		mi.material_override = d["materiali"][k]
		# (chiuso: la luce non esce e non entra)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		mi.extra_cull_margin = 0.2
		mi.visible = false
		mi.set_meta(&"s", Vector2(q[0], q[1]))
		radice.add_child(mi)
		d["mesh"].append(mi)
	_acqua_fondo(d, locale)
	_giunti(d, locale)
	tubi[String(g["tubo"])] = d
	var b := _binario_di(d)
	d["tende"] = [_tenda(b, d["inizio"], 0, self), _tenda(b, d["inizio"], 1, radice), _tenda(b, d["fine"], 1, radice), _tenda(b, d["fine"], 2, self)]
	radice.visible = false
	if g.has("moncone"):
		_moncone(d)


func _linea_vecchia(nome: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in sala.get("dati")["tubi"][nome]:
		out.append(sala.global_transform * SalaInseguimento.b(q))
	return out


## L'acqua vera sul fondo: una lingua bassa e veloce (ricetta della squadra acqua), 5,5 cm sopra la plastica.
func _acqua_fondo(d: Dictionary, l: PackedVector3Array) -> void:
	var b := BinarioTubo.new()
	b.aggiungi(l)
	var m: ShaderMaterial = (load("res://addons/acqua/materials/acqua_bassa_veloce.tres") as ShaderMaterial).duplicate()
	m.set_shader_parameter(&"velocita", 10.0)
	m.set_shader_parameter(&"fili", 1.0)
	# (tirata nel verso della corsa e con meno rilievo: se no fa gli anelli del legno)
	m.set_shader_parameter(&"stiro", 8.0)
	m.set_shader_parameter(&"onde_forza", 0.6)
	m.set_shader_parameter(&"refraction_strength", 0.12)
	d["acqua"] = m
	const ALTA := 0.055
	var largo := sqrt(BinarioTubo.RAGGIO * BinarioTubo.RAGGIO - (BinarioTubo.RAGGIO - ALTA) * (BinarioTubo.RAGGIO - ALTA)) + 0.012
	for tr: Dictionary in d["dati"]["tratti"]:
		if float(tr.get("acqua", 1.0)) < 0.5:
			continue
		var s0 := float(tr["s0"])
		while s0 < float(tr["s1"]) - 0.1:
			var s1 := minf(s0 + 12.0, float(tr["s1"]))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var n := int(ceilf((s1 - s0) / 0.5))
			for i in n + 1:
				var x := lerpf(s0, s1, float(i) / n)
				var f := b.telaio(x, 0)
				for k in 5:
					var u := (k - 2) * 0.5 * largo
					st.set_uv(Vector2(u, x))
					st.set_normal(f.y)
					st.set_tangent(Plane(f.x, 1.0))
					st.add_vertex(b.punto(x, 0) - f.y * (BinarioTubo.RAGGIO - ALTA) + f.x * u)
			for i in n:
				for k in 4:
					var q := i * 5 + k
					for w: int in [q, q + 5, q + 1, q + 1, q + 5, q + 6]:
						st.add_index(w)
			var mi := MeshInstance3D.new()
			mi.name = "AcquaFondo"
			mi.mesh = st.commit()
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			mi.set_meta(&"s", Vector2(s0, s1))
			(d["radice"] as Node3D).add_child(mi)
			d["mesh"].append(mi)
			s0 = s1


## I giunti veri: una flangia d'acciaio in rilievo con dodici viti ogni 2,4 m. Sono loro a fare la velocità.
func _giunti(d: Dictionary, l: PackedVector3Array) -> void:
	var b := BinarioTubo.new()
	b.aggiungi(l)
	var n := int(b.lunghezza / BinarioTubo.GIUNTO)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mesh_giunto()
	mm.instance_count = n
	for i in n:
		var x := (i + 1) * BinarioTubo.GIUNTO
		mm.set_instance_transform(i, Transform3D(b.telaio(x, 0), b.punto(x, 0)))
		# la stessa lampada della plastica (vetroresina.gdshader: una ogni 13 m, due ambra e una rossa)
		var k := floorf(x / 13.0)
		var dk := x - (k + 0.5) * 13.0
		var forza := 1.0
		var altra := Color(1.0, 0.06, 0.03)
		for tr: Dictionary in d["dati"]["tratti"]:
			if x < float(tr["s1"]):
				forza = float(tr.get("fuori", 1.0))
				if tr.has("lampada_b"):
					altra = Color(tr["lampada_b"][0], tr["lampada_b"][1], tr["lampada_b"][2])
				break
		var lampada := Color(1.0, 0.45, 0.16) if int(k) % 3 < 2 else altra
		mm.set_instance_color(i, lampada * (exp(-dk * dk / 7.0) * 1.5 * forza) + Color(0.02, 0.028, 0.036) * forza)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Giunti"
	mi.multimesh = mm
	(d["radice"] as Node3D).add_child(mi)


static var _giunto_mesh: ArrayMesh
static func _mesh_giunto() -> ArrayMesh:
	if _giunto_mesh:
		return _giunto_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# il profilo (raggio, avanti): un listello basso con gli spigoli smussati
	var pr := [Vector2(0.785, -0.055), Vector2(0.764, -0.045), Vector2(0.764, 0.045), Vector2(0.785, 0.055)]
	const N := 48
	for i in N:
		var a0 := TAU * i / N
		var a1 := TAU * (i + 1) / N
		for k in 3:
			var p := func(a: float, q: Vector2) -> Vector3: return Vector3(sin(a) * q.x, -cos(a) * q.x, q.y)
			var v := [p.call(a0, pr[k]), p.call(a1, pr[k]), p.call(a1, pr[k + 1]), p.call(a0, pr[k + 1])]
			var t2: Vector2 = pr[k + 1] - pr[k]
			var nn := Vector2(-t2.y, t2.x).normalized()
			for j: int in [0, 2, 1, 0, 3, 2]:
				var a := a0 if j == 0 or j == 3 else a1
				st.set_normal(Vector3(sin(a) * nn.x, -cos(a) * nn.x, nn.y))
				st.set_uv(Vector2(a / TAU * 8.0, pr[k].y))
				st.add_vertex(v[j])
	var vite := CylinderMesh.new()
	vite.top_radius = 0.014
	vite.bottom_radius = 0.017
	vite.height = 0.016
	vite.radial_segments = 6
	vite.rings = 0
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var r := Vector3(sin(a), -cos(a), 0)
		st.append_from(vite, 0, Transform3D(Basis(Quaternion(Vector3.UP, -r)), r * 0.757))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/serpentone/giunto.gdshader")
	st.set_material(m)
	_giunto_mesh = st.commit()
	return _giunto_mesh


## Il tubo spezzato che esce dal muro sopra la vasca 3: la fine di G3. Plastica rotta, flangia al muro, due catene.
func _moncone(d: Dictionary) -> void:
	var l: PackedVector3Array = d["dopo"]
	var m := materiale(d["dati"]["tratti"][-1], d["dati"]["colori"])
	var lungo := (l.size() - 1) * BinarioTubo.PASSO + 0.35
	m.set_shader_parameter(&"rotto_s", lungo)
	m.set_shader_parameter(&"fuori", 0.35)
	var mi := MeshInstance3D.new()
	mi.name = "Moncone"
	mi.mesh = PezziSerpentone.tubo(l, 0.0, lungo)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.20, 0.19, 0.18)
	ferro.metallic = 0.7
	ferro.roughness = 0.5
	var dir := (l[1] - l[0]).normalized()
	var to := TorusMesh.new()
	to.inner_radius = BinarioTubo.RAGGIO - 0.02
	to.outer_radius = BinarioTubo.RAGGIO + 0.16
	to.material = ferro
	var fl := MeshInstance3D.new()
	fl.name = "FlangiaMoncone"
	fl.mesh = to
	add_child(fl)
	# (contro il muro est: x 75,75 misurato)
	var u := (75.72 - l[0].x) / dir.x
	fl.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), l[0] + dir * u)
	for x: float in [2.4, 4.4]:
		var c := l[0] + dir * x
		var su := sala.global_position.y + float(sala.get("dati")["limiti"][5]) - c.y
		for z in [-1.0, 1.0]:
			var cil := CylinderMesh.new()
			cil.top_radius = 0.016
			cil.bottom_radius = 0.016
			cil.height = su
			cil.radial_segments = 6
			cil.material = ferro
			var mc := MeshInstance3D.new()
			mc.name = "Catena"
			mc.mesh = cil
			add_child(mc)
			mc.global_position = c + Vector3(0, su * 0.5, z * BinarioTubo.RAGGIO)
	d["materiale_moncone"] = m


## Il materiale di un tratto (colori, luci dello scafo, acqua).
func materiale(tr: Dictionary, colori: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/serpentone/vetroresina.gdshader")
	var c: Array = tr.get("colori", colori)
	m.set_shader_parameter(&"colore_a", Color(c[0][0], c[0][1], c[0][2]))
	m.set_shader_parameter(&"colore_b", Color(c[1][0], c[1][1], c[1][2]))
	m.set_shader_parameter(&"rumore", load(DIR + "rumore.jpg"))
	m.set_shader_parameter(&"fuori", float(tr.get("fuori", 1.0)))
	m.set_shader_parameter(&"acqua", float(tr.get("acqua", 1.0)))
	m.set_shader_parameter(&"uguali", _uguali)
	if tr.has("lampada_b"):
		m.set_shader_parameter(&"fuori_b", Color(tr["lampada_b"][0], tr["lampada_b"][1], tr["lampada_b"][2]))
	m.set_shader_parameter(&"grana_nrm", load("res://assets/ambiente/inseguimento/inseguimento_struttura_vetroresina_nrm.jpg"))
	return m


## La tenda di strisce di gomma a [param s] metri, nel pezzo [param k] del binario.
func _tenda(b: BinarioTubo, s: float, k: int, dove: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Tenda_%s_%d" % [String(dove.name), dove.find_children("Tenda_*", "MeshInstance3D", false, false).size()]
	mi.mesh = _mesh_tenda()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/serpentone/tenda.gdshader")
	m.set_shader_parameter(&"rumore", load(DIR + "rumore.jpg"))
	mi.material_override = m
	mi.extra_cull_margin = 1.5
	dove.add_child(mi)
	# (di qua dal sipario 15 cm prima, di là 15 cm dopo)
	var x := s - 0.15 if (k == 0 or (k == 1 and s > float(b.pezzi[1]["s0"]) + 1.0)) else s + 0.15
	mi.global_transform = Transform3D(b.telaio(x, k), b.punto(x, k))
	return mi


static var _tenda_mesh: ArrayMesh
static func _mesh_tenda() -> ArrayMesh:
	if _tenda_mesh:
		return _tenda_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 11
	const R := 0.765
	const RIGHE := 12
	var base := 0
	for i in N:
		var x0 := lerpf(-R, R, float(i) / N) - 0.012
		var x1 := lerpf(-R, R, float(i + 1) / N) + 0.012
		var z := 0.012 if i % 2 == 0 else -0.012
		var xm := clampf(maxf(absf(x0), absf(x1)), 0.0, R - 0.002)
		var alto := sqrt(R * R - xm * xm) + 0.02
		var lungo := alto + sqrt(R * R - xm * xm) - 0.03
		for j in RIGHE + 1:
			for xx in [x0, x1]:
				st.set_uv(Vector2((xx + R) / (2.0 * R), float(j) / RIGHE))
				st.set_uv2(Vector2(i, lungo))
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(clampf(xx, -R, R), alto - lungo * j / RIGHE, z))
		for j in RIGHE:
			var q := base + j * 2
			for w in [q, q + 1, q + 2, q + 1, q + 3, q + 2]:
				st.add_index(w)
		base += (RIGHE + 1) * 2
	# l'anello di ferro che le regge, incastrato nella parete del tubo (UV2.y = 0: non si piega)
	const G := 40
	for i in G:
		for q: Array in [[i, 0.735], [i + 1, 0.735], [i + 1, 0.80], [i, 0.735], [i + 1, 0.80], [i, 0.80]]:
			var a := TAU * float(q[0]) / G
			st.set_uv(Vector2(float(q[0]) / G, 0.0))
			st.set_uv2(Vector2(0, 0))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(sin(a), -cos(a), 0.0) * float(q[1]))
			st.add_index(base)
			base += 1
	_tenda_mesh = st.commit()
	return _tenda_mesh


func _binario_di(d: Dictionary) -> BinarioTubo:
	var b := BinarioTubo.new()
	b.aggiungi(d["prima"])
	b.aggiungi(d["nuova"])
	b.aggiungi(d["dopo"])
	# i tratti, coi metri dall'inizio di tutto; prima e dopo i sipari ci sono i tubi di sempre
	var v0 := float(d["dati"]["v0"])
	b.tratti.append({"nome": "bocca", "s0": 0.0, "s1": d["inizio"], "corrente": v0, "attrito": 0.9, "corda": 99.0})
	for tr: Dictionary in d["dati"]["tratti"]:
		var c := tr.duplicate()
		c["s0"] = float(tr["s0"]) + float(d["inizio"])
		c["s1"] = float(tr["s1"]) + float(d["inizio"])
		b.tratti.append(c)
	b.tratti.append({"nome": "fine", "s0": d["fine"], "s1": b.lunghezza + 1.0, "corrente": 3.0 if d["dati"].has("moncone") else 6.0, "attrito": 2.6 if d["dati"].has("moncone") else 1.2, "corda": 99.0})
	if d["dati"].has("moncone"):
		b.v_uscita = 2.4
	return b


# --- il corpo d'ombra e lei ---------------------------------------------------------------------------------

## Il corpo del giocatore che si vede solo come ombra (sdraiato, zaino, lancia). Provvisorio: quello vero è corpo.tscn
## della squadra mani.
func _corpo_ombra() -> void:
	corpo = Node3D.new()
	corpo.name = "CorpoOmbra"
	add_child(corpo)
	var caps := func(r: float, h: float, da: Vector3, a: Vector3) -> void:
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = maxf(h, da.distance_to(a) + r * 2.0)
		m.radial_segments = 12
		m.rings = 3
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		corpo.add_child(mi)
		mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, (a - da).normalized())), (da + a) * 0.5)
	caps.call(0.16, 0.0, Vector3(0, 0.20, 0.10), Vector3(0, 0.42, 0.24))         # busto
	caps.call(0.11, 0.0, Vector3(0, 0.62, 0.30), Vector3(0, 0.68, 0.31))         # testa
	caps.call(0.15, 0.0, Vector3(-0.08, 0.30, 0.42), Vector3(0.08, 0.30, 0.42))  # zaino
	caps.call(0.05, 0.0, Vector3(0.20, 0.46, 0.22), Vector3(0.34, 0.40, -0.05))  # braccio destro
	caps.call(0.045, 0.0, Vector3(0.34, 0.40, -0.05), Vector3(0.24, 0.50, -0.32))
	caps.call(0.022, 0.0, Vector3(0.22, 0.44, -0.10), Vector3(0.20, 0.62, -0.85)) # lancia
	caps.call(0.05, 0.0, Vector3(-0.20, 0.46, 0.22), Vector3(-0.42, 0.52, 0.02)) # braccio sinistro, sulla parete
	caps.call(0.04, 0.0, Vector3(-0.42, 0.52, 0.02), Vector3(-0.52, 0.72, -0.16))
	caps.call(0.075, 0.0, Vector3(0.10, 0.12, 0.0), Vector3(0.12, 0.16, -0.80))
	caps.call(0.075, 0.0, Vector3(-0.10, 0.12, 0.0), Vector3(-0.12, 0.16, -0.80))
	corpo.visible = false


func _lei_crea() -> void:
	if not lei_nei_tubi:
		return
	lei = MedusaAffacciata.new()
	lei.name = "LeiNelTubo"
	lei.model = LeiOblo.MODELLO
	lei.bell_material = LeiOblo.CAMPANA
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	lei.gocce = false
	lei.angolo_occhio = 24.0
	lei.animazione = &"inseguimento/incombe"
	lei.visible = false
	add_child(lei)
	var ap := lei.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.stop()
		ap.active = false
	var sk := lei.find_child("Skeleton3D", true, false) as Skeleton3D
	strozza = StrozzaTubo.new()
	strozza.name = "StrozzaTubo"
	sk.add_child(strozza)
	sk.move_child(strozza, 0)
	if lei._occhio:
		lei._occhio.active = false
	NastriPetto.su(lei)
	for m: MeshInstance3D in lei.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 6.0
		# (l'iride più accesa solo per questa lei: stesso shader, niente pipeline nuove)
		for q in m.get_surface_override_material_count():
			var mt := m.get_active_material(q) as ShaderMaterial
			if mt and mt.shader and mt.shader.resource_path.ends_with("medusa_occhio.gdshader"):
				mt = mt.duplicate()
				mt.set_shader_parameter(&"luce_iride", IRIDE)
				if m.material_override:
					m.material_override = mt
				else:
					m.set_surface_override_material(q, mt)
		# (le mani stanno anche sullo strato di tutti: sono le sole che fanno ombra nella sua luce)
		Strati.metti(m, STRATO_LEI | 1 if String(m.name).contains("Mani") else STRATO_LEI)


func _lei_luci() -> void:
	if lei == null:
		return
	# la sua luce, sopra l'asse: è quella che allunga la tua ombra davanti a te (solo il corpo d'ombra e le sue mani)
	luce = SpotLight3D.new()
	luce.name = "LuceDiLei"
	luce.light_color = ROSA
	luce.light_energy = 0.0
	luce.spot_angle = 42.0
	luce.spot_range = 45.0
	luce.spot_attenuation = 1.0
	luce.spot_angle_attenuation = 0.7
	luce.shadow_enabled = true
	luce.shadow_bias = 0.03
	luce.shadow_normal_bias = 0.8
	luce.shadow_caster_mask = 0xFFFFF & ~STRATO_LEI & ~2
	luce.light_specular = 0.35
	# (nasce a una spanna dalla sua fronte: le bruciava il ciuffo di rosso. Illumina il tubo e te, non lei)
	luce.light_cull_mask = 0xFFFFF & ~STRATO_LEI  # strati: fuori scena
	luce.light_volumetric_fog_energy = 0.7
	luce.set_meta(&"risveglio_ignora", true)
	luce.visible = false
	add_child(luce)
	# e quella dentro la campana, dietro la testa: il controluce
	alone = OmniLight3D.new()
	alone.name = "AloneDiLei"
	alone.light_color = ROSA
	alone.light_energy = 0.0
	alone.omni_range = 7.0
	alone.shadow_enabled = false
	alone.light_volumetric_fog_energy = 2.0
	alone.set_meta(&"risveglio_ignora", true)
	alone.visible = false
	add_child(alone)
	# il riempimento del viso, dal basso come con una torcia sotto il mento: vale solo per lei
	viso = OmniLight3D.new()
	viso.name = "VisoDiLei"
	viso.light_color = Color(1.0, 0.62, 0.78)
	viso.light_energy = 0.0
	viso.omni_range = 2.6
	viso.light_specular = 0.25
	viso.light_cull_mask = STRATO_LEI  # strati: fuori scena
	viso.light_volumetric_fog_energy = 0.0
	viso.set_meta(&"risveglio_ignora", true)
	viso.visible = false
	add_child(viso)
	hitbox = WaterHitbox.new()
	hitbox.name = "VisoNelTubo"
	var cs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.5
	cs.shape = sf
	hitbox.add_child(cs)
	add_child(hitbox)
	hitbox.global_position = LONTANO + Vector3.DOWN * 100.0
	hitbox.water_hit.connect(_getto_in_faccia)
	ombrello = OmbrelloLei.new()
	ombrello.name = "Ombrello"
	ombrello.serp = self
	add_child(ombrello)


# --- entrare e uscire ---------------------------------------------------------------------------------------

## A ogni passo, chiamato da SalaInseguimento: se il giocatore ha imboccato un tubo, lo prende il binario.
func guarda_ingresso(p: Player) -> void:
	if binario or p.binario or GameState.is_dying or corsa == null:
		return
	for nome in tubi:
		var d: Dictionary = tubi[nome]
		var l: PackedVector3Array = d["prima"]
		var c := p.global_position + Vector3.UP * 0.5
		if c.distance_squared_to(l[1]) > 9.0:
			continue
		var b: BinarioTubo = _binario_di(d)
		var s := b.s_vicino(c)
		if s < 0.7 or s > 4.0 or b.punto(s).distance_to(c) > 0.9:
			continue
		if p.velocity.dot(b.tangente(s)) < 0.3:
			continue
		entra(p, nome, s, maxf(p.velocity.dot(b.tangente(s)), 2.0), b)
		return


## Mette il giocatore nel tubo [param nome] a [param s] metri dall'inizio ([param v] m/s).
func entra(p: Player, nome: String, s := 0.7, v := 3.0, b: BinarioTubo = null) -> void:
	ora = tubi[nome]
	binario = b if b else _binario_di(ora)
	_riparti_s = s
	_riparti_v = v
	_monta(p, s, v)
	entrate += 1
	(ora["radice"] as Node3D).visible = true
	_mostra_vicini()
	entrato.emit(nome)


func _monta(p: Player, s: float, v: float) -> void:
	binario.sipario.connect(_su_sipario)
	binario.tratto_cambiato.connect(_su_tratto)
	binario.finito.connect(_su_finito)
	binario.parti(s, v)
	corda.distanza = 60.0
	ultimo_evento = ""
	presa_t = -1.0
	affondo_t = -1.0
	_respinta = 0.0
	_gira = 0.0
	_davanti_s = 0.0
	if ombrello and ombrello.attivo:
		ombrello.ferma()
		_lei_via()
	_segno_acqua = 1.0
	_acqua_k = 1.0
	_fianco = 0.0
	if fondo:
		fondo.azzera()
		if ora == fondo.tubo:
			binario.dritto_da = float(ora["inizio"]) + fondo.s_botola
	p.sali_sul_binario(binario)
	corsa.avvia(binario, p)
	corsa.bagnato = 0.35 if s < float(ora["inizio"]) else 1.0


## Presa: niente urlo e niente caricamento. Le mani ti arrivano ai lati del viso, il rosa, il nero; e stai già scivolando,
## dall'ultimo tratto «riparte» della partitura, col serbatoio di allora.
func _prendi(abbraccio := false) -> void:
	if presa_t >= 0.0 or GameState.is_dying:
		return
	presa_t = 0.0
	_abbraccio = abbraccio
	binario.libero = false
	corsa.stringi = 0.0
	GameState.morti_totali += 1
	GameState.salva_contatori()
	preso.emit(abbraccio)


func _riparti(p: Player) -> void:
	corsa.finisci()
	binario = _binario_di(ora)
	_monta(p, _riparti_s, _riparti_v)
	corda.distanza = maxf(binario.valore("corda", _riparti_s, 60.0) + 7.0, 18.0)
	corsa.sipario(0.30)
	if p.water_pack:
		p.water_pack.set_tank_amount(maxf(_riparti_acqua, 10.0))
	ripartito.emit(_riparti_s)


func _su_sipario(quale: int) -> void:
	corsa.sipario()
	corsa.bagnato = 1.0
	for i in [quale * 2, quale * 2 + 1]:
		(ora["tende"][i] as MeshInstance3D).set_meta(&"passata", binario.tempo)
	Audio.suona(&"tuffo", null, -8.0, 1.5)


func _su_tratto(d: Dictionary) -> void:
	if d.has("riparte") and presa_t < 0.0:
		_riparti_s = float(d["s0"])
		_riparti_v = binario.v
		var pl := GameState.player
		if pl and is_instance_valid(pl) and pl.water_pack:
			_riparti_acqua = pl.water_pack.tank_amount
	if not d.has("evento"):
		return
	ultimo_evento = String(d["evento"])
	t_evento = 0.0
	if ultimo_evento == "lei_entra":
		corda.distanza = minf(corda.distanza, float(d["corda"]) + 8.0)
	match ultimo_evento:
		"davanti":
			_davanti_s = binario.s + 36.0
			_davanti_via = 0.0
		"cuscino":
			_cuscino()
		"affondo":
			if spalle:
				# (chi riparte da qui è già girato all'indietro: il cuscino non c'è stato)
				var pl := GameState.player
				if pl and absf(wrapf(pl.yaw - Player._heading(binario.tangente(binario.s)), -PI, PI)) < 1.2 and _gira == 0.0:
					_gira = _quanto_girare(pl)
				affondo_t = 0.0
				_finestra = 2.6 if _affondi == 0 else 1.8
				_affondi += 1
				_in_faccia = 0.0
		"flash" when FOTO:
			corsa.flash()
			_fotografa()
			Audio.suona(&"torcia_accesa", null, 4.0, 1.7)
	evento.emit(ultimo_evento, d)


## Il gonfiabile incastrato scoppia e ti gira: da qui si scivola all'indietro.
func _cuscino() -> void:
	corda.distanza = minf(corda.distanza, 10.0)
	if not spalle:
		return
	Audio.suona(&"gonfiabile_colpito", null, 6.0, 0.8)
	corsa.schiaffo(0.7)
	var pl := GameState.player
	if pl and is_instance_valid(pl):
		_gira = _quanto_girare(pl)
	if not bool(Corsa.opzione("oscillazione_camera", true)):
		# senza giro: un battito di nero, e si è già voltati
		corsa.sipario(0.18)


## Quanto manca (rad, in senso antiorario) per guardare dritto indietro; niente se ci si è quasi.
func _quanto_girare(p: Player) -> float:
	var a := fposmod(Player._heading(binario.tangente(binario.s)) + PI - p.yaw, TAU)
	return 0.0 if a < 0.4 or a > TAU - 0.4 else a


## Il giro in 0,45 s (la sola volta che la camera la muoviamo noi).
func _gira_il_giocatore(p: Player, delta: float) -> void:
	if _gira <= 0.0:
		return
	binario.raddrizza = false
	var passo := minf(PI / 0.45 * delta, _gira)
	if not p.head_bob_enabled:
		passo = _gira
	_gira -= passo
	p.set_look(p.yaw + passo, lerpf(p.pitch, 0.05, 0.15))


## Canticchia mentre ti insegue; quando il canto muore, scatta.
func _canta(delta: float) -> void:
	_voce_t -= delta
	var c_e := lei != null and lei.visible and corda.distanza < 24.0 and binario.pezzo_di(binario.s) == 1
	if (affondo_t >= 0.0 or not c_e) and is_instance_valid(_voce):
		Audio.dissolvi(_voce, 0.35)
		_voce = null
		_voce_t = 1.2
	elif c_e and affondo_t < 0.0 and _respinta <= 0.0 and _voce_t <= 0.0:
		_voce = Audio.suona(&"lei_tunnel_canto", lei, -2.0, 1.08)
		_voce_t = 5.0


## L'affondo: il canto muore, mezzo secondo di silenzio, scatta. In faccia col getto: chiude l'occhio, cede cinque metri,
## e il rinculo ti lancia. Se la lasci fare te ne mangia quattro e mezzo.
func _affondo(delta: float) -> void:
	_canta(delta)
	_respinta = move_toward(_respinta, 0.0, delta / 0.9)
	if affondo_t < 0.0:
		return
	affondo_t += delta
	if affondo_t > AVVISO + _finestra:
		affondo_t = -1.0
		corda.colpo(CordaLei.AFFONDO)
		corsa.schiaffo(0.5)


func _getto_in_faccia(litri: float, _p: Vector3, _d: Vector3) -> void:
	if ombrello and ombrello.attivo:
		ombrello.colpita(litri)
		return
	if binario == null or presa_t >= 0.0 or _respinta > 0.0:
		return
	_in_faccia += litri
	if _in_faccia >= LITRI_FACCIA:
		_in_faccia = 0.0
		_respinta = 1.0
		affondo_t = -1.0
		corda.colpo(CordaLei.GETTO)
		binario.v += 2.0
		Audio.suona(&"lei_insegue_respinta", hitbox.global_position, 0.0, 1.1)


## Si scatta sotto il bianco del flash: il fotogramma lungo non si vede.
func _fotografa() -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or DisplayServer.get_name() == "headless":
		return
	if foto == null:
		foto = FotoRicordo.new()
		foto.name = "FotoRicordo"
		add_child(foto)
	foto.ricorda(p, binario, corda.distanza)
	foto.scatta()


## Fuori dal moncone: cadi di schiena, e lei dietro.
func _cadi() -> void:
	if not spalle or lei == null or ombrello == null:
		return
	var l: PackedVector3Array = ora["dopo"]
	var v: Dictionary = sala.get("dati")["vasche"][2]
	var r: Array = v["rett"]
	ombrello.avvia(l[-1], (l[-1] - l[-2]).normalized(), sala.global_position.y + float(v["acqua"]),
			Rect2(sala.global_position.x + r[0] + 1.5, sala.global_position.z - r[3] + 1.5, r[2] - r[0] - 3.0, r[3] - r[1] - 3.0))


func _su_finito() -> void:
	uscito.emit(String(ora["tubo"]))
	if ora["dati"].has("moncone"):
		_cadi.call_deferred()
	_smonta.call_deferred()


func _smonta() -> void:
	# (la chiede la fine del tubo, e nello stesso fotogramma il giocatore già libero)
	if ora.is_empty():
		return
	corsa.finisci()
	if anello:
		anello.spegni()
	(ora["radice"] as Node3D).visible = false
	_lei_via()
	corpo.visible = false
	binario = null
	ora = {}


func _lei_via() -> void:
	if hitbox:
		hitbox.global_position = LONTANO + Vector3.DOWN * 100.0
	if lei:
		lei.visible = false
		luce.visible = false
		alone.visible = false
		viso.visible = false


# --- a ogni passo -------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if binario == null:
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p) or p.binario != binario:
		# (morto, spostato da un checkpoint o dal menu di prova)
		_smonta()
		return
	t_evento += delta
	_acqua(delta)
	_mostra_vicini()
	_muovi_tende()
	if presa_t >= 0.0:
		presa_t += delta
		binario.v *= exp(-3.0 * delta)
		corda.distanza = lerpf(corda.distanza, 0.62, 1.0 - exp(-7.0 * delta))
		if presa_t > PRESA_DURA:
			_riparti(p)
		return
	_gira_il_giocatore(p, delta)
	_affondo(delta)
	if p.water_pack and not p.water_pack.is_spraying and binario.pezzo_di(binario.s) == 1:
		# l'acqua del tubo riempie la tanica da sola
		p.water_pack.set_tank_amount(minf(p.water_pack.tank_amount + 2.5 * delta, p.water_pack.tank_capacity))
	corda.passo(delta, binario.valore("corda", binario.s, 99.0))
	if corda.presa():
		_prendi()
	if fondo and ora == fondo.tubo:
		_in_fondo()


## Il buio e le braccia aperte: la strada si stringe mentre ti avvicini; aperta la botola, il binario va di lato.
func _in_fondo() -> void:
	var s := binario.s - float(ora["inizio"])
	corsa.stringi = 30.0 * smoothstep(fondo.s_botola - 36.0, fondo.s_botola - 8.0, s) * (1.0 - smoothstep(0.0, 0.8, fondo.apre))
	if fondo.aperta and s < fondo.s_botola:
		binario.dritto_da = INF
	elif not fondo.aperta and s > fondo.s_botola + 1.9:
		_prendi(true)


## L'acqua corre poco più svelta di te; nel risucchio si ferma, si ritira e torna indietro in salita.
func _acqua(delta: float) -> void:
	var vuole := 1.0
	if ultimo_evento == "risucchio" and t_evento > 0.8:
		vuole = -1.0
		_acqua_k = move_toward(_acqua_k, 0.0, delta / 2.2)
	else:
		_acqua_k = move_toward(_acqua_k, 1.0, delta / 0.7)
	_segno_acqua = move_toward(_segno_acqua, vuole, delta * 2.5)
	_acqua_m += (maxf(binario.v, 3.0) * 1.15) * _segno_acqua * delta


func _mostra_vicini() -> void:
	var s := binario.s - float(ora["inizio"])
	for mi: MeshInstance3D in ora["mesh"]:
		var q: Vector2 = mi.get_meta(&"s")
		mi.visible = q.y > s - VISTA and q.x < s + VISTA and not mi.get_meta(&"nascosto", false)


func _muovi_tende() -> void:
	var tende: Array = ora["tende"]
	var quando := [ora["inizio"], ora["inizio"], ora["fine"], ora["fine"]]
	for i in 4:
		var m: ShaderMaterial = (tende[i] as MeshInstance3D).material_override
		var d: float = float(quando[i]) - binario.s
		m.set_shader_parameter(&"apre", smoothstep(1.5, 0.1, d) if d > 0.0 else smoothstep(-2.2, -0.2, d))
		m.set_shader_parameter(&"tempo_da", binario.tempo - float((tende[i] as Node).get_meta(&"passata", 1000.0)))


## Fra lei e te adesso (m), 99 se non c'è.
func distanza() -> float:
	return corda.distanza if binario and lei_nei_tubi else 99.0


func _process(delta: float) -> void:
	if binario == null or ora.is_empty():
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	aggiorna_vista(delta)


## Quello che si vede: i materiali, lei, la sua luce, il corpo d'ombra (anche dalle prove, senza giocatore).
func aggiorna_vista(delta: float) -> void:
	if presa_t >= 0.0:
		corsa.presa(presa_t / PRESA_DURA)
	var f := Engine.get_physics_interpolation_fraction()
	var s := binario.s + (f - 1.0) * binario.v / Engine.physics_ticks_per_second
	var i0 := float(ora["inizio"])
	var gap := corda.distanza
	# nell'affondo si butta in avanti: la distanza che vedi scende fino a un metro e mezzo, poi torna quella della corda
	if affondo_t > AVVISO:
		gap = lerpf(gap, minf(gap, 1.7), smoothstep(0.0, _finestra * 0.85, affondo_t - AVVISO))
	var ls := s - gap
	# l'affiancata è lei davvero, nel tubo accanto; poi il silenzio; poi è davanti a te
	var accanto := lei != null and lei_nei_tubi and _fianco > 0.01
	var davanti := lei != null and lei_nei_tubi and _davanti_s > 0.0
	if accanto:
		ls = s + lerpf(-7.0, 1.3, smoothstep(0.0, 1.9, t_evento)) + 9.0 * smoothstep(3.0, 3.8, t_evento)
	if davanti:
		var manca := _davanti_s - s
		if manca < 7.0:
			# ti lascia arrivare a sette metri, poi scivola via all'indietro, più svelta di te
			_davanti_via += delta
			_davanti_s += (binario.v + 16.0 * minf(_davanti_via * 2.5, 1.0)) * delta
		elif _davanti_via > 0.0:
			_davanti_s += (binario.v + 16.0) * delta
		ls = _davanti_s
		if ls - s > 34.0 and _davanti_via > 0.0:
			_davanti_s = 0.0
			davanti = false
	var nel_tubo := binario.pezzo_di(s) == 1
	if anello and ora == anello.tubo:
		anello.aggiorna(delta, s - i0)
	var c_e := lei != null and lei_nei_tubi and nel_tubo and gap < 46.0 and ls > i0 - 3.0
	var forza := smoothstep(46.0, 34.0, gap) if c_e else 0.0
	if davanti:
		forza = smoothstep(33.0, 26.0, ls - s)
	# l'affiancata: lei è nel tubo accanto, la sua ombra ti supera piano e si ferma con l'occhio contro la plastica
	_fianco = move_toward(_fianco, 1.0 if ultimo_evento == "affiancata" and t_evento < 3.6 else 0.0, delta / 0.5)
	for m: ShaderMaterial in ora["materiali"]:
		m.set_shader_parameter(&"lei_s", ls - i0)
		m.set_shader_parameter(&"lei_forza", forza)
		m.set_shader_parameter(&"corsa_acqua", _acqua_m)
		m.set_shader_parameter(&"fianco_forza", _fianco)
		m.set_shader_parameter(&"lei_verso", -1.0 if davanti else 1.0)
	if ora.has("acqua"):
		(ora["acqua"] as ShaderMaterial).set_shader_parameter(&"accesa", smoothstep(9.0, 3.0, absf(ls - s)) if c_e or davanti else 0.0)
	if ultimo_evento == "risucchio":
		(ora["materiali"][0] as ShaderMaterial).set_shader_parameter(&"acqua", _acqua_k)
	corsa.buio = smoothstep(9.0, 2.5, gap) * 0.45 if c_e else 0.0
	if fondo and ora == fondo.tubo and s - i0 > fondo.s_botola - 42.0:
		_lei_in_fondo(delta, s - i0)
		return
	corpo.visible = c_e and not accanto
	if corpo.visible:
		var tl := binario.telaio(s)
		var su := Basis(tl.z, binario.th) * tl
		corpo.global_transform = Transform3D(su, binario.punto(s) - su.y * BinarioTubo.RAGGIO)
	if lei == null:
		return
	c_e = c_e or accanto or davanti
	lei.visible = c_e
	luce.visible = c_e
	alone.visible = c_e
	viso.visible = c_e and LAMPADA_VISO
	if not c_e:
		return
	strozza.verso = -1.0 if davanti else 1.0
	strozza.fianco = 1.75 if accanto else 0.0
	luce.shadow_caster_mask = STRATO_LEI if accanto else (0xFFFFF & ~STRATO_LEI & ~2)
	_posa_lei(delta, ls, 6.0 if accanto or davanti else gap, forza)
	var t := binario.telaio(ls, 1)
	if accanto:
		# la lampada è oltre lei: la plastica fa da schermo
		luce.global_position = binario.punto(ls - 0.4, 1) - t.x * 4.6 + t.y * 0.2
		luce.look_at(binario.punto(ls + 0.1, 1), Vector3.UP)
		luce.light_energy = 14.0 * _fianco
		luce.spot_range = 9.0
		alone.light_energy = 0.0
		viso.light_energy = 0.0
	elif davanti:
		luce.global_position = binario.punto(ls - 0.35, 1) + t.y * 0.30
		luce.look_at(binario.punto(ls - 9.0, 1), Vector3.UP)
		alone.global_position = binario.punto(ls + 1.2, 1)
		viso.global_position = binario.punto(ls - 0.95, 1) - t.y * 0.45


## La luce di dentro: lo stato del suo corpo (CorpoLei.STATI). Nel tubo ha fame, quando affonda è furiosa, alla fine è tenera.
func sente(nome: StringName, secondi := 0.6) -> void:
	var c := CorpoLei.di(lei)
	if c:
		c.segue_umore = false
		if c.nome_stato == nome and c._sopra.has(&"faro"):
			return
		c.stato(nome, secondi)
		# (qui è sempre in controluce: l'anello dell'occhio e i canali devono bucare il buio da soli)
		c.mette(&"faro", FARO, secondi)
		c.mette(&"luce", LUCE_DENTRO, secondi)


func _posa_lei(delta: float, ls: float, gap: float, forza: float) -> void:
	sente(&"furiosa" if affondo_t > AVVISO else &"affamata", 0.35)
	strozza.modo = StrozzaTubo.Modo.TUBO
	strozza.binario = binario
	strozza.pezzo = 1
	strozza.s = ls
	strozza.tempo += delta
	strozza.fase = fposmod(strozza.fase + delta * (0.0 if affondo_t > 0.3 else 1.0) * lerpf(1.15, 0.75, smoothstep(4.0, 16.0, gap)), 1.0)
	# il canticchiare dondola la testa; muore nell'avviso dell'affondo, e resta tutta ferma
	var canta := 1.0 if affondo_t < 0.0 else 1.0 - smoothstep(0.0, 0.35, affondo_t)
	strozza.dondolo = canta
	strozza.allungo = lerpf(0.35, 1.0, canta)
	strozza.scatto = smoothstep(AVVISO, AVVISO + 0.35, affondo_t) if affondo_t > 0.0 else 0.0
	strozza.respinta = smoothstep(0.0, 0.25, _respinta)
	hitbox.global_position = binario.punto(ls + 0.35, 1)
	var cam := get_viewport().get_camera_3d()
	if cam:
		strozza.bersaglio = cam.global_position
	var t := binario.telaio(ls, 1)
	lei.global_position = binario.punto(ls, 1)
	luce.global_position = binario.punto(ls + 0.35, 1) + t.y * 0.30
	luce.look_at(binario.punto(ls + 9.0, 1) + t.y * 0.1, Vector3.UP)
	luce.light_energy = 5.0 * forza
	luce.spot_range = 12.0
	alone.global_position = binario.punto(ls - 1.2, 1)
	alone.light_energy = 0.7 * forza
	viso.global_position = binario.punto(ls + 0.95, 1) - t.y * 0.45
	viso.light_energy = 0.55 * forza


## Lei in fondo allo scivolo: ferma, dritta nella bocca, a braccia aperte.
func _lei_in_fondo(delta: float, s: float) -> void:
	corpo.visible = false
	fondo.aggiorna(delta, s)
	if lei == null:
		return
	lei.visible = true
	luce.visible = false
	alone.visible = false
	viso.visible = LAMPADA_VISO
	sente(&"tenera", 0.1)
	strozza.modo = StrozzaTubo.Modo.APERTE
	strozza.tempo += delta
	strozza.posto = fondo.posto_lei()
	var vicino := smoothstep(fondo.s_botola - 9.0, fondo.s_botola + 0.5, s)
	strozza.apertura = 1.0
	strozza.chiama = 1.0 - smoothstep(0.75, 1.0, vicino)
	strozza.stringe = maxf(fondo.stringe, smoothstep(0.0, 0.5, presa_t) if presa_t >= 0.0 else 0.0)
	strozza.protesa = vicino
	var cam := get_viewport().get_camera_3d()
	if cam:
		strozza.bersaglio = cam.global_position
	lei.global_position = strozza.posto.origin
	viso.global_position = strozza.posto * Vector3(0.0, 3.35, 1.25)
	viso.light_energy = 0.10 + 0.34 * vicino
