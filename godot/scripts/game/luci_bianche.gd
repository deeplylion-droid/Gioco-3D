class_name VarianteLuci
extends Node
## Le luci bianche al 40% (provate come variante nella v0.3.9; scelta dell'utente del 23 ottobre: "le luci a 40%
## vanno bene quindi via la scelta e restano così"): tutte le luci bianche e
## bianco-calde più deboli di [member fattore]; le rosse e le altre colorate (verdi delle uscite e del lettore,
## rosa e viola di Jilly, blu) restano com'erano. Con le luci scendono l'emissione dei materiali bianchi delle
## lampade (lampadine, neon, plafoniere) e l'energia del VoxelGI cotto.
##
## Il fattore si applica solo per il disegno: appena prima di disegnare un fotogramma
## (RenderingServer.frame_pre_draw) l'energia diventa base × fattore, subito dopo (frame_post_draw) torna la
## base. Così gli script che scrivono o leggono light_energy ed emission_energy_multiplier (sfarfallio, flash,
## luci_risveglio, bava_rosa, neon, il menu...) lavorano sempre sui valori pieni e il fattore resta su tutto
## quello che si vede, anche sulle luci che cambiano da sole.
##
## Il fattore viene dall'impostazione di progetto gioco/luci_bianche (0,4) ed è fisso: niente tasto, niente scelta.
## Gli strumenti che vogliono le luci piene (confronti, misure) usano imposta(1.0). Con fattore 1 non fa niente.

signal fattore_cambiato(fattore: float)

## Il fattore di serie (gioco/luci_bianche).
const FATTORE_VARIANTE := 0.4
const IMPOSTAZIONE := "gioco/luci_bianche"
## Una luce è bianca se la sua saturazione è al più SAT_BIANCA; bianco-calda se la tinta è fra arancio e giallo
## (TINTA_CALDA, in giri di ruota) e la saturazione al più SAT_CALDA (le lampadine a incandescenza, le lampade da
## lavoro). Le altre (rosse, verdi, rosa, viola, blu) sono colorate.
const SAT_BIANCA := 0.30
const SAT_CALDA := 0.76
const TINTA_CALDA := Vector2(0.045, 0.17)
## Emissione: i materiali con l'emissione accesa (almeno questa energia) e di colore bianco o bianco-caldo, solo
## delle lampade vere (vedi _lampada).
const EMISSIONE_MINIMA := 0.3
## Jilly, le creature, le statue e gli oggetti di gioco (indizi, Polaroid, keycard, lettori, pulsanti, schermi)
## restano com'erano, luci comprese: un nodo con un antenato che ha questi pezzi nel nome (minuscolo), o che è un
## Interactable o una Polaroid.
const ESCLUSI := ["medusa", "jilly_", "bambin", "agnello", "squalo", "mostro", "statua", "polpo", "creatur",
	"polaroid", "keycard", "tessera", "lettore", "pulsante", "schermo", "monitor", "crt", "negatoscopio", "geyser"]
## Non sono lampade ma scendono anche loro (l'utente: "il disegno sull'acquario abbassalo pure").
const ANCHE := ["disegno_carta"]
## Una lampada: mesh o materiale con uno di questi pezzi nel nome, o una mesh piccola (al più LAMPADA_MAX m) vicina a una
## Light3D (la luce è sua figlia o sorella, o figlia di uno dei due antenati sopra).
const NOMI_LAMPADA := ["lamp", "neon", "plafon", "globo", "bulb", "applique", "faro", "fanale", "lantern", "luce",
	"light", "bulbo", "tubo_t8", "insegna_lumin", "cartello_lumin"]
const LAMPADA_MAX := 2.5
## Un nome con un colore vince sulla tinta: il neon giallo delle insegne è un'insegna colorata, non una lampada bianca.
const NOMI_COLORATI := ["giallo", "gialla", "rosa", "rosso", "rossa", "verde", "azzurr", "blu", "viola", "arancio"]

