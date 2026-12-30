class_name SalaSottomarino
extends Node3D
## Il tunnel del viaggio sottomarino: l'inseguimento allungato dopo SB1 (scelte dell'utente del 24 ottobre, GDD
## "Il tunnel del viaggio sottomarino"). Oltre la porta di servizio in cima alla scaletta del bacino della sala
## delle condotte comincia un tunnel a volta di mosaico blu (l'aspetto B del fiume lento, "viaggio sottomarino",
## del 19 ottobre) con un canale basso nel mezzo e due banchine ai lati. Lei riemerge dalla presa d'acqua profonda
## in testa al tunnel e ti insegue fluttuando sopra il canale, a bocca spalancata; tu corri sulle banchine, passi
## da una all'altra saltando sui gommoni quando un ostacolo ti chiude la strada, ti accovacci nei passaggi bassi e
## la spruzzi in faccia per rallentarla. In fondo, il portello da sottomarino.
##
## La strada (la linea del canale, le quote, la sezione, gli ambienti) viene da tools/blender/sottomarino_strada.py,
## nel JSON [constant STRADA]: tutta la geometria del tunnel si costruisce qui, a pezzi, da quella linea.
## Coordinate: quelle del mondo (il tunnel sta sotto i -22 m, dove nel livello non c'è niente).

const DIR_FIUME := "res://assets/fiume_lento/"
const STRADA := "res://assets/ambiente/sottomarino/sottomarino_strada.json"
## Ogni quanti metri di strada un pezzo di tunnel (mesh e collisione a parte, per il culling).
const PEZZO := 24.0
## Il passo delle sezioni della geometria (m): la linea ha un punto ogni 0,5 m.
const PASSO_SEZIONE := 1.0
## La testa del tunnel: quanti metri prima della presa (s = 0) finisce, chiusa da un muro.
const TESTA := 4.5
## La porta del bacino (sul muro est della testa) e quanto è larga e alta.
const PORTA_LARGA := 1.5
const PORTA_ALTA := 2.2
## Dove sta la porta lungo la strada (m dalla presa): sul muro est della testa, davanti alla porta del bacino.
const PORTA_S := 2.0
## La presa d'acqua profonda in testa: il canale scende fino a qui (lei sale da lì sotto).
const PRESA_FONDO := -36.0
# il gradino continuo lungo il bordo del canale: due scalini che si salgono camminando (al più Player.step_height,
# 0,32; dall'acqua non si salta, richiesta dell'utente del 25 ottobre)
const GRADINO_LARGO := 0.5   # i due scalini insieme
const GRADINO_SU := 0.61     # lo scalino alto, sopra il fondo (il pelo è a 0,5; poi 0,31 fino alla banchina)
const GRADINO_BASSO := 0.30  # lo scalino basso, sopra il fondo
const GRADINO_R := 0.05      # lo spigolo arrotondato
const PRESA_FINO := 6.0
## L'approdo (scelta 11A dell'utente): nel muro di fondo la porta del portello sta in alto, a [constant SOGLIA] sopra
## le banchine, con l'oblò all'altezza degli occhi di lei che fluttua sopra il canale; davanti, il ballatoio profondo
## [constant BALLATOIO] con la scala dalla banchina sinistra. L'acqua resta al ginocchio fino in fondo (da lì si esce
## col gradino continuo).
const SOGLIA := 3.0
const BALLATOIO := 1.0
## Lo schianto di lei sull'oblò (scelta B con mascotte, 24 ottobre): davanti al portello, sull'asse, lei ci arriva
## intera, quindi il ballatoio non passa davanti alla porta. Il pontile viene dalla scala lungo il muro di fondo e si
## ferma a [constant PONTILE_FINO] dall'asse, a sbalzo: all'altezza della sua lastra lei, schiacciata sul portello, è
## larga al più 0,86 m per lato (misure di mascotte), e sotto, entro 2,1 m dall'asse, ci sono i suoi tentacoli e non
## c'è niente. Davanti alla porta resta la soglia d'acciaio, profonda [constant SOGLIA_PROFONDA] (lei sta a 0,35 m dal
## portello). Il portello resta quello approvato, col volantino e l'oblò in mezzo: dalla testa del pontile si passa
## sulla soglia ed entra di lato.
const PONTILE_FINO := -0.95
const SOGLIA_PROFONDA := 0.25
const PORTA_SX := -0.65
## Il telaio rivettato attorno alla porta: largo, quanto sporge verso il tunnel e quanto dietro il muro (camera).
const TELAIO := 0.13
const TELAIO_DAVANTI := 0.05
const TELAIO_DIETRO := 0.03
## Il battente: quanto è più grande della porta (si chiude contro il telaio) e quanto è spesso.
const BATTENTE_DI := 0.07
const BATTENTE_SPESSO := 0.08
const PORTELLO_LARGO := 1.3
const PORTELLO_ALTO := 2.35      # (l'arco della porta resta sopra i 2 m dove si passa, testa compresa)
const PORTELLO_APERTO := 90.0
## L'oblò e il volantino sul battente (dalla soglia).
const OBLO_Y := 1.3
## Gli oblò sui muri del tunnel: il centro sopra il piano delle banchine (la cornice d'ottone sopra i 2 m).
const OBLO_MURO_SU := 2.55
const OBLO_R := 0.2
const VOLANTINO_Y := 0.75
## Nel canale si va a guado, accovacciati a tanto (m/s; scelta del coordinatore del 24 ottobre; a piedi e di corsa
## vedi [member velocita_guado]). Il rallentamento lo fa il Player coi volumi d'acqua del canale.
const VELOCITA_GUADO_ACCOVACCIATO := 1.2
## Le gallerie di servizio (i passaggi bassi, scelta 4C dell'utente): dietro il muro, larghe [constant GALLERIA_LARGA]
## e alte [constant GALLERIA_ALTA] (ci si passa solo accovacciati), con le due bocche lunghe [constant GALLERIA_BOCCA].
const GALLERIA_ALTA := 1.25
## L'agnellino del bambino visto di sfuggita alla bocca della galleria (preload: col thread della zona).
const BAMBINO_AGNELLO := preload("res://scenes/creature/bambino_agnello.tscn")
const BAMBINO_CUBO := preload("res://scenes/creature/bambino_cubo.tscn")
const GALLERIA_LARGA := 1.5
const GALLERIA_BOCCA := 1.4
## Lo smusso dello spigolo fra lo stipite della bocca e il muro della galleria (si gira dentro senza fermarsi).
const GALLERIA_SMUSSO := 0.25

## Gli ostacoli lungo la strada (s, lungo, lato, tipo): a turno chiudono la banchina dove sei e passi all'altra
## saltando sui gommoni (scelta 2C dell'utente, con la sua nota); ognuno ha un motivo vero e una luce. Si entra a
## sinistra (la porta del bacino). Dove c'è una galleria di servizio, sotto il suo muro la banchina è crollata (a
## guado si passa, ma piano) e anche quella di fronte.
## - crollo: un pezzo di banchina caduto nel canale, con le lastre rotte nell'acqua;
## - carico: il carico del relitto caduto (casse impilate, il forziere, l'ancora appoggiata);
## - galleria: il passaggio basso dietro il muro;
## - cancello: il cancello di servizio chiuso con la catena e il lucchetto;
## - macerie: le lastre di mosaico cadute dalla volta, impilate contro il muro;
## - vetrina: la vetrina del diorama dell'approdo caduta di traverso sulla banchina.
var ostacoli: Array = [
	{"s": 74.0, "lungo": 8.0, "lato": -1.0, "tipo": "crollo"},
	{"s": 138.5, "lungo": 2.6, "lato": 1.0, "tipo": "carico"},
	{"s": 205.0, "lungo": 12.0, "lato": -1.0, "tipo": "galleria"},
	{"s": 203.6, "lungo": 14.8, "lato": 1.0, "tipo": "crollo"},
	{"s": 268.0, "lungo": 0.3, "lato": -1.0, "tipo": "cancello"},
	{"s": 348.0, "lungo": 3.2, "lato": 1.0, "tipo": "macerie"},
	{"s": 425.0, "lungo": 12.0, "lato": -1.0, "tipo": "galleria"},
	{"s": 423.6, "lungo": 14.8, "lato": 1.0, "tipo": "crollo"},
	{"s": 484.0, "lungo": 1.0, "lato": -1.0, "tipo": "vetrina"},
]
## Gli attraversamenti sui gommoni delle rapide (scelta 2C dell'utente, con la sua nota: "sei costretto a fare parkour
## sui galleggianti che stanno sul corso d'acqua per passare da un lato all'altro del canale"): prima di ogni ostacolo
## che chiude la banchina dove sei, da 2 a 4 gommoni sfalsati lungo il canale, con salti veri da bordo a bordo, più
## lunghi andando avanti. [s dell'ostacolo, salti: dalla banchina al primo gommone, fra un gommone e l'altro,
## dall'ultimo all'altra banchina]. Il salto vero del Player sul gommone arriva a circa 3,1 m camminando e 5,3 m
## correndo (tests/test_parkour_gommoni.gd): il più lungo qui, 2,4 m, lascia almeno 0,7 m camminando.
var attraversamenti: Array = [
	[74.0, [1.0, 1.4, 1.0]],
	[138.5, [1.2, 1.8, 1.2]],
	[268.0, [1.4, 1.8, 1.8, 1.4]],
	[348.0, [1.6, 2.2, 2.0, 1.6]],
	[484.0, [1.8, 2.4, 2.2, 2.4, 1.8]],
]
## L'ultimo gommone di un attraversamento sta almeno tanto prima dell'ostacolo (m, dal bordo del tubolare).
const ATTRAVERSAMENTO_MARGINE := 2.0
## I gommoni (s, scostamento dall'asse verso destra), dagli attraversamenti (vedi [method _disponi_gommoni]).
var gommoni: Array = []
## I tratti di canale degli attraversamenti: [s inizio, s fine].
var _zone_attraversamento: Array = []
## I gommoni costruiti: [nodo, corpo, s, scostamento, fase].
var _gommoni: Array = []
## Raggio dell'anello del tubolare, raggio del tubolare e quanto sta sotto il pelo la base del gommone.
const GOMMONE_R := 1.15
const GOMMONE_T := 0.32
const GOMMONE_SOTTO := 0.15
## La collisione del tubolare: spicchi e lati della sua sezione (dodecagono: la cima e le facce a 30 gradi si
## camminano, i fianchi no).
const GOMMONE_SPICCHI := 24
const GOMMONE_LATI := 12
## Le corde: agli anelli della parete più vicina, tanto prima e dopo il gommone lungo il canale (lontano dalle linee
## di salto, che vanno di traverso), e quanto sono più lunghe della distanza all'inizio (pendono di qualche cm).
const CORDA_LUNGO := 2.2
const CORDA_LASCO := 0.012

## Le vetrate (squadra tunnel, build di stupore): [da s, a s], dove sopra il parapetto i muri e la volta sono di vetro e
## fuori si vede il mare ([MareFuori]). Solo materiale: la collisione è la stessa. Vuoto: il tunnel tutto di mosaico
## della 0.6.1. I bordi stanno sulla griglia delle sezioni (mezzi metri), così le sezioni non cambiano.
static var vetrate: Array = [[33.5, 64.5], [168.5, 200.5], [222.5, 239.5], [393.5, 467.5], [486.5, 506.5]]
## I tratti di muro che restano pieni dentro una vetrata, dove c'è appeso qualcosa: [da s, a s, lato].
static var vetrate_piene: Array = [[188.5, 191.5, 1.0], [492.5, 495.5, 1.0]]
## Quanto è alto il parapetto pieno sotto il vetro (m).
const PARAPETTO := 0.8
## La fessura di vetro nella galleria bassa dell'abisso: da che altezza a che altezza (m).
const FESSURA := Vector2(0.55, 1.12)
var mare: MareFuori
## L'àncora e il mare che entra nell'ultima vetrata ([MareEntra]).
var entra: MareEntra

var dati := {}
var _asse: Array = []          ## [{s, pos, dir, ambiente}]
var _s: PackedFloat32Array
## Le posizioni dell'asse ([member _asse] "pos"), pronte: [method proietta] le leggeva dal dizionario a ogni punto, e
## in _occupati_muri degli arredi erano 200-330 ms in un passo. Stessi numeri, stessi risultati.
var _posizioni: PackedVector3Array
var piano := -30.0
var acqua := -30.42
var fondo := -30.92
var imposta := -25.82
var chiave := -22.42
var canale := 2.6
var banchina := 2.6
var muro := 5.2
var spessore := 0.5

var mat_mosaico: Material
var mat_graniglia: Material
var mat_acqua: Material

## Vero quando il tunnel è tutto costruito.
var costruita := false
## I passi ancora da fare: un passo può aggiungerne altri davanti ([method aggiungi_passi]).
var _coda: Array = []


func _ready() -> void:
	dati = JSON.parse_string(FileAccess.get_file_as_string(STRADA))
	_asse = dati["asse"]
	_s = PackedFloat32Array()
	_posizioni = PackedVector3Array()
	for p in _asse:
		_s.append(float(p["s"]))
		var a: Array = p["pos"]
		_posizioni.append(Vector3(a[0], a[1], a[2]))
	var q: Dictionary = dati["quote"]
	piano = q["piano_banchine"]
	acqua = q["acqua"]
	fondo = q["fondo_canale"]
	imposta = q["imposta_volta"]
	chiave = q["chiave_volta"]
	var se: Dictionary = dati["sezione"]
	canale = se["mezza_larghezza_canale"]
	banchina = se["larghezza_banchina"]
	muro = se["asse_muro"]
	spessore = se["spessore_muri"]
	_disponi_gommoni()
	mat_mosaico = load(DIR_FIUME + "mat_mosaico_blu.tres")
	mat_graniglia = load(DIR_FIUME + "mat_graniglia.tres")
	mat_acqua = load(DIR_FIUME + "acqua_fiume.tres")


## Costruisce tutto subito (scene di prova, test).
func costruisci() -> void:
	_coda = _passi()
	if CodaSala.attiva:
		CodaSala.in_testa(self, [_passo_in_coda])     # (ripartendo dal tunnel, a schermo nero: un passo per volta)
		return
	while not _coda.is_empty():
		(_coda.pop_front() as Callable).call()
	_costruito()


## Il passo dopo; poi si rimette in fila, finché ce ne sono (i passi possono aggiungerne altri: [method aggiungi_passi]).
func _passo_in_coda() -> void:
	if _coda.is_empty():
		_costruito()
		return
	(_coda.pop_front() as Callable).call()
	CodaSala.in_testa(self, [_passo_in_coda])


func _costruito() -> void:
	costruita = true
	# costruito tutto subito: la scaletta dopo SB1 si può aprire (nel gioco lo dice la sala, dopo il riscaldamento)
	AttesaZone.pronta(&"tunnel")


## Un passo lungo si divide: [param altri] si fanno subito dopo il passo che li aggiunge (uno per volta, nella
## costruzione a pezzi).
func aggiungi_passi(altri: Array) -> void:
	_coda = altri + _coda


## Fine dei passi della costruzione a pezzi (prima del riscaldamento e delle forme).
signal passi_finiti
var _costruendo := false
var _ms_pezzo := 6.0
## Quanto costa ogni passo (il più lungo visto per il suo metodo, in ms): per non cominciarne uno che non ci sta nel
## fotogramma. Statica: vale anche per le costruzioni dopo una ripartenza.
static var _stime := {}
## Il primo passo di un fotogramma aspetta il fotogramma dopo, al più FOTOGRAMMA_PIENO_ATTESE volte di fila, se il
## fotogramma è già pieno d'altro: [method fotogramma_pieno].
const FOTOGRAMMA_PIENO := 10.0
const FOTOGRAMMA_PIENO_ATTESE := 3
## Quanto è passato di solito dall'inizio del fotogramma quando si guarda (media mobile).
static var _nel_tipico := 0.0


## Vero se dall'inizio del fotogramma (Game.ms_nel_fotogramma, fisica compresa) sono passati più di FOTOGRAMMA_PIENO
## ms e più del doppio del solito: su una macchina lenta, dove ogni fotogramma ne ha già più di FOTOGRAMMA_PIENO,
## aspetta solo per quelli fuori dal solito (una zona appena entrata), non sempre.
static func fotogramma_pieno() -> bool:
	var nel := Game.ms_nel_fotogramma()
	var soglia := maxf(FOTOGRAMMA_PIENO, _nel_tipico * 2.0)
	_nel_tipico = nel if _nel_tipico == 0.0 else lerpf(_nel_tipico, nel, 0.1)
	return nel > soglia


## Costruisce un passo per volta, senza superare [param ms_per_fotogramma] millisecondi per fotogramma (mentre
## si è ancora nella sala delle condotte).
## Chiamata di nuovo mentre si costruisce (il giocatore è arrivato prima della fine) non ricomincia: alza i
## millisecondi per fotogramma e aspetta la fine dei passi.
func costruisci_a_pezzi(ms_per_fotogramma := 6.0) -> void:
	if _costruendo:
		_ms_pezzo = maxf(_ms_pezzo, ms_per_fotogramma)
		await passi_finiti
		return
	_costruendo = true
	_ms_pezzo = ms_per_fotogramma
	_coda = _passi()
	var t0 := Time.get_ticks_usec()
	var fatti := 0
	var saltati := 0
	while not _coda.is_empty():
		var passo: Callable = _coda[0]
		if not is_inside_tree():
			_costruendo = false
			return
		var nome := passo.get_method()
		# (i passi dopo i pezzi del tunnel possono usare le mesh di FACCE_NEL_THREAD: aspettano a fotogrammi che i loro
		# compiti siano finiti, così aspetta_facce non deve mai aspettare dentro un passo)
		if nome != &"_pezzo" and nome != &"_avvia_involucri" and facce_in_corso():
			while facce_in_corso():
				await get_tree().process_frame
				if not is_inside_tree():
					_costruendo = false
					return
			t0 = Time.get_ticks_usec()
			fatti = 0
		# (la prima lampada a gabbia aspetta l'involucro della sua mesh, calcolato nel thread: _avvia_involucri)
		if not _involucri_lavori.is_empty() and nome in [&"_lampada", &"_fine_luci"]:
			await _finisci_involucri()
			if not is_inside_tree():
				_costruendo = false
				return
			t0 = Time.get_ticks_usec()
			fatti = 0
		# un passo nuovo solo se ci sta: nel fotogramma con altri passi già fatti, se la stima del suo costo (il più
		# lungo visto per quel metodo; per uno mai visto, tutto il tempo del fotogramma) supera quello che resta; e il
		# primo passo non comincia in un fotogramma già pieno d'altro (una zona appena entrata, la sua fisica), al più per
		# FOTOGRAMMA_PIENO_ATTESE fotogrammi di fila
		var stima := float(_stime.get(nome, _ms_pezzo))
		var aspetta := false
		if fatti > 0:
			aspetta = (Time.get_ticks_usec() - t0) / 1000.0 + stima > _ms_pezzo
		elif saltati < FOTOGRAMMA_PIENO_ATTESE and fotogramma_pieno():
			aspetta = true
			saltati += 1
		if aspetta:
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			fatti = 0
			continue
		_coda.pop_front()
		saltati = 0
		var tp := Time.get_ticks_usec()
		passo.call()
		var ms := (Time.get_ticks_usec() - tp) / 1000.0
		_stime[nome] = maxf(float(_stime.get(nome, 0.0)), ms)
		fatti += 1
		if OS.has_environment("TORRE_TEMPI") and ms > 3.0:
			RiscaldamentoShader.segno("tunnel passo %s %.1f ms" % [nome, ms])
			if ms > 20.0:
				print("tunnel passo %s: %.1f ms" % [nome, ms])
	costruita = true
	_costruendo = false
	passi_finiti.emit()
	await _riscalda()
	# il mare fuori dalle vetrate si accende solo da vicino (MareFuori._process): disegnato qui fuori vista, se no la prima
	# vetrata lo compilava mentre ci si camminava davanti (test_riscaldamento_pipeline, 25 dicembre)
	if is_inside_tree() and mare and is_instance_valid(mare) and DisplayServer.get_name() != "headless":
		mare.set_process(false)
		await RiscaldamentoShader.disegna_fuori_vista(mare, get_viewport(), 4)
		if is_instance_valid(mare):
			mare.set_process(true)
	# lei del tunnel, a pezzi e nelle sue pose (LeiTunnel.prepara): quando riemerge dietro il giocatore non si ferma
	if is_inside_tree() and lei_tunnel and is_instance_valid(lei_tunnel):
		await lei_tunnel.prepara(get_viewport())
	# i bambini del finale e il foglio (uno per modello: gli altri hanno gli stessi materiali), fuori vista
	await _riscalda_finale()
	# le forme del tunnel per i tentacoli di lei (FormeTunnel di grafica, circa 1 s di calcolo a pezzi)
	if is_inside_tree():
		await FormeTunnel.prepara_a_pezzi(self)


## I punti da cui il controllo di posizionamento riempie lo spazio "dove si cammina" (regola dell'utente: niente fino
## a 2 m sopra dove si cammina): le due banchine ogni 3 m (dove ci sono), la scala, il pontile e la camera stagna
## dell'approdo. Il riempimento parte da qui e segue i pavimenti.
func punti_dove_si_cammina() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var s := -TESTA + 0.5
	while s < lunghezza() - 0.5:
		for lato: float in [-1.0, 1.0]:
			if not _lato(s, lato)["crollo"]:
				out.append(_al(punto(s), destra(s), Vector2(lato * (canale + banchina * 0.5), piano)))
		s += 3.0
	var L := lunghezza()
	var p := punto(L)
	var r := destra(L)
	var d := direzione(L)
	var sg := piano + SOGLIA
	out.append(_al(p - d * 0.5, r, Vector2(PONTILE_FINO - 0.6, sg)))
	out.append(_al(p - d * 0.5, r, Vector2(-muro + 0.5, sg)))
	out.append(_al(p + d * 1.5, r, Vector2(0.0, sg)))
	out.append(_al(p + d * (CAMERA_TRATTO + 1.0), r, Vector2(0.0, sg)))
	if stazione:
		out.append_array(StazioneTunnel.strada())
	return out


## Le viste del riscaldamento: [s, lato] (una per ambiente, ostacolo e arredo: ogni materiale almeno una volta).
const VISTE_RISCALDA := [[0.0, -1.0], [6.0, 1.0], [70.0, 1.0], [90.0, -1.0], [127.0, -1.0], [140.0, 1.0],
		[152.0, 1.0], [190.0, 1.0], [205.0, -1.0], [211.0, -1.0], [268.0, -1.0], [348.0, 1.0], [430.0, -1.0],
		[484.0, -1.0], [545.0, 0.0], [553.5, 0.0]]


## Il riscaldamento dei materiali (regola: niente scatti la prima volta che si vede qualcosa): costruito il tunnel,
## mentre il giocatore è ancora nella sala delle condotte, i thread ne preparano le pipeline e poi una camera nascosta in una vista piccola
## guarda ogni parte del tunnel per un fotogramma, con lo stesso mondo e le stesse luci. Entrando non si ferma niente (senza: 18
## compilazioni al primo sguardo).
func _riscalda() -> void:
	if not is_inside_tree():
		return
	# (gli strati in un fotogramma loro: con la fine dei passi e il contesto delle forme il fotogramma arrivava a 40 ms;
	# collaudo di enigmi del 10 novembre)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	strati_riscaldamento()
	if DisplayServer.get_name() == "headless":
		return
	await RiscaldamentoShader.pipeline_pronte(get_tree())
	if not is_inside_tree():
		return
	var vista := get_viewport()
	var vp := SubViewport.new()
	vp.name = "Riscaldamento"
	vp.size = Vector2i(320, 180)
	vp.world_3d = vista.find_world_3d()
	RiscaldamentoShader.copia_viewport(vp, vista, false)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	var cam_gioco := vista.get_camera_3d()
	if cam_gioco:
		cam.environment = cam_gioco.environment
		cam.attributes = cam_gioco.attributes
		cam.fov = cam_gioco.fov
	cam.current = true
	var albero := get_tree()
	# se la sala esce dalla scena a metà (la morte mentre si riscalda), la luce rosa si spegne subito, coi nodi ancora
	# nella scena, e dopo l'await ci si ferma (prima: get_tree() nullo, "process_frame on null instance")
	var spegni := func() -> void:
		if is_instance_valid(effetti):
			effetti.riscalda_da(cam, false)
	tree_exiting.connect(spegni, CONNECT_ONE_SHOT)
	# (la luce rosa degli effetti dell'inseguimento accesa davanti alla camera nascosta: le sue pipeline qui)
	if effetti:
		effetti.riscalda_da(cam, true)
	for v in VISTE_RISCALDA:
		if not is_inside_tree():
			return
		var s: float = minf(float(v[0]), lunghezza())
		var p := punto(s)
		var occhio := _al(p, destra(s), Vector2(-float(v[1]) * (canale + 0.5), piano + 1.6))
		if s > lunghezza() - 0.5:
			occhio = _al(p, destra(s), Vector2(0.0, piano + SOGLIA + 1.6)) + direzione(s) * (float(v[0]) - lunghezza())
		cam.look_at_from_position(occhio, _al(p, destra(s), Vector2(float(v[1]) * muro, piano + 1.2)) + direzione(s) * 3.0)
		if effetti:
			effetti.riscalda_da(cam, true)
		await albero.process_frame
		if not is_inside_tree():
			return
	tree_exiting.disconnect(spegni)
	if effetti:
		effetti.riscalda_da(cam, false)
	vp.queue_free()


## Le mesh del tunnel sullo strato del riscaldamento (EffettiInseguimento.STRATO_RISCALDA), in più del loro: la luce
## rosa accesa per il riscaldamento si posa solo su di loro (#131). Solo quelle sullo strato 1, quello di tutto il
## mondo: le altre (l'acqua sul suo strato, la lancia in mano) hanno strati che le camere dei riflessi escludono apposta,
## e col bit in più ci rientrerebbero. Il bit resta: le camere e le luci del gioco le prendono già per lo strato 1.
func strati_riscaldamento() -> void:
	for n in find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.layers & 1:
			Strati.metti(g, g.layers | EffettiInseguimento.STRATO_RISCALDA)


func _mare_fuori() -> void:
	mare = MareFuori.new()
	mare.name = "MareFuori"
	mare.sala = self
	add_child(mare)
	entra = MareEntra.new()
	entra.name = "MareEntra"
	entra.sala = self
	add_child(entra)
	aggiungi_passi(mare.passi() + entra.passi())


func _passi() -> Array:
	var out: Array = [_avvia_involucri]
	var lung := lunghezza()
	var s0 := -TESTA
	while s0 < lung - 0.01:
		var s1 := minf(s0 + PEZZO, lung)
		out.append(_pezzo.bind(s0, s1))
		s0 = s1
	if not vetrate.is_empty():
		out.append(_mare_fuori)
	out.append(_testa)
	out.append(_fine)
	out.append(_luci)
	out.append_array(SottomarinoArrediA2.passi(self))
	# gli arredi di pesci, tartaruga, abisso e approdo (ambienti-1)
	out.append_array(SottomarinoArrediA1.passi(self))
	for o in ostacoli:
		if StazioneTunnel.usa(o):
			out.append(_stazione.bind(o))
		elif o["tipo"] == "galleria":
			out.append(_galleria.bind(o))
		else:
			out.append(_ostacolo.bind(o))
	for g in gommoni:
		out.append(_gommone.bind(float(g[0]), float(g[1])))
	out.append(_bambino_galleria)
	out.append(_parapetto_presa)
	out.append(_acqua_presa_griglia)
	out.append(_acqua_presa)
	out.append(_checkpoint)
	out.append(_lei_crea)
	out.append(_nebbia_viola)
	for i in bambini_finale.size():
		out.append(_bambino_finale.bind(i))
	out.append(_partitura_crea)
	# le cose delle altre squadre (innesti/LEGGIMI.md)
	out.append_array(Innesti.passi(self, &"tunnel"))
	return out


## La nebbia viola nel tunnel dell'inseguimento (scelta dell'utente del 29 ottobre): una zona fatta di tratti di
## [constant NEBBIA_TRATTO] m lungo la strada, larghi fra le facce interne dei muri e alti dal fondo della presa alla
## chiave della volta, dalla testa (con la porta del bacino nel suo muro est) al portello: sale passando la porta.
const NEBBIA_TRATTO := 2.0


func _nebbia_viola() -> void:
	var z := ZonaNebbiaViola.new()
	z.name = "NebbiaViola"
	z.quota = piano
	# (meno aria e alone che nella sala: nel tunnel buio l'aria viola alzava i neri, e con la 0.3.16 sembrava "troppo
	# luminoso"; così i punti bui sono neri come nella 0.3.15 e la foschia resta vicino alle lampade)
	z.aria = 0.25
	z.alone = 0.7
	var largo := 2.0 * (muro - spessore * 0.5)
	var basso := PRESA_FONDO - 0.5
	var lung := lunghezza()
	var s0 := -TESTA
	while s0 < lung - 0.01:
		var s1 := minf(s0 + NEBBIA_TRATTO, lung)
		var m := (s0 + s1) * 0.5
		var d := direzione(m)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		# (un po' più lunghi: nelle curve i tratti si toccano)
		b.size = Vector3(largo, chiave - basso, s1 - s0 + 0.3)
		cs.shape = b
		var p := punto(m)
		cs.transform = Transform3D(Basis.looking_at(d, Vector3.UP), Vector3(p.x, (chiave + basso) * 0.5, p.z))
		z.add_child(cs)
		s0 = s1
	add_child(z)


## L'acqua profonda della presa (da s -4,5 a 6, il fondo scende fino a -36): una WaterBody solo per la vista
## subacquea di chi ci cade (con la testa sotto il pelo), senza la sua superficie (il pelo è la striscia del canale) e
## senza increspature né riflessi; nel resto del canale, al ginocchio, niente WaterBody (la vista resta normale).
## Torbida come le vasche: lei sale da lì e non si deve vedere sotto (grafica, 24 ottobre).
## La griglia del pelo dell'acqua della presa, prima dell'acqua (WaterBody.prepara_griglia): l'acqua intera in un
## passo erano 18-24 ms alla prima costruzione.
func _acqua_presa_griglia() -> void:
	var a := punto(-TESTA)
	var b := punto(PRESA_FINO)
	WaterBody.prepara_griglia(get_tree(), Vector2(canale * 2.0, absf(b.z - a.z)))


func _acqua_presa() -> void:
	var a := punto(-TESTA)
	var b := punto(PRESA_FINO)
	var wb := WaterBody.new()
	wb.name = "AcquaPresa"
	wb.simulate_ripples = false
	wb.capture_env_cubemap = false
	wb.planar_reflection_on_high = false
	wb.style = load("res://addons/acqua/presets/stile_2_torbida.tres")
	# (il primo ramo corre lungo z: il rettangolo dritto della WaterBody ci sta)
	wb.size = Vector2(canale * 2.0, absf(b.z - a.z))
	add_child(wb)
	wb.global_position = Vector3((a.x + b.x) * 0.5, acqua, (a.z + b.z) * 0.5)
	wb.bottom = PRESA_FONDO
	wb.max_level = acqua
	wb.level = acqua
	for c in wb.get_children(true):
		if c.name == "Surface":
			(c as Node3D).visible = false


## Vero se il crollo [param o] è quello di fronte a una galleria (lì il motivo è la galleria stessa).
func _sotto_galleria(o: Dictionary) -> bool:
	for g in ostacoli:
		if g["tipo"] == "galleria" and absf(float(g["s"]) - float(o["s"])) < 3.0:
			return true
	return false


# --- la linea ------------------------------------------------------------------------------------------------------

func lunghezza() -> float:
	return _s[_s.size() - 1]


