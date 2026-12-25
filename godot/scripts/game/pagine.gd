class_name Pagine
extends Node
## Riparti da qui (interfaccia, punto 11): una pagina per zona, col salvataggio di quando ci sei entrato e la foto del posto.
## A capitolo finito si riparte da lì, per le Polaroid mancate. L'album è l'unione di tutte le partite: una foto trovata
## una volta non si perde più. Tutto in user://pagine/, niente rete. Sta sotto Interfaccia.
##
##   Pagine.elenco()             le pagine che ci sono, in ordine di storia
##   Pagine.riparti(&"fiume")    riparte da lì (con le Polaroid di tutte le partite)
##   Pagine.finito()             il capitolo è stato finito almeno una volta

const ALBUM := "album.json"
## Le zone in ordine: il nome, e da quale ordine di checkpoint comincia.
const ZONE := [
	[&"interni", -100, "I corridoi"], [&"sala", 10, "L'acquapark"], [&"pompe", 40, "Sala pompe"], [&"risalita", 60, "La risalita"],
	[&"fiume", 100, "Fiume lento"], [&"infermeria", 120, "Infermeria"], [&"pozze", 145, "Stanza delle pozze"],
	[&"sala_buio", 150, "Sala al buio"], [&"torre", 200, "Torre degli scivoli"], [&"inseguimento", 400, "Inseguimento"],
	[&"tunnel", 600, "Tunnel sottomarino"],
]

## Dove si scrive (i test la cambiano).
static var cartella := "user://pagine/"
static var attive := true

var _con_foto := {}        # zona -> la partita di cui ha già la foto


func _ready() -> void:
	name = "Pagine"
	GameState.checkpoint_reached.connect(func(_id): segna(GameState.snapshot))
	GameState.collectible_collected.connect(func(raccolta, _e, _n, _t):
		if raccolta == &"polaroid":
			_unisci_album())
	var foto := get_parent().get_node_or_null(^"FotoDelLuogo") as FotoDelLuogo
	if foto:
		foto.fatta.connect(_su_foto)


static func zona_di(ordine: int) -> StringName:
	var z := &""
	for v in ZONE:
		if ordine >= int(v[1]):
			z = v[0]
	return z


static func nome_di(zona: StringName) -> String:
	for v in ZONE:
		if v[0] == zona:
			return v[2]
	return ""


## Il primo salvataggio di una zona, in ogni partita, diventa la sua pagina.
static func segna(s: Dictionary) -> bool:
	if not attive or not GameState.save_to_disk or s.is_empty() or s.has("partenza_prova") or String(s.get("checkpoint", "")) in ["", "inizio"]:
		return false
	var zona := zona_di(int(s.get("order", GameState.ORDINE_INIZIO)))
	if zona == &"":
		return false
	var c := _leggi(_file(zona))
	var partita := Interfaccia.partita()
	if String(c.get("partita", "")) == partita and int((c.get("istantanea", {}) as Dictionary).get("order", 1 << 30)) <= int(s["order"]):
		return false
	_scrivi(_file(zona), {"partita": partita, "zona": String(zona), "istantanea": s})
	return true


static func elenco() -> Array[StringName]:
	var p: Array[StringName] = []
	for v in ZONE:
		if not _istantanea(v[0]).is_empty():
			p.append(v[0])
	return p


static func foto_di(zona: StringName) -> Texture2D:
	var f := cartella + String(zona) + ".jpg"
	if not FileAccess.file_exists(f):
		return null
	var im := Image.load_from_file(ProjectSettings.globalize_path(f))
	return ImageTexture.create_from_image(im) if im and not im.is_empty() else null


## L'istantanea da cui si riparte: quella della pagina, con le Polaroid di tutte le partite.
static func ripresa(zona: StringName) -> Dictionary:
	var s := _istantanea(zona)
	if s.is_empty():
		return {}
	s = s.duplicate(true)
	var r: Dictionary = s.get("collectibles", {})
	var foto: Array = r.get("polaroid", [])
	for p in album():
		if not foto.has(p):
			foto.append(p)
	r["polaroid"] = foto
	s["collectibles"] = r
	# (si riparte adesso: niente notti da contare)
	s.erase("visto")
	s["time"] = Time.get_unix_time_from_system()
	return s


static func riparti(zona: StringName) -> bool:
	var s := ripresa(zona)
	if s.is_empty():
		return false
	GameState.prepara_ripresa(s)
	GameState.riprende = {}
	var albero := Engine.get_main_loop() as SceneTree
	albero.change_scene_to_file(GameState.SCENA_CARICAMENTO if String(s["scene"]) == GameState.SCENA_SALA else String(s["scene"]))
	return true


static func finito() -> bool:
	return int(_leggi(cartella + ALBUM).get("fini", 0)) > 0


## Il capitolo è finito: da adesso le pagine si possono aprire. Dice quante volte.
static func segna_fine() -> int:
	if not GameState.save_to_disk:
		return 0
	var a := _leggi(cartella + ALBUM)
	a["fini"] = int(a.get("fini", 0)) + 1
	a["polaroid"] = _tutte(a)
	_scrivi(cartella + ALBUM, a)
	return a["fini"]


## Le Polaroid di tutte le partite, questa compresa.
static func album() -> Array:
	return _tutte(_leggi(cartella + ALBUM))


static func _tutte(a: Dictionary) -> Array:
	var p: Array = (a.get("polaroid", []) as Array).duplicate()
	for n in PolaroidPhoto.NOMI_RACCOLTA:
		if GameState.has_collectible(&"polaroid", n) and not p.has(String(n)):
			p.append(String(n))
	return p


func _unisci_album() -> void:
	if not attive or not GameState.save_to_disk or GameState.snapshot.has("partenza_prova"):
		return
	var a := _leggi(cartella + ALBUM)
	var p := _tutte(a)
	if p.size() > (a.get("polaroid", []) as Array).size():
		a["polaroid"] = p
		_scrivi(cartella + ALBUM, a)
	if p.size() >= PolaroidPhoto.NOMI_RACCOLTA.size():
		Traguardi.dai(&"ricordi")


func _su_foto(im: Image) -> void:
	var zona := zona_di(int(GameState.snapshot.get("order", GameState.ORDINE_INIZIO)))
	if im == null or zona == &"" or String(_con_foto.get(zona, "")) == Interfaccia.partita():
		return
	if String(_leggi(_file(zona)).get("partita", "")) == Interfaccia.partita():
		_con_foto[zona] = Interfaccia.partita()
		im.save_jpg(cartella + String(zona) + ".jpg", 0.86)


static func _file(zona: StringName) -> String:
	return cartella + String(zona) + ".json"


static func _istantanea(zona: StringName) -> Dictionary:
	var s: Variant = _leggi(_file(zona)).get("istantanea", {})
	if not s is Dictionary or (s as Dictionary).is_empty():
		return {}
	s = GameState.converti(s)
	if int(s.get("version", 0)) != GameState.SAVE_VERSION or not ResourceLoader.exists(String(s.get("scene", ""))):
		return {}
	return s


static func _leggi(f: String) -> Dictionary:
	if not FileAccess.file_exists(f):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(f))
	return d if d is Dictionary else {}


static func _scrivi(f: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	var tmp := f + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(d))
	file.close()
	DirAccess.rename_absolute(tmp, f)