## Il fattore delle luci bianche adesso (1 = piene).
var fattore := 1.0
## Solo per le prove (tests/luce/bilancio.gd): tutte le lampade per tanto.
var prova := 1.0

var _luci: Array[Light3D] = []
var _materiali: Array[BaseMaterial3D] = []
# i nodi, non i loro dati: una VoxelGIData tenuta qui restava in memoria video (da 31 a 526 MB) anche con la zona liberata
var _gi: Array[VoxelGI] = []
var _visti := {}                    # oggetti già raccolti (instance id -> true)
var _base_luci: Array = []          # le luci toccate in questo fotogramma, e la loro energia
var _base_energie := PackedFloat64Array()
var _base_materiali: Array = []     # i materiali, e la loro emissione
var _base_emissioni := PackedFloat64Array()
var _base_gi: Array = []            # [VoxelGIData, energia]
var _collegato := false
# per rileggere i materiali (cambiano anche senza nodi nuovi). Senza tipo: tiene anche le geometrie appena liberate,
# finché _process non le dimentica (in un Array tipizzato spostarle dava "invalid (previously freed?) object instance")
var _geometrie: Array = []
var _prossima := 0
var _giro := 0
## In quanti fotogrammi si fa il giro delle lampade, e quello di tutto il resto.
const SVELTE := 8
const CON_COMODO := 60
## Entrate da poco, ancora da guardare. Come _geometrie, senza tipo (anche _forse).
var _nuove: Array = []
## Quelle che possono essere lampade ([method _forse_lampada]).
var _forse: Array = []
var _prossima_forse := 0
var _guardate := {}                 # geometria (instance id) -> sta già in _forse
## I materiali delle lampade che adesso non sono accesi, per id: tenerli vorrebbe dire tenere anche le loro texture. E una geometria di ognuno.
var _spente: Array[int] = []
var _prossima_spenta := 0
var _di_chi := {}
var _noti := {}                     # materiali già visti addosso a una lampada (instance id)
# Quello che si dimentica quando un nodo viene liberato (morte e ripartenza, zone scaricate): senza, a ogni ripartenza
# restavano 2.400 geometrie, 287 luci e 89 materiali della sala vecchia, +4 MB e +91 oggetti per morte
# (test_memoria_morti, 28 ottobre). Ogni geometria si ricorda i materiali che ha messo in [member _materiali], e un
# materiale si toglie quando non lo usa più nessuna geometria viva.
var _mat_di := {}                   # geometria (instance id) -> instance id dei suoi materiali raccolti
var _usi := {}                      # materiale (instance id) -> quante geometrie vive lo usano


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	imposta(float(ProjectSettings.get_setting(IMPOSTAZIONE, FATTORE_VARIANTE)))


## Cambia il fattore. Con 1 smette di toccare le luci (e rimette le basi).
func imposta(f: float) -> void:
	f = clampf(f, 0.0, 1.0)
	if is_equal_approx(f, fattore) and (_collegato == (f < 1.0)):
		return
	fattore = f
	var attivo := fattore < 1.0
	if attivo and not _collegato:
		_collegato = true
		RenderingServer.frame_pre_draw.connect(applica)
		RenderingServer.frame_post_draw.connect(ripristina)
		get_tree().node_added.connect(_su_nodo)
		_raccogli(get_tree().root)
	elif not attivo and _collegato:
		_collegato = false
		ripristina()
		RenderingServer.frame_pre_draw.disconnect(applica)
		RenderingServer.frame_post_draw.disconnect(ripristina)
		get_tree().node_added.disconnect(_su_nodo)
	fattore_cambiato.emit(fattore)


