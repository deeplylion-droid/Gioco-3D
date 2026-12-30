extends Node
## Autoload "Grafica": tiene le impostazioni grafiche, i preset, il salvataggio
## in user://settings.cfg e le applica subito a finestra, viewport, Environment,
## luci, VoxelGI e particelle della scena corrente.
##
## Uso dal gioco:
##   Grafica.imposta("ombre", 3)            # cambia un valore e lo applica
##   Grafica.applica_preset("alto")
##   Grafica.valore("fov")
## Le scene non devono fare niente di speciale: l'autoload trova da solo
## l'Environment, le luci (Light3D) e i nodi VoxelGI che entrano nell'albero.
## Opzionale: meta "grafica_priorita_ombra" su una luce (0 = sempre, es. il lampione della statua;
## 1 = importante, valore predefinito; 2 = secondaria) e gruppo "grafica_particelle".

signal impostazione_cambiata(chiave: String, valore: Variant)
signal applicate

const PERCORSO := "user://settings.cfg"
const SEZIONE := "grafica"
## Sale quando cambiano i valori di serie che vanno imposti anche a chi ha già salvato.
## 2: glow e grana spenti di serie (riscontro dell'utente sulla v0.2.1).
## 4: la profondità di campo da sì/no diventa Mai / Solo nelle scene / Sempre: chi ce l'aveva accesa passa a «Solo nelle scene».
## 3: la grana di nuovo spenta per tutti, una volta (sulla 0.3.16 con la nebbia viola stonava: richiesta dell'utente).
const VERSIONE := 5
const POST_SHADER := preload("res://addons/grafica/post_processing.gdshader")

const RISOLUZIONI: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(2560, 1440), Vector2i(3840, 2160)]
const PRESET_NOMI: Array[String] = ["basso", "medio", "alto", "ultra"]
const MSAA_PROGETTO := "rendering/anti_aliasing/quality/msaa_3d"
const OMBRE_A_RIPOSO := preload("res://addons/grafica/ombre_a_riposo.gd")

## Valori iniziali. Le chiavi presenti anche in PRESET le decide il preset.
const PREDEFINITI := {
	"preset": "alto",
	# Schermo
	"modalita_finestra": 0,     # 0 finestra, 1 schermo intero, 2 schermo intero esclusivo
	"risoluzione": 0,           # indice in RISOLUZIONI (solo in finestra)
	"vsync": 1,                 # 0 no, 1 sì, 2 adattivo, 3 mailbox
	"limite_fps": 0,            # 0 = nessun limite
	"fov": 62.0,                # verticale (circa 92° orizzontali in 16:9)
	# Resa (dal preset)
	"risoluzione_dinamica": true,  # se la scheda video non ce la fa il gioco abbassa da solo (RisoluzioneDinamica)
	"scala_rendering": 1.0,
	"upscaler": 0,              # 0 bilineare, 1 FSR 1, 2 FSR 2
	"nitidezza_fsr": 0.2,       # 0 = massima nitidezza, 2 = minima (come in Godot)
	"antialiasing": 3,          # 0 no, 1 FXAA, 2 SMAA, 3 TAA, 4 MSAA 2x, 5 MSAA 4x, 6 MSAA 8x
	"ombre": 3,                 # 0 minime, 1 basse, 2 medie, 3 alte, 4 ultra
	"gi": 1,                    # 0 nessuna, 1 VoxelGI, 2 SDFGI
	"nebbia": 1,                # 0 semplice, 1 volumetrica, 2 volumetrica alta
	"ssr": 2,                   # 0 no, 1 bassi, 2 medi, 3 alti
	"ssao": 3,                  # 0 no, 1..4
	"ssil": 2,                  # 0 no, 1..4
	"qualita_texture": 2,       # 0 bassa, 1 media, 2 alta
	"particelle": 2,            # 0 poche, 1 medie, 2 tutte
	# Post-processing (non toccati dai preset)
	"luminosita": 1.0,          # gamma della calibrazione
	"esposizione": 1.0,
	"contrasto": 1.0,
	"saturazione": 1.0,
	"color_grading": 1,         # indice in GRADING
	"glow": false,              # di serie spento (v0.2.1: l'utente preferisce senza); dal menu si riaccende
	"grana": false,             # di serie spenta: sporcava l'immagine (revisione dell'utente)
	"vignetta": true,
	"aberrazione": false,
	"profondita_campo": 1,      # 0 mai, 1 solo nelle scene (RegiaCamera.fuoco), 2 sempre lontano (com'era fino alla 0.6.1)
	"movimento_testa": 1.0,     # 0-1: quanto si sentono i colpi alla testa e le onde (RegiaCamera); le scene no
	"scia_tubi": true,          # la scia della camera nei tubi, nella presa e nella caduta (RegiaCamera.scia)
	"gocce_occhi": true,        # le gocce sugli occhi (GocceOcchi)
	"nebbia_viola": true,       # la nebbia viola nelle sue zone (scelta dell'utente del 29 ottobre: accesa di serie)
	"riduci_lampi": false,      # accessibilità: lampi più deboli e senza sfarfallio
	"forme_colori": false,      # accessibilità: una forma accanto a ogni colore degli enigmi (FormeColori; GDD, spenta)
	"calibrato": false,         # true dopo la prima calibrazione della luminosità
	# Controlli (li legge il controller del giocatore)
	"sensibilita_mouse": 1.0,   # moltiplicatore
	"sensibilita_levetta": 1.0, # moltiplicatore (levetta destra del joypad)
	"vibrazione": true,         # vibrazione del joypad (al morso, alla presa, lei vicina)
	"inverti_y": false,
	"oscillazione_camera": true,
	# Qualità scelta in automatico al primo avvio (QualitaAutomatica; scelta A dell'utente del 4 novembre): la prova va
	# fatta (false solo al primo avvio: chi ha già le impostazioni non la rifà) e il preset che ha scelto ("" = nessuno,
	# o il giocatore l'ha cambiato a mano).
	"qualita_provata": true,
	"scelta_automatica": "",
}

