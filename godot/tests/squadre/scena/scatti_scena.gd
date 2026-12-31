extends Node
## Gli scatti delle zone di scena (camerini, teatro d'ombre, deposito dei premi, vasca dello show, retro della giostra) dagli occhi del
## giocatore, lungo la strada, negli stati che contano. Ogni scatto stampa anche il suo peso: chiamate di disegno, triangoli, luci, ombre.
## La zona sta da sola; il resto è del gioco: ambiente e attributi della sala, giocatore vero, blackout, bianche al 40%.
## Uso (o una riga di tools/ci/scatti.txt):
##   ... --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/scena/scatti_scena.gd <cartella> zona=camerini [viste=a,b]
## preset=alto, disegni=12, lancia=1, elenco=1 (le luci accese a ogni vista). I file: <vista>.jpg
## vicino=1: al posto delle viste (vicino=anche: dopo), da un metro e con una luce in mano, le cose piccole appese o appoggiate (collaudo);
## solo=13,14: soltanto quelle, col loro numero.
## costo=1 (o costo=<vista>): quanto dura un fotogramma senza un pezzo per volta (sul renderer software: vale il confronto, non il valore).

const OCCHI := 1.6

var o := {}
var cartella := ""
var p: Player
var radice: Node3D
var zona: Node3D
var _ogni := Callable()          # che cosa rifare a ogni fotogramma, mentre si scatta


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	cartella = o.get("cartella", "user://scena")
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"risalita_subito", &"prepara_effetti_spento"]:
		Engine.set_meta(m, true)
	Grafica.ripristina_predefiniti()
	Grafica.applica_preset(o.get("preset", "alto"))
	# finché si carica e si aspetta non si disegna: sul renderer software un fotogramma dura secondi
	RenderingServer.render_loop_enabled = false
	radice = Node3D.new()
	radice.name = "ProvaScena"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	GameState.luci = GameState.Luci.BLACKOUT
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(p)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.get_node(^"HUD").visible = false
	p.water_pack.set_equipped(o.get("lancia", "0") == "1", false)
	# (le mani della 0.7: ferme davanti alla camera nelle prove, e nel gioco nuovo non ci sono più)
	var mani := p.get_node_or_null(^"Head/Camera3D/Corpo") as Node3D
	if mani:
		mani.process_mode = Node.PROCESS_MODE_DISABLED
		mani.visible = false
	p.camera.make_current()
	var nome: String = o.get("zona", "camerini")
	p.teleport(Vector3(0, 60, 0), 0.0, 0.0)
	await call(&"_carica_" + nome)
	await _passi(20)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	Grafica.applica_tutto()
	await _passi(30)
	print("SCENA: %s pronta in %.0f s" % [nome, Time.get_ticks_msec() / 1000.0])
	if o.get("vicino", "0") == "1":
		await _vicini(nome)
		print("SCENA: finito")
		Game.esci()
		return
	var tutte: Dictionary = call(&"_viste_" + nome)
	var chieste := String(o.get("viste", "")).split(",", false)
	for v: String in tutte if chieste.is_empty() else chieste:
		if not tutte.has(v):
			printerr("vista sconosciuta: ", v)
			continue
		await _scatta(v, tutte[v])
	if o.get("vicino", "0") == "anche":
		await _vicini(nome)
	print("SCENA: finito")
	Game.esci()


