class_name RegiaShow
extends Node
## La scaletta della vasca dello show: lo spettacolo delle quattro, l'argano e la canzone rubata, la spina, l'ultima nota,
## l'applauso, la galleria. Muove lei solo per le strade d'acqua di ReteShow e non toglie mai i comandi al giocatore. Ogni
## scena si interrompe da sola se ne comincia un'altra (morte, ripartenza, giocatore che va avanti).

const BATTITO := 0.625
## Nel numero lei sta sulle punte dei tentacoli, come una ballerina: l'orlo della campana a tanto sopra il pelo.
const SULLE_PUNTE := ReteShow.PELO + 1.75

var zona: Node3D
## La scena in corso (per le prove).
var scena := ""
## Quanto è avanti l'ultima nota: 0 niente, 1 testa, 2 gomiti, 3 busto, 4 incombe.
var altezza_note := 0

var _id := 0
var _muto_t := 0.0
var _note_vive := false
var _seconda_volta := false
var _in_galleria := false
## Vero: nuota accanto a te dietro i vetri della galleria (com'era). Falso: dopo lo show ci sono minuti di quiete, senza di lei
## (coordinatore, 25 dicembre).
const LEI_IN_GALLERIA := false
## Da quanto il giocatore è fermo sulla stessa tappa senza che cambi niente (per gli aiuti).
var bloccato := 0.0
var _progresso := ""
var _indugio := 0.0

## Gli aiuti: a 75 s il faro lascia lei e indugia su quello che serve (il bambino col cubo lo muove), ogni 20 s; a 240 s la
## grata si alza da sola. Mai una scritta.
const AIUTO_FARO := 75.0
const AIUTO_GRATA := 240.0


var _bassa := false


## Quando lei è in scena davanti a te la lancia si abbassa: se no la copre, che sta in mezzo allo schermo. Appena spruzzi o
## aspiri torna su da sola (LanciaRiposta).
func _tieni_la_lancia() -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		_bassa = false   # (la zona nasce prima del giocatore: la posa si mette quando lui c'è)
		return
	var giu := _da_guardare(p)
	if giu == _bassa:
		return
	_bassa = giu
	if giu:
		LanciaRiposta.metti(p, &"vasca_show")
	else:
		LanciaRiposta.togli(p, &"vasca_show")


func _da_guardare(p: Player) -> bool:
	match scena:
		"attesa", "spettacolo": return zona.to_local(p.global_position).z > 17.2
		"argano", "applauso": return true
		"ultima_nota":
			# solo se guardi lei: verso le campane la lancia resta pronta
			if altezza_note < 1:
				return false
			var cam := p.get_viewport().get_camera_3d()
			return cam != null and (-cam.global_basis.z).angle_to(zona.lei.occhio() - cam.global_position) < deg_to_rad(20.0 if _bassa else 14.0)
	return false


func ferma() -> void:
	Audio.quadro(&"vuoto", 0.5, false)
	Audio.quadro(&"ascolto", 0.5, false)
	_id += 1
	scena = ""
	_note_vive = false
	_in_galleria = false
	if zona:
		zona.in_scena = false


func comincia(t: StringName) -> void:
	match t:
		&"tribuna":
			if zona.spettacolo and not _seconda_volta:
				_attesa()
			else:
				zona.luci.riaccendi()
		&"bordo":
			_al_bordo()
		&"isola":
			ferma()
			zona.luci.riaccendi()
		&"palco":
			_ultima_nota()


## Aspetta [param s] secondi di gioco. Falso se intanto la scena è finita.
func _dopo(s: float, id: int) -> bool:
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		if not is_inside_tree() or id != _id:
			return false
		if not get_tree().paused:
			t += get_physics_process_delta_time()
	return id == _id


## Lei va a [param nodo] per la strada d'acqua, sotto il pelo. Falso se la scena è finita.
func _va(nodo: String, vel: float, id: int) -> bool:
	var r: ReteShow = zona.rete
	zona.lei.modo = LeiShow.Modo.SOTTO
	zona.lei.clip("supina")
	r.vai_a(nodo, vel)
	while not r.arrivata():
		zona.lei.dove = r.pos
		zona.lei.guarda = Vector3(r.verso.x, 0, r.verso.z)
		await get_tree().physics_frame
		if not is_inside_tree():
			return false
		if id != _id:
			return false
	zona.lei.dove = r.pos
	return true


