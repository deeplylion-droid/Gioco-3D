extends "res://tests/test_strada_080.gd"
## Collaudo delle zone di mezzo: la partita vera (gli stessi passi di test_strada_080, col giocatore, i tasti, lo stato, le scene) vista
## dai suoi occhi col renderer vero. Uno scatto ogni tot metri camminati o tot secondi da fermi, ogni tanto anche voltandosi indietro, e uno
## ogni volta che succede qualcosa. Fra uno scatto e l'altro non si disegna; durante lo scatto il gioco e' in pausa.
## La sala grande e gli interni restano in memoria ma non si disegnano (sul renderer software non ci stanno): sono di un'altra squadra.
## Uso: giro_mezzo.gd <cartella> da=<partenza> fa=<pezzi> [passo=2.5] [ogni=4] [dietro=2] [disegni=8] [dal=0] [al=9999] [minuti=48]
##      [preset=alto] [hud=1] [fermo=0] [in=x,y,z] [sala=1]
##   da: un file di tests/strada_080 (dopo_1, dopo_2) o una partenza di F9 (rapide, fiume, pozze, camerini, passerella, vasca_show, deposito)
##   fa: alle_rapide rapide al_fiume corridoio fiume labirinto infermeria pozze artisti camerini teatro vasca ritorno magazzino serranda
##   dal, al: si disegnano solo gli scatti con questi numeri (per dividere un giro in piu' lavori); a «al» si chiude
##   in: dopo il caricamento il giocatore si mette li'

const PEZZI := {
	"alle_rapide": &"_alle_rapide", "rapide": &"_rapide", "al_fiume": &"_al_fiume", "corridoio": &"_corridoio", "fiume": &"_fiume", "labirinto": &"_labirinto",
	"infermeria": &"_infermeria", "pozze": &"_pozze", "artisti": &"_alla_porta_degli_artisti", "camerini": &"_camerini", "teatro": &"_teatro_ombre",
	"vasca": &"_vasca_show", "ritorno": &"_ritorno_in_c3", "magazzino": &"_magazzino", "serranda": &"_deposito_e_serranda",
}
## I rami della sala che non si disegnano.
const NON_DISEGNA := ["Sala", "LuciSala", "Vasca", "Interni", "Piscina", "Vasche", "Polaroid", "Atmosfera", "Mascotte", "Gioco", "CieloSala", "BambiniBalconata", "Scarabocchi"]

var o := {}
var cartella := ""
var acceso := false
var _k := 0
var _fatti := 0
var _occupato := false
var _ultimo := Vector3.INF
var _t := 0.0
var _tempo := 0.0
var _tappa := "inizio"
var _evento := ""
var _camminati := 0
var _righe := PackedStringArray()
var _tolti := {}
var _inizio := 0
var _finito := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000000
	_inizio = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	cartella = o.get("cartella", "user://giro_mezzo")
	DirAccess.make_dir_recursive_absolute(cartella)
	if DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = false
	_giro.call_deferred()


func _giro() -> void:
	seed(int(o.get("seme", "5")))
	Game.pause_on_focus_loss = false
	Game.come_nel_gioco = true
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento"]:
		Engine.set_meta(m, true)
	Regista.attivo = true
	Grafica.ripristina_predefiniti()
	Grafica.applica_preset(o.get("preset", "alto"))
	if Grafica.risoluzione_dinamica:
		Grafica.risoluzione_dinamica.process_mode = Node.PROCESS_MODE_DISABLED
	if o.get("lingua", "") != "":
		TranslationServer.set_locale(o["lingua"])
	s = PASSI.new(self, check)
	GameState.checkpoint_reached.connect(func(id: Variant) -> void:
		_nota("checkpoint %s" % String(id).get_file()))
	GameState.player_died.connect(func(causa: Variant) -> void:
		_morti += 1
		_nota("MORTO (%s) in %s" % [causa, p.global_position.snapped(Vector3.ONE * 0.1) if p else "?"]))
	var da: String = o.get("da", "dopo_1")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/strada_080/%s.json" % da)) if da.begins_with("dopo_") else MenuProva.istantanea(da)
	GameState.prepara_ripresa(d)
	get_tree().change_scene_to_file(LEVEL)
	if not await _aspetta_sala():
		_chiudi()
		return
	_pota()
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is VisualInstance3D and level and not _finito:
			_forse_pota.call_deferred(n))
	if o.has("in"):
		var c := String(o["in"]).split_floats(",")
		p.teleport(Vector3(c[0], c[1], c[2]), deg_to_rad(c[3]) if c.size() > 3 else 0.0, 0.0)
		await s.passi(30)
	acceso = true
	for q in String(o.get("fa", "")).split(",", false):
		_nota("== %s" % q)
		_fermo = false
		var r: Variant = await call(PEZZI[q])
		if p == null or GameState.is_dying or (r is bool and not r) or _finito:
			_nota("il giro si ferma in %s" % q)
			break
	await s.passi(60)
	_chiudi()


