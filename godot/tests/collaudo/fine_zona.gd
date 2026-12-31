extends "res://tests/scatti_veri.gd"
## Collaudo dal blackout al finale: gli scatti fedeli di una zona da sola in uno stato preciso (la grata giù, lei alla grata, la torre senza la
## conta…), senza che lei o la caduta portino via il giocatore fermo, e i ravvicinati col campo stretto.
## Uso: come scatti_veri.gd, più
##   viste="x,y,z,yaw,pitch@25;…"  dopo la chiocciola il campo visivo di quella vista (di serie quello del giocatore)
##   viva=1                      non si muore (e la conta della torre non parte)
##   prima=Percorso:prop=valore;…    proprietà messe prima degli scatti (il percorso dalla radice della zona, "." è la zona; il valore in JSON)
##   togli=Percorso;…            nodi spenti
##   passi=12:Percorso:metodo[:argomento JSON];…    funzioni chiamate appena prima della vista numero 12 (si conta da 0; -1: prima di tutte)
##   (il gioco va avanti di attesa= fotogrammi fra una vista e l'altra: 120 sono due secondi)

var _zona: Node
var _k := -2
var _campi: Array[float] = []


func _viste() -> Dictionary:
	for r in String(o.get("viste", "")).split(";", false):
		_campi.append(r.get_slice("@", 1).to_float() if "@" in r else 0.0)
	return super()


func _vai(v: Array) -> void:
	_k += 1
	if _k >= 0:
		_passo(_k)
	super(v)
	var f := _campi[_k] if _k >= 0 and _k < _campi.size() else 0.0
	p.camera.fov = f if f > 0.0 else 62.0


func _ferma_le_luci(zona: Node) -> void:
	super(zona)
	_zona = zona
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
	_passo(-1)


func _passo(k: int) -> void:
	for r in String(o.get("passi", "")).split(";", false):
		if int(r.get_slice(":", 0)) != k:
			continue
		var n := _zona.get_node_or_null(NodePath(r.get_slice(":", 1))) if _zona else null
		var m := StringName(r.get_slice(":", 2))
		print("passo ", r, ": ", "sì" if n and n.has_method(m) else "NON C'È")
		if n == null or not n.has_method(m):
			continue
		if r.get_slice_count(":") > 3:
			n.call(m, JSON.parse_string(r.get_slice(":", 3)))
		else:
			n.call(m)
