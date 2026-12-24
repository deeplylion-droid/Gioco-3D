class_name EnigmaAcquari
extends Node3D
## L'enigma degli acquari nella sala principale (GDD, "L'enigma degli acquari", 18 ottobre).
## Tre acquari: uno giallo pieno, uno blu pieno e uno vuoto per il miscuglio. Con lo zaino aspiri
## dai due colorati e versi nel vuoto: l'acqua si mescola per litri (WaterMix) e si vede cambiare
## mentre lo riempi. Pieno con giallo e blu circa 2 a 1 (due zainate di giallo e una di blu) diventa
## verde e il portone della torre si apre ([member portone], PortoneTorre con SOLO_ENIGMA). Pieno
## con il colore sbagliato diventa torbido: la valvola rossa sotto, colpita col getto, lo svuota col
## gorgo e riempie di nuovo i due colorati. I colorati non si esauriscono (WaterTank.min_fill). Finché è torbido la
## valvola gocciola (l'indizio).
## Le forme sui colori (build 0.6.0, opzione «Forme sui colori», FormeColori): il sole e la goccia sulla base dei due
## acquari colorati e sui secchielli del foglio dei bambini, la foglia sulla vasca verde del foglio; deciso il
## miscuglio, sulla base bassa la foglia se è verde o il triangolo se è torbido ([method _forme]).
## I momenti:
## - al primo passaggio nella sala gli acquari ci sono ma vuoti, coi vetri impolverati, e le lampade del
##   portone sono spente (richiesta dell'utente del 21 ottobre);
## - rientrando dal magazzino (tappa 7, la [member serranda] si è aperta) sono pieni ([signal comparso])
##   e le lampade si accendono;
## - funzionano solo dopo la tappa 8 ([member tappa8] FINITA), quando lei se n'è andata.
## Lo stato si salva con i checkpoint; i livelli e i colori li salvano gli acquari stessi.
## I nodi figli hanno nomi fissi (vedi scenes/sala/LEGGIMI_enigma_acquari.md): i modelli veri li mette
## dentro enigma-ambiente, senza cambiarne i nomi.

signal comparso
signal risolto
signal sbagliato
signal gorgo_iniziato
signal ripristinato

enum Stato { APERTO, TORBIDO, GORGO, RISOLTO }

const BAMBINO_CUBO := preload("res://scenes/creature/bambino_cubo.tscn")
const PASTELLO := preload("res://assets/storia_disegni/pastello.glb")
## Il bambino col cubo sta a tanti metri dal vetro, sotto il disegno (mascotte: 52-62 gradi in su col cubo in testa).
const BAMBINO_DAL_VETRO := 1.2

## Il portone della sala della torre: lo apre solo l'enigma.
@export var portone: Node
## La tappa 8 (LeiSbuca): gli acquari funzionano solo quando è FINITA.
@export var tappa8: Node
## La serranda del magazzino (tappa 7): quando è aperta sei rientrato nella sala e gli acquari ci sono.
@export var serranda: Node

@export_group("Regole")
## Parte di giallo sul totale di giallo e blu che fa il verde (2 a 1).
@export var giallo_giusto := 2.0 / 3.0
## Quanto si può sbagliare la parte di giallo: 0,08 vuol dire da 0,59 a 0,75 (3 a 1 è già torbido,
## 1 a 1 pure; due zainate e una un po' meno piene vanno bene).
@export var tolleranza := 0.08
## Quanta acqua chiara (quella che avevi già nello zaino) può esserci nel miscuglio.
@export var chiara_massima := 0.25
## Litri che servono sulla valvola per farla girare.
@export var litri_valvola := 0.6

@export_group("Tempi")
## Secondi del gorgo che svuota l'acquario del miscuglio.
@export var durata_gorgo := 4.0
## Secondi in cui i due acquari colorati tornano pieni (insieme al gorgo).
@export var durata_ricarica := 4.0

var stato := Stato.APERTO
var comparsi := false
## Il bambino col cubo che guarda in su il disegno sul vetro dell'acquario giallo (build 0.5.0, «La storia»: l'aiuto del
## bambino con la scatola, l'apparizione agli acquari del GDD). Vedi [method _bambino_col_cubo].
var bambino_disegno: BambinoSfuggita
var attivi := false

