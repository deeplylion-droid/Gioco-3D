class_name RiscaldamentoShader
extends Node
## Il riscaldamento degli shader dietro la schermata di caricamento dell'avvio (blocchi al primo avvio, v0.3.14: su un
## PC nuovo, con la cache degli shader vuota, ogni shader nuovo si compila al primo uso sul thread principale; i
## materiali campione delle zone (torre, oblò, Risalita, tunnel) si creavano tutti insieme entrando nella sala o a
## gioco avviato, 100-150 ms l'uno sulla CPU della CI). Qui, mentre la barra della schermata si muove:
## 1. gli shader dei materiali campione si creano uno alla volta, al più [constant MS_PER_FOTOGRAMMA] ms per
##    fotogramma (sempre almeno uno);
## 2. poi gli stessi materiali si disegnano su una sfera in un SubViewport fuori vista, con luci con le ombre e
##    l'ambiente della sala, qualcuno per fotogramma, così anche le loro pipeline finiscono nella cache.
## I materiali restano tenuti per tutta la partita ([member _tenuti]): i loro shader non si ricompilano più quando le
## zone li creano di nuovo. Con la cache già piena tutto dura pochi fotogrammi.
##
## Dalla 0.8.2 (segnalazione dell'utente: «è tutto scattoso e non va avanti») due regole:
## - prima nei thread, poi sullo schermo. Un pezzo nuovo sta un attimo fuori dall'inquadratura: il motore lo vede e ne prepara le pipeline
##   nei suoi thread. Disegnato subito, il fotogramma aspettava che fossero pronte, da 50 a 300 ms per volta ([method _prima_nei_thread]);
## - c'è un tetto. Quando tutto il resto è pronto ([member basta_poco]) restano [constant CODA_S] secondi, e comunque non più di
##   [constant TETTO_S]: poi si gioca, e i materiali rimasti li prepara [RiscaldamentoDopo] senza disegnare e senza fermare niente.

signal finito

## Solo per i test col renderer vero e per la prova su Vulkan della CI (--riscaldamento-base) (su llvmpipe tutto insieme non sta in memoria, o nel tempo): senza i campioni delle
## squadre, che compila test_campioni_squadre; e senza lei all'oblò e la lancia, che guarda test_riscaldamento_pipeline.
static var senza_squadre := false
static var senza_lei := false

## Quanto lavoro per fotogramma (la schermata non deve mai fermarsi più di 100 ms).
const MS_PER_FOTOGRAMMA := 30.0
## I campioni delle squadre: materiali (.tres) e scene piccole (.tscn), una cartella per squadra (LEGGIMI.md lì dentro).
const CAMPIONI := "res://riscaldamento/"
const RISALITA := "res://scenes/risalita/materiali_campione.tres"
const AMBIENTE := "res://addons/grafica/sala/ambiente_sala.tres"

## I materiali già passati di qui: tenuti per tutta la partita (gli shader vivono finché c'è un materiale).
static var _tenuti: Array[Material] = []

## Quanti materiali in tutto e quanti fatti (shader creati e disegnati).
var totale := 0
var fatti := 0
var concluso := false
## La sala e i suoi pezzi sono pronti: si aspetta solo questo (lo dice Caricamento).
var basta_poco := false
## Quanto si aspetta in più quando il resto è pronto, e quanto in tutto (s).
const CODA_S := 4.0
const TETTO_S := 30.0
## Prima di tanti secondi non si smette comunque: la prima discesa ne dura di più ([Discesa]).
const ALMENO_S := 7.0
## Falso solo nelle prove che contano le pipeline: si va fino in fondo comunque.
static var col_tetto := true
## Falso solo per confrontare: ogni pezzo si disegna appena messo, come fino alla 0.8.1.
static var nei_thread := true
var _t0 := 0
var _t_coda := 0
## I segni lasciati nel pool e non ancora raccolti ([method _thread_liberi]).
var _segni_pool: Array[int] = []
var _materiali: Array[Material] = []
## Solo per i test: questi, invece dei campioni.
var _materiali_dati: Array[Material] = []
## Il fotogramma più lungo dei passi di un gruppo ([method _passi_ombre]), in ms.
var _peggiore_ms := 0.0


func _ready() -> void:
	# (la prova su Vulkan della CI: su llvmpipe ogni pipeline resta in RAM, e con tutte il runner non arriva in gioco)
	if OS.get_cmdline_user_args().has("--riscaldamento-base"):
		senza_squadre = true
		senza_lei = true
	_t0 = Time.get_ticks_msec()
	_materiali = materiali() if _materiali_dati.is_empty() else _materiali_dati
	totale = _materiali.size() * 2
	_run.call_deferred()


func _exit_tree() -> void:
	_raccogli_segni()


## È ora di giocare, anche se manca qualcosa.
func _basta() -> bool:
	if not col_tetto:
		return false
	var ora := Time.get_ticks_msec()
	if basta_poco and _t_coda == 0:
		_t_coda = ora
	if ora - _t0 < ALMENO_S * 1000.0:
		return false
	return ora - _t0 > TETTO_S * 1000.0 or (_t_coda > 0 and ora - _t_coda > CODA_S * 1000.0)


## Tutti i materiali campione delle zone che si caricano a gioco avviato.
static func materiali() -> Array[Material]:
	var out: Array[Material] = []
	out.append_array(SalaTorre.materiali_campione(false))
	if ResourceLoader.exists(RISALITA):
		for m in load(RISALITA).get_meta(&"materiali", []):
			out.append(m as Material)
	for m in CampioniTunnel.carica(false):
		out.append(m as Material)
	# il serbatoio della lancia (i suoi materiali sono fatti nel codice: tutti insieme con la lancia erano 16 pipeline)
	out.append_array(ReservoirGauge.materiali_campione())
	for p in campioni(".tres"):
		var m := load(p) as Material
		if m and _modo(m) == Shader.MODE_SPATIAL:
			out.append(m)
	# le mani del giocatore (pelle, guanto, manica) e la lancia, che ha la profondità schiacciata come loro
	for m in Corpo.materiali_campione():
		out.append(m)
	# la nebbia viola delle zone (infermeria, sala, tunnel): la nebbia e il colore sullo schermo
	var nv := _nebbia_viola()
	if nv:
		out.append_array(nv.materiali())
	return out


