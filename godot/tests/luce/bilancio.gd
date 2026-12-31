extends Node
## Il bilancio delle luci: carica una stanza una volta sola e scatta le stesse camere in più varianti, per sapere di quanto
## abbassare le lampade nuove prima di toccarle. Gira uguale sulla 0.6.1 (lì c'è solo la variante «com»).
##
## Uso: ... -- res://tests/luce/bilancio.gd <cartella> zona=<nome> [viste=a,b] [varianti=com,com:0.5] [disegni=10] [attesa=12]
##   zona: interni, sala, buia (la sala dopo il blackout), tecnici, tecnici_buio, fiume, torre, tunnel, infermeria, pozze, scale (quella di servizio). Le camere
##         sono quelle degli scatti di sempre (com-era, 082, manca); altre si scrivono: viste="x,y,z,mx,my,mz;…" (occhio e punto guardato).
##   varianti: «com» il gioco com'è; dopo i due punti il fattore di tutte le lampade; dopo la chiocciola il respiro della luna
##         (0-1), per esempio com:0.5@1. Un altro nome è una prova scritta in tests/luce/prove.json: {"zona": {"prova": {"nome del nodo
##         (con *), o luce@x,y,z la lampada più vicina": {"proprietà": valore, o "x0.5" per moltiplicare quello di adesso}}}}.
##         «shader:nome» è un parametro del materiale, «chiama:funzione» la chiama col valore (e non si torna indietro);
##         «nome/luci» sono le lampade dentro quel nodo;
##         «res://…gd» è un interruttore, la variabile statica di uno script (per gli effetti: attesa=90, che ci mettono un po');
##         «lei»: {"vicina": 0.9} è lei che sta arrivando (la vignettatura si stringe; attesa=90).
##         «riflessi»: {"schermo": false} spegne quelli nello spazio dello schermo, {"sonde": false} le ReflectionProbe, {"bagnato": false} asciuga le superfici
##         (umidità e pozzanghere dei materiali, e le mesh delle pozzanghere). Le prove «r_…» ci sono in tutte le zone (chiave «*» del file).
##         «ambiente»: {"di": "tecnici"} dà alla camera l'ambiente di LookTecnici (nella 0.6.1 la sua scatola copriva anche gli interni).
##   film=96: dopo lo scatto di ogni prova (di «com» se è da sola), altrettanti fotogrammi a 24 al secondo, con la testa che gira appena.
##   peso=1: per ogni camera misura che cosa pesa, togliendo una cosa per volta (ombre, lampade, materiali, rimbalzo, nebbia…).
##   elenco=1: per ogni camera stampa le lampade accese che la toccano, e quante fanno ombra (senza schermo stampa solo quello).
##   da_sola=1: gli interni senza passare dalla sala (in locale, con scatto.sh); la sala senza le altre zone. scala=0.5: disegna a metà
##         risoluzione, per tarare in fretta.
## I file: <zona>_<vista>__<variante>.jpg (i due punti diventano x, la chiocciola r).

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := preload("res://tests/collaudo/parti_sala.gd")
## nome: [piedi, punto guardato] per il giocatore, che guarda da 1,7 m nella sala e da 1,6 altrove.
const CAMERE := {
	"interni": {"corridoio": [Vector3(11.5, 0, 39.55), Vector3(-0.7, 1.25, 39.85)], "corridoio_meta": [Vector3(3.0, 0, 39.6), Vector3(-9.0, 1.3, 39.7)],
			"spogliatoi": [Vector3(-2.9, 0, 37.65), Vector3(-3.4, 1.15, 28.9)], "lavapiedi": [Vector3(0, 0, 29.5), Vector3(0.1, 1.2, 22.9)],
			"stanzino": [Vector3(1.8, 0, 32.35), Vector3(5.5, 1.0, 32.6)],
			"cabine": [Vector3(-10.75, 0, 38.0), Vector3(-10.6, 1.3, 29.0)]},
	"sala": {"a_ingresso": [Vector3(0, 0, 19.2), Vector3(0, 1.9, 10)], "c_piscina_spiaggia": [Vector3(2, -0.15, -11), Vector3(-1, -1.6, 1.5)],
			"d_area_bimbi": [Vector3(-12.5, 0, -4.5), Vector3(-12.3, 3.4, -15)]},
	"buia": {"a_ingresso": [Vector3(0, 0, 19.2), Vector3(0, 1.9, 10)], "serranda": [Vector3(-15, 0, 19), Vector3(-6, 1.5, 4)],
			"bordo": [Vector3(-9.5, 0, 9), Vector3(4, 1.2, -12)], "bimbi": [Vector3(-12.5, 0, -4.5), Vector3(-12.3, 3.4, -15)]},
	"tecnici": {"camera": [Vector3(1.4, 0, 0.9), Vector3(20, 1.9, -0.4)], "pompe": [Vector3(40.5, 0, 3.2), Vector3(34, 1, -4.2)],
			"vasca": [Vector3(39.6, 0, 3.1), Vector3(36, -0.2, 0.4)]},
	"fiume": {}, "torre": {}, "tunnel": {},
	"infermeria": {"stanza": [Vector3(1.6, 0.05, 3.0), Vector3(-0.6, 1.0, -2.0)], "lettino": [Vector3(1.2, 0, 0.6), Vector3(2.75, 0.7, 2.1)],
			"lastre": [Vector3(0.5, 0, -1.2), Vector3(0.5, 1.4, -3.2)], "lumino": [Vector3(0.6, 0, -0.6), Vector3(-1.2, 1.2, 3.2)]},
	"pozze": {"ingresso": [Vector3(0, 0, 3.4), Vector3(0, 0.2, -2)], "angolo": [Vector3(-3.4, 0, 3.4), Vector3(2, 0, -2)],
			"fondo": [Vector3(3.4, 0, -3.4), Vector3(-2, 0, 2)]},
}
## Le stanze che si caricano da sole, dopo il blackout, col giocatore vero fermo dentro (come scatti_veri.gd).
const DA_SOLE := {"infermeria": "res://scenes/risalita/infermeria.tscn", "pozze": "res://scenes/risalita/stanza_pozze.tscn"}

