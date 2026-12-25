class_name CervelloLei
extends RefCounted
## La mente di Jilly, senza nodi (jilly-mente, intervento 2): legge che cosa si sente e decide che cosa fa. La stessa
## classe gira nel gioco (autoload Lei, mente_lei.gd) e nel banco delle duecento partite (tests/test_mente_lei.gd).
##   var ordini := cervello.passo(dt, lettura)     # dieci volte al secondo; quasi sempre vuoto
## Gli ordini sono dizionari con un verbo, e li esegue il corpo della zona:
##   ascolta  {dove}                      si è girata: il canto si ferma a metà nota
##   vai      {strada, durata, finta}     la luce e il gorgoglio corrono lungo i suoi specchi
##   avvisa   {specchio, durata}          la luce sotto l'uscita, il canto che muore, il silenzio
##   esce     {specchio, letale, carta, gesto}
##   sola     {specchio, scena, durata}   esce cantando: non è venuta per te
##   colta    {specchio}                  l'hai vista: si ferma tutto, poi l'avviso normale
##   segno    {che, dove}                 da lontano: un gorgoglio nel tubo, due note
##   vattene  {perche}
## Tre regole che non si toccano (le prova il banco): senza la sua luce non esce, l'avviso dura sempre AVVISO, e non parte
## se non c'è un riparo che si raggiunge camminando.

enum Stato { ALTROVE, ASCOLTA, VIAGGIA, AVVISA, FUORI, VIA }
enum Tipo { INTERA, MANO, VETRO, SOLO_LUCE }
const TIPI := {"intera": Tipo.INTERA, "mano": Tipo.MANO, "vetro": Tipo.VETRO, "solo_luce": Tipo.SOLO_LUCE}
enum Umore { BAMBOLA, CURIOSA, COMPAGNA, DELUSA, CACCIATRICE, SOLA }
const UMORI := {"bambola": Umore.BAMBOLA, "curiosa": Umore.CURIOSA, "compagna": Umore.COMPAGNA,
		"delusa": Umore.DELUSA, "cacciatrice": Umore.CACCIATRICE, "sola": Umore.SOLA}

const SI_VOLTA := 0.2
const TORNA_ALTROVE := 0.15
const VIENE := 0.5
## L'attenzione insegue il richiamo: sale in 4 s, scende in 8 (un passo falso si perdona, un'abitudine no).
const SALE := 4.0
const SCENDE := 8.0
const PIENO_FINO_A := 4.0
const ZERO_DA := 16.0
const VELOCITA := 6.0
const VIAGGIO_MINIMO := 1.5
const AVVISO := 3.5
const TREGUA := 45.0
const DOPO_RIPARTENZA := 6.0
## Chi tace riceve una visita che non prende.
const SILENZIO_VISITA := 150.0
const PASSO_NORMALE := 3.4
const REAZIONE := 0.8
const PORTATA := {Tipo.INTERA: 3.0, Tipo.MANO: 1.2, Tipo.VETRO: 0.0, Tipo.SOLO_LUCE: 0.0}
const MARGINE := 0.5
const SOLA_SILENZIO := 25.0
const SOLA_DISTANZA := Vector2(7.0, 16.0)
const SOLA_PAUSA := 480.0
const SOLA_MASSIMO := 3
const FINTA := 0.25
const NIENTE: Array[Dictionary] = []


## Quello che sente e sa in questo momento. La riempie il gioco, o il giocatore finto del banco.
class Lettura:
	## Il segno più forte alla sorgente (SensoDiLei): quanto, dove, che cosa.
	var forza := 0.0
	var dove := Vector3.ZERO
	var causa: StringName = &""
	var giocatore := Vector3.ZERO
	var zona: StringName = &""
	## Adesso non può (bambino in vista, scena scritta, mani occupate, un'altra lei, pompe spente).
	var bloccata := false
	## Qui viene solo quando crede di essere sola (la sala dopo la fossa): i rumori e il silenzio non la chiamano.
	var solo_sole := false
	## Il Regista lascia passare una carta (Regista.chiedi).
	var permesso := true
	## Il Regista è nel respiro: passa solo una scena da sola.
	var respiro := false
	var lanterna_coperta := true
	## Che cosa è successo al corpo mentre era fuori: &"" ancora fuori, &"presa", &"respinta", &"tornata".
	var esito: StringName = &""
	## La scena da sola è in vista (se dopo 5 s non lo è, non parte e non si consuma).
	var la_vede := true