var _giallo: WaterTank
var _blu: WaterTank
var _misto: WaterTank
var _valvola_presa := 0.0
var _parti_giallo := 0.0
## Le gocce della valvola (scelta dell'utente del 23 ottobre: "la valvola falla gocciolare"): col miscuglio torbido
## dalla bocca della flangia aperta, verso lo scarico, cade una goccia ogni tanto, col suo suono. È l'indizio che la
## valvola va girata (col getto). All'inizio, limpido, nel gorgo e risolto, niente gocce.
var _gocce: WaterDripEmitter
## Le forme del risultato del miscuglio (verde e torbido), sulla base bassa.
var _forma_verde: Decal
var _forma_torbida: Decal

## Le forme sui colori sulla base dei due acquari alti: verso il miscuglio, di [constant FORMA_ANGOLO] gradi dal davanti,
## a [constant FORMA_ALTEZZA] m da terra, larghe [constant FORMA_MISURA] (fra la maniglia davanti, fino a 1,05 m, e la
## nervatura a 30 gradi; la base lì ha raggio [constant FORMA_RAGGIO]: misure del 17 dicembre sul modello vero).
const FORMA_ANGOLO := 17.0
const FORMA_ALTEZZA := 1.22
const FORMA_RAGGIO := 1.095
const FORMA_MISURA := 0.32
## La forma del miscuglio sulla base bassa, verso la scala della pedana (a est, dove sali a versare): il punto della
## superficie e la sua normale, nel sistema dell'acquario del miscuglio (misurati sul modello vero), larga 35 cm.
const FORMA_MISTO := Vector3(1.547, -0.38, 0.625)
const FORMA_MISTO_FUORI := Vector3(0.89, 0.0, 0.456)
## Nel foglio dei bambini (uv della texture disegno_bambini.jpg): i tre secchielli, giallo, giallo e blu, e la vasca
## verde; la forma sta sopra ognuno (accanto non c'è posto: fra i secchielli i più, sotto la freccia). Tutte nella
## versione netta, col bordo bianco pieno come nel cartello delle pozze (anche la foglia, 16 cm: col bordo sottile, sul
## verde della vasca, era un contorno chiaro troppo tenue; ritocco del coordinatore del 17 dicembre).
const FORME_FOGLIO := [
	[Vector2(0.175, 0.185), "giallo", 0.08],
	[Vector2(0.526, 0.185), "giallo", 0.08],
	[Vector2(0.857, 0.185), "blu", 0.08],
	[Vector2(0.446, 0.71), "verde", 0.16],
]


func _ready() -> void:
	add_to_group(&"persist")
	_giallo = $AcquarioGiallo as WaterTank
	_blu = $AcquarioBlu as WaterTank
	_misto = $AcquarioMisto as WaterTank
	_misto.suckable = false
	_giallo.accepts_water = false
	_blu.accepts_water = false
	var bersaglio := get_node_or_null(^"Valvola/Bersaglio") as WaterHitbox
	if bersaglio:
		bersaglio.water_hit.connect(_on_valvola)
		_bersaglio_valvola = bersaglio
		var risposta := RispostaBersaglio.new()
		risposta.corpo = get_node_or_null(^"Valvola/Modello") as Node3D
		risposta.suono_scatto = &""
		bersaglio.add_child(risposta)
	var modello := get_node_or_null(^"Valvola/Modello") as Node3D
	if modello:
		_gocce = WaterDripEmitter.new()
		_gocce.name = "GocceValvola"
		# sotto il labbro basso del foro, 1 cm fuori dalla faccia della flangia (nel modello la faccia è a x -0,55 e il
		# foro, largo 13,8 cm di raggio, ha il centro a y -0,241): cadono a terra fra la flangia e la griglia dello scarico
		_gocce.position = modello.transform * Vector3(-0.561, -0.388, 0.0)
		_gocce.interval_min = 0.5
		_gocce.interval_max = 1.8
		_gocce.jitter = 0.004
		_gocce.visible = false
		_gocce.process_mode = Node.PROCESS_MODE_DISABLED
		_gocce.drop_size = Vector2(0.016, 0.055)
		modello.get_parent().add_child(_gocce)
		# al buio del ritorno, con le luci bianche al 40%, sotto la bocca non arriva luce e le gocce dell'addon (fatte quasi
		# solo dello sfondo rifratto) non si vedevano: qui hanno un poco di luce propria, anche gli schizzi
		var mat := WaterParticles.droplet_material().duplicate() as ShaderMaterial
		mat.set_shader_parameter(&"bagliore", 0.5)
		mat.set_shader_parameter(&"opacity", 0.9)
		for c in _gocce.get_children():
			if c is GeometryInstance3D:
				(c as GeometryInstance3D).material_override = mat
	for l in find_children("*", "Light3D", true, false):
		# Le lampade del portone si accendono al buio: il blackout non le deve spegnere.
		l.set_meta(&"risveglio_ignora", true)
	_forme()
	_mostra(false)
	_aggiorna()
	# la Polaroid 14 (la prima notte dopo il naufragio, la statua che si accende, proposta del 25 ottobre notte): per terra
	# davanti all'acquario giallo, sotto il disegno a pastello dei bambini, come se l'avessero lasciata lì con lui
	PolaroidPhoto.metti(self, 14, Vector3(17.25, 0.03, -20.5), -25.0)
	_bambino_col_cubo()