## Il punto dell'asse del canale a [param s] metri dalla presa (alla quota dell'acqua); prima della presa e dopo
## l'approdo la linea continua dritta.
func punto(s: float) -> Vector3:
	var n := _s.size()
	if s <= 0.0:
		return _pos(0) + direzione(0.0) * s
	if s >= _s[n - 1]:
		return _pos(n - 1) + direzione(_s[n - 1]) * (s - _s[n - 1])
	var i := _indice(s)
	var f := (s - _s[i]) / maxf(_s[i + 1] - _s[i], 1e-6)
	return _pos(i).lerp(_pos(i + 1), f)


## La direzione della strada (orizzontale, verso l'approdo) a [param s].
func direzione(s: float) -> Vector3:
	var i := clampi(_indice(clampf(s, 0.0, _s[_s.size() - 1])), 0, _s.size() - 2)
	var d: Array = _asse[i]["dir"]
	var e: Array = _asse[i + 1]["dir"]
	var f := clampf((s - _s[i]) / maxf(_s[i + 1] - _s[i], 1e-6), 0.0, 1.0)
	return Vector3(d[0], 0, d[2]).lerp(Vector3(e[0], 0, e[2]), f).normalized()


## La destra della strada (guardando verso l'approdo).
func destra(s: float) -> Vector3:
	return direzione(s).cross(Vector3.UP).normalized()


## L'ambiente (indice in dati["ambienti"]) a [param s].
func ambiente(s: float) -> int:
	var amb: Array = dati["ambienti"]
	for k in amb.size():
		if s < float(amb[k]["fino_a"]):
			return k
	return amb.size() - 1


