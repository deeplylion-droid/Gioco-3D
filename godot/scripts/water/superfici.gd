class_name Superfici
extends RefCounted
## Di che materia è una cosa: un posto solo per tutto il gioco (l'impatto del getto, i passi, il richiamo).
##   Superfici.di(corpo, normale)   # &"metallo", &"grata", &"vetro", &"piastrella", &"gomma", &"tessuto", &"legno",
##                                  # &"cemento", &"lei", &"scivolo", &"acqua"; &"" se non si capisce
## Vale prima la meta "superficie" del corpo; se non c'è, si capisce dal nome del corpo e da quelli dei materiali della sua
## mesh ([constant PAROLE]). Se il corpo è di una materia sola la meta si scrive lì, e la volta dopo è già pronta. I
## corpi grandi con dentro di tutto (la struttura di una zona) si decidono ogni volta dalla direzione: dove si cammina
## conta il pavimento, sui fianchi il muro.
## Per una stanza nuova basta dare ai materiali un nome che dica che cosa sono.

const META := &"superficie"
## In ordine: vince la prima parola trovata nel nome (minuscolo).
const PAROLE := [
	["lei", ["m_pelle", "m_tentacoli", "m_campana", "m_fauce"]],
	["scivolo", ["scivolo_canna"]],
	["grata", ["grata", "griglia", "grigliato", "rete_grata", "gabbia"]],
	["vetro", ["vetro", "oblo", "schermo", "monitor", "lampada", "lampadina", "neon", "specchio", "globo"]],
	["tessuto", ["asciugamano", "velluto", "tessuto", "tenda", "corda", "mocio_frange", "carta", "poster", "manifesto",
			"disegn", "scatolon", "manichetta_tela", "sacchi", "lettino", "lettini", "materassini", "orsacchiotto",
			"bandierina", "rete"]],
	["gomma", ["gomma", "gonfiabil", "pallon", "pallone", "paperella", "salvagente", "bracciol", "ciabatta", "ciambella",
			"tubi_galleggianti", "delfino", "balena", "coccodrillo", "tsc", "gioco", "plastica", "bidone", "tanica",
			"cassa_tubi", "casse", "fusti", "paletta", "secchiello", "maschera", "scivol", "struttura_gioco", "fungo",
			"caramella", "cestino", "cono"]],
	["metallo", ["metall", "acciaio", "ferro", "inox", "lamier", "rame", "ottone", "ruggine", "tubo", "tubi", "portone",
			"portello", "paratia", "paratie", "porta", "quadro", "armadiett", "scaffal", "carrello", "transpallet",
			"turbina", "valvola", "volantino", "leva", "pompa", "pompe", "secchio", "estintore", "manometr", "collettore",
			"condotto", "corrimano", "lampione", "tornello", "sprinkler", "filtro", "cannoncino", "cartello", "zinco",
			"smalto", "cromo", "piolo", "cavo_acciaio", "giallo_sicurezza", "bersaglio", "plafoniera", "ombrellon",
			"rastrelliera", "attuatore", "architrave"]],
	["legno", ["legno", "panca", "scrivania", "bacheca", "sedia"]],
	["piastrella", ["piastrell", "pavimento", "parete", "vasca", "zoccolo", "bordo", "scacchi", "fascia", "strisce",
			"fregio", "ceramica", "bimbi", "piedistallo", "cordolo", "canaletta", "pav"]],
	["cemento", ["cemento", "intonaco", "muro", "soffitto", "malta", "roccia", "stanza", "conchiglia", "torre", "statua"]],
]
const DA_TERRA := [&"grata", &"piastrella", &"metallo", &"cemento", &"legno", &"tessuto", &"gomma", &"vetro"]
const DA_MURO := [&"piastrella", &"cemento", &"metallo", &"vetro", &"gomma", &"grata", &"legno", &"tessuto"]

static var _nomi := {}
## corpo (id) -> le materie della sua mesh, per i corpi misti.
static var _miste := {}


## La materia dal nome di un materiale o di un oggetto.
static func dal_nome(nome: String) -> StringName:
	if _nomi.has(nome):
		return _nomi[nome]
	# (parola per parola, dall'inizio: "rete" non deve trovarsi in "parete"; quelle col trattino si cercano intere)
	var n := nome.to_lower()
	var pezzi := n.replace(".", "_").replace("-", "_").split("_", false)
	var r := &""
	for riga: Array in PAROLE:
		for parola: String in riga[1]:
			var si := false
			if parola.contains("_"):
				si = n.contains(parola)
			else:
				for q in pezzi:
					si = si or q.begins_with(parola)
			if si:
				r = StringName(riga[0])
				break
		if r != &"":
			break
	_nomi[nome] = r
	return r


static func di(cosa: Object, normale := Vector3.UP) -> StringName:
	if cosa == null or not is_instance_valid(cosa) or not cosa is Node:
		return &""
	if cosa.has_meta(META):
		return cosa.get_meta(META)
	var n := cosa as Node
	if n.is_in_group(&"water_catchers"):
		return &"acqua"
	if n is WaterHitbox:
		return _del_bersaglio(n)
	var id := n.get_instance_id()
	var lista: Array
	if _miste.has(id):
		lista = _miste[id]
	else:
		lista = _materie(n)
		if lista.size() <= 1:
			var una: StringName = lista[0] if lista.size() == 1 else &""
			n.set_meta(META, una)
			return una
		_miste[id] = lista
	for m: StringName in (DA_TERRA if normale.y > 0.6 else DA_MURO):
		if lista.has(m):
			return m
	return lista[0]


## Un bersaglio è della materia della cosa a cui sta attaccato (il viso di lei, una turbina, un disco).
static func _del_bersaglio(n: Node) -> StringName:
	var p := n.get_parent()
	var r := &""
	for i in 3:
		if p == null or p is Window:
			break
		if p is MedusaAffacciata:
			r = &"lei"
			break
		if p.has_meta(META):
			r = p.get_meta(META)
			break
		r = dal_nome(String(p.name))
		if r != &"":
			break
		p = p.get_parent()
	n.set_meta(META, r)
	return r


static func _materie(corpo: Node) -> Array:
	var r: Array = []
	var padre := corpo.get_parent()
	var mesh: Array[MeshInstance3D] = []
	if corpo is MeshInstance3D:
		mesh.append(corpo)
	if padre is MeshInstance3D:
		mesh.append(padre)
	else:
		# (i corpi costruiti dal codice hanno la mesh come figlia)
		for c in corpo.get_children(true):
			if c is MeshInstance3D and (c as MeshInstance3D).visible:
				mesh.append(c)
	# Il nome del corpo, se dice la materia, vale più dei materiali di una mesh fusa con le altre.
	var dal_corpo := dal_nome(String(corpo.name))
	for mi in mesh:
		if mi.mesh == null:
			continue
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k)
			if m == null:
				continue
			var nome := m.resource_name if m.resource_name != "" else m.resource_path.get_file()
			var s := dal_nome(nome)
			if s != &"" and not r.has(s):
				r.append(s)
	if dal_corpo != &"" and (r.is_empty() or r.size() > 1 and r.has(dal_corpo)):
		return [dal_corpo]
	return r
