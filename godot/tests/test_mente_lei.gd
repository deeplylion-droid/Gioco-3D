extends Node
## Il banco: duecento partite finte da 110 minuti contro la mente di lei (CervelloLei), senza scena. Controlla quello che
## il giocatore non deve mai poter dire: «non era giusto» e «non succede niente».
##  1. l'avviso dura sempre 3,5 s, e non esce mai senza (tranne le scene da sola, che non prendono)
##  2. nessun arrivo senza strada né oltre una grata
##  3. quando avvisa c'è un riparo raggiungibile a passo normale
##  4. fra due uscite almeno 45 s; niente nei 6 s dopo una ripartenza; niente mentre è bloccata
##  5. nessuna carta ripetuta, due di fila mai con lo stesso senso né la stessa uscita; scene da sola al massimo tre
##  6. mai più di tre minuti senza un suo segno
##  7. salvata e ricaricata a metà continua uguale
##  8. chi tace la vede meno di chi corre
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_mente_lei.gd [partite]

const MINUTI := 110.0
const DT := 0.2
## Il giro della partita finta: zona, minuti, umore.
const ZONE := [["rapide", 10, "curiosa"], ["fiume", 10, "curiosa"], ["fiume", 8, "compagna"], ["infermeria", 3, "compagna"],
		["pozze", 9, "compagna"], ["magazzino", 8, "compagna"], ["sala", 9, "compagna"]]
## tipo -> [corre, bagnato, getto, aspira, si accuccia, copre la lanterna, scappa in tempo]
const GIOCATORI := {
	"attento": [0.05, 0.06, 0.03, 0.02, 0.25, 0.8, 0.98],
	"normale": [0.30, 0.18, 0.08, 0.05, 0.05, 0.35, 0.85],
	"rumoroso": [0.75, 0.38, 0.18, 0.08, 0.0, 0.05, 0.6],
}

var _ok := 0
var _ko := 0
var _specchi := {}
var _carte := {}
var _scene := {}
var _esiti: Array = []


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


