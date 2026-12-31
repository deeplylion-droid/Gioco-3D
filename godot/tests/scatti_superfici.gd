extends Node
## Banco per il lava-piedi e lo stanzino: gli interni da soli come in scatti_veri.gd, le stesse camere in più varianti senza ricaricare.
## Argomenti: <cartella> cosa=lavapiedi|stanzino varianti=a,b,c

const POSTO := Vector3(-9.7, 0.0, 40.9)
const VISTE := {
	"lavapiedi": {"usuale": [Vector3(9.7, 1.6, -11.4), Vector3(9.8, 1.2, -18.0)], "muro": [Vector3(9.3, 1.5, -14.2), Vector3(8.6, 1.15, -15.3)],
		"tornelli": [Vector3(9.8, 1.6, -14.5), Vector3(9.5, 1.05, -16.4)], "terra": [Vector3(9.7, 1.6, -15.0), Vector3(9.9, 0.0, -14.0)], "verdi": [Vector3(9.9, 1.45, -12.2), Vector3(10.8, 0.55, -13.2)]},
	"stanzino": {"usuale": [Vector3(11.5, 1.6, -8.55), Vector3(15.2, 1.0, -8.3)], "porta": [Vector3(9.4, 1.6, -8.45), Vector3(13.6, 1.2, -8.45)], "da_lontano": [Vector3(7.4, 1.6, -7.6), Vector3(13.6, 1.1, -8.45)]},
}

## Prove: i valori delle piastrelle, quelli dell'acciaio, e quanto riflette la sonda.
const PROVE := {
	"a": [{"smalto": 0.60, "storte": 1.0, "calcare": 1.0, "velo_acqua": 1.0, "rivoli": 0.7}, {"calcare": 0.6, "ossido": 0.6}, 0.5],
	"b": [{"smalto": 0.45, "storte": 1.4, "calcare": 1.2, "velo_acqua": 1.2, "rivoli": 1.0}, {"calcare": 1.0, "ossido": 1.0}, 0.9],
	"c": [{"smalto": 0.30, "storte": 1.9, "calcare": 1.5, "velo_acqua": 1.4, "rivoli": 1.5}, {"calcare": 1.5, "ossido": 1.4}, 0.9],
}

var o := {}
var p: Player
var n: Node3D
var _nuovi := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	var cartella: String = o["cartella"]
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.ripristina_predefiniti()
	Grafica.applica_preset("alto")
	_disegna(false)
	var radice := Node3D.new()
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(p)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.get_node(^"HUD").visible = false
	p.water_pack.set_equipped(false, false)
	var mani := p.get_node_or_null(^"Head/Camera3D/Corpo") as Node3D
	if mani:
		mani.process_mode = Node.PROCESS_MODE_DISABLED
		mani.visible = false
	p.camera.make_current()
	n = (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
	n.position = POSTO
	n.set(&"giocatore_proprio", false)
	radice.add_child(n)
	for i in 150:
		await get_tree().process_frame
	Grafica.applica_tutto()
	for x in n.find_children("*", "Neon", true, false):
		x.set(&"modalita", 0)
	for x in n.find_children("*", "LuceEmergenza", true, false):
		if int(x.get(&"modalita")) == 1:
			x.set(&"modalita", 0)
			x.set(&"energia", float(x.get(&"energia")) * 0.425)
	var viste: Dictionary = VISTE[o["cosa"]].duplicate()
	if o.has("viste"):
		for k in viste.keys():
			if not String(o["viste"]).split(",").has(k):
				viste.erase(k)
	for v: String in String(o["varianti"]).split(","):
		_variante(v)
		for nome: String in viste:
			var q: Array = viste[nome]
			_vai(q[0] + POSTO, q[1] + POSTO)
			for i in 8:
				await get_tree().process_frame
			Grafica.aggiorna_environment()
			_disegna(true)
			for i in int(o.get("disegni", "10")):
				await RenderingServer.frame_post_draw
			var foto := get_viewport().get_texture().get_image()
			if true:
				var piccola := foto.duplicate() as Image
				piccola.resize(16, 9)
				var luce := 0.0
				for i in 144:
					luce += piccola.get_pixel(i % 16, i / 16).get_luminance()
				if luce < 0.01:
					printerr("SCATTO NERO: la camera non è dove deve, mi fermo ", p.camera.global_position)
					get_tree().quit(1)
					return
			foto.save_jpg(cartella.path_join("%s_%s.jpg" % [nome, v]), 0.93)
			_disegna(false)
			printerr("SCATTO %s_%s  %.0f s" % [nome, v, Time.get_ticks_msec() / 1000.0])
	print("SUPERFICI: finito")
	get_tree().quit()


func _disegna(si: bool) -> void:
	RenderingServer.render_loop_enabled = si
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), si)