# --- La nave come la vede lei -----------------------------------------------------------------------------------------

## id -> {posto, tipo, zona, ripari, vicini}
var specchi := {}
## Gli specchi vuoti o tappati: di lì non sente e non esce.
var chiusi := {}
var carte: Array = []
var scene: Array = []
var _di_zona := {}
var _strade := {}

# --- Lo stato (tutto quello che si salva) ------------------------------------------------------------------------------

var stato := Stato.ALTROVE
var umore := Umore.BAMBOLA
var attenzione := 0.0
var tempo := 0.0
## Dove crede che tu sia.
var crede := Vector3.ZERO
var direzione := Vector3.ZERO
## Lo specchio dove sta (o da dove è partita) e la strada che sta facendo.
var posto: StringName = &""
var strada: Array = []
var bersaglio: StringName = &""
var letale := false
var modo: StringName = &""          # rumore, visita, sola
var carta: Dictionary = {}
var t := 0.0
var durata := 0.0
var ultima_uscita := -1000.0
var ultima_presa := -1000.0
var ultimo_segno := 0.0
var ultimo_rumore := 0.0
var ultima_attenzione := 0.0
var ultima_sola := -1000.0
var sole_viste := {}
var giocate := {}                    # "id#variante" -> tempo
var varianti := {}                   # id -> quante morti in quella carta
var _finta_prima := false
var _ultimo_senso := ""
var _ultima_fine := ""
var _riprova := 0.0
var _libera_da := 0.0
var _rumore_prima := Vector3.INF
var _rumore_prima_t := -100.0
var _rumore_t := -100.0
var _non_vista := 0.0
var _rng := RandomNumberGenerator.new()
var scene_sole := true
## (memoria del punto già pesato: il rumore sta fermo per molti passi)
var _peso_dove := Vector3.INF
var _peso_zona: StringName = &""
var _peso := 0.0
## Le decisioni col perché: le prende chi vuole (il diario). Vuoto se nessuno lo ascolta.
var racconta := Callable()


func semina(seme: int) -> void:
	_rng.seed = seme


# --- Costruire il grafo -------------------------------------------------------------------------------------------------

func carica_dati(dati_specchi: Dictionary, dati_carte: Dictionary = {}, dati_scene: Dictionary = {}) -> void:
	specchi.clear()
	chiusi.clear()
	_di_zona.clear()
	_strade.clear()
	for s: Dictionary in dati_specchi.get("specchi", []):
		var ripari: Array[Vector3] = []
		for r: Array in s.get("ripari", []):
			ripari.append(Vector3(r[0], r[1], r[2]))
		var p: Array = s.posto
		aggiungi_specchio(StringName(s.id), StringName(s.zona), Vector3(p[0], p[1], p[2]), TIPI[s.tipo], s.get("vicini", {}), ripari)
	carte = dati_carte.get("carte", [])
	scene = dati_scene.get("scene", [])


## Uno specchio d'acqua nuovo (anche a gioco avviato, per le zone costruite dal codice). [param vicini]: id -> metri di
## tubo, o un numero negativo se in mezzo c'è una grata (di lì non passa). I collegamenti valgono nei due sensi.
func aggiungi_specchio(id: StringName, zona: StringName, dove: Vector3, tipo: Tipo, vicini := {}, ripari: Array[Vector3] = []) -> void:
	togli_specchio(id)
	specchi[id] = {"posto": dove, "tipo": tipo, "zona": zona, "ripari": ripari, "vicini": {}}
	if not _di_zona.has(zona):
		_di_zona[zona] = []
	(_di_zona[zona] as Array).append(id)
	for k in vicini:
		var m := float(vicini[k])
		if m <= 0.0:
			continue
		specchi[id].vicini[StringName(k)] = m
	# (il vicino può arrivare dopo: i due sensi si chiudono quando ci sono tutti e due)
	for a: StringName in specchi:
		if specchi[a].vicini.has(id):
			specchi[id].vicini[a] = specchi[a].vicini[id]
	for k: StringName in specchi[id].vicini:
		if specchi.has(k):
			specchi[k].vicini[id] = specchi[id].vicini[k]
	_strade.clear()
	_peso_dove = Vector3.INF


