class_name MenuMemoria
extends RefCounted
## Quello che il titolo ricorda fra un avvio e l'altro (user://menu.cfg): aperture, ultima data, ultima uscita, morti già
## contate coi cerotti, visite viste, capitolo finito. Un file guasto o che manca vale come la prima volta.

const PERCORSO := "user://menu.cfg"

## Quella che il titolo tiene aperta in questo avvio: chi scrive da un'altra parte passa di qui, se no il titolo riscriverebbe
## il file con la sua.
static var viva: MenuMemoria

var percorso := PERCORSO
var aperture := 0
var ultima_data := 0.0
var uscito_da_esci := false
var capitolo_finito := false
var morti_viste := 0
var ultima_visita := &""
var viste: Array = []
var volte_al_vetro := 0
var faccina := false


static func leggi(da := PERCORSO) -> MenuMemoria:
	var m := MenuMemoria.new()
	m.percorso = da
	var c := ConfigFile.new()
	if c.load(da) != OK:
		return m
	m.aperture = int(c.get_value("menu", "aperture", 0))
	m.ultima_data = float(c.get_value("menu", "ultima_data", 0.0))
	m.uscito_da_esci = bool(c.get_value("menu", "uscito_da_esci", false))
	m.capitolo_finito = bool(c.get_value("menu", "capitolo_finito", false))
	m.morti_viste = int(c.get_value("menu", "morti_viste", 0))
	m.ultima_visita = StringName(str(c.get_value("menu", "ultima_visita", "")))
	var v: Variant = c.get_value("menu", "viste", [])
	m.viste = v if v is Array else []
	m.volte_al_vetro = int(c.get_value("menu", "volte_al_vetro", 0))
	m.faccina = bool(c.get_value("menu", "faccina", false))
	return m


## Il capitolo è finito (dal riepilogo): al prossimo titolo il menu lo sa.
static func segna_capitolo_finito() -> void:
	var m := viva if viva else leggi()
	if not m.capitolo_finito:
		m.capitolo_finito = true
		m.scrivi()


func scrivi() -> bool:
	var c := ConfigFile.new()
	for k in ["aperture", "ultima_data", "uscito_da_esci", "capitolo_finito", "morti_viste", "viste", "volte_al_vetro", "faccina"]:
		c.set_value("menu", k, get(k))
	c.set_value("menu", "ultima_visita", String(ultima_visita))
	return c.save(percorso) == OK


## Un altro avvio del gioco: conta l'apertura e ritorna i giorni passati dall'ultima (0 la prima volta).
func apri(adesso: float) -> float:
	var giorni := maxf(adesso - ultima_data, 0.0) / 86400.0 if ultima_data > 0.0 else 0.0
	aperture += 1
	ultima_data = adesso
	return giorni


func segna_visita(v: StringName) -> void:
	ultima_visita = v
	if not viste.has(String(v)):
		viste.append(String(v))