const PRESET := {
	"basso": {"scala_rendering": 0.67, "upscaler": 1, "nitidezza_fsr": 0.9, "antialiasing": 2,
		"ombre": 0, "gi": 0, "nebbia": 0, "ssr": 0, "ssao": 0, "ssil": 0,
		"qualita_texture": 0, "particelle": 0},
	"medio": {"scala_rendering": 0.85, "upscaler": 1, "nitidezza_fsr": 0.7, "antialiasing": 2,
		"ombre": 2, "gi": 0, "nebbia": 1, "ssr": 1, "ssao": 2, "ssil": 0,
		"qualita_texture": 1, "particelle": 1},
	"alto": {"scala_rendering": 1.0, "upscaler": 0, "nitidezza_fsr": 0.2, "antialiasing": 2,
		"ombre": 3, "gi": 1, "nebbia": 1, "ssr": 2, "ssao": 3, "ssil": 2,
		"qualita_texture": 2, "particelle": 2},
	"ultra": {"scala_rendering": 1.0, "upscaler": 0, "nitidezza_fsr": 0.2, "antialiasing": 5,
		"ombre": 4, "gi": 1, "nebbia": 2, "ssr": 3, "ssao": 4, "ssil": 3,
		"qualita_texture": 2, "particelle": 2},
}

## Livelli delle ombre: atlante direzionale, atlante delle luci puntiformi,
## filtro morbido, priorità massima delle luci con ombra, cascate, distanza.
const OMBRE := [
	{"dir": 1024, "pos": 2048, "filtro": RenderingServer.SHADOW_QUALITY_HARD, "priorita": 0, "cascate": 2, "distanza": 25.0},
	{"dir": 2048, "pos": 2048, "filtro": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "priorita": 1, "cascate": 2, "distanza": 35.0},
	{"dir": 2048, "pos": 4096, "filtro": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "priorita": 2, "cascate": 2, "distanza": 45.0},
	{"dir": 4096, "pos": 4096, "filtro": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "priorita": 2, "cascate": 4, "distanza": 60.0},
	{"dir": 8192, "pos": 8192, "filtro": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "priorita": 2, "cascate": 4, "distanza": 80.0},
]

const GRADING: Array[String] = ["Neutro", "Un colore per zona", "Anni '90 sbiadito", "Bleach bypass", "Notte fredda"]
## La voce di serie: la LUT viva, un grado per zona (LutViva). «Notte fredda» è il gioco fino alla 0.6.1.
const GRADING_VIVA := 1

var valori := {}
## Se false le modifiche non vengono scritte su disco (usato dalle catture automatiche).
var salva_su_disco := true
var _env_base := {}            # valori originali dell'Environment della scena
var _env: Environment
var _post_layer: CanvasLayer
var _post_rect: ColorRect
var _post_visibile := true
var _strato_gocce: CanvasLayer
var _gocce: GocceOcchi
var _lut_cache := {}
var _salvataggio_pendente := false
## Vero mentre la qualità automatica prova i preset: un cambio così non è una scelta del giocatore.
var prova_automatica := false
## Quello che RisoluzioneDinamica abbassa sopra le scelte del giocatore, finché serve: non si salva e nelle opzioni non si vede.
var riduzione := {}
## Non c'era ancora nessuna impostazione salvata: il giocatore è nuovo, e la prova della qualità non gli cambia niente che conosca.
var profilo_nuovo := false
var risoluzione_dinamica: RisoluzioneDinamica
## Le ombre ferme che il motore rifaceva a ogni fotogramma (ombre_a_riposo.gd).
var ombre_a_riposo: Node
## La nebbia viola delle zone (NebbiaViola): una per tutto il gioco.
var nebbia_viola: NebbiaViola
## I colori (LutViva), il vetro (Lente, livello 45) e le gocce (GocceOcchi, livello 46): si usano dalle loro funzioni statiche.
var lut_viva: LutViva
var lente: Lente


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	valori = PREDEFINITI.duplicate()
	carica()
	_assicura_azioni_input()
	_crea_post_processing()
	lut_viva = LutViva.new()
	add_child(lut_viva)
	nebbia_viola = NebbiaViola.new()
	add_child(nebbia_viola)
	risoluzione_dinamica = RisoluzioneDinamica.new()
	add_child(risoluzione_dinamica)
	ombre_a_riposo = OMBRE_A_RIPOSO.new()
	ombre_a_riposo.name = "OmbreARiposo"
	add_child(ombre_a_riposo)
	_attiva_shader_avanzati()
	get_tree().node_added.connect(_su_nodo_aggiunto)
	applica_tutto.call_deferred()


