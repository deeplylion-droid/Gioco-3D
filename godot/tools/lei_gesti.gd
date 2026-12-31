extends SceneTree
## I gesti di lei (medusa_gesti.res, dalle pose di tools/blender/medusa_gesti.py) messi sul suo corpo di sempre:
## 1. al bordo dell'acqua i tentacoli 03 e 04 stanno dove li ha l'«affacciata» del modello, come gli altri ventitré (le pose li giravano
##    sul petto, e a ogni gesto i due facevano un salto: lì il petto lo copre l'acqua);
## 2. la fodera della campana (Medusa_Interno) si stringe e si schiaccia insieme alla campana;
## 3. restano solo i gesti che qualcuno suona ([constant USATI]), qui e in res://assets/lei/gesti.json.
## Rifarlo due volte non cambia niente. Uso (da godot/, col lucchetto): godot --headless --path . --script res://tools/lei_gesti.gd

const MODELLO := "res://assets/models/medusa/medusa.glb"
const GESTI := "res://assets/models/medusa/medusa_gesti.res"
const SEGNI := "res://assets/lei/gesti.json"
const DI_LATO := ["tentacolo_03_", "tentacolo_04_"]
const CAMPANA := "/Medusa:"
const FODERA := "/Medusa_Interno:"
const USATI := ["affacciata", "affiora", "si_copre", "coperta", "scivola_sotto", "cucu", "manata", "offre", "offre_attesa", "prova_sorriso",
	"nasconde_dietro", "io_e_te", "tocca_segno", "prende_viso", "abbraccia", "in_fila"]


func _init() -> void:
	var scena := (load(MODELLO) as PackedScene).instantiate()
	var ap := scena.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var posa := ap.get_animation(&"affacciata")
	var sk := scena.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# come sta ogni osso nell'affacciata: [posizione, rotazione], quella di riposo dove la clip non lo muove
	var dove := {}
	for b in sk.get_bone_count():
		var r := sk.get_bone_rest(b)
		dove[sk.get_bone_name(b)] = [r.origin, r.basis.get_rotation_quaternion()]
	for i in posa.get_track_count():
		var osso := String(posa.track_get_path(i).get_concatenated_subnames())
		if posa.track_get_type(i) == Animation.TYPE_POSITION_3D:
			dove[osso][0] = posa.position_track_interpolate(i, 0.0)
		elif posa.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			dove[osso][1] = posa.rotation_track_interpolate(i, 0.0)
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SEGNI))
	var lib := load(GESTI) as AnimationLibrary
	var nuova := AnimationLibrary.new()
	for nome: StringName in lib.get_animation_list():
		if not String(nome) in USATI:
			dati.erase(String(nome))
			continue
		var a := lib.get_animation(nome)
		var mossi := 0
		var aggiunte := 0
		for i in range(a.get_track_count() - 1, -1, -1):
			var via := String(a.track_get_path(i))
			var tipo := a.track_get_type(i)
			if tipo == Animation.TYPE_BLEND_SHAPE and via.contains(CAMPANA):
				var sua := NodePath(via.replace(CAMPANA, FODERA))
				if a.find_track(sua, tipo) < 0 and not via.ends_with("fauce_strappo"):
					var t := a.add_track(tipo)
					a.track_set_path(t, sua)
					for k in a.track_get_key_count(i):
						a.blend_shape_track_insert_key(t, a.track_get_key_time(i, k), float(a.track_get_key_value(i, k)))
					aggiunte += 1
			var osso := via.get_slice(":", via.get_slice_count(":") - 1)
			if dati.get(String(nome), {}).get("famiglia", "") != "bordo" or not DI_LATO.any(func(d: String) -> bool: return osso.begins_with(d)):
				continue
			while a.track_get_key_count(i) > 0:
				a.track_remove_key(i, 0)
			if tipo == Animation.TYPE_POSITION_3D:
				a.position_track_insert_key(i, 0.0, dove[osso][0])
			elif tipo == Animation.TYPE_ROTATION_3D:
				a.rotation_track_insert_key(i, 0.0, dove[osso][1])
			else:
				a.scale_track_insert_key(i, 0.0, Vector3.ONE)
			mossi += 1
		nuova.add_animation(nome, a)
		print("GESTO %-18s %5.2f s, tracce dei due tentacoli rimesse %d, della fodera %d" % [nome, a.length, mossi, aggiunte])
	print("SALVATI ", nuova.get_animation_list().size(), ": ", error_string(ResourceSaver.save(nuova, GESTI, ResourceSaver.FLAG_COMPRESS)))
	var f := FileAccess.open(SEGNI, FileAccess.WRITE)
	f.store_string(JSON.stringify(dati, " ", false) + "\n")
	f.close()
	scena.free()
	quit()