var o := {}
var cartella := ""
var p: Player
var cam: Camera3D
var regia: Node          # RegiaLuce, se c'è
var bianche: Node        # LuciBianche
var livello: Node
var _sala: Node
var _parti: RefCounted   # la sala leggera


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	for x in a.slice(2):
		o[x.get_slice("=", 0)] = x.substr(x.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(cartella)
	regia = get_node_or_null(^"/root/RegiaLuce")
	bianche = get_node_or_null(^"/root/LuciBianche")
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset("alto")
	Grafica.imposta("antialiasing", 2)
	if Grafica.valori.has("risoluzione_dinamica"):      # (sul renderer software scenderebbe di qualità da sola)
		Grafica.imposta("risoluzione_dinamica", false)
	if o.has("scala"):
		Grafica.imposta("scala_rendering", float(o["scala"]))
	_disegna(false)      # finché si carica
	var zona: String = o.get("zona", "")
	await _carica(zona)
	for i in 40:
		await get_tree().process_frame
	var viste := _viste(zona)
	print("caricata ", zona, " in ", Time.get_ticks_msec() / 1000, " s")
	for v in String(o.get("varianti", "com")).split(",", false):
		_variante(v)
		await _passano(30)
		for nome: String in viste:
			_vai(viste[nome])
			var fermi: float = await _passano(int(o.get("attesa", "12")))
			_vai(viste[nome])
			_fermi()
			if o.has("elenco"):
				_elenco(nome)
			if DisplayServer.get_name() == "headless":      # (senza schermo: solo l'elenco delle lampade)
				print("%s: un fotogramma di logica %.0f ms" % [nome, fermi])
				continue
			_disegna(true)
			var quanti := int(o.get("disegni", "10"))
			var da := 0
			for i in quanti:
				await RenderingServer.frame_post_draw
				if i == quanti / 2 - 1:      # (la prima metà compila e si assesta: il tempo si prende sulla seconda)
					da = Time.get_ticks_usec()
			var ms := (Time.get_ticks_usec() - da) / 1000.0 / maxf(quanti - quanti / 2, 1.0)
			var img := get_viewport().get_texture().get_image()
			_disegna(false)
			var file := "%s_%s__%s.jpg" % [zona, nome, v.replace(":", "x").replace("@", "r")]
			img.save_jpg(cartella.path_join(file), 0.92)
			print("salvato ", file, "  ", Time.get_ticks_msec() / 1000, " s   un fotogramma %.0f ms, senza disegnarlo %.0f" % [ms, fermi])
			if o.has("peso"):
				await _peso(nome)
			if o.has("film") and (v != "com" or o.get("varianti", "com") == "com"):
				await _film(viste[nome], "%s_%s__%s" % [zona, nome, v], int(o["film"]))
	_disegna(true)      # (con la vista spenta gli interni non uscivano più)
	get_tree().quit()


## Un filmato della vista: [param quanti] fotogrammi, 24 al secondo, larghi 960, con la testa che gira appena (per vedere cose che si muovono).
func _film(vista: Array, nome: String, quanti: int) -> void:
	_disegna(true)
	Engine.time_scale = Engine.physics_ticks_per_second / 24.0      # (la corsa va a 60 fotogrammi al secondo fissi)
	for i in quanti:
		var t := i / 24.0
		var k := smoothstep(0.0, 1.0, float(i) / quanti) - 0.5
		cam.look_at_from_position(vista[0] + Vector3(0, 0.004 * sin(t * 1.9), 0), vista[1])
		cam.rotate_y(deg_to_rad(1.6 * k))
		cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(0.18 * sin(t * 1.9)))
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_jpg(cartella.path_join("%s_film%03d.jpg" % [nome, i]), 0.95)
	Engine.time_scale = 1.0
	_disegna(false)
	print("filmato di ", quanti, " fotogrammi, ", Time.get_ticks_msec() / 1000, " s")