## L'hai svuotato, o si è riempito di nuovo.
func chiudi_specchio(id: StringName, si: bool) -> void:
	if si == chiusi.has(id):
		return
	if si:
		chiusi[id] = true
	else:
		chiusi.erase(id)
	_peso_dove = Vector3.INF


func togli_specchio(id: StringName) -> void:
	chiusi.erase(id)
	if not specchi.has(id):
		return
	(_di_zona[specchi[id].zona] as Array).erase(id)
	for a: StringName in specchi:
		specchi[a].vicini.erase(id)
	specchi.erase(id)
	_strade.clear()
	_peso_dove = Vector3.INF


## Gli specchi della zona.
func di_zona(zona: StringName) -> Array:
	return _di_zona.get(zona, [])


## La strada più corta fra due specchi: {metri, passi}; metri INF se non c'è (o se in mezzo c'è una grata).
func strada_fra(a: StringName, b: StringName) -> Dictionary:
	var k := String(a) + ">" + String(b)
	if _strade.has(k):
		return _strade[k]
	var out := {"metri": INF, "passi": []}
	if specchi.has(a) and specchi.has(b):
		var d := {a: 0.0}
		var prima := {}
		var aperti := [a]
		while not aperti.is_empty():
			var i := 0
			for j in aperti.size():
				if d[aperti[j]] < d[aperti[i]]:
					i = j
			var n: StringName = aperti.pop_at(i)
			if n == b:
				break
			for v: StringName in specchi[n].vicini:
				if not specchi.has(v):
					continue
				var dv: float = d[n] + specchi[n].vicini[v]
				if dv < float(d.get(v, INF)):
					d[v] = dv
					prima[v] = n
					if not v in aperti:
						aperti.append(v)
		if d.has(b):
			var passi := [b]
			while passi[0] != a:
				passi.push_front(prima[passi[0]])
			out = {"metri": d[b], "passi": passi}
	_strade[k] = out
	return out


## Lo specchio della zona più vicino a [param p] (in linea d'aria), o &"".
func piu_vicino(p: Vector3, zona: StringName) -> StringName:
	var meglio: StringName = &""
	var dm := INF
	for id: StringName in _di_zona.get(zona, NIENTE):
		if chiusi.has(id):
			continue
		var dd := (specchi[id].posto as Vector3).distance_squared_to(p)
		if dd < dm:
			dm = dd
			meglio = id
	return meglio


## Quanto le arriva un rumore fatto in [param p]: lo sente dall'acqua più vicina.
func _pesa(p: Vector3, zona: StringName) -> float:
	if p == _peso_dove and zona == _peso_zona:
		return _peso
	_peso_dove = p
	_peso_zona = zona
	var id := piu_vicino(p, zona)
	_peso = 0.0 if id == &"" else 1.0 - clampf(((specchi[id].posto as Vector3).distance_to(p) - PIENO_FINO_A) / (ZERO_DA - PIENO_FINO_A), 0.0, 1.0)
	return _peso


# --- Il passo -----------------------------------------------------------------------------------------------------------