func _process(_delta: float) -> void:
	if not _collegato:
		return
	# i materiali cambiano anche senza nodi nuovi (una lampada spenta e riaccesa, un material_override, una lampada accesa dopo). Rileggere
	# tutto a ogni giro era il lavoro più lungo del gioco: ora si guardano le geometrie nuove, poi in 8 fotogrammi i materiali delle lampade
	# spente (si sono accese?) e i vestiti delle lampade (ne hanno uno mai visto?), e tutto il resto con comodo, in un secondo
	for k in mini(120, _nuove.size()):
		var g = _nuove.pop_back()
		if is_instance_valid(g) and (g as GeometryInstance3D).is_inside_tree():
			_materiali_di(g)
			_forse_lampada(g)
	for k in ceili(_spente.size() / float(SVELTE)):
		_prossima_spenta += 1
		if _prossima_spenta >= _spente.size():
			_prossima_spenta = 0
		var b := instance_from_id(_spente[_prossima_spenta]) as BaseMaterial3D
		if b and not _visti.has(_spente[_prossima_spenta]) and (not b.emission_enabled or b.emission_energy_multiplier < EMISSIONE_MINIMA):
			continue
		# (accesa, già raccolta da un'altra strada, o liberata: qui non serve più)
		var mid := _spente[_prossima_spenta]
		var g := instance_from_id(int(_di_chi.get(mid, 0))) as GeometryInstance3D
		_di_chi.erase(mid)
		_spente[_prossima_spenta] = _spente[-1]
		_spente.remove_at(_spente.size() - 1)
		if b and g and g.is_inside_tree():
			_materiali_di(g)
		else:
			_noti.erase(mid)      # (se lo porta anche un'altra lampada, lo rimette lei)
		if _spente.is_empty():
			break
	for k in ceili(_forse.size() / float(SVELTE)):
		_prossima_forse += 1
		if _prossima_forse >= _forse.size():
			_prossima_forse = 0
		var g = _forse[_prossima_forse]
		if not is_instance_valid(g):
			_forse[_prossima_forse] = _forse[-1]
			_forse.pop_back()
			if _forse.is_empty():
				break
		elif _veste_nuova(g) and (g as GeometryInstance3D).is_inside_tree():
			_materiali_di(g)
			_forse_lampada(g)
	for k in ceili(_geometrie.size() / float(CON_COMODO)):
		_prossima += 1
		if _prossima >= _geometrie.size():
			_prossima = 0
			_giro += 1
		var g = _geometrie[_prossima]
		if not is_instance_valid(g):
			_dimentica(_prossima)
			if _geometrie.is_empty():
				break
			continue
		# (fuori dall'albero, per esempio la sala vecchia mentre si ricarica, la posizione non si legge)
		if (g as GeometryInstance3D).is_inside_tree():
			_materiali_di(g)
			if (_prossima + _giro) % 16 == 0:
				_forse_lampada(g)
	# le luci liberate (applica le toglie solo quando si disegna)
	for i in range(_luci.size() - 1, -1, -1):
		if not is_instance_valid(_luci[i]):
			_luci.remove_at(i)
	# e i volumi (senza schermo applica non li toglie: +7 a ogni morte)
	for i in range(_gi.size() - 1, -1, -1):
		if not is_instance_valid(_gi[i]):
			_gi.remove_at(i)
	for id in _luci_morte():
		_visti.erase(id)
		_esclusi_cache.erase(id)
		_nomi.erase(id)


## Gli id delle luci raccolte che non ci sono più (si tengono a parte: un oggetto liberato non ha più il suo id).
var _id_luci := {}                  # luce (instance id) -> true


func _luci_morte() -> Array:
	var morte: Array = []
	if _id_luci.size() == _luci.size():
		return morte
	var vive := {}
	for l in _luci:
		vive[l.get_instance_id()] = true
	for id in _id_luci:
		if not vive.has(id):
			morte.append(id)
	for id in morte:
		_id_luci.erase(id)
	return morte


## Dimentica la geometria liberata in [param i] di [member _geometrie] (al suo posto va l'ultima) e i materiali che
## non usa più nessuno.
func _dimentica(i: int) -> void:
	var id := _id_geometrie[i]
	_geometrie[i] = _geometrie[-1]
	_id_geometrie[i] = _id_geometrie[-1]
	_geometrie.remove_at(_geometrie.size() - 1)
	_id_geometrie.remove_at(_id_geometrie.size() - 1)
	_visti.erase(id)
	_esclusi_cache.erase(id)
	_guardate.erase(id)
	for mid in _mat_di.get(id, []):
		_usi[mid] = int(_usi.get(mid, 1)) - 1
		if int(_usi[mid]) <= 0:
			_usi.erase(mid)
			_visti.erase(mid)
			_noti.erase(mid)
			for j in range(_materiali.size() - 1, -1, -1):
				if _materiali[j] == null or _materiali[j].get_instance_id() == mid:
					_materiali.remove_at(j)
	_mat_di.erase(id)