## Che cosa pesa in questa vista: quanto dura un fotogramma com'è, e togliendo una cosa per volta. Sul renderer software conta il lavoro
## per ogni punto dello schermo: i millisecondi non sono quelli di una scheda vera, le proporzioni sì, all'incirca.
func _peso(vista: String) -> void:
	var env: Environment = get_viewport().get_camera_3d().environment
	if env == null:
		env = get_viewport().find_world_3d().environment
	var radice := get_tree().root
	var luci := radice.find_children("*", "Light3D", true, false)
	var grigio := StandardMaterial3D.new()
	grigio.albedo_color = Color(0.35, 0.35, 0.35)
	var togli := {
		"com'è": [], "le ombre": [luci, "shadow_enabled", false], "tutte le lampade": [luci, "visible", false],
		"i materiali (tutto grigio)": [radice.find_children("*", "GeometryInstance3D", true, false), "material_override", grigio],
		"il rimbalzo": [radice.find_children("*", "VoxelGI", true, false), "visible", false],
		"la nebbia volumetrica": [[env], "volumetric_fog_enabled", false], "i riflessi a schermo": [[env], "ssr_enabled", false],
		"l'ombra di contatto": [[env], "ssao_enabled", false], "la luce indiretta a schermo": [[env], "ssil_enabled", false],
		"nebbia bassa e vapore": [radice.find_children("AriaCorridoio", "", true, false), "visible", false], "com'è, di nuovo": []}
	_disegna(true)
	get_tree().paused = true      # (i neon si riaccendono da soli)
	for cosa: String in togli:
		var t: Array = togli[cosa]
		var prima := []
		for n: Object in (t[0] if t else []):
			prima.append(n.get(t[1]))
			n.set(t[1], t[2])
		for i in 3:
			await RenderingServer.frame_post_draw
		var da := Time.get_ticks_usec()
		for i in 5:
			await RenderingServer.frame_post_draw
		print("PESO %s  senza %-30s %6.0f ms" % [vista, cosa, (Time.get_ticks_usec() - da) / 5000.0])
		for i in prima.size():
			t[0][i].set(t[1], prima[i])
	get_tree().paused = false
	_disegna(false)


## Mentre si carica e si aspetta non si disegna: sul renderer software un fotogramma dura secondi. (Fermare solo il giro del disegno non
## basta: negli interni qualcosa la vista la chiede lo stesso.)
func _disegna(si: bool) -> void:
	RenderingServer.render_loop_enabled = si
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), si)


## Passano [param quanti] fotogrammi del gioco, ma svelti: al massimo sei, col tempo che corre. Restituisce quanti millisecondi è
## durato ognuno.
func _passano(quanti: int) -> float:
	var veri := mini(quanti, 6)
	var da := Time.get_ticks_usec()
	Engine.time_scale = float(quanti) / veri
	for i in veri:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	return (Time.get_ticks_usec() - da) / 1000.0 / veri