## Blocco del pool di thread (21 ottobre, sulle macchine a 4 core): in Godot 4.7, la prima volta che si
## disegna con GI, TAA, SSS o vettori di movimento, il renderer attiva il gruppo di shader "avanzato"
## (ShaderRD::enable_group) e mette in coda la sua compilazione per tutti gli shader che esistono già, in
## fondo al WorkerThreadPool. Al primo fotogramma della sala la coda è piena delle pipeline dei suoi
## materiali: il thread principale aspetta la compilazione di uno shader tenendone il mutex
## (version_get_shader), e i worker, che compilano pipeline dello stesso shader, si fermano su quel mutex.
## Con 4 worker si blocca tutto per sempre (con la cache degli shader già piena no: niente da compilare).
## Qui il gruppo si attiva subito, all'avvio, con pochi shader e la coda vuota: un fotogramma in una
## SubViewport minuscola col TAA (vettori di movimento). Da lì ogni shader nuovo compila anche il gruppo
## avanzato insieme agli altri, prima delle sue pipeline.
func _attiva_shader_avanzati() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null:
		return
	if OS.get_cmdline_user_args().has("senza_shader_avanzati"):
		return   # solo per i test: prova che senza questo il blocco c'è (test_pool_shader.gd)
	var sv := SubViewport.new()
	sv.name = "AttivaShaderAvanzati"
	sv.size = Vector2i(8, 8)
	sv.own_world_3d = true
	sv.use_taa = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	sv.add_child(cam)
	add_child(sv)
	cam.current = true
	RenderingServer.force_draw(false)
	sv.queue_free()


# --- API ---------------------------------------------------------------------

func valore(chiave: String) -> Variant:
	return valori.get(chiave, PREDEFINITI.get(chiave))


## Il valore che si disegna adesso: la scelta del giocatore, o la riduzione che c'è sopra.
func in_uso(chiave: String) -> Variant:
	return riduzione.get(chiave, valori[chiave])


## Mette la riduzione [param nuova] (RisoluzioneDinamica) al posto di quella di prima, applicando solo quello che cambia.
func riduci(nuova: Dictionary) -> void:
	var prima := riduzione
	riduzione = nuova
	var cambia := func(k: String) -> bool: return prima.get(k, valori[k]) != in_uso(k)
	if ["scala_rendering", "upscaler", "nitidezza_fsr"].any(cambia):
		_applica_scala()
		_applica_post()     # (la nitidezza della Lente c'è solo senza FSR)
	if ["ssil", "ssr", "nebbia"].any(cambia):
		_applica_environment()


## Cambia un'impostazione, la applica subito e la salva.
func imposta(chiave: String, v: Variant) -> void:
	if valori.get(chiave) == v:
		return
	valori[chiave] = v
	if PRESET["alto"].has(chiave):
		valori["preset"] = _preset_corrispondente()
		_scelta_a_mano()
	_applica_chiave(chiave)
	impostazione_cambiata.emit(chiave, v)
	_salva_dopo()


func applica_preset(nome: String) -> void:
	if not PRESET.has(nome):
		return
	for k in PRESET[nome]:
		valori[k] = PRESET[nome][k]
	valori["preset"] = nome
	_scelta_a_mano()
	applica_tutto()
	impostazione_cambiata.emit("preset", nome)
	_salva_dopo()


func ripristina_predefiniti() -> void:
	valori = PREDEFINITI.duplicate()
	for k in PRESET[valori["preset"]]:
		valori[k] = PRESET[valori["preset"]][k]
	applica_tutto()
	impostazione_cambiata.emit("preset", valori["preset"])
	_salva_dopo()


func applica_tutto() -> void:
	_applica_finestra()
	_applica_viewport()
	_applica_ombre()
	_applica_environment()
	_applica_gi()
	_applica_particelle()
	_applica_post()
	_applica_fov()
	_applica_camera()
	_applica_nebbia_viola()
	FormeColori.aggiorna(get_tree())
	applicate.emit()


## Da chiamare quando la scena cambia Environment o attributi della camera
## (per esempio le zone con un Environment proprio): li riprende e riapplica le opzioni.
func aggiorna_environment() -> void:
	_env = null
	_applica_environment()
	_applica_camera()