func passo(dt: float, l: Lettura) -> Array[Dictionary]:
	tempo += dt
	t += dt
	_riprova -= dt
	# l'attenzione
	var arriva := 0.0
	if l.forza > 0.0:
		# (la sigla da una cassa vale 1 ovunque arrivi l'acqua)
		arriva = 1.0 if l.causa == &"sigla" else l.forza * _pesa(l.dove, l.zona)
	attenzione += (arriva - attenzione) * (1.0 - exp(-dt / (SALE if arriva > attenzione else SCENDE)))
	if arriva > TORNA_ALTROVE:
		ultimo_rumore = tempo
		_segna_rumore(l.dove)
	if stato in [Stato.VIAGGIA, Stato.AVVISA] and (not specchi.has(bersaglio) or specchi[bersaglio].zona != l.zona):
		return _annulla("sei uscito dalla zona")
	if attenzione >= SI_VOLTA:
		ultima_attenzione = tempo
	match stato:
		Stato.ALTROVE:
			if attenzione >= SI_VOLTA and not l.bloccata:
				_metti(Stato.ASCOLTA)
				_segno()
				_di("si volta: %s, attenzione %.2f" % [l.causa, attenzione])
				return [{"verbo": &"ascolta", "dove": crede}]
			return _da_lontano(l)
		Stato.ASCOLTA:
			if attenzione < TORNA_ALTROVE:
				_metti(Stato.ALTROVE)
			elif attenzione >= VIENE and _puo(l) and not l.solo_sole:
				return _vieni(l, &"rumore")
			else:
				return _da_lontano(l)
		Stato.VIAGGIA:
			if l.bloccata:
				return _annulla("bloccata in viaggio")
			if modo == &"sola" and arriva >= SI_VOLTA:
				# (non era ancora uscita: viene per te, dalla luce in poi)
				modo = &"rumore"
				carta = {}
				letale = umore != Umore.BAMBOLA and _posso_prendere(bersaglio, l.giocatore)
			if t >= durata:
				posto = bersaglio
				if modo == &"sola":
					_metti(Stato.FUORI)
					_non_vista = 0.0
					durata = float(carta.get("durata", 14.0))
					_segno()
					_di("crede di essere sola: %s" % carta.get("id", ""))
					return [{"verbo": &"sola", "specchio": bersaglio, "scena": carta, "durata": durata}]
				# (mentre viaggiava ti sei spostato: se adesso un riparo non si raggiunge, non avvisa nemmeno)
				if letale and not _posso_prendere(bersaglio, l.giocatore):
					return _annulla("nessun riparo")
				return _avvisa()
		Stato.AVVISA:
			if l.bloccata:
				return _annulla("bloccata nell'avviso")
			if t >= AVVISO:
				_metti(Stato.FUORI)
				durata = float(carta.get("durata", 6.0))
				if not carta.is_empty():
					_gioca_carta()
				_di("esce da %s%s" % [bersaglio, "" if letale else ", non prende"])
				return [{"verbo": &"esce", "specchio": bersaglio, "letale": letale, "carta": carta, "gesto": carta.get("gesto", "")}]
		Stato.FUORI:
			return _fuori(dt, l, arriva)
		Stato.VIA:
			if tempo - ultima_uscita >= TREGUA:
				_metti(Stato.ALTROVE)
	return NIENTE


func _fuori(dt: float, l: Lettura, arriva: float) -> Array[Dictionary]:
	if modo == &"sola":
		if arriva >= SI_VOLTA:
			# colta sul fatto: si ferma, sorride, e adesso comincia l'avviso
			var o: Array[Dictionary] = [{"verbo": &"colta", "specchio": bersaglio}]
			_consuma_sola()
			ultima_uscita = tempo
			modo = &"rumore"
			carta = {}
			_di("colta sul fatto: %s" % l.causa)
			var b := _scegli_specchio(crede, l, true)
			if b == &"":
				o.append_array(_fine(&"tornata"))
				return o
			posto = bersaglio
			letale = true
			_parti(b, 4.2)
			o.append({"verbo": &"vai", "strada": strada, "durata": durata, "finta": false})
			return o
		if not l.la_vede:
			_non_vista += dt
			if _non_vista > 5.0 and t < 8.0:
				# (non l'hai vista: se ne va, e la scena resta da vedere)
				ultima_sola = tempo - SOLA_PAUSA + 60.0
				return _fine(&"tornata")
		else:
			_non_vista = -1000.0
		if l.bloccata:
			return _fine(&"tornata")
		if t >= durata:
			_consuma_sola()
			return _fine(&"tornata")
		return NIENTE
	if l.esito != &"":
		return _fine(l.esito)
	# (rete di sicurezza: il corpo non risponde)
	if t >= durata + 6.0:
		return _fine(&"tornata")
	return NIENTE


