@tool
extends EditorExportPlugin
## Ogni GLB estrae le sue texture: la sala e la torre, per esempio, hanno decine di immagini uguali
## (stessi materiali), importate con le stesse impostazioni in file identici byte per byte. Nel pacchetto
## del gioco ne resta una copia sola: per i doppioni si scrive soltanto il file .import, che rimanda ai
## dati della prima copia. Il gioco carica gli stessi byte di prima, cambia solo il peso del pacchetto.
## I file esclusi dai filtri del preset non contano (né come doppioni né come copia che resta).
## Si confrontano i file importati (.ctex), non le immagini sorgenti: due immagini uguali importate con
## impostazioni diverse (per esempio un limite di risoluzione) restano tutte e due.
## Restano fuori anche le ORFANE: le immagini di un modello (estratte da un GLB o nominate da un .gltf) che nessuna scena, risorsa o
## script del pacchetto usa piu', per esempio perche' il modello si veste con Superfici. Prudente: se il nome dell'immagine, o quello senza
## l'ultimo pezzo (_col, _nrm, _Color...), sta in uno script o in un .json, resta. Elenco nel file EXPORT_ORFANE_ELENCO.
## Con il comando EXPORT_DOPPIONI_ELENCO nell'ambiente scrive l'elenco in quel file (per i test).

const TEXTURE_COMUNI := "res://addons/esportazione/texture_comuni.json"

## sorgente del doppione -> sorgente della copia che resta
var _doppioni := {}
var _import_copia := {}
## immagini che nessuno usa (percorso -> true)
var _orfane := {}


func _get_name() -> String:
	return "EsportaSenzaDoppioni"


func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	_doppioni.clear()
	_import_copia.clear()
	var formato := "s3tc" if features.has("s3tc") or not features.has("etc2") else "etc2"
	var per_hash := {}
	var tutti: Array[String] = []
	_cerca(tutti, "res://")
	tutti.sort()
	_orfane = _cerca_orfane(tutti)
	var elenco_orfane := OS.get_environment("EXPORT_ORFANE_ELENCO")
	if elenco_orfane != "":
		var fo := FileAccess.open(elenco_orfane, FileAccess.WRITE)
		for s in _orfane:
			fo.store_line(s)
	print("EsportaSenzaDoppioni: %d texture che nessuno usa lasciate fuori dal pacchetto" % _orfane.size())
	for sorgente in tutti:
		if _escluso(sorgente) or _orfane.has(sorgente):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(sorgente + ".import") != OK or cfg.get_value("remap", "importer", "") != "texture":
			continue
		var dati := _dati(cfg, formato)
		if dati == "" or not FileAccess.file_exists(dati):
			continue
		var h := FileAccess.get_md5(dati) + str(FileAccess.get_size(dati))
		if per_hash.has(h):
			_doppioni[sorgente] = per_hash[h]
		else:
			per_hash[h] = sorgente
	var elenco := OS.get_environment("EXPORT_DOPPIONI_ELENCO")
	if elenco != "":
		var f := FileAccess.open(elenco, FileAccess.WRITE)
		for s in _doppioni:
			f.store_line("%s\t%s" % [s, _doppioni[s]])
	print("EsportaSenzaDoppioni: %d texture doppie lasciate fuori dal pacchetto" % _doppioni.size())


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if _orfane.has(path):
		skip()
		return
	if not _doppioni.has(path):
		return
	var copia: String = _doppioni[path]
	var testo := FileAccess.get_file_as_string(copia + ".import")
	var remap := _solo_remap(testo)
	if remap == "":
		return
	# l'uid resta quello del doppione: chi lo carica per uid trova il suo .import
	var uid := ConfigFile.new()
	uid.load(path + ".import")
	var u: String = uid.get_value("remap", "uid", "")
	if u != "":
		remap = _cambia_uid(remap, u)
	skip()
	add_file(path + ".import", remap.to_utf8_buffer(), false)