## Il punto della strada più vicino a [param p] (in pianta): [s, distanza dall'asse con segno, a destra positiva].
func proietta(p: Vector3) -> Array:
	var best := INF
	var bs := 0.0
	var i := 0
	var pos := _posizioni
	while i < _s.size() - 1:
		var a := pos[i]
		var b := pos[i + 1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var f := clampf(ap.dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var d := (ap - ab * f).length_squared()
		if d < best:
			best = d
			bs = _s[i] + (_s[i + 1] - _s[i]) * f
		i += 1
	var lato := (p - punto(bs)).dot(destra(bs))
	return [bs, lato]


func _pos(i: int) -> Vector3:
	return _posizioni[i]


func _indice(s: float) -> int:
	var lo := 0
	var hi := _s.size() - 1
	while hi - lo > 1:
		var m := (lo + hi) >> 1
		if _s[m] <= s:
			lo = m
		else:
			hi = m
	return lo


# --- il guscio -----------------------------------------------------------------------------------------------------

## Com'è un lato del tunnel (lato -1 a sinistra, 1 a destra) a [param s]: "crollo" se lì la banchina è crollata nel
## canale (si passa solo a guado), e quanto è alta l'apertura nel muro (0: niente; la porta del bacino, le bocche
## delle gallerie di servizio).
func _lato(s: float, lato: float) -> Dictionary:
	var out := {"crollo": false, "apertura": 0.0}
	for o in ostacoli:
		if float(o["lato"]) == lato and o["tipo"] in ["crollo", "galleria"] and s > float(o["s"]) and s < float(o["s"]) + float(o["lungo"]):
			out["crollo"] = true
	for a in _aperture():
		if float(a[2]) == lato and s > float(a[0]) and s < float(a[1]):
			out["apertura"] = float(a[3])
	return out


## Le aperture nei muri: [da s, a s, lato, alta].
func _aperture() -> Array:
	var out: Array = [[PORTA_S - PORTA_LARGA * 0.5, PORTA_S + PORTA_LARGA * 0.5, -1.0, PORTA_ALTA]]
	for o in ostacoli:
		if o["tipo"] == "galleria":
			var s0: float = o["s"]
			var s1: float = s0 + float(o["lungo"])
			out.append([s0 - GALLERIA_BOCCA, s0, float(o["lato"]), GALLERIA_ALTA])
			out.append([s1, s1 + GALLERIA_BOCCA, float(o["lato"]), StazioneTunnel.ESCE_ALTA if StazioneTunnel.usa(o) else GALLERIA_ALTA])
	return out


## La sezione del tunnel fra [param s] e [param t] (com'è a metà): i pezzi della sezione in coordinate (di lato
## dall'asse, quota) alle due quote [param s] e [param t] uguali, col materiale e il verso in cui guardano. Il fondo
## del canale, le sue pareti, il piano delle banchine, i muri e la volta a mezza ellisse; dove la banchina è crollata
## il fondo arriva fino al muro.
func _profilo(s: float, m: float) -> Array:
	var f := fondo_a(s)
	var c := canale
	var mu := muro
	var sx := _lato(m, -1.0)
	var dx := _lato(m, 1.0)
	var out: Array = []
	# (ogni pezzo: [a, b, materiale, verso della faccia in coordinate (lato, su), tipo])
	var cg := c - GRADINO_LARGO
	var f0 := -mu if sx["crollo"] else -cg
	var f1 := mu if dx["crollo"] else cg
	out.append([Vector2(f0, f), Vector2(f1, f), "mosaico", Vector2(0, 1), "fondo"])
	if not sx["crollo"]:
		out.append([Vector2(-c, piano), Vector2(-c, fondo + GRADINO_SU), "mosaico", Vector2(1, 0), "parete"])
		_gradino(out, -1.0, f)
		out.append([Vector2(-mu, piano), Vector2(-c, piano), "graniglia", Vector2(0, 1), "banchina"])
	if not dx["crollo"]:
		out.append([Vector2(c, fondo + GRADINO_SU), Vector2(c, piano), "mosaico", Vector2(-1, 0), "parete"])
		_gradino(out, 1.0, f)
		out.append([Vector2(c, piano), Vector2(mu, piano), "graniglia", Vector2(0, 1), "banchina"])
	# il muro parte dal piano, dal fondo dove la banchina è crollata, dalla cima di un'apertura
	var base_sx: float = piano + float(sx["apertura"]) if float(sx["apertura"]) > 0.0 else (f if sx["crollo"] else piano)
	var base_dx: float = piano + float(dx["apertura"]) if float(dx["apertura"]) > 0.0 else (f if dx["crollo"] else piano)
	out.append([Vector2(-mu, imposta), Vector2(-mu, base_sx), "mosaico", Vector2(1, 0), "muro"])
	out.append([Vector2(mu, base_dx), Vector2(mu, imposta), "mosaico", Vector2(-1, 0), "muro"])
	var seg := 12
	for k in seg:
		var a0 := PI * float(k) / seg
		var a1 := PI * float(k + 1) / seg
		var p0 := Vector2(-cos(a0) * mu, imposta + sin(a0) * (chiave - imposta))
		var p1 := Vector2(-cos(a1) * mu, imposta + sin(a1) * (chiave - imposta))
		var mid := (p0 + p1) * 0.5
		out.append([p0, p1, "mosaico", (Vector2(0, imposta) - mid).normalized(), "volta"])
	return out


## Il gradino continuo lungo il bordo del canale, dal lato [param lato]: due scalini (il basso a
## [constant GRADINO_BASSO], l'alto a [constant GRADINO_SU] sopra il fondo, poi la banchina), che si salgono camminando
## (prima, decisione del coordinatore con enigmi del 24 ottobre, uno scalino solo che si saliva con due saltelli; dal 25
## ottobre nell'acqua del canale non si salta). Larghi in tutto [constant GRADINO_LARGO], stesso mosaico, gli spigoli
## arrotondati. Scende fino a [param f] (nella presa il fondo è più basso). Con [param vivo] gli spigoli vivi: è la
## forma della collisione (sullo spigolo arrotondato il corpo del giocatore si appoggiava come su una rampa e non saliva).
func _gradino(out: Array, lato: float, f: float, vivo := false) -> void:
	var c := canale
	var g2 := fondo + GRADINO_SU
	var g1 := fondo + GRADINO_BASSO
	var n1 := c - GRADINO_LARGO * 0.5           # il naso dello scalino alto
	var n2 := c - GRADINO_LARGO                 # il naso dello scalino basso
	var rr := GRADINO_R
	var pts := [Vector2(c, g2)]
	for naso in [[n1, g2, g1], [n2, g1, f]]:
		var n: float = naso[0]
		var g: float = naso[1]
		if vivo:
			pts.append(Vector2(n, g))
		else:
			pts.append(Vector2(n + rr, g))
			for k in range(1, 4):
				var a := PI * 0.5 * float(k) / 4.0
				pts.append(Vector2(n + rr - sin(a) * rr, g - rr + cos(a) * rr))
			pts.append(Vector2(n, g - rr))
		pts.append(Vector2(n, naso[2]))
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var tg := (b - a).normalized()
		var nr := Vector2(tg.y, -tg.x)          # verso l'acqua, per il lato destro
		if lato > 0.0:
			out.append([a, b, "mosaico", nr, "gradino"])
		else:
			out.append([Vector2(-a.x, a.y), Vector2(-b.x, b.y), "mosaico", Vector2(-nr.x, nr.y), "gradino"])


## Quante sezioni di un pezzo per passo (vedi [method _pezzo]).
const SEZIONI_PER_PASSO := 6


## Un pezzo di tunnel da [param s0] a [param s1]: mesh per materiale e collisione. In più passi: le sezioni
## [constant SEZIONI_PER_PASSO] alla volta, poi le teste dei crolli, la porta, le mesh, il corpo e l'acqua. Le sezioni si
## aggiungono alle stesse SurfaceTool nello stesso ordine: il pezzo è identico a quello fatto in un passo solo (tutto
## insieme erano 10-21 ms, fino a 29 ms nel gioco vero; sonda del tunnel del 9 novembre).
func _pezzo(s0: float, s1: float) -> void:
	var nodo := Node3D.new()
	nodo.name = "Tunnel_%03d" % int(s0 + TESTA)
	add_child(nodo)
	var st := {"mosaico": SurfaceTool.new(), "graniglia": SurfaceTool.new()}
	if not vetrate.is_empty():
		st["vetro"] = SurfaceTool.new()
		st["guscio"] = SurfaceTool.new()
	for k in st:
		(st[k] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var sez := _sezioni(s0, s1)
	var pezzo := {"nodo": nodo, "st": st, "facce": PackedVector3Array(), "sez": sez, "s0": s0, "s1": s1}
	var passi: Array = []
	var n := sez.size() - 1
	var j := 0
	while j < n:
		passi.append(_pezzo_sezioni.bind(pezzo, j, mini(j + SEZIONI_PER_PASSO, n)))
		j += SEZIONI_PER_PASSO
	passi.append(_pezzo_fine.bind(pezzo))
	aggiungi_passi(passi)


## Le sezioni da [param j0] a [param j1] (esclusa) del pezzo [param pezzo].
func _pezzo_sezioni(pezzo: Dictionary, j0: int, j1: int) -> void:
	var st: Dictionary = pezzo["st"]
	var facce: PackedVector3Array = pezzo["facce"]
	var sez: PackedFloat32Array = pezzo["sez"]
	for j in range(j0, j1):
		var s: float = sez[j]
		var t: float = sez[j + 1]
		var m := (s + t) * 0.5
		var pa := punto(s)
		var pb := punto(t)
		var ra := destra(s)
		var rb := destra(t)
		var prof_a := _profilo(s, m)
		var prof_b := _profilo(t, m)
		for k in prof_a.size():
			var a: Array = prof_a[k]
			var b: Array = prof_b[k]
			var q := [_al(pa, ra, a[0]), _al(pa, ra, a[1]), _al(pb, rb, b[1]), _al(pb, rb, b[0])]
			var v: Vector2 = a[3]
			var verso := ra * v.x + Vector3.UP * v.y
			if a[4] != "gradino":
				_facce_quad(facce, q)
			if (a[4] == "muro" or a[4] == "volta") and st.has("vetro"):
				_muro_o_vetro(st, a, m, q, verso)
				continue
			_quad(st[a[2]], q, verso)
			# il retro, spesso [member spessore]: muri e volta pieni (con una faccia sola l'illuminazione globale
			# passava attraverso e faceva macchie scure sulla volta)
			if a[4] == "muro" or a[4] == "volta":
				var vn := verso.normalized()
				_quad(st[a[2]], [q[0] - vn * spessore, q[1] - vn * spessore, q[2] - vn * spessore, q[3] - vn * spessore], -vn)
		if st.has("guscio"):
			_pancia(st["guscio"], pa, ra, pb, rb, fondo_a(s), fondo_a(t))
		# il gradino nella collisione: a spigoli vivi
		for lato: float in [-1.0, 1.0]:
			if _lato(m, lato)["crollo"]:
				continue
			var ga: Array = []
			var gb: Array = []
			_gradino(ga, lato, fondo_a(s), true)
			_gradino(gb, lato, fondo_a(t), true)
			for k in ga.size():
				_facce_quad(facce, [_al(pa, ra, ga[k][0]), _al(pa, ra, ga[k][1]), _al(pb, rb, gb[k][1]), _al(pb, rb, gb[k][0])])
		# il bordo delle banchine verso il canale: la graniglia sporge di 4 cm sul canale, spessa 6 cm (sopra, davanti e
		# sotto, così da sopra non si vede il retro)
		for lato: float in [-1.0, 1.0]:
			if _lato(m, lato)["crollo"]:
				continue
			var x0 := lato * canale
			var x1 := lato * (canale - 0.04)
			var y1 := piano - 0.06
			var pezzi_bordo := [
				[[_al(pa, ra, Vector2(x0, piano)), _al(pb, rb, Vector2(x0, piano)), _al(pb, rb, Vector2(x1, piano)), _al(pa, ra, Vector2(x1, piano))], Vector3.UP],
				[[_al(pa, ra, Vector2(x1, piano)), _al(pb, rb, Vector2(x1, piano)), _al(pb, rb, Vector2(x1, y1)), _al(pa, ra, Vector2(x1, y1))], -ra * lato],
				[[_al(pa, ra, Vector2(x0, y1)), _al(pb, rb, Vector2(x0, y1)), _al(pb, rb, Vector2(x1, y1)), _al(pa, ra, Vector2(x1, y1))], Vector3.DOWN],
			]
			for pz in pezzi_bordo:
				_quad(st["graniglia"], pz[0], pz[1])
	pezzo["facce"] = facce


## Vero se a [param m] il muro dal lato [param lato] (0: la volta) è di vetro.
static func di_vetro(m: float, lato := 0.0) -> bool:
	for v in vetrate:
		if m > float(v[0]) and m < float(v[1]):
			for p in vetrate_piene:
				if lato == float(p[2]) and m > float(p[0]) and m < float(p[1]):
					return false
			return true
	return false


## Un pezzo di muro o di volta: pieno (mosaico dentro, il guscio di fuori), oppure di vetro sopra il parapetto.
func _muro_o_vetro(st: Dictionary, a: Array, m: float, q: Array, verso: Vector3) -> void:
	var vn := verso.normalized() * spessore
	var lato := signf((a[0] as Vector2).x) if a[4] == "muro" else 0.0
	if not di_vetro(m, lato):
		_quad(st["mosaico"], q, verso)
		_quad(st["guscio"], [q[0] - vn, q[1] - vn, q[2] - vn, q[3] - vn], -vn)
		return
	if a[4] == "volta":
		_quad(st["vetro"], q, verso)
		return
	# il muro: pieno fino al parapetto, con la sua cimasa, poi il vetro
	var h := piano + _parapetto(m, lato)
	var alto := [q[0], q[1], q[2], q[3]]
	var basso := [q[0], q[1], q[2], q[3]]
	for i in 4:
		if (q[i] as Vector3).y > h:
			basso[i] = Vector3(q[i].x, h, q[i].z)
		else:
			alto[i] = Vector3(q[i].x, h, q[i].z)
	_quad(st["vetro"], alto, verso)
	_quad(st["mosaico"], basso, verso)
	_quad(st["guscio"], [basso[0] - vn, basso[1] - vn, basso[2] - vn, basso[3] - vn], -vn)
	var orlo: Array = []
	for i in 4:
		if (basso[i] as Vector3).y > h - 0.001:
			orlo.append(basso[i])
	if orlo.size() == 2:
		_quad(st["graniglia"], [orlo[0] + vn * 0.08, orlo[1] + vn * 0.08, orlo[1] - vn, orlo[0] - vn], Vector3.UP)
		var su := Vector3.UP * 0.05
		_quad(st["graniglia"], [orlo[0] + vn * 0.08, orlo[1] + vn * 0.08, orlo[1] + vn * 0.08 - su, orlo[0] + vn * 0.08 - su], verso)


## Quanto è alto il pieno sotto il vetro: [constant PARAPETTO], o fin sopra il tetto della galleria di servizio che ci sta
## dietro.
func _parapetto(m: float, lato: float) -> float:
	for o in ostacoli:
		if o["tipo"] == "galleria" and float(o["lato"]) == lato and m > float(o["s"]) - GALLERIA_BOCCA - 0.6 \
				and m < float(o["s"]) + float(o["lungo"]) + GALLERIA_BOCCA + 0.6:
			return GALLERIA_ALTA + 0.25
	return PARAPETTO


## Il sotto del tunnel visto da fuori (dagli altri rami): una pancia liscia sotto le banchine e il canale.
func _pancia(st: SurfaceTool, pa: Vector3, ra: Vector3, pb: Vector3, rb: Vector3, fa: float, fb: float) -> void:
	var f := muro + spessore
	var g := canale + 0.6
	var pr := [[Vector2(-f, piano), Vector2(-g, -0.7), Vector2(-1, -1)], [Vector2(-g, -0.7), Vector2(g, -0.7), Vector2(0, -1)],
			[Vector2(g, -0.7), Vector2(f, piano), Vector2(1, -1)]]
	for z in pr:
		var a: Vector2 = z[0]
		var b: Vector2 = z[1]
		var ya := func(v: Vector2, fo: float) -> Vector2: return v if v.y < -5.0 else Vector2(v.x, fo + v.y)
		_quad(st, [_al(pa, ra, ya.call(a, fa)), _al(pa, ra, ya.call(b, fa)), _al(pb, rb, ya.call(b, fb)), _al(pb, rb, ya.call(a, fb))],
				ra * (z[2] as Vector2).x + Vector3.UP * (z[2] as Vector2).y)


## La fine del pezzo [param pezzo]: le teste dei crolli, la porta, le mesh, il corpo e l'acqua.
func _pezzo_fine(pezzo: Dictionary) -> void:
	var nodo: Node3D = pezzo["nodo"]
	var st: Dictionary = pezzo["st"]
	var facce: PackedVector3Array = pezzo["facce"]
	var s0: float = pezzo["s0"]
	var s1: float = pezzo["s1"]
	# le teste della banchina dove comincia e finisce un crollo (la banchina tagliata, dal fondo al piano)
	for o in ostacoli:
		if not o["tipo"] in ["crollo", "galleria"]:
			continue
		for sc: float in [float(o["s"]), float(o["s"]) + float(o["lungo"])]:
			if sc < s0 or sc >= s1:
				continue
			var lato: float = o["lato"]
			var p := punto(sc)
			var r := destra(sc)
			var verso := direzione(sc) * (1.0 if sc == float(o["s"]) else -1.0)
			var q := [_al(p, r, Vector2(lato * canale, fondo)), _al(p, r, Vector2(lato * muro, fondo)),
					_al(p, r, Vector2(lato * muro, piano)), _al(p, r, Vector2(lato * canale, piano))]
			_quad(st["graniglia"], q, verso)
			_facce_quad(facce, q)
			# (e la testa del gradino continuo, tagliato col crollo: i due scalini)
			for sc_g in [[canale - GRADINO_LARGO, canale - GRADINO_LARGO * 0.5, fondo + GRADINO_BASSO],
					[canale - GRADINO_LARGO * 0.5, canale, fondo + GRADINO_SU]]:
				var qg := [_al(p, r, Vector2(lato * float(sc_g[0]), fondo)), _al(p, r, Vector2(lato * float(sc_g[1]), fondo)),
						_al(p, r, Vector2(lato * float(sc_g[1]), float(sc_g[2]))), _al(p, r, Vector2(lato * float(sc_g[0]), float(sc_g[2])))]
				_quad(st["mosaico"], qg, verso)
				_facce_quad(facce, qg)
	if s0 <= PORTA_S and PORTA_S < s1:
		_passaggio_porta(st, facce)
	for k in st:
		var mi := MeshInstance3D.new()
		mi.name = "struttura_" + k     # (architettura per il controllo di posizionamento: muri e pavimenti)
		mi.mesh = (st[k] as SurfaceTool).commit()
		if mi.mesh.get_surface_count() == 0:
			mi.free()
			continue
		match k:
			"mosaico": mi.material_override = mat_mosaico
			"graniglia": mi.material_override = mat_graniglia
			"vetro", "guscio":
				mi.material_override = MareFuori.materiale(k)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
				mi.set_meta(&"voluto", "vetrata e guscio del tunnel: architettura")
		nodo.add_child(mi)
	if not vetrate.is_empty():
		MareFuori.costole(self, nodo, s0, s1)
	_corpo(nodo, facce)
	_acqua(nodo, s0, s1)


## Le quote lungo la strada delle sezioni di un pezzo: ogni [constant PASSO_SEZIONE] metri, più i bordi delle
## aperture e dei crolli.
func _sezioni(s0: float, s1: float) -> PackedFloat32Array:
	var bordi: Array = []
	for a in _aperture():
		bordi.append_array([float(a[0]), float(a[1])])
	for o in ostacoli:
		if o["tipo"] in ["crollo", "galleria"]:
			bordi.append_array([float(o["s"]), float(o["s"]) + float(o["lungo"])])
	var out: Array = []
	var s := s0
	while s < s1 - 0.001:
		out.append(s)
		s += PASSO_SEZIONE
	out.append(s1)
	for b in bordi:
		if b > s0 + 0.001 and b < s1 - 0.001:
			out.append(b)
	out.sort()
	var pulito := PackedFloat32Array()
	for v in out:
		if pulito.is_empty() or v - pulito[pulito.size() - 1] > 0.01:
			pulito.append(v)
	return pulito


## Il passaggio dalla porta del bacino (nel muro della sala delle condotte, x 40,4) al tunnel: pavimento, fianchi
## e soffitto, lunghi quanto lo spessore fra i due muri.
const MURO_CONDOTTE_X := 40.4
func _passaggio_porta(st: Dictionary, facce: PackedVector3Array) -> void:
	var p := punto(PORTA_S)
	var r := destra(PORTA_S)
	var d := direzione(PORTA_S)
	var a := _al(p, r, Vector2(-muro, 0.0))                 # sul muro del tunnel
	var verso_fuori := -r                                    # verso la sala delle condotte
	# (fino al muro ovest della sala delle condotte, che nel gioco sta a x 40,4: inseguimento_proposte.py, X0_GIOCO.
	# Finiva a x 40: fra i due restavano 40 cm senza pavimento, soffitto e fianchi, e dalla porta si vedeva fuori dal
	# livello; segnalazione dell'utente sulla v0.3.14)
	var lungo := MURO_CONDOTTE_X - a.x if absf(verso_fuori.x) > 0.5 else 0.8
	var b := a + verso_fuori * (lungo + 0.02)
	var h := d * PORTA_LARGA * 0.5
	var y0 := Vector3.UP * piano
	var y1 := Vector3.UP * (piano + PORTA_ALTA)
	var pezzi := [
		[[a - h + y0, b - h + y0, b + h + y0, a + h + y0], "graniglia", Vector3.UP],
		[[a - h + y1, a + h + y1, b + h + y1, b - h + y1], "mosaico", Vector3.DOWN],
		[[a - h + y0, a - h + y1, b - h + y1, b - h + y0], "mosaico", d],
		[[a + h + y0, b + h + y0, b + h + y1, a + h + y1], "mosaico", -d],
	]
	for pz in pezzi:
		_quad(st[pz[1]], pz[0], pz[2])
		_facce_quad(facce, pz[0])


## Il pelo dell'acqua del canale da [param s0] a [param s1] (una striscia col materiale del fiume) e i volumi
## d'acqua per il giocatore (passi, guado) e per lo zaino (si aspira dove si vuole, l'acqua non finisce).
## Niente WaterBody: con la testa fuori dall'acqua la vista resta quella normale.
func _acqua(nodo: Node3D, s0: float, s1: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sez := _sezioni(s0, s1)
	for j0 in sez.size() - 1:
		var s: float = sez[j0]
		var t: float = sez[j0 + 1]
		var mm := (s + t) * 0.5
		# dove la banchina è crollata l'acqua arriva al muro
		var wl := (muro if _lato(mm, -1.0)["crollo"] else canale) - 0.01
		var wr := (muro if _lato(mm, 1.0)["crollo"] else canale) - 0.01
		var pa := punto(s)
		var pb := punto(t)
		var ra := destra(s)
		var rb := destra(t)
		var q := [pa - ra * wl, pa + ra * wr, pb + rb * wr, pb - rb * wl]
		for j in 4:
			q[j].y = acqua
		var uv := [Vector2(0, s / 5.0), Vector2(1, s / 5.0), Vector2(1, t / 5.0), Vector2(0, t / 5.0)]
		var n: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[3] as Vector3) - q[0])
		var ordine := [0, 2, 1, 0, 3, 2] if n.y > 0.0 else [0, 1, 2, 0, 2, 3]
		for idx in ordine:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[idx])
			st.add_vertex(q[idx])
	var mi := MeshInstance3D.new()
	mi.name = "Acqua"
	mi.mesh = st.commit()
	mi.material_override = mat_acqua
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(mi)
	# i volumi: scatole lunghe 4 m lungo il canale, dal fondo al pelo
	var s2 := s0
	while s2 < s1 - 0.001:
		var t2 := minf(s2 + 4.0, s1)
		var m := (s2 + t2) * 0.5
		var c := punto(m)
		var fondo_qui := minf(fondo_a(s2), fondo_a(t2))
		var wl := muro if (_lato(s2 + 0.01, -1.0)["crollo"] or _lato(t2 - 0.01, -1.0)["crollo"]) else canale
		var wr := muro if (_lato(s2 + 0.01, 1.0)["crollo"] or _lato(t2 - 0.01, 1.0)["crollo"]) else canale
		var vol := WaterVolume.new()
		vol.name = "Canale_%d" % int(m)
		vol.velocita_guado = velocita_guado
		vol.velocita_guado_accovacciato = VELOCITA_GUADO_ACCOVACCIATO
		vol.senza_salto = true
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(wl + wr, acqua - fondo_qui, t2 - s2 + 0.3)
		cs.shape = b
		vol.add_child(cs)
		nodo.add_child(vol)
		var cc := c + destra(m) * (wr - wl) * 0.5
		vol.global_transform = Transform3D(Basis.looking_at(direzione(m), Vector3.UP), Vector3(cc.x, (acqua + fondo_qui) * 0.5, cc.z))
		s2 = t2


## La testa del tunnel: il muro di fondo dietro la presa, con la porta del bacino nel muro est.
func _testa() -> void:
	var nodo := Node3D.new()
	nodo.name = "Testa"
	add_child(nodo)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var facce := PackedVector3Array()
	var s := -TESTA
	var p := punto(s)
	var r := destra(s)
	var d := direzione(s)
	# il muro di testa: chiude la sezione (dalla quota del fondo della presa alla volta), guarda verso l'approdo
	var pts := [Vector2(-muro, PRESA_FONDO), Vector2(muro, PRESA_FONDO), Vector2(muro, imposta)]
	var seg := 12
	for k in range(1, seg):
		var a := PI * float(k) / seg
		pts.append(Vector2(cos(a) * muro, imposta + sin(a) * (chiave - imposta)))
	pts.append(Vector2(-muro, imposta))
	var tri := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	for k in range(0, tri.size(), 3):
		var t := [_al(p, r, pts[tri[k]]), _al(p, r, pts[tri[k + 1]]), _al(p, r, pts[tri[k + 2]])]
		_tri(st, t, d)
		facce.append_array(PackedVector3Array(t))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_mosaico
	nodo.add_child(mi)
	_corpo(nodo, facce)


## Il fondo del canale a [param s]: la presa profonda in testa (lei sale da lì), poi l'acqua al ginocchio.
func fondo_a(s: float) -> float:
	if s < PRESA_FINO:
		return lerpf(PRESA_FONDO, fondo, clampf((s + 0.5) / (PRESA_FINO + 0.5), 0.0, 1.0))
	return fondo


## La fine del tunnel: il muro di fondo con la porta del portello in alto (la soglia a [constant SOGLIA] sopra le
## banchine), il ballatoio davanti con la scala dalla banchina sinistra, la camera stagna dietro, il portello col
## volantino.
func _fine() -> void:
	var nodo := Node3D.new()
	nodo.name = "Approdo"
	add_child(nodo)
	var st := {"mosaico": SurfaceTool.new(), "graniglia": SurfaceTool.new()}
	for k in st:
		(st[k] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var facce := PackedVector3Array()
	var L := lunghezza()
	var p := punto(L)
	var r := destra(L)
	var d := direzione(L)
	var sg := piano + SOGLIA
	# il muro di fondo: la sagoma della sezione (fondo, muri, volta) meno la porta. Tagliata in due a metà della porta,
	# così ogni metà ha la porta sul bordo (niente buchi da triangolare)
	var sagoma := [Vector2(-muro, fondo), Vector2(muro, fondo), Vector2(muro, imposta)]
	for k in range(1, 24):
		var a := PI * float(k) / 24
		sagoma.append(Vector2(cos(a) * muro, imposta + sin(a) * (chiave - imposta)))
	sagoma.append(Vector2(-muro, imposta))
	var px1 := PORTA_SX + PORTELLO_LARGO
	# (il buco nel muro è grande quanto il telaio del portello, che lo riempie)
	var porta := PackedVector2Array()
	for q in sagoma_portello(TELAIO):
		porta.append(Vector2(q.x, sg + q.y))
	for meta: float in [-1.0, 1.0]:
		var mezza := PackedVector2Array([Vector2(0, fondo - 1.0), Vector2(meta * (muro + 1.0), fondo - 1.0),
				Vector2(meta * (muro + 1.0), chiave + 1.0), Vector2(0, chiave + 1.0)])
		for parte in Geometry2D.intersect_polygons(PackedVector2Array(sagoma), mezza):
			for poly in Geometry2D.clip_polygons(parte, porta):
				if Geometry2D.is_polygon_clockwise(poly) and poly.size() < 3:
					continue
				var tri := Geometry2D.triangulate_polygon(poly)
				for k in range(0, tri.size(), 3):
					var t := [_al(p, r, poly[tri[k]]), _al(p, r, poly[tri[k + 1]]), _al(p, r, poly[tri[k + 2]])]
					_tri(st["mosaico"], t, -d)
					facce.append_array(PackedVector3Array(t))
	# la camera stagna dietro il muro: il primo tratto com'era (CAMERA_TRATTO m, largo 2,8, col portello, il volantino e
	# il posto del giocatore), poi la stanza dove aspettano i bambini (build 0.5.0, il finale): più larga
	# ([member stanza_mezza] per parte) e lunga fino a [member stanza_fondo] dal portello, stesso soffitto. Pavimento
	# di graniglia alla soglia, muri e soffitto a mosaico; il fondo resta al buio
	var cl := CAMERA_TRATTO
	var ca := CAMERA_ALTA
	var cm := CAMERA_MEZZA
	var sm := stanza_mezza
	var c0 := p
	var c1 := p + d * cl
	var c2 := p + d * stanza_fondo
	var muro4 := func(a: Vector3, u0: float, b: Vector3, u1: float, v0: float, v1: float) -> Array:
		return [_al(a, r, Vector2(u0, v0)), _al(b, r, Vector2(u1, v0)), _al(b, r, Vector2(u1, v1)), _al(a, r, Vector2(u0, v1))]
	var cam := [
		# il primo tratto: pavimento, soffitto, i due fianchi
		[[_al(c0, r, Vector2(-cm, sg)), _al(c1, r, Vector2(-cm, sg)), _al(c1, r, Vector2(cm, sg)), _al(c0, r, Vector2(cm, sg))], "graniglia", Vector3.UP],
		[[_al(c0, r, Vector2(-cm, sg + ca)), _al(c1, r, Vector2(-cm, sg + ca)), _al(c1, r, Vector2(cm, sg + ca)), _al(c0, r, Vector2(cm, sg + ca))], "mosaico", Vector3.DOWN],
		[[_al(c0, r, Vector2(-cm, sg)), _al(c1, r, Vector2(-cm, sg)), _al(c1, r, Vector2(-cm, sg + ca)), _al(c0, r, Vector2(-cm, sg + ca))], "mosaico", r],
		[[_al(c0, r, Vector2(cm, sg)), _al(c1, r, Vector2(cm, sg)), _al(c1, r, Vector2(cm, sg + ca)), _al(c0, r, Vector2(cm, sg + ca))], "mosaico", -r],
		# la stanza: pavimento, soffitto, i due fianchi, il fondo, e i due pezzi di muro ai lati del primo tratto
		[[_al(c1, r, Vector2(-sm, sg)), _al(c2, r, Vector2(-sm, sg)), _al(c2, r, Vector2(sm, sg)), _al(c1, r, Vector2(sm, sg))], "graniglia", Vector3.UP],
		[[_al(c1, r, Vector2(-sm, sg + ca)), _al(c2, r, Vector2(-sm, sg + ca)), _al(c2, r, Vector2(sm, sg + ca)), _al(c1, r, Vector2(sm, sg + ca))], "mosaico", Vector3.DOWN],
		[muro4.call(c1, -sm, c2, -sm, sg, sg + ca), "mosaico", r],
		[muro4.call(c1, sm, c2, sm, sg, sg + ca), "mosaico", -r],
		[muro4.call(c2, -sm, c2, sm, sg, sg + ca), "mosaico", -d],
		[muro4.call(c1, -sm, c1, -cm, sg, sg + ca), "mosaico", d],
		[muro4.call(c1, cm, c1, sm, sg, sg + ca), "mosaico", d],
	]
	for pz in cam:
		_quad(st[pz[1]], pz[0], pz[2])
		_facce_quad(facce, pz[0])
	# il muro dalla parte della camera, attorno al telaio (tagliato in due a metà della porta)
	for meta: float in [-1.0, 1.0]:
		var mezza := PackedVector2Array([Vector2(0.0, sg), Vector2(meta * cm, sg), Vector2(meta * cm, sg + ca), Vector2(0.0, sg + ca)])
		for poly in Geometry2D.clip_polygons(mezza, porta):
			var tri := Geometry2D.triangulate_polygon(poly)
			for k in range(0, tri.size(), 3):
				# (1 cm dentro la camera, nello spessore del telaio: nello stesso piano del muro di fondo il suo retro si vedeva
				# dal tunnel a tratti, collaudo D3)
				var tc := [_al(c0 + d * 0.01, r, poly[tri[k]]), _al(c0 + d * 0.01, r, poly[tri[k + 1]]), _al(c0 + d * 0.01, r, poly[tri[k + 2]])]
				_tri(st["mosaico"], tc, d)
				facce.append_array(PackedVector3Array(tc))
	# il pontile davanti al muro di fondo, dalla scala fino a PONTILE_FINO dall'asse, e la soglia d'acciaio davanti alla
	# porta (spessi 20 cm, a sbalzo dal muro), poi la scala lungo il muro sinistro
	var b0 := p - d * BALLATOIO
	var pezzi_pontile := [[-muro, PONTILE_FINO, BALLATOIO], [PONTILE_FINO, px1 + 0.2, SOGLIA_PROFONDA]]
	for pz in pezzi_pontile:
		var u0: float = pz[0]
		var u1: float = pz[1]
		var q0 := p - d * float(pz[2])
		var facce_p := [
			[[_al(q0, r, Vector2(u0, sg)), _al(p, r, Vector2(u0, sg)), _al(p, r, Vector2(u1, sg)), _al(q0, r, Vector2(u1, sg))], Vector3.UP],
			[[_al(q0, r, Vector2(u0, sg - 0.2)), _al(p, r, Vector2(u0, sg - 0.2)), _al(p, r, Vector2(u1, sg - 0.2)), _al(q0, r, Vector2(u1, sg - 0.2))], Vector3.DOWN],
			[[_al(q0, r, Vector2(u0, sg - 0.2)), _al(q0, r, Vector2(u1, sg - 0.2)), _al(q0, r, Vector2(u1, sg)), _al(q0, r, Vector2(u0, sg))], -d],
			[[_al(q0, r, Vector2(u1, sg - 0.2)), _al(p, r, Vector2(u1, sg - 0.2)), _al(p, r, Vector2(u1, sg)), _al(q0, r, Vector2(u1, sg))], r],
		]
		# (la testa del pontile verso l'asse, dove il pontile è più profondo della soglia)
		if u1 == PONTILE_FINO:
			facce_p[3] = [[_al(q0, r, Vector2(u1, sg - 0.2)), _al(p - d * SOGLIA_PROFONDA, r, Vector2(u1, sg - 0.2)),
					_al(p - d * SOGLIA_PROFONDA, r, Vector2(u1, sg)), _al(q0, r, Vector2(u1, sg))], r]
		for fp in facce_p:
			_quad(st["graniglia"], fp[0], fp[1])
			_facce_quad(facce, fp[0])
	# le mensole d'acciaio sotto il pontile, lontano dall'asse (oltre 2,1 m: lì sotto ci sono i tentacoli di lei)
	for um: float in [-2.6, -4.6]:
		for k in 3:
			var lk := BALLATOIO * (1.0 - 0.3 * k) - 0.05
			# (tre gradoni di graniglia sotto il pontile, sempre più corti verso il basso: il più basso a 2,05 m sopra la
			# banchina)
			_scatola(st["graniglia"], facce, _al(p - d * (lk * 0.5), r, Vector2(um, sg - 0.2 - 0.125 - 0.25 * k + 0.0005)), r, d,
					Vector3(0.12, 0.25, lk))
	var gradini := 12
	var alzata := SOGLIA / gradini
	for k in gradini:
		var sk := L - BALLATOIO - (gradini - k) * 0.32 + 0.16
		var pk := punto(sk)
		var rk := destra(sk)
		var alto := alzata * (k + 1)
		# (a filo del muro e del pavimento, 2 mm più in qua: le facce sulla stessa superficie del muro si confondevano)
		_scatola(st["graniglia"], facce, _al(pk, rk, Vector2(-muro + 0.502, piano + alto * 0.5 + 0.001)), rk, direzione(sk), Vector3(0.996, alto - 0.002, 0.32))
	# il corrimano della scala e del ballatoio dalla parte del vuoto (la vasca): pali e tubo
	var corr := _mat_ferro()
	for k in range(0, gradini + 1, 2):
		var sk := L - BALLATOIO - (gradini - k) * 0.32
		var pk := punto(sk)
		var base := _al(pk, destra(sk), Vector2(-muro + 0.95, piano + alzata * float(k)))
		_palo(nodo, base, base + Vector3.UP * 1.0, 0.025, corr)
	# (lungo il bordo del pontile verso il canale, e sulla sua testa fino a 0,8 m dal muro: di lì si va alla porta)
	var p_ball := [_al(b0, r, Vector2(-muro + 0.95, sg)), _al(b0, r, Vector2(PONTILE_FINO - 0.05, sg)),
			_al(p - d * 0.8, r, Vector2(PONTILE_FINO - 0.05, sg))]
	for q in p_ball:
		_palo(nodo, q, q + Vector3.UP * 1.0, 0.025, corr)
	_palo(nodo, p_ball[0] + Vector3.UP * 1.0, p_ball[1] + Vector3.UP * 1.0, 0.025, corr)
	_palo(nodo, p_ball[1] + Vector3.UP * 1.0, p_ball[2] + Vector3.UP * 1.0, 0.025, corr)
	var su0 := _al(punto(L - BALLATOIO - gradini * 0.32), destra(L - BALLATOIO - gradini * 0.32), Vector2(-muro + 0.95, piano + 1.0))
	_palo(nodo, su0, p_ball[0] + Vector3.UP * 1.0, 0.025, corr)
	for k in st:
		var mi := MeshInstance3D.new()
		mi.name = "struttura_" + k     # (architettura per il controllo di posizionamento: muri e pavimenti)
		mi.mesh = (st[k] as SurfaceTool).commit()
		mi.material_override = mat_mosaico if k == "mosaico" else mat_graniglia
		nodo.add_child(mi)
	_corpo(nodo, facce)
	# il resto un passo per volta, nello stesso ordine (tutto insieme erano 33-39 ms, TORRE_TEMPI del 9 novembre)
	aggiungi_passi([_portello.bind(nodo, p, r, d, sg),
		# le luci: la lampada sopra il portello dalla parte del tunnel, e una piccola nella camera sul volantino
		# (sul muro destro, sotto l'imposta della volta: sul sinistro c'è la scala, e sopra la scala ci si passa)
		_lampada.bind(nodo, L - BALLATOIO - 2.0, 1.0, piano + 3.5, 4.0),
		# una sul muro sinistro appena prima della scala, che la illumina dal basso (le lampade del tunnel lì finiscono)
		_lampada.bind(nodo, L - BALLATOIO - 12 * 0.32 - 1.2, -1.0, piano + 3.0, 3.5),
		_fine_luci.bind(nodo, p, r, d, sg)])


## Le ultime luci della fine (dopo [method _fine]).
func _fine_luci(nodo: Node3D, p: Vector3, r: Vector3, d: Vector3, sg: float) -> void:
	# e una sul muro di fondo sopra il pontile, dalla parte della scala (2,4 m sopra il pontile): la scala e il
	# ballatoio si devono vedere senza torcia
	var lf := (load("res://assets/enigma_acquari/lampada_gabbia.glb") as PackedScene).instantiate() as Node3D
	nodo.add_child(lf)
	lf.global_position = _al(p, r, Vector2(-3.2, sg + 2.4)) - d * 0.05
	lf.look_at(lf.global_position - d * 2.0, Vector3.UP)
	lf.rotate_object_local(Vector3.UP, PI)
	_a_filo_del_muro(lf, -d)
	var gf := lf.find_child("globo", true, false) as MeshInstance3D
	if gf:
		gf.material_override = _mat_globo()
	var of := OmniLight3D.new()
	of.light_color = Color(1.0, 0.76, 0.5)
	of.light_energy = 3.5 * LAMPADE_TONDE
	of.omni_range = 9.0
	of.omni_attenuation = 1.3
	nodo.add_child(of)
	of.global_position = lf.global_position - d * 0.4
	var lc := OmniLight3D.new()
	lc.light_color = Color(1.0, 0.86, 0.66)
	lc.light_energy = 1.6
	lc.omni_range = 4.0
	nodo.add_child(lc)
	lc.global_position = _al(p + d * 1.6, r, Vector2(0.0, sg + 2.2))
	# la lampada della stanza dei bambini (build 0.5.0): sul muro che chiude la stanza accanto al primo tratto, dalla
	# parte del bambino col cubo, a 2,1 m; guarda nella stanza
	var ls := (load("res://assets/enigma_acquari/lampada_gabbia.glb") as PackedScene).instantiate() as Node3D
	ls.name = "LampadaStanza"
	nodo.add_child(ls)
	ls.global_position = _al(p + d * CAMERA_TRATTO, r, Vector2(-(CAMERA_MEZZA + 0.4), sg + 2.35)) + d * 0.05
	ls.look_at(ls.global_position + d * 2.0, Vector3.UP)
	ls.rotate_object_local(Vector3.UP, PI)
	_a_filo_del_muro(ls, d)
	var gs := ls.find_child("globo", true, false) as MeshInstance3D
	if gs:
		gs.material_override = _mat_globo()
	# (la sua luce è un cono debole verso i due davanti, il bambino col cubo più di tutti, anche quando viene avanti a
	# porgere il foglio; il fondo della stanza resta al buio)
	var os := SpotLight3D.new()
	os.name = "LuceStanza"
	os.light_color = Color(1.0, 0.8, 0.58)
	os.light_energy = stanza_luce
	os.spot_range = stanza_luce_raggio
	os.spot_angle = stanza_luce_cono
	os.spot_angle_attenuation = 0.6
	os.spot_attenuation = 0.6
	os.shadow_enabled = true
	nodo.add_child(os)
	var mira := _al(p + d * stanza_luce_mira.y, r, Vector2(stanza_luce_mira.x, sg + 0.75))
	# (davanti al globo della lampada, che non fa ombra alla sua luce: dentro il globo il cono restava al buio)
	for g in ls.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	os.look_at_from_position(ls.global_position + d * 0.4 - Vector3.UP * 0.05, mira, Vector3.UP)


## Un palo (o un tubo) di ferro da [param a] a [param b].
func _palo(nodo: Node3D, a: Vector3, b: Vector3, raggio: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = raggio
	cm.bottom_radius = raggio
	cm.height = a.distance_to(b)
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = m
	nodo.add_child(mi)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.global_transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	# (le ringhiere fermano chi cammina: la collisione del palo, un cilindro come la mesh)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Layers.WORLD
	mi.add_child(corpo)
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = raggio
	cil.height = cm.height
	cs.shape = cil
	corpo.add_child(cs)


## Il portello da sottomarino nella porta in alto del muro di fondo, come quello approvato del fiume B (assets_src/
## fiume_lento/meshy/portello): quasi tondo (l'arco in alto, gli angoli in basso arrotondati, alto 2,05 m perché ci si
## passi in piedi), d'acciaio grigio-verde sbiadito, il telaio rivettato attorno alla porta, il battente con l'oblò
## dal bordo d'ottone in mezzo (lì lei sbatte la faccia) e il volantino rosso sotto, dalla parte della camera,
## illuminato. Il battente è più grande della porta e si chiude contro il telaio dalla parte della camera (niente
## fessure). Aperto nella camera stagna; dalla camera con E si chiude: il battente gira sulle cerniere, il volantino
## gira (in senso orario, per serrare) restando attaccato al battente, e lei ci sbatte contro (vedi [method _finale]).
## Coordinate della porta: u lungo il muro dall'asse (destra), v dalla soglia in su, z verso il tunnel.
func _portello(nodo: Node3D, p: Vector3, r: Vector3, d: Vector3, sg: float) -> void:
	# (l'acciaio grigio-azzurro sbiadito del portello approvato)
	var acciaio: Material = _pelle_portello("vernice", Color(0.42, 0.485, 0.50), 0.055)
	if acciaio == null:
		acciaio = _mat("acciaio_portello", Color(0.46, 0.53, 0.55), 0.55, 0.35)
	var porta_xf := Transform3D(Basis(r, Vector3.UP, -d), _al(p, r, Vector2(0.0, sg)))
	# il telaio: una corona larga TELAIO attorno alla porta, da TELAIO_DIETRO dietro il muro (camera) a TELAIO_DAVANTI
	# davanti (tunnel); il muro ha il buco grande quanto la corona
	var telaio := Node3D.new()
	telaio.name = "Telaio"
	nodo.add_child(telaio)
	telaio.global_transform = porta_xf
	var t_st := SurfaceTool.new()
	t_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t_facce := PackedVector3Array()
	_lastra_bucata(t_st, t_facce, sagoma_portello(TELAIO), sagoma_portello(0.0), 0.0, -TELAIO_DIETRO, TELAIO_DAVANTI)
	var tm := MeshInstance3D.new()
	tm.name = "TelaioPortello"
	tm.mesh = t_st.commit()
	tm.material_override = acciaio
	telaio.add_child(tm)
	_corpo(telaio, t_facce)
	# i rivetti del telaio, sulle due facce (teste a mezza sfera appoggiate alla faccia)
	_rivetti(telaio, sagoma_portello(TELAIO * 0.5), TELAIO_DAVANTI, 1.0, acciaio)
	# i quattro serraggi sul telaio dalla parte del tunnel, come nel portello approvato: due sull'arco, due sui fianchi
	var cy := PORTELLO_ALTO - PORTELLO_LARGO * 0.5
	var w := PORTELLO_LARGO * 0.5 + TELAIO * 0.5
	for pos: Vector2 in [Vector2(cos(PI * 0.25) * w, cy + sin(PI * 0.25) * w), Vector2(-cos(PI * 0.25) * w, cy + sin(PI * 0.25) * w),
			Vector2(w, 0.55), Vector2(-w, 0.55)]:
		var serr := MeshInstance3D.new()
		serr.name = "Serraggio"
		var sb := BoxMesh.new()
		sb.size = Vector3(0.08, 0.13, 0.035)
		serr.mesh = sb
		serr.material_override = acciaio
		telaio.add_child(serr)
		# (appoggiato alla faccia del telaio, girato lungo il bordo)
		serr.position = Vector3(pos.x, pos.y, TELAIO_DAVANTI + 0.0175)
		serr.rotation.z = atan2(pos.y - cy, pos.x) if pos.y > cy else 0.0
	# (dalla parte della camera fuori dal battente chiuso, che copre il telaio per BATTENTE_DI)
	_rivetti(telaio, sagoma_portello(TELAIO * 0.78), -TELAIO_DIETRO, -1.0, acciaio)
	# il battente gira sulle cerniere: il perno è il loro asse, sul lato sinistro della porta, dietro il telaio
	var px := -(PORTELLO_LARGO * 0.5 + BATTENTE_DI + 0.04)     # (l'asse 4 cm fuori dal bordo del battente)
	var pz := -TELAIO_DIETRO - BATTENTE_SPESSO * 0.5
	var perno := Node3D.new()
	perno.name = "PortelloPerno"
	nodo.add_child(perno)
	perno.global_transform = porta_xf * Transform3D(Basis.IDENTITY, Vector3(px, 0.0, pz))
	# il battente: la sagoma della porta allargata di BATTENTE_DI (copre il telaio dalla parte della camera), spessa
	# BATTENTE_SPESSO, col buco dell'oblò; nelle coordinate del perno (x = u - px, z = z - pz)
	var ox := -px                                               # l'oblò, sull'asse
	var cerchio := PackedVector2Array()
	for k in 32:
		var a := TAU * float(k) / 32.0
		cerchio.append(Vector2(ox + cos(a) * OBLO_R, OBLO_Y + sin(a) * OBLO_R))
	var sagoma_b := PackedVector2Array()
	for q in sagoma_portello(BATTENTE_DI, 0.0):
		sagoma_b.append(Vector2(q.x - px, maxf(q.y, 0.01)))
	var b_st := SurfaceTool.new()
	b_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b_facce := PackedVector3Array()
	var mezzo := BATTENTE_SPESSO * 0.5
	_lastra_bucata(b_st, b_facce, sagoma_b, cerchio, ox, -mezzo, mezzo)
	var battente := AnimatableBody3D.new()
	battente.name = "Battente"
	battente.collision_layer = Layers.WORLD
	battente.sync_to_physics = false
	perno.add_child(battente)
	var lastra := MeshInstance3D.new()
	lastra.name = "Lastra"
	lastra.mesh = b_st.commit()
	if Superfici.NUOVE:
		lastra.mesh = Superfici.conbordi(lastra.mesh)      # (la ruggine parte dagli spigoli: bordo e oblò)
	lastra.material_override = acciaio
	battente.add_child(lastra)
	var b_cs := CollisionShape3D.new()
	var b_forma := ConcavePolygonShape3D.new()
	b_forma.set_faces(b_facce)
	b_cs.shape = b_forma
	battente.add_child(b_cs)
	# i rivetti del battente lungo il bordo, dalla parte della camera
	var giro_rivetti := PackedVector2Array()
	for q in sagoma_portello(BATTENTE_DI - 0.05, -0.05):
		giro_rivetti.append(Vector2(q.x - px, q.y))
	var ferro: Material = _pelle_portello("ruggine", Color(0.36, 0.23, 0.15), 0.0)
	if ferro == null:
		ferro = acciaio
	_rivetti(perno, giro_rivetti, -mezzo, -1.0, ferro)
	# le due cerniere sull'asse del perno, raggio 4 cm: toccano il bordo del battente e la faccia del telaio dalla parte
	# della camera
	for yc: float in [0.35, PORTELLO_ALTO - 0.45]:
		var cern := MeshInstance3D.new()
		cern.name = "Cerniera"
		var cmh := CylinderMesh.new()
		cmh.top_radius = 0.04
		cmh.bottom_radius = 0.04
		cmh.height = 0.24
		cern.mesh = cmh
		cern.material_override = ferro
		cern.position = Vector3(0.0, yc, 0.0)
		perno.add_child(cern)
	var vetro := MeshInstance3D.new()
	var vm := CylinderMesh.new()
	# (un filo più stretto del buco, che è un poligono di 32 lati: così il bordo del vetro tocca senza entrare)
	vm.top_radius = OBLO_R * cos(PI / 32.0) - 0.001
	vm.bottom_radius = OBLO_R * cos(PI / 32.0) - 0.001
	vm.height = 0.02
	vm.radial_segments = 24
	vetro.mesh = vm
	vetro.material_override = _mat_vetro_oblo()
	vetro.rotation_degrees.x = 90
	vetro.position = Vector3(ox, OBLO_Y, 0.0)
	perno.add_child(vetro)
	for lato: float in [-1.0, 1.0]:
		var an := MeshInstance3D.new()
		var tom := TorusMesh.new()
		tom.inner_radius = OBLO_R - 0.01
		tom.outer_radius = OBLO_R + 0.07
		an.mesh = tom
		an.material_override = _mat_ottone()
		an.rotation_degrees.x = 90
		# (la cornice d'ottone sulla faccia del battente, a 2 mm)
		an.position = Vector3(ox, OBLO_Y, lato * (mezzo + 0.04 + 0.002))
		perno.add_child(an)
	# il volantino dalla parte della camera (z negativo del perno), sotto l'oblò, illuminato
	var volantino := Node3D.new()
	volantino.name = "Volantino"
	volantino.position = Vector3(ox, VOLANTINO_Y, -mezzo - 0.06)
	perno.add_child(volantino)
	var ruota := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.22
	rm.outer_radius = 0.27
	ruota.mesh = rm
	ruota.material_override = _mat_volantino()
	ruota.rotation_degrees.x = 90
	volantino.add_child(ruota)
	for k in 4:
		var raggio := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.025, 0.46, 0.025)
		raggio.mesh = Superfici.scatola(bm.size) if Superfici.NUOVE else bm as Mesh
		raggio.material_override = _mat_volantino()
		raggio.rotation_degrees.z = 45.0 * k
		volantino.add_child(raggio)
	var mozzo := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.05
	mm.bottom_radius = 0.05
	# (il mozzo va dalla ruota al battente, fino a 2 mm dal battente)
	mm.height = 0.06 - 0.002
	mozzo.mesh = mm
	mozzo.material_override = ferro
	mozzo.rotation_degrees.x = 90
	mozzo.position.z = (0.06 - 0.002) * 0.5
	volantino.add_child(mozzo)
	# aperto: il battente dentro la camera stagna
	perno.rotation_degrees.y += PORTELLO_APERTO
	_perno = perno
	_volantino = volantino
	_perno_chiuso = perno.global_transform.basis.rotated(Vector3.UP, deg_to_rad(-PORTELLO_APERTO))
	# l'interazione: dalla camera, guardando la porta o il battente aperto col volantino. Due zone sottili (collaudo P1:
	# la zona di prima era profonda 0,6 m nella camera e da vicino il raggio ci partiva dentro, senza colpirla): una
	# nel vano della porta, una attorno al battente (si muove con lui)
	var usa := Interactable.new()
	usa.name = "ChiudiPortello"
	usa.prompt = "Chiudi"
	usa.one_shot = true
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(PORTELLO_LARGO, PORTELLO_ALTO, 0.06)
	cs.shape = bx
	usa.add_child(cs)
	nodo.add_child(usa)
	usa.global_transform = Transform3D(Basis(r, Vector3.UP, -d), _al(p + d * 0.04, r, Vector2(0.0, sg + PORTELLO_ALTO * 0.5)))
	usa.interacted.connect(func(_by): chiudi_portello())
	_usa_portello = usa
	var usa_b := Interactable.new()
	usa_b.name = "ChiudiPortelloBattente"
	usa_b.prompt = "Chiudi"
	usa_b.one_shot = true
	var cs_b := CollisionShape3D.new()
	var bx_b := BoxShape3D.new()
	bx_b.size = Vector3(PORTELLO_LARGO + BATTENTE_DI * 2.0, PORTELLO_ALTO, BATTENTE_SPESSO + 0.2)
	cs_b.shape = bx_b
	usa_b.add_child(cs_b)
	perno.add_child(usa_b)
	usa_b.position = Vector3(-px, PORTELLO_ALTO * 0.5, 0.0)
	usa_b.interacted.connect(func(_by): chiudi_portello())
	_usa_battente = usa_b


## La sagoma della porta del portello, quasi tonda: larga PORTELLO_LARGO, alta PORTELLO_ALTO, l'arco in alto e gli
## angoli in basso arrotondati, nelle coordinate della porta (u, v), allargata di [param di] (in basso di
## [param giu], di solito 0: la soglia resta a filo del pavimento). Il verso è antiorario.
static func sagoma_portello(di: float, giu := 0.0) -> PackedVector2Array:
	var w := PORTELLO_LARGO * 0.5 + di
	var rb := 0.15 + di
	var cy := PORTELLO_ALTO - PORTELLO_LARGO * 0.5
	var v0 := -giu
	var out := PackedVector2Array()
	for k in 7:
		var a := -PI * 0.5 + PI * 0.5 * float(k) / 6.0
		out.append(Vector2(w - rb + cos(a) * rb, v0 + rb + sin(a) * rb))
	for k in 25:
		var a := PI * float(k) / 24.0
		out.append(Vector2(cos(a) * w, cy + sin(a) * w))
	for k in 7:
		var a := PI + PI * 0.5 * float(k) / 6.0
		out.append(Vector2(-w + rb + cos(a) * rb, v0 + rb + sin(a) * rb))
	return out


## Una lastra spessa da [param z0] a [param z1] (coordinate locali: x, y nel piano, z lo spessore) col profilo
## [param fuori] meno il [param buco] (tutto dentro): le facce davanti e dietro tagliate in due alla x [param taglio]
## (così ogni metà ha il buco sul bordo e si triangola), i fianchi esterni e quelli del buco.
func _lastra_bucata(st: SurfaceTool, facce: PackedVector3Array, fuori: PackedVector2Array, buco: PackedVector2Array,
		taglio: float, z0: float, z1: float) -> void:
	var b := Rect2(fuori[0], Vector2.ZERO)
	for q in fuori:
		b = b.expand(q)
	var meta := [PackedVector2Array([Vector2(b.position.x - 1.0, b.position.y - 1.0), Vector2(taglio, b.position.y - 1.0),
			Vector2(taglio, b.end.y + 1.0), Vector2(b.position.x - 1.0, b.end.y + 1.0)]),
			PackedVector2Array([Vector2(taglio, b.position.y - 1.0), Vector2(b.end.x + 1.0, b.position.y - 1.0),
			Vector2(b.end.x + 1.0, b.end.y + 1.0), Vector2(taglio, b.end.y + 1.0)])]
	for m in meta:
		for parte in Geometry2D.intersect_polygons(fuori, m):
			for poly in Geometry2D.clip_polygons(parte, buco):
				var tri := Geometry2D.triangulate_polygon(poly)
				for k in range(0, tri.size(), 3):
					for zf: float in [z0, z1]:
						var tt := [Vector3(poly[tri[k]].x, poly[tri[k]].y, zf), Vector3(poly[tri[k + 1]].x, poly[tri[k + 1]].y, zf),
								Vector3(poly[tri[k + 2]].x, poly[tri[k + 2]].y, zf)]
						_tri(st, tt, Vector3(0, 0, 1.0 if zf == z1 else -1.0))
						facce.append_array(PackedVector3Array(tt))
	# i fianchi: fuori con la normale in fuori, il buco con la normale verso il suo centro (tutti e due antiorari)
	for giro in [[fuori, 1.0], [buco, -1.0]]:
		var g: PackedVector2Array = giro[0]
		for k in g.size():
			var e0: Vector2 = g[k]
			var e1: Vector2 = g[(k + 1) % g.size()]
			var e := (e1 - e0).normalized()
			var n := Vector3(e.y, -e.x, 0.0) * float(giro[1])
			var q := [Vector3(e0.x, e0.y, z0), Vector3(e1.x, e1.y, z0), Vector3(e1.x, e1.y, z1), Vector3(e0.x, e0.y, z1)]
			_quad(st, q, n)
			_facce_quad(facce, q)


## I rivetti: teste a mezza sfera ogni 16 cm lungo [param giro] (coordinate locali di [param nodo]), appoggiate alla
## faccia a z [param z] e rivolte verso [param verso] (1: +z, -1: -z); niente rivetti sul bordo basso, nella soglia.
func _rivetti(nodo: Node3D, giro: PackedVector2Array, z: float, verso: float, m: Material) -> void:
	var punti := PackedVector2Array()
	var resto := 0.0
	for k in giro.size():
		var a: Vector2 = giro[k]
		var b: Vector2 = giro[(k + 1) % giro.size()]
		var l := a.distance_to(b)
		var t := resto
		while t < l:
			var q := a.lerp(b, t / l)
			if q.y > 0.08:
				punti.append(q)
			t += 0.16
		resto = t - l
	var testa := SphereMesh.new()
	testa.radius = 0.022
	testa.height = 0.022
	testa.is_hemisphere = true
	testa.radial_segments = 8
	testa.rings = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = testa
	mm.instance_count = punti.size()
	# (la mezza sfera ha la base piatta in y = 0 e la cupola verso +y: girata verso la faccia)
	var giro_b := Basis(Vector3.RIGHT, -PI * 0.5) if verso > 0.0 else Basis(Vector3.RIGHT, PI * 0.5)
	for i in punti.size():
		mm.set_instance_transform(i, Transform3D(giro_b, Vector3(punti[i].x, punti[i].y, z)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Rivetti"
	mmi.multimesh = mm
	mmi.material_override = m
	nodo.add_child(mmi)


var _perno: Node3D
var _volantino: Node3D
var _perno_chiuso: Basis
var _usa_portello: Interactable
var _usa_battente: Interactable
## Dove va il giocatore quando chiude il portello: sull'asse della camera stagna, a questa distanza dalla porta (fuori
## da dove passa il battente, che chiudendosi spazza fino a 1,6 m dalla cerniera; collaudo P1).
const CAMERA_DOVE_GUARDA := 2.2
## Il primo tratto della camera stagna (dal portello): lungo, alto e largo (per parte) come prima della 0.5.0.
const CAMERA_TRATTO := 3.0
const CAMERA_ALTA := 2.75
const CAMERA_MEZZA := 1.4
## La stanza dei bambini dopo il primo tratto (build 0.5.0): fin dove arriva dal portello, e quanto è larga per parte.
@export var stanza_fondo := 9.5
@export var stanza_mezza := 3.2
var _guarda_oblo := false
var finito := false
signal fine_demo


func _mat_vetro_oblo() -> StandardMaterial3D:
	if not _materiali.has("vetro_oblo"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.6, 0.8, 0.85, 0.18)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materiali["vetro_oblo"] = m
	return _materiali["vetro_oblo"]


## Il volantino illuminato: vernice rossa con un filo di luce (si trova subito al buio).
## L'ultima porta del gioco si guarda da vicino: vernice vecchia, scheggiata fino alla ruggine (biblioteca Superfici). Si
## muove col battente, quindi la pelle sta sul modello (proiezione 1).
func _pelle_portello(strato: String, tinta: Color, usura: float) -> Material:
	return Superfici.materiale(strato, "tunnel", {"tinta": tinta, "proiezione": 1, "usura": usura, "sotto": "ruggine", "lucido": -0.10})


func _mat_volantino() -> Material:
	var pelle := _pelle_portello("vernice", Color(0.62, 0.10, 0.07), 0.014)
	if pelle:
		return pelle
	return _mat("volantino", Color(0.75, 0.1, 0.08), 0.45, 0.3, Color(0.9, 0.15, 0.1), 0.6)


## Il giocatore nella camera stagna chiude il portello (scelta 11A): il battente si chiude, il volantino gira per
## serrarlo restando attaccato, poi lei ci sbatte contro con la faccia sull'oblò e la bocca spalancata; nero e
## "FINE DEL CAPITOLO 1" ([signal fine_demo]).
func chiudi_portello() -> void:
	if finito:
		return
	finito = true
	# (il tempo della partita si ferma col portello chiuso: la scena del finale non conta nel riepilogo di ambienti-1;
	# GameState.tempo_fermo è sul loro branch, lavoro/storia-disegni)
	if &"tempo_fermo" in GameState:
		GameState.set(&"tempo_fermo", true)
	for u in [_usa_portello, _usa_battente]:
		if u:
			u.enabled = false
	# il giocatore fa da solo un passo indietro sull'asse della camera, guardando l'oblò, mentre il battente si chiude:
	# così il battente non lo spinge e lo schianto si vede tutto, al centro della vista (collaudo P1)
	var pl := GameState.player
	if pl and is_instance_valid(pl) and _in_camera(pl.global_position):
		pl.input_enabled = false
		pl.velocity = Vector3.ZERO
		var L := lunghezza()
		var dove := punto(L) + direzione(L) * CAMERA_DOVE_GUARDA
		dove.y = pl.global_position.y
		var da_p := pl.global_position
		var oblo := _oblo_chiuso()
		_guarda_oblo = true
		var tp := create_tween()
		tp.tween_method(func(k: float):
			if is_instance_valid(pl):
				pl.global_position = da_p.lerp(dove, k)
				pl.velocity = Vector3.ZERO
				pl.look_at_point(oblo), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tp.finished
	var tw := create_tween()
	var da := _perno.global_transform.basis
	tw.tween_method(func(k: float):
		_perno.global_transform.basis = da.slerp(_perno_chiuso, k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Audio.suona(&"cancello_fine", _volantino.global_position, 0.0, 0.7))
	# il volantino: tre quarti di giro in senso orario visto da chi lo gira (dalla camera, che guarda lungo il +z del
	# perno: lì una rotazione positiva attorno a z si vede oraria)
	if not volantino_a_mano or not is_instance_valid(pl) or not _in_camera(pl.global_position):
		tw.tween_property(_volantino, "rotation:z", TAU * 0.75, 1.3).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(_finale)
		return
	await tw.finished
	await _tre_tirate()
	if is_inside_tree():
		_finale()


## Il portello lo chiudi tu: tre tirate di volantino tenendo il tasto. A ogni giro lei è più vicina: otto metri, quattro, il
## vetro. Se molli il volantino torna indietro; a [constant TIRATE_TETTO] secondi si chiude comunque, e lei non può prendere.
## Falso: gira da solo, come nella 0.6.1.
static var volantino_a_mano := true
const TIRATA := 0.6
## Le mani vere sulla ruota (squadra mani, 0.8.0): il giocatore ci si avvicina a tanti metri. Falso: gira guardando da lontano.
static var mani_sul_volantino := true
var _sguardo_giu := 0.0          # (mentre tira, gli occhi stanno fra l'oblò e le mani)
const MANI_DA := 0.55
const TIRATE_TETTO := 6.0
signal tirata(n: int)


func _tre_tirate() -> void:
	var t := 0.0
	var k := 0.0
	var fatte := 0
	var L := lunghezza()
	var c_e := lei_tunnel != null and lei_tunnel.stato != LeiTunnel.Stato.VIA
	var da_lei := lei_s
	# le due mani sul volantino: un passo avanti fino alla ruota, e dopo l'ultima tirata si torna dove si guarda l'oblò
	var pl := GameState.player
	var corpo := Corpo.di(pl) if is_instance_valid(pl) else null
	var dietro := pl.global_position if is_instance_valid(pl) else Vector3.ZERO
	if corpo and mani_sul_volantino:
		var davanti := _volantino.global_position + direzione(L) * MANI_DA
		davanti.y = dietro.y
		create_tween().tween_method(func(q: float) -> void:
			if is_instance_valid(pl):
				_sguardo_giu = 0.24 * q
				pl.global_position = dietro.lerp(davanti, q), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		corpo.scala.su_volantino(_volantino, 0.245, Vector3.BACK, false)
	while fatte < 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var d := get_process_delta_time()
		t += d
		# (tenuto, o a colpi; dopo i primi secondi gira comunque, piano: non ci si resta bloccati)
		var tira := Input.is_action_pressed(&"interact")
		if tira or t > TIRATE_TETTO - (3 - fatte) * TIRATA:
			k += d / TIRATA
		else:
			k = maxf(k - d * 0.4, 0.0)
		var giro := smoothstep(0.0, 1.0, minf(k, 1.0))
		_volantino.rotation.z = TAU * 0.5 * (fatte + giro)
		if c_e and not (_abisso_occupa()):
			var mete := [L - 8.0, L - 4.0, L - 2.5]
			var prima: float = da_lei if fatte == 0 else mete[fatte - 1]
			lei_s = maxf(lei_s, lerpf(minf(prima, mete[fatte]), mete[fatte], giro))
			_metti_lei(d)
		if k >= 1.0:
			fatte += 1
			k = 0.0
			tirata.emit(fatte)
			Audio.suona(&"catena_tirata", _volantino.global_position, -4.0, 0.62 + 0.05 * fatte)
			RegiaCamera.colpo(Vector3(0.3, -1, 0), 0.4, 0.5)
	if corpo and mani_sul_volantino and is_instance_valid(pl):
		corpo.scala.lascia_volantino()
		var qui := pl.global_position
		var tp := create_tween()
		tp.tween_method(func(q: float) -> void:
			if is_instance_valid(pl):
				_sguardo_giu = 0.24 * (1.0 - q)
				pl.global_position = qui.lerp(dietro, q), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tp.finished


func _abisso_occupa() -> bool:
	return scene != null and scene.occupata()


## Vero se [param q] sta nella camera stagna (dietro la porta, fino al fondo).
func _in_camera(q: Vector3) -> bool:
	var L := lunghezza()
	var v := q - punto(L)
	var dentro := v.dot(direzione(L))
	var u := absf(v.dot(destra(L)))
	if dentro > -0.2 and dentro < CAMERA_TRATTO + 0.2 and u < CAMERA_MEZZA + 0.2:
		return true
	return dentro >= CAMERA_TRATTO and dentro < stanza_fondo + 0.2 and u < stanza_mezza + 0.2


## Il centro dell'oblò a portello chiuso, dalla parte della camera (dove guarda il giocatore).
func _oblo_chiuso() -> Vector3:
	var ox := PORTELLO_LARGO * 0.5 + BATTENTE_DI + 0.04
	return Transform3D(_perno_chiuso, _perno.global_position) * Vector3(ox, OBLO_Y, -BATTENTE_SPESSO * 0.5)


## Durante la chiusura e lo schianto il giocatore guarda l'oblò (i comandi sono spenti).
func _process_oblo() -> void:
	if not _guarda_oblo:
		return
	var pl := GameState.player
	if pl and is_instance_valid(pl) and not pl.input_enabled:
		pl.look_at_point(_oblo_chiuso() + Vector3.DOWN * _sguardo_giu)


## Lei sbatte contro il portello: arriva dal fondo della vasca dell'approdo e ci schiaccia la faccia sull'oblò. Poi il
## resto del finale ([method _dopo_lo_schianto]).
func _finale() -> void:
	if lei_tunnel:
		lei_stato = Lei.PRESA     # (ferma: la muove lo schianto)
		# (il centro dell'oblò dalla parte del tunnel: la faccia della cornice d'ottone, dove arriva la faccia di lei)
		var ox := PORTELLO_LARGO * 0.5 + BATTENTE_DI + 0.04
		var oblo := _perno.global_transform * Vector3(ox, OBLO_Y, BATTENTE_SPESSO * 0.5 + 0.082)
		# (lei si era fermata a 2,5 m dal portello: se è lì, prima ci arriva di corsa lungo l'asse, così lo schianto
		# parte da dove è lei, senza salti; se è lontana o non c'è, lo schianto comincia subito)
		var arrivo := lunghezza() - 0.95
		if lei_s < arrivo - 0.05 and lei_s > arrivo - 6.0 and lei_tunnel.stato != LeiTunnel.Stato.VIA:
			var tw := create_tween()
			tw.tween_method(func(s: float):
				lei_s = s
				_metti_lei(get_process_delta_time()), lei_s, arrivo, (arrivo - lei_s) / velocita_rincorsa)
			await tw.finished
		_fase("schianto")
		_avvia_partitura()
		lei_tunnel.schianto(oblo, -direzione(lunghezza()))
		lei_tunnel.schianto_contro.connect(func(): Audio.suona(&"cancello_fine", oblo, 2.0, 0.6), CONNECT_ONE_SHOT)
		get_tree().create_timer(2.6, false).timeout.connect(_dopo_lo_schianto)
	else:
		_avvia_partitura()
		_dopo_lo_schianto()


## La partitura del finale (squadra tunnel, build di stupore), al posto di quello che seguiva lo schianto. Vero: il finale
## del 15 novembre, come nella 0.6.1.
static var finale_050 := false
var partitura: PartituraFinale


func _avvia_partitura() -> void:
	var pl := GameState.player
	if finale_050 or partitura == null or not finale_bambini or _bambini_finale.is_empty() or pl == null \
			or not is_instance_valid(pl) or not _in_camera(pl.global_position):
		return
	partitura.finita.connect(func(): _fine_partitura(), CONNECT_ONE_SHOT)
	partitura.comincia()


func _partitura_crea() -> void:
	partitura = PartituraFinale.new()
	partitura.name = "PartituraFinale"
	partitura.sala = self
	add_child(partitura)
	if not finale_050 and not PartituraFinale.stanza_mia:
		aggiungi_passi([partitura.crea_culla])


## Sotto il nero della partitura la camera torna al giocatore, e il capitolo è finito.
func _fine_partitura() -> void:
	if is_instance_valid(_cam_finale):
		var pl := GameState.player
		if pl and is_instance_valid(pl) and pl.camera:
			pl.camera.make_current()
		_cam_finale.queue_free()
	fine_demo.emit()


@export_group("Finale")
## Il finale dopo lo schianto (build 0.5.0, «La storia»; GDD del 15 novembre, finale A). Spento: nero subito dopo lo
## schianto, come nella 0.4.0.
@export var finale_bambini := true
## Lei si stacca dal vetro in tanti secondi, mentre il canto dietro il portello si spegne (circa 1 s, mai un taglio).
@export var finale_stacca := 1.0
## Poi il silenzio vero, prima che la camera si giri (s).
@export var finale_silenzio := 1.5
## La camera si gira da sola di 180 gradi in tanti secondi (i comandi restano spenti).
@export var finale_girata := 1.8
## I bambini restano fermi a guardarti tanti secondi, prima che quello col cubo venga avanti.
@export var finale_fermi := 2.5
## Quanto resta fermo col foglio basso, dopo i bambini fermi, prima di porgerlo (s; prima c'erano due passi).
@export var attesa_porge := 1.0
## Finito il gesto (la clip "porge"), resta col foglio porto e la testa alzata verso di te tanti secondi prima che la
## camera scenda sul foglio.
@export var finale_guarda := 0.8
## La camera si abbassa sul foglio in tanti secondi, e il foglio resta davanti per [member finale_foglio] s.
@export var finale_abbassa := 1.6
@export var finale_foglio := 5.0
## Il campo visivo della camera sul foglio (gradi), e quanta altezza dello schermo prende il foglio.
@export var foglio_fov := 55.0
@export var foglio_schermo := 0.62
## Quanto brillano di rosa gli agnellini del finale (0: niente, coi loro colori veri: dalla 0.4.0 la luce rosa vuol
## dire «lei è qui», e qui lei se n'è andata).
@export var agnelli_bagliore := 0.0
## La lampada a gabbia nella stanza dei bambini, sul muro accanto al primo tratto, vicino all'angolo (dalla parte del
## bambino col cubo, a circa 2,6 m da lui):
## quanto fa luce (energia) e fin dove arriva (m). Debole: i due davanti si riconoscono, le sagome dietro no.
@export var stanza_luce := 6.0
@export var stanza_luce_raggio := 4.0
## Il cono della luce (gradi, mezza apertura) e dove punta: [di lato, dal portello] (m), a 75 cm da terra.
@export var stanza_luce_cono := 20.0
@export var stanza_luce_mira := Vector2(-0.35, 4.5)
## I sei bambini del finale, nella stanza dopo il primo tratto della camera stagna: [scena (0 col cubo, 1
## l'agnellino), di lato (m, verso destra guardando dal portello), dal portello (m), altezza (1 = la loro),
## inclina la testa ogni (s, 0 mai), sagoma (vero: dietro, al buio)]. Il primo è quello che porge il foglio.
## Davanti, a circa 3 m dal giocatore (che sta a CAMERA_DOVE_GUARDA m dal portello), il bambino col cubo e l'agnellino;
## dietro quattro sagome, mezze coperte dai due davanti e ai lati del semicerchio.
@export var bambini_finale: Array = [
	[0, -0.35, 4.51, 1.0, 0.0, false],
	[1, 1.2, 5.2, 1.0, 1.4, false],
	[1, -0.2, 6.75, 1.12, 0.0, true],
	[0, 0.85, 6.45, 0.92, 1.9, true],
	[1, -2.2, 7.0, 0.9, 0.0, true],
	[0, 1.55, 6.25, 1.06, 0.0, true],
]
## Il disegno che porge il bambino col cubo (DZ, di ambienti-1, assets/storia_disegni).
const DISEGNO_FINALE := "res://assets/storia_disegni/disegno_dz.jpg"
## Le misure del foglio (A4, m).
const FOGLIO := Vector2(0.21, 0.297)
## Il foglio in mano al bambino col cubo, nelle sue coordinate (+Z verso chi guarda), finché mascotte non fa il
## movimento «porge» (Bambino.porgi: se c'è, lo chiama e attacca il foglio dove dice lui).
const FOGLIO_IN_MANO := Vector3(0.0, 0.78, 0.3)
## A che punto del finale si è (per i test e per l'audio): "", "schianto", "stacca", "silenzio", "girata", "fermi",
## "porge", "foglio", "nero".
var fase_finale := ""
signal fase_finale_cambiata(fase: String)
var _bambini_finale: Array[Bambino] = []
var _foglio: Node3D
var _cam_finale: Camera3D


## Uno dei bambini del finale ([member bambini_finale]), nascosto e fermo finché la camera non si gira.
func _bambino_finale(i: int) -> void:
	var c: Array = bambini_finale[i]
	var L := lunghezza()
	var b := (BAMBINO_CUBO if int(c[0]) == 0 else BAMBINO_AGNELLO).instantiate() as Bambino
	b.name = "BambinoFinale%d" % i
	b.modalita = Bambino.Modalita.OSSERVA
	b.distanza_fuga = 0.0                 # (non scappano: ti aspettano)
	b.gira_il_corpo = false
	b.inclina_ogni = float(c[4])
	b.fermo_vivo = true
	var dove := _al(punto(L) + direzione(L) * float(c[2]), destra(L), Vector2(float(c[1]), piano + SOGLIA))
	var occhi := _al(punto(L) + direzione(L) * CAMERA_DOVE_GUARDA, destra(L), Vector2(0.0, piano + SOGLIA))
	var verso := occhi - dove
	verso.y = 0.0
	b.transform = Transform3D(Basis.looking_at(verso.normalized(), Vector3.UP, true).scaled(Vector3.ONE * float(c[3])), dove)
	b.visible = false
	b.process_mode = Node.PROCESS_MODE_DISABLED
	b.set_meta(&"sagoma", bool(c[5]))
	# (niente rosa: l'agnellino che brilla al buio qui è spento, coi suoi colori veri sotto la luce della stanza)
	for f in b.get_children():
		if f is AgnelloFluorescente:
			(f as AgnelloFluorescente).energia *= agnelli_bagliore
			(f as AgnelloFluorescente).luce = 0.0
		elif f is FirmaLuce and int(c[0]) != 0:
			(f as FirmaLuce).accesa = agnelli_bagliore
	add_child(b)
	_bambini_finale.append(b)


## I bambini del finale e il foglio disegnati fuori vista mentre il tunnel si prepara (RiscaldamentoShader): quando la
## camera si gira non si compila niente.
func _riscalda_finale() -> void:
	if _bambini_finale.is_empty() or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if _foglio == null:
		_foglio = _crea_foglio()
		_bambini_finale[0].add_child(_foglio)
		_metti_foglio(_bambini_finale[0])
	_foglio.visible = true
	var fatti := {}
	for b in _bambini_finale:
		if not is_inside_tree():
			return
		if fatti.has(b.scene_file_path):
			continue
		fatti[b.scene_file_path] = true
		await RiscaldamentoShader.disegna_fuori_vista(b, get_viewport(), 2)
	if is_instance_valid(_foglio):
		_foglio.visible = false


## Il foglio in mano al bambino [param b] che lo porge (finché mascotte non fa «porge»: [constant FOGLIO_IN_MANO]).
func _metti_foglio(b: Bambino) -> void:
	_foglio.position = FOGLIO_IN_MANO / b.scale.x
	_foglio.scale = Vector3.ONE / b.scale.x
	# (girato verso gli occhi del giocatore, un po' inclinato all'indietro come lo tiene un bambino)
	_foglio.rotation = Vector3(deg_to_rad(-12.0), 0.0, 0.0)


## Per il controllo di posizionamento e il collaudo: i bambini del finale come dopo la girata (fermi al loro posto) o,
## con [param porge], col bambino col cubo venuto avanti di due passi a porgere il foglio. Ritorna quando è fatto.
func mostra_finale_per_controllo(porge: bool) -> void:
	for b in _bambini_finale:
		b.visible = true
		b.process_mode = Node.PROCESS_MODE_INHERIT
	if _bambini_finale.is_empty():
		return
	var b := _bambini_finale[0]
	# (col foglio in mano da subito, basso; con [param porge] il gesto fino alla posa che tiene)
	_tiene_il_foglio(b)
	if not porge or not b.has_method(&"porgi"):
		return
	b.call(&"porgi")
	# (fino alla fine del gesto, che poi tiene; se il tunnel esce dalla scena a metà, finisce lì)
	for i in 90:
		if not is_inside_tree():
			return
		await get_tree().physics_frame


func _fase(f: String) -> void:
	fase_finale = f
	fase_finale_cambiata.emit(f)


## Il finale dopo lo schianto (GDD, 15 novembre): lei si stacca e il canto si spegne, il silenzio, la camera si gira e
## nella camera stagna ci sono i bambini, fermi in semicerchio; quello col cubo viene avanti e ti porge un foglio, la
## camera si abbassa sul foglio (il disegno DZ); nero e [signal fine_demo]. I bambini mai insieme a lei: compaiono
## quando lei è già sparita e il canto è spento.
func _dopo_lo_schianto() -> void:
	var pl := GameState.player
	if not finale_050 and partitura and partitura.in_corso:
		return                     # (tutto il resto è la partitura: PartituraFinale)
	if not finale_bambini or _bambini_finale.is_empty() or pl == null or not is_instance_valid(pl) \
			or not _in_camera(pl.global_position):
		_nero()
		return
	_fase("stacca")
	if lei_tunnel and lei_tunnel.stato != LeiTunnel.Stato.VIA:
		await lei_tunnel.stacca(finale_stacca)
	if not is_inside_tree():
		return
	lei_stato = Lei.VIA
	_guarda_oblo = false
	_fase("silenzio")
	# (il bambino col cubo prende in mano il foglio già adesso, nascosto: quando compare lo scheletro e il foglio sono già
	# nella posa "tiene_foglio", senza un fotogramma di ritardo dell'attacco del foglio alle mani)
	if not _bambini_finale.is_empty():
		_bambini_finale[0].process_mode = Node.PROCESS_MODE_INHERIT
		_tiene_il_foglio(_bambini_finale[0])
	await get_tree().create_timer(finale_silenzio, false).timeout
	if not is_inside_tree() or not is_instance_valid(pl):
		return
	if finale_culla:
		await _finale_culla()
		return
	# la girata: 180 gradi attorno a sé, lo sguardo dall'oblò ai visi dei due davanti
	_fase("girata")
	for b in _bambini_finale:
		b.visible = true
		b.process_mode = Node.PROCESS_MODE_INHERIT
	# il bambino col cubo ha già il foglio in mano, basso con due mani, dal primo fotogramma in cui si vede (decisione del
	# coordinatore del 15 novembre: niente passi a mani vuote, niente foglio che compare dal nulla): Bambino.porge senza
	# percorso, la clip "tiene_foglio" di mascotte
	_tiene_il_foglio(_bambini_finale[0])
	var vm := pl.get_node_or_null(^"Head/Camera3D/ViewModel") as Node3D
	var vm_da := vm.position if vm else Vector3.ZERO
	var yaw0 := pl.yaw
	var pitch0 := pl.pitch
	var davanti := _bambini_finale[0].global_position.lerp(_bambini_finale[1].global_position, 0.5)
	var dv := davanti + Vector3.UP * 0.95 - pl.get_eye_position()
	var yaw1 := yaw0 + PI
	var pitch1 := atan2(dv.y, Vector2(dv.x, dv.z).length())
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(pl):
			pl.set_look(yaw0 + (yaw1 - yaw0) * k, lerpf(pitch0, pitch1, k))
			pl.velocity = Vector3.ZERO
		# (la lancia scende fuori dalla vista mentre si gira: davanti ai bambini e al foglio non c'è)
		if vm:
			vm.position = vm_da + Vector3.DOWN * 0.5 * k, 0.0, 1.0, finale_girata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if vm:
		vm.visible = false
	_fase("fermi")
	await get_tree().create_timer(finale_fermi, false).timeout
	if not is_inside_tree() or not is_instance_valid(pl):
		return
	# il bambino col cubo, dopo un'attesa ancora col foglio basso, te lo porge
	_fase("porge")
	var porge := _bambini_finale[0]
	# (un po' di attesa ancora fermo col foglio basso, poi il gesto: porge lo porta davanti e lo gira verso il giocatore)
	await get_tree().create_timer(attesa_porge, false).timeout
	if not is_inside_tree():
		return
	# il gesto: Bambino.porgi alza il foglio e lo porge (porge, poi porge_tiene)
	if porge.has_method(&"porgi"):
		porge.call(&"porgi")
	_foglio.visible = true
	# (prima finisce il gesto, poi lui ti guarda, poi la camera scende: si aspetta che sia in "porge_tiene", al più 4 s)
	var t_gesto := 0.0
	while t_gesto < 4.0 and not gesto_finito(porge):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t_gesto += get_process_delta_time()
	await get_tree().create_timer(finale_guarda, false).timeout
	if not is_inside_tree() or not is_instance_valid(pl):
		return
	# la camera si abbassa sul foglio: una camera del finale, partita da dove guarda il giocatore, scende davanti al
	# foglio finché lo riempie per [member foglio_schermo] dell'altezza dello schermo (il corpo del giocatore resta lì)
	_fase("foglio")
	var cam_g := get_viewport().get_camera_3d()
	_cam_finale = Camera3D.new()
	_cam_finale.name = "CameraFinale"
	add_child(_cam_finale)
	if cam_g:
		_cam_finale.global_transform = cam_g.global_transform
		_cam_finale.fov = cam_g.fov
		_cam_finale.environment = cam_g.environment
		_cam_finale.attributes = cam_g.attributes
		_cam_finale.near = cam_g.near
		_cam_finale.cull_mask = cam_g.cull_mask
	_cam_finale.make_current()
	# (mentre la camera scende sul disegno anche lui riabbassa la testa a guardarlo con te: Bambino.guarda_il_foglio,
	# scelta D del coordinatore del 17 dicembre)
	if not _bambini_finale.is_empty() and _bambini_finale[0].has_method(&"guarda_il_foglio"):
		_bambini_finale[0].call(&"guarda_il_foglio")
	var da_xf := _cam_finale.global_transform
	var fov0 := _cam_finale.fov
	var tf := create_tween()
	tf.tween_method(func(k: float):
		if not is_instance_valid(_foglio) or not is_instance_valid(_cam_finale):
			return
		var a := _sul_foglio()
		var pos := da_xf.origin.lerp(a.origin, k)
		_cam_finale.global_transform = Transform3D(da_xf.basis.slerp(a.basis, k), pos)
		_cam_finale.fov = lerpf(fov0, foglio_fov, k), 0.0, 1.0, finale_abbassa).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tf.finished
	# (poi resta sul foglio, anche se la mano lo muove)
	var fermo := create_tween()
	fermo.tween_method(func(_k: float):
		if is_instance_valid(_foglio) and is_instance_valid(_cam_finale):
			_cam_finale.global_transform = _sul_foglio(), 0.0, 1.0, finale_foglio)
	await fermo.finished
	_nero()


## Il bambino col cubo tiene il foglio basso con due mani (Bambino.porge senza percorso: clip "tiene_foglio", ferma e
## viva) e il foglio è nelle sue mani; finché non si chiama porgi() resta così.
## Il bambino [param b] ha finito di porgere il foglio: è nella clip "porge_tiene" (o non ha le clip del foglio).
static func gesto_finito(b: Node) -> bool:
	if not b.has_method(&"porgi"):
		return true
	var ap := b.find_child("AnimationPlayer", true, false) as AnimationPlayer
	return ap == null or ap.current_animation == &"porge_tiene"


func _tiene_il_foglio(b: Bambino) -> void:
	if b.has_method(&"porge") and b.modalita != Bambino.Modalita.PORGE:
		b.call(&"porge", [] as Array[Node3D])
	_foglio_in_mano(b)


## Il foglio del finale nelle mani del bambino [param b] (Bambino.punto_foglio di mascotte: segue le mani in tutte le
## clip), visibile; senza il punto (il bambino di prima), davanti a lui ([constant FOGLIO_IN_MANO]).
func _foglio_in_mano(b: Bambino) -> void:
	if _foglio == null:
		_foglio = _crea_foglio()
		b.add_child(_foglio)
	var mano: Node3D = b.call(&"punto_foglio") as Node3D if b.has_method(&"punto_foglio") else null
	if mano:
		if _foglio.get_parent() != mano:
			_foglio.reparent(mano, false)
		_foglio.transform = Transform3D.IDENTITY
	else:
		_metti_foglio(b)
	_foglio.visible = true


## Dove sta la camera del finale sul foglio: davanti al disegno, alla distanza a cui il foglio riempie
## [member foglio_schermo] dell'altezza dello schermo col campo visivo [member foglio_fov], e lo guarda.
func _sul_foglio() -> Transform3D:
	var c := _foglio.global_position
	var n := _foglio.global_basis.z.normalized()
	var alto := FOGLIO.y * _foglio.global_basis.y.length()
	var dist := alto / foglio_schermo / (2.0 * tan(deg_to_rad(foglio_fov) * 0.5))
	var pos := c + n * dist
	return Transform3D(Basis.looking_at(c - pos, _foglio.global_basis.y.normalized()), pos)


## Il foglio del finale: il disegno DZ di ambienti-1 col loro componente (DisegnoBambino, A4: origine al centro del
## foglio, faccia verso +Z, lato lungo in su).
func _crea_foglio() -> Node3D:
	var f := DisegnoBambino.new()
	f.name = "FoglioFinale"
	f.formato = DisegnoBambino.Formato.A4
	# (tenuto in mano: niente nastri sugli angoli)
	f.nastri = false
	if ResourceLoader.exists(DISEGNO_FINALE):
		f.disegno = load(DISEGNO_FINALE)
	return f


## Il finale «Tutti giù per terra» (0.7.0, squadra racconto: scripts/game/finale_culla.gd). Spento: quello della 0.6.1.
@export var finale_culla := true
var _culla: FinaleCulla


func _finale_culla() -> void:
	_fase("culla")
	var L := lunghezza()
	_culla = FinaleCulla.nuovo()
	var o := _al(punto(L), destra(L), Vector2(0.0, piano + SOGLIA))
	_culla.transform = Transform3D(Basis(destra(L), Vector3.UP, -direzione(L)), o)
	for b in _bambini_finale:
		b.visible = false
		b.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_culla)
	for l in find_children("LuceStanza", "Light3D", true, false):
		(l as Light3D).visible = false
	await _culla.parti()
	_fase("nero")
	fine_demo.emit()


func _nero() -> void:
	_fase("nero")
	var cl := CanvasLayer.new()
	cl.layer = 80
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(fade)
	add_child(cl)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 1.2)
	tw.tween_callback(func():
		# (la camera del finale lascia il posto a quella del giocatore, sotto il nero)
		if is_instance_valid(_cam_finale):
			var pl := GameState.player
			if pl and is_instance_valid(pl) and pl.camera:
				pl.camera.make_current()
			_cam_finale.queue_free()
		fine_demo.emit())


## Le luci del tunnel: lampade a gabbia sui muri ogni 9 m, alternate, e oblò illuminati.
## Le lampade tonde a muro (le lampade a gabbia col globo: ogni 9 m, sopra presa, portello, scala, bocche e ostacoli,
## quelle blu dell'abisso) al 20% di com'erano, luce e globo acceso (scelta dell'utente del 30 ottobre sera: "sono
## quelle tonde che sporgono dai muri del tunnel sottomarino. Abbassale al 20% di ora. tutte"). Le calde scendono
## ancora al 40% con le luci bianche (VarianteLuci), come prima: quello che si vede è il 20% di prima. Restano come
## sono la luce di lei, gli oblò, le plafoniere dentro le bocche e la lucina sul volantino del portello.
const LAMPADE_TONDE := 0.2


func _luci() -> void:
	var nodo := Node3D.new()
	nodo.name = "Luci"
	add_child(nodo)
	# la testa del tunnel e la presa: una lampada sul muro sinistro, prima della porta del bacino (da lì il
	# giocatore guarda la presa, dove riemerge lei: scelta 1A); luce debole come le altre
	var passi: Array = [_lampada.bind(nodo, -2.2, -1.0, piano + 3.0, 3.0)]
	# (una lampada a gabbia per passo e un oblò per passo, nello stesso ordine: tutte insieme erano 180-420 ms di gioco
	# fermo nella costruzione a pezzi, mentre si è nelle condotte; quasi tutto Posa.fissa_al_muro di _a_filo_del_muro)
	var s := 3.0
	var lato := 1.0
	while s < lunghezza():
		# (nell'approdo no: a sinistra c'è la scala col ballatoio, a destra la lampada del portello)
		if s > lunghezza() - BALLATOIO - 6.0:
			break
		# nell'abisso le luci sono blu e poche, le fa SottomarinoArrediA1
		if SottomarinoArrediA1.senza_luci_normali(self, s):
			s += 9.0
			lato = -lato
			continue
		passi.append(_lampada_gabbia.bind(nodo, s, lato))
		# fra una lampada e l'altra, sull'altro muro, un oblò col mare finto illuminato dietro
		if not SottomarinoArrediA1.senza_luci_normali(self, s + 4.5):
			passi.append(_oblo.bind(nodo, s + 4.5, -lato))
		s += 9.0
		lato = -lato
	aggiungi_passi(passi)


## Una lampada a gabbia di _luci sul muro dal lato [param lato] a [param s], con la sua luce.
func _lampada_gabbia(nodo: Node3D, s: float, lato: float) -> void:
	var p := punto(s)
	var r := destra(s)
	var muro_p := p + r * lato * (muro - 0.02)
	var l := (load("res://assets/enigma_acquari/lampada_gabbia.glb") as PackedScene).instantiate() as Node3D
	nodo.add_child(l)
	l.global_position = Vector3(muro_p.x, piano + 3.0, muro_p.z)
	l.look_at(l.global_position - r * lato * 2.0, Vector3.UP)
	l.rotate_object_local(Vector3.UP, PI)
	_a_filo_del_muro(l, -r * lato)
	# (nel giardino dei coralli la luce è verde-azzurra, come nel piano degli ambienti)
	var coralli := ambiente(s) == 1
	var g := l.find_child("globo", true, false) as MeshInstance3D
	if g:
		g.material_override = _mat_globo_coralli() if coralli else _mat_globo_luci()
	var o := OmniLight3D.new()
	o.light_color = Color(0.55, 0.95, 0.85) if coralli else Color(1.0, 0.76, 0.5)
	o.light_energy = 4.0 * LAMPADE_TONDE
	o.omni_range = 12.0
	o.omni_attenuation = 1.3
	o.shadow_enabled = false
	nodo.add_child(o)
	o.global_position = l.global_position - r * lato * 0.4
	_lampade.append([s, o, g, true, o.light_energy, null])


# --- le lampade che muoiono (squadra tunnel, visione, 3) ---------------------------------------------------------------

## Mentre ti insegue, ogni lampada muore quando ci passa sotto lei: mai davanti a te. Dal vetro dopo si vede il ramo già corso,
## tutto nero. Ripartendo da un checkpoint quelle davanti sono di nuovo accese. Falso: restano accese (0.7.0).
static var lampade_muoiono := true
## Le ultime, all'approdo, restano: lì si deve vedere il portello.
const LAMPADE_FINO := 530.0
## Quante volte più forte è l'ultimo lampo di una lampada che muore.
const LAMPO_MORTE := 6.0
## [s, luce, globo, viva, energia, materiale acceso]
var _lampade: Array = []


func _spegni_lampade() -> void:
	_spegni_fra(-INF, lei_s)


## Spegne le lampade vive fra [param da] e [param a].
func _spegni_fra(da: float, a: float) -> void:
	for l in _lampade:
		if l[3] and float(l[0]) > da and float(l[0]) < a and float(l[0]) < LAMPADE_FINO:
			l[3] = false
			var luce: OmniLight3D = l[1]
			var tw := create_tween()
			# (un ultimo lampo che si vede anche con la coda dell'occhio, poi niente)
			tw.tween_property(luce, "light_energy", float(l[4]) * LAMPO_MORTE, 0.05)
			tw.tween_property(luce, "light_energy", 0.0, 0.22)
			tw.tween_callback(func() -> void:
				if not l[3]:
					luce.visible = false)
			_globo(l, false)
			Audio.suona_limitato("lampada_muore", 0.3, &"rele_clac", luce.global_position, -9.0, 0.85)


func _globo(l: Array, acceso: bool) -> void:
	var g := l[2] as MeshInstance3D
	if g == null:
		return
	if l[5] == null:
		l[5] = g.material_override
	g.material_override = l[5] if acceso else _mat("globo_morto", Color(0.10, 0.10, 0.09), 0.35)


## Ripartendo a [param s]: morte quelle alle spalle di lei, accese le altre.
func _rimetti_lampade(s: float) -> void:
	for l in _lampade:
		var viva := not lampade_muoiono or float(l[0]) >= s or float(l[0]) >= LAMPADE_FINO
		l[3] = viva
		(l[1] as OmniLight3D).light_energy = l[4]
		(l[1] as OmniLight3D).visible = viva
		_globo(l, viva)


## Un oblò sul muro (dal lato [param lato]) a [param s]: anello d'ottone e vetro col mare finto illuminato dietro,
## come nel fiume B; fa luce da sé (niente luce in più).
func _oblo(nodo: Node3D, s: float, lato: float) -> void:
	if s > lunghezza() - 1.0 or di_vetro(s, lato):
		return
	# (non dietro gli ostacoli di quella banchina: lì c'è il carico, il cancello...)
	for o in ostacoli:
		if float(o["lato"]) == lato and s > float(o["s"]) - 2.5 and s < float(o["s"]) + float(o["lungo"]) + 2.5:
			return
	var p := punto(s)
	var r := destra(s)
	var n := Node3D.new()
	n.name = "Oblo"
	nodo.add_child(n)
	# (il centro a OBLO_MURO_SU: la cornice, raggio 0,46, sta tutta sopra i 2 m, fuori da davanti alla faccia di chi cammina)
	var pos := Vector3(p.x, piano + OBLO_MURO_SU, p.z) + r * lato * (muro - 0.005)
	n.global_position = pos
	n.look_at(pos - r * lato, Vector3.UP)
	var anello := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.36
	tm.outer_radius = 0.46
	anello.mesh = tm
	anello.rotation_degrees.x = 90
	anello.position.z = -0.04
	anello.material_override = _mat_ottone()
	n.add_child(anello)
	var vetro := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.37
	cm.bottom_radius = 0.37
	cm.height = 0.03
	vetro.mesh = cm
	vetro.rotation_degrees.x = 90
	vetro.position.z = -0.015
	vetro.material_override = _mat_oblo()
	n.add_child(vetro)


var _globo_luci: StandardMaterial3D
var _globo_coralli: StandardMaterial3D


func _mat_globo_luci() -> StandardMaterial3D:
	if _globo_luci == null:
		_globo_luci = StandardMaterial3D.new()
		_globo_luci.albedo_color = Color(1.0, 0.85, 0.55)
		_globo_luci.emission_enabled = true
		_globo_luci.emission = Color(1.0, 0.7, 0.35)
		_globo_luci.emission_energy_multiplier = 3.0 * LAMPADE_TONDE
	return _globo_luci


func _mat_globo_coralli() -> StandardMaterial3D:
	if _globo_coralli == null:
		_globo_coralli = _mat_globo_luci().duplicate()
		_globo_coralli.albedo_color = Color(0.7, 1.0, 0.92)
		_globo_coralli.emission = Color(0.45, 0.95, 0.8)
	return _globo_coralli


var _ottone: StandardMaterial3D
var _vetro_oblo: StandardMaterial3D


func _mat_ottone() -> StandardMaterial3D:
	if _ottone == null:
		_ottone = StandardMaterial3D.new()
		_ottone.albedo_color = Color(0.55, 0.42, 0.2)
		_ottone.metallic = 0.85
		_ottone.roughness = 0.35
	return _ottone


func _mat_oblo() -> StandardMaterial3D:
	if _vetro_oblo == null:
		# (il colore del mare dietro le vetrate: prima, più acceso di tutto, sembrava un adesivo celeste)
		_vetro_oblo = StandardMaterial3D.new()
		_vetro_oblo.albedo_color = Color(0.02, 0.09, 0.11)
		_vetro_oblo.emission_enabled = true
		_vetro_oblo.emission = Color(0.07, 0.36, 0.42)
		_vetro_oblo.emission_energy_multiplier = 0.28
		_vetro_oblo.roughness = 0.1
	return _vetro_oblo


# --- lei che insegue (scelte 6B, 7B, 8A, 9A dell'utente) -------------------------------------------------------------

signal lei_riemersa
signal lei_respinta
signal lei_morde
signal giocatore_preso
## La carica (build 0.4.0): lei a [member distanza_min] metri smette di cantare e carica; poi lo scatto.
signal lei_carica
signal lei_scatta

enum Lei { VIA, SALE, INSEGUE, RESPINTA, PRESA, CARICA, SCATTO, MOSSA }

## Fra quanti metri (lungo la strada) lei ti sta dietro: sotto [member distanza_min] si avvicina (ti raggiunge se
## ti fermi, se vai a guado o se sbagli), sopra [member distanza_max] corre per rientrare. Sotto
## [member distanza_presa] ti prende; sotto [member distanza_morsi] morde a vuoto ogni 1-2 s.
@export var distanza_min := 8.0
@export var distanza_max := 18.0
@export var distanza_presa := 2.5
@export var distanza_morsi := 7.0
## La sua velocità normale (m/s): poco meno della corsa del giocatore (5,8), più del passo (3,4) e del guado (2).
@export var velocita_lei := 4.6
## Quanto corre per rientrare quando è più lontana di [member distanza_max].
@export var velocita_rincorsa := 7.5
## Mezzo secondo di getto in faccia (litri sul viso: 3, a 6 l/s; il numero approvato dall'utente il 24 ottobre) la ferma per [member fermo_dopo_getto] secondi e la rimanda indietro di
## [member indietro_dopo_getto] metri; si ritrae strizzando l'occhio, rallenta e riparte.
@export var getto_in_faccia := 3.0
@export var fermo_dopo_getto := 2.0
@export var indietro_dopo_getto := 6.0
## A guado nel canale (velocità massima a piedi e di corsa, m/s): la danno i volumi d'acqua del canale
## (WaterVolume.velocita_guado), che il Player legge da solo.
@export var velocita_guado := 2.0
## I checkpoint lungo la strada (m): all'ingresso e poi lungo il tunnel. Si riparte col serbatoio pieno e lei a
## [member distanza_max] metri.
@export var checkpoint_s := PackedFloat32Array([6.0, 160.0, 300.0, 445.0])
## Il primo ordine dei checkpoint del tunnel (dopo quelli dell'inseguimento, che partono da 400).
@export var ordine_base := 600
## I checkpoint aggiunti dalla build di stupore, fra quelli di prima (i salvataggi vecchi restano buoni): [s, ordine]. 400: prima
## dell'occhio dell'abisso; 535: davanti alla scala del portello.
@export var checkpoint_nuovi: Array = [[400.0, 625], [535.0, 635]]
## Quelli della stazione (0.8.0): dentro, appena calata la grata, e all'uscita.
@export var checkpoint_stazione: Array = [[StazioneTunnel.CP_DENTRO, 613], [StazioneTunnel.CP_FUORI, 616]]
## Appena parte (riemersa dalla presa, a pochi metri dalla porta), se il giocatore è più vicino di
## [member distanza_min] lei resta lì a mordere per questi secondi: il tempo di voltarsi e correre.
@export var vantaggio := 2.5
## I passaggi obbligati lenti (regola dell'utente: "lei ti sta dietro fra 8 e 18 m"): mentre il giocatore li fa
## senza sbagliare (gli attraversamenti sui gommoni: sopra il canale, sui gommoni o in salto, fuori dall'acqua; le
## gallerie basse: accovacciato dietro il muro; l'approdo in fondo: il guado obbligato verso la scala, la scala e il
## pontile fino al portello) lei non scende sotto [member distanza_min], così all'uscita c'è il tempo di girarsi e
## spruzzare o di correre. Se cade in acqua o resta fermo (meno di [member fermo_passo] m in
## [member fermo_dopo] s) valgono le regole di sempre.
@export var fermo_dopo := 2.5
@export var fermo_passo := 0.6
## L'approdo, gli ultimi metri della strada (dal guado obbligato verso la scala della banchina sinistra al portello).
@export var approdo_tratto := 7.0
## La carica (scelta dell'utente del 15 novembre, build 0.4.0 «L'acqua è sua», spruzzo nel tunnel A: «Ogni 15-20
## secondi lei arriva a 8 metri, smette di cantare e carica: se non ti giri a spruzzarla, ti prende. Colpita, torna
## indietro e si ricomincia.»). Mentre corri lei guadagna terreno, da [member distanza_max] a [member distanza_min] in
## [member avvicinamento] secondi; a [member distanza_min] metri, sulla banchina, carica: smette di cantare e resta lì
## per [member carica_finestra] secondi ([member carica_finestra_prima] finché il giocatore non ne ha respinta una in
## questa partita). Un getto in
## faccia in quel tempo la rimanda a [member distanza_max] metri; se no scatta a [member velocita_scatto] m/s e ti
## prende. Mai durante un passaggio obbligato: lì vale la regola di sempre (non sotto [member distanza_min]), e la
## carica parte solo quando il giocatore è sulla banchina da [member carica_dopo_passaggio] secondi.
## Con [member carica_attiva] falso lei insegue come prima della 0.4.0. Tutti i numeri li ritocca l'utente giocando.
## (La finestra era 2 s: col getto in faccia di mezzo secondo, chi si gira dopo 1 s la colpisce a 1,9 s; 2,5 s
## lasciano il margine a un giocatore vero, scelta del coordinatore del 15 novembre.)
@export var carica_attiva := true
@export var avvicinamento := 15.0
@export var carica_finestra := 2.5
@export var carica_finestra_prima := 4.0
@export var carica_dopo_passaggio := 2.0
@export var velocita_scatto := 14.0
## Il serbatoio nel tunnel (build 0.4.0: «il serbatoio basta per pochi spruzzi, tre per esempio: poi devi ricaricare
## dal canale»): mentre il tunnel è nel gioco lo zaino tiene [member serbatoio_tunnel] litri e dal canale aspira
## [member aspira_tunnel] litri al secondo. Di partenza quelli di sempre, 20 e 10 (scelta del coordinatore del 15
## novembre: chi gioca non vede il serbatoio cambiare senza motivo): col getto in faccia di mezzo secondo una respinta
## costa circa 4-5 litri, circa quattro per serbatoio, e la ricarica piena dal canale prende 2 s. Si ritoccano qui.
@export var serbatoio_tunnel := 20.0
@export var aspira_tunnel := 10.0
## Chi insegue (vuoto: il giocatore); i test lo cambiano.
var bersaglio: Node3D

## Lei del tunnel (LeiTunnel di mascotte) e il suo modello.
var lei_tunnel: LeiTunnel
## Gli effetti quando è vicina: i bordi scuri, il tremito ai morsi, la sua luce che ti supera.
var effetti: EffettiInseguimento
var lei: MedusaAffacciata
var lei_stato := Lei.VIA
var lei_s := 0.0
var _lei_t := 0.0
var _morso_tra := 1.5
var _s_bersaglio := 0.0
## La velocità del giocatore lungo la strada (m/s, mediata), per guadagnare terreno mentre corre.
var _v_bersaglio := 0.0
## Da quanto il giocatore è sulla banchina fuori da un passaggio obbligato (s), la finestra della carica in corso e di
## quanto torna indietro lei respinta (m).
var _banchina_t := 0.0
var _buio_carica := INF
var _finestra := 0.0
var _indietro := 0.0
var checkpoint: Array[Checkpoint] = []
## Che cosa fa lei ogni volta che ti raggiunge, e ogni quanto (squadra regista). Nei test è fermo: la caccia di sempre.
var battito: BattitoCaccia


## I file che la costruzione del tunnel carica (i modelli del fiume, le lampade, lo shader dell'oblò dell'abisso, lei):
## la sala li chiede al thread insieme al tunnel, così i passi li trovano pronti (caricati lì erano passi da 0,2-1,4 s).
## I modelli del tunnel (in [constant DIR_FIUME]).
const MODELLI := ["corallo", "forziere", "pesce_vetroresina", "salvagente", "tartaruga", "ancora", "palombaro"]


static func risorse() -> Array:
	var out: Array = []
	for nome in MODELLI:
		out.append(DIR_FIUME + nome + ".glb")
		out.append(DIR_FIUME + nome + FORME)
	out.append_array(["res://assets/enigma_acquari/lampada_gabbia.glb", DIR_FIUME + "mat_cemento.tres",
		DIR_FIUME + "mat_mosaico_blu.tres", DIR_FIUME + "mat_graniglia.tres", DIR_FIUME + "acqua_fiume.tres"])
	out.append_array(SalaInseguimento.RISORSE_LEI)
	# (i materiali campione: CampioniTunnel.carica li prendeva sul thread principale mentre si gioca, sonda dei load)
	out.append(CampioniTunnel.FILE)
	# (il disegno del finale, DZ: caricato nel thread con il resto)
	out.append(DISEGNO_FINALE)
	out.append_array(Innesti.risorse(&"tunnel"))
	return out.filter(func(p): return ResourceLoader.exists(p))


func _lei_crea() -> void:
	# lei del tunnel è di mascotte (LeiTunnel: animazioni, giro e inclinazione in curva, morsi, getto in faccia,
	# presa, schianto); qui si decide solo dove sta lungo la strada
	lei_tunnel = LeiTunnel.new()
	lei_tunnel.name = "LeiTunnel"
	add_child(lei_tunnel)
	lei = lei_tunnel.lei
	lei_tunnel.getto_litri = getto_in_faccia
	lei_tunnel.vicina = distanza_morsi
	lei_tunnel.getto_in_faccia.connect(respingi)
	scene = SceneTunnel.new()
	scene.name = "SceneTunnel"
	scene.sala = self
	add_child(scene)
	mosse = MosseTunnel.new()
	mosse.name = "MosseTunnel"
	mosse.sala = self
	add_child(mosse)
	effetti = EffettiInseguimento.su(self)


## I checkpoint del tunnel, lungo la strada ([member checkpoint_s]): un'area da banchina a banchina, la ripartenza
## sulla banchina sinistra (dove si arriva) girata verso l'approdo.
func _checkpoint() -> void:
	var tutti: Array = []
	for i in checkpoint_s.size():
		tutti.append([checkpoint_s[i], ordine_base + i * Checkpoint.PASSO])
	tutti.append_array(checkpoint_nuovi)
	if stazione:
		tutti.append_array(checkpoint_stazione)
	tutti.sort_custom(func(a, b): return a[1] < b[1])
	for q in tutti:
		var s: float = q[0]
		var a := Checkpoint.new()
		a.name = "Checkpoint_%d" % int(s)
		a.order = q[1]
		var forma := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(muro * 2.0, 2.4, 2.0)
		forma.shape = box
		a.add_child(forma)
		add_child(a)
		var p := punto(s)
		a.global_transform = Transform3D(Basis.looking_at(direzione(s), Vector3.UP), Vector3(p.x, piano + 1.2, p.z))
		var rip := Marker3D.new()
		rip.name = "Ripartenza"
		a.add_child(rip)
		rip.global_transform = Transform3D(Basis.looking_at(direzione(s), Vector3.UP),
				_al(p, destra(s), Vector2(-(canale + banchina * 0.5), piano)))
		if stazione and s == StazioneTunnel.CP_DENTRO:
			# (nella campana, girato verso la lanterna e il mare)
			box.size = Vector3(1.6, 2.4, 9.0)
			a.global_transform = Transform3D(Basis.IDENTITY, Vector3(StazioneTunnel.MX - 2.0, piano + 1.2, StazioneTunnel.CZ))
			rip.global_transform = Transform3D(Basis.looking_at(Vector3(-0.75, 0, -0.66), Vector3.UP), Vector3(-2.1, piano, 63.9))
		a.spawn_point = rip
		checkpoint.append(a)


func _bersaglio() -> Node3D:
	if bersaglio:
		return bersaglio
	var p := GameState.player
	return p if p and is_instance_valid(p) else null


## Lei comincia a inseguire da [param s] (la riemersione dalla presa, o la ripartenza da un checkpoint: 18 m dietro).
func insegui_da(s: float) -> void:
	_dai_forme_a_lei()
	if battito == null:
		battito = BattitoCaccia.new(not Regista.attivo, avvicinamento, randi())
	battito.prossima(s / lunghezza())
	_v_bersaglio = 0.0
	_banchina_t = 0.0
	lei_s = s
	lei_stato = Lei.INSEGUE
	_lei_t = 0.0
	if lei_tunnel.stato == LeiTunnel.Stato.VIA:
		# (dai checkpoint: risale dall'acqua del canale, poco profonda, già a metà salita)
		var p := punto(s)
		lei_tunnel.riemergi(Vector3(p.x, acqua, p.z), direzione(s), acqua - fondo_a(s))
	_metti_lei(0.0)


## Lei riemerge dalla presa in testa al tunnel (quando il giocatore la guarda dalla porta): sale dall'acqua e
## parte.
func riemergi() -> void:
	if lei_stato != Lei.VIA:
		return
	lei_stato = Lei.SALE
	_lei_t = 0.0
	lei_s = -1.0
	_dai_forme_a_lei()
	var p := punto(lei_s)
	lei_tunnel.riemergi(Vector3(p.x, acqua, p.z), direzione(lei_s), acqua - fondo_a(lei_s))
	lei_riemersa.emit()
	get_tree().create_timer(minf(lei_tunnel._durata(&"riemerge"), 2.5), false).timeout.connect(func():
		if lei_stato == Lei.SALE:
			insegui_da(lei_s))


## Il getto in faccia: si ritrae strizzando l'occhio, si ferma [member fermo_dopo_getto] secondi tornando indietro
## di [member indietro_dopo_getto] metri, poi riparte.
## Nella carica il getto la rimanda a [member distanza_max] metri (si ritrae come sempre).
func respingi() -> void:
	if lei_stato != Lei.INSEGUE and lei_stato != Lei.SALE and lei_stato != Lei.CARICA:
		return
	_indietro = indietro_dopo_getto
	if lei_stato == Lei.CARICA:
		_indietro = maxf(distanza_max - (_s_bersaglio - lei_s), 0.0)
		preload("res://scripts/game/stato_tunnel.gd").prima_respinta_fatta = true
	lei_stato = Lei.RESPINTA
	_lei_t = 0.0
	lei_tunnel.respinta()
	lei_respinta.emit()


## A [member distanza_min] metri sulla banchina: carica (smette di cantare) per [member carica_finestra] secondi.
func _carica() -> void:
	lei_stato = Lei.CARICA
	_lei_t = 0.0
	_finestra = carica_finestra
	const STATO := preload("res://scripts/game/stato_tunnel.gd")
	if not STATO.prima_respinta_fatta:
		_finestra = carica_finestra_prima
	lei_tunnel.carica()
	lei_carica.emit()
	_buio_carica = 0.0 if lei_tunnel.muta else INF


## La finestra è passata senza un getto in faccia: scatta.
func _scatta() -> void:
	lei_stato = Lei.SCATTO
	_lei_t = 0.0
	lei_tunnel.scatto()
	lei_scatta.emit()


## Vero se [param piedi] sono su una banchina, fuori dall'acqua del canale (non a guado e non caduti).
func su_banchina(piedi: Vector3) -> bool:
	var pr := proietta_vicino(piedi, _s_bersaglio)
	var u := absf(float(pr[1]))
	return u > canale - 0.05 and u < muro and piedi.y > piano - 0.3


func _prendi() -> void:
	if lei_stato == Lei.PRESA:
		return
	lei_stato = Lei.PRESA
	giocatore_preso.emit()
	if bersaglio == null:
		lei_tunnel.prendi()         # (la presa e la morte del giocatore)
	else:
		# (nei test chi insegue è finto: solo l'animazione)
		lei_tunnel.stato = LeiTunnel.Stato.PRESA
		lei_tunnel._anima("presa", 0.15)


## Dà ai tentacoli morbidi di lei le forme del tunnel (una volta sola, prima che compaia).
func _dai_forme_a_lei() -> void:
	if _forme_date or lei_tunnel == null or lei_tunnel.morbidezza == null:
		return
	_forme_date = true
	FormeTunnel.aggiungi(lei_tunnel.morbidezza, self)


var _forme_date := false


## Mette lei sull'asse del canale a [member lei_s], sul pelo dell'acqua: la quota, il giro e l'inclinazione in curva
## li fa LeiTunnel.
func _metti_lei(delta: float) -> void:
	var p := punto(lei_s)
	lei_tunnel.vai(Vector3(p.x, acqua, p.z), direzione(lei_s), delta)


func _process(delta: float) -> void:
	_process_oblo()
	if attivo and not _curva_passata and bersaglio == null and _s_bersaglio > PRIMA_CURVA:
		_curva_passata = true
		prima_curva_passata.emit()
	if attivo and lei and lei_stato == Lei.VIA and bersaglio == null and not finito:
		_guarda_la_presa()
	var pg := GameState.player
	if attivo and pg and is_instance_valid(pg) and bersaglio == null:
		pg.accovacciato_forzato = in_tubo(pg.global_position)
	if attivo:
		var chi := bersaglio as Player if bersaglio is Player else (pg if pg and is_instance_valid(pg) else null)
		if chi and chi.water_pack and not chi.water_pack.has_meta(&"serbatoio_fuori"):
			_serbatoio_del_tunnel(chi.water_pack)
	if lei == null or lei_stato == Lei.VIA or lei_stato == Lei.PRESA:
		return
	_lei_t += delta
	var b := _bersaglio()
	if b:
		var prima := _s_bersaglio
		_s_bersaglio = _s_vicino(b.global_position, _s_bersaglio)
		if delta > 0.0:
			# (sulle curve la strada è una spezzata: chi corre di lato sta fermo sugli spigoli e poi salta avanti in un
			# fotogramma. I salti vanno contati interi, se no a 268 m chi correva a 5,8 m/s ne segnava 4,5 e lei restava
			# indietro. Oltre 3 m è un trasporto, non una corsa.)
			var fatti := _s_bersaglio - prima
			if absf(fatti) < 3.0:
				_v_bersaglio = clampf(lerpf(_v_bersaglio, fatti / delta, minf(1.0, delta * 3.0)), 0.0, 12.0)
	var gap := _s_bersaglio - lei_s
	var lei_prima := lei_s
	if mosse:
		if lei_stato == Lei.MOSSA:
			mosse.avanti(delta)
			return
		mosse.guarda_come_scappi(delta, gap)
	match lei_stato:
		Lei.SALE:
			pass
		Lei.INSEGUE when finito:
			pass      # (il portello si sta chiudendo: lei si ferma, poi la muove lo schianto)
		Lei.INSEGUE:
			var v := velocita_rincorsa if gap > distanza_max else velocita_lei
			if carica_attiva and gap <= distanza_max:
				# (guadagna terreno anche se corri: da distanza_max a distanza_min in avvicinamento secondi)
				v = maxf(v, _v_bersaglio + (distanza_max - distanza_min) / maxf(avvicinamento if battito.fissa else battito.avvicinamento * avvicinamento / 15.0, 0.1))
			if gap < distanza_min and _lei_t < vantaggio:
				v = 0.0
			var perde := battito.perde_terreno(delta, _s_bersaglio / lunghezza(), distanza_max - distanza_min)
			if perde > 0.0:
				v = maxf(_v_bersaglio - perde, 0.0)
			var tetto := minf(_s_bersaglio - 0.5, lunghezza() - 2.5)
			var obbligato := b != null and _passaggio_obbligato(b.global_position, delta)
			var banchina := b != null and not obbligato and su_banchina(b.global_position)
			_banchina_t = _banchina_t + delta if banchina else 0.0
			if obbligato or (carica_attiva and banchina):
				# (non oltre gli 8 m dietro di lui; se era già più vicina non la si tira indietro. Con la carica anche
				# sulla banchina: lì a 8 m carica, quando può)
				tetto = minf(tetto, maxf(_s_bersaglio - distanza_min, lei_s))
			lei_s = minf(lei_s + v * delta, tetto)
			gap = _s_bersaglio - lei_s
			if carica_attiva and banchina and _banchina_t >= carica_dopo_passaggio and gap <= distanza_min + 0.05 \
					and battito.carica_adesso(delta, _v_bersaglio):
				if mosse == null or not mosse.comincia():
					_carica()
			if gap < distanza_morsi:
				_morso_tra -= delta
				if _morso_tra <= 0.0:
					_morso_tra = randf_range(1.0, 2.0)
					lei_morde.emit()
			if gap <= distanza_presa and b and _raggiungibile(b.global_position):
				_prendi()
		Lei.RESPINTA:
			# indietro di 6 m (dalla carica: fino a distanza_max) nel primo secondo, poi ferma fino a 2 s, poi riparte
			var f := clampf(_lei_t / 1.0, 0.0, 1.0)
			lei_s -= _indietro * delta * (1.0 if f < 1.0 else 0.0)
			lei_s = maxf(lei_s, -1.0)
			# (respinta dalla carica non resta più indietro di distanza_max: se corri, ti segue lì)
			if _indietro > indietro_dopo_getto + 0.01 and _lei_t >= 1.0:
				lei_s = maxf(lei_s, _s_bersaglio - distanza_max)
			if _lei_t >= fermo_dopo_getto:
				lei_stato = Lei.INSEGUE
				battito.prossima(_s_bersaglio / lunghezza())
		Lei.CARICA:
			# resta a distanza_min dietro di lui (se corre lo segue); se entra in un passaggio obbligato la carica
			# finisce (mai una carica lì)
			lei_s = maxf(lei_s, _s_bersaglio - distanza_min)
			if _buio_carica < 1.0:
				# (senza canto l'avviso si vede: le lampade fra lei e te si spengono una dopo l'altra)
				_buio_carica = minf(_buio_carica + delta, 1.0)
				_spegni_fra(-INF, lerpf(lei_s, _s_bersaglio - 1.0, _buio_carica))
			if b and _passaggio_obbligato(b.global_position, delta):
				lei_stato = Lei.INSEGUE
				_lei_t = vantaggio
				_banchina_t = 0.0
				lei_tunnel.insegui()
			elif _lei_t >= _finestra:
				_scatta()
		Lei.SCATTO:
			lei_s = minf(lei_s + velocita_scatto * delta, _s_bersaglio - 0.5)
			gap = _s_bersaglio - lei_s
			if gap <= distanza_presa:
				if b and _raggiungibile(b.global_position):
					_prendi()
				else:
					# (dietro il muro, nella galleria: non ti prende, torna a inseguire)
					lei_stato = Lei.INSEGUE
					_lei_t = vantaggio
					lei_tunnel.insegui()
	if stazione and lei_s > StazioneTunnel.DAVANTI_PARATIA - 6.0 and lei_s < StazioneTunnel.RIENTRA_S and lei_s > lei_prima:
		# (frena arrivandoci: ferma di colpo i tentacoli frustavano)
		lei_s = minf(lei_s, lei_prima + maxf(StazioneTunnel.DAVANTI_PARATIA - lei_prima, 0.0) * 1.4 * delta)
	if stazione and lei_s > StazioneTunnel.DAVANTI_PARATIA - 1.0 and lei_s < StazioneTunnel.RIENTRA_S:
		# (la paratia è calata fino in fondo: di lì non passa. Aspetta, e rientra dall'acqua di là quando sei avanti)
		lei_s = minf(lei_s, StazioneTunnel.DAVANTI_PARATIA)
		if lei_stato in [Lei.CARICA, Lei.SCATTO]:
			lei_stato = Lei.INSEGUE
			lei_tunnel.insegui()
		if lei_stato == Lei.INSEGUE and _s_bersaglio >= StazioneTunnel.RIPARTE_S:
			lei_tunnel.via()
			insegui_da(StazioneTunnel.RIENTRA_S)
			return
	if lampade_muoiono and not finito:
		_spegni_lampade()
	_metti_lei(delta)


## Vero se [param piedi] sono in una galleria di servizio (dietro il muro, sotto il soffitto basso): lì si sta
## accovacciati per forza, come nei tubi delle condotte (lo usano il gioco e il controllo di posizionamento).
func in_tubo(piedi: Vector3) -> bool:
	for o in ostacoli:
		if o["tipo"] != "galleria":
			continue
		if StazioneTunnel.usa(o):
			if stazione and stazione.nel_collo(piedi):
				return true
			continue
		var s0: float = float(o["s"]) - GALLERIA_BOCCA
		var s1: float = float(o["s"]) + float(o["lungo"]) + GALLERIA_BOCCA
		var pr := proietta_vicino(piedi, (s0 + s1) * 0.5, (s1 - s0) * 0.5 + 2.0)
		var u := float(pr[1]) * float(o["lato"])
		if float(pr[0]) > s0 - 0.05 and float(pr[0]) < s1 + 0.05 and u > muro - 0.05 and absf(piedi.y - piano) < 0.6:
			return true
	return false


## Vero mentre il giocatore (i piedi in [param piedi]) fa un passaggio obbligato lento senza sbagliare e senza
## fermarsi (vedi [member fermo_dopo]): un attraversamento sui gommoni ([method in_attraversamento]), una galleria
## bassa ([method in_tubo]) o l'approdo in fondo (gli ultimi [member approdo_tratto] m: lì il guado è obbligato).
func _passaggio_obbligato(piedi: Vector3, delta: float) -> bool:
	var dentro := in_attraversamento(piedi) or in_tubo(piedi) or _s_bersaglio > lunghezza() - approdo_tratto
	if not dentro:
		_fermo_t = 0.0
		_fermo_da = piedi
		return false
	if piedi.distance_to(_fermo_da) > fermo_passo:
		_fermo_da = piedi
		_fermo_t = 0.0
	else:
		_fermo_t += delta
	return _fermo_t < fermo_dopo


var _fermo_da := Vector3.ZERO
var _fermo_t := 0.0


## Vero se [param piedi] sono in un attraversamento sui gommoni: sopra il canale (o sul bordo delle banchine, dove si
## salta e si atterra), nel tratto dei gommoni di un attraversamento, fuori dall'acqua.
func in_attraversamento(piedi: Vector3) -> bool:
	var pr := proietta_vicino(piedi, _s_bersaglio)
	if absf(float(pr[1])) > canale + 0.6 or piedi.y < acqua - 0.05:
		return false
	var s := float(pr[0])
	for z in _zone_attraversamento:
		if s > float(z[0]) and s < float(z[1]):
			return true
	return false


## Vero se lei arriva a [param pos]: dentro il tunnel (non nella galleria di servizio, dietro il muro).
func _raggiungibile(pos: Vector3) -> bool:
	var pr := proietta_vicino(pos, _s_bersaglio)
	return absf(float(pr[1])) < muro - 0.1


## Come [method proietta], ma cerca solo vicino a [param s_prima] (ogni fotogramma: la strada è lunga).
func proietta_vicino(p: Vector3, s_prima: float, raggio := 30.0) -> Array:
	var i0 := maxi(_indice(maxf(s_prima - raggio, 0.0)), 0)
	var i1 := mini(_indice(minf(s_prima + raggio, lunghezza())) + 1, _s.size() - 1)
	var best := INF
	var bs := s_prima
	for i in range(i0, i1):
		var a := _pos(i)
		var c := _pos(i + 1)
		var ab := Vector2(c.x - a.x, c.z - a.z)
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var f := clampf(ap.dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var d := (ap - ab * f).length_squared()
		if d < best:
			best = d
			bs = _s[i] + (_s[i + 1] - _s[i]) * f
	return [bs, (p - punto(bs)).dot(destra(bs))]


func _s_vicino(p: Vector3, s_prima: float) -> float:
	return float(proietta_vicino(p, s_prima)[0])


# --- nel gioco: dopo SB1, la prima curva, le ripartenze --------------------------------------------------------------

## La prima curva del tunnel è passata (torre e condotte non si vedono più: si possono liberare).
signal prima_curva_passata

## Dopo quanti metri di tunnel la prima curva è alle spalle.
const PRIMA_CURVA := 55.0
## Lei riemerge quando la guardi dalla porta; se non la guardi, comunque quando hai fatto questi metri.
const RIEMERGE_COMUNQUE := 14.0

## Vero quando il tunnel è nel gioco (dopo SB1, o ripartendo da un suo checkpoint).
var attivo := false
var _curva_passata := false


## Il tunnel entra nel gioco: lei aspetta nella presa che il giocatore la guardi.
func attiva_tunnel() -> void:
	attivo = true
	ripartito = false


## Le scene di lei fuori dal vetro ([SceneTunnel]).
var scene: SceneTunnel
## La volta che ti supera e la seconda fuga ([MosseTunnel]).
var mosse: MosseTunnel
## Vero dopo una ripartenza da un checkpoint del tunnel: niente entrata dal vetro, lei c'è già.
var ripartito := false


## Si riparte dal checkpoint a [param s]: il serbatoio pieno, lei [member distanza_max] metri dietro (dal primo
## checkpoint, all'ingresso, riemerge di nuovo dalla presa dopo 2 s).
func riparti_da(s: float) -> void:
	attivo = true
	ripartito = true
	if scene:
		scene.azzera()
	if entra:
		entra.azzera(s)
	_curva_passata = s > PRIMA_CURVA
	_s_bersaglio = s
	if mosse:
		mosse.ferma()
		mosse.seconda_fuga(stazione != null and s > StazioneTunnel.CP_DENTRO + 1.0)
	var ferma := stazione != null and stazione.riparti_da(s)
	_rimetti_lampade(s - distanza_max if s > 20.0 else -TESTA - 1.0)
	# (il serbatoio pieno quando il giocatore è rimesso al checkpoint: la ripartenza rimette anche lo zaino com'era)
	# (nel gioco è già successo: la sala mette il tunnel un fotogramma dopo, e la tanica restava quella del salvataggio)
	var riempi := func():
		var p := GameState.player
		if p and is_instance_valid(p) and p.water_pack:
			p.water_pack.set_tank_amount(p.water_pack.tank_capacity)
	if GameState.is_restoring():
		GameState.player_respawned.connect(riempi, CONNECT_ONE_SHOT)
	else:
		riempi.call()
	if s < 20.0:
		lei_stato = Lei.VIA
		lei_tunnel.via()
		if GameState.morti_al_checkpoint > 0:
			# (dopo una morte niente scena: la si ritrova subito, al timer di sempre)
			preload("res://scripts/game/stato_tunnel.gd").fuori_vista = true
		if scene and scene.aspetta_il_vetro():
			return                 # (non l'ha ancora vista fuori dal vetro: la prima volta è lì, anche da F9 o da Continua)
		get_tree().create_timer(2.0, false).timeout.connect(riemergi)
	elif ferma:
		lei_stato = Lei.VIA
		lei_tunnel.via()
	else:
		insegui_da(maxf(s - distanza_max, StazioneTunnel.RIENTRA_S) if stazione and s > StazioneTunnel.CP_DENTRO else s - distanza_max)


## Lei riemerge? Il giocatore è nel tunnel e guarda la presa (o è già andato avanti).
func _guarda_la_presa() -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or p.camera == null:
		return
	var pr := proietta_vicino(p.global_position, maxf(_s_bersaglio, 2.0), 40.0)
	_s_bersaglio = float(pr[0])
	if absf(float(pr[1])) > muro + 0.5:
		return
	if scene and (scene.occupata() or scene.aspetta_il_vetro()):
		return                     # (la prima volta lei è fuori dal vetro: riemerge dopo la miccia)
	if stazione and stazione.trattiene():
		return
	if _s_bersaglio > RIEMERGE_COMUNQUE:
		riemergi()
		return
	var presa := punto(-1.0) + Vector3.UP * 2.0
	var verso := (presa - p.camera.global_position).normalized()
	if -p.camera.global_transform.basis.z.dot(verso) > 0.85:
		riemergi()


## La porta del bacino si chiude alle spalle (quando torre e condotte non ci sono più): il battente d'acciaio nel
## passaggio, chiuso.
func chiudi_porta_bacino() -> void:
	if find_child("PortaBacinoChiusa", true, false):
		return
	var p := punto(PORTA_S)
	var r := destra(PORTA_S)
	var d := direzione(PORTA_S)
	var porta := CSGBox3D.new()
	porta.name = "PortaBacinoChiusa"
	porta.size = Vector3(PORTA_LARGA, PORTA_ALTA, 0.06)
	porta.use_collision = true
	porta.collision_layer = Layers.WORLD
	porta.material = _mat("acciaio_porta_bacino", Color(0.32, 0.36, 0.38), 0.45, 0.8)
	add_child(porta)
	# a metà del passaggio fra il muro del tunnel e il muro della sala delle condotte
	var c := _al(p, r, Vector2(-muro - 0.35, piano + PORTA_ALTA * 0.5))
	porta.global_transform = Transform3D(Basis(d, Vector3.UP, -r), c)


## Il parapetto lungo la presa profonda (sui due bordi del canale, dalla testa a dove l'acqua torna al ginocchio):
## lì non si cade. Pali e due correnti di ferro.
func _parapetto_presa() -> void:
	var nodo := Node3D.new()
	nodo.name = "ParapettoPresa"
	add_child(nodo)
	var ferro := _mat_ferro()
	for lato: float in [-1.0, 1.0]:
		var s := -TESTA + 0.1
		var prima := Vector3.ZERO
		while s <= PRESA_FINO + 0.01:
			var q := _al(punto(s), destra(s), Vector2(lato * (canale + 0.06), piano))
			_palo(nodo, q, q + Vector3.UP * 1.05, 0.03, ferro)
			if prima != Vector3.ZERO:
				for h in [0.5, 1.0]:
					_palo(nodo, prima + Vector3.UP * h, q + Vector3.UP * h, 0.022, ferro)
			prima = q
			s += 1.75
	# (la collisione: un muretto invisibile alto 1,05 m lungo i due bordi, dove ci sono i pali)
	var facce := PackedVector3Array()
	for lato: float in [-1.0, 1.0]:
		var a := _al(punto(-TESTA), destra(-TESTA), Vector2(lato * (canale + 0.06), piano))
		var b := _al(punto(PRESA_FINO), destra(PRESA_FINO), Vector2(lato * (canale + 0.06), piano))
		_facce_quad(facce, [a, b, b + Vector3.UP * 1.05, a + Vector3.UP * 1.05])
	_corpo(nodo, facce)


# --- gli ostacoli (scelte 2C e 4C dell'utente) ------------------------------------------------------------------------

## La fascia gialla e nera sopra una bocca della galleria: un pezzo solo, lungo la bocca più 20 cm per parte, alto
## 30 cm, spesso 1,2 cm, che segue il muro (anche in curva: ogni vertice sul muro nel suo punto della strada); le
## strisce di traverso sono fatte con la geometria (niente texture sgranata, niente pezzi sovrapposti o fessure).
func _fascia_bocca(nodo: Node3D, sb: float, lato: float, y_bocca: float) -> void:
	var lung := GALLERIA_BOCCA + 0.4
	var a0 := sb - lung * 0.5
	var ya := y_bocca + 0.02
	var yb := y_bocca + 0.32
	var obliquo := 0.15
	var n := 12
	var giallo := SurfaceTool.new()
	giallo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nero := SurfaceTool.new()
	nero.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rett := PackedVector2Array([Vector2(a0, ya), Vector2(a0 + lung, ya), Vector2(a0 + lung, yb), Vector2(a0, yb)])
	# (un punto (s, y) della fascia nel mondo, staccato dal muro di [param su])
	var al_muro := func(q: Vector2, su: float) -> Vector3:
		return _muro_a(q.x, lato, q.y) - destra(q.x) * lato * su
	var passo := lung / float(n)
	for i in range(-2, n + 2):
		var s1 := a0 + passo * i
		var s2 := s1 + passo
		var striscia := PackedVector2Array([Vector2(s1, ya), Vector2(s2, ya), Vector2(s2 + obliquo, yb), Vector2(s1 + obliquo, yb)])
		for poly in Geometry2D.intersect_polygons(striscia, rett):
			var tri := Geometry2D.triangulate_polygon(poly)
			for k in range(0, tri.size(), 3):
				var tt := [al_muro.call(poly[tri[k]], 0.014), al_muro.call(poly[tri[k + 1]], 0.014), al_muro.call(poly[tri[k + 2]], 0.014)]
				_tri(giallo if posmod(i, 2) == 0 else nero, tt, -destra(poly[tri[k]].x) * lato)
	# i bordi (sopra, sotto, i due capi) dal muro alla faccia, in nero
	var bordo := PackedVector2Array()
	var m := 24
	for k in m + 1:
		bordo.append(Vector2(a0 + lung * float(k) / m, ya))
	for k in m + 1:
		bordo.append(Vector2(a0 + lung - lung * float(k) / m, yb))
	for k in bordo.size():
		var q0: Vector2 = bordo[k]
		var q1: Vector2 = bordo[(k + 1) % bordo.size()]
		var e := (q1 - q0)
		if e.length() < 1e-4:
			continue
		var normale := Vector3.UP if q0.y == yb and q1.y == yb else (Vector3.DOWN if q0.y == ya and q1.y == ya else direzione(q0.x) * signf(q0.x - sb))
		_quad(nero, [al_muro.call(q0, 0.002), al_muro.call(q1, 0.002), al_muro.call(q1, 0.014), al_muro.call(q0, 0.014)], normale)
	for coppia in [[giallo, _mat("fascia_gialla", Color(0.95, 0.74, 0.08), 0.6)], [nero, _mat("fascia_nera", Color(0.06, 0.06, 0.06), 0.7)]]:
		var mi := MeshInstance3D.new()
		mi.name = "Fascia"
		mi.mesh = (coppia[0] as SurfaceTool).commit()
		mi.material_override = coppia[1]
		nodo.add_child(mi)


## La galleria di servizio [param o] (un passaggio basso, voluto dall'utente): dietro il muro dal lato della galleria,
## dalla bocca d'entrata (prima del crollo) a quella d'uscita (dopo). Pavimento, soffitto basso, muro esterno, le
## teste e gli stipiti delle bocche nello spessore del muro; dentro, due plafoniere a filo del soffitto. Sopra le
## bocche la fascia gialla e nera e una lampada: si vedono al buio.
## Il bambino visto di sfuggita del tunnel (proposta approvata dall'utente il 25 ottobre, "i bambini visti di
## sfuggita"): l'agnellino sulla banchina sinistra, davanti alla bocca della prima galleria di servizio, girato verso
## chi arriva. Lo si vede da lontano mentre si scappa da lei; ti guarda, poi entra nella bocca della galleria (è
## piccolo, ci sta in piedi) e va dietro il muro, dove dalla banchina non si vede più, e sparisce.
## Sparisce solo dopo essere uscito dalla bocca in fondo, dietro lo spigolo: la galleria è dritta e illuminata, e a
## metà chi gli correva dietro e ci entrava vedeva che non c'era più (riscontro dell'utente sulla 0.3.16). Se lo si
## guarda ancora, corre via sulla banchina dopo il crollo, nel buio.
func _bambino_galleria() -> void:
	var g: Dictionary = {}
	for o in ostacoli:
		if o["tipo"] == "galleria":
			g = o
			break
	if g.is_empty():
		return
	var s0: float = float(g["s"]) - GALLERIA_BOCCA        # dove comincia la bocca
	var lato: float = g["lato"]
	var dentro := muro + spessore + GALLERIA_LARGA * 0.5    # il mezzo della galleria
	var al := func(s: float, u: float) -> Vector3: return _al(punto(s), destra(s) * lato, Vector2(u, piano))
	var b := BambinoSfuggita.new()
	b.name = "BambinoGalleria"
	b.scena = BAMBINO_AGNELLO
	b.position = al.call(s0 - 0.6, muro - 1.1)
	b.basis = Basis.looking_at(direzione(s0), Vector3.UP)  # (+Z verso chi arriva: guarda indietro lungo la strada)
	var lo: Vector3 = al.call(s0 - 42.0, canale)
	var hi: Vector3 = al.call(s0 - 8.0, muro)
	b.zona = AABB(lo, Vector3.ZERO).expand(hi).expand(al.call(s0 - 42.0, muro)).expand(al.call(s0 - 8.0, canale)).grow(0.3)
	b.zona.size.y = 3.0
	b.zona.position.y = piano - 0.2
	var s1: float = float(g["s"]) + float(g["lungo"]) + GALLERIA_BOCCA    # dove finisce la bocca d'uscita
	# (nella galleria un punto ogni 2 m sul suo mezzo: segue la curva del tunnel, e su una corda lunga il braccio entrava
	# nel muro; 0.3.21)
	var nel_mezzo := PackedVector3Array()
	var s_mezzo := s0 + 2.4
	while s_mezzo < s1 - 0.7 - 1.0:
		nel_mezzo.append(al.call(s_mezzo, dentro))
		s_mezzo += 2.0
	b.via = PackedVector3Array([al.call(s0 + 0.5, muro - 0.4), al.call(s0 + 0.7, dentro)]) + nel_mezzo + \
			PackedVector3Array([al.call(s1 - 0.7, dentro), al.call(s1 - 0.5, muro - 0.4), al.call(s1 + 1.0, muro - 1.1),
			al.call(s1 + 16.0, muro - 1.2)])
	b.sparisce_dopo = b.via.size() - 2       # (fuori dalla bocca d'uscita, dietro la sua testa)
	if StazioneTunnel.usa(g):
		# (nella stazione: per il collo basso, poi di lato dietro il muro del quadro, dove dalla bocca non si vede più)
		b.via = PackedVector3Array([al.call(s0 + 0.5, muro - 0.4), Vector3(-0.6, piano, 65.6), Vector3(-1.8, piano, 65.0),
				Vector3(-1.8, piano, 62.6), Vector3(-2.2, piano, 61.9)])
		b.sparisce_dopo = b.via.size() - 2
	b.da_dove = al.call(s0 - 18.0, muro - 1.2) + Vector3.UP * 1.6
	b.distanza_fuga = 12.0
	b.compare_lontano = 26.0     # (si corre guardando avanti: compare lontano, nel buio, a più di 26 m)
	# animato come il bambino col cubo (0.3.21, scelta A dell'utente "agnellini"): da fermo è vivo, primo passo vero e
	# piedi fermi a terra correndo
	b.fermo_vivo = true
	b.partenza_continua = true
	# il cucù con l'occhio (visione «bambini e squalo», 4), davanti all'unica strada asciutta. Prima: cucu = false
	b.cucu = true
	b.compare_lontano = 28.0
	add_child(b)


func _galleria(o: Dictionary) -> void:
	var nodo := Node3D.new()
	nodo.name = "Galleria_%d" % int(o["s"])
	add_child(nodo)
	var st := {"mosaico": SurfaceTool.new(), "graniglia": SurfaceTool.new()}
	if not vetrate.is_empty():
		st["vetro"] = SurfaceTool.new()
		st["guscio"] = SurfaceTool.new()
	for k in st:
		(st[k] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var facce := PackedVector3Array()
	var lato: float = o["lato"]
	var s0: float = float(o["s"]) - GALLERIA_BOCCA
	var s1: float = float(o["s"]) + float(o["lungo"]) + GALLERIA_BOCCA
	# (la banchina di questo lato è crollata davanti alla galleria: le lastre rotte vicino alle due teste)
	_crollo_lastre(nodo, float(o["s"]), float(o["lungo"]), lato, true)
	var u0 := muro                                  # il muro del tunnel (dentro)
	var u1 := muro + spessore                       # il retro del muro
	var u2 := u1 + GALLERIA_LARGA                   # il muro esterno della galleria
	var y0 := piano
	var y1 := piano + GALLERIA_ALTA
	# i pezzi ogni 0,5 m, spezzati anche dove le bocche finiscono e dove cominciano gli smussi: il muro fra le bocche
	# parte proprio dallo smusso, senza fessure (collaudo G1: nella curva a 425 lo spigolo e la fessura fra spalletta e
	# muro fermavano il giocatore)
	var bocca_a := float(o["s"])
	var bocca_b := float(o["s"]) + float(o["lungo"])
	var tagli: Array[float] = [bocca_a, bocca_a + GALLERIA_SMUSSO, bocca_b - GALLERIA_SMUSSO, bocca_b, s1]
	var passi: Array[float] = []
	var s_passo := s0
	while s_passo < s1 - 0.001:
		passi.append(s_passo)
		s_passo += 0.5
	for tg in tagli:
		passi.append(tg)
	passi.sort()
	var s := s0
	for t: float in passi:
		if t <= s + 0.001:
			continue
		var pa := punto(s)
		var pb := punto(t)
		var ra := destra(s) * lato
		var rb := destra(t) * lato
		var pezzi := [
			[[_al(pa, ra, Vector2(u0, y0)), _al(pb, rb, Vector2(u0, y0)), _al(pb, rb, Vector2(u2, y0)), _al(pa, ra, Vector2(u2, y0))], "graniglia", Vector3.UP],
			[[_al(pa, ra, Vector2(u0, y1)), _al(pb, rb, Vector2(u0, y1)), _al(pb, rb, Vector2(u2, y1)), _al(pa, ra, Vector2(u2, y1))], "mosaico", Vector3.DOWN],
			[[_al(pa, ra, Vector2(u2, y0)), _al(pb, rb, Vector2(u2, y0)), _al(pb, rb, Vector2(u2, y1)), _al(pa, ra, Vector2(u2, y1))], "mosaico", -ra],
		]
		# fra le bocche il muro del tunnel, visto dalla galleria (il suo retro c'è già, sopra la galleria; qui sotto lo
		# fa questa faccia)
		var m := (s + t) * 0.5
		if m > bocca_a + GALLERIA_SMUSSO and m < bocca_b - GALLERIA_SMUSSO:
			pezzi.append([[_al(pa, ra, Vector2(u1, y0)), _al(pb, rb, Vector2(u1, y0)), _al(pb, rb, Vector2(u1, y1)), _al(pa, ra, Vector2(u1, y1))], "mosaico", ra])
		for i_pz in pezzi.size():
			var pz: Array = pezzi[i_pz]
			_facce_quad(facce, pz[0])
			if i_pz == 2 and di_vetro(m) and m > bocca_a + 0.4 and m < bocca_b - 0.4:
				# la fessura di vetro sul mare, all'altezza degli occhi di chi va carponi, lunga quanto la galleria
				var ys := [0.0, FESSURA.x, FESSURA.y, GALLERIA_ALTA]
				for k in 3:
					_quad(st["vetro" if k == 1 else "mosaico"], [_al(pa, ra, Vector2(u2, y0 + ys[k])), _al(pb, rb, Vector2(u2, y0 + ys[k])),
							_al(pb, rb, Vector2(u2, y0 + ys[k + 1])), _al(pa, ra, Vector2(u2, y0 + ys[k + 1]))], -ra)
				for k in [1, 2]:
					# (il davanzale e l'architrave, spessi quanto il muro di fuori)
					_quad(st["graniglia"], [_al(pa, ra, Vector2(u2, y0 + ys[k])), _al(pb, rb, Vector2(u2, y0 + ys[k])),
							_al(pb, rb, Vector2(u2 + 0.16, y0 + ys[k])), _al(pa, ra, Vector2(u2 + 0.16, y0 + ys[k]))], Vector3.UP if k == 1 else Vector3.DOWN)
				continue
			_quad(st[pz[1]], pz[0], pz[2])
		if st.has("guscio"):
			# la galleria vista da fuori: il tetto e il muro esterno (con la sua fessura)
			var yt := y1 + 0.16
			_quad(st["guscio"], [_al(pa, ra, Vector2(u0, yt)), _al(pb, rb, Vector2(u0, yt)), _al(pb, rb, Vector2(u2 + 0.16, yt)), _al(pa, ra, Vector2(u2 + 0.16, yt))], Vector3.UP)
			var tagli_y: Array = [[y0 - 0.3, y0 + FESSURA.x], [y0 + FESSURA.y, yt]] if di_vetro(m) else [[y0 - 0.3, yt]]
			for ty in tagli_y:
				_quad(st["guscio"], [_al(pa, ra, Vector2(u2 + 0.16, ty[0])), _al(pb, rb, Vector2(u2 + 0.16, ty[0])), _al(pb, rb, Vector2(u2 + 0.16, ty[1])), _al(pa, ra, Vector2(u2 + 0.16, ty[1]))], ra)
		s = t
	# le teste della galleria (in fondo alle bocche) e gli stipiti nello spessore del muro
	for sc: float in [s0, s1]:
		var p := punto(sc)
		var r := destra(sc) * lato
		var verso := direzione(sc) * (1.0 if sc == s0 else -1.0)
		var q := [_al(p, r, Vector2(u0, y0)), _al(p, r, Vector2(u2, y0)), _al(p, r, Vector2(u2, y1)), _al(p, r, Vector2(u0, y1))]
		_quad(st["mosaico"], q, verso)
		_facce_quad(facce, q)
	# gli stipiti delle bocche, con lo spigolo verso la galleria smussato a 45 gradi: si gira nella galleria scivolando
	for sc: float in [bocca_a, bocca_b]:
		var p := punto(sc)
		var r := destra(sc) * lato
		var segno := -1.0 if sc == bocca_a else 1.0
		var verso := direzione(sc) * segno
		var q := [_al(p, r, Vector2(u0, y0)), _al(p, r, Vector2(u1 - GALLERIA_SMUSSO, y0)), _al(p, r, Vector2(u1 - GALLERIA_SMUSSO, y1)), _al(p, r, Vector2(u0, y1))]
		_quad(st["mosaico"], q, verso)
		_facce_quad(facce, q)
		var sm := sc - segno * GALLERIA_SMUSSO
		var pm := punto(sm)
		var rm := destra(sm) * lato
		var qs := [_al(p, r, Vector2(u1 - GALLERIA_SMUSSO, y0)), _al(pm, rm, Vector2(u1, y0)), _al(pm, rm, Vector2(u1, y1)), _al(p, r, Vector2(u1 - GALLERIA_SMUSSO, y1))]
		_quad(st["mosaico"], qs, (verso + r).normalized())
		_facce_quad(facce, qs)
	for k in st:
		var mi := MeshInstance3D.new()
		mi.name = "struttura_" + k     # (architettura per il controllo di posizionamento: muri e pavimenti)
		mi.mesh = (st[k] as SurfaceTool).commit()
		if mi.mesh.get_surface_count() == 0:
			mi.free()
			continue
		mi.material_override = mat_mosaico if k == "mosaico" else mat_graniglia
		if k in ["vetro", "guscio"]:
			mi.material_override = MareFuori.materiale(k)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			mi.set_meta(&"voluto", "vetrata e guscio del tunnel: architettura")
		nodo.add_child(mi)
	_corpo(nodo, facce)
	# la fascia gialla e nera sopra le bocche (sul muro, dal lato del tunnel) e una lampada a gabbia sopra ognuna, poi
	# le plafoniere: ognuna nel suo passo (tutto insieme col resto erano 11-23 ms; sonda del tunnel del 9 novembre)
	var dopo: Array = []
	for sb: float in [float(o["s"]) - GALLERIA_BOCCA * 0.5, float(o["s"]) + float(o["lungo"]) + GALLERIA_BOCCA * 0.5]:
		dopo.append(_galleria_bocca.bind(nodo, sb, lato, y1))
	dopo.append(_galleria_plafoniere.bind(nodo, o, lato, u1, u2, y1))
	aggiungi_passi(dopo)


## La fascia sopra una bocca della galleria e la lampada a gabbia sopra.
func _galleria_bocca(nodo: Node3D, sb: float, lato: float, y1: float) -> void:
	_fascia_bocca(nodo, sb, lato, y1)
	# (la lampada sopra la bocca, col fondo sopra i 2 m: sulla banchina si passa lì davanti)
	_lampada(nodo, sb, lato, piano + 2.45, 3.0)


## La stazione al posto della prima galleria ([StazioneTunnel]): la banchina crollata davanti, la bocca bassa con la sua fascia
## e la sua lampada, la lampada sopra quella d'uscita.
var stazione: StazioneTunnel


func _stazione(o: Dictionary) -> void:
	stazione = StazioneTunnel.new()
	stazione.name = "Stazione"
	stazione.sala = self
	add_child(stazione)
	var lato: float = o["lato"]
	_crollo_lastre(stazione, float(o["s"]), float(o["lungo"]), lato, true)
	# (davanti alla bocca bassa solo la fascia: la luce sta dietro, in fondo al collo, così si legge che si passa carponi)
	var fuori: Array = [_fascia_bocca.bind(stazione, float(o["s"]) - GALLERIA_BOCCA * 0.5, lato, piano + GALLERIA_ALTA),
			_lampada.bind(stazione, float(o["s"]) + float(o["lungo"]) + GALLERIA_BOCCA * 0.5, lato, piano + 2.6, 9.0),
			# (e una più avanti, forte: uscendo dal buio si vede da che parte si riprende)
			_lampada.bind(get_node(^"Luci"), 221.0, lato, piano + 2.9, 14.0)]
	aggiungi_passi(stazione.passi() + fuori + [func() -> void:
		# (un nome fisso anche alle strisce nere della fascia, la mesh dopo le gialle, per il controllo di posizionamento)
		var gialla := stazione.get_node_or_null(^"Fascia")
		if gialla:
			stazione.get_child(gialla.get_index() + 1).name = "FasciaNera"])


## Dentro la galleria: due plafoniere a filo del soffitto.
func _galleria_plafoniere(nodo: Node3D, o: Dictionary, lato: float, u1: float, u2: float, y1: float) -> void:
	for f in [0.33, 0.66]:
		var sp: float = lerpf(float(o["s"]), float(o["s"]) + float(o["lungo"]), f)
		var p := punto(sp)
		var r := destra(sp) * lato
		var c := _al(p, r, Vector2((u1 + u2) * 0.5, y1 - 0.02))
		var pl := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.5, 0.04, 0.25)
		pl.mesh = pm
		pl.material_override = _mat_plafoniera()
		nodo.add_child(pl)
		pl.global_transform = Transform3D(Basis.looking_at(direzione(sp), Vector3.UP), c)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.66)
		l.light_energy = 1.4
		l.omni_range = 4.0
		nodo.add_child(l)
		l.global_position = c - Vector3.UP * 0.15


## Un ostacolo su una banchina (vedi [member ostacoli]): la sua forma, la collisione e la luce.
## Le lastre di un crollo (le macerie, la banchina caduta nel canale): ognuna [s dal centro, u dall'asse, quota,
## misure (lunga, spessa, larga di traverso), giri in gradi (x, y, z: z alza la lunghezza verso +s), quale faccia ha il
## rivestimento (1: +y, -1: -y), "terra" (il punto più basso su [param pavimento]) / "muro" (il punto più lontano a filo
## del muro) / "sopra" (il punto più basso a pavimento + quota)]. Il rivestimento va in [param st_r], il calcestruzzo in
## [param st_c]. Restituisce per ogni lastra [centro, x, y, z, misure] (per i ferri dell'armatura).
func _lastre_crollate(st_r: SurfaceTool, st_c: SurfaceTool, facce: PackedVector3Array, sm: float, lato: float,
		lastre: Array, pavimento: float) -> Array:
	var ferri := []
	for l in lastre:
		# (ogni lastra nel suo punto della strada, anche in curva: s, la destra e la direzione lì)
		var sl := sm + float(l[0])
		var p := punto(sl)
		var r := destra(sl) * lato
		var d := direzione(sl)
		var m_loc := Basis(d, Vector3.UP, r)
		var rot: Vector3 = l[4]
		var b := m_loc * Basis.from_euler(rot * PI / 180.0)
		var ms: Vector3 = l[3]
		var x := b.x.normalized()
		var z := (b.z - x * b.z.dot(x)).normalized()
		var y := z.cross(x).normalized()
		var c := _al(p, r, Vector2(float(l[1]), pavimento + float(l[2])))
		var basso := INF
		var fuori := -INF
		for i in [-1, 1]:
			for j in [-1, 1]:
				for k in [-1, 1]:
					var q: Vector3 = c + x * ms.x * 0.5 * i + y * ms.y * 0.5 * j + z * ms.z * 0.5 * k
					basso = minf(basso, q.y)
					fuori = maxf(fuori, (q - p).dot(r))
		if String(l[6]).contains("terra"):
			c.y += pavimento - basso
		elif String(l[6]).contains("sopra"):
			c.y += pavimento + float(l[2]) - basso
		if String(l[6]).contains("muro"):
			c += r * (muro - fuori)
		var X := x * ms.x * 0.5
		var Y := y * ms.y * 0.5
		var Z := z * ms.z * 0.5
		var v := func(i: int, j: int, k: int) -> Vector3: return c + X * i + Y * j + Z * k
		var facce_l := [
			[v.call(1, -1, -1), v.call(1, 1, -1), v.call(1, 1, 1), v.call(1, -1, 1), X, 0],
			[v.call(-1, -1, 1), v.call(-1, 1, 1), v.call(-1, 1, -1), v.call(-1, -1, -1), -X, 0],
			[v.call(-1, 1, -1), v.call(-1, 1, 1), v.call(1, 1, 1), v.call(1, 1, -1), Y, 1],
			[v.call(-1, -1, -1), v.call(1, -1, -1), v.call(1, -1, 1), v.call(-1, -1, 1), -Y, -1],
			[v.call(-1, -1, 1), v.call(1, -1, 1), v.call(1, 1, 1), v.call(-1, 1, 1), Z, 0],
			[v.call(1, -1, -1), v.call(-1, -1, -1), v.call(-1, 1, -1), v.call(1, 1, -1), -Z, 0],
		]
		for q in facce_l:
			var qq := [q[0], q[1], q[2], q[3]]
			_quad(st_r if int(q[5]) == int(l[5]) else st_c, qq, q[4])
			_facce_quad(facce, qq)
		ferri.append([c, x, y, z, ms])
	return ferri


## I ferri dell'armatura che escono dai bordi rotti: ognuno [lastra, quale bordo lungo la sua lunghezza (1 o -1),
## dove lungo il bordo (frazione della mezza larghezza), lunghezza, direzione nelle coordinate della lastra]; partono
## dalla faccia del bordo (4 mm dentro).
func _ferri_armatura(nodo: Node3D, ferri: Array, elenco: Array, sopra: float) -> void:
	var ferro := _mat("ferro_armatura", Color(0.32, 0.2, 0.13), 0.85, 0.4)
	for fe in elenco:
		if int(fe[0]) >= ferri.size():
			continue
		var l: Array = ferri[int(fe[0])]
		var c: Vector3 = l[0]
		var lx: Vector3 = l[1]
		var ly: Vector3 = l[2]
		var lz: Vector3 = l[3]
		var ms: Vector3 = l[4]
		var dir_loc: Vector3 = fe[4]
		var bordo := c + lx * ms.x * 0.5 * float(fe[1]) + lz * ms.z * 0.5 * float(fe[2])
		var verso := (lx * dir_loc.x + ly * dir_loc.y + lz * dir_loc.z).normalized()
		var inizio := bordo - verso * 0.004
		if inizio.y < sopra + 0.05:
			continue
		_palo(nodo, inizio, inizio + verso * float(fe[3]), 0.009, ferro)


## Le lastre di una banchina crollata nel canale (da [param s0], lunga [param lungo], dal lato [param lato]): per ogni
## testa rotta una lastra grande appoggiata in salita contro la testa, una più piccola storta e due pezzi; in mezzo
## (se non [param solo_capi]) altre lastre storte. Tutte poggiano sul fondo del canale (e al muro), il pesante sotto;
## la graniglia della banchina sopra, il calcestruzzo sotto; i ferri dalle lastre grandi.
func _crollo_lastre(nodo: Node3D, s0: float, lungo: float, lato: float, solo_capi: bool) -> void:
	var sm := s0 + lungo * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s0 * 10.0) + 7
	var lastre := []
	for sgn: float in [-1.0, 1.0]:
		var e := sgn * lungo * 0.5
		lastre.append([e - sgn * 0.95, 5.0, 0.0, Vector3(1.6, 0.26, 2.0), Vector3(rng.randf_range(-6, 6), sgn * rng.randf_range(4, 12), sgn * 22.0), 1, "terra"])
		lastre.append([e - sgn * 2.2, 4.45, 0.0, Vector3(1.2, 0.24, 1.35), Vector3(rng.randf_range(4, 10), sgn * 15.0, -sgn * 8.0), 1, "terra"])
		lastre.append([e - sgn * 1.7, 5.85, 0.0, Vector3(0.5, 0.3, 0.45), Vector3(10, rng.randf_range(10, 50), 5), 1, "terra muro"])
		lastre.append([e - sgn * 0.45, 4.05, 0.0, Vector3(0.4, 0.25, 0.5), Vector3(0, rng.randf_range(10, 60), 12), -1, "terra"])
	if not solo_capi:
		var so := -lungo * 0.5 + 3.2
		var k := 0
		while so < lungo * 0.5 - 3.0:
			lastre.append([so, 5.4 if k % 2 == 0 else 4.6, 0.0, Vector3(1.3, 0.24, 1.3),
					Vector3(rng.randf_range(-15, 15), rng.randf_range(-30, 30), rng.randf_range(-12, 12)), 1 if k % 2 == 0 else -1, "terra"])
			lastre.append([so + 1.1, 4.3 if k % 2 == 0 else 5.6, 0.0, Vector3(0.55, 0.3, 0.5),
					Vector3(rng.randf_range(-10, 10), rng.randf_range(0, 90), rng.randf_range(-10, 10)), 1, "terra"])
			so += 2.4
			k += 1
	var st_g := SurfaceTool.new()
	st_g.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_c := SurfaceTool.new()
	st_c.begin(Mesh.PRIMITIVE_TRIANGLES)
	var facce := PackedVector3Array()
	var ferri := _lastre_crollate(st_g, st_c, facce, sm, lato, lastre, fondo)
	for coppia in [[st_g, mat_graniglia, "Lastre"], [st_c, _mat_cemento("calcestruzzo_volta", Color(0.58, 0.56, 0.52)), "Calcestruzzo"]]:
		var mi := MeshInstance3D.new()
		mi.name = coppia[2]
		mi.mesh = (coppia[0] as SurfaceTool).commit()
		mi.material_override = coppia[1]
		nodo.add_child(mi)
	_corpo(nodo, facce)
	_ferri_armatura(nodo, ferri, [[0, 1.0, 0.4, 0.4, Vector3(0.9, 0.3, 0.1)], [0, 1.0, -0.4, 0.35, Vector3(0.9, 0.2, -0.2)],
			[4, -1.0, 0.3, 0.4, Vector3(-0.9, 0.3, 0.2)], [4, -1.0, -0.3, 0.3, Vector3(-0.9, 0.2, -0.1)]], fondo)


## Una cassa da nave (centro [param c], larga lungo [param r], lunga lungo [param d], misure x alta x lunga): il corpo
## di assi un po' rientrato, i dodici spigoli rinforzati e una traversa in diagonale sui due fianchi lunghi (in
## [param scuro]), due reggette di ferro tutto attorno (in [param regge]).
func _cassa(st: SurfaceTool, scuro: SurfaceTool, regge: SurfaceTool, facce: PackedVector3Array, c: Vector3, r: Vector3,
		d: Vector3, misure: Vector3) -> void:
	var w := misure.x
	var h := misure.y
	var l := misure.z
	var b := 0.07                       # gli spigoli
	_scatola(st, facce, c, r, d, Vector3(w - 0.04, h - 0.04, l - 0.04))
	var y := Vector3.UP
	for i: float in [-1.0, 1.0]:
		for j: float in [-1.0, 1.0]:
			# i quattro montanti, i quattro correnti lungo d e i quattro lungo r
			_scatola(scuro, facce, c + r * (w - b) * 0.5 * i + d * (l - b) * 0.5 * j, r, d, Vector3(b, h, b))
			_scatola(scuro, facce, c + r * (w - b) * 0.5 * i + y * (h - b) * 0.5 * j, r, d, Vector3(b, b, l - 2.0 * b))
			_scatola(scuro, facce, c + d * (l - b) * 0.5 * i + y * (h - b) * 0.5 * j, r, d, Vector3(w - 2.0 * b, b, b))
	# la traversa in diagonale sui fianchi lunghi (verso il canale e verso il muro)
	for i: float in [-1.0, 1.0]:
		var diag := (d * (l - 2.0 * b) + y * (h - 2.0 * b) * i).normalized()
		_scatola_ruotata(scuro, facce, c + r * (w * 0.5 - 0.035) * i, diag, r, Vector3(Vector2(l - 2.0 * b, h - 2.0 * b).length(), 0.08, 0.05))
	# due reggette tutto attorno, a un terzo e due terzi dell'altezza, 5 mm fuori dagli spigoli
	for f: float in [-1.0 / 6.0, 1.0 / 6.0]:
		var cc := c + y * h * f
		for i: float in [-1.0, 1.0]:
			_scatola(regge, facce, cc + r * (w * 0.5 + 0.0025) * i, r, d, Vector3(0.005, 0.05, l + 0.01))
			_scatola(regge, facce, cc + d * (l * 0.5 + 0.0025) * i, r, d, Vector3(w + 0.01, 0.05, 0.005))


func _ostacolo(o: Dictionary) -> void:
	var nodo := Node3D.new()
	nodo.name = "Ostacolo_%s_%d" % [o["tipo"], int(o["s"])]
	add_child(nodo)
	var lato: float = o["lato"]
	var s0: float = o["s"]
	var lungo: float = o["lungo"]
	var sm := s0 + lungo * 0.5
	var p := punto(sm)
	var r := destra(sm) * lato
	var d := direzione(sm)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var facce := PackedVector3Array()
	var mat: Material = mat_graniglia
	var dopo: Array = []
	match String(o["tipo"]):
		"crollo":
			# la banchina caduta nel canale: lastre spezzate di traverso, appoggiate al fondo, al muro e alle teste rotte
			# (davanti a una galleria solo vicino alle teste: il resto è il canale dove si passa a guado)
			_crollo_lastre(nodo, s0, lungo, lato, _sotto_galleria(o))
			mat = mat_graniglia
		"carico":
			# il carico del relitto caduto sulla banchina: due colonne di casse da nave (le grandi sotto), il davanti
			# dritto alto 1,6 m (non ci si sale) e il forziere sopra la colonna verso il canale. Le casse sono vere: assi, spigoli rinforzati, una traversa in diagonale
			# e due reggette di ferro; la colonna verso il canale resta 10 cm dentro il bordo della banchina
			mat = _mat("cassa_assi", Color(0.5, 0.37, 0.22), 0.85)
			var scuro := SurfaceTool.new()
			scuro.begin(Mesh.PRIMITIVE_TRIANGLES)
			var regge := SurfaceTool.new()
			regge.begin(Mesh.PRIMITIVE_TRIANGLES)
			var uw := muro - 0.62
			var uc := canale + 0.1 + 0.575
			var mezzo_s := lungo * 0.25
			# [u, larga di traverso, quota del fondo, alta]
			for col in [[uw, 1.2, 0.0, 0.9], [uw, 1.2, 0.9, 0.7], [uc, 1.15, 0.0, 0.8], [uc, 1.15, 0.8, 0.75]]:
				for so: float in [-mezzo_s, mezzo_s]:
					var sc := sm + so
					var pc := punto(sc)
					var rc := destra(sc) * lato
					var dc := direzione(sc)
					var c := _al(pc, rc, Vector2(float(col[0]), piano + float(col[2]) + float(col[3]) * 0.5))
					_cassa(st, scuro, regge, facce, c, rc, dc, Vector3(float(col[1]), float(col[3]), lungo * 0.5 - 0.01))
			for coppia in [[scuro, _mat("cassa_spigoli", Color(0.27, 0.18, 0.1), 0.85), "Spigoli"], [regge, _mat_ferro(), "Reggette"]]:
				var mi_c := MeshInstance3D.new()
				mi_c.name = coppia[2]
				mi_c.mesh = (coppia[0] as SurfaceTool).commit()
				mi_c.material_override = coppia[1]
				nodo.add_child(mi_c)
			# (il forziere nel passo dopo: tutto insieme erano 11-19 ms; sonda del tunnel del 9 novembre)
			dopo.append(_ostacolo_forziere.bind(nodo, _al(p + d * 0.2, r, Vector2(uc, piano + 1.55)), -d))
		"cancello":
			_cancello(nodo, st, facce, s0, lato)
			mat = _mat_ferro()
		"macerie":
			# un pezzo di volta crollato (sotto il buco nella volta di ambienti-1): un mucchio di lastre di mosaico spezzate
			# e storte, le grandi sotto, due lastre ritte di traverso davanti (non si scavalca: alte 1,6-1,9 m e ripide),
			# una appoggiata al muro, i ferri dell'armatura che escono dai bordi rotti e i calcinacci intorno
			mat = mat_mosaico
			# il calcestruzzo delle lastre (il mosaico sta solo sulla faccia che era dentro la volta)
			var cls_st := SurfaceTool.new()
			cls_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			# [s dal centro, u dall'asse, quota, misure (lunga, spessa, larga di traverso), giri in gradi (x, y, z: z alza
			#  la lunghezza verso +s), dove va il mosaico (1: faccia +y, -1: faccia -y), "terra"/"muro"]
			var lastre := [
				[0.2, 5.0, 0.0, Vector3(2.0, 0.32, 2.4), Vector3(6, 5, -4), 1, "terra"],
				[-0.7, 4.4, 0.0, Vector3(1.4, 0.3, 1.3), Vector3(-10, 25, 14), -1, "terra"],
				[-0.5, 5.6, 0.0, Vector3(1.3, 0.3, 1.2), Vector3(12, -20, 10), 1, "terra muro"],
				[-0.9, 4.6, 0.0, Vector3(1.7, 0.28, 1.4), Vector3(15, 10, 48), -1, "terra"],
				[-0.8, 5.6, 0.0, Vector3(1.8, 0.28, 1.3), Vector3(-15, -12, 55), 1, "terra muro"],
				[0.5, 5.75, 0.6, Vector3(1.5, 0.25, 1.4), Vector3(60, -6, 8), 1, "terra muro"],
				[0.3, 4.6, 0.3, Vector3(1.3, 0.25, 1.1), Vector3(-30, 15, -40), -1, "terra"],
				[-0.1, 5.0, 0.95, Vector3(1.0, 0.24, 0.9), Vector3(20, 35, 25), 1, "sopra"],
				[0.9, 5.2, 0.0, Vector3(0.6, 0.5, 0.55), Vector3(8, 30, 12), 1, "terra"],
				[-1.4, 5.0, 0.0, Vector3(0.5, 0.35, 0.45), Vector3(0, 40, 18), -1, "terra"],
				[-1.3, 4.1, 0.0, Vector3(0.4, 0.3, 0.5), Vector3(10, 15, -10), 1, "terra"],
				[1.3, 4.3, 0.0, Vector3(0.9, 0.28, 0.8), Vector3(-20, -25, 30), -1, "terra"],
			]
			var ferri := _lastre_crollate(st, cls_st, facce, sm, lato, lastre, piano)
			var cls := MeshInstance3D.new()
			cls.name = "Calcestruzzo"
			cls.mesh = cls_st.commit()
			cls.material_override = _mat_cemento("calcestruzzo_volta", Color(0.58, 0.56, 0.52))
			nodo.add_child(cls)
			# i ferri dell'armatura che escono dai bordi rotti
			_ferri_armatura(nodo, ferri, [[3, 1.0, 0.3, 0.5, Vector3(0.9, 0.2, 0.2)], [3, 1.0, -0.3, 0.4, Vector3(0.9, 0.3, -0.2)],
					[4, 1.0, 0.25, 0.45, Vector3(0.9, -0.1, 0.3)], [5, 1.0, 0.0, 0.5, Vector3(0.9, 0.3, 0.1)],
					[0, -1.0, 0.6, 0.4, Vector3(-0.9, 0.3, 0.2)], [7, 1.0, 0.2, 0.35, Vector3(0.9, 0.2, -0.3)]], piano)
			# i calcinacci intorno: pezzi piccoli di malta e mosaico sul pavimento della banchina, davanti e attorno al mucchio
			var c_st := SurfaceTool.new()
			c_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var c_facce := PackedVector3Array()
			var rng := RandomNumberGenerator.new()
			rng.seed = 348
			for k in 34:
				var so := rng.randf_range(-2.1, 1.8)
				var u := rng.randf_range(canale + 0.15, muro - 0.15)
				if so > -1.5 and so < 1.6 and u > canale + 0.5:
					continue           # (sotto il mucchio no: solo intorno)
				var grande := k % 4 == 0
				var dim := Vector3(rng.randf_range(0.18, 0.34), rng.randf_range(0.1, 0.2), rng.randf_range(0.15, 0.3)) if grande \
						else Vector3(rng.randf_range(0.06, 0.2), rng.randf_range(0.04, 0.1), rng.randf_range(0.06, 0.18))
				var giro := rng.randf_range(0.0, TAU)
				var cx := d.rotated(Vector3.UP, giro)
				var cc := _al(p + d * so, r, Vector2(u, piano + dim.y * 0.5 + 0.001))
				_scatola_ruotata(c_st, c_facce, cc, cx, cx.cross(Vector3.UP), dim)
			var calc := MeshInstance3D.new()
			calc.name = "Calcinacci"
			calc.mesh = c_st.commit()
			calc.material_override = _mat_cemento("calcinacci", Color(0.72, 0.7, 0.64))
			nodo.add_child(calc)
			# sul mucchio non si sale (le lastre storte si scalerebbero a salti): un muro invisibile sopra, fino a 3 m
			var barriera := StaticBody3D.new()
			barriera.name = "Barriera"
			barriera.collision_layer = Layers.BARRIERS
			nodo.add_child(barriera)
			var bcs := CollisionShape3D.new()
			var bbox := BoxShape3D.new()
			bbox.size = Vector3(lungo, 3.0, muro - canale)
			bcs.shape = bbox
			barriera.add_child(bcs)
			barriera.global_transform = Transform3D(Basis(d, Vector3.UP, r), _al(p, r, Vector2((canale + muro) * 0.5, piano + 1.5)))
		"vetrina":
			# la vetrina del diorama dell'approdo caduta di traverso sulla banchina: dal bordo del canale al muro, alta
			# 1,6 m. La cornice di metallo, il fondo di sabbia e dentro un corallo; il vetro scuro (il diorama è spento)
			mat = _mat_ferro()
			var u0 := canale + 0.08
			var u1 := muro - 0.04
			var uc := (u0 + u1) * 0.5
			var lw := u1 - u0
			var h := 1.6
			for y in [0.03, h - 0.03]:
				for z in [-0.5, 0.5]:
					_scatola(st, facce, _al(p + d * z, r, Vector2(uc, piano + y)), r, d, Vector3(lw, 0.06, 0.06))
			for u in [u0 + 0.03, u1 - 0.03]:
				for z in [-0.5, 0.5]:
					_scatola(st, facce, _al(p + d * z, r, Vector2(u, piano + h * 0.5)), r, d, Vector3(0.06, h, 0.06))
				_scatola(st, facce, _al(p, r, Vector2(u, piano + 0.03)), r, d, Vector3(0.06, 0.06, 1.0))
				_scatola(st, facce, _al(p, r, Vector2(u, piano + h - 0.03)), r, d, Vector3(0.06, 0.06, 1.0))
			var vetro := MeshInstance3D.new()
			var vb := BoxMesh.new()
			vb.size = Vector3(lw - 0.06, h - 0.06, 0.94)
			vetro.mesh = vb
			vetro.material_override = _mat_vetro()
			nodo.add_child(vetro)
			vetro.global_transform = Transform3D(Basis(r, Vector3.UP, r.cross(Vector3.UP)), _al(p, r, Vector2(uc, piano + h * 0.5)))
			var cv := _mat("sabbia", Color(0.62, 0.55, 0.4), 0.95)
			var sabbia := MeshInstance3D.new()
			var sbm := BoxMesh.new()
			sbm.size = Vector3(lw - 0.12, 0.18, 0.86)
			sabbia.mesh = sbm
			sabbia.material_override = cv
			nodo.add_child(sabbia)
			sabbia.global_transform = Transform3D(Basis(r, Vector3.UP, r.cross(Vector3.UP)), _al(p, r, Vector2(uc, piano + 0.15)))
			_modello(nodo, "corallo", _al(p, r, Vector2(uc, piano + 0.24)), d, 1.0)
			# (il vetro chiude la vetrina anche per chi la urta: la collisione è la scatola intera)
			_scatola_solo_collisione(facce, _al(p, r, Vector2(uc, piano + h * 0.5)), r, d, Vector3(lw, h, 1.0))
	# (la mesh, la collisione e la luce nel passo dopo, dopo quelli aggiunti qui sopra)
	dopo.append(_ostacolo_fine.bind(nodo, st, facce, mat, sm, lato))
	aggiungi_passi(dopo)


## Il forziere sopra le casse del carico.
func _ostacolo_forziere(nodo: Node3D, pos: Vector3, verso: Vector3) -> void:
	SottomarinoArrediA2._doppia_faccia(_modello(nodo, "forziere", pos, verso, 1.0))


## La fine di un ostacolo: la mesh, la collisione e la luce.
func _ostacolo_fine(nodo: Node3D, st: SurfaceTool, facce: PackedVector3Array, mat: Material, sm: float, lato: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	nodo.add_child(mi)
	_corpo(nodo, facce)
	# la luce: una lampada a gabbia sul muro sopra l'ostacolo (si vede al buio da lontano)
	_lampada(nodo, sm, lato, piano + 3.1, 4.0)


## Il cancello di servizio chiuso col lucchetto, di traverso sulla banchina da [param lato] a [param s]: due pali
## (uno contro il muro, l'altro sul bordo del canale), la cornice, le sbarre, la catena col lucchetto.
func _cancello(nodo: Node3D, st: SurfaceTool, facce: PackedVector3Array, s: float, lato: float) -> void:
	var p := punto(s)
	var r := destra(s) * lato
	var d := direzione(s)
	var a := canale + 0.12
	var b := muro - 0.04
	var alto := 2.3
	for u in [a, b]:
		_scatola(st, facce, _al(p, r, Vector2(u, piano + alto * 0.5)), r, d, Vector3(0.08, alto, 0.08))
	for y in [0.15, alto - 0.1, alto * 0.5]:
		_scatola(st, facce, _al(p, r, Vector2((a + b) * 0.5, piano + y)), r, d, Vector3(b - a, 0.05, 0.05))
	var n := 14
	for k in n:
		var u := lerpf(a + 0.1, b - 0.1, float(k) / (n - 1))
		_scatola(st, facce, _al(p, r, Vector2(u, piano + alto * 0.5)), r, d, Vector3(0.025, alto - 0.3, 0.025))
	# la catena attorno al palo sul bordo e al cancello, col lucchetto
	var c := _al(p, r, Vector2(a + 0.18, piano + 1.1))
	for k in 5:
		var anello := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.025
		tm.outer_radius = 0.045
		anello.mesh = tm
		anello.material_override = _mat_ferro()
		nodo.add_child(anello)
		anello.global_position = c + Vector3.UP * (0.06 * float(k) - 0.12) - r * 0.09
		anello.global_transform.basis = Basis(d if k % 2 == 0 else r, PI * 0.5)
	var lucchetto := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(0.09, 0.11, 0.04)
	lucchetto.mesh = lb
	lucchetto.material_override = _mat_ottone()
	nodo.add_child(lucchetto)
	lucchetto.global_position = c - Vector3.UP * 0.2 - r * 0.09


## Dove vanno i gommoni di ogni attraversamento ([member attraversamenti]): si parte dal lato dell'ostacolo e si
## arriva a quello di fronte; il primo gommone sta al salto giusto dalla banchina di partenza, l'ultimo da quella di
## arrivo, quelli in mezzo in fila fra i due; lungo il canale sono sfalsati quanto serve perché fra un tubolare e
## l'altro ci sia il salto voluto. L'ultimo finisce [constant ATTRAVERSAMENTO_MARGINE] m prima dell'ostacolo.
func _disponi_gommoni() -> void:
	gommoni = []
	_zone_attraversamento = []
	var rg := GOMMONE_R + GOMMONE_T
	for att in attraversamenti:
		var s_ost: float = att[0]
		var salti: Array = att[1]
		var da := 1.0
		for o in ostacoli:
			if absf(float(o["s"]) - s_ost) < 0.01:
				da = float(o["lato"])
		var n := salti.size() - 1
		var lat0 := da * (canale - rg - float(salti[0]))
		var lat1 := -da * (canale - rg - float(salti[n]))
		var lats: Array = []
		for k in n:
			lats.append(lerpf(lat0, lat1, float(k) / maxf(n - 1, 1)))
		var lungo: Array = [0.0]
		for k in range(1, n):
			var dl: float = float(lats[k]) - float(lats[k - 1])
			var c := 2.0 * rg + float(salti[k])
			lungo.append(float(lungo[k - 1]) + sqrt(maxf(c * c - dl * dl, 0.0)))
		var s_ultimo := s_ost - ATTRAVERSAMENTO_MARGINE - rg
		for k in n:
			gommoni.append([s_ultimo - float(lungo[n - 1]) + float(lungo[k]), lats[k]])
		# il tratto di canale dell'attraversamento (per la distanza di lei: in_attraversamento)
		_zone_attraversamento.append([s_ultimo - float(lungo[n - 1]) - rg - 2.5, s_ultimo + rg + 2.5])


## Un gommone tondo delle rapide (sei posti) a [param s], scostato di [param off] dall'asse, che galleggia nel canale
## e dondola appena (chi ci sta sopra viene portato: AnimatableBody3D con sync_to_physics); legato con due corde ad
## anelli nella parete del canale più vicina, prima e dopo lungo il canale. La collisione segue la gomma: il tubolare
## a spicchi (ci si cammina sopra), il fondo e i sedili; dal fondo si risale sul tubolare saltando.
func _gommone(s: float, off: float) -> void:
	var p := punto(s)
	var r := destra(s)
	var d := direzione(s)
	# (tutti sotto "Gommoni": il controllo di posizionamento li guarda a parte, fermi in tre istanti del dondolio)
	var gruppo := get_node_or_null(^"Gommoni")
	if gruppo == null:
		gruppo = Node3D.new()
		gruppo.name = "Gommoni"
		add_child(gruppo)
	var nodo := Node3D.new()
	nodo.name = "Gommone_%d" % int(s)
	gruppo.add_child(nodo)
	var centro := Vector3(p.x, acqua - GOMMONE_SOTTO, p.z) + r * off
	var corpo := AnimatableBody3D.new()
	corpo.name = "Gommone"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	corpo.sync_to_physics = true
	corpo.set_meta(&"superficie", &"gomma")
	var giro := float(int(s * 13.0) % 60) * 0.1
	# (la posa di partenza la si tiene a parte: con sync_to_physics il corpo la prende al passo della fisica)
	var posa0 := Transform3D(Basis.looking_at(d, Vector3.UP).rotated(Vector3.UP, giro), centro)
	# la posa prima di entrare nella scena: entrato all'origine, con sync_to_physics il corpo ci restava fino al passo della
	# fisica dopo, cioè sopra il centro della piscina della sala (collaudo finale del 30 ottobre: un gommone per
	# fotogramma, all'altezza del bordo, mentre si costruisce il tunnel)
	corpo.transform = nodo.global_transform.affine_inverse() * posa0
	nodo.add_child(corpo)
	_collisione_gommone(corpo)
	var colori := [Color(0.95, 0.42, 0.12), Color(0.2, 0.62, 0.3), Color(0.95, 0.78, 0.15)]
	var gomma := StandardMaterial3D.new()
	gomma.albedo_color = colori[int(s) % 3]
	gomma.roughness = 0.55
	var nera := StandardMaterial3D.new()
	nera.albedo_color = Color(0.06, 0.06, 0.07)
	nera.roughness = 0.7
	var tubo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = GOMMONE_R - GOMMONE_T
	tm.outer_radius = GOMMONE_R + GOMMONE_T
	tm.rings = 48
	tm.ring_segments = 14
	tubo.mesh = tm
	tubo.material_override = gomma
	tubo.position = Vector3.UP * GOMMONE_T
	corpo.add_child(tubo)
	var disco := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = GOMMONE_R
	dm.bottom_radius = GOMMONE_R
	dm.height = 0.06
	disco.mesh = dm
	disco.material_override = nera
	disco.position = Vector3.UP * 0.03
	corpo.add_child(disco)
	for k in 6:
		var a := TAU * float(k) / 6.0
		var sedile := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.84, 0.36, 0.26)
		sedile.mesh = sb
		sedile.material_override = gomma
		corpo.add_child(sedile)
		sedile.transform = Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * 0.55 + Vector3.UP * 0.22)
	# le sei maniglie sul fianco del tubolare (anelli di gomma nera, come nel modello delle rapide)
	var maniglie: Array = []
	for k in 6:
		var a := TAU * float(k) / 6.0 + PI / 6.0
		var m := Vector3(cos(a), 0.0, sin(a))
		var q := m * (GOMMONE_R + GOMMONE_T * 0.9) + Vector3.UP * GOMMONE_T * 1.2
		var man := MeshInstance3D.new()
		var mm := TorusMesh.new()
		mm.inner_radius = 0.045
		mm.outer_radius = 0.07
		mm.rings = 12
		mm.ring_segments = 6
		man.mesh = mm
		man.material_override = nera
		corpo.add_child(man)
		# l'anello esce dal fianco del tubolare (lo tocca col bordo), dritto e girato lungo il fianco: la corda passa
		# nel suo foro, dalla parte di fuori (q sta 2,5 cm dentro la gomma)
		# (la gomma disegnata, a facce, sta fino a un centimetro dentro quella vera: l'anello entra di due)
		man.transform = Transform3D(Basis(m, Vector3.UP, m.cross(Vector3.UP)) * Basis(Vector3.RIGHT, PI * 0.5), q + m * 0.075)
		maniglie.append(q + m * 0.12)
	# le corde: dalle due maniglie più vicine agli anelli della parete più vicina, prima e dopo lungo il canale
	var lato := 1.0 if off >= 0.0 else -1.0
	var corde: Array = []
	var usate := {}
	for k: float in [-1.0, 1.0]:
		var sa := s + k * CORDA_LUNGO
		var pa := punto(sa)
		var ra := destra(sa)
		# la piastra sul muro, e l'anello che ne esce di piatto, girato lungo il canale: la corda passa nell'anello
		# (sotto il listello del bordo della banchina, che sporge 4 cm e scende di 6 cm: 20 cm sopra l'acqua)
		var muro_q := _al(pa, ra, Vector2(lato * canale, acqua + 0.2))
		var dentro := -ra * lato
		var piastra := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.14, 0.14, 0.02)
		piastra.mesh = pm
		piastra.material_override = _mat_ferro()
		nodo.add_child(piastra)
		# (staccata dal muro di un millimetro e mezzo: tocca la parete del canale senza entrare sotto la banchina)
		piastra.global_transform = Transform3D(Basis.looking_at(dentro, Vector3.UP), muro_q + dentro * 0.0115)
		var attacco := MeshInstance3D.new()
		var am := TorusMesh.new()
		am.inner_radius = 0.035
		am.outer_radius = 0.06
		attacco.mesh = am
		attacco.material_override = _mat_ferro()
		nodo.add_child(attacco)
		var da := direzione(sa)
		# (l'anello tocca la piastra col bordo; la corda passa nel suo foro, dalla parte del canale)
		attacco.global_transform = Transform3D(Basis(dentro, da, dentro.cross(da)), muro_q + dentro * 0.0815)
		var anello := muro_q + dentro * 0.1115
		var best := -1
		for j in maniglie.size():
			if usate.has(j):
				continue
			if best < 0 or (posa0 * (maniglie[j] as Vector3)).distance_to(anello) < (posa0 * (maniglie[best] as Vector3)).distance_to(anello):
				best = j
		usate[best] = true
		var corda := MeshInstance3D.new()
		corda.name = "Corda"
		corda.mesh = ImmediateMesh.new()
		corda.material_override = _mat_corda()
		corda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(corda)
		var lunga := (posa0 * (maniglie[best] as Vector3)).distance_to(anello) * (1.0 + CORDA_LASCO)
		corde.append({"mesh": corda, "anello": anello, "maniglia": maniglie[best], "lunga": lunga})
	_gommoni.append({"nodo": nodo, "corpo": corpo, "centro": centro, "base": posa0.basis,
			"fase": float(int(s * 7.0) % 10) * 0.6, "corde": corde})
	_aggiorna_gommone(_gommoni[_gommoni.size() - 1], 0.0)


## La collisione di un gommone, nel suo spazio: il tubolare come anello di spicchi convessi a sezione di dodecagono
## (circoscritto: la gomma tocca le facce, niente sta sospeso sopra), il fondo e i sedili come nel disegno.
func _collisione_gommone(corpo: AnimatableBody3D) -> void:
	var rr := GOMMONE_T / cos(PI / GOMMONE_LATI)
	for k in GOMMONE_SPICCHI:
		var punti := PackedVector3Array()
		for a in [TAU * k / GOMMONE_SPICCHI, TAU * (k + 1) / GOMMONE_SPICCHI]:
			var m := Vector3(cos(a), 0.0, sin(a))
			for j in GOMMONE_LATI:
				var b := TAU * (j + 0.5) / GOMMONE_LATI
				punti.append(m * (GOMMONE_R + rr * cos(b)) + Vector3.UP * (GOMMONE_T + rr * sin(b)))
		var forma := ConvexPolygonShape3D.new()
		forma.points = punti
		var cs := CollisionShape3D.new()
		cs.name = "Tubolare%d" % k
		cs.shape = forma
		corpo.add_child(cs)
	var fondo := CylinderShape3D.new()
	fondo.radius = GOMMONE_R - GOMMONE_T * 0.5
	fondo.height = 0.06
	var cf := CollisionShape3D.new()
	cf.name = "Fondo"
	cf.shape = fondo
	cf.position = Vector3.UP * 0.03
	corpo.add_child(cf)
	for k in 6:
		var a := TAU * float(k) / 6.0
		var sb := BoxShape3D.new()
		sb.size = Vector3(0.84, 0.36, 0.26)
		var cs := CollisionShape3D.new()
		cs.name = "Sedile%d" % k
		cs.shape = sb
		cs.transform = Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * 0.55 + Vector3.UP * 0.22)
		corpo.add_child(cs)


var _tempo_gommoni := 0.0


func _physics_process(delta: float) -> void:
	_tempo_gommoni += delta
	for g in _gommoni:
		_aggiorna_gommone(g, _tempo_gommoni)


## Ferma i gommoni all'istante [param t] del dondolio (controllo di posizionamento, scatti, test).
func ferma_gommoni(t: float) -> void:
	_tempo_gommoni = t
	for g in _gommoni:
		_aggiorna_gommone(g, t)


## Il dondolio di un gommone al tempo [param t] (pochi centimetri, si atterra sicuri) e le sue corde, che lo seguono.
func posa_gommone(g: Dictionary, t: float) -> Transform3D:
	var f: float = g["fase"]
	var su := 0.02 * sin(t * 1.3 + f)
	var giro := 0.025 * sin(t * 0.7 + f)
	var rollio := deg_to_rad(1.2) * sin(t * 0.9 + f * 1.7)
	return Transform3D((g["base"] as Basis) * Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, rollio), (g["centro"] as Vector3) + Vector3.UP * su)


func _aggiorna_gommone(g: Dictionary, t: float) -> void:
	var corpo: AnimatableBody3D = g["corpo"]
	var posa := posa_gommone(g, t)
	corpo.global_transform = posa
	# (con sync_to_physics il corpo prende la posa al passo della fisica: le corde seguono quella nuova da subito,
	# anche coi gommoni fermati per il controllo di posizionamento e gli scatti)
	corpo.set_meta(&"posa", posa)
	for c in g["corde"]:
		_corda(c["mesh"], punti_corda(corpo, c))


## I punti di una corda fra la sua maniglia (dove sta ora il gommone) e l'anello: una parabola con la freccia che
## viene dal lasco (più il gommone si avvicina all'anello, più pende).
func punti_corda(corpo: Node3D, c: Dictionary, n := 10) -> PackedVector3Array:
	var posa: Transform3D = corpo.get_meta(&"posa", corpo.global_transform)
	var a: Vector3 = posa * (c["maniglia"] as Vector3)
	var b: Vector3 = c["anello"]
	var dd := a.distance_to(b)
	var freccia := sqrt(maxf(0.0, 3.0 * dd * (float(c["lunga"]) - dd) / 8.0))
	# (quando il gommone si avvicina all'anello la corda pende di più, ma non tocca l'acqua: resta 5 cm sopra)
	freccia = minf(freccia, maxf(0.0, minf(a.y, b.y) - acqua - 0.05))
	var out := PackedVector3Array()
	for k in n + 1:
		var f := float(k) / n
		out.append(a.lerp(b, f) + Vector3.DOWN * freccia * 4.0 * f * (1.0 - f))
	return out


## Una corda morbida per i punti [param pts], fatta di nastri.
func _corda(mi: MeshInstance3D, pts: PackedVector3Array) -> void:
	var im := mi.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.018
	for k in range(1, pts.size()):
		var prev := pts[k - 1]
		var q := pts[k]
		var dir := (q - prev).normalized()
		var lat := dir.cross(Vector3.UP).normalized() * r
		var su := lat.cross(dir).normalized() * r
		for o in [[lat, su], [su, -lat], [-lat, -su], [-su, lat]]:
			var v0: Vector3 = o[0]
			var v1: Vector3 = o[1]
			# (Godot: le facce davanti girano in senso orario viste da fuori)
			for v in [prev + v0, q + v1, q + v0, prev + v0, prev + v1, q + v1]:
				im.surface_set_normal(((v - prev) - dir * (v - prev).dot(dir)).normalized())
				im.surface_add_vertex(v)
	im.surface_end()


## Un modello Meshy del fiume (assets/fiume_lento) a [param pos], girato verso [param verso], scalato.
func _modello(nodo: Node3D, nome: String, pos: Vector3, verso: Vector3, scala: float) -> Node3D:
	var n := (load(DIR_FIUME + nome + ".glb") as PackedScene).instantiate() as Node3D
	# (la prima get_faces() delle sue mesh, se è nel thread: FACCE_NEL_THREAD)
	aspetta_facce(n)
	usa_forme_salvate(nome, n)
	nodo.add_child(n)
	n.global_transform = Transform3D(Basis.looking_at(verso, Vector3.UP).scaled(Vector3.ONE * scala), pos)
	return n


## Le forme convesse dei modelli del tunnel calcolate prima e salvate (tools/genera_forme_tunnel.gd): accanto al GLB,
## "<nome>_forme.res", caricate nel thread con le altre [method risorse]. Calcolarle durante la costruzione costava
## 40-180 ms per modello (il primo corallo, il forziere, il palombaro). Sono le stesse del motore (test_forme_tunnel.gd).
const FORME := "_forme.res"


## Mette nelle cache le forme salvate delle mesh di [param n] (il modello [param nome] appena istanziato): la forma
## della collisione e l'involucro per sporgenze e appoggi. Si usano solo se la mesh è ancora quella (stesso AABB e
## stesso numero di vertici): se il GLB cambia senza rigenerarle, si ricalcolano come prima.
static func usa_forme_salvate(nome: String, n: Node3D) -> void:
	var f := DIR_FIUME + nome + FORME
	if senza_scorciatoie or not ResourceLoader.exists(f):
		return
	var r := load(f)
	var d: Dictionary = r.get_meta(&"forme", {}) if r else {}
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		var k := String(n.get_path_to(mi))
		if mi.mesh == null or not d.has(k):
			continue
		var e: Array = d[k]
		if e[2] != mi.mesh.get_aabb() or int(e[3]) != impronta(mi.mesh):
			continue
		if not _forme_convesse.has(mi.mesh):
			_forme_convesse[mi.mesh] = e[0]
		if not SottomarinoArrediA2._involucri.has(mi.mesh):
			SottomarinoArrediA2._involucri[mi.mesh] = e[1]


## Solo per i test (test_posizioni_tunnel.gd): niente forme salvate e sporgenze e appoggi su tutte le facce, come
## prima delle scorciatoie dei blocchi al primo avvio, per provare che le posizioni restano le stesse.
static var senza_scorciatoie := false


## Il numero di vertici di [param m] (per riconoscere una mesh cambiata).
static func impronta(m: Mesh) -> int:
	var n := 0
	if m is ArrayMesh:
		for i in m.get_surface_count():
			n += (m as ArrayMesh).surface_get_array_len(i)
	return n


## La collisione di un modello: per ogni sua mesh la forma convessa (si sbatte contro la sua sagoma, non contro una
## scatola invisibile più grande).
## Mesh -> la sua forma convessa semplificata (per [method _collisione_modello]).
static var _forme_convesse := {}


func _collisione_modello(n: Node3D) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Collisione"
	corpo.collision_layer = Layers.WORLD
	n.add_child(corpo)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var cs := CollisionShape3D.new()
		# (la stessa forma per la stessa mesh, calcolata una volta: ogni corallo la rifaceva, 100 ms l'uno)
		if not _forme_convesse.has(m.mesh):
			_forme_convesse[m.mesh] = m.mesh.create_convex_shape(true, true)
		cs.shape = _forme_convesse[m.mesh]
		corpo.add_child(cs)
		cs.global_transform = m.global_transform


## Abbassa o alza [param n] finché il suo punto più basso sta a [param quota] (poggia).
func _appoggia(n: Node3D, quota: float) -> void:
	var basso := INF
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := m.global_transform
		for v in SottomarinoArrediA2._involucro(m.mesh):
			basso = minf(basso, (xf * v).y)
	if basso < INF:
		n.global_position.y += quota - basso


## Una lampada a gabbia sul muro dal lato [param lato] a [param s], alla quota [param y], con la sua luce.
func _lampada(nodo: Node3D, s: float, lato: float, y: float, energia: float) -> void:
	var p := punto(s)
	var r := destra(s) * lato
	var muro_p := _al(p, r, Vector2(muro - 0.02, y))
	var l := (load("res://assets/enigma_acquari/lampada_gabbia.glb") as PackedScene).instantiate() as Node3D
	nodo.add_child(l)
	l.global_position = muro_p
	l.look_at(muro_p - r * 2.0, Vector3.UP)
	l.rotate_object_local(Vector3.UP, PI)
	_a_filo_del_muro(l, -r)
	var g := l.find_child("globo", true, false) as MeshInstance3D
	if g:
		g.material_override = _mat_globo()
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.76, 0.5)
	o.light_energy = energia * LAMPADE_TONDE
	o.omni_range = 10.0
	o.omni_attenuation = 1.3
	nodo.add_child(o)
	o.global_position = l.global_position - r * 0.4
	if not nodo is StazioneTunnel:
		_lampade.append([s, o, g, true, o.light_energy, null])