## Dalla porta di servizio di C2 giu' per la scala e lungo il corridoio, fino al capannone (partendo dal fiume di F9).
func _corridoio() -> bool:
	p.teleport(_mr("PortaC2") + Vector3(0, 0.05, 0.3), PI, 0.0)
	await s.passi(40)
	return await s.vai("giù per la scala e il corridoio, fino al capannone", [_mr("CimaScalaFiume"), _mr("FondoScalaFiume"), _mr("PortaFiume")])


## In C3, oltre la grata, davanti al magazzino (il ritorno dalla vasca arriva qui).
func _magazzino() -> bool:
	p.add_item(&"keycard", 1, "Keycard")
	p.teleport(Vector3(-15.0, 0.03, 30.0), 0.0, 0.0)
	GameState.capture_snapshot("Tecnici/Logica/Checkpoint/CheckpointMagazzino", 160, Transform3D(Basis.IDENTITY, Vector3(-15.0, 0.03, 29.0)))
	await s.passi(60)
	return true


func check(c: bool, cosa: String) -> void:
	super.check(c, cosa)
	if not c and p:
		_nota("FALLITO %s" % cosa)
	_tappa = cosa.left(38)
	_evento = "e"


func _nota(cosa: String) -> void:
	print("  · %.1f s: %s" % [_tempo, cosa])
	_righe.append("%.1f\tNOTA\t%s" % [_tempo, cosa])
	_tappa = cosa.left(38)


# --- quello che si disegna ---------------------------------------------------------------------------------------------

func _pota() -> void:
	if o.get("sala", "0") == "1":
		return
	var via := 0
	for r: String in NON_DISEGNA:
		var n := level.get_node_or_null(r)
		if n:
			for v in n.find_children("*", "VisualInstance3D", true, false):
				via += _togli(v)
			if n is VisualInstance3D:
				via += _togli(n)
	for nome in String(o.get("togli", "Tecnici/Ambienti/CameraOnde,Tecnici/Ambienti/SalaPompe,Tecnici/Ambienti/Tunnel,Tecnici/Ambienti/Pozzo")).split(",", false):
		var n := level.get_node_or_null(NodePath(nome))
		if n:
			for v in n.find_children("*", "VisualInstance3D", true, false):
				via += _togli(v)
	print("GIRO: %d pezzi della sala non si disegnano, %.0f s" % [via, (Time.get_ticks_msec() - _inizio) / 1000.0])


func _togli(v: VisualInstance3D) -> int:
	if v is Light3D or _tolti.has(v.get_instance_id()):
		return 0
	_tolti[v.get_instance_id()] = true
	RenderingServer.instance_set_base(v.get_instance(), RID())
	return 1


func _forse_pota(n: Variant) -> void:
	if not is_instance_valid(n) or not (n as Node).is_inside_tree() or o.get("sala", "0") == "1":
		return
	var qui := String(level.get_path_to(n)) if is_instance_valid(level) and level.is_ancestor_of(n) else ""
	if qui.get_slice("/", 0) in NON_DISEGNA:
		_togli(n)


# --- gli scatti --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless" and not RenderingServer.render_loop_enabled:
		# (chi aspetta un fotogramma disegnato va avanti lo stesso)
		RenderingServer.frame_pre_draw.emit()
		RenderingServer.frame_post_draw.emit()
	if not acceso or _occupato or _finito:
		return
	_tempo += delta
	_t += delta
	if p == null or not p.is_inside_tree():
		return
	var qui := p.camera.global_position
	var mosso := qui.distance_to(_ultimo) if _ultimo != Vector3.INF else INF
	var ogni := float(o.get("ogni", "4"))
	var passo := float(o.get("passo", "2.5"))
	if (mosso >= passo and _t >= 0.7) or _t >= ogni or (_evento != "" and _t >= 0.7):
		var cammina := mosso >= passo
		_t = 0.0
		_ultimo = qui
		_evento = ""
		_k += 1
		if cammina:
			_camminati += 1
		if _k >= int(o.get("al", "99999")) or Time.get_ticks_msec() - _inizio > float(o.get("minuti", "48")) * 60000.0:
			_nota("basta: scatto %d, %.0f s" % [_k, (Time.get_ticks_msec() - _inizio) / 1000.0])
			_chiudi()
			return
		if _k >= int(o.get("dal", "0")):
			var ogni_quanti := int(o.get("dietro", "2"))
			_scatta(cammina and ogni_quanti > 0 and _camminati % ogni_quanti == 0)