## Che tipo di shader ha un campione: quelli del cielo e dello schermo non si possono mettere su una sfera
## ([method _disegna_campioni_schermo]).
static func _modo(m: Material) -> Shader.Mode:
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		return (m as ShaderMaterial).shader.get_mode()
	return Shader.MODE_SPATIAL


## I file lasciati dalle squadre in [constant CAMPIONI] con l'estensione [param estensione], in ordine.
static func campioni(estensione: String) -> PackedStringArray:
	var out := PackedStringArray()
	if senza_squadre:
		return out
	for squadra in ResourceLoader.list_directory(CAMPIONI):
		if squadra.ends_with("/"):
			for f in ResourceLoader.list_directory(CAMPIONI + squadra):
				if f.ends_with(estensione):
					out.append(CAMPIONI + squadra + f)
	out.sort()
	return out


static func _nebbia_viola() -> NebbiaViola:
	var g: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Grafica") if Engine.get_main_loop() is SceneTree else null
	return g.get(&"nebbia_viola") as NebbiaViola if g else null


## L'ambiente della sala con le impostazioni grafiche di adesso (come Grafica lo applica nel gioco): la luce globale
## SDFGI e la nebbia volumetrica cambiano le pipeline dei materiali, quindi il riscaldamento le deve avere uguali.
static func ambiente() -> Environment:
	if not ResourceLoader.exists(AMBIENTE):
		return null
	var env := (load(AMBIENTE) as Environment).duplicate() as Environment
	var g: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Grafica") if Engine.get_main_loop() is SceneTree else null
	if g:
		env.sdfgi_enabled = int(g.call(&"valore", "gi")) == 2
		if env.volumetric_fog_enabled:
			env.volumetric_fog_enabled = int(g.call(&"valore", "nebbia")) > 0
		env.ssr_enabled = env.ssr_enabled and int(g.call(&"valore", "ssr")) > 0
		env.ssao_enabled = env.ssao_enabled and int(g.call(&"valore", "ssao")) > 0
		env.ssil_enabled = env.ssil_enabled and int(g.call(&"valore", "ssil")) > 0
		env.glow_enabled = env.glow_enabled and bool(g.call(&"valore", "glow"))
	return env


## Avanzamento 0..1 (nella coda contano anche i secondi: finisce comunque).
func avanzamento() -> float:
	var a := 1.0 if totale == 0 else clampf(float(fatti) / totale, 0.0, 1.0)
	return maxf(a, clampf((Time.get_ticks_msec() - _t_coda) / 1000.0 / CODA_S, 0.0, 1.0)) if col_tetto and _t_coda > 0 else a


func _run() -> void:
	# 1. gli shader, uno alla volta
	var i := 0
	while i < _materiali.size():
		var t0 := Time.get_ticks_usec()
		while i < _materiali.size():
			_materiali[i].get_rid()
			_tenuti.append(_materiali[i])
			i += 1
			fatti += 1
			if (Time.get_ticks_usec() - t0) / 1000.0 >= MS_PER_FOTOGRAMMA:
				break
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if _basta():
			# (gli shader non sono cotti nel pacchetto, o il PC è molto lento: in gioco non si toccano, ognuno fermerebbe tutto)
			_materiali.resize(i)
			break
	# 2. le pipeline: i materiali disegnati fuori vista (solo col renderer vero)
	# (--senza-riscaldamento: solo per le partenze della Prova su Vulkan; niente disegni prima, e llvmpipe compila quello che
	# si vede. Quello che si prova lì è arrivare, morire, ripartire e uscire)
	if DisplayServer.get_name() != "headless" and RenderingServer.get_rendering_device() != null \
			and not OS.get_cmdline_user_args().has("--senza-riscaldamento"):
		await _disegna()
		if not is_inside_tree():
			return
		if not _resto.is_empty():
			RiscaldamentoDopo.prosegui(get_tree(), _resto)
	fatti = totale
	concluso = true
	finito.emit()


## Le impostazioni di [param principale] che cambiano le pipeline (antialiasing, scala e upscaler: con FSR 2 o col
## TAA ci sono i vettori di movimento, che sono pipeline loro; atlante delle ombre), copiate in [param sv]: se no si
## compilano varianti che il gioco non usa e al primo fotogramma vero mancano le sue (draw 8 per lei all'oblò,
## test_riscaldamento_pipeline del 25 ottobre).
static func copia_viewport(sv: SubViewport, principale: Viewport) -> void:
	sv.msaa_3d = principale.msaa_3d
	sv.screen_space_aa = principale.screen_space_aa
	sv.use_taa = principale.use_taa
	sv.use_debanding = principale.use_debanding
	sv.use_hdr_2d = principale.use_hdr_2d
	sv.scaling_3d_mode = principale.scaling_3d_mode
	sv.scaling_3d_scale = principale.scaling_3d_scale
	sv.fsr_sharpness = principale.fsr_sharpness
	sv.anisotropic_filtering_level = principale.anisotropic_filtering_level
	sv.texture_mipmap_bias = principale.texture_mipmap_bias
	sv.positional_shadow_atlas_size = principale.positional_shadow_atlas_size
	sv.positional_shadow_atlas_16_bits = principale.positional_shadow_atlas_16_bits