func _cerca_orfane(tutti: Array[String]) -> Dictionary:
	# le immagini dei modelli
	var dei_modelli := {}
	var modelli := {}                # cartella -> nomi dei GLB
	for s in tutti:
		if s.ends_with(".glb"):
			modelli.get_or_add(s.get_base_dir(), []).append(s.get_file().get_basename() + "_")
		elif s.ends_with(".gltf"):
			var g: Variant = JSON.parse_string(FileAccess.get_file_as_string(s))
			for im in (g as Dictionary).get("images", []) if g is Dictionary else []:
				var u: String = im.get("uri", "")
				if u != "" and not u.begins_with("data:"):
					dei_modelli[s.get_base_dir().path_join(u).simplify_path()] = true
	for s in tutti:
		if s.get_extension() in ["jpg", "png", "webp"]:
			for g: String in modelli.get(s.get_base_dir(), []):
				if s.get_file().begins_with(g):
					dei_modelli[s] = true
	# chi le usa: scene e risorse del pacchetto...
	var usate := {}
	var testi := PackedStringArray()
	var file: Array[String] = []
	_cerca_file(file, "res://")
	for f in file:
		if _escluso(f):
			continue
		if f.get_extension() in ["tscn", "tres", "scn", "res", "glb", "gltf", "material"]:
			for d in ResourceLoader.get_dependencies(f):
				var p := d.get_slice("::", 2) if d.contains("::") else d
				usate[p if p.contains("://") else f.get_base_dir().path_join(p)] = true
				var id := ResourceUID.text_to_id(d.get_slice("::", 0)) if d.begins_with("uid://") else ResourceUID.INVALID_ID
				if id != ResourceUID.INVALID_ID and ResourceUID.has_id(id):
					usate[ResourceUID.get_id_path(id)] = true
		elif f.get_extension() in ["gd", "json", "cfg", "gdshader", "gdshaderinc", "csv"] and f != TEXTURE_COMUNI:
			testi.append(FileAccess.get_file_as_string(f))
	# ... e i nomi scritti negli script
	var testo := "\n".join(testi)
	var orfane := {}
	for s: String in dei_modelli:
		if _escluso(s) or usate.has(s) or testo.contains(s.get_file()):
			continue
		var tronco := s.get_file().get_basename()
		tronco = tronco.left(tronco.rfind("_")) if tronco.contains("_") else tronco
		if tronco.contains("_met-"):
			tronco = tronco.get_slice("_met-", 0)
		# (CARTELLA + "nome": lo script carica proprio i file, anche se il nome e' pure quello di una ricetta di Superfici)
		if testo.contains('+ "%s"' % tronco):
			continue
		if (testo.contains('"%s"' % tronco) or testo.contains('"%s_' % tronco)) and Superfici.ricetta(tronco).is_empty():
			continue
		orfane[s] = true
	return orfane


func _cerca_file(out: Array[String], dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_cerca_file(out, dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		out.append(dir.path_join(f))


func _dati(cfg: ConfigFile, formato: String) -> String:
	for k in ["path." + formato, "path"]:
		if cfg.has_section_key("remap", k):
			return cfg.get_value("remap", k)
	return ""


## La sezione [remap] del file .import (quella che legge il gioco esportato), con la riga dell'uid.
func _solo_remap(testo: String) -> String:
	var righe := testo.split("\n")
	var out := PackedStringArray()
	var dentro := false
	for r in righe:
		if r.begins_with("["):
			dentro = r.strip_edges() == "[remap]"
		if dentro:
			out.append(r)
	return "\n".join(out).strip_edges() + "\n"


func _cambia_uid(remap: String, uid: String) -> String:
	var out := PackedStringArray()
	for r in remap.split("\n"):
		out.append('uid="%s"' % uid if r.begins_with("uid=") else r)
	return "\n".join(out)


func _escluso(sorgente: String) -> bool:
	var rel := sorgente.trim_prefix("res://")
	for filtro in get_export_preset().get_exclude_filter().split(",", false):
		if rel.match(filtro.strip_edges()):
			return true
	return false


func _cerca(out: Array[String], dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_cerca(out, dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".import"):
			out.append(dir.path_join(f.trim_suffix(".import")))