## Da vicino: [nodo (o un punto del mondo), da che parte si guarda, a che distanza]. La luce in mano è della prova: deve far vedere gli stacchi.
const VICINI := {
	"camerini": [["RossaVestibolo", Vector3(0.6, -0.25, -1.0), 0.8], ["NeonCorridoio", Vector3(0.9, -0.55, 0.5), 1.3], ["RossaCamerino", Vector3(1.0, 0.25, 0.7), 0.8],
			["RossaForesta", Vector3(1.0, -0.2, 0.4), 0.8], ["RossaPlatea", Vector3(0.5, -0.2, 1.0), 0.8], ["RossaCabina", Vector3(1.0, -0.2, 0.5), 0.8],
			["Lampadina_1", Vector3(0.8, -0.2, 0.6), 0.7], [Vector3(-21.0, 2.25, 42.1), Vector3(0.8, -0.2, 0.6), 0.7], ["CampanaDiRicambio", Vector3(0.8, -0.3, 0.6), 1.9],
			[Vector3(-36.45, 2.80, 42.0), Vector3(0.7, -0.15, 0.7), 0.8], [Vector3(-40.7, 1.2, 47.3), Vector3(1.0, 0.45, -0.7), 1.5],
			[Vector3(-37.9, 0.85, 39.2), Vector3(0.35, 0.8, 1.0), 1.1],
			[Vector3(-39.85, 1.22, 41.6), Vector3(1.0, 0.45, 0.12), 1.25], [Vector3(-39.9, 1.20, 41.5), Vector3(1.0, 0.40, -0.1), 0.85]],
	"teatro": [["NylonDavanti", Vector3(0.3, 0.6, -1.0), 2.3], ["NylonDietro", Vector3(-0.4, 0.5, 1.0), 2.0], ["NylonDietro", Vector3(1.0, 0.25, -0.35), 2.0],
			["RossaCorsia", Vector3(-1.0, -0.2, 0.5), 0.8], ["RossaUltimaFila", Vector3(0.5, -0.2, -1.0), 0.8],
			[Vector3(-53.757, 0.97, 22.505), Vector3(0.6, 0.45, 1.0), 1.0], [Vector3(-53.48, 0.45, 33.55), Vector3(0.9, 0.25, -0.6), 1.1],
			[Vector3(-58.06, 0.0, 36.45), Vector3(0.8, 0.7, 0.4), 0.8], [Vector3(-46.55, 0.1, 32.1), Vector3(0.6, 0.6, -0.7), 1.0]],
	"deposito": [["NeonNord", Vector3(-0.5, -0.5, 1.0), 1.5], ["RossaCanyon", Vector3(0.5, -0.2, -1.0), 0.8], ["LampadaStorta", Vector3(0.12, -0.35, 1.0), 1.9],
			["Pacco", Vector3(0.7, 0.35, 1.0), 2.0], ["Coperta", Vector3(0.6, 0.6, -0.8), 1.9],
			[Vector3(-33.9, -0.68, 28.95), Vector3(0.7, -0.45, -0.8), 0.9], [Vector3(-36.3, -4.5, 26.0), Vector3(1.0, 0.12, 0.25), 1.2],
			[Vector3(-32.95, -2.95, 29.78), Vector3(0.1, -0.1, -1.0), 0.8]],
	"labirinto": [["RossaCieli", Vector3(0.6, -0.2, 1.0), 0.8], ["LampadaCielo1", Vector3(0.6, -0.5, 1.0), 1.6],
			[Vector3(-37.0, 0.7, -5.33), Vector3(-0.35, 0.3, 1.0), 2.2]],
	"vasca": [["RossaOvest", Vector3(1.0, -0.2, 0.5), 0.8], ["RossaEst", Vector3(-1.0, -0.2, 0.5), 0.8], ["RossaNicchia", Vector3(1.0, -0.2, 0.5), 0.8],
			["Quinta", Vector3(0.6, 0.0, 1.0), 4.5], ["Mantovana", Vector3(0.1, -0.2, 1.0), 6.0],
			[Vector3(-46.85, 1.0, 13.14), Vector3(0.9, 0.05, -0.7), 1.0], [Vector3(-46.85, 1.0, 13.14), Vector3(-0.8, 0.5, -0.8), 1.0],
			[Vector3(-60.4, 0.3, 8.12), Vector3(0.5, 0.75, 1.0), 1.7], [Vector3(-50.54, 1.85, 15.4), Vector3(0.4, 0.3, -1.0), 1.5], [Vector3(-51.95, 2.7, 18.1), Vector3(0.9, 0.25, -0.8), 1.3]],
}


## Un occhio di lei vero (la sua mesh e il suo materiale), grande come quelli di ricambio e sopra di loro, per confrontarli.
func _occhio_di_confronto() -> void:
	var suo := (load("res://assets/models/medusa/medusa.glb") as PackedScene).instantiate()
	var mi := MeshInstance3D.new()
	mi.name = "OcchioDiLei"
	# (senza lo scheletro la sua mesh non si disegna: gli stessi vertici e lo stesso disegno, in una mesh ferma)
	var pezzi := (suo.find_child("Medusa_Occhio", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)
	for k in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		pezzi[k] = null
	var ferma := ArrayMesh.new()
	ferma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pezzi)
	mi.mesh = ferma
	mi.material_override = load(OcchiRicambio.SUO)
	suo.free()
	(zona.find_child("OcchiRicambio", true, false) as Node3D).add_child(mi)
	# (nel modello il centro del bulbo sta in (-0,006, 3,930, 0,114), il raggio è 0,2677 e guarda verso +Z)
	var b := Basis(Vector3.RIGHT, -atan2(0.42, 1.0)).scaled(Vector3.ONE * OcchiRicambio.RAGGIO / 0.2677)
	mi.transform = Transform3D(b, Vector3(0.17, 0.46, -0.02)) * Transform3D(Basis(), Vector3(0.0059, -3.9302, -0.1137))