func _disegna() -> void:
	var sv := SubViewport.new()
	sv.name = "RiscaldamentoShader"
	sv.size = Vector2i(64, 64)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	copia_viewport(sv, get_viewport())
	add_child(sv)
	var amb := ambiente()
	if amb:
		var env := WorldEnvironment.new()
		env.environment = amb
		sv.add_child(env)
	# le luci come nel gioco: col sole, i punti e i faretti con le ombre (le varianti degli shader con le ombre)
	var sole := DirectionalLight3D.new()
	sole.shadow_enabled = true
	sole.rotation_degrees = Vector3(-50, 30, 0)
	sv.add_child(sole)
	var punto := OmniLight3D.new()
	punto.shadow_enabled = true
	punto.position = Vector3(0, 1.5, 1.5)
	sv.add_child(punto)
	var faro := SpotLight3D.new()
	faro.shadow_enabled = true
	faro.position = Vector3(1.5, 1.5, 1.5)
	sv.add_child(faro)
	faro.look_at(Vector3.ZERO)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3)
	sv.add_child(cam)
	cam.current = true
	_luci = [sole, punto, faro]
	_camera_prova = cam
	var sfera := SphereMesh.new()
	sfera.radial_segments = 8
	sfera.rings = 4
	await _disegna_materiali(sv, sfera)
	if not is_inside_tree() or _basta():
		return
	if bool(Grafica.valore("risoluzione_dinamica")):
		await riscalda_scale(self, get_viewport())
		if not is_inside_tree() or _basta():
			return
	# la nebbia viola a schermo intero, accesa, e il suo colore sullo schermo (il quad e il ColorRect veri: le pipeline
	# sono quelle del gioco, non della sfera)
	var nv := _nebbia_viola()
	if nv:
		await nv.riscalda(sv, 3)
		if not is_inside_tree() or _basta():
			return
	# la goccia di bava sullo schermo della scena dello squalo (goccia B dalla 0.3.23): il ColorRect vero col suo shader,
	# acceso (legge lo schermo: anche la copia dello schermo ha le sue pipeline)
	await riscalda_goccia(sv, 3)
	if not is_inside_tree() or _basta():
		return
	# il jumpscare della prima morte per medusa (JumpscareGlitch: lo schermo che si rompe, uno shader che legge lo
	# schermo): senza, al primo morso 1 pipeline "canvas" (15 novembre). Sullo schermo vero, dietro la schermata di
	# caricamento, a forza 0 (non cambia niente di quello che si vede): la pipeline è quella del suo framebuffer.
	await riscalda_morte(get_viewport(), 3, 0.0)
	if not is_inside_tree() or _basta():
		return
	# gli effetti che compaiono solo con un evento a metà partita (ritocco "scatti" dell'utente del 4 novembre, scelta A;
	# tests/sonda_primo_uso_effetti.gd): il gorgo dello scarico, il vapore e le medusine, coi loro nodi veri
	if _tempi:
		print("riscaldamento a %d ms: _disegna_effetti" % Time.get_ticks_msec())
	await _disegna_effetti(sv)
	if not is_inside_tree() or _basta():
		return
	# le scene campione delle squadre (res://riscaldamento/<squadra>/*.tscn)
	if _tempi:
		print("riscaldamento a %d ms: _disegna_scene_campione" % Time.get_ticks_msec())
	await _disegna_scene_campione(sv)
	if not is_inside_tree() or _basta():
		return
	if _tempi:
		print("riscaldamento a %d ms: _disegna_campioni_schermo" % Time.get_ticks_msec())
	await _disegna_campioni_schermo(sv)
	if not is_inside_tree() or _basta():
		return
	if senza_lei:
		await get_tree().process_frame
		sv.queue_free()
		return
	# lei dietro gli oblò (mascotte, 25 ottobre) con l'oblò vero: le sue mesh con lo scheletro (le ossa cambiano il
	# formato dei vertici: la sfera non basta) e quelle dell'oblò (piastra, vetro, vasca), un pezzo per volta
	if _tempi:
		print("riscaldamento a %d ms: _disegna_oblo" % Time.get_ticks_msec())
	await _disegna_oblo(sv)
	if not is_inside_tree() or _basta():
		return
	if _tempi:
		print("riscaldamento a %d ms: _disegna_lancia" % Time.get_ticks_msec())
	await _disegna_lancia(sv)
	if not is_inside_tree() or _basta():
		return
	await get_tree().process_frame
	sv.queue_free()


## I gradini della RisoluzioneDinamica, in una vista nascosta figlia di [param padre] grande come [param principale]: la prima volta
## che si disegna a una misura nuova qualcosa si prepara (su llvmpipe 630-1280 ms contro i 120 di un fotogramma; il conteggio
## delle pipeline non lo vede), e così succede dietro il caricamento e non in gioco. In una vista piccola non basta: conta la
## misura vera (test_risoluzione_pipeline, con la cache del driver spenta).
static func riscalda_scale(padre: Node, principale: Viewport) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(principale.get_visible_rect().size) if principale is SubViewport else (principale as Window).size
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	copia_viewport(sv, principale)
	var amb := ambiente()
	if amb:
		var we := WorldEnvironment.new()
		we.environment = amb
		sv.add_child(we)
	var luce := OmniLight3D.new()
	luce.position = Vector3(1, 1, 0)
	sv.add_child(luce)
	var sfera := MeshInstance3D.new()
	sfera.mesh = SphereMesh.new()
	sfera.position = Vector3(0, 0, -2)
	sv.add_child(sfera)
	var cam := Camera3D.new()
	sv.add_child(cam)
	padre.add_child(sv)
	cam.make_current()
	if sv.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR:
		sv.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	for s: float in RisoluzioneDinamica.SCALE:
		sv.scaling_3d_scale = s
		for i in 3:
			await sv.get_tree().process_frame
			if not is_instance_valid(sv) or not sv.is_inside_tree():
				return
	sv.queue_free()


## Quanti materiali si disegnano insieme: si parte da uno; se il fotogramma peggiore del gruppo sta sotto
## [constant MS_SVELTO] il prossimo gruppo ne ha uno in più (al più [constant GRUPPO_MASSIMO]), sopra [constant MS_LENTO]
## si torna a uno. Su una scheda lenta (o con la cache vuota) resta uno per volta, come prima della 0.7.0.
const GRUPPO_MASSIMO := 8
const MS_SVELTO := 20.0
const MS_LENTO := 40.0
## Solo per i test: quanto durano per finta i fotogrammi del disegno (ms). Sotto zero, il tempo vero.
static var ms_finti_test := -1.0


static func prossimo_gruppo(gruppo: int, ms: float) -> int:
	if ms > MS_LENTO:
		return 1
	return mini(gruppo + 1, GRUPPO_MASSIMO) if ms < MS_SVELTO else gruppo


