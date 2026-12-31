extends "res://tests/scatti_veri.gd"
## Come scatti_veri.gd, coi rossi che pulsano fermi alla loro media (se no due versioni si confrontano in due momenti diversi). Con vero=1 la camera
## vede sempre tests/ambiente_vero.tres: sulla 0.6.1 gli interni, giocando, avevano l'aria dei locali tecnici.

var _vero: Environment


func _process(delta: float) -> void:
	super._process(delta)
	# (spegnere solo il ciclo del disegno non basta: i fotogrammi d'attesa costavano come quelli disegnati)
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), RenderingServer.render_loop_enabled)
	if o.get("vero", "0") != "1":
		return
	if _vero == null:
		_vero = (load("res://tests/ambiente_vero.tres") as Environment).duplicate()
	if p and is_instance_valid(p) and p.is_inside_tree() and p.camera.environment != null and p.camera.environment != _vero:
		p.camera.environment = _vero


func _ferma_le_luci(zona: Node) -> void:
	super._ferma_le_luci(zona)
	for x in zona.find_children("*", "LuceEmergenza", true, false):
		if int(x.get(&"modalita")) == 1:
			x.set(&"modalita", 0)
			x.set(&"energia", float(x.get(&"energia")) * 0.425)