func _vicini(nome: String) -> void:
	var mano := OmniLight3D.new()
	mano.light_color = Color(0.9, 0.95, 1.0)
	mano.light_energy = 2.0
	mano.omni_range = 7.0
	mano.set_meta(&"luce_piena", true)
	radice.add_child(mano)
	for a in zona.find_children("*", "WaterBody", true, false):      # (l'acqua qui non serve, e sul renderer software costa minuti)
		(a as Node3D).visible = false
		var x: Node = a.get(&"_planar")
		if x:
			x.get(&"viewport").render_target_update_mode = SubViewport.UPDATE_DISABLED
	if nome == "camerini":
		_occhio_di_confronto()
	var i := 0
	for q: Array in VICINI.get(nome, []):
		i += 1
		if o.has("solo") and not str(i) in String(o["solo"]).split(","):
			continue
		var c := Vector3.ZERO
		if q[0] is Vector3:
			c = q[0]
		else:
			var n := zona.find_child(q[0], true, false) as Node3D
			if n == null:
				printerr("non c'è: ", q[0])
				continue
			var primo := true
			var b := AABB()
			var tutti := n.find_children("*", "GeometryInstance3D", true, false)
			if n is GeometryInstance3D:
				tutti.append(n)
			for g: GeometryInstance3D in tutti:
				var w := g.global_transform * g.get_aabb()
				b = w if primo else b.merge(w)
				primo = false
			c = b.get_center()
		var da := c + (q[1] as Vector3).normalized() * float(q[2])
		p.teleport(da - Vector3.UP * p.stand_eye_height, 0.0, 0.0)
		p.camera.global_transform = Transform3D(Basis(), da).looking_at(c, Vector3.UP)
		mano.global_position = da + Vector3(0.12, 0.25, 0.0)
		await _passi(10)
		p.camera.global_transform = Transform3D(Basis(), da).looking_at(c, Vector3.UP)
		RenderingServer.render_loop_enabled = true
		for k in int(o.get("disegni", "5")):
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join("vicino_%s_%02d_%s.jpg" % [nome, i, "punto" if q[0] is Vector3 else q[0]]), 0.93)
		print("VICINO %s, %.0f s" % [q[0], Time.get_ticks_msec() / 1000.0])
		RenderingServer.render_loop_enabled = false


## Le voci: [piedi, punto guardato, prepara (nome di una funzione di qui, o vuoto), argomento, passi di fisica da aspettare].
func _scatta(nome: String, v: Array) -> void:
	_ogni = Callable()
	_vai(v[0], v[1])
	if v.size() > 2 and v[2] != "":
		await call(StringName(v[2]), v[3] if v.size() > 3 else null)
		_vai(v[0], v[1])
	await _passi(int(v[4]) if v.size() > 4 else 90)
	_vai(v[0], v[1])
	Grafica.aggiorna_environment()
	if DisplayServer.get_name() == "headless":      # (senza schermo: solo per provare che il giro arrivi in fondo)
		if _ogni.is_valid():
			_ogni.call()
		print("SCATTO %s, a vuoto, %.0f s" % [nome, Time.get_ticks_msec() / 1000.0])
		return
	RenderingServer.render_loop_enabled = true
	for i in int(o.get("disegni", "12")):
		if _ogni.is_valid():
			_ogni.call()
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.93)
	_peso(nome)
	if o.get("costo", "0") in ["1", nome]:
		await _costo(nome)
	RenderingServer.render_loop_enabled = false


## Un pezzo per volta si spegne, si disegna un fotogramma a vuoto e se ne misurano due.
const PEZZI := ["tutto", "specchio", "acqua e specchio", "telo", "fasci", "muri", "superfici", "bagnato", "luci", "nebbia volumetrica", "SSR SSAO SSIL"]


func _costo(nome: String) -> void:
	for k: String in PEZZI:
		var spenti := _senza(k)
		await RenderingServer.frame_post_draw
		var da := Time.get_ticks_usec()
		for i in 2:
			await RenderingServer.frame_post_draw
		print("COSTO %s, %s%s (%d): %.0f ms" % [nome, "" if k == "tutto" else "senza ", k, spenti.size(), (Time.get_ticks_usec() - da) / 2000.0])
		for x: Array in spenti:
			(x[0] as Object).set(x[1], x[2])