## L'involucro convesso della lampada a gabbia (SottomarinoArrediA2._involucro: la sua mesh ha 15 mila facce,
## 14-23 ms la prima volta, nella prima lampada di [method _fine]), calcolato con la stessa funzione in un thread a
## bassa priorità mentre si costruisce il resto; e il modello caricato qui, non nella prima lampada (8 ms). Solo a
## pezzi: tutto subito le lampade lo calcolano da sole, con lo stesso risultato.
const LAMPADA_GABBIA := "res://assets/enigma_acquari/lampada_gabbia.glb"
var _involucri_lavori: Array[_LavoroInvolucro] = []
## Solo per i test (test_tunnel_compiti_blocco.gd): ogni compito nel thread aspetta tanti ms prima di cominciare, come
## col pool occupato al primo avvio, così il thread principale arriva prima ad aspettarlo (l'ordine che bloccava).
static var ritardo_compiti_test := 0
## Solo per i test: i compiti del tunnel a bassa priorità come prima del 17 dicembre (per provare il blocco "prima").
static var compiti_bassa_priorita_test := false


class _LavoroInvolucro:
	var mesh: Mesh
	var punti := PackedVector3Array()
	var compito := -1
	var ritardo := 0

	func _init(m: Mesh) -> void:
		mesh = m
		ritardo = SalaSottomarino.ritardo_compiti_test

	## Nel thread: solo chiamate (nessun operatore senza tipo: crash_operatori_thread).
	func esegui() -> void:
		OS.delay_msec(ritardo)
		var forma: ConvexPolygonShape3D = mesh.create_convex_shape(true, false)
		if is_instance_valid(forma):
			punti = forma.points
		else:
			punti = mesh.get_faces()