## I materiali campione su una sfera, a gruppi (vedi [method prossimo_gruppo]), e per ogni gruppo un passo per
## fotogramma: prima senza ombre (il colore e la profondità), poi l'ombra di ogni tipo di luce da sola (ogni passo sono
## pipeline sue: tutte insieme erano 3-10 per materiale, test_riscaldamento_pipeline del 25 ottobre).
func _disegna_materiali(sv: SubViewport, sfera: Mesh) -> void:
	var i := 0
	var gruppo := 1
	while i < _materiali.size():
		if _basta():
			_resto.assign(_materiali.slice(i))
			return
		# un lotto intero fuori dall'inquadratura, che i thread preparano insieme
		var lotto: Array[MeshInstance3D] = []
		for m in _materiali.slice(i, i + (LOTTO if basta_poco or not col_tetto else LOTTO_MENTRE_CARICA)):
			var mi := MeshInstance3D.new()
			mi.mesh = sfera
			mi.material_override = m
			mi.scale = Vector3.ONE * 0.6
			sv.add_child(mi)
			lotto.append(mi)
		await _prima_nei_thread()
		if not is_inside_tree():
			return
		for mi in lotto:
			mi.visible = false
		var k := 0
		while k < lotto.size():
			if _basta():
				# (disegnare adesso quelli che i thread non hanno finito vorrebbe dire aspettarli fermi, uno per uno)
				for mi in lotto.slice(k):
					mi.queue_free()
				_resto.assign(_materiali.slice(i + k))
				return
			var sfere := lotto.slice(k, k + gruppo)
			for mi in sfere:
				mi.visible = true
			var t_m := Time.get_ticks_msec()
			_peggiore_ms = 0.0
			await _passi_ombre(false)
			if not is_inside_tree():
				return
			if _tempi:
				print("riscaldamento %d (%d insieme): %d ms %s" % [i + k, sfere.size(), Time.get_ticks_msec() - t_m,
						", ".join(sfere.map(func(q: MeshInstance3D) -> String: return _nome(q.material_override)))])
			for mi in sfere:
				mi.queue_free()
			k += sfere.size()
			fatti += sfere.size()
			gruppo = prossimo_gruppo(gruppo, ms_finti_test if ms_finti_test >= 0.0 else _peggiore_ms)
		i += lotto.size()


## Quanti materiali si preparano insieme nei thread, prima di mostrarli a gruppi. Finché si legge la sala uno per volta: ogni mesh che si
## carica aspetta le sue pipeline (RenderForwardClustered.mesh_generate_pipelines), in coda dietro a queste; con 24 per volta la lettura
## della sala restava ferma a metà.
const LOTTO := 24
const LOTTO_MENTRE_CARICA := 1
## Quelli rimasti quando è scattato il tetto ([RiscaldamentoDopo]).
var _resto: Array[Material] = []


## Quello che è appena stato messo davanti alla camera di prova resta un attimo fuori dall'inquadratura, a luci spente: il motore lo conta,
## mette in coda le sue pipeline nei thread e il gioco non si ferma. Si torna quando i thread sono passati di lì.
func _prima_nei_thread() -> void:
	if _camera_prova == null or not nei_thread:
		return
	var accese: Array[Light3D] = []
	for l in _luci:
		if l.visible:
			accese.append(l)
			l.visible = false
	_camera_prova.rotate_y(PI)
	# (il primo fotogramma le mette in coda; col secondo ci sono anche quelle nate da un materiale cambiato a metà)
	for k in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await _thread_liberi()
	if not is_inside_tree():
		return
	_camera_prova.rotate_y(PI)
	for l in accese:
		if is_instance_valid(l):
			l.visible = true


## Aspetta, senza fermare niente, che i thread arrivino a un segno messo adesso in fondo alla loro fila.
func _thread_liberi() -> void:
	var segno := WorkerThreadPool.add_task(_niente, true, "RiscaldamentoShader: segno")
	while not WorkerThreadPool.is_task_completed(segno):
		if _basta():
			_segni_pool.append(segno)
			return
		await get_tree().process_frame
		if not is_inside_tree():
			_segni_pool.append(segno)
			_raccogli_segni()
			return
	WorkerThreadPool.wait_for_task_completion(segno)
	_raccogli_segni()


static func _niente() -> void:
	pass


## I segni già passati (gli altri li chiude il motore uscendo: aspettarli qui fermerebbe il gioco).
func _raccogli_segni() -> void:
	for s in _segni_pool.duplicate():
		if WorkerThreadPool.is_task_completed(s):
			WorkerThreadPool.wait_for_task_completion(s)
			_segni_pool.erase(s)


static func _nome(m: Material) -> String:
	var sh: Shader = (m as ShaderMaterial).shader if m is ShaderMaterial else null
	return sh.resource_path.get_file() if sh else (m.resource_path.get_file() if m.resource_path else m.get_class())


## La goccia di bava sullo schermo (RisveglioSqualo, shader goccia_schermo) accesa, col filo e la scia, sopra il
## SubViewport [param sv], per [param fotogrammi] fotogrammi.
static func riscalda_goccia(sv: Viewport, fotogrammi := 2) -> void:
	var c := CanvasLayer.new()
	c.layer = 2
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = RisveglioSqualo.SHADER_GOCCIA
	m.set_shader_parameter(&"forza", 1.0)
	m.set_shader_parameter(&"centro", Vector2(0.5, 0.5))
	m.set_shader_parameter(&"raggio", 0.2)
	m.set_shader_parameter(&"scia", 2.0)
	m.set_shader_parameter(&"filo", 1.0)
	m.set_shader_parameter(&"aggancio", Vector2(0.5, 0.0))
	r.material = m
	c.add_child(r)
	sv.add_child(c)
	for i in fotogrammi:
		await RenderingServer.frame_post_draw
	c.queue_free()


## Il glitch dello schermo del jumpscare (JumpscareGlitch, glitch_schermo.gdshader) acceso a piena forza sopra il
## SubViewport [param sv], per [param fotogrammi] fotogrammi.
static func riscalda_morte(sv: Viewport, fotogrammi := 2, forza := 1.0) -> void:
	var c := CanvasLayer.new()
	c.layer = 95
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = JumpscareGlitch.SHADER
	m.set_shader_parameter(&"forza", forza)
	m.set_shader_parameter(&"seme", 3.0)
	r.material = m
	c.add_child(r)
	if sv is Window or sv == (Engine.get_main_loop() as SceneTree).root:
		# (sullo schermo vero: 2 pixel nell'angolo, così sotto la schermata di caricamento non si vede niente)
		r.set_anchors_preset(Control.PRESET_TOP_LEFT)
		r.size = Vector2(2, 2)
		(Engine.get_main_loop() as SceneTree).root.add_child(c)
	else:
		sv.add_child(c)
	for i in fotogrammi:
		await RenderingServer.frame_post_draw
	_tenuti.append(m)
	c.queue_free()