func _su(clip: String, guarda: Vector3, emersa := 1.0, quota := NAN) -> float:
	var l: LeiShow = zona.lei
	l.modo = LeiShow.Modo.SU
	l.dove = zona.rete.pos
	l.guarda = Vector3(guarda.x - l.dove.x, 0, guarda.z - l.dove.z)
	l.emersa = emersa
	l.quota = quota
	l.sguardo = 1.0 if clip in ["ascolta", "mento", "applaude"] else 0.0
	return l.clip(clip, 0.4, true)


func _apri_scena(nome: String) -> int:
	_id += 1
	scena = nome
	zona.in_scena = true
	zona.rete.comincia_scena()
	return _id


func _chiudi_scena(id: int) -> void:
	if id != _id:
		return
	scena = ""
	zona.in_scena = false
	zona.rete.fine_scena()


# --- Il posto vuoto -----------------------------------------------------------------------------------------------------

## Buio, e un posto libero in mezzo ai cartoni, con un filo di luce suo. Lo spettacolo comincia solo quando ti siedi. Chi
## scende dritto al bordo non lo vede.
var seduto := false


func _attesa() -> void:
	var id := _apri_scena("attesa")
	var z = zona
	z.rete.pos = ReteShow.NODI["casa"]
	z.lei.modo = LeiShow.Modo.SOTTO
	z.lei.dove = z.rete.pos
	z.lei.subito()
	z.luci.faro = 0.0
	z.luci.corrente = 0.0
	z.posto_libero(true)
	while not seduto:
		await get_tree().physics_frame
		if not is_inside_tree() or id != _id:
			return
	z.posto_libero(false)
	Audio.quadro(&"vuoto", 1.0)
	_spettacolo()


func siediti() -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or scena not in ["attesa", "spettacolo"]:
		return
	seduto = true
	p.accovacciato_forzato = true
	var v: Vector3 = zona.pubblico.vuoto
	p.global_position = zona.to_global(Vector3(v.x, StrutturaShow.FILA_H + 0.02, v.z - 0.58))
	p.look_at_point(zona.to_global(Vector3(0, 1.4, 7.4)))


## Seduto, ci si alza camminando.
func _seduta() -> void:
	if not seduto:
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p) or GameState.is_dying or scena not in ["attesa", "spettacolo"] \
			or Input.is_action_pressed(&"move_forward") or Input.is_action_pressed(&"move_back") \
			or Input.is_action_pressed(&"move_left") or Input.is_action_pressed(&"move_right"):
		seduto = false
		if p and is_instance_valid(p):
			p.accovacciato_forzato = false


# --- Lo spettacolo delle quattro --------------------------------------------------------------------------------------

