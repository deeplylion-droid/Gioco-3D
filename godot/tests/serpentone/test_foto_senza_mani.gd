extends Node
## La foto ricordo della torre (31 dicembre, l'autore: «le mani che dovevi togliere erano quelle di Gilli, perché sono compenetrate con la
## parete», «copri leggermente dove si vede che il suo collo si infila nel tubo»): nessuna mano nella foto, le ciocche davanti al collo ci sono,
## stanno dentro il tubo e coprono la linea dove il collo tocca la parete, comunque fosse girato chi gioca. Senza schermo.

var _ok := 0
var _no := 0


func _ready() -> void:
	_corri.call_deferred()


func check(si: bool, cosa: String) -> void:
	if si:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_no += 1
		print("  FALLITO ", cosa)


func _corri() -> void:
	for caso: Array in [[12.0, 0.25], [55.0, -0.7], [-55.0, 0.7], [0.0, 0.0]]:
		var f := FotoRicordo.new()
		add_child(f)
		f.dati = {"sguardo": caso[0], "su": 0.0, "parete": caso[1], "corda": 22.0, "seme": 7}
		f._monta()
		for i in 4:
			await get_tree().process_frame
		var nome := "sguardo %d°, parete %.2f" % caso
		var mani := f._sv.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
			var n := String(m.name).to_lower()
			return m.is_visible_in_tree() and (n.contains("mani") or n.contains("mano") or n.contains("guanto") or n.contains("tentacoli")))
		check(mani.is_empty(), "%s: niente mani né tentacoli nella foto %s" % [nome, mani.map(func(m: Node) -> String: return m.name)])
		var cam := f._sv.find_children("*", "Camera3D", false, false)[0] as Camera3D
		var ciocche := f._sv.get_node_or_null(^"Ciocche") as MeshInstance3D
		check(ciocche != null and ciocche.visible, "%s: le ciocche davanti al collo ci sono" % nome)
		if ciocche == null:
			f.free()
			continue
		var fuori := 0.0
		var macchia := {}         # (dove cadono nella foto, a quadretti di 12 px)
		for v in ciocche.mesh.get_faces():
			var p := ciocche.global_transform * v
			fuori = maxf(fuori, Vector2(p.x, p.y).length())
			macchia[Vector2i((cam.unproject_position(p) / 12.0).floor())] = true
		check(fuori < BinarioTubo.RAGGIO - 0.02, "%s: le ciocche stanno dentro il tubo (al più a %.0f cm dall'asse, il tubo ne ha %.0f)" % [nome, fuori * 100.0, BinarioTubo.RAGGIO * 100.0])
		# il collo: i vertici della pelle a filo della parete, davanti all'obiettivo e non dietro chi gioca
		var scoperti := 0
		var tutti := 0
		for p: Vector3 in _giunta(f):
			var q := cam.unproject_position(p)
			if not cam.is_position_in_frustum(p) or q.x > 345.0 or q.y < 690.0 or q.y > 860.0:
				continue
			tutti += 1
			var vicino := false
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					vicino = vicino or macchia.has(Vector2i((q / 12.0).floor()) + Vector2i(dx, dy))
			scoperti += 0 if vicino else 1
		check(tutti > 0 and scoperti == 0, "%s: dove il collo tocca la parete passano le ciocche (%d punti, %d scoperti)" % [nome, tutti, scoperti])
		f.free()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	Game.esci(1 if _no > 0 else 0)


## I punti della pelle di lei a meno di 1,5 cm dalla parete, con le ossa della posa.
func _giunta(f: FotoRicordo) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sk := f._lei.find_child("Skeleton3D", true, false) as Skeleton3D
	var pelle := f._lei.find_child("Medusa", true, false) as MeshInstance3D
	if pelle == null:
		pelle = f._lei.find_children("Medusa", "MeshInstance3D", true, false)[0]
	# (dove StrozzaTubo porta il pezzo di mesh di ogni osso: la posa dello scheletro, dopo i modificatori, torna quella di prima)
	var dove: Array[Transform3D] = (sk.get_children().filter(func(c: Node) -> bool: return c is StrozzaTubo)[0] as StrozzaTubo)._d
	var pose: Array[Transform3D] = []
	for i in pelle.skin.get_bind_count():
		pose.append(dove[pelle.skin.get_bind_bone(i) if pelle.skin.get_bind_bone(i) >= 0 else sk.find_bone(pelle.skin.get_bind_name(i))])
	var a := pelle.mesh.surface_get_arrays(0)
	var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bb: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ww: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var k := bb.size() / vv.size()
	for n in vv.size():
		var p := Vector3.ZERO
		for j in k:
			if ww[n * k + j] > 0.0:
				p += pose[bb[n * k + j]] * vv[n] * ww[n * k + j]
		if absf(Vector2(p.x, p.y).length() - BinarioTubo.RAGGIO) < 0.015:
			out.append(p)
	return out