## Le forme sui colori (vedi in cima). Sulla base degli acquari alti e nel foglio ci sono sempre (con l'opzione accesa);
## quelle del miscuglio solo col risultato deciso ([method _aggiorna]).
func _forme() -> void:
	for v in [[_giallo, "giallo", -FORMA_ANGOLO], [_blu, "blu", FORMA_ANGOLO]]:
		var t := v[0] as Node3D
		if t == null:
			continue
		var a := deg_to_rad(v[2] as float)
		var fuori := Vector3(sin(a), 0.0, cos(a))
		var p := fuori * FORMA_RAGGIO + Vector3(0.0, FORMA_ALTEZZA - t.position.y, 0.0)
		FormeColori.metti(t, Transform3D(FormeColori.girata(fuori), p), v[1], FORMA_MISURA, 0.08)
	if _misto:
		var xf := Transform3D(FormeColori.girata(FORMA_MISTO_FUORI), FORMA_MISTO)
		_forma_verde = FormeColori.metti(_misto, xf, "verde", 0.35, 0.08)
		_forma_torbida = FormeColori.metti(_misto, xf, "torbida", 0.35, 0.08)
		FormeColori.mostra(_forma_verde, false)
		FormeColori.mostra(_forma_torbida, false)
	var dis := get_node_or_null(^"Disegno/Modello") as MeshInstance3D
	if dis:
		for f in FORME_FOGLIO:
			FormeColori.metti_su_uv(dis, f[0], f[1], f[2], 0.04, true)


## Il bambino col cubo davanti al disegno (build 0.5.0, GDD «l'apparizione agli acquari», posa di mascotte: Bambino in
## DISEGNA con guarda_il_disegno). In piedi a 1,2 m dal vetro del cilindro giallo, sotto il disegno (2,45-3,35 m),
## girato verso il vetro, col pastello in mano. Compare una volta sola, quando gli acquari ci sono e funzionano (lei se
## n'è andata, tappa 8 finita) e non sono ancora risolti: aiuta, guardando l'indizio. Mai sotto gli occhi del giocatore
## (BambinoSfuggita), mai con lei fuori dall'acqua. Quando lo vedi o arrivi a 6 m gira la testa, resta un secondo e
## scappa nel varco fra il cilindro e il muro est fino all'angolo dietro il cilindro (percorso libero e nascosto dalla
## sala, provato coi raggi), dove sparisce fuori vista; il pastello gli cade e resta per terra, lontano dalla Polaroid 14.
func _bambino_col_cubo() -> void:
	var dis := get_node_or_null(^"Disegno/Modello") as MeshInstance3D
	if dis == null or _giallo == null:
		return
	var ab := dis.global_transform * dis.get_aabb()
	var c := to_local(ab.get_center())
	var g := _giallo.position
	var dir := Vector3(c.x - g.x, 0.0, c.z - g.z).normalized()
	var b := BambinoSfuggita.new()
	b.name = "BambinoAcquari"
	b.scena = BAMBINO_CUBO
	b.position = Vector3(c.x, 0.0, c.z) + dir * BAMBINO_DAL_VETRO
	# guarda il vetro (il bambino guarda verso +Z del nodo)
	b.rotation.y = atan2(-dir.x, -dir.z)
	b.guarda_il_disegno = true
	b.distanza_alza_testa = 6.0
	b.zona = AABB(Vector3(3.0, -1.0, -25.0), Vector3(20.0, 7.0, 18.0))
	b.da_dove = Vector3(17.9, 1.6, -15.0)
	b.via = PackedVector3Array([Vector3(19.3, 0.0, -21.2), Vector3(19.45, 0.0, -22.6), Vector3(19.3, 0.0, -23.5)])
	b.sparisce_dopo = 2
	b.fuori_vista_minimo = 0.4
	b.tempo_max = 0.0
	b.partenza_continua = true
	b.fermo_vivo = true
	b.aspetta_lei = true
	b.pastello_a_terra = PASTELLO
	b.pastello_evita = PackedVector3Array([to_global(Vector3(17.25, 0.0, -20.5))])
	b.pronto_se = func() -> bool: return comparsi and tappa8_finita() and stato != Stato.RISOLTO
	add_child(b)
	bambino_disegno = b


