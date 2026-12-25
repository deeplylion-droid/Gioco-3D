class_name Innesti
## Ogni squadra aggiunge le sue cose alla zona di un altro con un file suo, senza toccare la scena della zona:
## [code]res://innesti/<zona>/<ordine>_<squadra>_<cosa>.tscn[/code], per esempio res://innesti/sala/20_luce_fari.tscn.
## La zona li monta da sola, in ordine di nome, come figli suoi (la posizione nella scena è quella della zona). Regole e
## zone: res://innesti/LEGGIMI.md. Prova: tests/squadre/tecnica/test_innesti.gd
##
## Le zone che si costruiscono a gioco avviato caricano gli innesti nel thread col resto ([method risorse]) e li montano
## uno per passo ([method passi]); le altre tutti insieme dietro la schermata di caricamento ([method monta]).

const RADICE := "res://innesti/"
## Le zone che montano gli innesti. Una zona nuova si aggiunge qui e chiama monta (o passi) alla fine della costruzione.
const ZONE: Array[StringName] = [&"menu", &"spot", &"sala", &"interni", &"tecnici", &"fiume", &"infermeria", &"pozze",
		&"torre", &"condotte", &"tunnel"]
## Quelle che entrano dietro la schermata di caricamento, insieme alla sala.
const ZONE_SALA: Array[StringName] = [&"sala", &"interni", &"tecnici"]
## Gli innesti spenti, uno per riga o separati da virgole (per capire chi rompe qualcosa):
## [code]-- --senza-innesti=20_luce_fari,30_acqua_velo[/code]; "tutti" li spegne tutti.
const ARGOMENTO := "--senza-innesti="

## Dove si cercano (i test la cambiano).
static var radice := RADICE:
	set(v):
		radice = v
		_elenchi.clear()
static var _spenti := PackedStringArray()
static var _letti := false
static var _elenchi := {}


## I file degli innesti di [param zona], in ordine, senza quelli spenti.
static func elenco(zona: StringName) -> PackedStringArray:
	if not _elenchi.has(zona):
		var tutti := PackedStringArray()
		var cartella := radice + String(zona)
		if DirAccess.dir_exists_absolute(cartella):
			for f in ResourceLoader.list_directory(cartella):
				if f.ends_with(".tscn"):
					tutti.append(cartella + "/" + f)
		tutti.sort()
		_elenchi[zona] = tutti
	var out := PackedStringArray()
	for p: String in _elenchi[zona]:
		if acceso(p):
			out.append(p)
	return out


## Tutti gli innesti di tutte le zone, anche quelli spenti (menu di prova).
static func tutti() -> PackedStringArray:
	var out := PackedStringArray()
	for zona in ZONE:
		elenco(zona)
		out.append_array(_elenchi[zona])
	return out


## Come [method elenco], per i [code]risorse()[/code] delle zone caricate nel thread.
static func risorse(zona: StringName) -> Array:
	return Array(elenco(zona))


## Monta adesso tutti gli innesti di [param zona] in [param padre]; torna i nodi.
static func monta(padre: Node, zona: StringName) -> Array[Node]:
	var fatti: Array[Node] = []
	for p in elenco(zona):
		var n := _uno(padre, p)
		if n:
			fatti.append(n)
	return fatti


## [method monta] alla fine del fotogramma, a zona pronta: è quella da chiamare nel _ready. Passa l'id e non il nodo: una zona
## liberata prima della chiamata darebbe un errore nella coda dei messaggi («Cannot convert argument 1 from Object to Object»).
static func monta_dopo(padre: Node, zona: StringName) -> void:
	if CodaSala.attiva:
		# (dalla schermata di caricamento: un innesto per volta, finiti i pezzi della sala)
		for passo: Callable in passi(padre, zona):
			CodaSala.dopo(padre, passo)
		return
	_monta_id.call_deferred(padre.get_instance_id(), zona)


static func _monta_id(id: int, zona: StringName) -> void:
	var padre := instance_from_id(id) as Node
	if padre and not padre.is_queued_for_deletion():
		monta(padre, zona)


## Gli innesti di [param zona] come passi della costruzione a pezzi: una chiamata per innesto.
static func passi(padre: Node, zona: StringName) -> Array:
	var out: Array = []
	for p in elenco(zona):
		out.append(_uno.bind(padre, p))
	return out


## Vero se l'innesto (percorso, o nome del file senza estensione) non è spento.
static func acceso(innesto: String) -> bool:
	_leggi()
	return not _spenti.has("tutti") and not _spenti.has(innesto.get_file().get_basename())


## Spegne o riaccende un innesto dalla prossima volta che la sua zona si costruisce (menu di prova, test).
static func accendi(innesto: String, vero: bool) -> void:
	_leggi()
	var nome := innesto.get_file().get_basename()
	if vero:
		var i := _spenti.find(nome)
		if i >= 0:
			_spenti.remove_at(i)
	elif not _spenti.has(nome):
		_spenti.append(nome)


static func _leggi() -> void:
	if _letti:
		return
	_letti = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ARGOMENTO):
			for n in a.trim_prefix(ARGOMENTO).split(",", false):
				_spenti.append(n.strip_edges())


static func _uno(padre: Node, percorso: String) -> Node:
	var scena := load(percorso) as PackedScene
	if scena == null:
		push_error("Innesto che non si carica: %s" % percorso)
		return null
	var n := scena.instantiate()
	n.name = percorso.get_file().get_basename()
	n.set_meta(&"innesto", percorso)
	padre.add_child(n)
	return n