## Una partita. [param taglio]: salva, ricarica in un cervello nuovo e continua da lì (secondi; -1 mai).
func partita(tipo: String, seme: int, taglio := -1.0, minuti := MINUTI) -> Dictionary:
	var c := CervelloLei.new()
	c.carica_dati(_specchi, _carte, _scene)
	c.semina(seme)
	c.umore = CervelloLei.Umore.CURIOSA
	var r := RandomNumberGenerator.new()
	r.seed = seme * 7919 + 13
	var p: Array = GIOCATORI[tipo]
	var zone := ZONE
	var l := CervelloLei.Lettura.new()
	var e := {"tipo": tipo, "arrivi": 0, "visite": 0, "sole": 0, "prese": 0, "errori": [], "vuoto": 0.0, "traccia": [], "carte": 0, "finte": 0}
	var t := 0.0
	var cambio := 0.0
	var i_zona := -1
	var fine_zona := 0.0
	var avviso_da := -1.0
	var ultima_fine := -1000.0
	var ripartenza := -1000.0
	var ultimo_segno := 0.0
	var fuori_fine := -1.0
	var esito: StringName = &""
	var carte_viste := {}
	var ultima_carta := {}
	var in_sola := false
	var bloccata_fino := 0.0
	var tagliata := false
	while t < minuti * 60.0:
		t += DT
		if t >= fine_zona:
			i_zona = (i_zona + 1) % zone.size()
			l.zona = StringName(zone[i_zona][0])
			fine_zona = t + float(zone[i_zona][1]) * 60.0
			c.umore = CervelloLei.UMORI[zone[i_zona][2]]
		if t >= cambio:
			cambio = t + r.randf_range(1.5, 4.0)
			var id: StringName = c.di_zona(l.zona)[r.randi() % c.di_zona(l.zona).size()]
			var ripari: Array = c.specchi[id].ripari
			var vicino: Vector3 = ripari[r.randi() % ripari.size()] if not ripari.is_empty() else c.specchi[id].posto
			l.giocatore = vicino + Vector3(r.randf_range(-3, 3), 0, r.randf_range(-3, 3))
			var bagnato: bool = r.randf() < p[1]
			var forza: float = (0.7 if bagnato else 0.45) if r.randf() < p[0] else (0.05 if r.randf() < p[4] else (0.3 if bagnato else 0.15))
			l.causa = &"passo"
			if r.randf() < p[2]:
				forza = maxf(forza, 0.9 if r.randf() < 0.3 else 0.5)
				l.causa = &"getto"
			elif r.randf() < p[3]:
				forza = maxf(forza, 0.35)
			l.lanterna_coperta = r.randf() < p[5]
			if not l.lanterna_coperta:
				forza = maxf(forza, 0.4)
			# (chi tace, ogni tanto sta proprio fermo)
			if r.randf() < 0.15 + p[4]:
				forza = 0.0
				l.lanterna_coperta = true
				cambio += 12.0 * r.randf()
			l.forza = forza
			l.dove = l.giocatore
			if r.randf() < 0.01:
				bloccata_fino = t + r.randf_range(5.0, 40.0)
			l.permesso = r.randf() < 0.8
			l.la_vede = r.randf() < 0.8
		l.bloccata = t < bloccata_fino
		if l.bloccata:
			ultimo_segno = maxf(ultimo_segno, t - 150.0)
		l.esito = esito
		esito = &""
		if fuori_fine > 0.0 and t >= fuori_fine:
			fuori_fine = -1.0
			l.esito = &"tornata"
			if c.letale and r.randf() > p[6]:
				l.esito = &"presa"
				e.prese += 1
		if taglio > 0.0 and not tagliata and t >= taglio:
			tagliata = true
			var d: Variant = JSON.parse_string(JSON.stringify(c.salva(), "", true, true))
			c = CervelloLei.new()
			c.carica_dati(_specchi, _carte, _scene)
			c.carica(d)
		var ordini := c.passo(DT, l)
		if l.esito == &"presa":
			c.ripartenza(String(ultima_carta.get("id", "")))
			ripartenza = t
		for o: Dictionary in ordini:
			e.traccia.append("%.1f %s %s" % [t, o.verbo, o.get("specchio", o.get("perche", ""))])
			match o.verbo:
				&"vai":
					ultimo_segno = t
					if t - ripartenza < 5.99:
						e.errori.append("%.0f viene %.1f s dopo una ripartenza" % [t, t - ripartenza])
					e.finte += 1 if o.finta else 0
					var s: Array = o.strada
					for i in s.size() - 1:
						if not (c.specchi[s[i]].vicini as Dictionary).has(s[i + 1]):
							e.errori.append("%.0f passa da %s a %s senza tubo" % [t, s[i], s[i + 1]])
				&"avvisa":
					avviso_da = t
					ultimo_segno = t
					if c.letale and not _riparo(c, o.specchio, l.giocatore):
						e.errori.append("%.0f avvisa a %s senza riparo" % [t, o.specchio])
				&"esce":
					ultimo_segno = t
					if avviso_da < 0.0 or t - avviso_da < 3.499:
						e.errori.append("%.0f esce con un avviso di %.2f s" % [t, t - avviso_da])
					if t - ultima_fine < 44.99:
						e.errori.append("%.0f esce %.0f s dopo l'altra" % [t, t - ultima_fine])
					if l.bloccata:
						e.errori.append("%.0f esce mentre è bloccata" % t)
					if c.specchi[o.specchio].tipo in [CervelloLei.Tipo.VETRO, CervelloLei.Tipo.SOLO_LUCE]:
						e.errori.append("%.0f esce da %s, che è chiuso" % [t, o.specchio])
					avviso_da = -1.0
					fuori_fine = t + 4.0
					if c.modo == &"visita":
						e.visite += 1
						if o.letale:
							e.errori.append("%.0f una visita che prende" % t)
					else:
						e.arrivi += 1
					ultima_carta = o.carta
					if not (o.carta as Dictionary).is_empty():
						e.carte += 1
						var k := "%s#%d" % [o.carta.id, int(c.varianti.get(o.carta.id, 0))]
						if carte_viste.has(k):
							e.errori.append("%.0f carta ripetuta: %s" % [t, k])
						if not carte_viste.is_empty() and (o.carta.senso == carte_viste.ultimo_senso or o.carta.fine == carte_viste.ultima_fine):
							e.errori.append("%.0f %s dopo una uguale" % [t, k])
						carte_viste[k] = true
						carte_viste.ultimo_senso = o.carta.senso
						carte_viste.ultima_fine = o.carta.fine
				&"sola":
					e.sole += 1
					in_sola = true
					ultimo_segno = t
				&"vattene":
					ultimo_segno = t
					avviso_da = -1.0
					if fuori_fine > 0.0 or in_sola or o.perche in [&"presa", &"tornata", &"respinta"]:
						ultima_fine = t
					fuori_fine = -1.0
					in_sola = false
				_:
					ultimo_segno = t
		if t - ultimo_segno > e.vuoto:
			e.vuoto = t - ultimo_segno
	if c.sole_viste.size() > 3:
		e.errori.append("%d scene da sola" % c.sole_viste.size())
	return e