func _spettacolo() -> void:
	var id := _apri_scena("spettacolo")
	_seconda_volta = true
	_vasca_vuota = false
	var z = zona
	var gente := Vector3(0, 0, 20)
	z.rete.pos = ReteShow.NODI["casa"]
	z.lei.modo = LeiShow.Modo.SOTTO
	z.lei.dove = z.rete.pos
	z.lei.subito()
	z.luci.faro = 0.0
	z.luci.corrente = 0.0
	z.luci.segue = "punto"
	z.luci.punto = ReteShow.NODI["s"] + Vector3.UP * 0.6
	if not await _dopo(5.0, id): return
	SuoniVasca.suona("rele", z.to_global(LuciShow.CABINA))
	z.luci.accendi_faro(2.2)
	if not await _dopo(1.2, id): return
	Audio.quadro(&"vuoto", 2.0, false)
	_suona("C")
	z.luci.corrente_a(1.0, 3.0)
	if not await _va("s", 4.5, id): return
	z.luci.segue = "lei"
	# si alza una cupola d'acqua: di spalle, poi si gira sul battere
	z.acque["Vasca"].splash(z.to_global(z.rete.pos), 1.6)
	Audio.suona(&"tuffo", z.to_global(z.rete.pos), 0.0, 0.7)
	_su("entra", Vector3(0, 0, -20), 1.0, ReteShow.PELO)
	z.lei.sali_a(SULLE_PUNTE, 2.6)
	if not await _dopo(3.0, id): return
	_su("giravolta", gente, 1.0, SULLE_PUNTE)
	if not await _dopo(3.0, id): return
	_su("saluta", gente, 1.0, SULLE_PUNTE)
	if not await _dopo(BATTITO * 5.0, id): return
	_su("riverenza", gente, 1.0, SULLE_PUNTE)
	if not await _dopo(3.4, id): return
	# la musica salta a B: la grata è chiusa, accarezza le sbarre
	_suona("B")
	_su("ascolta", z.casse["B"].position, 1.0)
	if not await _dopo(0.9, id): return
	if not await _va("sbarre", 4.5, id): return
	_su("ascolta", z.casse["B"].position, 0.9)
	if not await _dopo(2.8, id): return
	# salta ad A: posa i due gommoni ai loro anelli, sparisce sotto il grigliato, e la vasca resta vuota con la strada fatta
	_suona("A")
	_su("ascolta", z.casse["A"].position, 0.9)
	if not await _dopo(0.8, id): return
	if not await _va("casa", 5.5, id): return
	_vasca_vuota = true
	z.rete.posa_i_gommoni()
	_su("culla", gente, 0.95)
	if not await _dopo(ReteShow.SCIVOLA_T, id): return
	if not await _va("A", 5.0, id): return
	_su("ascolta", z.casse["A"].position, 0.9)
	if not await _dopo(5.0, id): return
	# il nastro si strappa, una nota prima della fine
	_suona("")
	SuoniVasca.suona("nastro_strappa", z.casse["A"].global_position)
	if not await _dopo(0.8, id): return
	if not await _va("applauso", 6.0, id): return
	_su("aspetta_applauso", gente, 1.0, SULLE_PUNTE)
	if not await _dopo(2.4, id): return
	SuoniVasca.suona("applauso_due", z.to_global(Vector3(8.0, 1.0, 19.0)))
	if not await _dopo(1.6, id): return
	SuoniVasca.suona("applauso_cinque", z.to_global(Vector3(3.0, 1.0, 20.0)))
	if not await _dopo(2.2, id): return
	_su("ascolta", Vector3(-13, 0, 10), 1.0)
	if not await _dopo(0.9, id): return
	_vasca_vuota = false
	_chiudi_scena(id)


## Solo nelle scene: una cassa suona da sola (vuoto: silenzio), senza che la rete la conti.
func _suona(quale: String) -> void:
	zona.veri.musica(quale != "")
	for k in zona.casse:
		zona.casse[k].suona(k == quale)
		zona.casse[k].resta = 1.0 if k == quale else 0.0


## Nello spettacolo, mentre suona A: la vasca è vuota e la strada è fatta. Chi ha capito corre, e passa: non si interrompe.
var _vasca_vuota := false


func _al_bordo() -> void:
	# chi scende al bordo durante il numero lo interrompe: lei va a riprendersi i suoi gommoni
	if scena == "spettacolo":
		if _vasca_vuota:
			return
		_id += 1
		var id := _id
		_su("ascolta", zona.rete.giocatore, 1.0)
		_suona("")
		if not await _dopo(1.2, id): return
		_chiudi_scena(id)
	zona.luci.riaccendi()


# --- L'isola: l'argano, la canzone rubata, il gommone che scoppia -------------------------------------------------------