## Spegne [param pezzo] e ritorna che cosa ha cambiato: [oggetto, proprietà, valore di prima].
func _senza(pezzo: String) -> Array:
	var via := []
	var acque := zona.find_children("*", "WaterBody", true, false)
	if pezzo.contains("specchio"):
		for a in acque:
			var x: Node = a.get(&"_planar")
			if x:
				via.append([x.get(&"viewport"), &"render_target_update_mode", SubViewport.UPDATE_DISABLED])
	var nascosti := []
	match pezzo:
		"acqua e specchio": nascosti = acque
		"telo": nascosti = zona.find_children("Telo", "Node3D", true, false) + zona.find_children("Schizzi_sipario", "Node3D", true, false)
		"fasci": nascosti = zona.find_children("Nebbia_fascio*", "MeshInstance3D", true, false)
		"luci": nascosti = zona.find_children("*", "Light3D", true, false)
		"muri":
			for n: String in ["Struttura*", "Sala_*", "Palco_*", "Passerella_*", "Platea_*", "Camerino_parato", "Corridoio_parato"]:
				nascosti.append_array(zona.find_children(n, "MeshInstance3D", true, false))
		"superfici", "bagnato":      # (il pezzo resta, col materiale più semplice che c'è: si misura lo shader)
			var piatto := StandardMaterial3D.new()
			piatto.albedo_color = Color(0.2, 0.2, 0.2)
			for g: GeometryInstance3D in zona.find_children("*", "GeometryInstance3D", true, false):
				var m := g.material_override as ShaderMaterial
				if m and m.shader and m.shader.resource_path.contains("addons/superfici/" if pezzo == "superfici" else "scena/bagnato"):
					via.append([g, &"material_override", piatto])
		"nebbia volumetrica", "SSR SSAO SSIL":
			var amb := p.camera.environment
			if amb == null:
				amb = (radice.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
			for q: StringName in ([&"volumetric_fog_enabled"] if pezzo.begins_with("nebbia") else [&"ssr_enabled", &"ssao_enabled", &"ssil_enabled"]):
				if amb.get(q):
					via.append([amb, q, false])
	for n: Node3D in nascosti:
		if n.visible:
			via.append([n, &"visible", false])
	# si applica, e al posto del valore nuovo si tiene il vecchio
	for x: Array in via:
		var prima: Variant = (x[0] as Object).get(x[1])
		(x[0] as Object).set(x[1], x[2])
		x[2] = prima
	return via


func _peso(nome: String) -> void:
	var vp := get_viewport().get_viewport_rid()
	var n := {}
	for t in [[RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, "vista"], [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, "ombre"]]:
		n[t[1]] = [RenderingServer.viewport_get_render_info(vp, t[0], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(vp, t[0], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000]
	var luci := 0
	var con := 0
	for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if not l.is_visible_in_tree() or l.light_energy < 0.001:
			continue
		var d := 0.0 if l is DirectionalLight3D else l.global_position.distance_to(p.camera.global_position)
		if l.distance_fade_enabled and d > l.distance_fade_begin + l.distance_fade_length:
			continue
		luci += 1
		con += int(l.shadow_enabled)
	print("SCATTO %s  occhi %s  disegni %d + %d ombre (totale %d)  triangoli %d k + %d k ombre (totale %d k)  luci %d, con ombra %d  %.0f s" % [nome,
			p.camera.global_position.snappedf(0.01), n["vista"][0], n["ombre"][0],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), n["vista"][1], n["ombre"][1],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, luci, con, Time.get_ticks_msec() / 1000.0])
	if o.get("elenco", "0") == "1":
		for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
			if l.is_visible_in_tree() and l.light_energy > 0.001:
				print("   luce %s  e %.2f  %s  ombra %s" % [String(l.get_path()).right(70), l.light_energy, l.light_color.to_html(false), l.shadow_enabled])


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _vai(piedi: Vector3, mira: Vector3) -> void:
	var da := piedi + Vector3.UP * OCCHI
	var d := mira - da
	p.teleport(piedi + Vector3.UP * (OCCHI - p.stand_eye_height), atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	p.camera.global_transform = p.get_aim_transform()
	for z: ZonaNebbiaViola in get_tree().get_nodes_in_group(ZonaNebbiaViola.GRUPPO):
		z.controlla_subito()
	if not Grafica.nebbia_viola.in_zona():
		Grafica.nebbia_viola.quanto = 0.0
	for x: Neon in radice.find_children("*", "Neon", true, false):
		if x.modalita in [Neon.Modalita.SFARFALLA, Neon.Modalita.GUASTO]:
			x.modalita = Neon.Modalita.STABILE
			x.livello = 1.0


# --- camerini e teatro ------------------------------------------------------------------------------------------------

func _carica_camerini() -> void:
	await _quinte(false)


func _carica_teatro() -> void:
	await _quinte(true)


func _quinte(teatro: bool) -> void:
	zona = (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate()
	zona.position = QuinteShow.ORIGINE
	radice.add_child(zona)
	var q := zona as QuinteShow
	q.set_physics_process(false)
	q.stato_recita = 2
	# (metà per volta: tutta insieme il renderer software finisce la memoria)
	if teatro:
		q.camerini.set_process(false)
		for c in q.camerini.get_children():
			c.free()
	else:
		for c: Node in [q.dietro, q.sipario, q.recita, q.regola, q.teatro]:
			c.free()


func _viste_camerini() -> Dictionary:
	return {
		"01_vestibolo": [Vector3(-18.9, 0, 40.3), Vector3(-22.5, 1.2, 42.4)],
		"02_corridoio": [Vector3(-21.4, 0, 42.1), Vector3(-33.0, 1.3, 42.1)],
		"03_corridoio_meta": [Vector3(-26.4, 0, 42.1), Vector3(-34.0, 1.3, 42.0)],
		"04_camerino_buio": [Vector3(-33.3, 0, 42.2), Vector3(-37.8, 1.5, 40.8)],
		"05_camerino_acceso": [Vector3(-33.3, 0, 42.2), Vector3(-37.8, 1.5, 40.8), "_accendi_specchio", null, 260],
		"06_specchio": [Vector3(-36.7, 0, 41.5), Vector3(-36.5, 1.45, 39.0), "_accendi_specchio", null, 120],
		"07_costumi": [Vector3(-36.2, 0, 41.4), Vector3(-34.4, 1.2, 44.6)],
		"13_occhi": [Vector3(-38.75, 0, 41.75), Vector3(-39.95, 1.05, 41.6), "_accendi_specchio", null, 60],
		"08_foresta": [Vector3(-33.9, 0, 46.3), Vector3(-39.2, 1.35, 46.35)],
		"09_tana": [Vector3(-41.6, 0, 46.9), Vector3(-46.5, 0.9, 47.9)],
		"10_tana_fondo": [Vector3(-44.6, 0, 46.5), Vector3(-52.0, 1.0, 47.6)],
		"11_ricambi": [Vector3(-36.8, 0, 42.0), Vector3(-40.4, 1.35, 41.8)],
		"12_ritorno": [Vector3(-30.6, 0, 42.1), Vector3(-20.0, 1.3, 42.1)],
	}


func _accendi_specchio(_a: Variant) -> void:
	(zona as QuinteShow).camerini.specchio.accendi()
	await _passi(4)


func _t(l: Vector3) -> Vector3:
	return zona.to_global(l)


func _viste_teatro() -> Dictionary:
	var f := Vector3(0, TeatroOmbre.PLATEA, 11.6)
	var telo := Vector3(0, 2.7, TeatroOmbre.TELO_Z)
	return {
		"01_ingresso": [_t(Vector3(6.6, TeatroOmbre.PLATEA, 14.6)), _t(Vector3(1.5, 1.6, TeatroOmbre.TELO_Z)), "_prima_dello_show"],
		"02_platea": [_t(Vector3(1.6, TeatroOmbre.PLATEA, 13.9)), _t(Vector3(0, 1.8, TeatroOmbre.TELO_Z)), "_prima_dello_show"],
		"03_recita_20": [_t(f), _t(telo), "_recita", 20.0, 6],
		"04_recita_42": [_t(f), _t(telo), "_recita", 42.0, 6],
		"05_recita_60": [_t(f), _t(telo), "_recita", 60.0, 6],
		"06_recita_87": [_t(f), _t(telo), "_recita", 87.4, 6],
		"07_segno_a": [_t(TeatroOmbre.passerella(OmbraEsca.SEGNI[0])), _t(Vector3(2.2, 1.6, TeatroOmbre.TELO_Z)), "_segno", 0, 110],
		"08_segno_c": [_t(TeatroOmbre.passerella(OmbraEsca.SEGNI[2])), _t(Vector3(1.0, 1.6, TeatroOmbre.TELO_Z)), "_segno", 2, 110],
		"09_buio": [_t(TeatroOmbre.passerella(6.4)), _t(TeatroOmbre.passerella(OmbraEsca.SEGNI[2]) + Vector3(-1.2, 0.9, -1.2)), "_buio", 2, 60],
		"13_tradita": [_t(TeatroOmbre.passerella(OmbraEsca.SFILATA_FINE)), _t(TeatroOmbre.passerella(TeatroOmbre.LUNGA) + Vector3(0, 0.7, 0)), "_buio", 3, 60],
		"14_platea_indietro": [_t(TeatroOmbre.passerella(11.0)), _t(Vector3(-0.8, 0.3, 12.0)), "_buio", 3, 60],
		"10_palco": [_t(SiparioBagnato.POSTO), _t(Vector3(0, 1.72, TeatroOmbre.TELO_Z)), "_sul_palco", null, 200],
		"15_sipario_lei": [_t(SiparioBagnato.POSTO), _t(Vector3(0, 1.72, TeatroOmbre.TELO_Z)), "_sipario_lei", 2.2, 4],
		"11_dietro_scala": [_t(Vector3(-0.6, 0, -5.6)), _t(Vector3(2.4, 0.8, -8.0)), "_dietro", null, 60],
		"12_dietro_muro": [_t(Vector3(-0.6, 0, -5.6)), _t(Vector3(-3.4, 1.4, -8.2)), "_dietro", null, 30],
	}


func _prima_dello_show(_a: Variant) -> void:
	var q := zona as QuinteShow
	q.stato_recita = 0
	q.regola.faro.spegni(false)
	await _passi(10)


func _recita(t: float) -> void:
	var q := zona as QuinteShow
	q.sipario.chiama(false)
	if not q.recita.in_corso:
		q.recita.comincia(maxf(0.0, t - 1.0))
	q.recita.t = t - 1.0
	if t > 51.0:
		var l := q.regola.lei
		l.solo_ombra_calda = true
		l.altezza_fissa = -0.75
		l._altezza = -0.75
		l.anima("abbraccio", 0.0)
		l.vieni(0.0, 0.1)
	await _passi(56)


func _segno(i: int) -> void:
	var q := zona as QuinteShow
	if q.recita.in_corso:
		q.recita._fine_spettacolo()
		q.recita.in_corso = false
	q.sipario.chiama(false)
	q.regola.ruba = false
	q.regola.comincia(i)
	await _passi(6)


## Il faro è spento e lei è sotto: resta quello che dice dove andare (il segno [param i], o 3: il palco).
func _buio(i: int) -> void:
	var g := (zona as QuinteShow).regola
	g._segna(i)
	g.faro.spegni(false)
	g.lei.vattene(0.05)
	g.letale = false
	g.stato = OmbraEsca.Stato.FERMO
	await _passi(6)


func _sul_palco(_a: Variant) -> void:
	var q := zona as QuinteShow
	if q.recita.in_corso:
		q.recita._fine_spettacolo()
		q.recita.in_corso = false
	q.sipario.chiama(false)
	q.regola.comincia(3)
	# (sul palco si arriva dopo il tradimento: lei dal telo se n'è già andata, e il faro torna del suo colore)
	q.regola.lei.vattene(0.3)
	await _passi(80)
	q.regola.faro.accendi()
	q.sipario.comincia()
	await _passi(60 * 5)


## Il primo getto sulla boa, e poi [param s] secondi: la stoffa bagnata è un vetro, e dietro c'è lei.
func _sipario_lei(s: float) -> void:
	var q := zona as QuinteShow
	if q.sipario.fase == SiparioBagnato.Fase.ASPETTA:
		await _sul_palco(null)
	while q.sipario.fase == SiparioBagnato.Fase.OMBRA:
		await _passi(10)
	for i in 6:
		q.sipario._su_getto(0.1, q.sipario.boa.global_position, Vector3.FORWARD)
		await _passi(4)
	await _passi(int(60 * s) - 24)


func _dietro(_a: Variant) -> void:
	var q := zona as QuinteShow
	q.sipario.gia_aperto()
	q.regola.stato = OmbraEsca.Stato.FINITO
	q.dietro.accendi(true)
	await _passi(6)


# --- il deposito dei premi --------------------------------------------------------------------------------------------

func _carica_deposito() -> void:
	GameState.snapshot["order"] = 150
	zona = DepositoARichiesta.new()
	zona.name = "Deposito"
	radice.add_child(zona)
	for i in 600:
		if AttesaZone.e_pronta(DepositoARichiesta.ZONA):
			break
		await get_tree().process_frame


func _viste_deposito() -> Dictionary:
	const F := DepositoPremi.PIANO
	return {
		"01_arrivo": [Vector3(-25.2, F, 28.8), Vector3(-26.4, F + 1.2, 25.5)],
		"02_canyon": [Vector3(-26.1, F, 27.4), Vector3(-26.4, F + 1.5, 24.8)],
		"03_svolta": [Vector3(-25.9, F, 26.0), Vector3(-29.6, F + 1.4, 26.1)],
		"04_canyon_c": [Vector3(-28.8, F, 26.4), Vector3(-29.0, F + 1.3, 30.0)],
		"05_entrata": [Vector3(-29.6, F, 29.1), Vector3(-36.6, F + 1.7, 27.4)],
		"06_sala": [Vector3(-30.6, F, 29.3), Vector3(-36.0, F + 1.6, 25.4)],
		"07_fronte": [Vector3(-34.6, F, 28.8), Vector3(-36.6, F + 1.1, 27.6)],
		"08_covo": [Vector3(-37.6, F, 26.4), Vector3(-42.4, F + 1.0, 23.6), "_apri_covo", null, 120],
		"09_tessere": [Vector3(-40.9, F, 26.4), Vector3(-43.2, F + 1.4, 26.4), "_apri_covo", null, 30],
		"10_nord": [Vector3(-36.1, F, 21.4), Vector3(-30.0, F + 1.2, 22.4)],
		"11_canyon_nord": [Vector3(-30.0, F, 21.5), Vector3(-27.0, F + 1.4, 22.4)],
		"12_montacarichi": [Vector3(-23.6, F, 23.2), Vector3(-20.0, F + 1.2, 21.4)],
		"13_buio_nord": [Vector3(-36.1, F, 21.4), Vector3(-30.0, F + 1.2, 22.4), "_ripresa", null, 200],
	}


func _apri_covo(_a: Variant) -> void:
	(zona as DepositoARichiesta).stanza.premi.load_state({"risolta": true})
	await _passi(4)


func _ripresa(_a: Variant) -> void:
	var d := zona as DepositoARichiesta
	d.stanza.premi.spegni(true)
	d.stanza.covo.spegni()
	await _passi(4)


# --- la vasca dello show ----------------------------------------------------------------------------------------------

func _carica_vasca() -> void:
	await _vasca(&"tribuna")


func _vasca(tappa: StringName) -> void:
	if zona:
		zona.free()
	zona = VascaShow.new()
	zona.name = "VascaShow"
	zona.set(&"tappa_iniziale", tappa)
	zona.set(&"spettacolo", tappa == &"tribuna")
	zona.position = VascaShow.POSTO_NEL_MONDO
	radice.add_child(zona)
	await _passi(4)


## Le coordinate sono della vasca: (0, 0, 0) è l'isola, +Z la tribuna.
func _viste_vasca() -> Dictionary:
	var w := func(l: Vector3) -> Vector3: return l + VascaShow.POSTO_NEL_MONDO
	return {
		"01_tribuna": [w.call(Vector3(0.0, 2.6, 25.0)), w.call(Vector3(0.0, 0.5, 0.0)), "_tappa", [&"tribuna", "attesa"]],
		"02_tribuna_lato": [w.call(Vector3(3.6, 2.6, 24.6)), w.call(Vector3(-5.2, 0.6, 14.0)), "_tappa", [&"tribuna", "attesa"], 20],
		"03_spettacolo": [w.call(Vector3(-0.2, 1.75, 21.6)), w.call(Vector3(-1.0, 1.4, 7.0)), "_tappa", [&"bordo", "culla"]],
		"04_bordo": [w.call(Vector3(-1.0, 0.05, 14.6)), w.call(Vector3(-1.5, 0.6, 0.0)), "_tappa", [&"bordo", "culla"], 20],
		"05_bordo_destra": [w.call(Vector3(2.0, 0.05, 14.4)), w.call(Vector3(8.6, 2.2, 0.0)), "_tappa", [&"bordo", "culla"], 20],
		"06_isola": [w.call(Vector3(0.2, 0.33, 0.4)), w.call(Vector3(0.0, 1.2, -14.0)), "_tappa", [&"isola", "culla"]],
		"07_isola_indietro": [w.call(Vector3(0.0, 0.33, 0.0)), w.call(Vector3(0.0, 2.0, 20.0)), "_tappa", [&"isola", "culla"], 20],
		"08_isola_ovest": [w.call(Vector3(0.0, 0.33, 0.0)), w.call(Vector3(-11.0, 1.6, -6.4)), "_tappa", [&"isola", "culla"], 20],
		"09_palco": [w.call(Vector3(0.8, 0.33, -15.0)), w.call(Vector3(0.0, 1.8, 6.0)), "_tappa", [&"palco", "note"]],
		"10_palco_fondo": [w.call(Vector3(-3.0, 0.33, -14.2)), w.call(Vector3(5.2, 1.0, -20.0)), "_tappa", [&"palco", "note"], 20],
		"11_galleria": [w.call(Vector3(11.3, -3.2, 3.5)), w.call(Vector3(8.6, -2.3, -1.5)), "_tappa", [&"palco", "galleria"]],
	}


var _tappa_ora: StringName = &"tribuna"


func _tappa(a: Array) -> void:
	if _tappa_ora != a[0]:
		_tappa_ora = a[0]
		await _vasca(a[0])
	var v := zona as VascaShow
	v.set_physics_process(false)
	v.luci.segue = "lei"
	v.luci.faro = 1.0
	v.luci.corrente = 1.0
	var l := v.lei
	match a[1]:
		"attesa":
			v.luci.faro = 0.0
			v.luci.corrente = 0.0
			l.modo = LeiShow.Modo.SOTTO
			l.dove = ReteShow.NODI["casa"]
		"culla":
			v._applica_lei()
		"note":
			v.rete.pos = ReteShow.NODI["pozzo"]
			v.regia._alza(4)
			l.clip("dirige", 0.0, true)
			l.sguardo = 1.0
			v.luci.segue = "punto"
			v.luci.punto = VascaShow.POSTO_NOTE + Vector3.UP * 0.8
			v.luci.corrente = 0.35
		"galleria":
			v.rete.pos = Vector3(5.0, -1.9, 0.6)
			l.modo = LeiShow.Modo.SOTTO
			l.dove = v.rete.pos
			l.guarda = Vector3(0, 0, 1)
			l.clip("supina", 0.0)
			v.luci.mare = 1.0
			v.luci.corrente = 0.0
	l.subito()
	_ogni = func() -> void: v._tieni_la_luce()


# --- la scala d'uscita dello show -------------------------------------------------------------------------------------

func _carica_uscita() -> void:
	# (con la vasca di là dal muro, com'è quando ci si volta salendo)
	await _vasca(&"palco")
	var m := RisalitaGioco.new()
	var u := UscitaShow.new()
	u.name = "Uscita"
	u.cemento = m._materiale("Concrete042C", 2.5)
	u.lamiere = m._materiale("MetalPlates013", 2.0)
	u.pericolo = m._materiale("PaintedMetal016", 0.6)
	u.giallo = m._materiale("PaintedMetal006", 1.0)
	u.pavimento = load("res://assets/fiume_lento/mat_cemento.tres")
	m.free()
	radice.add_child(u)
	u.costruisci()
	u.collega(zona)


func _viste_uscita() -> Dictionary:
	return {
		"01_voltato": [Vector3(-35.9, -1.4, 8.2), Vector3(-35.9, -1.85, 5.2)],
		"02_fianco_ovest": [Vector3(-35.5, -2.0, 7.0), Vector3(-36.75, 0.5, 5.7)],
		"03_pianerottolo": [Vector3(-35.9, -2.1, 7.0), Vector3(-35.85, -2.3, 4.0)],
		"04_dalla_cima": [Vector3(-36.0, 0.0, 12.8), Vector3(-36.0, 1.2, 5.6)],
	}


# --- il retro della giostra -------------------------------------------------------------------------------------------

func _carica_labirinto() -> void:
	# (dentro il suo capannone: il soffitto e le lampade che si vedono sopra i teli sono del fiume)
	zona = (load("res://scenes/risalita/fiume.tscn") as PackedScene).instantiate()
	radice.add_child(zona)
	for i in 1200:
		if zona.get(&"costruita"):
			break
		await get_tree().process_frame


func _viste_labirinto() -> Dictionary:
	var c := func(cella: String, dx := 0.0, dz := 0.0) -> Vector3: return zona.to_global(LabirintoCieli.centro(cella) + Vector3(dx, 0.0, dz))
	var su := Vector3.UP * 1.45
	return {
		"01_scala": [zona.to_global(Vector3(-34.5, 0, -2.4)), c.call("C2") + su],
		"02_j1": [c.call("C1"), c.call("C3") + su],
		"03_j1_vicino": [c.call("C2", 0.0, 0.5), c.call("C3") + su],
		"04_j2": [c.call("C3", 0.6, 0.3), c.call("C4", -0.5, -1.2) + su],
		"05_mezzogiorno": [c.call("C4", 0.3, 0.4), c.call("D4", 0.8, 0.0) + su],
		"06_tramonto": [c.call("D5", 0.0, 0.6), c.call("D7") + su],
		"07_j3_sbagliato": [c.call("C6", 0.8, 0.0), c.call("C5", -0.2, -0.4) + Vector3.UP * 0.4],
		"08_j4": [c.call("D8", 0.4, 0.0), c.call("C8", -1.2, 0.0) + su],
		"09_notte": [c.call("C9", 0.4, 0.0), c.call("A9") + su],
		"10_corridoio": [c.call("A8", 0.0, 0.4), c.call("A3") + su],
		"11_corridoio_fine": [c.call("A4"), c.call("A1", 0.0, 2.0) + su],
		"12_approdo": [zona.to_global(Vector3(-37.0, 0, 1.2)), zona.to_global(Vector3(-33.6, 0.9, -4.0))],
	}
