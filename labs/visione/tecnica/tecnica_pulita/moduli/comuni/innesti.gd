class_name Innesti
## Ogni squadra aggiunge le sue cose a una zona con un file suo, senza toccare la scena della zona:
## res://innesti/<zona>/<ordine>_<squadra>_<cosa>.tscn. Montati in ordine di nome; si spengono uno per uno.

const RADICE := "res://innesti/"

static func elenco(zona: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in ResourceLoader.list_directory(RADICE + zona):
		if f.ends_with(".tscn"):
			out.append(RADICE + zona + "/" + f)
	out.sort()
	return out

static func monta(padre: Node, zona: String, spenti := PackedStringArray()) -> Array[Node]:
	var fatti: Array[Node] = []
	for p in elenco(zona):
		if spenti.has(p.get_file().get_basename()):
			continue
		var n := (load(p) as PackedScene).instantiate()
		n.set_meta(&"innesto", p)
		padre.add_child(n)
		fatti.append(n)
	return fatti