func argano() -> void:
	var z = zona
	var id := _apri_scena("argano")
	z.raggiunta(&"isola")
	_suona("")
	SuoniVasca.suona("catena", z.argano.global_position)
	z.rete.riprendi_i_gommoni()
	if not await _strada_o_attacco("A", 6.0, id): return
	# stacca la cassa dal palo e se la stringe al petto
	var cassa: Node3D = z.casse["A"]
	_su("abbraccia", cassa.position, 0.95)
	_suona("A")
	if not await _aspetta_o_attacco(1.2, id): return
	SuoniVasca.suona("cavo_salta", cassa.global_position)
	z.luci.segue = "lei"
	_porta_cassa = true
	# due giri attorno all'isola, sott'acqua, con la canzone che si affoga
	for n in ["so", "s", "se", "est", "casa", "ovest", "so", "s", "se", "est", "abbraccio"]:
		if not await _strada_o_attacco(n, 7.0, id): return
	_porta_cassa = false
	_suona("")
	cassa.visible = false
	cassa.viva = false
	# risale dietro al gommone 2, se lo stringe
	var g: GommoneShow = z.gommoni[2]
	_su("abbraccia", g.posizione(), 0.95)
	z.acque["Vasca"].splash(z.to_global(z.rete.pos), 1.2)
	if not await _aspetta_o_attacco(1.8, id): return
	SuoniVasca.suona("gomma_stride", g.corpo.global_position)
	var t := 0.0
	while t < 3.4:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if id != _id: return
		t += get_physics_process_delta_time()
		g.stretta = smoothstep(0.0, 1.0, t / 3.4) + 0.03 * sin(t * 40.0) * (t / 3.4)
		if _esposto():
			_attacca_dalla_scena(id)
			return
	_bang()
	if not await _aspetta_o_attacco(1.5, id): return
	# prova a farla stare in piedi, la posa, la liscia
	z.lei.clip("culla")
	if not await _aspetta_o_attacco(2.4, id): return
	# va a prendere gli ultimi due, stavolta con la punta delle dita, e te li mette ai lati
	if not await _strada_o_attacco("n", 3.5, id): return
	_su("dirige", Vector3(1, 0, -5), 0.9)
	z.rete.prendi_gli_ultimi()
	if not await _aspetta_o_attacco(1.2, id): return
	if not await _strada_o_attacco("casa", 2.2, id): return
	# l'ultimo strattone della catena
	SuoniVasca.suona("cavo_salta", z.to_global(Vector3(0, 8.0, -12.7)), -4.0, 0.8)
	z.apri_il_sipario()
	if not await _aspetta_o_attacco(0.8, id): return
	scena = ""
	_id += 1
	z.in_scena = false
	z.rete.fine_argano()


var _porta_cassa := false


## Il botto: il gommone 2. L'altro le scappa, e si sgonfia via sull'acqua.
func _bang() -> void:
	var g: GommoneShow = zona.gommoni[2]
	g.stretta = 0.0
	SuoniVasca.suona("scoppio", g.corpo.global_position)
	zona.rete.perdi_gommone(2)
	zona.acque["Vasca"].splash(g.corpo.global_position, 2.0)
	SuoniVasca.suona("sgonfia", zona.gommoni[1].corpo.global_position, -3.0)
	zona.gommoni[1].scappa(Vector3(-7.2, ReteShow.PELO, 9.0))
	zona.rete.perdi_gommone(1)


func _esposto() -> bool:
	return zona.rete.posto != ReteShow.Posto.SALVO


## Se il giocatore lascia l'isola durante la scena lei molla tutto e viene (i due gommoni si perdono lo stesso).
func _attacca_dalla_scena(id: int) -> void:
	if id != _id:
		return
	_id += 1
	scena = ""
	_porta_cassa = false
	_suona("")
	zona.casse["A"].visible = false
	if not zona.gommoni[2].scoppiato:
		_bang()
	zona.in_scena = false
	zona.rete.fine_argano()
	var id2 := _id
	if await _dopo(ReteShow.RIPRENDE_T, id2):
		zona.apri_il_sipario()


func _strada_o_attacco(nodo: String, vel: float, id: int) -> bool:
	var r: ReteShow = zona.rete
	zona.lei.modo = LeiShow.Modo.SOTTO
	zona.lei.clip("supina")
	r.vai_a(nodo, vel)
	while not r.arrivata():
		zona.lei.dove = r.pos
		zona.lei.guarda = Vector3(r.verso.x, 0, r.verso.z)
		await get_tree().physics_frame
		if not is_inside_tree():
			return false
		if id != _id:
			return false
		if _esposto():
			_attacca_dalla_scena(id)
			return false
	return true


func _aspetta_o_attacco(s: float, id: int) -> bool:
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		if not is_inside_tree():
			return false
		if id != _id:
			return false
		t += get_physics_process_delta_time()
		if _esposto():
			_attacca_dalla_scena(id)
			return false
	return true


# --- La spina ----------------------------------------------------------------------------------------------------------

func spina() -> void:
	var z = zona
	_id += 1
	var id := _id
	SuoniVasca.suona("rele", z.to_global(LuciShow.CABINA), 3.0, 0.8)
	Audio.silenzio(1.6)
	z.luci.faro = 0.0
	z.luci.corrente_a(0.0, 0.08)
	if not await _dopo(1.6, id): return
	# il faro si riaccende addosso a te
	z.luci.segue = "giocatore"
	z.luci._mira = z.rete.giocatore + Vector3.UP * 0.9
	z.luci.faro = 1.0
	SuoniVasca.suona("rele", z.to_global(LuciShow.CABINA), 0.0, 1.2)