func carica() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PERCORSO) != OK:
		profilo_nuovo = true
		# (la prima volta: schermo intero senza bordi. Non nelle prove, che hanno la loro finestra)
		if not OS.get_cmdline_args().has("--script"):
			valori["modalita_finestra"] = 1
		for k in PRESET[valori["preset"]]:
			valori[k] = PRESET[valori["preset"]][k]
		return
	for k in PREDEFINITI:
		var v: Variant = cfg.get_value(SEZIONE, k, PREDEFINITI[k])
		if typeof(v) == typeof(PREDEFINITI[k]) or (typeof(v) in [TYPE_INT, TYPE_FLOAT] and typeof(PREDEFINITI[k]) in [TYPE_INT, TYPE_FLOAT]):
			valori[k] = v
	# Impostazioni salvate da una versione vecchia: glow e grana tornano ai nuovi valori di serie.
	if int(cfg.get_value(SEZIONE, "versione", 1)) < 2:
		valori["glow"] = false
		valori["grana"] = false
	if int(cfg.get_value(SEZIONE, "versione", 1)) < 3:
		valori["grana"] = false
	if int(cfg.get_value(SEZIONE, "versione", 1)) < 4:
		valori["profondita_campo"] = 1 if bool(cfg.get_value(SEZIONE, "profondita_campo", true)) else 0
	# (la 0.8.0 è più pesante: chi non ha mai scelto la qualità a mano rifà la prova, una volta sola. Chi ha una scelta
	# automatica è sicuro; chi è sull'alto senza traccia di una scelta ha quello di serie da sempre, o l'ha scelto uguale: la prova
	# non glielo toglie se basta la risoluzione, e se lo toglie lo dice)
	if int(cfg.get_value(SEZIONE, "versione", 1)) < 5 and not OS.get_cmdline_args().has("--script") \
			and (String(valori["scelta_automatica"]) != "" or String(valori["preset"]) == "alto"):
		valori["qualita_provata"] = false


func salva() -> void:
	_salvataggio_pendente = false
	if not salva_su_disco:
		return
	var cfg := ConfigFile.new()
	cfg.load(PERCORSO)  # mantiene le altre sezioni (audio, comandi...)
	for k in valori:
		cfg.set_value(SEZIONE, k, valori[k])
	cfg.set_value(SEZIONE, "versione", VERSIONE)
	cfg.save(PERCORSO)


## Campo visivo orizzontale (gradi) corrispondente a un FOV verticale, per un rapporto dato.
static func fov_orizzontale(fov_verticale: float, rapporto := 16.0 / 9.0) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_verticale) / 2.0) * rapporto))


## Moltiplicatore dei lampi per l'opzione di accessibilità.
func fattore_lampi() -> float:
	return 0.35 if valori["riduci_lampi"] else 1.0


# --- Applicazione ------------------------------------------------------------

func _applica_chiave(chiave: String) -> void:
	match chiave:
		"modalita_finestra", "risoluzione", "vsync", "limite_fps":
			_applica_finestra()
		"ombre":
			_applica_ombre()
		"gi":
			_applica_environment()
			_applica_gi()
		"particelle":
			_applica_particelle()
		"grana", "vignetta", "aberrazione", "gocce_occhi":
			_applica_post()
		"scala_rendering", "upscaler", "nitidezza_fsr", "antialiasing", "qualita_texture":
			_applica_viewport()
			_applica_post()
		"luminosita", "color_grading":
			_applica_environment()
			_applica_post()
		"fov":
			_applica_fov()
		"profondita_campo":
			_applica_camera()
		"nebbia_viola":
			_applica_nebbia_viola()
		"forme_colori":
			FormeColori.aggiorna(get_tree())
		"nebbia":
			_applica_environment()
			_applica_nebbia_viola()
		_:
			_applica_environment()


func _applica_finestra() -> void:
	if DisplayServer.get_name() == "headless":
		return
	match int(valori["modalita_finestra"]):
		0:
			if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var r: Vector2i = RISOLUZIONI[clampi(int(valori["risoluzione"]), 0, RISOLUZIONI.size() - 1)]
			var schermo := DisplayServer.screen_get_usable_rect()
			r = Vector2i(mini(r.x, schermo.size.x), mini(r.y, schermo.size.y))
			if DisplayServer.window_get_size() != r:
				DisplayServer.window_set_size(r)
				DisplayServer.window_set_position(schermo.position + (schermo.size - r) / 2)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	var modi := [DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED,
		DisplayServer.VSYNC_ADAPTIVE, DisplayServer.VSYNC_MAILBOX]
	DisplayServer.window_set_vsync_mode(modi[clampi(int(valori["vsync"]), 0, 3)])
	Engine.max_fps = int(valori["limite_fps"])


func _applica_scala() -> void:
	var vp := get_viewport()
	vp.scaling_3d_mode = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR,
		Viewport.SCALING_3D_MODE_FSR2][clampi(int(in_uso("upscaler")), 0, 2)]
	vp.scaling_3d_scale = clampf(float(in_uso("scala_rendering")), 0.25, 2.0)
	vp.fsr_sharpness = float(in_uso("nitidezza_fsr"))


