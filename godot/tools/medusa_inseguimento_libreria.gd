extends SceneTree
## Costruisce la libreria delle animazioni di lei per l'inseguimento
## (res://assets/models/medusa/medusa_inseguimento.res) dalle pose di tools/blender/medusa_inseguimento.py
## (assets_src/medusa/build/inseguimento.json): per ogni osso una traccia di posizione e una di rotazione,
## con lo stesso percorso dello Skeleton3D delle animazioni di medusa.glb. Nella presa si aggiungono le
## blend shape della fauce (strappo, denti, gola) prese da "fauce_apre", nel tempo della presa; nelle animazioni
## del tunnel (con "fauce" nel json: quanto è aperta a ogni fotogramma, 0-1) le stesse blend shape seguono quella
## curva (1 = come alla fine di fauce_apre).
## Uso (da godot/, con il lock):
##   godot --headless --path . --script res://tools/medusa_inseguimento_libreria.gd
## In gioco: MedusaAffacciata.animazioni_inseguimento = true, poi "inseguimento/<nome>".
## Per lo spot (tools/blender/medusa_spot.py) si passano il file delle pose e l'uscita:
##   godot --headless --path . --script res://tools/medusa_inseguimento_libreria.gd -- spot.json \
##     res://assets/models/medusa/medusa_spot.res

const MODELLO := "res://assets/models/medusa/medusa.glb"
const USCITA := "res://assets/models/medusa/medusa_inseguimento.res"
## Nella presa la fauce si apre da qui alla fine (secondi).
const FAUCE_DA := 0.45


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var json_nome := args[0] if args.size() > 0 else "inseguimento.json"
	var uscita := args[1] if args.size() > 1 else USCITA
	var dati_path := ProjectSettings.globalize_path("res://").path_join("../assets_src/medusa/build/" + json_nome)
	var f := FileAccess.open(dati_path, FileAccess.READ)
	if f == null:
		printerr("manca ", dati_path, ": prima tools/blender/medusa_inseguimento.py")
		quit(1)
		return
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var scena := (load(MODELLO) as PackedScene).instantiate()
	var ap := scena.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk := scena.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var radice := ap.get_node(ap.root_node)
	var percorso := String(radice.get_path_to(sk))
	var ossa: Array = d["ossa"]
	for nome in ossa:
		if sk.find_bone(nome) < 0:
			printerr("osso che non c'è nello scheletro: ", nome)
			quit(1)
			return
	var fps := float(d["fps"])
	var lib := AnimationLibrary.new()
	for nome: String in d["animazioni"]:
		var an: Dictionary = d["animazioni"][nome]
		var a := Animation.new()
		a.length = float(an["durata"])
		a.loop_mode = Animation.LOOP_LINEAR if an["ciclo"] else Animation.LOOP_NONE
		a.step = 1.0 / fps
		var chiavi: Array = an["chiavi"]
		for i in ossa.size():
			var tp := a.add_track(Animation.TYPE_POSITION_3D)
			a.track_set_path(tp, "%s:%s" % [percorso, ossa[i]])
			var tr := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(tr, "%s:%s" % [percorso, ossa[i]])
			var prima := Quaternion.IDENTITY
			for k in chiavi.size():
				var v: Array = chiavi[k][i]
				# (dove un osso sta fermo non servono le chiavi in mezzo)
				if k > 0 and k < chiavi.size() - 1 and v == chiavi[k - 1][i] and v == chiavi[k + 1][i]:
					continue
				var t := minf(k / fps, a.length)
				a.position_track_insert_key(tp, t, Vector3(v[0], v[1], v[2]))
				var q := Quaternion(v[3], v[4], v[5], v[6])
				if k > 0 and prima.dot(q) < 0.0:
					q = -q
				prima = q
				a.rotation_track_insert_key(tr, t, q)
		if nome == "presa":
			_fauce(ap.get_animation(&"fauce_apre"), a)
		elif an.has("fauce"):
			_fauce_curva(ap.get_animation(&"fauce_apre"), a, an["fauce"], fps)
		_gesto(ap, a, an, fps)
		lib.add_animation(StringName(nome), a)
		print("ANIMAZIONE ", nome, ": ", chiavi.size(), " fotogrammi, ", a.get_track_count(), " tracce")
	var err := ResourceSaver.save(lib, uscita, ResourceSaver.FLAG_COMPRESS)
	print("SALVATA ", uscita, " (", err, ")")
	scena.free()
	quit(0 if err == OK else 1)