var _luci: Array[Light3D] = []
var _camera_prova: Camera3D
## Gli effetti a metà partita come li fa il gioco, davanti alla camera del riscaldamento: il gorgo dello scarico
## (DrainVortex: un piano con vortex.gdshader), il vapore (Vapore: particelle a cartellone e il volume di nebbia) e le
## medusine della piscina a onde (Medusine: due MultiMesh con colori e dati, i loro shader). Senza, al primo uso il
## motore compilava 2-4 pipeline per ognuno (sonda su Vulkan, 6 novembre).
static func effetti_campione() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.2, 1.2)
	g.mesh = pm
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/vortex.gdshader")
	gm.set_shader_parameter(&"strength", 1.0)
	g.material_override = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.rotation_degrees.x = 60.0
	g.name = "Gorgo"
	out.append(g)
	# (il vapore in due passi: le particelle, poi il volume di nebbia da solo; tutto insieme erano 13 pipeline in un
	# fotogramma, sopra le 10 di test_riscaldamento_pipeline)
	var v := Vapore.new()
	v.name = "Vapore"
	v.volume_nebbia = false
	v.position = Vector3(0, -0.8, 0)
	out.append(v)
	# (il volume come in Vapore: ellissoide con un FogMaterial e la densità da un rumore 3D)
	var vn := FogVolume.new()
	vn.name = "VaporeNebbia"
	vn.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	vn.size = Vector3(2.0, 2.5, 2.0)
	var fm := FogMaterial.new()
	fm.density = 0.35
	fm.edge_fade = 0.6
	var n3 := NoiseTexture3D.new()
	n3.noise = FastNoiseLite.new()
	n3.width = 32
	n3.height = 32
	n3.depth = 32
	fm.density_texture = n3
	vn.material = fm
	out.append(vn)
	for parte in [[Medusine.mesh_medusina(), "res://shaders/medusine.gdshader", 2],
			[QuadMesh.new(), "res://shaders/medusine_alone.gdshader", 1]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = parte[0]
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis() * 0.3, Vector3.ZERO))
		mm.set_instance_color(0, Color(1, 0.5, 0.8, 1))
		mm.set_instance_custom_data(0, Color(0.5, 0.5, 0.5, 0.5))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Medusine_" + String(parte[1]).get_file().get_basename()
		mi.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = load(parte[1])
		mat.render_priority = parte[2]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		out.append(mi)
	out.append_array(SalaNave.campioni())   # la nave viva: pioggia, oblò, granelli, fiato, fasci
	return out


func _disegna_effetti(sv: SubViewport) -> void:
	for n in effetti_campione():
		pezzo = "effetto " + String(n.name)
		sv.add_child(n)
		if n is GPUParticles3D:
			(n as GPUParticles3D).emitting = true
		# (prima senza luci, poi una luce alla volta, poi le ombre di ognuna da sola: il gorgo con tutto insieme erano 13
		# pipeline in un fotogramma)
		for l in _luci:
			l.visible = false
		await get_tree().process_frame
		for l in _luci:
			l.visible = true
			await get_tree().process_frame
			if not is_inside_tree():
				return
		await _passi_ombre()
		if not is_inside_tree():
			return
		for i in 2:
			await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		# (i materiali tenuti per la partita, come gli altri: con loro restano gli shader compilati)
		for g in [n] + n.find_children("*", "", true, false):
			if g is GeometryInstance3D and (g as GeometryInstance3D).material_override:
				_tenuti.append((g as GeometryInstance3D).material_override)
			if g is GPUParticles3D:
				var pp := g as GPUParticles3D
				if pp.process_material:
					_tenuti.append(pp.process_material)
				if pp.draw_pass_1 and pp.draw_pass_1.surface_get_material(0):
					_tenuti.append(pp.draw_pass_1.surface_get_material(0))
			if g is FogVolume and (g as FogVolume).material:
				_tenuti.append((g as FogVolume).material)
		n.queue_free()


## I campioni che non stanno su una mesh: un cielo per volta nell'ambiente di prova, un elemento dello schermo per volta.
func _disegna_campioni_schermo(sv: SubViewport) -> void:
	for percorso in campioni(".tres"):
		var m := load(percorso) as ShaderMaterial
		if m == null or _modo(m) == Shader.MODE_SPATIAL:
			continue
		pezzo = percorso
		var n: Node
		if _modo(m) == Shader.MODE_SKY:
			var env := Environment.new()
			env.background_mode = Environment.BG_SKY
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.sky = Sky.new()
			env.sky.sky_material = m
			_camera_prova.environment = env
		elif _modo(m) == Shader.MODE_CANVAS_ITEM:
			var r := ColorRect.new()
			r.size = Vector2(sv.size)
			r.material = m
			n = r
			sv.add_child(r)
		for i in 3:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		_camera_prova.environment = null
		if n:
			n.queue_free()
		_tenuti.append(m)


func _disegna_scene_campione(sv: SubViewport) -> void:
	for percorso in campioni(".tscn"):
		pezzo = percorso
		var scena := load(percorso) as PackedScene
		if scena == null:
			continue
		var n := scena.instantiate() as Node3D
		if n == null:
			continue
		for l in _luci:
			l.visible = false
		sv.add_child(n)
		for g in n.find_children("*", "GPUParticles3D", true, false):
			(g as GPUParticles3D).emitting = true
		await get_tree().process_frame
		for l in _luci:
			l.visible = true
			await get_tree().process_frame
			if not is_inside_tree():
				return
		await _passi_ombre()
		if not is_inside_tree():
			return
		# (i suoi materiali tenuti per la partita, come gli altri)
		for m: Material in MaterialiUsati.di(n).values():
			_tenuti.append(m)
		n.queue_free()


## Il pezzo dell'oblò che si sta disegnando (per i test: dove cadono le pipeline).
var pezzo := ""


