extends Node
## Autoload «Lei»: qualcuno, non un orologio. Tiene la sua mente (CervelloLei), dice a tutti dov'è, dove crede che tu
## sia, che umore ha e che cosa sta facendo l'acqua. Funziona anche con la guida spenta: allora legge i corpi che ci sono.
##
## COSA USARE DALLE ALTRE SQUADRE
##   Lei.vicinanza            0-1, quanto è vicina adesso, anche da lontano (lungo l'acqua): cuore rosa, tanica, polso, camera
##   Lei.punto_luce           dov'è (nel mondo), dal primo istante; vale se Lei.c_e
##   Lei.crede_sia_li         dove crede che tu sia: lì guarda, lì va
##   Lei.vede()               la sua luce ti tocca e ti ha riconosciuto (LuceOcchio)
##   Lei.segno()              che cosa fa l'acqua adesso: &"calma", &"ce", &"arriva", &"specchio", &"fuori"
##   Lei.segno(acqua_di_lei)  la stessa cosa per uno specchio solo
##   Lei.attenzione, Lei.umore (CervelloLei.Umore), Lei.gioca() (testa a sinistra) 
##   segnali: segno_cambiato(specchio, stato, punto), visto, perso, ha_sentito(dove), umore_cambiato(umore), va(strada)
##   Lei.occupato(&"id", true)   il giocatore ha le mani occupate o c'è una scena: lei non viene (poi false)
##
## PER LE ZONE NUOVE
##   Lei.specchio(&"rapide_3", &"rapide", acqua, marker, {&"rapide_2": 7.0}, [riparo, riparo])   acqua: AcquaDiLei
##   Lei.mappa(&"rapide", acque, ripari, CervelloLei.Tipo.MANO)   la zona intera in una riga: nome -> AcquaDiLei, e guida accesa
##   Lei.guida[&"rapide"] = true     da qui viene quando sente, non a tempo; falso: torna la 0.6.1
##   Lei.guida[&"sala"] = &"sole"    qui viene solo quando crede di essere sola
##   I ripari sono punti asciutti (nel mondo): senza un riparo raggiungibile nell'avviso lei non viene.
##   La zona è quella dello specchio più vicino al giocatore, o Lei.zona se la imposti tu.

signal segno_cambiato(specchio: Node3D, stato: StringName, punto: Vector3)
signal visto
signal perso
signal ha_sentito(dove: Vector3)
signal umore_cambiato(umore: CervelloLei.Umore)
signal va(strada: PackedVector3Array, durata: float)
signal ordine(o: Dictionary)

const LETTURE := 0.1
const SPECCHI := "res://assets/lei/specchi.json"
const CARTE := "res://assets/lei/carte.json"
const SCENE := "res://assets/lei/scene_sole.json"
const LONTANO := 34.0
## Prima di riconoscerti, il suo sguardo ti segue con questo ritardo (s).
const CURIOSA := 0.6
const _RICORDI := preload("res://scripts/game/stato_lei.gd")

var vicinanza := 0.0
var punto_luce := Vector3.ZERO
var c_e := false
var crede_sia_li := Vector3.ZERO
var attenzione: float:
	get:
		return cervello.attenzione
var umore: CervelloLei.Umore:
	get:
		return cervello.umore
	set(v):
		if v != cervello.umore:
			cervello.umore = v
			umore_cambiato.emit(v)
## Zona -> vero: lì la mente comanda i corpi. Spenta, la zona fa come nella 0.6.1.
var guida := {}
## Spenta del tutto: niente orecchio, niente segni; i corpi fanno come prima.
var attiva := true
var zona: StringName = &""
var cervello := CervelloLei.new()
var occhi: Array[LuceOcchio] = []
## Come scappi nel tunnel ([OcchioFuga]): la riempie la logica del tunnel.
var fuga := OcchioFuga.new()
## Le ultime decisioni col perché (F9 e user://diario_lei.csv).
var diario: Array[String] = []

var _corpi := {}               # id -> {acqua, marker}
var _lettura := CervelloLei.Lettura.new()
var _t := 0.0
var _occupato := {}
var _segni := {}               # AcquaDiLei -> stato
var _segno_adesso: StringName = &"calma"
var _vedeva := false
var _scia: Array = []          # [tempo, posizione degli occhi del giocatore]: lo sguardo in ritardo della bambola
var _orologio := 0.0
var _file: FileAccess
var _esito: StringName = &""
var _sfide_risposte := 0
var _scena: ScenaSola
## Ha smesso di giocare adesso (l'hai spruzzata): la testa si raddrizza. La mette la scena.
var _smessa := false