func _vai(da: Vector3, a: Vector3) -> void:
	var d := (a - da).normalized()
	p.teleport(da - Vector3.UP * p.stand_eye_height, atan2(-d.x, -d.z), asin(d.y))
	p.camera.global_transform = p.get_aim_transform()
	for z in get_tree().get_nodes_in_group(ZonaNebbiaViola.GRUPPO):
		z.call(&"controlla_subito")
	if not Grafica.nebbia_viola.in_zona():
		Grafica.nebbia_viola.quanto = 0.0


## vecchio: i materiali della 0.6.1, senza sonda. nuovo: quelli nuovi con la sonda com'è. senza: nuovi senza sonda. sondaNN: l'intensità in centesimi.
## neonNN: l'energia del neon dello stanzino in decimi (e il suo tubo in proporzione).
func _variante(v: String) -> void:
	var sonda := n.get_node_or_null(^"RiflessiLavapiedi") as ReflectionProbe
	if v.begins_with("neon"):
		var k := float(v.trim_prefix("neon")) / 10.0 / 4.8
		var neon := n.find_child("neon_stanzino_neon", true, false)
		if not _nuovi.has("neon"):
			_nuovi["neon"] = [(neon.get(&"_energie") as Array).duplicate(), (neon.get(&"_emissioni") as Array).duplicate()]
		var e: Array[float] = []
		for x in _nuovi["neon"][0]:
			e.append(float(x) * k)
		neon.set(&"_energie", e)
		var m: Array[float] = []
		for x in _nuovi["neon"][1]:
			m.append(float(x) * k)
		neon.set(&"_emissioni", m)
		return
	var muri := n.find_child("spogliatoi_statico", true, false) as MeshInstance3D
	if _nuovi.is_empty():
		for i in muri.mesh.get_surface_count():
			_nuovi[i] = muri.get_surface_override_material(i)
	for i in muri.mesh.get_surface_count():
		var nome := muri.mesh.surface_get_material(i).resource_name
		if nome.begins_with("piastrelle_"):
			muri.set_surface_override_material(i, MaterialiInterni.materiale(nome) if v == "vecchio" else _nuovi[i])
			if v == "vecchio" and _nuovi[i]:
				for q in ["maschera_pozze", "rettangolo_pozze"]:
					(muri.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter(q, (_nuovi[i] as ShaderMaterial).get_shader_parameter(q))
	for t in ["tornello_rotore", "tornello_telaio"]:
		var x := n.find_child(t, true, false) as MeshInstance3D
		if not _nuovi.has(t):
			_nuovi[t] = x.get_surface_override_material(0)
		x.set_surface_override_material(0, null if v == "vecchio" else _nuovi[t])
	if PROVE.has(v):
		for i in muri.mesh.get_surface_count():
			if _nuovi[i] is ShaderMaterial:
				for q: String in PROVE[v][0]:
					(_nuovi[i] as ShaderMaterial).set_shader_parameter(q, PROVE[v][0][q])
		for t in ["tornello_rotore", "tornello_telaio"]:
			for q: String in PROVE[v][1]:
				(_nuovi[t] as ShaderMaterial).set_shader_parameter(q, PROVE[v][1][q])
		if sonda:
			sonda.intensity = PROVE[v][2]
	if sonda:
		sonda.visible = v != "vecchio" and v != "senza"
		if v.begins_with("sonda"):
			sonda.intensity = float(v.trim_prefix("sonda")) / 100.0
