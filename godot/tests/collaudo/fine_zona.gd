extends "res://tests/scatti_veri.gd"
## Collaudo dal blackout al finale: gli scatti fedeli di una zona da sola in uno stato preciso (la grata giù, lei alla grata, la torre senza la
## conta…), e senza che lei o la caduta portino via il giocatore fermo.
## Uso: come scatti_veri.gd, più
##   viva=1                      non si muore (e la conta della torre non parte)
##   prima=Percorso:prop=valore;…    proprietà messe prima degli scatti (il percorso dalla radice della zona, "." è la zona; il valore in JSON)
##   chiama_dopo=Percorso:metodo[:argomento JSON];…    poi le funzioni
##   secondi=3                   quanto si aspetta dopo (a 60 al secondo, senza disegnare)
##   togli=Percorso;…            nodi spenti (visibili no, processi no)


func _ferma_le_luci(zona: Node) -> void:
	super(zona)
	if o.get("viva", "0") == "1":
		GameState.is_dying = true
	for r in String(o.get("togli", "")).split(";", false):
		var n := zona.get_node_or_null(NodePath(r))
		print("togli ", r, ": ", "sì" if n else "NON C'È")
		if n:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is Node3D:
				(n as Node3D).visible = false
	for r in String(o.get("prima", "")).split(";", false):
		var n := zona.get_node_or_null(NodePath(r.get_slice(":", 0)))
		var pv := r.substr(r.find(":") + 1)
		print("prima ", r, ": ", "sì" if n else "NON C'È")
		if n:
			n.set(StringName(pv.get_slice("=", 0)), JSON.parse_string(pv.get_slice("=", 1)))
	for r in String(o.get("chiama_dopo", "")).split(";", false):
		var n := zona.get_node_or_null(NodePath(r.get_slice(":", 0)))
		print("chiama ", r, ": ", "sì" if n and n.has_method(StringName(r.get_slice(":", 1))) else "NON C'È")
		if n:
			if r.get_slice_count(":") > 2:
				n.call(StringName(r.get_slice(":", 1)), JSON.parse_string(r.get_slice(":", 2)))
			else:
				n.call(StringName(r.get_slice(":", 1)))
	var fine := Time.get_ticks_msec() + 20000
	for i in int(60.0 * float(o.get("secondi", "0"))):
		await get_tree().process_frame
		if Time.get_ticks_msec() > fine:
			break