func _applica_viewport() -> void:
	var vp := get_viewport()
	var upscaler := int(valori["upscaler"])
	_applica_scala()
	var aa := int(valori["antialiasing"])
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == 1 else (
		Viewport.SCREEN_SPACE_AA_SMAA if aa == 2 else Viewport.SCREEN_SPACE_AA_DISABLED)
	# FSR 2 fa già da antialiasing temporale: il TAA va spento.
	vp.use_taa = aa == 3 and upscaler != 2
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X,
		Viewport.MSAA_8X][clampi(aa - 3, 0, 3)] if aa >= 4 else Viewport.MSAA_DISABLED
	# Il motore prepara le pipeline nei thread, prima che servano, per l'antialiasing scritto nelle impostazioni del progetto e non per
	# quello della finestra (RenderForwardClustered._update_global_pipeline_data_requirements_from_project). Fino alla 0.8.1 il progetto
	# diceva 4x e i preset SMAA: quelle preparate non servivano a niente, e ogni materiale nuovo si compilava disegnandolo, a scatti.
	if int(ProjectSettings.get_setting(MSAA_PROGETTO, 0)) != int(vp.msaa_3d):
		ProjectSettings.set_setting(MSAA_PROGETTO, int(vp.msaa_3d))
	vp.use_debanding = true
	var q := int(valori["qualita_texture"])
	vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X,
		Viewport.ANISOTROPY_16X][clampi(q, 0, 2)]
	# Bias dei mipmap: valori positivi = texture più sfocate e leggere da campionare.
	# Godot aggiunge da solo il bias negativo necessario quando la scala è < 1.
	vp.texture_mipmap_bias = [0.75, 0.25, 0.0][clampi(q, 0, 2)]