func _scatta(anche_dietro: bool) -> void:
	_occupato = true
	var nome := "%03d_%s" % [_k, _pulito(_tappa)]
	var riga := "%.1f\t%s\t%s" % [_tempo, nome, _stato()]
	_righe.append(riga)
	if DisplayServer.get_name() == "headless":
		print("SCATTO ", riga)
		_occupato = false
		return
	var era_in_pausa := get_tree().paused
	get_tree().paused = true
	Grafica.aggiorna_environment()
	p.get_node(^"HUD").visible = o.get("hud", "1") == "1"
	RenderingServer.render_loop_enabled = true
	await _disegna(nome + "_a")
	if anche_dietro and p and p.camera:
		var cam := p.camera
		var prima := cam.transform
		var mondo := cam.global_transform
		var y := mondo.basis.get_euler().y + PI
		cam.global_transform = Transform3D(Basis.from_euler(Vector3(-0.06, y, 0.0)), mondo.origin)
		var lancia := p.water_pack.view_model as Node3D
		var c_era := lancia != null and lancia.visible
		if c_era:
			lancia.visible = false
		await _disegna(nome + "_i")
		if is_instance_valid(cam):
			cam.transform = prima
		if c_era and is_instance_valid(lancia):
			lancia.visible = true
	RenderingServer.render_loop_enabled = false
	get_tree().paused = era_in_pausa
	print("SCATTO %s  %.0f s, memoria %.1f GB" % [riga, (Time.get_ticks_msec() - _inizio) / 1000.0, OS.get_static_memory_usage() / 1e9])
	_occupato = false


func _disegna(nome: String) -> void:
	for i in int(o.get("disegni", "8")):
		await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	_fatti += 1


static func _pulito(t: String) -> String:
	var r := ""
	for c in t.to_lower():
		r += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else ("_" if not r.ends_with("_") else "")
	return r.trim_suffix("_").trim_prefix("_")


## Dove si e', che cosa si puo' fare, che cosa c'e' scritto sullo schermo.
func _stato() -> String:
	var z := p.water_pack
	var g := p.camera.global_basis.get_euler()
	return "\t".join([str(p.global_position.snapped(Vector3.ONE * 0.01)), "yaw %.0f pitch %.0f" % [rad_to_deg(g.y), rad_to_deg(g.x)], "comandi" if p.input_enabled else "fermo",
			"morto" if GameState.is_dying else "vivo", "lancia %s" % ("si vede" if z.view_model and (z.view_model as Node3D).is_visible_in_tree() and not LanciaRiposta.via(p) else ("via" if z.equipped else "senza")),
			"acqua %.0f" % z.tank_amount, "viola %.2f" % Grafica.nebbia_viola.quanto, " / ".join(_scritte())])


func _scritte() -> Array:
	var out := []
	for classe in ["Label", "RichTextLabel"]:
		for l: Control in get_tree().root.find_children("*", classe, true, false):
			var testo: String = (l as Label).text if l is Label else (l as RichTextLabel).get_parsed_text()
			if not l.is_visible_in_tree() or l.get_viewport() != get_tree().root or testo.strip_edges() == "":
				continue
			var a := l.self_modulate.a
			var n: Node = l
			while n is CanvasItem:
				a *= (n as CanvasItem).modulate.a
				n = n.get_parent()
			if a > 0.3:
				var r := l.get_global_rect()
				var fuori := "" if get_viewport().get_visible_rect().encloses(r) else " [FUORI %s]" % r
				out.append(testo.strip_edges().replace("\n", " · ") + fuori)
	return out


func _chiudi() -> void:
	if _finito:
		return
	_finito = true
	while _occupato:
		await get_tree().process_frame
	var f := FileAccess.open(cartella.path_join("righe.tsv"), FileAccess.WRITE)
	f.store_string("\n".join(_righe) + "\n")
	f.close()
	print("GIRO: finito, %d scatti in %.0f s, %d morti" % [_fatti, (Time.get_ticks_msec() - _inizio) / 1000.0, _morti])
	OS.kill(OS.get_process_id())