# --- le varianti --------------------------------------------------------------------------------

func _variante(v: String) -> void:
	var respiro := float(v.get_slice("@", 1)) if "@" in v else 0.4
	v = v.get_slice("@", 0)
	var forza := float(v.get_slice(":", 1)) if ":" in v else 1.0
	if regia:
		regia.get(&"tempesta").call(&"posa", 0.0, respiro)
	if bianche and &"prova" in bianche:
		bianche.set(&"prova", forza)
	_rimetti()
	var nome := v.get_slice(":", 0)
	if nome != "com":
		var prove: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/luce/prove.json"))
		var prova: Dictionary = prove.get(o.get("zona", ""), {}).get(nome, prove.get("*", {}).get(nome, {}))
		if prova.is_empty():
			push_error("bilancio: non trovo la prova «%s»" % nome)
		for chi: String in prova:
			_metti(chi, prova[chi])
	print("variante ", v, " luna ", respiro)


var _prima: Array = []      # [oggetto, proprietà, valore di prima, è un parametro dello shader]
var _lei := 0.0


func _process(_delta: float) -> void:
	if _lei > 0.0 and get_viewport().get_camera_3d():
		get_node(^"/root/LuceDiLei").call(&"segnala", self, _lei, get_viewport().get_camera_3d().global_position)


func _rimetti() -> void:
	for x in _prima:
		if is_instance_valid(x[0]):
			if x[3]:
				(x[0] as ShaderMaterial).set_shader_parameter(x[1], x[2])
			else:
				x[0].set(x[1], x[2])
	_prima.clear()
	_lei = 0.0


func _metti(chi: String, che: Dictionary) -> void:
	if chi == "lei":
		_lei = che["vicina"]
		return
	if chi == "riflessi":
		_riflessi(che)
		return
	if chi == "ambiente":
		var e := AmbienteHorror.crea(false)      # (come LookTecnici._crea_ambiente)
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color.BLACK
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.35, 0.55, 0.65)
		e.ambient_light_energy = 0.1
		_prima.append([cam, &"environment", cam.environment, false])
		cam.environment = e
		for n in get_tree().root.find_children("*", "LookInterni", true, false):      # (appena la camera entra le danno il loro: si cambia anche lì)
			_prima.append([n, &"ambiente", n.get(&"ambiente"), false])
			n.set(&"ambiente", e)
		Grafica.aggiorna_environment()
		print("  ambiente dei tecnici: esposizione ", e.tonemap_exposure, " nebbia ", e.volumetric_fog_density)
		return
	var trovati := get_tree().root.find_children(chi.trim_suffix("/luci"), "", true, false)
	if chi.ends_with("/luci"):      # (le lampade dentro i nodi trovati)
		var dentro: Array[Node] = []
		for n in trovati:
			dentro.append_array(n.find_children("*", "Light3D", true, false))
		trovati = dentro
	elif chi.begins_with("res://"):      # (un interruttore: la variabile statica di uno script)
		var sc: Script = load(chi)
		for k: String in che:
			_prima.append([sc, k, sc.get(k), false])
			sc.set(k, che[k])
			print("  ", chi.get_file(), " ", k, " = ", sc.get(k))
		return
	if chi.begins_with("luce@"):      # (la lampada più vicina a un punto: molte non hanno un nome)
		var q := chi.trim_prefix("luce@").split_floats(",")
		trovati = _luci(Vector3(q[0], q[1], q[2]), 1.5).slice(0, 1)
	if trovati.is_empty():
		push_error("bilancio: nessun nodo «%s»" % chi)
	for n in trovati:
		for k: String in che:
			var o_: Object = n
			if k.begins_with("chiama:"):
				n.call(StringName(k.trim_prefix("chiama:")), che[k])
				continue
			var via := k
			var shader := k.begins_with("shader:")
			if shader:
				via = k.trim_prefix("shader:")
				o_ = n.get(&"material_override") if n.get(&"material_override") else n.get(&"material")
			if not shader and not via in o_:
				continue      # (un altro nodo con lo stesso nome)
			var prima: Variant = (o_ as ShaderMaterial).get_shader_parameter(via) if shader else o_.get(via)
			_prima.append([o_, via, prima, shader])
			var v: Variant = che[k]
			if v is String and (v as String).begins_with("x"):
				v = prima * float((v as String).substr(1))
			elif v is Array and (v as Array).size() == 3:
				v = Color(v[0], v[1], v[2]) if prima is Color else Vector3(v[0], v[1], v[2])
			if shader:
				(o_ as ShaderMaterial).set_shader_parameter(via, v)
			else:
				o_.set(via, v)
	print("  ", chi, " ", che, ": ", trovati.size(), " nodi")


