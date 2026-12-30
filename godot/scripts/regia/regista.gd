extends Node
## Autoload «Regista»: guarda come si gioca e decide quando la nave tace, quando sposta una sedia e quando non fa niente.
## Quasi sempre non fa niente: il valore predefinito è il silenzio.
##
## COSA USARE DALLE ALTRE SQUADRE
##   Regista.chiedi(&"lei")        posso? Prima di ogni cosa che spaventa e non è una regola (un'apparizione, uno
##                                 stinger, un bambino di sfuggita). Falso: non farla, richiedi più tardi. La regola di
##                                 lei (luce, canto, silenzio, uscita) e lo squalo non chiedono niente.
##   Regista.fatto(&"id", 2)       l'ho fatta adesso (forza 1-3): da qui conta la distanza dal prossimo spavento.
##   Regista.chiedi_colpo(&"id")   un colpo grande (uno dei dieci): sì solo lontano dagli altri; se sì, è suo.
##   Regista.colpo_vicino(&"id", true)   fra poco tocca a un colpo: gli eventi piccoli si fanno da parte (40 s prima).
##   Regista.progresso(&"id")      il giocatore ha capito o fatto qualcosa (una valvola, un indizio, una porta): azzera lo
##                                 smarrimento. Chiamatelo spesso: senza, dopo 75 s arriva un aiuto non richiesto.
##   Regista.copione(&"id", true)  comincia una scena scritta: il Regista tace e nessun altro ottiene il permesso.
##   Regista.copione(&"id", false) finita. Si chiude da sola se il giocatore muore o cambia la scena.
##   Regista.prova(&"id")          porta il giocatore sul posto e fa partire l'evento (F9 e test).
##   Regista.tensione, .stato, .paura, .noia, .smarrimento, .zona     da leggere: musica, luce, tempesta, lei.
##   Regista.caso(&"id")           un generatore di numeri fissato dal seme della partita: stessa partita, stessi tiri.
##   Regista.visto(&"id")          è già successo in questa partita?
##   segnali: stato_cambiato, evento_partito, progresso_fatto, aiuto_chiesto, zona_cambiata
##
## Nei test e negli scatti (--script) è spento: chiedi() risponde sempre sì e da solo non parte niente. Un test che lo vuole
## fa Regista.attivo = true. Spento vale anche come ritorno al gioco della 0.6.1.

signal stato_cambiato(stato: Stato)
signal evento_partito(id: StringName, forza: int)
signal progresso_fatto(id: StringName)
## Il giocatore gira a vuoto: 1 la nave (75 s), 2 il turchese (150 s), 3 il bambino (240 s), 4 il gesto sull'HUD (360 s).
signal aiuto_chiesto(grado: int, zona: StringName)
signal zona_cambiata(zona: ZonaRegista)

## QUIETE niente; ATTESA la nave tace e qualcosa si prepara; COLPO e FINTA; RESPIRO dopo, almeno 90 s in cui non
## succede niente; SILENZIO voluto (una cartolina); COPIONE comanda una scena scritta.
enum Stato { QUIETE, ATTESA, COLPO, FINTA, RESPIRO, SILENZIO, COPIONE }

const LETTURE_AL_SECONDO := 10.0
const GRIGLIA := 2.0
const CURVA := "res://assets/regia/curva.json"
const EVENTI := "res://assets/regia/eventi.json"
## Gli eventi visti nelle partite di prima: la seconda partita preferisce gli altri.
## Le regie delle scene che esistono: si aggiungono da sole quando la scena si apre.
const REGIE := {"res://scenes/sala_principale.tscn": "res://scripts/regia/regia_atto_uno.gd"}
## Le zone che entrano dopo, a pezzi: la loro scena -> la funzione di RegiaZone coi loro eventi.
const ZONE := {"res://scenes/risalita/fiume.tscn": &"fiume", "res://scenes/risalita/infermeria.tscn": &"infermeria",
	"res://scenes/risalita/stanza_pozze.tscn": &"pozze", "res://scenes/sala/torre/sala_torre.tscn": &"torre",
	"res://scenes/sala/sottomarino/sala_sottomarino.tscn": &"tunnel", "res://scenes/rapide/rapide.tscn": &"rapide"}
## (caricata e non nominata: questo è un autoload, e RegiaZone si porta dietro tutti i colpi delle zone)
const REGIA_ZONE := "res://scripts/regia/regia_zone.gd"
var _regia_zone: GDScript
const VISTI_PRIMA := "user://regia_visti.json"
## Quanto si abbassano pioggia, vento e mare nell'attesa e nel respiro (dB).
const FONDI := {Stato.ATTESA: -6.0, Stato.COLPO: -6.0, Stato.FINTA: -6.0, Stato.RESPIRO: -3.0}
const AIUTI := [75.0, 150.0, 240.0, 360.0]
## Secondi senza spaventi dopo una foto, un album o una pausa.
const GRAZIA_LETTURA := 10.0
const CARTOLINA := 6.0

var attivo := true:
	set(v):
		attivo = v
		if is_node_ready():
			_nave()
## Gli aiuti a chi si perde (spenti nel modo «Da solo»).
var aiuti := true
var stato := Stato.QUIETE
## La tensione adesso, da 0 a 10: quella voluta dalla zona, più la paura di chi gioca. Cambia piano.
var tensione := 0.0
var tensione_voluta := 0.0
## Quanto si sta spaventando da solo (0-1, si dimezza in 25 s), quanto si annoia (0-1), da quanti secondi gira a vuoto.
var paura := 0.0
var noia := 0.0
var smarrimento := 0.0
var zona: ZonaRegista = null
var seme_partita := 0
## I secondi giocati dal Regista in questa partita (fermi in pausa, nella morte, nei caricamenti).
var tempo := 0.0
var mente: MenteRegista
## I cerotti messi senza averti preso (Cerotti.regala).
var cerotti_regalati := 0
## La curva e il catalogo (assets/regia/*.json).
var curva: Dictionary = {}
var catalogo: Dictionary = {}

var _zone: Array[ZonaRegista] = []
var _zona_da := 0.0
var _visti := {}             # id -> tempo dell'ultima volta
var _progressi := {}         # id -> tempo
var _cartoline := {}         # id della zona -> true
var _copione: StringName = &""
var _silenzio := 0.0
var _colpi_vicini := {}
var _punti_t := 0.0
## I PuntoRegista del livello (si iscrivono da sé: niente ricerche nei gruppi mentre si gioca).
var _punti: Array[Node] = []
var _pronti: Array[StringName] = []
var _visti_prima := {}
var _ultimo := -1000.0       # il tempo dell'ultimo evento
var _celle := {}
var _aiuto := 0
var _letto := 0.0
var _yaw := 0.0
var _girato := 0.0           # gradi girati di seguito dalla stessa parte
var _girato_t := 0.0
var _fermo_t := 0.0
var _corre_t := 0.0


func _ready() -> void:
	add_to_group(&"persist")
	var c = JSON.parse_string(FileAccess.get_file_as_string(CURVA))
	curva = c if c is Dictionary else {}
	var e = JSON.parse_string(FileAccess.get_file_as_string(EVENTI))
	for id in (e as Dictionary).get("eventi", {}):
		catalogo[StringName(id)] = e["eventi"][id]
	attivo = not Game.is_automated()
	add_child(AiutiStrada.new())
	get_tree().node_added.connect(_su_nodo)
	azzera()
	GameState.player_died.connect(func(_c): copione(_copione, false))
	GameState.player_respawned.connect(_su_ripartenza)


## Nuova partita: seme nuovo, niente è ancora successo (lo chiama GameState.reset_progress).
func azzera() -> void:
	seme_partita = randi() & 0x7fffffff
	_visti.clear()
	_progressi.clear()
	_cartoline.clear()
	_meraviglie.clear()
	tempo = 0.0
	cerotti_regalati = 0
	tensione = 0.0
	paura = 0.0
	noia = 0.0
	_ultimo = -1000.0
	_copione = &""
	_silenzio = 0.0
	_colpi_vicini.clear()
	_visti_prima = _leggi_visti_prima()
	_nuova_mente()
	_ritrovato()
	_metti(Stato.QUIETE)


func _nuova_mente() -> void:
	mente = MenteRegista.new(curva.get("tempi", {}), catalogo, seme_partita)
	mente.visti_prima = _visti_prima


# --- Per le altre squadre -------------------------------------------------------------------

func chiedi(chi: StringName) -> bool:
	if not attivo:
		return true
	if not _si_gioca() or GameState.is_dying or legge():
		return false
	if stato == Stato.COPIONE:
		return chi == _copione
	if stato in [Stato.COLPO, Stato.FINTA, Stato.RESPIRO, Stato.SILENZIO] or (zona and zona.riposo):
		return false
	return chi == &"lei" or not lei_comanda()


func fatto(id: StringName, forza := 2) -> void:
	_segna(id, forza)
	mente.successo(id, forza)
	_metti(Stato.RESPIRO)


## Un colpo grande chiede di partire. Sì: è già segnato come successo, e per 90 s dopo non succede altro. Se risponde no
## si salta e basta: il momento è passato. Spento il Regista risponde sì.
func chiedi_colpo(id: StringName) -> bool:
	colpo_vicino(id, false)
	if not attivo:
		return true
	if not _si_gioca() or GameState.is_dying or legge() or stato in [Stato.COPIONE, Stato.SILENZIO] or lei_comanda() \
			or _visti.has(id) or not mente.puo_colpire():
		return false
	_segna(id, 3)
	mente.colpito(id)
	_metti(Stato.COLPO)
	_ascolta_fra(DOPO_UN_COLPO.x)
	return true


## Una meraviglia chiede di partire (la grande onda, l'ombra sulla cupola, il ricordo dell'acqua): una volta per partita, mai con lei
## vicina, mai a meno di tre minuti da un'altra. Sì: è già segnata e salvata. Se dice no si può richiedere più tardi. L'ordine è in
## docs/visione/scaletta_080.md. Spento il Regista risponde no: nei test non parte niente da solo.
const FRA_MERAVIGLIE := 180.0
var _meraviglie := {}


func chiedi_meraviglia(id: StringName) -> bool:
	if not attivo or _visti.has(id) or not _si_gioca() or GameState.is_dying or legge() or lei_comanda() \
			or stato in [Stato.COPIONE, Stato.COLPO, Stato.FINTA, Stato.SILENZIO] or not _colpi_vicini.is_empty():
		return false
	for m in _meraviglie:
		if tempo - float(_meraviglie[m]) < FRA_MERAVIGLIE:
			return false
	_meraviglie[id] = tempo
	fatto(id, 3)
	return true


## Chi mostra una meraviglia scritta, che parte comunque (la traversata), la segna: le altre stanno lontane.
func meraviglia(id: StringName) -> void:
	_meraviglie[id] = tempo


## Secondi dall'ultimo evento, colpo o meraviglia.
func da_un_evento() -> float:
	return tempo - _ultimo


## Dopo un colpo la nave si abbassa e resta il tuo respiro. Non è il silenzio vero: quello vuol dire che lei esce adesso.
const DOPO_UN_COLPO := Vector2(8.0, 20.0)      # da quando parte (s), per quanto


func _ascolta_fra(secondi: float) -> void:
	await get_tree().create_timer(secondi, false).timeout
	Audio.quadro(&"ascolto", 1.5)
	await get_tree().create_timer(DOPO_UN_COLPO.y, false).timeout
	Audio.quadro(&"ascolto", 3.0, false)


func colpo_vicino(id: StringName, acceso: bool) -> void:
	if acceso and not _visti.has(id):
		_colpi_vicini[id] = tempo
	else:
		_colpi_vicini.erase(id)


func _segna(id: StringName, forza: int) -> void:
	_visti[id] = tempo
	_ultimo = tempo
	_diario_ultimo = String(id)
	noia = 0.0
	_scrivi_visti_prima(id)
	evento_partito.emit(id, forza)


func visto(id: StringName) -> bool:
	return _visti.has(id)


func progresso(id: StringName) -> void:
	_progressi[id] = tempo
	_ritrovato()
	progresso_fatto.emit(id)


func copione(id: StringName, acceso: bool) -> void:
	if acceso:
		_copione = id
		_metti(Stato.COPIONE)
	elif id == _copione and id != &"":
		_copione = &""
		_metti(Stato.QUIETE)


func caso(id: StringName) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%s" % [seme_partita, id])
	return r


## Porta il giocatore dove l'evento si vede e lo fa partire, senza chiedere il permesso a nessuno. Falso se nel livello
## caricato non c'è.
func prova(id: StringName) -> bool:
	var g := GameState.player
	for n in get_tree().get_nodes_in_group(&"colpo"):
		var c := n as Colpo
		if c and c.id == id and g and is_instance_valid(g):
			c.saltato = false
			c.scena_di_prova(g)
			await get_tree().physics_frame
			await get_tree().process_frame
			c.prova()
			return true
	for n in _punti:
		var p := n as PuntoRegista
		if p == null or p.evento != id:
			continue
		if g and is_instance_valid(g):
			var da := p.get_node_or_null(p.da_dove) as Node3D if not p.da_dove.is_empty() else null
			var piedi := da.global_position if da else p.global_position - p.global_basis.z.normalized() * 4.0
			if da == null:
				# (sul pavimento, se il punto è più in alto)
				var q := PhysicsRayQueryParameters3D.create(piedi + Vector3.UP * 0.5, piedi + Vector3.DOWN * 4.0, Layers.WORLD)
				var urto := p.get_world_3d().direct_space_state.intersect_ray(q)
				if not urto.is_empty():
					piedi = urto.position
			g.teleport(piedi)
			# (una posa cambia solo fuori vista: per provarla si danno le spalle al punto)
			g.look_at_point(p.global_position if p.posa_alternativa() == null else piedi * 2.0 - p.global_position)
			await get_tree().physics_frame
			await get_tree().process_frame
		var ok := p.parti()
		if ok:
			fatto(id, p.forza)
		return ok
	return false


## Dal banco degli spaventi (F9 nel titolo): si parte da una partenza, e appena in piedi si prova [param id].
func prova_fra_poco(id: StringName) -> void:
	colpi_in_prova = true
	_da_provare = id
	diario = true


var _da_provare: StringName = &""
## I colpi non ancora provati dal vivo (l'occhio nella lente): nella partita normale non ci sono.
## Li accende solo il banco degli spaventi (F9) e il loro test; va deciso prima di aprire il livello.
var colpi_in_prova := false
var _banco: Node = null
## Scrive [constant DIARIO] ogni mezzo secondo: tempo, zona, stato, tensione voluta e vera, paura, noia, smarrimento, evento.
var diario := false
const DIARIO := "user://regia_diario.csv"
var _diario_t := 0.0
var _diario_ultimo := ""


func _scrivi_diario(dt: float) -> void:
	_diario_t += dt
	if _diario_t < 0.5:
		return
	_diario_t = 0.0
	var nuovo := not FileAccess.file_exists(DIARIO) or tempo < 1.0
	var f := FileAccess.open(DIARIO, FileAccess.WRITE if nuovo else FileAccess.READ_WRITE)
	if f == null:
		return
	if nuovo:
		f.store_line("tempo,zona,stato,voluta,tensione,paura,noia,smarrimento,evento")
	f.seek_end()
	f.store_line("%.1f,%s,%s,%.1f,%.2f,%.2f,%.2f,%d,%s" % [tempo, zona.id if zona else &"", Stato.keys()[stato], tensione_voluta, tensione,
			paura, noia, int(smarrimento), _diario_ultimo])
	_diario_ultimo = ""


## Lei è fuori o sta arrivando dall'acqua: comanda la sua regola, tutti gli altri tacciono.
func lei_comanda() -> bool:
	var a := AcquaDiLei.chi_la_usa()
	if a != null and not (a.fase in [AcquaDiLei.Fase.LONTANA, AcquaDiLei.Fase.CALMA]):
		return true
	for n in get_tree().get_nodes_in_group(AcquaDiLei.LEI_IN_SCENA):
		if n is Node3D and (n as Node3D).is_visible_in_tree():
			return true
	return false


## Sta guardando una foto o un foglio, o ha appena finito: zona franca.
func legge() -> bool:
	return _letto > 0.0 or get_tree().paused


# --- Zone -----------------------------------------------------------------------------------

func entra_in_zona(z: ZonaRegista) -> void:
	if not z in _zone:
		_zone.append(z)
	_scegli_zona()


func esce_da_zona(z: ZonaRegista) -> void:
	_zone.erase(z)
	if z == zona:
		_scegli_zona()


func _scegli_zona() -> void:
	var piu: ZonaRegista = null
	for z in _zone:
		if is_instance_valid(z) and (piu == null or z.volume() < piu.volume()):
			piu = z
	if piu == zona:
		return
	zona = piu
	_zona_da = tempo
	if zona and zona.cartolina and attivo and not _cartoline.has(zona.id):
		_cartoline[zona.id] = true
		silenzio(CARTOLINA)
	zona_cambiata.emit(zona)


## Un silenzio voluto: la nave tace, e finché dura nessuno ottiene il permesso.
func silenzio(secondi: float) -> void:
	_silenzio = maxf(_silenzio, secondi)
	Audio.silenzio(secondi)
	if stato != Stato.COPIONE:
		_metti(Stato.SILENZIO)


# --- Il passo -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _si_gioca() or GameState.is_dying:
		return
	tempo += delta
	_letto = maxf(0.0, _letto - delta)
	_t += delta
	if diario:
		_scrivi_diario(delta)
	if _da_provare != &"":
		_banco = BancoSpaventi.InGioco.new()
		_banco.set(&"id", _da_provare)
		_da_provare = &""
		GameState.player.get_parent().add_child(_banco)
	if _t >= 1.0 / LETTURE_AL_SECONDO:
		_leggi(_t)
		_t = 0.0


var _t := 0.0


func _si_gioca() -> bool:
	return GameState.player != null and is_instance_valid(GameState.player) and GameState.player.is_inside_tree() \
			and not GameState.is_restoring()


func _leggi(dt: float) -> void:
	var g := GameState.player
	_silenzio = maxf(0.0, _silenzio - dt)
	paura *= pow(0.5, dt / 25.0)
	var passo := absf(rad_to_deg(angle_difference(_yaw, g.yaw)))
	_yaw = g.yaw
	# voltarsi di colpo: 130 gradi in 0,7 s
	_girato_t += dt
	_girato += passo
	if passo < 2.0 or _girato_t > 0.7:
		_girato = passo
		_girato_t = 0.0
	elif _girato >= 130.0:
		paura += 0.25
		_girato = 0.0
		_girato_t = 0.0
	var v := Vector2(g.velocity.x, g.velocity.z)
	var avanti := g.get_aim_direction()
	if v.length() > 0.8 and v.normalized().dot(Vector2(avanti.x, avanti.z).normalized()) < -0.6:
		paura += 0.15 * dt
	if v.length() < 0.2:
		if _corre_t > 1.0 and tempo - _ultimo < 4.0:
			paura += 0.2       # si è bloccato dopo un evento
		_corre_t = 0.0
		_fermo_t += dt
	else:
		_fermo_t = 0.0
		_corre_t += dt
	paura = clampf(paura, 0.0, 1.0)
	noia = clampf((tempo - _ultimo - 60.0) / 120.0, 0.0, 1.0) * (1.0 - paura)
	_smarrito(g, dt)
	tensione_voluta = zona.voluta(tempo - _zona_da) if zona else 3.0
	if lei_comanda():
		tensione_voluta = maxf(tensione_voluta, 8.0)
	elif zona and zona.riposo:
		tensione_voluta = minf(tensione_voluta, 3.0)
	for id in _colpi_vicini.keys():
		if tempo - float(_colpi_vicini[id]) > 120.0:
			_colpi_vicini.erase(id)        # chi l'aveva annunciato se n'è dimenticato
	_punti_t += dt
	if _punti_t >= 0.5:
		_pronti = _cerca_pronti(_punti_t) if attivo and mente.stato != MenteRegista.Stato.RESPIRO else ([] as Array[StringName])
		_punti_t = 0.0
	var ordini := mente.passo(dt, {"zona": zona.id if zona else &"", "voluta": tensione_voluta,
			"blocco": not attivo or stato in [Stato.COPIONE, Stato.SILENZIO] or lei_comanda() or legge(),
			"riposo": zona != null and zona.riposo, "paura": paura, "noia": noia, "colpo_vicino": not _colpi_vicini.is_empty(),
			"pronti": _pronti})
	tensione = mente.tensione
	for o in ordini:
		if o["cosa"] == &"evento":
			_fai_partire(o["id"])
	if stato != Stato.COPIONE:
		_metti(Stato.SILENZIO if _silenzio > 0.0 else _stato_della_mente())


func _stato_della_mente() -> Stato:
	match mente.stato:
		MenteRegista.Stato.ATTESA:
			return Stato.ATTESA
		MenteRegista.Stato.RESPIRO:
			# (un colpo resta COLPO nei primi secondi: la musica e la luce lo leggono)
			return Stato.COLPO if stato == Stato.COLPO and tempo - _ultimo < 6.0 else Stato.RESPIRO
	return Stato.QUIETE


## Gli eventi che adesso potrebbero partire: solo quelli vicini, con le loro condizioni.
func _cerca_pronti(dt: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for n in _punti:
		var p := n as PuntoRegista
		if p == null or p.evento == &"":
			continue
		if not catalogo.has(p.evento):
			catalogo[p.evento] = {"famiglia": String(p.famiglia), "forza": p.forza, "zona": "", "attivo": true}
		if zona and not zona.famiglie.is_empty() and not StringName(catalogo[p.evento]["famiglia"]) in zona.famiglie:
			continue
		if p.pronto(dt):
			out.append(p.evento)
	return out


func _fai_partire(id: StringName) -> void:
	for n in _punti:
		var p := n as PuntoRegista
		if p and p.evento == id and p.pronto(0.0) and p.parti():
			_segna(id, int(catalogo[id].get("forza", 2)))
			mente.successo(id)
			return


func _smarrito(g: Player, dt: float) -> void:
	var c := Vector3i((g.global_position / GRIGLIA).floor())
	if not _celle.has(c):
		_celle[c] = true
		# (un posto nuovo non è un progresso, ma nemmeno girare in tondo)
		smarrimento = maxf(0.0, smarrimento - 6.0)
	if stato == Stato.COPIONE or lei_comanda() or legge():
		return
	# (chi aspira o spruzza sta lavorando, non è perso)
	var zaino := g.water_pack
	smarrimento += dt * (0.25 if zaino and (zaino.is_sucking or zaino.is_spraying) else 1.0)
	if attivo and aiuti and _aiuto < AIUTI.size() and smarrimento >= AIUTI[_aiuto]:
		_aiuto += 1
		aiuto_chiesto.emit(_aiuto, zona.id if zona else &"")


func _ritrovato() -> void:
	smarrimento = 0.0
	_aiuto = 0
	_celle.clear()


func _metti(s: Stato) -> void:
	if s != stato:
		stato = s
		_nave()
		stato_cambiato.emit(s)


## La nave scricchiola solo in quiete e nelle scene scritte. In attesa tace, e dopo uno spavento non si muove niente.
func _nave() -> void:
	Audio.nave(not attivo or stato in [Stato.QUIETE, Stato.COPIONE], float(FONDI.get(stato, 0.0)) if attivo else 0.0)


# --- Quello che si attacca da solo -----------------------------------------------------------

## Il silenzio vero prima che lei esca (AcquaDiLei) e prima che carichi nel tunnel: si ascolta il loro segnale, così chi
## fa una vasca nuova non deve ricordarsi niente. Vale anche col Regista spento: è una regola, non uno spavento.
func _su_nodo(n: Node) -> void:
	if n.scene_file_path in REGIE and n.get_parent() == get_tree().root:
		# (pronta prima che GameState renda lo stato agli oggetti: anche le pose alternative lo riprendono)
		# (dalla schermata di caricamento la sala entra un ramo per volta: la regia cerca gli oggetti, e viene dopo tutti, CodaSala)
		n.ready.connect(func(): CodaSala.fai(n, func():
			var regia := (load(REGIE[n.scene_file_path]) as GDScript).new() as Node
			regia.name = "Regia"
			n.add_child(regia)
			# (dietro la schermata di caricamento, non quando entra la prima zona)
			_regia_zone = load(REGIA_ZONE)), CONNECT_ONE_SHOT)
	if n.scene_file_path in ZONE:
		n.ready.connect(func():
			if _regia_zone == null:
				_regia_zone = load(REGIA_ZONE)
			var z := _regia_zone.new() as Node
			z.name = "RegiaZone"
			z.set(&"zona", ZONE[n.scene_file_path])
			n.add_child(z), CONNECT_ONE_SHOT)
	if n is Corpo:
		var c := n as Corpo
		c.ready.connect(func(): Cerotti.su_corpo(c), CONNECT_ONE_SHOT)
	elif n is AcquaDiLei:
		var a := n as AcquaDiLei
		if not a.fase_cambiata.is_connected(_su_fase_di_lei):
			a.fase_cambiata.connect(_su_fase_di_lei.bind(a))
	elif n.has_signal(&"lei_carica"):
		# (il tunnel, SalaSottomarino: riconosciuto dal segnale, che nominarlo da un autoload vuol dire compilarlo all'accensione)
		if not n.is_connected(&"lei_carica", Audio.silenzio):
			n.connect(&"lei_carica", Audio.silenzio.bind(0.5))


func _su_fase_di_lei(f: AcquaDiLei.Fase, a: AcquaDiLei) -> void:
	# dall'arrivo della luce la nave non fa più un rumore (un colpo a caso rovinava l'avviso), poi mezzo secondo di niente
	if f in [AcquaDiLei.Fase.ARRIVA, AcquaDiLei.Fase.SPEGNE]:
		Audio.nave(false)
	elif f == AcquaDiLei.Fase.SILENZIO:
		Audio.silenzio(a.silenzio)
	elif f in [AcquaDiLei.Fase.CALMA, AcquaDiLei.Fase.LONTANA]:
		_nave()


# --- Partite di prima -------------------------------------------------------------------------

func _leggi_visti_prima() -> Dictionary:
	if Game.is_automated() or not FileAccess.file_exists(VISTI_PRIMA):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(VISTI_PRIMA))
	var out := {}
	if d is Array:
		for id in d:
			out[StringName(id)] = true
	return out


func _scrivi_visti_prima(id: StringName) -> void:
	if Game.is_automated() or _visti_prima.has(id):
		return
	# (il file si allunga subito, ma la scelta di questa partita guarda solo le partite prima)
	var tutti := _leggi_visti_prima()
	tutti[id] = true
	var f := FileAccess.open(VISTI_PRIMA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(tutti.keys().map(func(k): return String(k))))


## Foto, album e pausa fermano il gioco: riprendendo, 10 s senza spaventi. Chi mostra qualcosa da leggere senza mettere in
## pausa (la tessera) chiama questa quando ha finito.
func lettura_finita() -> void:
	_letto = GRAZIA_LETTURA


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_UNPAUSED:
		lettura_finita()


# --- Salvataggio ----------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {"seme": seme_partita, "tempo": tempo, "cerotti": cerotti_regalati, "mente": mente.save_state(), "visti": _in_testo(_visti), "meraviglie": _in_testo(_meraviglie), "progressi": _in_testo(_progressi),
			"cartoline": _in_testo(_cartoline)}


## Dopo una morte quello che è successo resta successo (si uniscono le due memorie); da un salvataggio torna com'era.
func load_state(data: Dictionary) -> void:
	var stessa := int(data.get("seme", -1)) == seme_partita
	if not stessa:
		_visti.clear()
		_progressi.clear()
		_cartoline.clear()
		_meraviglie.clear()
		tempo = float(data.get("tempo", 0.0))
		seme_partita = int(data.get("seme", seme_partita))
		_nuova_mente()
		mente.load_state(data.get("mente", {}))
		_ultimo = tempo
	cerotti_regalati = maxi(int(data.get("cerotti", 0)), cerotti_regalati if stessa else 0)
	for coppia in [[_visti, "visti"], [_progressi, "progressi"], [_cartoline, "cartoline"], [_meraviglie, "meraviglie"]]:
		var d: Dictionary = data.get(coppia[1], {})
		for k in d:
			if not coppia[0].has(StringName(k)):
				coppia[0][StringName(k)] = d[k]
	for id in _visti:
		mente.visti[id] = maxi(1, int(mente.visti.get(id, 0)))


static func _in_testo(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = d[k]
	return out


func _su_ripartenza() -> void:
	_silenzio = 0.0
	_colpi_vicini.clear()
	mente.grazia()
	_ritrovato()
	if stato != Stato.COPIONE:
		_metti(Stato.RESPIRO)