## I modelli degli arredi di cui la prima Mesh.get_faces() si fa nel thread, all'inizio della costruzione a pezzi:
## costruisce anche l'albero dei triangoli della mesh (TriangleMesh, poi tenuto nella mesh), 28 ms per il pesce di
## vetroresina in un passo (collaudo di enigmi del 10 novembre). Le stesse facce: è la stessa chiamata.
## Poi anche l'ancora (le staffe) e il salvagente (SottomarinoArrediA1._salvagente): 29-33 ms nei loro passi.
const FACCE_NEL_THREAD := ["res://assets/fiume_lento/tartaruga.glb", "res://assets/fiume_lento/pesce_vetroresina.glb",
		"res://assets/fiume_lento/ancora.glb", "res://assets/fiume_lento/salvagente.glb"]
## Mesh -> _LavoroFacce, il compito nel thread della sua prima get_faces() (il lavoro tenuto qui: il Callable non lo tiene).
var _facce_lavori := {}
## La fila di _avvia_involucri: tiene i lavori finché il suo compito non è chiuso (il Callable non la tiene).
var _fila: _Fila


## Tutti i lavori nel thread del tunnel (facce degli arredi e involucri della lampada) in UN compito solo, uno dopo
## l'altro: ognuno chiede gli array della mesh al RenderingServer, cioè aspetta il thread principale, e così in ogni
## momento al più un thread del pool è tenuto da un lavoro del tunnel. Con sei compiti insieme, a 2 thread, li tenevano
## tutti mentre il renderer, sul principale e dentro il suo mutex, aspettava una compilazione di pipeline: fermo per
## sempre (candidata 0.5.0 del 17 dicembre, test_tunnel_posto_pipeline.gd col pool a 2 thread).
class _Fila:
	var lavori: Array[RefCounted] = []
	var passi: Array[Callable] = []

	## Nel thread: solo chiamate (nessun operatore senza tipo: crash_operatori_thread).
	func esegui() -> void:
		for c: Callable in passi:
			c.call()