## I riflessi, un sistema per volta: a schermo (SSR), le sonde, il bagnato dei materiali.
func _riflessi(che: Dictionary) -> void:
	var radice := get_tree().root
	if che.has("schermo"):
		var c := get_viewport().get_camera_3d()
		var amb: Array[Environment] = [get_viewport().find_world_3d().environment, c.environment if c else null]
		for n: WorldEnvironment in radice.find_children("*", "WorldEnvironment", true, false):
			amb.append(n.environment)
		for e in amb:
			if e and e.ssr_enabled != bool(che["schermo"]):
				_prima.append([e, &"ssr_enabled", e.ssr_enabled, false])
				e.ssr_enabled = che["schermo"]
	if che.has("sonde"):
		for n: ReflectionProbe in radice.find_children("*", "ReflectionProbe", true, false):
			_prima.append([n, &"visible", n.visible, false])
			n.visible = che["sonde"]
	if not che.get("bagnato", true):
		for n: Node3D in radice.find_children("*pozz*", "MeshInstance3D", true, false):
			_prima.append([n, &"visible", n.visible, false])
			n.visible = false
		var visti := {}
		for n: GeometryInstance3D in radice.find_children("*", "GeometryInstance3D", true, false):
			var mm: Array = [n.material_override]
			if n is MeshInstance3D and (n as MeshInstance3D).mesh:
				for i in (n as MeshInstance3D).mesh.get_surface_count():
					mm.append((n as MeshInstance3D).get_active_material(i))
			for m: Variant in mm:
				if not m is ShaderMaterial or visti.has(m):
					continue
				visti[m] = true
				for q: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
					if q["name"] in ["umidita", "pozzanghere", "base_wetness", "puddle_amount", "forza_acqua"]:
						_prima.append([m, StringName(q["name"]), (m as ShaderMaterial).get_shader_parameter(q["name"]), true])
						(m as ShaderMaterial).set_shader_parameter(q["name"], 0.0)
	print("  riflessi ", che, ": ", _prima.size(), " cose cambiate")


## Le lampade accese entro [param entro] metri dal punto (dalla più vicina).
func _luci(da: Vector3, entro: float) -> Array:
	var out := get_tree().root.find_children("*", "Light3D", true, false).filter(func(l: Node) -> bool:
		return not l is DirectionalLight3D and (l as Light3D).is_visible_in_tree() and (l as Light3D).global_position.distance_to(da) < entro)
	out.sort_custom(func(x: Light3D, y: Light3D) -> bool: return x.global_position.distance_squared_to(da) < y.global_position.distance_squared_to(da))
	return out


func _elenco(vista: String) -> void:
	var c := get_viewport().get_camera_3d()
	var ombre := 0
	print("LUCI ", vista, " da ", c.global_position.snappedf(0.1))
	for l: Light3D in _luci(c.global_position, 45.0):
		var r := l.get_param(Light3D.PARAM_RANGE)
		if not c.is_position_in_frustum(l.global_position) and l.global_position.distance_to(c.global_position) > r + 8.0:
			continue
		ombre += int(l.shadow_enabled)
		var f: float = bianche.call(&"_fattore_di", l) if bianche and bianche.has_method(&"_fattore_di") else 1.0
		print("  %-34s %s  energia %.2f x%.1f  portata %.1f  (%.2f %.2f %.2f)%s%s  %.0f m" % [String(l.get_parent().name) + "/" + String(l.name),
				l.global_position.snappedf(0.1), l.light_energy, f, r, l.light_color.r, l.light_color.g, l.light_color.b, "  ombra" if l.shadow_enabled else "",
				"  sagoma" if l.light_projector else "", l.global_position.distance_to(c.global_position)])
	print("  con l'ombra: ", ombre)


# --- le camere ----------------------------------------------------------------------------------