## I passi di un pezzo appena mostrato: un fotogramma senza ombre, poi uno con l'ombra di ogni luce, da sola.
## ([param prima] vero: il pezzo è appena comparso, e prima ci passano i thread, [method _prima_nei_thread])
func _passi_ombre(prima := true) -> void:
	if prima:
		await _prima_nei_thread()
		if not is_inside_tree():
			return
	for l in _luci:
		l.shadow_enabled = false
	for k in _luci.size() + 1:
		if k > 0:
			_luci[k - 1].shadow_enabled = true
			if k > 1:
				_luci[k - 2].shadow_enabled = false
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		_peggiore_ms = maxf(_peggiore_ms, (Time.get_ticks_usec() - t0) / 1000.0)
		if not is_inside_tree():
			return
	_luci[-1].shadow_enabled = false


## Il modello di lei: crearlo compila insieme tutti i suoi materiali, sul formato dei vertici di ogni sua mesh (ossa e
## blend shape), anche nascosto (32 pipeline in un fotogramma, test_riscaldamento_pipeline del 25 ottobre). Qui prima
## il modello con un materiale neutro, una mesh per volta; poi ogni superficie col suo materiale del GLB e con quelli che
## gli si mettono al suo posto (medusa_<nome>*.tres: asciutta, bagnata), uno per volta: quando lei si crea davvero non
## c'è più niente da compilare. (Lo stesso materiale su tutte le mesh insieme erano 12-28 pipeline per fotogramma.)
const MODELLO_LEI := "res://assets/models/medusa/medusa.glb"
const MATERIALI_LEI := "res://assets/models/medusa/"


func _disegna_modello_lei(sv: SubViewport) -> void:
	var scena := load(MODELLO_LEI) as PackedScene
	if scena == null:
		return
	var tres: Array[Material] = []
	for f in ResourceLoader.list_directory(MATERIALI_LEI):
		if f.ends_with(".tres") and f.begins_with("medusa_"):
			var m := load(MATERIALI_LEI + f) as Material
			if m:
				tres.append(m)
	var modello := scena.instantiate() as Node3D
	var neutro := StandardMaterial3D.new()
	var mesh: Array[MeshInstance3D] = []
	var box := AABB()
	for n in modello.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for k in mi.mesh.get_surface_count():
			mi.set_surface_override_material(k, neutro)
		mi.visible = false
		mesh.append(mi)
		box = box.merge(mi.get_aabb()) if box.size != Vector3.ZERO else mi.get_aabb()
	# davanti alla camera di prova, piccola: tutta nell'inquadratura e nelle ombre delle luci
	modello.scale = Vector3.ONE * (1.2 / maxf(box.size.length(), 0.01))
	modello.position = -box.get_center() * modello.scale.x
	sv.add_child(modello)
	for mi in mesh:
		mi.visible = true
		pezzo = "lei: %s" % mi.name
		await _passi_ombre()
		if not is_inside_tree():
			return
		for k in mi.mesh.get_surface_count():
			var suo := mi.mesh.surface_get_material(k)
			var prove: Array[Material] = []
			if suo:
				prove.append(suo)
				var nome := suo.resource_name.trim_prefix("M_").split("_")[0]
				for m in tres:
					if m.resource_path.get_file().begins_with("medusa_" + nome):
						prove.append(m)
			for m in prove:
				pezzo = "lei: %s %d %s" % [mi.name, k, m.resource_path.get_file()]
				mi.set_surface_override_material(k, m)
				await _passi_ombre()
				if not is_inside_tree():
					return
			mi.set_surface_override_material(k, neutro)
		mi.visible = false
	pezzo = ""
	modello.queue_free()


func _disegna_oblo(sv: SubViewport) -> void:
	await _disegna_modello_lei(sv)
	if not is_inside_tree():
		return
	var o := ObloLei.new()
	sv.add_child(o)
	o.set_process(false)
	# prima la struttura dell'oblò (le sue mesh e i suoi materiali fatti nel codice), poi lei: insieme erano 16 pipeline
	pezzo = "oblò: struttura"
	await _passi_ombre()
	if not is_inside_tree():
		return
	pezzo = "oblò: lei"
	o._mostra()
	# (il riscaldamento dell'oblò stesso, un SubViewport suo: qui non serve)
	var suo := o.get_node_or_null(^"Riscaldamento") as SubViewport
	if suo:
		suo.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# (la luce rosa di lei fa le stesse ombre della luce di prova: spenta, i passi delle ombre li fanno le luci di prova)
	for l in o.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = false
	var pezzi: Array[GeometryInstance3D] = []
	for g in o.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.visible:
			pezzi.append(gi)
			gi.visible = false
	await get_tree().process_frame
	for gi in pezzi:
		if not is_instance_valid(gi):
			continue
		gi.visible = true
		pezzo = "%s (%s)" % [gi.name, gi.get_class()]
		await _passi_ombre()
		if not is_inside_tree():
			return
		if is_instance_valid(gi):
			gi.visible = false
	# e alla fine tutti insieme: la pelle di lei lascia passare la luce (SSS), e quando entra in vista il motore disegna con altre
	# pipeline anche l'oblò che le sta attorno
	pezzo = "oblò: tutto insieme"
	for gi in pezzi:
		if is_instance_valid(gi):
			gi.visible = true
	await _passi_ombre()
	if not is_inside_tree():
		return
	o.queue_free()


## La lancia del giocatore (#146, 0.3.26): la canna e il guanto sono sempre in vista e si compilano con ogni luce del
## gioco, ma il tubo verso lo zaino (TuboZaino: un formato dei vertici suo, senza UV, e un materiale senza texture) sta
## sotto il bordo dello schermo ed entra in vista solo col FOV largo guardando in basso: lì compilava 2 pipeline "draw"
## a gioco fermo (collaudo di enigmi del guanto, FOV 90 giù 65 e 85). Qui la lancia vera, la scena del giocatore, un
## pezzo per volta coi passi delle ombre. La scena è quella che la sala carica comunque: si chiede al caricamento nel
## thread (lo stesso della sala, se è già partito), non con un load() mentre il thread la carica.
const LANCIA := "res://scenes/player/lance/lancia_c1.tscn"