## Da lontano: la scena da sola, la visita a chi tace, o almeno un gorgoglio.
func _da_lontano(l: Lettura) -> Array[Dictionary]:
	if l.bloccata:
		_libera_da = tempo
		ultimo_segno = maxf(ultimo_segno, tempo - SILENZIO_VISITA + 20.0)
		return NIENTE
	if _riprova > 0.0:
		return NIENTE
	if scene_sole and attenzione < TORNA_ALTROVE and l.lanterna_coperta and tempo - ultimo_rumore >= SOLA_SILENZIO \
			and tempo - ultima_sola >= SOLA_PAUSA and sole_viste.size() < SOLA_MASSIMO and _puo(l) and (l.permesso or l.respiro):
		var o := _vai_da_sola(l)
		if not o.is_empty():
			return o
	if tempo - maxf(ultima_uscita, 0.0) >= SILENZIO_VISITA and tempo - ultima_attenzione >= 45.0 and not l.solo_sole and l.permesso and _puo(l) and umore != Umore.BAMBOLA:
		var o := _vieni(l, &"visita")
		if not o.is_empty():
			return o
	if tempo - ultimo_segno >= SILENZIO_VISITA:
		_segno()
		_di("tace da troppo: un gorgoglio")
		return [{"verbo": &"segno", "che": &"gorgoglio", "dove": _posto_di_lei()}]
	return NIENTE


func _puo(l: Lettura) -> bool:
	return not l.bloccata and tempo - ultima_uscita >= TREGUA and _riprova <= 0.0


## Viene: sceglie lo specchio, la strada e la carta. Vuoto se adesso non c'è un modo giusto di farlo.
func _vieni(l: Lettura, perche: StringName) -> Array[Dictionary]:
	var meta := crede
	if perche == &"visita":
		meta = l.giocatore
	elif direzione != Vector3.ZERO:
		# (due rumori in fila le danno una direzione: ti precede)
		meta = crede + direzione * 6.0
	var b := _scegli_specchio(meta, l, perche == &"rumore")
	if b == &"":
		_riprova = 2.0
		return NIENTE
	modo = perche
	letale = perche == &"rumore" and umore != Umore.BAMBOLA
	carta = _scegli_carta(b, l) if l.permesso else {}
	if not carta.is_empty():
		letale = letale and bool(carta.get("letale", false))
	_parti(b, VIAGGIO_MINIMO)
	var finta := false
	if perche == &"rumore" and not _finta_prima and _rng.randf() < FINTA:
		finta = _allunga(l)
	_finta_prima = finta
	_segno()
	_di("viene (%s): %s, attenzione %.2f, verso %s%s" % [perche, l.causa, attenzione, b, ", con una finta" if finta else ""])
	return [{"verbo": &"vai", "strada": strada, "durata": durata, "finta": finta}]


func _parti(b: StringName, minimo: float) -> void:
	bersaglio = b
	var s := strada_fra(posto, b)
	if posto == &"" or not is_finite(s.metri):
		strada = [b]
		durata = minimo
	else:
		strada = s.passi
		durata = maxf(minimo, float(s.metri) / VELOCITA)
	if posto != &"" and specchi.has(posto) and not is_finite(s.metri):
		durata = maxf(durata, 4.0)      # (viene da un'altra parte della nave)
	_metti(Stato.VIAGGIA)


## La finta: la luce passa prima da uno specchio più lontano da te, gira e torna. Anche la finta si vede nell'acqua.
func _allunga(l: Lettura) -> bool:
	var via: StringName = &""
	var dm := 0.0
	for id: StringName in specchi[bersaglio].vicini:
		if not specchi.has(id):
			continue
		var d := (specchi[id].posto as Vector3).distance_to(l.giocatore)
		if d > dm:
			dm = d
			via = id
	if via == &"" or strada.has(via):
		return false
	strada = strada + [via, bersaglio]
	durata += 2.0 * float(specchi[bersaglio].vicini[via]) / VELOCITA
	return true


## Lo specchio più vicino a [param meta] da cui può uscire: c'è strada, c'è un riparo, e non ce l'hai sotto i piedi.
func _scegli_specchio(meta: Vector3, l: Lettura, _prende: bool) -> StringName:
	var meglio: StringName = &""
	var dm := INF
	for id: StringName in _di_zona.get(l.zona, NIENTE):
		if chiusi.has(id):
			continue
		var s: Dictionary = specchi[id]
		if s.tipo != Tipo.INTERA and s.tipo != Tipo.MANO:
			continue
		if posto != &"" and specchi.has(posto) and specchi[posto].zona == l.zona and not is_finite(strada_fra(posto, id).metri):
			continue
		var d := (s.posto as Vector3).distance_to(meta)
		if d < dm and _posso_prendere(id, l.giocatore):
			dm = d
			meglio = id
	return meglio