class _LavoroFacce:
	var mesh: Mesh
	var compito := -1
	var ritardo := 0

	func _init(m: Mesh) -> void:
		mesh = m
		ritardo = SalaSottomarino.ritardo_compiti_test

	## Nel thread: solo la chiamata.
	func esegui() -> void:
		OS.delay_msec(ritardo)
		mesh.get_faces()


## Aspetta i compiti nel thread delle mesh di [param n] ([constant FACCE_NEL_THREAD]): prima di usare le sue mesh.
func aspetta_facce(n: Node) -> void:
	if _facce_lavori.is_empty():
		return
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if _facce_lavori.has(m):
			_aspetta_compito((_facce_lavori[m] as _LavoroFacce).compito)
			_facce_lavori.erase(m)


## Vero se qualche compito delle facce non è ancora finito: la costruzione a pezzi lo aspetta a fotogrammi prima dei
## passi che possono usare quelle mesh, così aspetta_facce li trova già finiti.
func facce_in_corso() -> bool:
	for m in _facce_lavori:
		if not compito_finito((_facce_lavori[m] as _LavoroFacce).compito):
			return true
	return false


## I compiti nel thread del tunnel aggiunti e non ancora chiusi con wait_for_task_completion (per i test).
static var _aperti := {}
## Quante volte il thread principale ha dovuto aspettare un compito non finito in _aspetta_compito (per i test).
static var attese_non_finiti := 0
## I compiti già chiusi da _aspetta_compito: i lavori della stessa fila hanno lo stesso compito, aspettato una volta sola
## (un secondo wait_for_task_completion, o is_task_completed, su un compito chiuso scrive «Invalid Task ID»).
static var _chiusi := {}


