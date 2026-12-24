class_name Preferenze
extends RefCounted
## Le comodità del giocatore che non sono grafica: aiuti, mirino, didascalie, movimento, tieni o scatta. Si salvano in
## user://settings.cfg, sezione [interfaccia]; la grafica resta all'autoload Grafica.
##
## COSA USARE
##   Preferenze.valore(&"movimento_testa")            0-100, vero/falso o un numero: vedi BASE
##   Preferenze.parte(&"scia")                        lo stesso cursore 0-100, da 0 a 1
##   Preferenze.segui(nodo, func(): ...)              chiamata adesso e a ogni cambio, finché il nodo c'è
##   Una voce nuova: una riga in BASE, e una in MenuOpzioni.

const PERCORSO := "user://settings.cfg"
const SEZIONE := "interfaccia"

const BASE := {
	&"aiuti": 1,                 # 0 mai, 1 quando servono, 2 tutti
	&"mirino": 1,                # 0 mai, 1 quando serve, 2 sempre
	&"didascalie": 0,            # 0 no, 1 pericoli, 2 tutte
	&"testo": 0,                 # 0 100%, 1 125%, 2 150%
	&"avvisi_lunghi": false,
	&"diretta": 0,               # l'angolo della webcam: 0 no, poi basso sinistra, basso destra, alto sinistra, alto destra
	&"pausa_tranquilla": false,
	&"meno_movimento": false,    # disegni fermi, palpebre senza luce che passa, onde brevi
	# quanto si muove quello che hai addosso (0-100): li leggono post-camera, mani, atmosfera
	&"movimento_testa": 100,
	&"movimento_mani": 100,
	&"movimento_nave": 100,
	&"scia": 100,
	&"gocce": 100,
	&"bordi": 100,
	&"pulci": 100,
	&"contorni": false,
	# tieni (0) o scatta (1)
	&"corsa": 0,
	&"abbassarsi": 0,
	&"getto": 0,
	&"aspira": 0,
	&"levette_scambiate": false,
	&"zona_morta": 20,           # % della levetta
	&"vibrazione": 100,
}

static var _valori := {}
static var _seguaci: Array = []        # [riferimento al nodo, Callable]
static var salva_su_disco := true


## Mai nei test (--script). (Non nel valore della static var: gira quando la classe si carica, anche nel thread.)
static func _si_salva() -> bool:
	return salva_su_disco and not OS.get_cmdline_args().has("--script")


static func valore(chiave: StringName) -> Variant:
	if _valori.is_empty():
		carica()
	return _valori.get(chiave, BASE.get(chiave))


static func parte(chiave: StringName) -> float:
	return clampf(float(valore(chiave)) / 100.0, 0.0, 1.0)


static func imposta(chiave: StringName, v: Variant) -> void:
	if valore(chiave) == v:
		return
	_valori[chiave] = v
	_salva()
	_avvisa()


static func ripristina() -> void:
	_valori = BASE.duplicate()
	_salva()
	_avvisa()


static func segui(nodo: Node, cosa: Callable) -> void:
	_seguaci.append([weakref(nodo), cosa])
	cosa.call()


static func carica() -> void:
	_valori = BASE.duplicate()
	if not _si_salva():
		return
	var cfg := ConfigFile.new()
	if cfg.load(PERCORSO) != OK:
		_dal_sistema()
		return
	for k in BASE:
		var v: Variant = cfg.get_value(SEZIONE, String(k), BASE[k])
		if typeof(v) == typeof(BASE[k]):
			_valori[k] = v
	# chi fino alla 0.6.1 aveva spento un interruttore trova il suo cursore a zero
	for coppia in [["oscillazione_camera", &"movimento_testa"], ["vibrazione", &"vibrazione"], ["gocce_occhi", &"gocce"]]:
		if not cfg.has_section_key(SEZIONE, String(coppia[1])) and not bool(cfg.get_value("grafica", coppia[0], true)):
			_valori[coppia[1]] = 0


## Al primo avvio: chi ha chiesto meno movimento al suo sistema lo trova già così.
static func _dal_sistema() -> void:
	if DisplayServer.has_method(&"accessibility_should_reduce_animation") and int(DisplayServer.call(&"accessibility_should_reduce_animation")) == 1:
		_valori[&"meno_movimento"] = true
		_valori[&"movimento_testa"] = 0
		_valori[&"movimento_nave"] = 30


static func _salva() -> void:
	if not _si_salva():
		return
	var cfg := ConfigFile.new()
	cfg.load(PERCORSO)
	for k in _valori:
		cfg.set_value(SEZIONE, String(k), _valori[k])
	cfg.save(PERCORSO)


static func _avvisa() -> void:
	_seguaci = _seguaci.filter(func(s): return is_instance_valid((s[0] as WeakRef).get_ref()))
	for s in _seguaci:
		(s[1] as Callable).call()


## Nessuno segue più (all'uscita dal gioco: vedi Interfaccia).
static func lascia_tutti() -> void:
	_seguaci.clear()