# --- L'ultima nota ------------------------------------------------------------------------------------------------------

const QUOTE := [-1.0, 0.30, 0.58, 0.82, 1.0]
const AVANTI := [0.0, 0.0, -0.25, -0.5, -0.75]


func _ultima_nota() -> void:
	var z = zona
	_id += 1
	var id := _id
	scena = "ultima_nota"
	altezza_note = 0
	_seconda_volta = true
	z.luci.segue = "punto"
	z.luci.punto = VascaShow.POSTO_NOTE + Vector3.UP * 0.8
	z.luci.faro = 1.0
	z.luci.corrente_a(0.35, 1.0)
	# se è chiusa nel bacino deve prima piegare la grata; poi arriva al pozzo per la sua strada
	while z.rete.fase in [ReteShow.Fase.CHIUSA, ReteShow.Fase.INTERDETTA, ReteShow.Fase.ATTACCO]:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if id != _id: return
	z.in_scena = true
	z.rete.comincia_scena()
	if not await _va("pozzo", 6.0, id): return
	# aspetta che il giocatore sia in fondo al palco, dove batte il faro
	while z.rete.giocatore.z > -17.8:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if id != _id: return
	if not await _dopo(0.8, id): return
	z.campane.attive = true
	z.luci.riflesso_a = 1.0
	_note_vive = true
	_muto_t = 0.0
	if not z.campane.coppia_giusta.is_connected(_su_coppia):
		z.campane.coppia_giusta.connect(_su_coppia)
		z.campane.sbagliata.connect(_su_sbagliata)
		z.campane.suonata.connect(func(_i: int): _muto_t = 0.0)
		z.campane.ultima_nota.connect(_su_ultima)
	_alza(1)
	_canta_coppia(id)


func _alza(n: int) -> void:
	altezza_note = n
	var l: LeiShow = zona.lei
	l.modo = LeiShow.Modo.SU
	l.dove = zona.rete.pos + Vector3(-1.0 * n / 4.0, 0, AVANTI[n])
	l.guarda = VascaShow.POSTO_NOTE - l.dove
	l.emersa = QUOTE[n]
	l.sguardo = 1.0
	zona.acque["Pozzo"].splash(zona.to_global(l.dove), 0.6 + 0.15 * n)


## Canta le due note della coppia e indica le due campane, che le rispondono appena.
func _canta_coppia(id: int) -> void:
	var c: CampaneShow = zona.campane
	if not await _dopo(0.7, id): return
	if not _note_vive:
		return
	if c.coppia >= CampaneShow.COPPIE.size():
		_non_sa(id)
		return
	for i: int in CampaneShow.COPPIE[c.coppia]:
		zona.lei.clip("dirige", 0.25, true)
		zona.lei.guarda = VascaShow.POSTO_NOTE - zona.lei.dove
		SuoniVasca.suona("canto_" + CampaneShow.NOTE[i], zona.lei.occhio())
		c._dondola[i] = maxf(c._dondola[i], 0.10)
		_muto_t = 0.0
		if not await _dopo(0.95, id): return
	zona.lei.clip("ascolta", 0.5)


## Arriva alla fine e sbaglia: mezzo tono sopra, il dito a mezz'aria dove non c'è niente. Riprova. Guarda te.
func _non_sa(id: int) -> void:
	Audio.quadro(&"ascolto", 1.5)
	while id == _id and _note_vive:
		for i in 2:
			zona.lei.clip("dirige", 0.25, true)
			SuoniVasca.suona("canto_do_sbagliato", zona.lei.occhio())
			if not await _dopo(1.7, id): return
			if not _note_vive: return
		zona.lei.clip("ascolta", 0.5)
		if not await _dopo(3.5, id): return


func _su_coppia(n: int) -> void:
	if not _note_vive:
		return
	SuoniVasca.suona("canto_gioia", zona.lei.occhio(), -4.0)
	_alza(n + 1)
	_id += 1
	_canta_coppia(_id)


func _su_sbagliata() -> void:
	if not _note_vive or zona.campane.coppia >= CampaneShow.COPPIE.size():
		return
	SuoniVasca.suona("canto_smorfia", zona.lei.occhio(), -3.0)
	_id += 1
	_canta_coppia(_id)