## Quello che i gesti (tools/blender/medusa_gesti.py) portano in più: la campana schiacciata sott'acqua (famiglia «bordo»), la palpebra
## e il sorriso (proprietà di CorpoVivo), i segni coi tempi (marcatori dell'animazione).
func _gesto(ap: AnimationPlayer, a: Animation, an: Dictionary, fps: float) -> void:
	if an.get("famiglia", "") == "bordo":
		var src := ap.get_animation(&"affacciata")
		for i in src.get_track_count():
			if src.track_get_type(i) == Animation.TYPE_BLEND_SHAPE and String(src.track_get_path(i)).ends_with("campana_schiaccia"):
				var t := a.add_track(Animation.TYPE_BLEND_SHAPE)
				a.track_set_path(t, src.track_get_path(i))
				a.blend_shape_track_insert_key(t, 0.0, 1.0)
	if an.has("contrai"):
		# la campana che si chiude e si apre (nuota): le stesse tracce di «fluttua»
		var fl := ap.get_animation(&"fluttua")
		for i in fl.get_track_count():
			if fl.track_get_type(i) == Animation.TYPE_BLEND_SHAPE and String(fl.track_get_path(i)).ends_with("campana_contrai"):
				var t := a.add_track(Animation.TYPE_BLEND_SHAPE)
				a.track_set_path(t, fl.track_get_path(i))
				for k in (an["contrai"] as Array).size():
					a.blend_shape_track_insert_key(t, minf(k / fps, a.length), float(an["contrai"][k]))
	for cosa: String in ["palpebra", "sorriso"]:
		if not an.has(cosa):
			continue
		var v := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(v, NodePath("CorpoVivo:%s_clip" % cosa))
		var prima := -1.0
		var c: Array = an[cosa]
		for k in c.size():
			var x := float(c[k])
			if k == 0 or k == c.size() - 1 or absf(x - prima) > 1e-4 or absf(float(c[k + 1]) - x) > 1e-4:
				a.track_insert_key(v, minf(k / fps, a.length), x)
			prima = x
	var segni: Dictionary = an.get("segni", {})
	for s: String in segni:
		a.add_marker(StringName(s), float(segni[s]))


## Le blend shape della fauce di "fauce_apre" (in 1 s) copiate nella presa, da FAUCE_DA alla fine.
func _fauce(src: Animation, dst: Animation) -> void:
	if src == null:
		printerr("manca fauce_apre")
		return
	var scala := (dst.length - FAUCE_DA) / maxf(src.length, 0.01)
	for i in src.get_track_count():
		if src.track_get_type(i) != Animation.TYPE_BLEND_SHAPE:
			continue
		var t := dst.add_track(Animation.TYPE_BLEND_SHAPE)
		dst.track_set_path(t, src.track_get_path(i))
		dst.blend_shape_track_insert_key(t, 0.0, 0.0)
		for k in src.track_get_key_count(i):
			dst.blend_shape_track_insert_key(t, FAUCE_DA + src.track_get_key_time(i, k) * scala,
				float(src.track_get_key_value(i, k)))


## Le blend shape della fauce che seguono [param curva] (quanto è aperta a ogni fotogramma): il valore di ogni
## blend shape è quello di "fauce_apre" al tempo curva × durata di fauce_apre.
func _fauce_curva(src: Animation, dst: Animation, curva: Array, fps: float) -> void:
	if src == null:
		printerr("manca fauce_apre")
		return
	for i in src.get_track_count():
		if src.track_get_type(i) != Animation.TYPE_BLEND_SHAPE:
			continue
		var t := dst.add_track(Animation.TYPE_BLEND_SHAPE)
		dst.track_set_path(t, src.track_get_path(i))
		var prima := -1.0
		for k in curva.size():
			var v := src.blend_shape_track_interpolate(i, clampf(float(curva[k]), 0.0, 1.0) * src.length)
			# (solo dove cambia: le chiavi uguali di fila non servono)
			if k == 0 or k == curva.size() - 1 or absf(v - prima) > 1e-4:
				dst.blend_shape_track_insert_key(t, minf(k / fps, dst.length), v)
			prima = v