func _disegna_lancia(sv: SubViewport) -> void:
	if not ResourceLoader.exists(LANCIA):
		return
	if Game.carica_in_thread(LANCIA, "PackedScene") != OK:
		return
	while Game.stato_thread(LANCIA) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var scena := ResourceLoader.load_threaded_get(LANCIA) as PackedScene
	if scena == null:
		return
	# (nascosta mentre entra: il modello e il guanto li costruisce LanceRig nel suo _ready, e accesi tutti insieme
	# erano 14 pipeline in un fotogramma)
	pezzo = "lancia"
	var lancia := scena.instantiate() as Node3D
	lancia.position = Vector3(0.0, 0.0, 1.6)
	lancia.visible = false
	sv.add_child(lancia)
	var pezzi: Array[GeometryInstance3D] = []
	for g in lancia.find_children("*", "MeshInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.visible:
			pezzi.append(gi)
			gi.visible = false
	lancia.visible = true
	await get_tree().process_frame
	for gi in pezzi:
		if not is_inside_tree():
			return
		if not is_instance_valid(gi):
			continue
		gi.visible = true
		pezzo = "lancia: %s" % gi.name
		await _passi_ombre()
		if is_instance_valid(gi):
			gi.visible = false
	lancia.queue_free()


## Disegna una zona appena costruita una volta fuori vista (una camera sua in un SubViewport con le stesse
## impostazioni di [param principale] e lo stesso mondo), così il motore compila adesso le pipeline dei suoi
## materiali e al primo fotogramma vero non si ferma. Intanto la zona sta su uno strato che la camera del gioco non
## disegna, e le sue luci illuminano solo quello; alla fine torna com'era (nascosta, se lo era). Era
## SalaTorre.prepara_materiali; la usa anche la Risalita.
## Gli strati si cambiano solo ai nodi visibili, con la radice già resa visibile (nello stesso fotogramma: la camera del
## gioco non la vede mai), e si rimettono prima di rinasconderla: cambiati a mesh nascoste il motore non le staccava
## dalle luci ("BUG, indexing did not unpair geometries from light", poi il crash all'uscita; mascotte, 25 ottobre).
## [param a_meta] (se c'è) si chiama a metà dei fotogrammi e [param alla_fine] (se c'è) si aspetta prima di rimettere
## gli strati, con la zona ancora sullo strato fuori vista: per esempio lei dietro l'oblò nella posa del distacco e il
## giro nella sua luce (ObloLei, mascotte).
static func disegna_fuori_vista(radice: Node3D, principale: Viewport, fotogrammi := 4, a_meta := Callable(),
		alla_fine := Callable()) -> void:
	if principale == null or not radice.is_inside_tree():
		return
	var albero := radice.get_tree()
	# (il nome per i segni preso subito: se si muore a metà del riscaldamento, dopo un'attesa la radice è già liberata;
	# radice.name dava SCRIPT ERROR, Prova su Vulkan del 9 novembre, test_strati_luci)
	var nome := radice.name
	var t := Time.get_ticks_usec()
	var stato := _fuori_vista(radice)
	segno("disegna_fuori_vista %s: _fuori_vista %.1f ms" % [nome, (Time.get_ticks_usec() - t) / 1000.0])
	t = Time.get_ticks_usec()
	var sv := _camera(radice, principale, stato["aabb"])
	segno("disegna_fuori_vista %s: _camera %.1f ms" % [nome, (Time.get_ticks_usec() - t) / 1000.0])
	# a fotogrammi del gioco (frame_post_draw senza renderer, nei test headless, non arriva)
	for i in fotogrammi + 1:
		if i == fotogrammi / 2 and a_meta.is_valid():
			t = Time.get_ticks_usec()
			a_meta.call()
			segno("disegna_fuori_vista %s: a_meta %.1f ms" % [nome, (Time.get_ticks_usec() - t) / 1000.0])
		await albero.process_frame
		segno("disegna_fuori_vista %s: fotogramma %d" % [nome, i])
		if not _viva(radice):
			break
	if is_instance_valid(sv):
		sv.queue_free()
	if alla_fine.is_valid() and _viva(radice):
		await alla_fine.call()
	t = Time.get_ticks_usec()
	_rimetti(radice, stato)
	segno("disegna_fuori_vista %s: _rimetti %.1f ms" % [nome, (Time.get_ticks_usec() - t) / 1000.0])


## Coi tempi accesi (TORRE_TEMPI): l'ultimo punto passato, che test_attesa_zone stampa coi fotogrammi lunghi (per
## capire dove cade il fotogramma di 355 ms visto una volta su 10 alla fine dell'inseguimento).
static func segno(cosa: String) -> void:
	if _tempi:
		Engine.set_meta(&"segno", "%d %s" % [Engine.get_process_frames(), cosa])
		_segni.append([Engine.get_process_frames(), cosa])
		if _segni.size() > 30:
			_segni.pop_front()


## Gli ultimi segni (al più 30), [fotogramma, cosa], per i fotogrammi lunghi di test_attesa_zone.
static var _segni: Array = []


## I segni degli ultimi [param fotogrammi] fotogrammi, uno per riga.
static func segni_recenti(fotogrammi := 2) -> String:
	var out: PackedStringArray = []
	for s in _segni:
		if int(s[0]) >= Engine.get_process_frames() - fotogrammi:
			out.append("%d %s" % [s[0], s[1]])
	return "; ".join(out) if not out.is_empty() else "nessuno"


static var _tempi := OS.has_environment("TORRE_TEMPI")


## Come [method disegna_fuori_vista], ma un pezzo (GeometryInstance3D) per volta: [param radice] (per esempio lei
## dietro un oblò, creata nascosta mentre la sua zona si costruisce a pezzi) si disegna fuori vista nel mondo della
## sua zona (con la sua luce globale, la sua nebbia e le sue luci), un pezzo ogni [param fotogrammi] fotogrammi, così
## le pipeline si compilano poche per volta e quando la si mostra davvero non se ne compila nessuna; alla fine tutti
## insieme, come quando compare davvero. I pezzi si tolgono dalla camera con lo strato (0), non con visible.
## [param a_meta] e [param alla_fine] come in [method disegna_fuori_vista]: a_meta prima dei pezzi tutti insieme.
static func disegna_a_pezzi(radice: Node3D, principale: Viewport, fotogrammi := 2, a_meta := Callable(),
		alla_fine := Callable()) -> void:
	if principale == null or not radice.is_inside_tree():
		return
	var albero := radice.get_tree()
	var stato := _fuori_vista(radice)
	var pezzi: Array[GeometryInstance3D] = []
	for vi in (stato["strati"] as Dictionary):
		if vi is GeometryInstance3D:
			pezzi.append(vi)
			Strati.metti(vi as GeometryInstance3D, 0)
	var sv := _camera(radice, principale, stato["aabb"])
	for gi in pezzi:
		await albero.process_frame
		if not _viva(radice):
			break
		if is_instance_valid(gi):
			Strati.metti(gi, SalaTorre.STRATO_PREPARA)
		for i in fotogrammi:
			await albero.process_frame
		if not _viva(radice):
			break
		if is_instance_valid(gi):
			Strati.metti(gi, 0)
	# e alla fine tutti insieme, come quando compare davvero: un pezzo per volta, lei mostrata intera compilava ancora
	# 8 "draw" al primo fotogramma (test_riscaldamento_pipeline del 25 ottobre)
	if _viva(radice):
		if a_meta.is_valid():
			a_meta.call()
		for gi in pezzi:
			if is_instance_valid(gi):
				Strati.metti(gi, SalaTorre.STRATO_PREPARA)
		for i in fotogrammi + 1:
			await albero.process_frame
	if is_instance_valid(sv):
		sv.queue_free()
	if alla_fine.is_valid() and _viva(radice):
		await alla_fine.call()
	_rimetti(radice, stato)


## Rende visibile [param radice] e mette sullo strato fuori vista i suoi nodi visibili, luci comprese (la camera del
## gioco non le vede): torna lo stato da rimettere con [method _rimetti].
static func _fuori_vista(radice: Node3D) -> Dictionary:
	var stato := {"visibile": radice.visible, "strati": {}, "aabb": AABB(), "rimesso": false, "bocche": []}
	radice.visible = true
	# lei con la bocca (gola, denti) che si vede solo quando ti prende: disegnata anche lei, poi rinascosta
	var statue: Array = radice.find_children("*", "MedusaStatue", true, false)
	if radice is MedusaStatue:
		statue.append(radice)
	for m in statue:
		if (m as MedusaStatue).mostra_bocca_per_il_riscaldamento():
			(stato["bocche"] as Array).append(m)
	var primo := true
	for v in radice.find_children("*", "VisualInstance3D", true, false):
		var vi := v as VisualInstance3D
		if not vi.is_visible_in_tree():
			continue
		stato["strati"][vi] = vi.layers
		# (alle luci solo lo strato: la camera del gioco non le usa più. La loro cull mask non si tocca: cambiata, se
		# poi la zona restava nascosta fino all'uscita il motore non staccava le mesh dalla luce, "BUG, indexing did
		# not unpair geometries from light"; prove di mascotte su test_torre_ingresso, 25 ottobre)
		Strati.metti(vi, SalaTorre.STRATO_PREPARA)
		if vi is GeometryInstance3D:
			var box := vi.global_transform * vi.get_aabb()
			stato["aabb"] = box if primo else (stato["aabb"] as AABB).merge(box)
			primo = false
	# se la zona esce dalla scena a metà (la morte mentre si disegna: la sala si libera), gli strati tornano subito,
	# coi nodi ancora nella scena; la coroutine poi trova la zona uscita e si ferma
	# (chi si disegna due volte di fila, come il bambino che si affaccia, ha ancora il collegamento del giro di prima)
	for c in radice.tree_exiting.get_connections():
		if (c["callable"] as Callable).get_method() == &"_rimetti":
			radice.tree_exiting.disconnect(c["callable"])
	radice.tree_exiting.connect(_rimetti.bind(radice, stato), CONNECT_ONE_SHOT)
	return stato


## La zona c'è ancora ed è nella scena (dopo un await: la morte può averla liberata).
static func _viva(radice: Variant) -> bool:
	return is_instance_valid(radice) and (radice as Node).is_inside_tree()


## La camera fuori vista: da fuori, guardando il centro di [param aabb], tutta la zona nell'inquadratura.
static func _camera(radice: Node3D, principale: Viewport, aabb: AABB) -> SubViewport:
	var sv := SubViewport.new()
	sv.name = "PreparaMateriali"
	sv.size = Vector2i(320, 180)
	copia_viewport(sv, principale)
	sv.world_3d = principale.find_world_3d()
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.cull_mask = SalaTorre.STRATO_PREPARA
	cam.fov = 100.0
	cam.far = 500.0
	sv.add_child(cam)
	radice.add_child(sv)
	var centro := aabb.get_center()
	var raggio := aabb.size.length() * 0.5
	cam.look_at_from_position(centro + Vector3(0.6, 0.5, 0.8).normalized() * raggio * 1.3, centro, Vector3.UP)
	cam.current = true
	return sv


## Rimette gli strati (a nodi visibili: chi nel frattempo si è nascosto si mostra un attimo, nello stesso
## fotogramma) e poi la visibilità della radice.
static func _rimetti(radice: Variant, stato: Dictionary) -> void:
	if bool(stato["rimesso"]) or not is_instance_valid(radice):
		return
	# (una volta sola: alla fine del disegno, o prima se la zona esce dalla scena; la connessione a tree_exiting resta
	# e poi non fa niente)
	stato["rimesso"] = true
	radice = radice as Node3D
	radice.visible = true
	for vi in (stato["strati"] as Dictionary):
		if not is_instance_valid(vi):
			continue
		var n := vi as VisualInstance3D
		var nascosto := not n.is_visible_in_tree()
		var giu: Array[Node3D] = []
		if nascosto:
			# (i genitori nascosti si mostrano un attimo e si rinascondono, dal più alto)
			var x: Node = n
			while x != radice and x is Node3D:
				if not (x as Node3D).visible:
					giu.push_front(x)
					(x as Node3D).visible = true
				x = x.get_parent()
		Strati.metti(n, stato["strati"][vi])
		for g in giu:
			g.visible = false
	for m in stato.get("bocche", []):
		if is_instance_valid(m):
			(m as MedusaStatue).nascondi_bocca_dopo_il_riscaldamento()
	radice.visible = stato["visibile"]