## Gli id di [member _geometrie], nello stesso ordine (una geometria liberata non ha più il suo).
var _id_geometrie: Array[int] = []


## Tutte le luci del gioco raccolte finora (anche liberate: si controlla con is_instance_valid). Solo da leggere.
func luci() -> Array[Light3D]:
	return _luci


## Prima del disegno: le bianche a base × fattore.
func applica() -> void:
	if not _base_luci.is_empty() or not _base_materiali.is_empty() or not _base_gi.is_empty():
		ripristina()
	for i in range(_luci.size() - 1, -1, -1):
		var l := _luci[i]
		if not is_instance_valid(l):
			_luci.remove_at(i)
			continue
		var f := _fattore_di(l) * prova
		if is_equal_approx(f, 1.0):
			continue
		var e := l.light_energy
		_base_luci.append(l)
		_base_energie.append(e)
		l.light_energy = e * f
	for i in range(_materiali.size() - 1, -1, -1):
		var m := _materiali[i]
		if m == null:
			_materiali.remove_at(i)
			continue
		if not m.emission_enabled or not is_bianca(m.emission):
			continue
		var e := m.emission_energy_multiplier
		_base_materiali.append(m)
		_base_emissioni.append(e)
		m.emission_energy_multiplier = e * fattore
	var gi_visti := {}
	for i in range(_gi.size() - 1, -1, -1):
		if not is_instance_valid(_gi[i]):
			_gi.remove_at(i)
			continue
		var d := _gi[i].data
		if d and not gi_visti.has(d):
			gi_visti[d] = true
			_base_gi.append([d, d.energy])
			d.energy *= fattore


## Per quanto si moltiplica la luce [param l]: le bianche delle lampade per [member fattore]. Quelle della regia (la meta
## "ruolo_luce" di RegiaLuce: chiave, contro, accento) hanno l'energia che si vede, e non si toccano; le pratiche sono lampade
## come le altre. Con la meta "luce_piena" (i fulmini) non si tocca; con "luce_cuore" (0..1) batte col cuore di lei.
func _fattore_di(l: Light3D) -> float:
	if l.has_meta(&"luce_piena"):
		return 1.0
	# le luci di lei battono tutte insieme: la meta dice quanto ne resta fra un colpo e l'altro
	if l.has_meta(&"luce_cuore"):
		return LuceDiLei.pulsa(float(l.get_meta(&"luce_cuore")), 1.0)
	if l.get_meta(&"ruolo_luce", &"pratica") != &"pratica":
		return 1.0
	if not is_bianca(l.light_color) or _esclusa(l) or _luce_colorata(l):
		return 1.0
	return fattore


var _nomi := {}                     # luce (instance id) -> [nome, ha un colore nel nome]


## Il nome di una luce ha un colore? (si riguarda solo se il nome cambia: farlo a ogni fotogramma per ogni luce era metà del lavoro)
func _luce_colorata(l: Light3D) -> bool:
	var id := l.get_instance_id()
	var q: Variant = _nomi.get(id)
	if q == null or (q as Array)[0] != l.name:
		q = [l.name, _nome_colorato(l.name)]
		_nomi[id] = q
	return (q as Array)[1]