## Le zone finte del banco (quelle vere le aggiungono le squadre dal codice): sei specchi in fila a 6 m, con una grata, un
## vetro e uno di sola luce, e i ripari ai lati. La sala è quella vera di specchi.json.
func _zone_finte() -> void:
	for z in ["rapide", "fiume", "infermeria", "pozze", "magazzino"]:
		var tipo := "mano" if z in ["infermeria", "pozze"] else "intera"
		var x0 := 200.0 * (1 + ["rapide", "fiume", "infermeria", "pozze", "magazzino"].find(z))
		for i in 6:
			var vicini := {}
			if i < 5:
				vicini["%s_%d" % [z, i + 1]] = -1.0 if i == 4 else 6.5
			if i == 0:
				vicini["%s_3" % z] = 20.0
			_specchi.specchi.append({"id": "%s_%d" % [z, i], "zona": z, "tipo": ["%s" % tipo, tipo, "vetro", tipo, "solo_luce", tipo][i],
					"posto": [x0 + 6.0 * i, 0.0, 0.0], "vicini": vicini,
					"ripari": [[x0 + 6.0 * i, 0.0, 4.5], [x0 + 6.0 * i, 0.0, -4.5]]})

## Un punto fuori portata a cui si arriva a 3,4 m/s nei 3,5 s dell'avviso, meno 0,8 s per accorgersene.
func _riparo(c: CervelloLei, id: StringName, g: Vector3) -> bool:
	var s: Dictionary = c.specchi[id]
	for r: Vector3 in s.ripari:
		if r.distance_to(g) <= 2.7 * 3.4 + 0.01 and r.distance_to(s.posto) >= (3.0 if s.tipo == CervelloLei.Tipo.INTERA else 1.2):
			return true
	return false


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var quante := int(a[1]) if a.size() > 1 else 200
	_specchi = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lei/specchi.json"))
	_carte = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lei/carte.json"))
	_scene = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lei/scene_sole.json"))
	_zone_finte()
	var tp := Time.get_ticks_msec()
	partita("normale", 1, -1.0, 11.0)
	print("undici minuti di gioco in %d ms" % (Time.get_ticks_msec() - tp))
	var t0 := Time.get_ticks_msec()
	var tipi: Array = GIOCATORI.keys()
	_esiti.resize(quante)
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void:
		_esiti[i] = partita(tipi[i % 3], i), quante)
	WorkerThreadPool.wait_for_group_task_completion(g)
	print("%d partite da %.0f minuti in %.0f s" % [quante, MINUTI, (Time.get_ticks_msec() - t0) / 1000.0])
	var errori: Array = []
	var medie := {}
	for e: Dictionary in _esiti:
		for x in e.errori:
			errori.append("%s: %s" % [e.tipo, x])
		var m: Dictionary = medie.get_or_add(e.tipo, {"n": 0, "arrivi": 0, "visite": 0, "sole": 0, "prese": 0, "vuoto": 0.0, "carte": 0, "finte": 0})
		m.n += 1
		for k in ["arrivi", "visite", "sole", "prese", "carte", "finte"]:
			m[k] += e[k]
		m.vuoto = maxf(m.vuoto, e.vuoto)
	for k in medie:
		var m: Dictionary = medie[k]
		print("  %-9s in 20 minuti viene %.1f volte, visite %.1f; in tutto scene da sola %.1f, prese %.1f, carte %.1f, finte %.1f; vuoto più lungo %.0f s" % [k,
				m.arrivi * 20.0 / MINUTI / m.n, m.visite * 20.0 / MINUTI / m.n, float(m.sole) / m.n, float(m.prese) / m.n, float(m.carte) / m.n, float(m.finte) / m.n, m.vuoto])
	for i in mini(errori.size(), 8):
		print("    ", errori[i])
	check(errori.is_empty(), "nessuna scorrettezza in %d partite (%d)" % [quante, errori.size()])
	var vuoto := 0.0
	for k in medie:
		vuoto = maxf(vuoto, medie[k].vuoto)
	check(vuoto <= 180.0, "mai più di tre minuti senza un suo segno (%.0f s)" % vuoto)
	check(medie.attento.arrivi < medie.normale.arrivi and medie.normale.arrivi < medie.rumoroso.arrivi, "chi tace la vede venire meno di chi corre")
	check(float(medie.attento.sole) / medie.attento.n >= 1.5, "chi sta zitto vede almeno una o due scene da sola")
	check(float(medie.rumoroso.sole) / medie.rumoroso.n <= 1.0, "chi corre quasi mai")
	var uguali := true
	for s in 6:
		var intera := partita(tipi[s % 3], 900 + s, -1.0, 40.0)
		var tagliata := partita(tipi[s % 3], 900 + s, 700.0 + 211.3 * s, 40.0)
		if intera.traccia != tagliata.traccia:
			uguali = false
			for i in mini(intera.traccia.size(), tagliata.traccia.size()):
				if intera.traccia[i] != tagliata.traccia[i]:
					print("    seme %d: %s contro %s" % [900 + s, intera.traccia[i], tagliata.traccia[i]])
					break
	check(uguali, "salvata e ricaricata a metà continua uguale (6 partite)")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