func _applica_ombre() -> void:
	var o: Dictionary = OMBRE[clampi(int(valori["ombre"]), 0, OMBRE.size() - 1)]
	RenderingServer.directional_shadow_atlas_set_size(o["dir"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(o["filtro"])
	RenderingServer.positional_soft_shadow_filter_set_quality(o["filtro"])
	get_viewport().positional_shadow_atlas_size = o["pos"]
	for luce in get_tree().root.find_children("*", "Light3D", true, false):
		_applica_luce(luce as Light3D)


func _applica_luce_id(id: int) -> void:
	var luce := instance_from_id(id) as Light3D
	if luce:
		_applica_luce(luce)


func _applica_luce(luce: Light3D) -> void:
	if not luce.has_meta("grafica_ombra_originale"):
		luce.set_meta("grafica_ombra_originale", luce.shadow_enabled)
	if not luce.get_meta("grafica_ombra_originale"):
		_applica_sagoma(luce)
		return
	var o: Dictionary = OMBRE[clampi(int(valori["ombre"]), 0, OMBRE.size() - 1)]
	var priorita := int(luce.get_meta("grafica_priorita_ombra", 1))
	luce.shadow_enabled = priorita <= int(o["priorita"])
	_applica_sagoma(luce)
	if luce is DirectionalLight3D:
		var d := luce as DirectionalLight3D
		d.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if o["cascate"] == 4 \
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		d.directional_shadow_max_distance = o["distanza"]


## La sagoma di una luce (light_projector) si proietta con la matrice della sua ombra: senza ombra non si vede più niente,
## nemmeno la luce. Al livello minimo delle ombre chi resta senza ombra resta anche senza sagoma: il fascio va liscio. Salendo
## di livello la riprende. (Chi riscrive la sua energia a ogni fotogramma la abbassa con [method forza_senza_sagoma].)
func _applica_sagoma(luce: Light3D) -> void:
	if luce.has_meta(&"grafica_sagoma"):
		if luce.shadow_enabled or int(valori["ombre"]) > 0:
			luce.light_projector = luce.get_meta(&"grafica_sagoma")
			luce.remove_meta(&"grafica_sagoma")
	elif luce.light_projector and not luce.shadow_enabled and int(valori["ombre"]) <= 0:
		luce.set_meta(&"grafica_sagoma", luce.light_projector)
		luce.light_projector = null


## Per quanto moltiplicare l'energia di [param luce]: 1, o [param media] (quanta luce lascia passare la sagoma, in media) se la
## sagoma è stata tolta.
func forza_senza_sagoma(luce: Light3D, media: float) -> float:
	return media if luce.has_meta(&"grafica_sagoma") else 1.0


func _trova_environment() -> Environment:
	var vp := get_viewport()
	var w := vp.find_world_3d()
	var env: Environment = null
	var cam := vp.get_camera_3d()
	if cam and cam.environment:
		env = cam.environment
	elif w:
		env = w.environment if w.environment else w.fallback_environment
	return env


func _base(env: Environment) -> Dictionary:
	if env != _env:
		_env = env
		# I valori originali si leggono una volta sola per Environment: se si torna in una
		# stanza già vista, il suo glow è già spento dall'impostazione e non va preso come base.
		if env.has_meta(&"grafica_base"):
			_env_base = env.get_meta(&"grafica_base")
			return _env_base
		_env_base = {
			"fog_enabled": env.fog_enabled, "fog_density": env.fog_density,
			"volumetric_fog_enabled": env.volumetric_fog_enabled,
			"volumetric_fog_density": env.volumetric_fog_density,
			"tonemap_exposure": env.tonemap_exposure, "glow_enabled": env.glow_enabled,
			"ssr_enabled": env.ssr_enabled, "ssao_enabled": env.ssao_enabled,
			"ssil_enabled": env.ssil_enabled,
		}
		env.set_meta(&"grafica_base", _env_base)
	return _env_base


func _applica_environment() -> void:
	var env := _trova_environment()
	if env == null:
		return
	var base := _base(env)
	var rid := env.get_rid()
	# Nebbia: volumetrica se possibile; con "semplice" una nebbia di profondità
	# con lo stesso colore, che non reagisce alle luci ma costa poco.
	var nebbia := int(in_uso("nebbia"))
	if base["volumetric_fog_enabled"]:
		env.volumetric_fog_enabled = nebbia > 0
		env.fog_enabled = base["fog_enabled"] or nebbia == 0
		if nebbia == 0 and not base["fog_enabled"]:
			env.fog_light_color = env.volumetric_fog_albedo * 0.04
			env.fog_density = base["volumetric_fog_density"] * 0.35
			env.fog_sky_affect = 0.0
		# (all'ultra la nebbia è più fine; in profondità bastano 64 fette, 96 all'ultra)
		var dim: int = [48, 96, 128][nebbia] if int(in_uso("ssr")) >= 2 else [48, 64, 96][nebbia]
		RenderingServer.environment_set_volumetric_fog_volume_size(dim, 96 if nebbia == 2 else 64)
		RenderingServer.environment_set_volumetric_fog_filter_active(nebbia >= 1)
	# Riflessi nello spazio schermo
	var ssr := int(in_uso("ssr"))
	env.ssr_enabled = base["ssr_enabled"] and ssr > 0
	env.ssr_max_steps = [16, 32, 64, 96][ssr]
	RenderingServer.environment_set_ssr_half_size(ssr < 3)
	# Occlusione ambientale e luce indiretta nello spazio schermo
	var ssao := int(valori["ssao"])
	env.ssao_enabled = base["ssao_enabled"] and ssao > 0
	if ssao > 0:
		RenderingServer.environment_set_ssao_quality(ssao as RenderingServer.EnvironmentSSAOQuality,
			ssao <= 2, 0.5, 2, 50.0, 300.0)
	var ssil := int(in_uso("ssil"))
	env.ssil_enabled = base["ssil_enabled"] and ssil > 0
	if ssil > 0:
		RenderingServer.environment_set_ssil_quality(ssil as RenderingServer.EnvironmentSSILQuality,
			ssil <= 2, 0.5, 6 if ssil >= 3 else 4, 50.0, 300.0)
	# Illuminazione globale
	env.sdfgi_enabled = int(valori["gi"]) == 2
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_32)
	# Tonemap ed esposizione
	env.tonemap_exposure = base["tonemap_exposure"] * float(valori["esposizione"])
	env.glow_enabled = base["glow_enabled"] and bool(valori["glow"])
	_applica_colori(env)


## I colori: con la voce di serie li fa tutti la LUT viva, che si prende anche luminosità, contrasto e saturazione delle
## Opzioni (a 16 bit, senza gradini); con le altre voci, come nella 0.6.1.
func _applica_colori(env: Environment) -> void:
	lut_viva.gamma = float(valori["luminosita"]) if Lente.accesa else 1.0
	lut_viva.contrasto = float(valori["contrasto"])
	lut_viva.saturazione = float(valori["saturazione"])
	lut_viva.aggiorna()
	env.adjustment_enabled = true
	if lut_viva.usata():
		env.adjustment_contrast = 1.0
		env.adjustment_saturation = 1.0
		env.adjustment_color_correction = lut_viva.texture
	else:
		env.adjustment_contrast = float(valori["contrasto"])
		env.adjustment_saturation = float(valori["saturazione"])
		env.adjustment_color_correction = _lut(int(valori["color_grading"]))


## L'esposizione della zona per [param fattore] (Pupilla), finché non c'è RegiaLuce che la scrive da sé.
func esponi(fattore: float) -> void:
	var env := _trova_environment()
	if env:
		env.tonemap_exposure = _base(env)["tonemap_exposure"] * float(valori["esposizione"]) * fattore


## La LUT viva è pronta, o la voce è cambiata: la mette nell'Environment e aggiorna la Lente.
func aggiorna_colori() -> void:
	_applica_environment()
	_applica_post()


func _applica_gi() -> void:
	RenderingServer.voxel_gi_set_quality(RenderingServer.VOXEL_GI_QUALITY_HIGH if int(valori["ombre"]) >= 4
		else RenderingServer.VOXEL_GI_QUALITY_LOW)
	for n in get_tree().root.find_children("*", "VoxelGI", true, false):
		_applica_voxel_gi(n as VoxelGI)


func _applica_voxel_gi(v: VoxelGI) -> void:
	var attivo := int(valori["gi"]) == 1
	v.visible = attivo
	# Quelli coi dati cotti (DatiGI): in memoria solo se il preset li usa, 1.282 MB nella sala (docs/visione/reparti/tecnica.md, 3.1)
	if DatiGI.percorso(v) != "":
		if attivo:
			DatiGI.carica(v)
		else:
			DatiGI.scarica(v)
		return
	# I VoxelGI creati da codice non hanno dati: li calcoliamo la prima volta che servono.
	if attivo and v.data == null and v.is_inside_tree() and v.get_meta("grafica_bake_automatico", true):
		var t0 := Time.get_ticks_msec()
		v.bake()
		print_verbose("VoxelGI %s calcolato in %d ms" % [v.name, Time.get_ticks_msec() - t0])


func _applica_particelle() -> void:
	var r: float = [0.3, 0.6, 1.0][clampi(int(valori["particelle"]), 0, 2)]
	for p in get_tree().get_nodes_in_group("grafica_particelle"):
		if p is GPUParticles3D:
			(p as GPUParticles3D).amount_ratio = r


func _applica_post() -> void:
	if _post_rect == null:
		return
	var m := _post_rect.material as ShaderMaterial
	m.set_shader_parameter("gamma", float(valori["luminosita"]))
	m.set_shader_parameter("grana", 1.0 if valori["grana"] else 0.0)
	m.set_shader_parameter("vignetta", 1.0 if valori["vignetta"] else 0.0)
	m.set_shader_parameter("aberrazione", 1.0 if valori["aberrazione"] else 0.0)
	# (con l'FSR la nitidezza la mette già lui: due insieme facevano aloni attorno ai bordi e grana nel buio)
	lente.imposta(Lente.BORDI * Preferenze.parte(&"bordi") if valori["vignetta"] else 0.0,
			Lente.NITIDEZZA if int(in_uso("upscaler")) == 0 else 0.0,
			1.0 if lut_viva.usata() else float(valori["luminosita"]),
			1.0 if valori["grana"] else 0.0, 1.0 if valori["aberrazione"] else 0.0)
	# (al preset basso niente fuoco perso ai lati e niente retina: la lente resta quasi sempre asciutta)
	lente.povera = int(valori["particelle"]) == 0
	_gocce.massimo = ceili((GocceOcchi.N_BASSO if int(valori["particelle"]) == 0 else GocceOcchi.N) * Preferenze.parte(&"gocce"))
	if not valori["gocce_occhi"]:
		GocceOcchi.asciuga()


## I cursori di Preferenze che toccano la Lente (bordi, gocce) sono cambiati.
func aggiorna_comodita() -> void:
	if _post_rect:
		_applica_post()


## Lente.accesa è cambiato: o la Lente, o il passaggio finale della 0.6.1.
func aggiorna_lente() -> void:
	if _post_layer == null:
		return
	post_processing_visibile(_post_visibile)
	aggiorna_colori()


## La sfocatura lontana c'è solo con «Sempre»; nelle scene il fuoco lo muove RegiaCamera, in gioco non si muove mai da solo.
func _applica_camera() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var attr: CameraAttributes = cam.attributes
	if attr == null:
		var w := get_viewport().find_world_3d()
		for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			if (we as WorldEnvironment).camera_attributes:
				attr = (we as WorldEnvironment).camera_attributes
		if attr == null and w:
			attr = CameraAttributesPractical.new()
			cam.attributes = attr
	if attr is CameraAttributesPractical:
		var a := attr as CameraAttributesPractical
		a.dof_blur_far_enabled = int(valori["profondita_campo"]) == 2
		a.dof_blur_far_distance = 14.0
		a.dof_blur_far_transition = 10.0
		a.dof_blur_near_enabled = false
		a.dof_blur_amount = 0.04


## L'opzione (cambiata dentro una zona la nebbia sale o scende piano, come entrando e uscendo) e i passi per la
## qualità della nebbia (i passi per preset: NebbiaViola.PASSI_PRESET).
func _applica_nebbia_viola() -> void:
	if nebbia_viola:
		nebbia_viola.accesa = bool(valori["nebbia_viola"])
		nebbia_viola.imposta_qualita(int(valori["nebbia"]), String(valori["preset"]))


func _applica_fov() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and not cam.has_meta("grafica_fov_fisso"):
		cam.fov = float(valori["fov"])   # (sulla camera del giocatore poi ci somma i suoi strati RegiaCamera)


func _su_nodo_aggiunto(n: Node) -> void:
	if n is Light3D:
		# (per id: la luce può essere già cancellata quando la chiamata arriva, come gli interni nelle ripartenze oltre il
		# portone, SalaPrincipale._libera_ambienti_subito)
		_applica_luce_id.call_deferred(n.get_instance_id())
	elif n is VoxelGI:
		_applica_voxel_gi.call_deferred(n)
	elif n is WorldEnvironment:
		_env = null
		_applica_environment.call_deferred()
	elif n is Camera3D:
		_applica_fov.call_deferred()
		_applica_camera.call_deferred()
	elif n is GPUParticles3D and n.is_in_group("grafica_particelle"):
		_applica_particelle.call_deferred()


# --- Post-processing ---------------------------------------------------------

func _crea_post_processing() -> void:
	_post_layer = CanvasLayer.new()
	_post_layer.name = "PostProcessing"
	_post_layer.layer = 50  # il passaggio della 0.6.1, nascosto: al suo posto c'è la Lente (Lente.accesa)
	_post_rect = ColorRect.new()
	_post_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = POST_SHADER
	_post_rect.material = m
	_post_layer.add_child(_post_rect)
	add_child(_post_layer)
	lente = Lente.new()
	lente.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(lente)
	_strato_gocce = CanvasLayer.new()
	_strato_gocce.name = "StratoGocce"
	_strato_gocce.layer = Lente.LIVELLO_GOCCE
	_strato_gocce.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_strato_gocce)
	_gocce = GocceOcchi.new()
	_strato_gocce.add_child(_gocce)
	add_child(RegiaCamera.new())
	add_child(Percezione.new())
	post_processing_visibile(true)