## Dopo il disegno: le basi (gli script trovano sempre i loro valori).
func ripristina() -> void:
	for i in _base_luci.size():
		if is_instance_valid(_base_luci[i]):
			(_base_luci[i] as Light3D).light_energy = _base_energie[i]
	for i in _base_materiali.size():
		if _base_materiali[i]:
			(_base_materiali[i] as BaseMaterial3D).emission_energy_multiplier = _base_emissioni[i]
	for b in _base_gi:
		if b[0]:
			(b[0] as VoxelGIData).energy = b[1]
	_base_luci.clear()
	_base_energie.clear()
	_base_materiali.clear()
	_base_emissioni.clear()
	_base_gi.clear()


## Bianca o bianco-calda (vedi SAT_BIANCA, SAT_CALDA, TINTA_CALDA).
static func is_bianca(c: Color) -> bool:
	if c.s <= SAT_BIANCA:
		return true
	return c.h >= TINTA_CALDA.x and c.h <= TINTA_CALDA.y and c.s <= SAT_CALDA


func _su_nodo(n: Node) -> void:
	# dopo il _ready del nodo: molti creano i loro materiali lì. Passa l'id e non il nodo: un nodo liberato prima
	# della chiamata darebbe un errore nella coda dei messaggi ("Cannot convert argument 1 from Object to Object")
	_raccogli_id.call_deferred(n.get_instance_id())


func _raccogli_id(id: int) -> void:
	_raccogli(instance_from_id(id) as Node)


func _raccogli(radice: Node) -> void:
	if radice == null or not is_instance_valid(radice):
		return
	var nodi: Array[Node] = [radice]
	nodi.append_array(radice.find_children("*", "", true, false))
	for n in nodi:
		if n is Light3D:
			_aggiungi(_luci, n)
		elif n is GeometryInstance3D:
			if not _visti.has(n.get_instance_id()):
				_visti[n.get_instance_id()] = true
				_geometrie.append(n)
				_id_geometrie.append(n.get_instance_id())
				_nuove.append(n)
			_materiali_di(n)
		elif n is VoxelGI:
			if not n in _gi:
				_gi.append(n as VoxelGI)


func _materiali_di(g: GeometryInstance3D) -> void:
	if _esclusa(g):
		return
	var mats: Array = [g.material_override, g.material_overlay]
	if g is MeshInstance3D:
		var mi := g as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				mats.append(mi.get_surface_override_material(s))
				mats.append(mi.mesh.surface_get_material(s))
	var di_lampada := -1          # -1: non ancora guardato (si guarda solo se c'è un materiale che si accende)
	var gid := g.get_instance_id()
	for m in mats:
		var b := m as BaseMaterial3D
		if b == null:
			continue
		if _visti.has(b.get_instance_id()):
			# (già raccolto da un'altra geometria: questa lo usa anche lei)
			_usa(gid, b.get_instance_id())
			continue
		if not b.emission_enabled or b.emission_energy_multiplier < EMISSIONE_MINIMA:
			continue
		if di_lampada < 0:
			di_lampada = 1 if _lampada(g) else 0
		if _nome_colorato(b.resource_name):
			continue
		if di_lampada == 1 or _nome_da_lampada(b.resource_name) or _anche(b.resource_name) or _anche(g.name):
			_visti[b.get_instance_id()] = true
			_materiali.append(b)
			_usa(gid, b.get_instance_id())


## Se [param g] può essere una lampada (le regole di [method _materiali_di], senza guardare se adesso è accesa) la mette fra quelle da
## guardare in fretta, coi suoi materiali spenti. Un nome o una luce vicina possono arrivare dopo: per questo si riguarda anche con comodo.
func _forse_lampada(g: GeometryInstance3D) -> void:
	if _esclusa(g):
		return
	var id := g.get_instance_id()
	var lampada: bool = _guardate.get(id, false) or _anche(g.name) or _lampada(g)
	var mats: Array = [g.material_override, g.material_overlay]
	if g is MeshInstance3D and (g as MeshInstance3D).mesh:
		var mi := g as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			mats.append(mi.get_surface_override_material(s))
			mats.append(mi.mesh.surface_get_material(s))
	for m in mats:
		if m is BaseMaterial3D and (lampada or _nome_da_lampada((m as BaseMaterial3D).resource_name) or _anche((m as BaseMaterial3D).resource_name)):
			lampada = true
			var mid := (m as BaseMaterial3D).get_instance_id()
			if not _noti.has(mid):
				_noti[mid] = true
				if not _visti.has(mid) and not _nome_colorato((m as BaseMaterial3D).resource_name):
					_spente.append(mid)
					_di_chi[mid] = id
	if lampada and not _guardate.has(id):
		_guardate[id] = true
		_forse.append(g)