func _viste(zona: String) -> Dictionary:
	var chieste: String = o.get("viste", "")
	var out := {}
	if ";" in chieste or chieste.count(",") == 5 and chieste.get_slice(",", 0).is_valid_float():
		for r in chieste.split(";", false):
			if not "," in r:      # (un nome in mezzo ai numeri)
				out.merge(_per_nome(zona, [r]))
				continue
			var c := r.split_floats(",")
			# (il giocatore si mette dai piedi)
			out["v%02d" % out.size()] = [Vector3(c[0], c[1] - (0.0 if cam else p.stand_eye_height), c[2]), Vector3(c[3], c[4], c[5])]
		return out
	return _per_nome(zona, Array(chieste.split(",", false)))


func _per_nome(zona: String, nomi: Array) -> Dictionary:
	var tutte := {}
	match zona:
		"fiume":
			var f: Dictionary = load("res://tests/scatti_fiume_gioco.gd").camere()
			f["galleria"] = [Vector3(-38.2, 0.6, 14.0), Vector3(-38.6, 1.3, 0.0)]      # (la corsia del ritorno, verso l'approdo)
			for k in ["imbarco", "ramo", "bivio3", "approdo"] if nomi.is_empty() else nomi:
				tutte[k] = f[k]
		"torre":
			var sc: Script = load("res://tests/scatti_torre.gd")
			var t: Dictionary = sc.get_script_constant_map()["SCATTI"]
			for k in ["p0_portone", "p2_se6", "vista_giu"] if nomi.is_empty() else nomi:
				tutte[k] = [sc.b(t[k][0]), sc.b(t[k][1]), t[k][2]]
		"scale":
			var k: Dictionary = (load("res://scripts/risalita/risalita_gioco.gd") as GDScript).get_script_constant_map()
			var pz: Dictionary = (k["P"] as GDScript).get_script_constant_map()
			var y: float = k["Y"]
			var xs: float = k["CENTRO_POZZE"].x + pz["PORTA_X"]
			var z: float = k["CENTRO_POZZE"].z - pz["MEZZA"] - pz["MURO"] - 1.2      # (a metà della scala, larga due metri)
			var xc := xs + 10.9      # la cima: due rampe da 15 gradini e un pianerottolo
			var c3: Vector3 = k["PORTA_C3"]
			var s := {"piede": [Vector3(xs, y + 1.6, z), Vector3(xs + 8.0, -1.0, z)], "cima": [Vector3(xc + 1.0, 1.6, z), Vector3(xs + 2.0, y + 1.0, z)],
					"tratto": [Vector3(xc + 1.0, 1.6, z - 0.4), Vector3(xc + 1.0, 1.2, c3.z)], "piano": [Vector3(xc + 1.2, 1.6, c3.z), Vector3(c3.x, 1.3, c3.z)],
					"personale": [Vector3(-35.0, y + 1.6, 50.5), Vector3(-35.0, y + 1.3, 48.0)]}
			var m := livello.get_node_or_null(^"Risalita/Marker")
			if m:      # (la scala e il corridoio che vanno al fiume)
				var fondo := (m.get_node(^"FondoScalaFiume") as Node3D).global_position
				s["scala_fiume"] = [(m.get_node(^"CimaScalaFiume") as Node3D).global_position + Vector3(0, 1.6, 0), fondo + Vector3(0, 1.0, 0)]
				s["corridoio_fiume"] = [fondo + Vector3(0, 1.6, 1.2), (m.get_node(^"PortaFiume") as Node3D).global_position + Vector3(0, 1.2, 1.0)]
			for n in s:
				if nomi.is_empty() or n in nomi:
					tutte[n] = s[n]
		"tunnel":
			var t: Node = load("res://tests/scatti_sottomarino.gd").new()
			for k in ["02_partenza", "30_palombaro", "08_volta"] if nomi.is_empty() else nomi:
				var s: Array = t.SCATTI[k]
				tutte[k] = [t._occhio(_sala, s[0], s[1], s[2]), t._occhio(_sala, s[3], s[4], s[5]), s[6]]
			t.free()
		_:
			var t: Dictionary = CAMERE[zona.trim_suffix("_buio")]
			for k in t:
				if nomi.is_empty() or k in nomi:      # (con la camera libera i piedi diventano occhi)
					tutte[k] = [t[k][0] + Vector3(0, 1.7 if _parti else 1.6, 0), t[k][1]] if cam else t[k]
	return tutte