func _su_ultima(intero: bool) -> void:
	if not _note_vive:
		return
	_note_vive = false
	_id += 1
	var id := _id
	var z = zona
	scena = "applauso" if intero else "urlo"
	Regista.fatto(&"ultima_nota", 3)
	Audio.quadro(&"ascolto", 0.3, false)
	z.raggiunta(&"palco")
	if not intero:
		# chi va dritto al do: la botola si apre lo stesso, lei resta col numero a metà
		if not await _dopo(0.5, id): return
		Audio.suona(&"lei_urlo", z.lei.occhio())
		z.lei.clip("inseguimento/incombe")
		z.chiudi_gioco()
		if not await _dopo(1.2, id): return
		_foto()
		return
	# (la campana, un secondo di silenzio, e a 2 s lei la canta giusta)
	Audio.suona(&"nota_campana", z.campane._tubi[CampaneShow.DO], 3.0)
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void: Audio.silenzio(1.1))
	get_tree().create_timer(2.0, false).timeout.connect(func() -> void:
		if is_instance_valid(z) and is_instance_valid(z.lei):
			Audio.suona(&"lei_settima_giusta", z.lei.corpo, 2.0))
	z.lei.clip("ascolta", 0.3)
	if not await _dopo(4.0, id): return
	# un istante: posa il mento sulle mani e ti guarda, grande, e non c'è altro
	z.lei.sguardo = 1.0
	z.lei.guarda = VascaShow.POSTO_NOTE - z.lei.dove
	z.lei.clip("mento", 0.9)
	z.luci.riflesso_a = 0.55
	z.luci.corrente_a(0.12, 1.2)
	if not await _dopo(0.9, id): return
	# (qui l'occhio è tutto su di te: più avanti nel gesto la testa scende e i capelli lo coprono)
	z.lei.ap.speed_scale = 0.10
	var regge := await _dopo(3.1, id)
	z.lei.ap.speed_scale = 1.0
	if not regge: return
	z.luci.corrente_a(0.35, 0.8)
	z.chiudi_gioco()
	# la riverenza più profonda, al pubblico
	z.lei.guarda = Vector3(0, 0, 1)
	z.lei.sguardo = 0.0
	z.lei.clip("riverenza", 0.5, true)
	z.luci.segue = "lei"
	if not await _dopo(1.5, id): return
	_foto()
	if not await _dopo(1.7, id): return
	for k in 5:
		SuoniVasca.suona("rele", z.to_global(Vector3(0, 8.0, 15.0 - k * 6.0)), -2.0)
		z.luci.corrente = 0.35 * (1.0 - (k + 1) / 5.0)
		if not await _dopo(BATTITO, id): return
	z.lei.guarda = z.rete.giocatore - z.lei.dove
	z.lei.sguardo = 1.0
	z.lei.clip("applaude", 0.5)
	z.luci.mare = 1.0
	if LEI_IN_GALLERIA:
		_in_galleria = true
		return
	# sotto non c'è: appena scendi, si immerge e non si sente più. Da qui comincia la quiete
	while z.rete.giocatore.y > -1.0:
		await get_tree().physics_frame
		if not is_inside_tree() or id != _id: return
	z.lei.modo = LeiShow.Modo.VIA


## Un lampo dalla platea vuota: la foto dal palco (racconto), con lei che s'inchina e te di spalle. Una volta sola in tutta
## la partita; se il numero non è arrivato fin qui la dà [method VascaShow.esci].
var foto_fatte := 0


func _foto() -> void:
	if foto_fatte > 0 or FotoSpeciali.ha(&"palco") or not is_inside_tree():
		return
	foto_fatte += 1
	var z = zona
	var dove: Vector3 = z.to_global(Vector3(1.15, 2.1, 15.6))
	Audio.suona(&"flash_condensatore", dove, 0.0)
	var l := OmniLight3D.new()
	l.position = z.to_local(dove)
	l.light_color = Color(1.0, 0.96, 0.9)
	l.omni_range = 40.0
	l.omni_attenuation = 0.6
	l.light_energy = 6.0 * (0.4 if bool(Grafica.valore("riduci_lampi")) else 1.0)
	z.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(0.10)
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(l.queue_free)
	await FotoSpeciali.dal_palco(GameState.player, z.punto_foto(), 34.0)