## La lampada [param g] ha addosso un materiale mai visto? (quelli del suo modello non cambiano: si guardano solo i vestiti)
func _veste_nuova(g: GeometryInstance3D) -> bool:
	var m := g.material_override
	if m:
		return m is BaseMaterial3D and not _noti.has(m.get_instance_id())
	if g is MeshInstance3D:
		var mi := g as MeshInstance3D
		for s in mi.get_surface_override_material_count():
			m = mi.get_surface_override_material(s)
			if m is BaseMaterial3D and not _noti.has(m.get_instance_id()):
				return true
	return false


## La geometria [param gid] usa il materiale raccolto [param mid] (una volta sola per coppia).
func _usa(gid: int, mid: int) -> void:
	if not _usi.has(mid) and not _visti.has(mid):
		return
	var l: Array = _mat_di.get(gid, [])
	if mid in l:
		return
	l.append(mid)
	_mat_di[gid] = l
	_usi[mid] = int(_usi.get(mid, 0)) + 1


var _esclusi_cache := {}


## Jilly, una creatura, una statua o un oggetto di gioco (vedi ESCLUSI)?
func _esclusa(n: Node) -> bool:
	var id := n.get_instance_id()
	if _esclusi_cache.has(id):
		return _esclusi_cache[id]
	var r := false
	var p: Node = n
	while p and p != get_tree().root:
		if p is Interactable or p is PolaroidPhoto:
			r = true
			break
		var nome := String(p.name).to_lower()
		if nome == "lei" or nome.begins_with("lei_") or nome == "leisbuca":
			r = true
			break
		for parola in ESCLUSI:
			if nome.contains(parola):
				r = true
				break
		if r:
			break
		p = p.get_parent()
	_esclusi_cache[id] = r
	return r


static func _anche(nome: String) -> bool:
	nome = nome.to_lower()
	for parola in ANCHE:
		if nome.contains(parola):
			return true
	return false


static func _nome_colorato(nome: String) -> bool:
	nome = nome.to_lower()
	for parola in NOMI_COLORATI:
		if nome.contains(parola):
			return true
	return false


static func _nome_da_lampada(nome: String) -> bool:
	nome = nome.to_lower()
	for parola in NOMI_LAMPADA:
		if nome.contains(parola):
			return true
	return false


## Una lampada vera: il nome della mesh (o dei due antenati sopra) da lampada, o una mesh piccola vicino a una Light3D.
func _lampada(g: GeometryInstance3D) -> bool:
	var p: Node = g
	for k in 3:
		if p == null:
			break
		if _nome_da_lampada(String(p.name)):
			return true
		p = p.get_parent()
	if g.get_aabb().size.length() * g.global_basis.get_scale().length() / sqrt(3.0) > LAMPADA_MAX:
		return false
	p = g
	for k in 3:
		if p == null:
			break
		if p is Light3D:
			return true
		for c in p.get_children():
			if c is Light3D:
				return true
		p = p.get_parent()
	return false


func _aggiungi(lista: Array, o: Object) -> void:
	if not _visti.has(o.get_instance_id()):
		_visti[o.get_instance_id()] = true
		lista.append(o)
		if lista == _luci:
			_id_luci[o.get_instance_id()] = true


## Per i test e per l'elenco: le luci raccolte, divise in bianche e colorate.
func luci_raccolte() -> Array:
	return _luci.filter(func(l): return is_instance_valid(l))


func materiali_raccolti() -> Array:
	return _materiali.duplicate()


func gi_raccolti() -> Array:
	return _gi.filter(func(g): return is_instance_valid(g) and g.data != null).map(func(g): return g.data)