func _vai(v: Array) -> void:
	if cam:
		cam.fov = v[2] if v.size() > 2 else 62.0
		cam.look_at_from_position(v[0], v[1])
		if p and o.get("zona", "") != "scale":
			p.global_position = v[0] - Vector3(0, 1.6, 0)
		if _parti:
			_parti.call(&"accendi", v[0], v[1])
	else:
		p.teleport(v[0], 0.0, 0.0)
		p.look_at_point(v[1])
		p.teleport(v[0], p.yaw, p.pitch)      # (corpo e testa già girati: se no la camera, messa qui sotto, girava due volte)
		if p.has_method(&"get_aim_transform"):
			p.camera.global_transform = p.get_aim_transform()


func _fermi() -> void:
	for n in get_tree().root.find_children("*", "Neon", true, false):
		if (n as Neon).modalita == Neon.Modalita.SFARFALLA:
			(n as Neon).modalita = Neon.Modalita.STABILE
		if (n as Neon).modalita in [Neon.Modalita.STABILE, Neon.Modalita.GUASTO]:      # (accesi, anche se erano a metà di uno sfarfallio)
			n.set(&"_raffica", 0.0)
			n.set(&"_attesa", 1000.0)
			n.call(&"_applica", 1.0)
	for n in get_tree().root.find_children("*", "LuceEmergenza", true, false):      # (quelle che pulsano, piene)
		if (n as LuceEmergenza).modalita == LuceEmergenza.Modalita.PULSANTE:
			(n as LuceEmergenza).modalita = LuceEmergenza.Modalita.FISSA
	for n in get_tree().root.find_children("*", "", true, false):      # (la lampada a conchiglia che muore, piena; il mare negli oblò, basso: il fascio blu intero)
		if &"livello_fermo" in n:
			n.set(&"livello_fermo", -0.9)
		elif &"ferma" in n and n is OmniLight3D:
			n.set(&"ferma", 1.0)


# --- le stanze ----------------------------------------------------------------------------------