## Mostra o nasconde il post-processing (per esempio nelle schermate 2D).
func post_processing_visibile(v: bool) -> void:
	_post_visibile = v
	_post_layer.visible = v and not Lente.accesa
	lente.visible = v and Lente.accesa
	_strato_gocce.visible = lente.visible


## LUT 3D generata da codice per il color grading.
func _lut(indice: int) -> Texture3D:
	if indice <= 0:
		return null
	if not _lut_cache.has(indice):
		_lut_cache[indice] = crea_lut(indice)
	return _lut_cache[indice]


## Il lato della LUT: a 64 il primo texel vale mezzo passo, cioè 2 livelli su 255 (a 32 erano 4: il nero saliva).
const LATO_LUT := 64


## La LUT della gradazione [param indice] (0 = neutra, per il test). Il motore legge la LUT al CENTRO del texel: il
## texel r sta a (r + 0,5) / N, non a r / (N - 1). Con la seconda, fino alla 0.6.1, anche una LUT neutra toglieva
## 4 livelli ai neri (4 diventava 0, 8 diventava 4). Lo controlla tests/test_lut_neutra.gd: resta in CI.
static func crea_lut(indice: int, lato := LATO_LUT) -> ImageTexture3D:
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBAH, lato, lato, lato, false, fette_lut(indice, lato))
	return tex