func fase(_f: ReteShow.Fase) -> void:
	pass


func _physics_process(delta: float) -> void:
	if zona == null or not zona.pronta:
		return
	_tieni_la_lancia()
	_seduta()
	if _porta_cassa:
		var c: Node3D = zona.casse["A"]
		c.position = c.position.lerp(zona.rete.pos + Vector3(0, -0.2, 0), 1.0 - exp(-8.0 * delta))
	if _note_vive:
		_muto_t += delta
		if _muto_t > 8.0:
			_sveglia()
	if _in_galleria:
		_accanto_alla_galleria(delta)
	_aiuti(delta)


func _aiuti(delta: float) -> void:
	var r: ReteShow = zona.rete
	if scena != "" or not zona.attiva or not (zona.tappa in [&"bordo", &"isola"]) or r.spina:
		bloccato = 0.0
		return
	var ora := "%s|%s|%s|%s" % [zona.tappa, r.grata_aperta, r.grata_piegata, r.cassa]
	if ora != _progresso:
		# (la sigla che parte e finisce non azzera il conto: conta la grata, la tappa, e la cassa giusta)
		if not (ora.get_slice("|", 0) == _progresso.get_slice("|", 0) and ora.get_slice("|", 1) == _progresso.get_slice("|", 1)):
			bloccato = 0.0
		_progresso = ora
	bloccato += delta
	if _indugio > 0.0:
		_indugio -= delta
		if _indugio <= 0.0:
			zona.luci.segue = "lei"
	elif bloccato > AIUTO_FARO and r.cassa == "" and fmod(bloccato, 20.0) < delta:
		_indugio = 4.5
		zona.luci.segue = "punto"
		zona.luci.punto = zona.casse["A"].position if zona.tappa == &"bordo" else (ReteShow.DISCO if not r.grata_aperta else zona.casse["B"].position)
	if bloccato > AIUTO_GRATA and zona.tappa == &"isola" and not r.grata_aperta:
		r.colpisci_disco()


## Otto secondi senza suonare: il canto si spegne e lei esce, con l'avviso di sempre.
func _sveglia() -> void:
	_note_vive = false
	_id += 1
	var id := _id
	var z = zona
	z.campane.attive = false
	z.lei.modo = LeiShow.Modo.VIA
	z._marker.position = Vector3(0.3, ReteShow.PELO - 2.45, -16.7)
	z.acqua._giro = PackedVector3Array([z.to_global(z.rete.pos)])
	if not await _dopo(0.6, id): return
	if not z.acqua.chiama(z._marker):
		_ultima_nota()
		return
	while z.acqua.fase != AcquaDiLei.Fase.LONTANA:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if id != _id: return
	z.rete.pos = ReteShow.NODI["pozzo"]
	_ultima_nota()


## Il giocatore è nella galleria: lei nuota accanto a lui, al suo passo, dietro i vetri.
func _accanto_alla_galleria(_delta: float) -> void:
	var g: Vector3 = zona.rete.giocatore
	if g.y > -1.5 or zona.rete.fase != ReteShow.Fase.SCENA:
		return
	if scena != "galleria":
		scena = "galleria"
		_id += 1
		_nuota(_id)


func _nuota(id: int) -> void:
	var z = zona
	var r: ReteShow = z.rete
	if not await _va("ne", 7.0, id): return
	z.lei.modo = LeiShow.Modo.SOTTO
	while id == _id:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if id != _id: return
		var dt := get_physics_process_delta_time()
		var meta := Vector3(5.0, -1.8, clampf(r.giocatore.z + 0.5, -10.5, 6.0))
		var prima := r.pos
		r.pos = r.pos.move_toward(meta, 3.4 * dt)
		z.lei.dove = r.pos
		if prima.distance_to(r.pos) > 0.01:
			z.lei.guarda = Vector3(0, 0, signf(r.pos.z - prima.z))
		if r.giocatore.z > 5.0:
			break
	# all'ultimo vetro: il palmo, e la fine della sigla, giusta
	z.lei.modo = LeiShow.Modo.SU
	z.lei.emersa = -0.12
	z.lei.guarda = Vector3.RIGHT
	z.lei.clip("saluta", 0.5)
	SuoniVasca.suona("canto_fine_giusta", z.lei.occhio())