## Vero se il compito [param id] è finito (o già chiuso).
static func compito_finito(id: int) -> bool:
	return _chiusi.has(id) or WorkerThreadPool.is_task_completed(id)


static func compiti_in_corso() -> int:
	return _aperti.size()


## I compiti del tunnel sono ad alta priorità: chiedono gli array delle mesh al RenderingServer, cioè hanno bisogno del
## thread principale, e non devono mai tenere un posto a bassa priorità del pool (thread × low_priority_thread_ratio,
## con 4 thread uno solo), dove farebbero aspettare in fila i caricamenti in thread di ResourceLoader e gli altri
## compiti a bassa priorità che il principale aspetta (regola in docs/tecnico/thread/LEGGIMI.md; diagnosi del
## coordinatore del 17 dicembre sulla candidata 0.5.0, test_tunnel_posto_bassa.gd).
static func _nuovo_compito(c: Callable, nome: String) -> int:
	var id := WorkerThreadPool.add_task(c, not compiti_bassa_priorita_test, nome)
	_aperti[id] = true
	return id


## Chiude il compito [param id] senza mai restare fermi senza condizioni: i compiti chiedono gli array delle mesh al
## RenderingServer, che risponde solo quando il thread principale gira, e un wait_for_task_completion su un compito non
## finito si bloccava per sempre (Prova su Vulkan del 17 dicembre: primo_avvio fermo nella costruzione del tunnel, col
## pool occupato). Finché il compito non è finito il thread principale serve la coda del RenderingServer
## (force_sync) e riguarda; finito, wait_for_task_completion torna subito.
static func _aspetta_compito(id: int) -> void:
	if _chiusi.has(id):
		return
	if not WorkerThreadPool.is_task_completed(id):
		attese_non_finiti += 1
		while not WorkerThreadPool.is_task_completed(id):
			RenderingServer.force_sync()
			OS.delay_usec(100)
	WorkerThreadPool.wait_for_task_completion(id)
	_aperti.erase(id)
	_chiusi[id] = true


