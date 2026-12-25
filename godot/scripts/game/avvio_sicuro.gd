class_name AvvioSicuro
extends RefCounted
## L'avvio sicuro dopo una chiusura di colpo (ritocco "avvio sicuro" dell'utente del 4 novembre, scelta A): se l'ultima
## partita non si è chiusa normalmente (crash, driver, processo ucciso), al titolo il gioco propone, con un solo
## pulsante, la qualità bassa e l'altro driver grafico (Vulkan o DirectX 12, solo su Windows). Il Continua funziona come
## sempre; senza una chiusura di colpo il gioco è identico a prima.
## - All'avvio (Game._ready) si guarda se c'è ancora il segno della sessione di prima, [constant SEGNO], e se ne scrive
##   uno nuovo; all'uscita normale (Game.esci, o l'albero che si chiude) si cancella. Rimasto lì = chiusura di colpo.
## - Il driver si cambia col file [constant OVERRIDE], che Godot legge all'avvio prima di scegliere il driver
##   (application/config/project_settings_override in project.godot); poi il gioco si riavvia da solo.
## Nei test (--script) e senza schermo non fa niente.
##
## Gli shader cotti nel pacchetto sono solo per Vulkan: con DirectX 12 il motore li rifà tutti, e il primo caricamento dura minuti, a
## scatti. Perciò dalla 0.8.2 la prima volta l'avvio sicuro abbassa solo la qualità, e prova l'altro driver solo se il gioco si chiude di
## colpo anche così; e chi era passato a DirectX 12 con l'avvio sicuro di prima torna a Vulkan da solo, una volta ([method torna_a_vulkan]).

const SEGNO := "user://sessione_aperta"
const OVERRIDE := "user://avvio.cfg"
const DRIVER_SETTING := "rendering/rendering_device/driver.windows"

## L'ultima sessione si è chiusa di colpo (vale per tutta questa sessione, finché il giocatore risponde).
static var chiusa_di_colpo := false
## La domanda è già stata fatta in questa sessione.
static var chiesto := false
## Solo per i test (tests/test_avvio_sicuro.gd): attivo anche con --script.
static var forza := false
## Solo per i test: come se fosse Windows con questo driver ("vulkan" o "d3d12").
static var driver_finto := ""


## All'avvio del gioco: guarda il segno di prima e ne scrive uno nuovo.
static func all_avvio() -> void:
	if not attivo():
		return
	chiusa_di_colpo = FileAccess.file_exists(SEGNO)
	var f := FileAccess.open(SEGNO, FileAccess.WRITE)
	if f:
		f.store_line("%s %s" % [Time.get_datetime_string_from_system(), RenderingServer.get_current_rendering_driver_name()])
		f.close()


## All'uscita normale: il segno si cancella.
static func all_uscita() -> void:
	if attivo() and FileAccess.file_exists(SEGNO):
		DirAccess.remove_absolute(SEGNO)
	# (una partita chiusa bene: la prossima chiusura di colpo ricomincia dalla sola qualità bassa)
	if attivo() and _basso_provato():
		var cfg := ConfigFile.new()
		cfg.load(OVERRIDE)
		cfg.erase_section_key("jilly", "basso_provato")
		cfg.save(OVERRIDE)


## La qualità bassa da sola è già stata provata, e il gioco si è chiuso di colpo lo stesso.
static func _basso_provato() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(OVERRIDE) == OK and bool(cfg.get_value("jilly", "basso_provato", false))


## Chi sta ancora con DirectX 12 perché ce l'aveva messo l'avvio sicuro fino alla 0.8.1: si rimette Vulkan, la qualità la rimisura la prova
## automatica, e il gioco si riavvia da solo. Una volta sola: se poi con Vulkan si chiude ancora di colpo, l'avvio sicuro ci riporta qui.
static func torna_a_vulkan(albero: SceneTree) -> bool:
	if not attivo() or (OS.get_name() != "Windows" and driver_finto == ""):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(OVERRIDE) != OK or String(cfg.get_value("rendering", "rendering_device/driver.windows", "")) != "d3d12" \
			or bool(cfg.get_value("jilly", "vulkan_rimesso", false)):
		return false
	cfg.set_value("rendering", "rendering_device/driver.windows", "vulkan")
	cfg.set_value("jilly", "vulkan_rimesso", true)
	if cfg.save(OVERRIDE) != OK:
		return false
	Grafica.applica_preset(PRESET_DI_SERIE)
	Grafica.imposta("qualita_provata", false)
	Grafica.salva()      # (subito: fra un attimo si chiude)
	if driver_adesso() != "d3d12":
		return false
	all_uscita()      # (questa chiusura è voluta)
	if driver_finto == "":
		OS.set_restart_on_exit(true, OS.get_cmdline_args())
		albero.quit()
	return true


const PRESET_DI_SERIE := "alto"


static func attivo() -> bool:
	# (non nei test, senza schermo, né con gli argomenti delle prove dopo il --: la Prova su Vulkan parte così)
	if forza:
		return true
	return not OS.get_cmdline_args().has("--script") and DisplayServer.get_name() != "headless" \
			and OS.get_cmdline_user_args().is_empty()


## Il driver grafico di adesso e l'altro da provare ("" se non ce n'è un altro: fuori da Windows c'è solo Vulkan).
static func driver_adesso() -> String:
	return RenderingServer.get_current_rendering_driver_name() if driver_finto == "" else driver_finto


static func altro_driver() -> String:
	if OS.get_name() != "Windows" and driver_finto == "":
		return ""
	return "vulkan" if driver_adesso() == "d3d12" else "d3d12"


static func nome_driver(d: String) -> String:
	return {"vulkan": "Vulkan", "d3d12": "DirectX 12"}.get(d, d)


## La domanda al titolo: va fatta adesso?
static func da_chiedere() -> bool:
	return chiusa_di_colpo and not chiesto and attivo()


## Il testo sotto la domanda, con l'altro driver se c'è.
static func nota() -> String:
	var d := altro_driver()
	if d == "" or not _basso_provato():
		return Lingua.t("L'ultima volta il gioco si è chiuso di colpo. L'avvio sicuro mette la qualità bassa.")
	return Lingua.t("L'ultima volta il gioco si è chiuso di colpo. L'avvio sicuro mette la qualità bassa e prova l'altro driver grafico (%s).") % nome_driver(d)


## La risposta del giocatore. Con l'avvio sicuro: qualità bassa (salvata come scelta sua) e, se c'è, l'altro driver dal
## prossimo avvio, con un riavvio subito. Vero se il gioco si sta riavviando.
static func rispondi(sicuro: bool, albero: SceneTree) -> bool:
	chiesto = true
	chiusa_di_colpo = false
	if not sicuro:
		return false
	# (una scelta del giocatore: niente prova automatica e niente «scelto in automatico»)
	Grafica.applica_preset("basso")
	var d := altro_driver()
	if d == "":
		return false
	var cfg := ConfigFile.new()
	cfg.load(OVERRIDE)
	if not bool(cfg.get_value("jilly", "basso_provato", false)):
		# (prima solo la qualità: con l'altro driver il caricamento dura minuti)
		cfg.set_value("jilly", "basso_provato", true)
		cfg.save(OVERRIDE)
		return false
	cfg.erase_section_key("jilly", "basso_provato")
	cfg.set_value("rendering", "rendering_device/driver.windows", d)
	if cfg.save(OVERRIDE) != OK:
		return false
	OS.set_restart_on_exit(true, OS.get_cmdline_args())
	Game.esci()
	return true
