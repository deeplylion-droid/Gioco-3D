@tool
extends EditorScenePostImportPlugin
## A ogni importazione di un modello cambia, nei materiali, le texture che sono copie identiche di quelle di un altro modello: tutti
## puntano alla stessa, e in memoria ce n'e' una. L'elenco (texture_comuni.json) lo fa tools/texture_comuni.py.
## Se l'immagine del modello non e' piu' quella dell'elenco (il modello e' cambiato) la sua texture resta sua.

const ELENCO := "res://addons/esportazione/texture_comuni.json"
const PROPRIETA: Array[StringName] = [&"albedo_texture", &"normal_texture", &"roughness_texture", &"metallic_texture", &"ao_texture",
		&"emission_texture", &"orm_texture", &"heightmap_texture", &"rim_texture", &"clearcoat_texture", &"detail_albedo", &"detail_normal"]

var _copie := {}
var _fatte := {}
var _finte := {}


func _post_process(scena: Node) -> void:
	if not FileAccess.file_exists(ELENCO):
		return
	_copie = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))
	_fatte.clear()
	var n := 0
	for x in [scena] + scena.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi == null:
			continue
		n += _materiale(mi.material_override)
		for i in mi.get_surface_override_material_count():
			n += _materiale(mi.get_surface_override_material(i))
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				n += _materiale(mi.mesh.surface_get_material(i))
	if n > 0:
		print("texture_comuni: %s, %d riferimenti a texture condivise" % [scena.name, n])


func _materiale(m: Material) -> int:
	if not m is BaseMaterial3D or _fatte.has(m) or (m.resource_path != "" and not m.resource_path.contains("::")):
		return 0      # (i materiali salvati per conto loro non si toccano)
	_fatte[m] = true
	var n := 0
	for p in PROPRIETA:
		var t := m.get(p) as Texture2D
		if t == null or not _copie.has(t.resource_path):
			continue
		var voce: Array = _copie[t.resource_path]
		if FileAccess.get_md5(t.resource_path) == voce[1]:
			m.set(p, _comune(voce[0]))
			n += 1
	return n


## La texture condivisa. Alla prima importazione di un progetto pulito puo' non esserci ancora (la estrae un altro modello): basta un
## segnaposto col suo percorso, nella scena si salva solo quello.
func _comune(percorso: String) -> Texture2D:
	if _finte.has(percorso):
		return _finte[percorso]
	if ResourceLoader.exists(percorso):
		var t := load(percorso) as Texture2D
		if t:
			return t
	var finta := CompressedTexture2D.new()
	finta.resource_path = percorso
	_finte[percorso] = finta
	return finta