func _avvia_involucri() -> void:
	if not _costruendo or senza_scorciatoie or not _involucri_lavori.is_empty():
		return
	var fila := _Fila.new()
	if _facce_lavori.is_empty():
		for percorso: String in FACCE_NEL_THREAD:
			var modello := (load(percorso) as PackedScene).instantiate()
			for mi in modello.find_children("*", "MeshInstance3D", true, false):
				var m := (mi as MeshInstance3D).mesh
				if m != null and not _facce_lavori.has(m):
					var lavoro := _LavoroFacce.new(m)
					fila.lavori.append(lavoro)
					fila.passi.append(lavoro.esegui)
					_facce_lavori[m] = lavoro
			modello.free()
	var l := (load(LAMPADA_GABBIA) as PackedScene).instantiate()
	for mi in l.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null or SottomarinoArrediA2._involucri.has(m):
			continue
		var lavoro := _LavoroInvolucro.new(m)
		fila.lavori.append(lavoro)
		fila.passi.append(lavoro.esegui)
		_involucri_lavori.append(lavoro)
	l.free()
	if fila.passi.is_empty():
		return
	# (un compito solo per tutti, in fila: _Fila; ogni lavoro lo segna come suo, e si aspetta una volta sola)
	_fila = fila
	var id := _nuovo_compito(fila.esegui, "facce e involucri del tunnel")
	for lavoro in fila.lavori:
		lavoro.set(&"compito", id)


func _finisci_involucri() -> void:
	var t0 := Time.get_ticks_usec()
	var fotogrammi := 0
	# (ogni compito aspettato esce subito dall'elenco: se il tunnel esce a metà, _exit_tree aspetta solo gli altri; prima
	# li riaspettava tutti e un'uscita durante l'attesa scriveva «Invalid Task ID», ricontrollo di enigmi del 9 novembre)
	while not _involucri_lavori.is_empty():
		var lavoro: _LavoroInvolucro = _involucri_lavori[0]
		while not compito_finito(lavoro.compito):
			await get_tree().process_frame
			fotogrammi += 1
			# (il tunnel è uscito a metà: i compiti rimasti li aspetta _exit_tree)
			if not is_inside_tree():
				return
		_aspetta_compito(lavoro.compito)
		_involucri_lavori.pop_front()
		if not SottomarinoArrediA2._involucri.has(lavoro.mesh):
			SottomarinoArrediA2._involucri[lavoro.mesh] = lavoro.punti
	if OS.has_environment("TORRE_TEMPI"):
		print("tunnel involucri della lampada: pronti dopo %d fotogrammi di attesa (%.1f ms)" % [fotogrammi, (Time.get_ticks_usec() - t0) / 1000.0])


## Lo zaino col serbatoio del tunnel ([member serbatoio_tunnel], [member aspira_tunnel]); quello di fuori resta segnato
## sullo zaino e torna quando il tunnel esce dalla scena ([method _serbatoio_di_fuori]).
func _serbatoio_del_tunnel(pack: WaterPack) -> void:
	pack.set_meta(&"serbatoio_fuori", [pack.tank_capacity, pack.suck_rate])
	_zaino = pack
	pack.suck_rate = aspira_tunnel
	var pieno := pack.tank_amount >= pack.tank_capacity - 0.01
	pack.tank_capacity = serbatoio_tunnel
	pack.set_tank_amount(serbatoio_tunnel if pieno else minf(pack.tank_amount, serbatoio_tunnel))
	pack.tank_changed.emit(pack.tank_amount, pack.tank_capacity)


func _serbatoio_di_fuori() -> void:
	if _zaino and is_instance_valid(_zaino) and _zaino.has_meta(&"serbatoio_fuori"):
		var v: Array = _zaino.get_meta(&"serbatoio_fuori")
		_zaino.remove_meta(&"serbatoio_fuori")
		var pieno := _zaino.tank_amount >= _zaino.tank_capacity - 0.01
		_zaino.tank_capacity = float(v[0])
		_zaino.suck_rate = float(v[1])
		if pieno:
			_zaino.set_tank_amount(_zaino.tank_capacity)
		_zaino.tank_changed.emit(_zaino.tank_amount, _zaino.tank_capacity)
	_zaino = null


var _zaino: WaterPack


func _exit_tree() -> void:
	_serbatoio_di_fuori()
	# (i compiti nel thread si chiudono sempre, anche se il tunnel esce a metà della costruzione: senza fermarsi,
	# servendo il RenderingServer finché non finiscono, _aspetta_compito)
	for lavoro in _involucri_lavori:
		_aspetta_compito(lavoro.compito)
	_involucri_lavori.clear()
	for m in _facce_lavori:
		_aspetta_compito((_facce_lavori[m] as _LavoroFacce).compito)
	_facce_lavori.clear()
	_fila = null


## Mette [param n] col retro a contatto col muro dietro (con Posa): [param fuori] è la direzione fuori dal muro.
## Il muro è del tunnel: Posa guarda solo le mesh del tunnel lungo il raggio (con tutte quelle dell'albero la prima
## lampada costruiva la TriangleMesh della struttura dell'inseguimento, 42 ms, che il raggio attraversa solo nel riquadro).
func _a_filo_del_muro(n: Node3D, fuori: Vector3) -> void:
	var dietro := 0.0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := m.global_transform
		for v in SottomarinoArrediA2._involucro(m.mesh):
			dietro = maxf(dietro, ((xf * v) - n.global_position).dot(-fuori))
	var v := fuori.normalized()
	var p := n.global_position
	Posa.fissa_al_muro(n, v, dietro, false, [], _mesh_lungo(p + v * 0.3, p - v * Posa.PORTATA))


var _mesh_lista: Array = []
var _mesh_sporca := true


func _nodo_aggiunto(n: Node) -> void:
	if n is MeshInstance3D:
		_mesh_sporca = true


## Le mesh del tunnel visibili (fino al tunnel) il cui riquadro tocca il segmento [param da]-[param a].
func _mesh_lungo(da: Vector3, a: Vector3) -> Array:
	var out: Array = []
	# (l'elenco delle mesh del tunnel si rifà solo quando ne entra una nuova: cercarle a ogni lampada costava qualche ms)
	if _mesh_sporca:
		if not get_tree().node_added.is_connected(_nodo_aggiunto):
			get_tree().node_added.connect(_nodo_aggiunto)
		_mesh_lista = find_children("*", "MeshInstance3D", true, false)
		_mesh_sporca = false
	for n in _mesh_lista:
		if not is_instance_valid(n):
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_inside_tree() or not Posa._visibile(mi, self):
			continue
		if (mi.global_transform * mi.get_aabb()).grow(0.01).intersects_segment(da, a):
			out.append(mi)
	return out


var _materiali := {}


func _mat(nome: String, colore: Color, ruvido := 0.7, metallo := 0.0, emissione := Color.BLACK, forza := 0.0) -> StandardMaterial3D:
	if not _materiali.has(nome):
		var m := StandardMaterial3D.new()
		m.albedo_color = colore
		m.roughness = ruvido
		m.metallic = metallo
		if forza > 0.0:
			m.emission_enabled = true
			m.emission = emissione
			m.emission_energy_multiplier = forza
		_materiali[nome] = m
	return _materiali[nome]


## Il calcestruzzo rotto delle lastre crollate e dei calcinacci: il cemento del fiume (texture triplanare, bagnato),
## con la sua tinta (collaudo D1: i bordi spezzati lisci e beige sembravano cartone). Lo stesso shader del resto del
## tunnel: niente campioni nuovi.
func _mat_cemento(nome: String, tinta: Color) -> Material:
	if not _materiali.has(nome):
		var m := (load(DIR_FIUME + "mat_cemento.tres") as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter(&"albedo_tint", tinta)
		m.set_shader_parameter(&"uv_scale", 0.6)
		_materiali[nome] = m
	return _materiali[nome]


func _mat_ferro() -> StandardMaterial3D:
	return _mat("ferro", Color(0.22, 0.23, 0.24), 0.5, 0.75)


func _mat_vetro() -> StandardMaterial3D:
	if not _materiali.has("vetro"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.08, 0.2, 0.22, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.08
		m.metallic_specular = 0.8
		_materiali["vetro"] = m
	return _materiali["vetro"]


func _mat_cassa() -> StandardMaterial3D:
	return _mat("cassa", Color(0.36, 0.25, 0.15), 0.85)


func _mat_corda() -> StandardMaterial3D:
	return _mat("corda", Color(0.62, 0.55, 0.4), 0.9)


func _mat_globo() -> StandardMaterial3D:
	return _mat("globo", Color(1.0, 0.85, 0.55), 0.4, 0.0, Color(1.0, 0.7, 0.35), 3.0 * LAMPADE_TONDE)


func _mat_plafoniera() -> StandardMaterial3D:
	return _mat("plafoniera", Color(1.0, 0.95, 0.85), 0.4, 0.0, Color(1.0, 0.86, 0.66), 2.0)


## La fascia a strisce gialle e nere (pericolo: si passa accovacciati).
func _mat_strisce() -> StandardMaterial3D:
	if not _materiali.has("strisce"):
		var img := Image.create(64, 8, false, Image.FORMAT_RGB8)
		for x in 64:
			for y in 8:
				img.set_pixel(x, y, Color(0.95, 0.75, 0.1) if int((x + y) / 8) % 2 == 0 else Color(0.05, 0.05, 0.05))
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.roughness = 0.6
		_materiali["strisce"] = m
	return _materiali["strisce"]


## Solo la collisione di una scatola (centro, asse x lungo [param ax], asse z lungo [param az], misure).
func _scatola_solo_collisione(f: PackedVector3Array, c: Vector3, ax: Vector3, az: Vector3, misure: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_scatola(st, f, c, ax, az, misure)


## Una scatola con l'asse x lungo [param ax] (non per forza orizzontale) e l'asse z lungo [param az].
func _scatola_ruotata(st: SurfaceTool, f: PackedVector3Array, c: Vector3, ax: Vector3, az: Vector3, misure: Vector3) -> void:
	var x := ax.normalized()
	var z := (az - x * az.dot(x)).normalized()
	var y := z.cross(x).normalized()
	var X := x * misure.x * 0.5
	var Y := y * misure.y * 0.5
	var Z := z * misure.z * 0.5
	var v := func(i: int, j: int, k: int) -> Vector3: return c + X * i + Y * j + Z * k
	var facce_box := [
		[v.call(1, -1, -1), v.call(1, 1, -1), v.call(1, 1, 1), v.call(1, -1, 1), X],
		[v.call(-1, -1, 1), v.call(-1, 1, 1), v.call(-1, 1, -1), v.call(-1, -1, -1), -X],
		[v.call(-1, 1, -1), v.call(-1, 1, 1), v.call(1, 1, 1), v.call(1, 1, -1), Y],
		[v.call(-1, -1, -1), v.call(1, -1, -1), v.call(1, -1, 1), v.call(-1, -1, 1), -Y],
		[v.call(-1, -1, 1), v.call(1, -1, 1), v.call(1, 1, 1), v.call(-1, 1, 1), Z],
		[v.call(1, -1, -1), v.call(-1, -1, -1), v.call(-1, 1, -1), v.call(1, 1, -1), -Z],
	]
	for q in facce_box:
		_quad(st, [q[0], q[1], q[2], q[3]], q[4])
		_facce_quad(f, [q[0], q[1], q[2], q[3]])


# --- utilità ---------------------------------------------------------------------------------------------------------

## Il punto della faccia del muro dal lato [param lato] a [param s], alla quota [param y], come lo disegna la mesh:
## dritto fra una sezione e l'altra (ogni [constant PASSO_SEZIONE] metri dalla testa), non sulla curva esatta.
func _muro_a(s: float, lato: float, y: float) -> Vector3:
	var sa := -TESTA + floorf((s + TESTA) / PASSO_SEZIONE) * PASSO_SEZIONE
	var sb := sa + PASSO_SEZIONE
	var a := _al(punto(sa), destra(sa), Vector2(lato * muro, y))
	var b := _al(punto(sb), destra(sb), Vector2(lato * muro, y))
	return a.lerp(b, (s - sa) / PASSO_SEZIONE)


func _al(p: Vector3, r: Vector3, v: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.z) + r * v.x + Vector3.UP * v.y


## Un quadrilatero che si vede dal verso [param verso].
func _quad(st: SurfaceTool, q: Array, verso: Vector3) -> void:
	_tri(st, [q[0], q[1], q[2]], verso)
	_tri(st, [q[0], q[2], q[3]], verso)


## Un triangolo che si vede dal verso [param verso] (in Godot la faccia davanti gira in senso orario).
func _tri(st: SurfaceTool, t: Array, verso: Vector3) -> void:
	var n: Vector3 = ((t[1] as Vector3) - t[0]).cross((t[2] as Vector3) - t[0])
	if n.length_squared() < 1e-12:
		return
	var ordine := [0, 1, 2] if n.dot(verso) < 0.0 else [0, 2, 1]
	for i in ordine:
		st.set_normal(verso.normalized())
		st.add_vertex(t[i])


func _facce_quad(f: PackedVector3Array, q: Array) -> void:
	f.append_array(PackedVector3Array([q[0], q[1], q[2], q[0], q[2], q[3]]))


## Una scatola (centro, asse x lungo [param ax], asse z lungo [param az], misure) nella mesh e nella collisione.
func _scatola(st: SurfaceTool, f: PackedVector3Array, c: Vector3, ax: Vector3, az: Vector3, misure: Vector3) -> void:
	var x := ax.normalized() * misure.x * 0.5
	var y := Vector3.UP * misure.y * 0.5
	var z := az.normalized() * misure.z * 0.5
	var v := func(i: int, j: int, k: int) -> Vector3: return c + x * i + y * j + z * k
	var facce_box := [
		[v.call(1, -1, -1), v.call(1, 1, -1), v.call(1, 1, 1), v.call(1, -1, 1), x],
		[v.call(-1, -1, 1), v.call(-1, 1, 1), v.call(-1, 1, -1), v.call(-1, -1, -1), -x],
		[v.call(-1, 1, -1), v.call(-1, 1, 1), v.call(1, 1, 1), v.call(1, 1, -1), y],
		[v.call(-1, -1, -1), v.call(1, -1, -1), v.call(1, -1, 1), v.call(-1, -1, 1), -y],
		[v.call(-1, -1, 1), v.call(1, -1, 1), v.call(1, 1, 1), v.call(-1, 1, 1), z],
		[v.call(1, -1, -1), v.call(-1, -1, -1), v.call(-1, 1, -1), v.call(1, 1, -1), -z],
	]
	for q in facce_box:
		_quad(st, [q[0], q[1], q[2], q[3]], q[4])
		_facce_quad(f, [q[0], q[1], q[2], q[3]])


func _corpo(nodo: Node3D, facce: PackedVector3Array) -> void:
	if facce.is_empty():
		return
	var corpo := StaticBody3D.new()
	corpo.name = "Collisione"
	corpo.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(facce)
	sh.backface_collision = true
	cs.shape = sh
	corpo.add_child(cs)
	nodo.add_child(corpo)