func _ready() -> void:
	add_to_group(&"persist")
	cervello.racconta = _annota
	cervello.semina(randi())
	cervello.carica_dati(_json(SPECCHI), _json(CARTE), _json(SCENE))
	GameState.player_respawned.connect(_su_ripartenza)
	GameState.luci_cambiate.connect(_su_luci)
	GameState.player_died.connect(func(causa: StringName) -> void:
		if causa == &"medusa" and GameState.player:
			# (dopo la scelta della scena di morte: la prima volta è la prima)
			_RICORDI.preso_in.call_deferred(GameState.player.global_position))


static func _json(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


## Partita nuova (GameState.reset_progress).
func azzera() -> void:
	var dati := cervello.specchi
	var zone := cervello._di_zona
	var c := CervelloLei.new()
	c.specchi = dati
	c._di_zona = zone
	c.carte = cervello.carte
	c.scene = cervello.scene
	c.racconta = _annota
	c.semina(randi())
	cervello = c
	guida.clear()
	fuga.azzera()
	_sfide_risposte = 0
	_occupato.clear()
	_segni.clear()
	diario.clear()
	_segno_adesso = &"calma"


# --- Domande -------------------------------------------------------------------------------------------------------------

func vede() -> bool:
	for o in occhi:
		if o.visto:
			return true
	return false


func segno(specchio_d_acqua: Node3D = null) -> StringName:
	if specchio_d_acqua == null:
		return _segno_adesso
	return _segni.get(specchio_d_acqua, &"calma")


## Sta giocando (testa a sinistra). Dritta: ha smesso.
func gioca() -> bool:
	if _smessa:
		return false
	return umore in [CervelloLei.Umore.CURIOSA, CervelloLei.Umore.COMPAGNA] and not _RICORDI.offesa(_orologio)


## Come ti prende, secondo quello che ti ha tradito (MorteLei): le spalle voltate, i rumori, la luce.
func presa_per(causa: StringName) -> StringName:
	var g := GameState.player
	if g and is_instance_valid(g) and c_e:
		var d := (punto_luce - g.camera.global_position) * Vector3(1, 0, 1)
		var avanti := g.get_aim_direction() * Vector3(1, 0, 1)
		if d.length() > 0.2 and avanti.length() > 0.1 and rad_to_deg(avanti.angle_to(d)) > 95.0:
			return &"abbraccio"
	if not vede() and causa != &"" and causa != &"luce":
		return &"fila"
	return &"pupilla"


## Questa morte è una presa dolce (MorteLei), senza morso né urlo: lo chiede l'audio.
func presa_dolce() -> bool:
	var l := get_tree().get_first_node_in_group(&"medusa_che_prende") as Node3D
	return l != null and MorteLei.scegli(l) != &"fauce"


## Il faro acceso adesso, o null.
func occhio_acceso() -> LuceOcchio:
	for o in occhi:
		if o.acceso:
			return o
	return null


## Dove deve guardare [param m] (MedusaAffacciata). Col faro: dove lo punta, e te solo se ti vede. Bambola: il punto dov'eri
## due secondi fa, e ferma appena la inquadri. Se no te, come prima.
func sguardo(m: MedusaAffacciata, camera: Vector3) -> Vector3:
	if m.has_meta(&"guarda_qui"):
		return m.get_meta(&"guarda_qui")
	for o in occhi:
		if o._medusa == m and o.acceso:
			return camera if o.visto else o.mira
	var qui := _dove_ti_ha_preso(m, camera)
	if qui.is_finite():
		return qui
	if not attiva:
		return camera
	# (nell'atto I è la bambola della vasca: la trovi girata verso dov'eri, e finché la guardi sta ferma)
	if not m.sguardo_in_ritardo and umore != CervelloLei.Umore.BAMBOLA:
		return camera if ti_riconosce() or GameState.is_dying else _eri_li(CURIOSA, camera)
	var cam := get_viewport().get_camera_3d()
	if cam and cam.is_position_in_frustum(m.get_eye_position()) and m.has_meta(&"sguardo_fermo"):
		return m.get_meta(&"sguardo_fermo")
	var q := _eri_li(2.0, camera)
	m.set_meta(&"sguardo_fermo", q)
	return q


## I due modi di guardarti. Fino allo show è curiosa: il viso ti arriva un poco dopo, come chi sta ancora capendo chi sei.
## Quando suoni l'ultima nota ti riconosce, e da lì gli occhi sono già dove vai.
func ti_riconosce() -> bool:
	return Regista.visto(&"ultima_nota")


## Dov'erano i tuoi occhi [param fa] secondi fa.
func _eri_li(fa: float, adesso: Vector3) -> Vector3:
	var prima := adesso
	var quando := _orologio
	for i in range(_scia.size() - 1, -1, -1):
		var s: Array = _scia[i]
		var eta := _orologio - float(s[0])
		if eta >= fa:
			var passo_t := quando - float(s[0])
			return (s[1] as Vector3).lerp(prima, clampf((_orologio - fa - float(s[0])) / maxf(passo_t, 0.001), 0.0, 1.0))
		prima = s[1]
		quando = s[0]
	return prima


## Quando ripassi vicino a dove ti ha preso, per tre secondi guarda quel punto e non te. Una volta per punto.
func _dove_ti_ha_preso(m: MedusaAffacciata, camera: Vector3) -> Vector3:
	if not _RICORDI.acceso(&"dove_ti_ha_preso") or not m.is_visible_in_tree():
		return Vector3.INF
	for i in _RICORDI.prese.size():
		var k := StringName("preso_%d" % i)
		var p := Vector3(_RICORDI.prese[i][0], _RICORDI.prese[i][1] + 0.4, _RICORDI.prese[i][2])
		if _RICORDI.risposte.has(k) or p.distance_to(camera) > 8.0 or p.distance_to(m.global_position) > 14.0:
			continue
		if not m.has_meta(&"ricorda_da"):
			m.set_meta(&"ricorda_da", _orologio)
		if _orologio - float(m.get_meta(&"ricorda_da")) < 3.0:
			return p
		m.remove_meta(&"ricorda_da")
		_RICORDI.risposto(k)
	return Vector3.INF


# --- Per le altre squadre -----------------------------------------------------------------------------------------------

func occupato(id: StringName, si: bool) -> void:
	if si:
		_occupato[id] = true
	else:
		_occupato.erase(id)


## La prossima mossa nel tunnel, scelta da come scappi ([OcchioFuga]).
func mossa_tunnel() -> StringName:
	return fuga.scegli()


## Quanto l'hai sfidata nel capitolo: 0 mai, 1 otto volte o più.
func sfida() -> float:
	return clampf(_RICORDI.sfide / 8.0, 0.0, 1.0)


## La seconda fuga (tunnel, dopo la stazione): non canta più, e chi l'ha sfidata spesso la trova più vicina. Le chiavi sono le
## variabili di SalaSottomarino. Gli 8 m e la finestra per spruzzarla non cambiano mai: più vicina, non più ingiusta.
func seconda_fuga() -> Dictionary:
	var k := sfida()
	return {"canta": false, "distanza_max": lerpf(18.0, 12.0, k), "avvicinamento": lerpf(15.0, 9.0, k)}


## Con che sagoma ti minaccia (MedusaAffacciata.MINACCE): 2 ferma, e poi scatta, se l'hai appena sfidata (una volta per sfida);
## 1 il ragno sul bordo, se ti sta sopra; 0 si allunga, se sei lontano. -1: nessun motivo, decide il turno.
func sagoma(ap: AnimationPlayer) -> int:
	var g := GameState.player
	if g == null or not is_instance_valid(g) or not g.is_inside_tree() or not ap.is_inside_tree():
		return -1
	if _RICORDI.sfide > _sfide_risposte:
		_sfide_risposte = _RICORDI.sfide
		return 2
	var n: Node = ap
	while n and not n is MedusaAffacciata:
		n = n.get_parent()
	if n == null:
		return -1
	var v := (n as Node3D).global_position - g.global_position
	# (esce da un'acqua più alta di dove stai tu)
	if v.y > 0.4:
		return 1
	return 0 if Vector2(v.x, v.z).length() > 4.0 else -1


## Uno specchio d'acqua che la mente può usare. [param marker] è uno dei punti_uscita di [param acqua].
func specchio(id: StringName, z: StringName, acqua: AcquaDiLei, marker: Node3D, vicini := {}, ripari: Array = [],
		tipo := CervelloLei.Tipo.INTERA) -> void:
	var r: Array[Vector3] = []
	r.assign(ripari)
	cervello.aggiungi_specchio(id, z, marker.global_position, tipo, vicini, r)
	_corpi[id] = {"acqua": acqua, "marker": marker}
	_ascolta_il_corpo(acqua)
	marker.tree_exiting.connect(func() -> void:
		_corpi.erase(id)
		cervello.togli_specchio(id), CONNECT_ONE_SHOT)


## Una zona intera in una riga: [param acque] è nome -> AcquaDiLei. Uno specchio ogni [param passo] metri di bordo; nella
## stessa acqua va dritta, fra un'acqua e l'altra passa dal tubo se stanno entro [param tubo] metri. Accende la guida.
## [param ripari]: punti (mondo) dove non arriva. Senza un riparo raggiungibile durante l'avviso, da lì non esce mai.
##   Lei.mappa(&"rapide", specchi, asciutti, CervelloLei.Tipo.MANO)
func mappa(z: StringName, acque: Dictionary, ripari: Array[Vector3], tipo := CervelloLei.Tipo.INTERA, passo := 3.0, tubo := 12.0) -> void:
	var nodi: Array[Dictionary] = []
	for k in acque:
		var a := acque[k] as AcquaDiLei
		var presi: Array[Vector3] = []
		for m in a.punti_uscita:
			var qui := m.global_position
			if presi.any(func(p: Vector3) -> bool: return p.distance_to(qui) < passo):
				continue
			var vicini := {}
			for n in nodi:
				var d := (n.dove as Vector3).distance_to(qui)
				if n.acqua == a:
					vicini[n.id] = maxf(d, 0.5)
				elif d < tubo:
					vicini[n.id] = d * 1.3
			var id := StringName("%s_%s_%d" % [z, k, presi.size()])
			specchio(id, z, a, m, vicini, ripari.filter(func(q: Vector3) -> bool: return q.distance_to(qui) < 14.0), tipo)
			presi.append(qui)
			nodi.append({"id": id, "dove": qui, "acqua": a})
	guida[z] = true


## L'uscita da cui sbuca: quella più vicina a dove crede che tu sia, fra le uscite attorno a questo specchio.
func _uscita_vicina(c: Dictionary) -> Node3D:
	var meglio: Node3D = c.marker
	var dm := INF
	for m: Node3D in (c.acqua as AcquaDiLei).punti_uscita:
		if is_instance_valid(m) and m.global_position.distance_to((c.marker as Node3D).global_position) < 3.0:
			var d := m.global_position.distance_to(cervello.crede)
			if d < dm:
				dm = d
				meglio = m
	return meglio


func _ascolta_il_corpo(acqua: AcquaDiLei) -> void:
	if not acqua.has_meta(&"mente"):
		acqua.set_meta(&"mente", true)
		acqua.presa.connect(func() -> void: _esito = &"presa")
		acqua.respinta.connect(func() -> void: _esito = &"respinta")
		acqua.tornata_sotto.connect(func() -> void:
			if _esito == &"":
				_esito = &"tornata")


## Il corpo di questo specchio c'è ancora? (La sua zona può essere stata tolta, e il punto d'uscita stare altrove.)
func _vivo(id: StringName) -> bool:
	return _corpi.has(id) and is_instance_valid(_corpi[id].acqua) and is_instance_valid(_corpi[id].marker)


## Dà un corpo a uno specchio che c'è già in specchi.json.
func lega(id: StringName, acqua: AcquaDiLei, marker: Node3D) -> void:
	if not cervello.specchi.has(id):
		push_warning("Lei: specchio sconosciuto %s" % id)
		return
	_corpi[id] = {"acqua": acqua, "marker": marker}
	_ascolta_il_corpo(acqua)
	marker.tree_exiting.connect(func() -> void: _corpi.erase(id), CONNECT_ONE_SHOT)


# --- Il passo -----------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_orologio += delta
	var g := GameState.player
	if g == null or not is_instance_valid(g) or not g.is_inside_tree():
		vicinanza = move_toward(vicinanza, 0.0, delta)
		if _detto != &"calma":
			_detto = &"calma"
			LinguaAcqua.segno(LinguaAcqua.Stato.CALMA)
		return
	if _scia.is_empty() or _orologio - float(_scia[-1][0]) >= 0.1:
		_scia.append([_orologio, g.camera.global_position])
		if _scia.size() > 30:
			_scia.pop_front()
	_segni_dell_acqua()
	_dov_e(g, delta)
	var ora := vede()
	if ora != _vedeva:
		_vedeva = ora
		if ora:
			visto.emit()
		else:
			perso.emit()
	if ora:
		crede_sia_li = g.camera.global_position
	_t += delta
	if attiva and _t >= LETTURE:
		_pensa(g, _t)
		_t = 0.0


func _pensa(g: Player, dt: float) -> void:
	if GameState.is_dying or GameState.is_restoring():
		return
	var l := _lettura
	l.forza = SensoDiLei.richiamo()
	l.dove = SensoDiLei.dove()
	l.causa = SensoDiLei.causa()
	l.giocatore = g.global_position
	l.zona = _zona_di(g.global_position)
	for id: StringName in cervello.di_zona(l.zona):
		if _vivo(id):
			cervello.chiudi_specchio(id, not (_corpi[id].acqua as AcquaDiLei).abilitata)
	l.bloccata = _bloccata(g, l.zona)
	l.solo_sole = guida.get(l.zona) is StringName and guida[l.zona] == &"sole"
	l.permesso = Regista.chiedi(&"lei")
	l.respiro = Regista.stato == Regista.Stato.RESPIRO
	l.la_vede = not is_instance_valid(_scena) or not is_instance_valid(AcquaDiLei._lei) or g.camera.is_position_in_frustum(AcquaDiLei._lei.global_position + Vector3.UP * 1.4)
	l.lanterna_coperta = SensoDiLei.segno(&"luce") < 0.12
	l.esito = _esito
	_esito = &""
	var prima := cervello.attenzione
	for o in cervello.passo(dt, l):
		_esegui(o)
	if prima < CervelloLei.SI_VOLTA and cervello.attenzione >= CervelloLei.SI_VOLTA:
		ha_sentito.emit(cervello.crede)
	if not _vedeva and l.forza >= CervelloLei.SI_VOLTA:
		crede_sia_li = cervello.crede


func _zona_di(p: Vector3) -> StringName:
	if zona != &"":
		return zona
	var meglio: StringName = &""
	var dm := 24.0 * 24.0
	for id: StringName in cervello.specchi:
		var s: Dictionary = cervello.specchi[id]
		var d := (s.posto as Vector3).distance_squared_to(p)
		if d < dm and absf((s.posto as Vector3).y - p.y) < 5.0:
			dm = d
			meglio = s.zona
	return meglio


## Adesso non può venire. Dove la guida è spenta resta l'orecchio: si volta, ma i corpi fanno come prima.
func _bloccata(g: Player, z: StringName) -> bool:
	if GameState.luci != GameState.Luci.BLACKOUT or not g.input_enabled or not _occupato.is_empty() or not _guidata(z):
		return true
	if Regista.stato == Regista.Stato.COPIONE:
		return true
	for n in get_tree().get_nodes_in_group(AcquaDiLei.LEI_IN_SCENA):
		if n is Node3D and (n as Node3D).is_visible_in_tree() and n != AcquaDiLei._lei:
			return true
	for id: StringName in cervello.di_zona(z):
		if _vivo(id):
			return (_corpi[id].acqua as AcquaDiLei).bambino_in_vista()
	return false


func _guidata(z: StringName) -> bool:
	var v: Variant = guida.get(z, false)
	return v is StringName or v == true


func _esegui(o: Dictionary) -> void:
	ordine.emit(o)
	match o.verbo:
		&"vai":
			var p := PackedVector3Array()
			for id: StringName in o.strada:
				p.append(cervello.specchi[id].posto)
			va.emit(p, o.durata)
			_gorgoglio(p, o.durata)
			var c: Dictionary = _corpi[o.strada[-1]] if _vivo(o.strada[-1]) else {}
			if not c.is_empty() and p.size() > 1 and (c.acqua as AcquaDiLei).fase == AcquaDiLei.Fase.LONTANA:
				var a: AcquaDiLei = c.acqua
				var lunga := 0.0
				var giu := PackedVector3Array()
				for i in p.size():
					giu.append(Vector3(p[i].x, a.pelo_a(c.marker) - 0.6, p[i].z))
					lunga += p[i].distance_to(p[i - 1]) if i > 0 else 0.0
				a.percorri(giu, lunga / maxf(o.durata, 0.1), null, 0.0)
		&"avvisa":
			var c: Dictionary = _corpi[o.specchio] if _vivo(o.specchio) else {}
			if c.is_empty() or not (c.acqua as AcquaDiLei).chiama(_uscita_vicina(c)):
				cervello._annulla("il corpo non può")
				return
			(c.acqua as AcquaDiLei).letale = cervello.letale
		&"sola":
			var c: Dictionary = _corpi[o.specchio] if _vivo(o.specchio) else {}
			if not c.is_empty():
				_scena = ScenaSola.crea(c.acqua, c.marker, StringName(o.scena.id), o.durata)
				if _scena:
					_scena.finita.connect(func(tutta: bool) -> void:
						if tutta:
							_RICORDI.risposto(StringName(o.scena.id)))
		&"colta":
			_RICORDI.sfidata()
			if _scena and is_instance_valid(_scena):
				_scena.ti_ha_visto()
		&"vattene":
			# (una zona può avere più acque: quella che la usa adesso)
			var a := AcquaDiLei.chi_la_usa()
			if a and a.has_meta(&"mente"):
				if a.fase == AcquaDiLei.Fase.AFFIORA:
					if _scena and is_instance_valid(_scena):
						_scena.finisci()
				else:
					a.manda_via()
		&"segno":
			Audio.suona(&"gorgoglio_tubo", o.dove if (o.dove as Vector3).is_finite() else null, -6.0)


## Il gorgoglio corre lungo il tubo con lei: lo si sente passare sopra la testa e andare avanti.
func _gorgoglio(p: PackedVector3Array, secondi: float) -> void:
	if p.size() < 2:
		return
	var s := Audio.suona(&"gorgoglio_tubo", p[0] + Vector3.UP * 0.4) as Node3D
	if s == null:
		return
	var tw := s.create_tween()
	for i in range(1, p.size()):
		tw.tween_property(s, ^"global_position", p[i] + Vector3.UP * 0.4, secondi / (p.size() - 1))


# --- L'acqua non mente ---------------------------------------------------------------------------------------------------

## Il segno di ogni specchio viene dal corpo, non dalla mente: quello che l'acqua mostra è quello che succede.
func _segni_dell_acqua() -> void:
	var piu: StringName = &"calma"
	for n in get_tree().get_nodes_in_group(AcquaDiLei.GRUPPO):
		var a := n as AcquaDiLei
		if a == null:
			continue
		var s: StringName = &"calma"
		match a.fase:
			AcquaDiLei.Fase.ARRIVA, AcquaDiLei.Fase.SPEGNE:
				s = &"arriva"
			AcquaDiLei.Fase.SILENZIO:
				s = &"specchio"
			AcquaDiLei.Fase.ESCE, AcquaDiLei.Fase.SU, AcquaDiLei.Fase.PRESA, AcquaDiLei.Fase.SCENDE, AcquaDiLei.Fase.BEVE:
				s = &"fuori"
			_:
				if a.annuncio != &"" and a.fase == AcquaDiLei.Fase.LONTANA:
					s = a.annuncio
				elif a.in_giro() or a.fase == AcquaDiLei.Fase.AFFIORA:
					s = &"ce" if a.fase != AcquaDiLei.Fase.AFFIORA else &"fuori"
		if s != &"calma":
			piu = s
		if _segni.get(a, &"calma") != s:
			_segni[a] = s
			var p: Vector3 = a._punto.global_position if s != &"ce" and a._punto and is_instance_valid(a._punto) else a.punto_luce
			segno_cambiato.emit(a, s, p)
	for a in _segni.keys():
		if not is_instance_valid(a):
			_segni.erase(a)
	_segno_adesso = piu
	_parla_all_acqua()


const _LINGUA := {&"calma": LinguaAcqua.Stato.CALMA, &"ce": LinguaAcqua.Stato.CE, &"arriva": LinguaAcqua.Stato.ARRIVA,
		&"specchio": LinguaAcqua.Stato.SPECCHIO, &"fuori": LinguaAcqua.Stato.ESCE}
var _detto: StringName = &"calma"


## L'unica che parla all'acqua. Mai acqua ferma senza di lei: la calma si dice sempre, anche se l'avviso si annulla, la zona
## sparisce o il giocatore non c'è più.
func _parla_all_acqua() -> void:
	var a := AcquaDiLei.chi_la_usa()
	var s := _segno_adesso if a else &"calma"
	if s != _detto:
		_detto = s
		if s == &"calma":
			LinguaAcqua.segno(LinguaAcqua.Stato.CALMA)
		else:
			LinguaAcqua.segno(_LINGUA[s], _sul_pelo(a), a.pelo_a(a._punto) if a._punto and is_instance_valid(a._punto) else NAN)
	elif s != &"calma" and s != &"fuori":
		LinguaAcqua.sposta(_sul_pelo(a))


func _sul_pelo(a: AcquaDiLei) -> Vector3:
	return a._punto.global_position if _segno_adesso == &"fuori" and a._punto and is_instance_valid(a._punto) else a.punto_luce


func _dov_e(g: Player, delta: float) -> void:
	var v := 0.0
	var dove := Vector3.INF
	var a := AcquaDiLei.chi_la_usa()
	if a and not a._riscaldo and (a.fase != AcquaDiLei.Fase.LONTANA or a.in_giro()):
		dove = a.punto_luce
		v = maxf(a.vicinanza, _da_distanza(dove.distance_to(g.global_position)) * 0.8)
	else:
		for n in get_tree().get_nodes_in_group(AcquaDiLei.LEI_IN_SCENA):
			if n is Node3D and (n as Node3D).is_visible_in_tree():
				var q := (n as Node3D).global_position
				var k := _da_distanza(q.distance_to(g.global_position))
				if dove == Vector3.INF or k > v:
					dove = q
					v = k
		if dove == Vector3.INF and cervello.stato != CervelloLei.Stato.VIA:
			dove = cervello.dov_e()
			if dove.is_finite():
				v = _da_distanza(dove.distance_to(g.global_position)) * 0.6
	c_e = dove.is_finite()
	if c_e:
		punto_luce = dove
	# (sale in mezzo secondo, scende in due: nessun effetto che la legge fa uno scatto)
	vicinanza = move_toward(vicinanza, v, delta * (2.0 if v > vicinanza else 0.5))


static func _da_distanza(d: float) -> float:
	var k := 1.0 - clampf((d - 3.0) / (LONTANO - 3.0), 0.0, 1.0)
	return k * k


# --- La partita ---------------------------------------------------------------------------------------------------------

func _su_ripartenza() -> void:
	cervello.ripartenza(String(cervello.carta.get("id", "")))
	_esito = &""
	_occupato.clear()


func _su_luci(f: GameState.Luci) -> void:
	if f == GameState.Luci.BLACKOUT and umore == CervelloLei.Umore.BAMBOLA:
		umore = CervelloLei.Umore.CURIOSA
	elif f == GameState.Luci.PRIMA_DEL_RISVEGLIO:
		umore = CervelloLei.Umore.BAMBOLA


func save_state() -> Dictionary:
	return {"cervello": cervello.salva(), "ricordi": _RICORDI.salva()}


func load_state(d: Dictionary) -> void:
	# (dopo una morte quello che ha imparato resta: si riparte dal salvataggio solo caricando una partita)
	if d.has("cervello") and float((d.cervello as Dictionary).get("tempo", 0.0)) > cervello.tempo:
		cervello.carica(d.cervello)
		_RICORDI.carica(d.get("ricordi", {}))


func _annota(tempo: float, testo: String) -> void:
	diario.append("%d:%04.1f  %s" % [int(tempo) / 60, fmod(tempo, 60.0), testo])
	if diario.size() > 60:
		diario.pop_front()
	if Game.is_automated():
		return
	if _file == null:
		_file = FileAccess.open("user://diario_lei.csv", FileAccess.WRITE)
	if _file:
		_file.store_csv_line(PackedStringArray(["%.1f" % tempo, testo]))
		_file.flush()