## Le fette della LUT (una per ogni blu), anche senza schermo.
static func fette_lut(indice: int, lato := LATO_LUT) -> Array[Image]:
	var fette: Array[Image] = []
	for b in lato:
		var dati := PackedFloat32Array()
		dati.resize(lato * lato * 4)
		var i := 0
		for g in lato:
			for r in lato:
				var c := _grading(indice, Color((r + 0.5) / lato, (g + 0.5) / lato, (b + 0.5) / lato))
				dati[i] = c.r
				dati[i + 1] = c.g
				dati[i + 2] = c.b
				dati[i + 3] = 1.0
				i += 4
		var img := Image.create_from_data(lato, lato, false, Image.FORMAT_RGBAF, dati.to_byte_array())
		img.convert(Image.FORMAT_RGBAH)
		fette.append(img)
	return fette


static func _grading(indice: int, c: Color) -> Color:
	var l := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
	var v := Vector3(c.r, c.g, c.b)
	match indice:
		4:  # Notte fredda: ombre verso il blu-verde, alte luci neutre, un po' desaturato
			v = v.lerp(Vector3(l, l, l), 0.18)
			var ombra := 1.0 - smoothstep(0.0, 0.55, l)
			v += Vector3(-0.025, 0.006, 0.035) * ombra
			v = (v - Vector3(0.5, 0.5, 0.5)) * 1.06 + Vector3(0.5, 0.5, 0.5)
		2:  # Anni '90 sbiadito: neri sollevati, contrasto basso, toni caldi pastello
			v = v.lerp(Vector3(l, l, l), 0.22)
			v = v * 0.88 + Vector3(0.05, 0.04, 0.035)
			v *= Vector3(1.03, 1.0, 0.94)
		3:  # Bleach bypass: desaturato e contrastato
			v = v.lerp(Vector3(l, l, l), 0.5)
			v = (v - Vector3(0.45, 0.45, 0.45)) * 1.2 + Vector3(0.45, 0.45, 0.45)
	return Color(clampf(v.x, 0, 1), clampf(v.y, 0, 1), clampf(v.z, 0, 1))


# --- Varie -------------------------------------------------------------------

## Una qualità cambiata fuori dalla prova automatica è del giocatore: la prova non si fa più e la scritta «scelto in
## automatico» sparisce.
func _scelta_a_mano() -> void:
	if prova_automatica:
		return
	valori["qualita_provata"] = true
	valori["scelta_automatica"] = ""


func _preset_corrispondente() -> String:
	for nome in PRESET_NOMI:
		var uguale := true
		for k in PRESET[nome]:
			if not is_equal_approx(float(valori[k]), float(PRESET[nome][k])):
				uguale = false
				break
		if uguale:
			return nome
	return "personalizzato"


func _salva_dopo() -> void:
	if not _salvataggio_pendente:
		_salvataggio_pendente = true
		salva.call_deferred()


func _assicura_azioni_input() -> void:
	_azione("menu_opzioni", KEY_ESCAPE)


static func _azione(nome: String, tasto: Key) -> void:
	if InputMap.has_action(nome):
		return
	InputMap.add_action(nome)
	var ev := InputEventKey.new()
	ev.physical_keycode = tasto
	InputMap.action_add_event(nome, ev)
