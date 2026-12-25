extends RefCounted
## Quello che lei ricorda per tutta la partita: le zone dove la prima uscita dimostrativa c'è già stata (AcquaDiLei) e i
## suoi ricordi di te (jilly-mente, intervento 6). Senza dipendenze, così GameState.reset_progress() lo azzera con un
## preload senza nominare AcquaDiLei (come forme_tenute.gd).

## Chiave della zona (AcquaDiLei.chiave_zona) -> true.
static var dimostrate := {}

## I ricordi. L'interruttore di ognuno: ricordi_accesi[&"nome"] = false.
static var ricordi_accesi := {&"spruzzi": true, &"nascondigli": true, &"dove_ti_ha_preso": true}
## Quante volte l'hai spruzzata mentre giocava (difendersi da una presa non conta), e fino a quando è offesa.
static var spruzzi := 0
static var offesa_fino := -1.0
## Nascondiglio -> quante volte ti ci ha trovato o ti ci sei messo.
static var nascondigli := {}
## Quello che si è portata via (la terza volta ce l'ha in braccio lei).
static var giocattolo_preso := &""
## Quante volte la sala al buio è cominciata in questa partita.
static var sale := 0
## I punti dove ti ha preso: [x, y, z].
static var prese := []
## Quante volte l'hai sfidata nel capitolo: spruzzata, respinta, spiata mentre era sola, le spalle date apposta, scoperto.
static var sfide := 0
## Le risposte già date: ognuna una volta.
static var risposte := {}

## Quante volte ti sei svegliato sul lettino dell'infermeria (RicoveroInfermeria): le prime tre morti nelle pozze.
static var ricoveri := 0

const OFFESA := 300.0


static func azzera() -> void:
	dimostrate.clear()
	spruzzi = 0
	offesa_fino = -1.0
	nascondigli.clear()
	giocattolo_preso = &""
	sale = 0
	sfide = 0
	prese.clear()
	risposte.clear()
	ricoveri = 0


static func acceso(quale: StringName) -> bool:
	return ricordi_accesi.get(quale, false)


## L'hai spruzzata mentre giocava: la testa si raddrizza per cinque minuti. Alla terza, il broncio.
static func spruzzata(ora: float) -> void:
	if not acceso(&"spruzzi"):
		return
	spruzzi += 1
	offesa_fino = ora + OFFESA


static func offesa(ora: float) -> bool:
	return ora < offesa_fino


static func broncio() -> bool:
	return acceso(&"spruzzi") and spruzzi >= 3 and not risposte.has(&"broncio")


## Pace fatta (la palpebra lenta), o una risposta data: non si ripete.
static func risposto(quale: StringName) -> void:
	risposte[quale] = true
	if quale == &"broncio":
		spruzzi = 0
		offesa_fino = -1.0


static func sfidata() -> void:
	sfide += 1


static func nascosto_in(dove: StringName) -> void:
	nascondigli[dove] = int(nascondigli.get(dove, 0)) + 1


## Il nascondiglio che ti conosce meglio, o &"".
static func preferito() -> StringName:
	var m: StringName = &""
	for k in nascondigli:
		if m == &"" or nascondigli[k] > nascondigli[m]:
			m = StringName(k)
	return m if acceso(&"nascondigli") else &""


static func preso_in(p: Vector3) -> void:
	prese.append([p.x, p.y, p.z])


static func salva() -> Dictionary:
	return {"dimostrate": dimostrate.keys(), "spruzzi": spruzzi, "sale": sale, "sfide": sfide, "nascondigli": _chiavi(nascondigli),
			"giocattolo_preso": String(giocattolo_preso), "prese": prese.duplicate(true), "risposte": _chiavi(risposte)}


static func carica(d: Dictionary) -> void:
	for k in d.get("dimostrate", []):
		dimostrate[k] = true
	spruzzi = int(d.get("spruzzi", spruzzi))
	sale = int(d.get("sale", sale))
	sfide = int(d.get("sfide", sfide))
	for k in d.get("nascondigli", {}):
		nascondigli[StringName(k)] = int(d.nascondigli[k])
	giocattolo_preso = StringName(d.get("giocattolo_preso", giocattolo_preso))
	prese = d.get("prese", prese)
	for k in d.get("risposte", {}):
		risposte[StringName(k)] = true


static func _chiavi(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = d[k]
	return out