## C'è un posto fuori portata che si raggiunge a passo normale entro l'avviso? Senza, l'uscita non si fa.
func _posso_prendere(id: StringName, g: Vector3) -> bool:
	var s: Dictionary = specchi[id]
	var porta: float = PORTATA[s.tipo] + MARGINE
	var corsa := (AVVISO - REAZIONE) * PASSO_NORMALE
	for r: Vector3 in s.ripari:
		if r.distance_to(s.posto) >= porta and r.distance_to(g) <= corsa:
			return true
	return false


func _avvisa() -> Array[Dictionary]:
	_metti(Stato.AVVISA)
	durata = AVVISO
	_segno()
	return [{"verbo": &"avvisa", "specchio": bersaglio, "durata": AVVISO}]


func _annulla(perche: String) -> Array[Dictionary]:
	_di("rinuncia: " + perche)
	modo = &""
	carta = {}
	attenzione = minf(attenzione, SI_VOLTA)
	_riprova = 4.0
	_metti(Stato.ALTROVE)
	return [{"verbo": &"vattene", "perche": perche}]


func _fine(esito: StringName) -> Array[Dictionary]:
	_segno()
	ultima_uscita = tempo
	if esito == &"presa":
		ultima_presa = tempo
	posto = bersaglio
	attenzione = 0.1
	modo = &""
	carta = {}
	direzione = Vector3.ZERO
	_rumore_prima = Vector3.INF
	_metti(Stato.VIA)
	_di("se ne va (%s)" % esito)
	return [{"verbo": &"vattene", "perche": esito}]


func _vai_da_sola(l: Lettura) -> Array[Dictionary]:
	var scelte := scene.filter(func(s: Dictionary) -> bool:
		return not sole_viste.has(s.id) and String(l.zona) in (s.get("zone", []) as Array))
	if scelte.is_empty():
		_riprova = 5.0
		return NIENTE
	var b: StringName = &""
	for id: StringName in _di_zona.get(l.zona, NIENTE):
		if chiusi.has(id):
			continue
		var s: Dictionary = specchi[id]
		var d := (s.posto as Vector3).distance_to(l.giocatore)
		if s.tipo == Tipo.INTERA and d >= SOLA_DISTANZA.x and d <= SOLA_DISTANZA.y and (b == &"" or _rng.randf() < 0.5):
			b = id
	if b == &"":
		_riprova = 3.0
		return NIENTE
	modo = &"sola"
	letale = false
	carta = scelte[_rng.randi() % scelte.size()]
	_parti(b, 5.0)
	_di("crede di essere sola, va a %s" % b)
	return [{"verbo": &"vai", "strada": strada, "durata": durata, "finta": false, "canta": true}]


func _consuma_sola() -> void:
	sole_viste[carta.get("id", "")] = tempo
	ultima_sola = tempo


# --- Le carte -----------------------------------------------------------------------------------------------------------

func _chiave_carta(id: String) -> String:
	return "%s#%d" % [id, int(varianti.get(id, 0))]


func _scegli_carta(b: StringName, l: Lettura) -> Dictionary:
	var tipo: Tipo = specchi[b].tipo
	var buone: Array = []
	for c: Dictionary in carte:
		if String(l.zona) in (c.get("zone", []) as Array) and TIPI.get(c.get("tipo", "intera"), -1) == tipo \
				and not giocate.has(_chiave_carta(c.id)) and c.senso != _ultimo_senso and c.fine != _ultima_fine \
				and UMORI[c.umore] == umore:
			buone.append(c)
	return buone[_rng.randi() % buone.size()] if not buone.is_empty() else {}


func _gioca_carta() -> void:
	giocate[_chiave_carta(carta.id)] = tempo
	_ultimo_senso = carta.senso
	_ultima_fine = carta.fine


# --- Quello che le succede ----------------------------------------------------------------------------------------------

## Sei morto e riparti: per 6 s niente, e la carta di prima torna cambiata.
func ripartenza(carta_giocata := "") -> void:
	if carta_giocata != "":
		varianti[carta_giocata] = int(varianti.get(carta_giocata, 0)) + 1
	attenzione = 0.0
	_riprova = DOPO_RIPARTENZA
	ultimo_rumore = tempo
	direzione = Vector3.ZERO
	modo = &""
	carta = {}
	_metti(Stato.VIA if tempo - ultima_uscita < TREGUA else Stato.ALTROVE)