func _carica(zona: String) -> void:
	match zona:
		"scale":
			# i corridoi e le scale della risalita, dopo il blackout: senza le stanze (chi gioca resta lontano) e senza la sala
			GameState.luci = GameState.Luci.BLACKOUT
			var ps: RefCounted = PARTI.new()
			livello = await ps.call(&"carica", get_tree(), ["Risalita"], SALA, false)
			p = ps.get(&"giocatore")
			p.process_mode = Node.PROCESS_MODE_DISABLED
			p.global_position = Vector3(0, 0, 19)
			_camera()
			await _fotogrammi(120)
		"sala", "buia" when o.has("da_sola"):
			await _sala_leggera(zona == "buia")
		"sala", "buia":
			livello = (load(SALA) as PackedScene).instantiate()
			var n := livello.get_node_or_null(^"Interni")      # (dalle camere della sala non si vedono, e la memoria non basta)
			if n:
				n.get_parent().remove_child(n)
				n.free()
			get_tree().root.add_child(livello)
			get_tree().current_scene = livello
			await _giocatore(true)
			for t in livello.find_children("*", "Tempesta", true, false):
				(t as Tempesta).automatica = false
			if zona == "buia":
				GameState.imposta_luci(GameState.Luci.BLACKOUT)
			else:
				var lamp := livello.get_node_or_null(^"Vasca/Sfarfallio")
				if lamp and lamp.has_method(&"turn_on"):
					lamp.call(&"turn_on")
			p.stand_eye_height = 1.7
			await _fotogrammi(20)
		"tecnici", "tecnici_buio":
			get_tree().change_scene_to_file("res://scenes/tecnici/tecnici.tscn")
			await _giocatore(false)
			livello = get_tree().current_scene
			await _fotogrammi(20)
			if zona == "tecnici_buio":      # (dal gioco, come il risveglio: lo seguono LookTecnici e tutte le altre)
				GameState.imposta_luci(GameState.Luci.BLACKOUT)
				await _fotogrammi(90)
			else:
				(livello.find_child("LuciTecnici", true, false) as LookTecnici).imposta_stato(0)
		"interni":
			Engine.set_meta(&"cabine_subito", true)      # (quelle dietro la porta stagna si caricano a richiesta)
			if o.has("da_sola"):      # (senza passare dalla sala: molta meno memoria, per gli scatti in locale)
				var i := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
				i.set(&"giocatore_proprio", false)
				i.position = Vector3(-9.7, 0.0, 40.9)
				await _col_giocatore(i, GameState.Luci.PRIMA_DEL_RISVEGLIO)
			else:
				var ps: RefCounted = PARTI.new()
				livello = await ps.carica(get_tree(), ["Interni"], SALA, false)
				p = ps.giocatore
				p.process_mode = Node.PROCESS_MODE_DISABLED
			_camera()
		"infermeria", "pozze":
			await _col_giocatore((load(DA_SOLE[zona]) as PackedScene).instantiate() as Node3D, GameState.Luci.BLACKOUT)
		"fiume", "torre", "tunnel":
			var we := WorldEnvironment.new()
			we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
			we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
			get_tree().root.add_child(we)
			if zona == "tunnel":
				var s := SalaSottomarino.new()
				s.name = "SalaSottomarino"
				get_tree().root.add_child(s)
				s.costruisci()
				_sala = s
			else:
				_sala = (load("res://scenes/risalita/fiume.tscn" if zona == "fiume" else "res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate()
				get_tree().root.add_child(_sala)
			livello = _sala
			_camera()
			await _fotogrammi(60)


## La sala senza la logica che prepara le altre zone (intera non sta nei 16 GB del renderer software): vasche, lampade, cupola, vetrate,
## al loro posto, e la scia di bava; accese solo le mesh entro 22 m dalla vista. Mancano la pioggia e chi sta nelle altre stanze.
func _sala_leggera(al_buio: bool) -> void:
	GameState.luci = GameState.Luci.BLACKOUT if al_buio else GameState.Luci.PRIMA_DEL_RISVEGLIO
	_parti = PARTI.new()
	livello = await _parti.call(&"carica", get_tree(), ["Sala", "LuciSala", "Vasca", "Piscina", "Vasche", "Gioco/Campana", "Gioco/Vetrate", "Gioco/Ordine", "Gioco/RitornoAlBuio"], SALA)
	p = _parti.get(&"giocatore")
	p.process_mode = Node.PROCESS_MODE_DISABLED
	_senza_mano()
	const DUE_ETA := "res://scripts/game/sala_di_prima.gd"
	if ResourceLoader.exists(DUE_ETA):      # (i muri nuovi del buio)
		(load(DUE_ETA) as GDScript).call(&"entra", livello)
	var lei := livello.get_node_or_null(^"Vasca/Medusa") as Node3D
	if lei and al_buio:
		lei.process_mode = Node.PROCESS_MODE_DISABLED
		(_parti.get(&"sempre") as Array).append(lei)
		lei.visible = false
	var spegne := LuciRisveglio.new()      # (al blackout spegne tutto tranne le rosse: nella sala intera è fra i suoi nodi)
	livello.add_child(spegne)
	_camera()
	await _fotogrammi(240)


## La stanza da sola, con l'ambiente della sala e il giocatore vero, fermo (come scatti_veri.gd).
func _col_giocatore(stanza: Node3D, luci: int) -> void:
	livello = Node3D.new()
	get_tree().root.add_child(livello)
	get_tree().current_scene = livello
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	livello.add_child(we)
	GameState.luci = luci as GameState.Luci
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	livello.add_child(p)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.stand_eye_height = 1.6
	p.water_pack.set_equipped(false, false)      # (senza lancia, come gli scatti della 0.6.1 di queste stanze)
	_senza_mano()
	livello.add_child(stanza)
	await _fotogrammi(200)


func _camera() -> void:
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 200.0
	get_tree().root.add_child(cam)
	cam.make_current()


func _giocatore(aspetta: bool) -> void:
	await _fotogrammi(10)
	get_tree().paused = false
	p = GameState.player
	for i in 400 if aspetta else 0:
		if p.input_enabled:
			break
		await get_tree().process_frame
	_senza_mano()


## (la mano davanti alla camera, finché c'è)
func _senza_mano() -> void:
	for via: NodePath in [^"HUD", ^"Head/Camera3D/Corpo"]:
		var n := p.get_node_or_null(via)
		if n:
			n.set(&"visible", false)


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame
