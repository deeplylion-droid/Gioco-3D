extends Node
## Autoload «Regista»: guarda come si gioca e decide quando la nave tace, quando sposta una sedia e quando non fa niente.
## Quasi sempre non fa niente: il valore predefinito è il silenzio.
##
## COSA USARE DALLE ALTRE SQUADRE
##   Regista.chiedi(&"lei")        posso? Prima di ogni cosa che spaventa e non è una regola (un'apparizione, uno
##                                 stinger, un bambino di sfuggita). Falso: non farla, richiedi più tardi. La regola di
##                                 lei (luce, canto, silenzio, uscita) e lo squalo non chiedono niente.
##   Regista.fatto(&"id", 2)       l'ho fatta adesso (forza 1-3): da qui conta la distanza dal prossimo spavento.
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
const AIUTI := [75.0, 150.0, 240.0, 360.0]
## Secondi senza spaventi dopo una ripartenza, e dopo una foto o un album chiuso.
const GRAZIA_MORTE := 45.0
const GRAZIA_LETTURA := 10.0
## Dopo un evento di forza 1, 2, 3 nessun altro per questi secondi.
const RESPIRO := [0.0, 20.0, 60.0, 90.0]
const CARTOLINA := 6.0

var attivo := true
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

var _zone: Array[ZonaRegista] = []
var _zona_da := 0.0
var _visti := {}             # id -> tempo dell'ultima volta
var _progressi := {}         # id -> tempo
var _cartoline := {}         # id della zona -> true
var _copione: StringName = &""
var _respiro := 0.0
var _silenzio := 0.0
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
	attivo = not Game.is_automated()
	azzera()
	GameState.player_died.connect(func(_c): copione(_copione, false))
	GameState.player_respawned.connect(_su_ripartenza)


## Nuova partita: seme nuovo, niente è ancora successo (lo chiama GameState.reset_progress).
func azzera() -> void:
	seme_partita = randi() & 0x7fffffff
	_visti.clear()
	_progressi.clear()
	_cartoline.clear()
	tempo = 0.0
	tensione = 0.0
	paura = 0.0
	noia = 0.0
	_ultimo = -1000.0
	_copione = &""
	_respiro = 0.0
	_silenzio = 0.0
	_ritrovato()
	_metti(Stato.QUIETE)


# --- Per le altre squadre -------------------------------------------------------------------

func chiedi(chi: StringName) -> bool:
	if not attivo:
		return true
	if not _si_gioca() or GameState.is_dying or legge():
		return false
	if stato == Stato.COPIONE:
		return chi == _copione
	if stato in [Stato.RESPIRO, Stato.SILENZIO] or (zona and zona.riposo):
		return false
	return chi == &"lei" or not lei_comanda()


func fatto(id: StringName, forza := 2) -> void:
	_visti[id] = tempo
	_ultimo = tempo
	noia = 0.0
	_respiro = maxf(_respiro, RESPIRO[clampi(forza, 0, 3)])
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
	for n in get_tree().get_nodes_in_group(&"punto_regista"):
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
	if _t >= 1.0 / LETTURE_AL_SECONDO:
		_leggi(_t)
		_t = 0.0


var _t := 0.0


func _si_gioca() -> bool:
	return GameState.player != null and is_instance_valid(GameState.player) and GameState.player.is_inside_tree() \
			and not GameState.is_restoring()


func _leggi(dt: float) -> void:
	var g := GameState.player
	_respiro = maxf(0.0, _respiro - dt)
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
	elif _respiro > 0.0 or (zona and zona.riposo):
		tensione_voluta = minf(tensione_voluta, 3.0)
	# (sale in circa 4 s, scende in circa 12)
	var meta := clampf(tensione_voluta + paura * 2.0, 0.0, 10.0)
	tensione = lerpf(tensione, meta, 1.0 - exp(-dt / (4.0 if meta > tensione else 12.0)))
	if stato != Stato.COPIONE:
		_metti(Stato.SILENZIO if _silenzio > 0.0 else (Stato.RESPIRO if _respiro > 0.0 else Stato.QUIETE))


func _smarrito(g: Player, dt: float) -> void:
	var c := Vector3i((g.global_position / GRIGLIA).floor())
	if not _celle.has(c):
		_celle[c] = true
		# (un posto nuovo non è un progresso, ma nemmeno girare in tondo)
		smarrimento = maxf(0.0, smarrimento - 6.0)
	if stato == Stato.COPIONE or lei_comanda() or legge():
		return
	smarrimento += dt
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
		stato_cambiato.emit(s)


## Foto, album e pausa fermano il gioco: riprendendo, 10 s senza spaventi. Chi mostra qualcosa da leggere senza mettere in
## pausa (la tessera) chiama questa quando ha finito.
func lettura_finita() -> void:
	_letto = GRAZIA_LETTURA


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_UNPAUSED:
		lettura_finita()


# --- Salvataggio ----------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {"seme": seme_partita, "tempo": tempo, "visti": _in_testo(_visti), "progressi": _in_testo(_progressi),
			"cartoline": _in_testo(_cartoline)}


## Dopo una morte quello che è successo resta successo (si uniscono le due memorie); da un salvataggio torna com'era.
func load_state(data: Dictionary) -> void:
	var stessa := int(data.get("seme", -1)) == seme_partita
	if not stessa:
		_visti.clear()
		_progressi.clear()
		_cartoline.clear()
		tempo = float(data.get("tempo", 0.0))
	seme_partita = int(data.get("seme", seme_partita))
	for coppia in [[_visti, "visti"], [_progressi, "progressi"], [_cartoline, "cartoline"]]:
		var d: Dictionary = data.get(coppia[1], {})
		for k in d:
			if not coppia[0].has(StringName(k)):
				coppia[0][StringName(k)] = d[k]


static func _in_testo(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = d[k]
	return out


func _su_ripartenza() -> void:
	_silenzio = 0.0
	_respiro = GRAZIA_MORTE
	_ritrovato()
	if stato != Stato.COPIONE:
		_metti(Stato.RESPIRO)