func _segna_rumore(p: Vector3) -> void:
	if tempo - _rumore_t > 6.0 or not _rumore_prima.is_finite():
		direzione = Vector3.ZERO
		_rumore_prima = p
		_rumore_prima_t = tempo
	elif tempo - _rumore_prima_t > 0.5:
		var d := p - _rumore_prima
		d.y = 0.0
		if d.length() > 1.5:
			direzione = d.normalized()
			_rumore_prima = p
			_rumore_prima_t = tempo
		elif tempo - _rumore_prima_t > 3.0:
			direzione = Vector3.ZERO
			_rumore_prima = p
			_rumore_prima_t = tempo
	_rumore_t = tempo
	crede = p


func _segno() -> void:
	ultimo_segno = tempo


func _metti(s: Stato) -> void:
	stato = s
	t = 0.0


func _di(testo: String) -> void:
	if racconta.is_valid():
		racconta.call(tempo, testo)


## Dov'è adesso (nel mondo), anche a metà di un tubo; Vector3.INF se non è in nessuno specchio.
func _posto_di_lei() -> Vector3:
	if stato == Stato.VIAGGIA and strada.size() > 1:
		var tot := 0.0
		for i in strada.size() - 1:
			tot += (specchi[strada[i]].posto as Vector3).distance_to(specchi[strada[i + 1]].posto)
		var k := clampf(t / maxf(durata, 0.01), 0.0, 1.0) * tot
		for i in strada.size() - 1:
			var a: Vector3 = specchi[strada[i]].posto
			var b: Vector3 = specchi[strada[i + 1]].posto
			var d := a.distance_to(b)
			if k <= d:
				return a.lerp(b, k / maxf(d, 0.01))
			k -= d
	var id := bersaglio if stato in [Stato.VIAGGIA, Stato.AVVISA, Stato.FUORI] else posto
	return specchi[id].posto if specchi.has(id) else Vector3.INF


func dov_e() -> Vector3:
	return _posto_di_lei()


# --- Salvataggio --------------------------------------------------------------------------------------------------------

const _CAMPI := [&"stato", &"umore", &"attenzione", &"tempo", &"crede", &"direzione", &"posto", &"strada", &"bersaglio",
		&"letale", &"modo", &"carta", &"t", &"durata", &"ultima_uscita", &"ultima_presa", &"ultimo_segno", &"ultimo_rumore",
		&"ultima_sola", &"ultima_attenzione", &"sole_viste", &"giocate", &"varianti", &"_finta_prima", &"_ultimo_senso", &"_ultima_fine",
		&"_riprova", &"_libera_da", &"_rumore_prima", &"_rumore_prima_t", &"_rumore_t", &"_non_vista"]


## Tutto quello che ricorda, scrivibile in JSON (i salvataggi del gioco).
func salva() -> Dictionary:
	var d := {"rng": str(_rng.state), "seme": str(_rng.seed)}
	for c: StringName in _CAMPI:
		var v: Variant = get(c)
		if v is Vector3:
			v = [v.x, v.y, v.z] if v.is_finite() else []
		elif v is StringName:
			v = String(v)
		elif v is Array:
			v = v.map(func(x: Variant) -> String: return String(x))
		elif v is Dictionary:
			v = v.duplicate(true)
		d[String(c)] = v
	return d


func carica(d: Dictionary) -> void:
	for c: StringName in _CAMPI:
		if not d.has(String(c)):
			continue
		var v: Variant = d[String(c)]
		match typeof(get(c)):
			TYPE_VECTOR3:
				v = Vector3(v[0], v[1], v[2]) if (v as Array).size() == 3 else Vector3.INF
			TYPE_STRING_NAME:
				v = StringName(v)
			TYPE_INT:
				v = int(v)
			TYPE_ARRAY:
				v = (v as Array).map(func(x: Variant) -> StringName: return StringName(x))
			TYPE_DICTIONARY:
				v = (v as Dictionary).duplicate(true)
		set(c, v)
	if d.has("rng"):
		_rng.seed = String(d.seme).to_int()
		_rng.state = String(d.rng).to_int()
	_peso_dove = Vector3.INF