## Vero se lei è andata via (tappa 8 finita) o se non c'è la tappa 8.
func tappa8_finita() -> bool:
	if tappa8 == null or not (&"fase" in tappa8):
		return true
	var s: Script = tappa8.get_script()
	var finita = s.get_script_constant_map().get("Fase", {}).get("FINITA") if s else null
	return finita == null or tappa8.get(&"fase") == finita


func _rientrato() -> bool:
	return serranda != null and bool(serranda.get(&"aperta"))


func _physics_process(delta: float) -> void:
	_aggiorna()
	match stato:
		Stato.APERTO:
			if attivi and _misto.fill >= _misto.max_fill - 0.002:
				_valuta()
		Stato.GORGO:
			_misto.fill = maxf(_misto.fill - delta / maxf(durata_gorgo, 0.01), 0.0)
			for t in [_giallo, _blu]:
				t.fill = minf(t.fill + delta * t.max_fill / maxf(durata_ricarica, 0.01), t.max_fill)
			if _misto.fill <= 0.0 and _giallo.fill >= _giallo.max_fill and _blu.fill >= _blu.max_fill:
				_fine_gorgo()
	_valvola_presa = maxf(_valvola_presa - delta * 0.5, 0.0)


func _aggiorna() -> void:
	# Senza serranda (scene di prova) compaiono con la tappa 8.
	var c := (_rientrato() if serranda else tappa8_finita()) or stato == Stato.RISOLTO
	if c != comparsi:
		_mostra(c)
		if c:
			comparso.emit()
	attivi = comparsi and tappa8_finita()
	_giallo.suckable = attivi and stato != Stato.GORGO
	_blu.suckable = attivi and stato != Stato.GORGO
	_misto.accepts_water = attivi and stato == Stato.APERTO
	# il risultato del miscuglio, deciso: verde (risolto) o torbido; nel gorgo e dopo, di nuovo niente
	var verde := comparsi and stato == Stato.RISOLTO
	var torbida := comparsi and stato == Stato.TORBIDO
	if _forma_verde and verde != FormeColori.in_gioco(_forma_verde):
		FormeColori.mostra(_forma_verde, verde)
	if _forma_torbida and torbida != FormeColori.in_gioco(_forma_torbida):
		FormeColori.mostra(_forma_torbida, torbida)
	if _gocce:
		var gocciola := attivi and stato == Stato.TORBIDO
		if gocciola != _gocce.visible:
			_gocce.visible = gocciola
			_gocce.process_mode = Node.PROCESS_MODE_INHERIT if gocciola else Node.PROCESS_MODE_DISABLED


func _mostra(on: bool) -> void:
	comparsi = on
	# Gli acquari ci sono dal primo passaggio, ma vuoti (richiesta dell'utente del 21 ottobre): vetri
	# asciutti e impolverati, le luci di servizio spente, le lampadine del portone spente. Rientrando
	# dal magazzino (le pompe sono ripartite nella tappa 6) si sono riempiti e le lampadine si accendono.
	for n in get_children():
		var n3 := n as Node3D
		if n3 == null:
			continue
		n3.visible = true
		n3.process_mode = Node.PROCESS_MODE_INHERIT
		# Le lampade del portone con le versioni spenta e accesa: le spente si vedono sempre ("prima
		# spente, poi accese"), si accendono solo quelle di Accese.
		var accese := n3.get_node_or_null(^"Accese") as Node3D if n3.name == &"LampadePortone" else null
		if accese:
			accese.visible = on
			# le lampadine accese sono un poco più grandi delle spente, nello stesso posto: accese, le spente si
			# tolgono (prima restavano dentro le accese, due lampadine una nell'altra)
			var spente := n3.get_node_or_null(^"Spente/Lampadine") as Node3D
			if spente:
				spente.visible = not on
	for t in [_giallo, _blu, _misto]:
		if not on:
			t.fill = 0.0
			t.set_mix({})
		elif t != _misto and t.fill < 0.01:
			t.fill = t.max_fill
			t.set_mix(WaterMix.pura(t.fill_pigment))
		for l in t.find_children("LuceAcquario", "Light3D", false, false):
			(l as Light3D).visible = on
		var v: Node = t.get_node_or_null(^"Vetro")
		if v and v.has_method(&"imposta_polvere"):
			v.call(&"imposta_polvere", 0.0 if on else 1.0)
		for g in [&"water_catchers", &"water_sources"]:
			if on and (g != &"water_sources" or t != _misto):
				t.add_to_group(g)
			else:
				t.remove_from_group(g)


## L'acquario del miscuglio è pieno: verde o torbido.
func _valuta() -> void:
	var m := _misto.mix
	var g := WaterMix.frazione(m, WaterMix.GIALLO)
	var b := WaterMix.frazione(m, WaterMix.BLU)
	var altro := WaterMix.intensita(m) - g - b
	_parti_giallo = g / (g + b) if g + b > 0.0 else 0.0
	var giusto := g + b >= 1.0 - chiara_massima and altro < 0.02 \
		and absf(_parti_giallo - giallo_giusto) <= tolleranza
	if giusto:
		stato = Stato.RISOLTO
		_misto.set_mix(WaterMix.pura(WaterMix.VERDE))
		# il "fatto giusto" degli enigmi (scelta A dell'utente del 4 novembre, proposta enigmi-4), dall'acquario
		Audio.suona(&"giusto", _misto.global_position if _misto.is_inside_tree() else null)
		if portone and portone.has_method(&"apri_quando_pronta"):
			portone.call(&"apri_quando_pronta")
		elif portone and portone.has_method(&"apri"):
			portone.call(&"apri")
		risolto.emit()
	else:
		stato = Stato.TORBIDO
		_misto.set_mix(WaterMix.pura(WaterMix.TORBIDA))
		sbagliato.emit()


## La parte di giallo dell'ultimo miscuglio valutato (per i test).
func parte_di_giallo() -> float:
	return _parti_giallo


var _bersaglio_valvola: WaterHitbox


func _on_valvola(litri: float, _punto: Vector3, _dir: Vector3) -> void:
	if not attivi or not (stato == Stato.APERTO or stato == Stato.TORBIDO) or _misto.fill <= 0.001:
		return
	_valvola_presa += litri
	_bersaglio_valvola.dichiara(minf(_valvola_presa / maxf(litri_valvola, 0.001), 1.0))
	if _valvola_presa >= litri_valvola:
		_valvola_presa = 0.0
		get_tree().create_timer(1.0, false).timeout.connect(_bersaglio_valvola.dichiara.bind(0.0))
		svuota()


## La valvola: l'acquario del miscuglio si svuota col gorgo e i colorati tornano pieni.
func svuota() -> void:
	if stato == Stato.RISOLTO or stato == Stato.GORGO:
		return
	stato = Stato.GORGO
	gorgo_iniziato.emit()


func _fine_gorgo() -> void:
	_misto.fill = 0.0
	_misto.set_mix({})
	for t in [_giallo, _blu]:
		t.fill = t.max_fill
		t.set_mix(WaterMix.pura(t.fill_pigment))
	stato = Stato.APERTO
	ripristinato.emit()


# --- Checkpoint -------------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {"stato": int(stato)}


func load_state(data: Dictionary) -> void:
	stato = clampi(int(data.get("stato", 0)), 0, Stato.RISOLTO) as Stato
	_valvola_presa = 0.0
	# Un gorgo a metà riparte già finito (gli acquari si caricano dopo questo nodo: lo finisce dopo).
	if stato == Stato.GORGO:
		_fine_gorgo.call_deferred()
	_aggiorna()
