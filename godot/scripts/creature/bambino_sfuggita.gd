class_name BambinoSfuggita
extends Node3D
## Un bambino visto di sfuggita (proposta approvata dall'utente la sera del 25 ottobre, con la nota "attenzione alle
## animazioni. falle bene"): il bambino a cubo o l'agnellino compare per un attimo lontano, sta fermo a guardarti e
## scappa dietro un angolo prima che tu ci arrivi. Niente aggressioni: fa paura col modo in cui sta fermo e scappa.
##
## Il bambino sta dove sta questo nodo, coi piedi a terra, girato verso il suo asse +Z. Come va:
## 1. ATTESA: quando il giocatore entra nella [member zona] (coordinate del genitore) e [member aspetta] (se c'è, per
##    esempio l'oblò dello stesso corridoio) ha finito (lei è stata vista ed è andata via), il bambino si mette al suo
##    posto, ma solo mentre il giocatore non può vederlo (o, con [member compare_lontano], molto lontano nel buio): non compare mai sotto gli occhi;
## 2. GUARDA: fermo, ti segue con la testa (Bambino in OSSERVA). Quando lo hai guardato per [member tempo_visto]
##    secondi, o ti avvicini sotto [member distanza_fuga] metri, aspetta ancora [member attesa_prima_di_scappare]
##    secondi (inclina piano la testa) e scappa lungo [member via] (coordinate del genitore; l'ultimo punto dietro un
##    angolo o oltre una porta), con la partenza e le curve della corsa di Bambino;
## 3. sparisce solo fuori dalla vista del giocatore (Bambino.sparisce_fuori_vista). Se il giocatore non lo guarda mai,
##    dopo [member tempo_max] secondi se ne va lo stesso, quando non lo vede nessuno.
## Una volta sola: lo stato si salva coi checkpoint (gruppo "persist").
## Niente pipeline nuove quando compare: appena entra nella scena (con la zona) il bambino si crea nascosto e si disegna
## una volta fuori vista, al suo posto, con le luci della zona e da dove lo vedrà il giocatore ([member da_dove]).

signal comparso
signal scappato
signal finito
signal pastello_caduto(dove: Vector3)

enum Stato { ATTESA, GUARDA, SCAPPA, FINITO }

## La scena del bambino (bambino_cubo.tscn o bambino_agnello.tscn).
@export var scena: PackedScene
## Dove deve stare il giocatore perché il bambino compaia (coordinate del genitore).
@export var zona := AABB()
## Un nodo da aspettare (un ObloLei: il bambino compare solo dopo lei, mai insieme). Vuoto: nessuna attesa.
@export var aspetta: Node
## La strada della fuga (coordinate del genitore).
@export var via := PackedVector3Array()
## Il punto da cui il giocatore lo vede di solito (coordinate del genitore), per il riscaldamento.
@export var da_dove := Vector3.ZERO
@export var tempo_visto := 1.2
@export var distanza_fuga := 9.0
@export var attesa_prima_di_scappare := 1.4
@export var tempo_max := 25.0
@export var velocita_corsa := 2.4
## Oltre questa distanza (m) può comparire anche se il posto è in vista: lontano, nel buio (il tunnel, dove si
## corre guardando avanti). 0: solo fuori vista.
@export var compare_lontano := 0.0
## Quanto deve essere vicino al centro dello sguardo per contare come "visto" (gradi).
@export var angolo_visto := 14.0
## Fuori vista sparisce solo dopo aver passato tanti punti di [member via] (vedi [member Bambino.sparisce_dopo]).
@export var sparisce_dopo := 0
## Vedi [member Bambino.fuori_vista_minimo].
@export var fuori_vista_minimo := 0.0
## Prima di scappare, per tanti secondi guarda verso dove andrà (il secondo punto di [member via]): un attimo di
## preparazione, non lo scatto da fermo alla corsa (0: parte subito).
@export var preparazione := 0.0
## Vedi [member Bambino.partenza_continua].
@export var partenza_continua := false
## La testa che ti segue: il ritardo e l'inclinazione di lato (vedi [member Bambino.ritardo_testa] e
## [member Bambino.inclinazione_testa]).
@export var ritardo_testa := 4.0
@export var inclinazione_testa := 0.0
## Vedi [member Bambino.fermo_vivo].
@export var fermo_vivo := false
@export_group("Guarda il disegno")
## (build 0.5.0, agli acquari) Invece di fermarsi a guardarti, è in piedi davanti a un disegno e lo guarda in su col
## pastello in mano (Bambino, DISEGNA con guarda_il_disegno): quando lo vedi o arrivi a [member distanza_alza_testa] m
## gira la testa, aspetta un secondo e scappa, e il pastello gli cade: resta per terra ([member pastello_a_terra],
## appoggiato con Posa dove gli cade di mano), anche ripartendo dai checkpoint.
@export var guarda_il_disegno := false
@export var distanza_alza_testa := 6.0
## Il pastello che resta per terra (una scena con l'origine sul fondo).
@export var pastello_a_terra: PackedScene
## Dove non deve cadere il pastello (per esempio una Polaroid per terra lì vicino): a meno di [member pastello_lontano] m
## da questi punti (coordinate del mondo) lo si sposta più in là.
@export var pastello_evita: PackedVector3Array = []
@export var pastello_lontano := 0.25
## Non compare mentre lei è fuori dall'acqua (AcquaDiLei in uso, non LONTANA né CALMA): mai insieme a lei.
@export var aspetta_lei := false
@export_group("Cucù")
## (visione «bambini e squalo», intervento 4: il tunnel) L'agnellino gioca: a [member cucu_saluta] metri saluta con lo zoccolo, a
## [member cucu_copre] si copre gli occhi e ride, a [member cucu_apre] li riapre, e sotto c'è un occhio solo che ti guarda già;
## [member cucu_guarda] secondi dopo aver finito di aprirli scappa. A distanze, non a tempo: chi corre e chi va piano lo vedono
## uguale. Falso: come prima.
@export var cucu := false
@export var cucu_saluta := 32.0
@export var cucu_copre := 26.0
@export var cucu_apre := 17.0
@export var cucu_guarda := 0.5
@export var cucu_pazienza := 5.0
var _cucu_fase := 0
var _cucu_t := 0.0

@export_group("La lanterna")
## La verità sta nelle ombre (visione «bambini e squalo», intervento 2): il bambino è già lì da quando la zona si carica, al
## buio e senza la sua firma. Finito quello che si aspetta ([member aspetta]) passa [member lanterna_dopo] secondi e, clic, si
## accende la lanterna per terra in [member lanterna_dove] (coordinate del genitore): lui ti guarda, e la sua ombra sul muro
## è quella vera. Se quello che si aspetta non succede, il clic arriva lo stesso sotto [member lanterna_vicino] metri. La
## lanterna resta accesa. Vector3.INF: niente lanterna, compare come prima.
@export var lanterna_dove := Vector3.INF
@export var lanterna_giro := 0.0
@export var lanterna_dopo := 1.0
@export var lanterna_vicino := 8.5
## Per quanto lo si vede almeno, dal clic, anche se il giocatore è già vicino (s).
@export var lanterna_minimo := 1.8
## Le luci della zona che restano spente finché la lanterna non si accende.
@export var spente_prima: Array[Node3D] = []
var lanterna: LanternaCampeggio
var _clic_tra := -1.0

## Condizione in più per comparire (vero: può comparire), per esempio «gli acquari ci sono e non sono risolti».
var pronto_se := Callable()

var stato := Stato.ATTESA
var bambino: Bambino
var _t := 0.0
var _visto := 0.0
var _fuga_tra := -1.0
var _punti: Array[Node3D] = []
## Il pastello per terra, dopo che è scappato (guarda_il_disegno): posizione e giro, salvati coi checkpoint.
var pastello: Node3D
var _pastello_dove := Vector3.INF
var _pastello_giro := 0.0


func _ready() -> void:
	add_to_group(&"persist")
	if scena == null:
		return
	bambino = scena.instantiate() as Bambino
	bambino.modalita = Bambino.Modalita.SPARITO
	bambino.libera_quando_sparisce = false
	bambino.sparisce_fuori_vista = true
	bambino.sparisce_dopo = sparisce_dopo
	bambino.fuori_vista_minimo = fuori_vista_minimo
	bambino.distanza_fuga = 0.0          # la fuga la decide questo nodo
	bambino.reazione = Bambino.Reazione.NESSUNA
	bambino.velocita_corsa = velocita_corsa
	bambino.inclina_ogni = 3.5
	bambino.partenza_continua = partenza_continua
	bambino.fermo_vivo = fermo_vivo
	bambino.ritardo_testa = ritardo_testa
	bambino.inclinazione_testa = inclinazione_testa
	bambino.gira_il_corpo = false        # sta girato com'è, ti segue con la testa
	# (top_level: Bambino si gira e cammina in coordinate del mondo, e questo nodo può essere girato)
	bambino.top_level = true
	add_child(bambino)
	bambino.global_transform = global_transform
	bambino.visible = false
	bambino.process_mode = Node.PROCESS_MODE_DISABLED
	for q in via:
		var m := Marker3D.new()
		m.top_level = true
		add_child(m)
		m.global_position = get_parent().to_global(q) if get_parent() is Node3D else q
		_punti.append(m)
	bambino.punti_fuga = _punti
	bambino.sparito.connect(_sparito)
	if _cera():
		_cera().lavata.connect(_lavato)
	if guarda_il_disegno:
		bambino.guarda_il_disegno = true
		bambino.distanza_alza_testa = distanza_alza_testa
		bambino.scappa.connect(_su_scappa)
		bambino.lascia_il_pastello.connect(_su_pastello)
	if _con_lanterna():
		lanterna = LanternaCampeggio.new()
		lanterna.name = "Lanterna"
		lanterna.top_level = true
		add_child(lanterna)
		lanterna.global_position = get_parent().to_global(lanterna_dove) if get_parent() is Node3D else lanterna_dove
		lanterna.rotation.y = lanterna_giro
		bambino.ombra_vera = true
		_gia_li()
	CodaSala.dopo(self, _riscalda)


func _con_lanterna() -> bool:
	return lanterna_dove != Vector3.INF


## È già lì, fermo al buio: niente firma, le luci vicine spente. Non conta come un bambino in vista.
func _gia_li() -> void:
	bambino.tiene_lontana = false
	bambino.visible = true
	bambino.azzera()
	bambino.posa_adesso()
	bambino.modalita = Bambino.Modalita.SPARITO
	_clic_tra = -1.0
	var f := _firma()
	if f:
		f.spegni(0.0)
	for l in spente_prima:
		if is_instance_valid(l):
			l.visible = false


func _firma() -> FirmaLuce:
	return bambino.get_node_or_null(^"Firma") as FirmaLuce


func _attesa_lanterna(p: Player, delta: float) -> void:
	if _clic_tra >= 0.0:
		_clic_tra -= delta
		if _clic_tra <= 0.0:
			_clic()
		return
	if _pronto(p):
		_clic_tra = lanterna_dopo
	elif global_position.distance_to(p.global_position) < lanterna_vicino and _nella_zona(p):
		# (non ha guardato lei all'oblò ed è passato: lei si stacca e va via alle sue spalle; poi, come sempre, il clic)
		if is_instance_valid(aspetta) and aspetta is ObloLei:
			(aspetta as ObloLei).via()
		elif aspetta == null:
			_clic_tra = 0.0


func _clic() -> void:
	lanterna.accendi()
	bambino.tiene_lontana = true
	var f := _firma()
	if f:
		f.accendi(0.3)
	for l in spente_prima:
		if is_instance_valid(l):
			l.visible = true
	_mostra()


func _process(delta: float) -> void:
	# (il giocatore può essere già liberato, se è stato sostituito: morte e ripartenza, gli strumenti)
	var p: Player = GameState.player if is_instance_valid(GameState.player) else null
	if p == null or bambino == null:
		return
	match stato:
		Stato.ATTESA:
			if _con_lanterna():
				_attesa_lanterna(p, delta)
				return
			if not _pronto(p):
				return
			var lontano := compare_lontano > 0.0 and global_position.distance_to(p.global_position) > compare_lontano
			if not lontano and _vede_il_posto(p):
				return
			_mostra()
		Stato.GUARDA:
			_t += delta
			if guarda_il_disegno:
				# (la fuga la decide Bambino: lo vedi o arrivi a distanza_alza_testa, gira la testa, un secondo, scappa)
				if tempo_max > 0.0 and _t > tempo_max and not bambino.visibile_da(p):
					_fine()
				return
			if cucu and _cucu_passo(p, delta):
				return
			if _guardato(p):
				_visto += delta
			var vicino := global_position.distance_to(p.global_position) < distanza_fuga
			if _con_lanterna() and _t < lanterna_minimo:
				return
			if _fuga_tra < 0.0 and (_visto >= tempo_visto or vicino):
				_fuga_tra = preparazione if vicino else attesa_prima_di_scappare
			if _fuga_tra >= 0.0:
				_fuga_tra -= delta
				if _fuga_tra <= preparazione and preparazione > 0.0 and bambino.guarda_qui == Vector3.INF and not _punti.is_empty():
					# un'occhiata verso dove andrà, poi parte
					bambino.guarda_qui = _punti[mini(1, _punti.size() - 1)].global_position + Vector3.UP * 0.9
				if _fuga_tra <= 0.0:
					_scappa()
			elif tempo_max > 0.0 and _t > tempo_max and not bambino.visibile_da(p):
				_fine()


## Il cucù a distanze: vero finché ci pensa lui (la fuga di prima resta per chi non ha le animazioni).
func _cucu_passo(p: Player, delta: float) -> bool:
	var d := global_position.distance_to(p.global_position)
	match _cucu_fase:
		0:
			if d < cucu_copre:
				bambino.cucu(true, INF)
				_cucu_t = 0.0
				_cucu_fase = 2
			elif d < cucu_saluta and _guardato(p):
				if not bambino.gesto(&"saluta"):
					return false
				_cucu_fase = 1
		1:
			if d < cucu_copre:
				bambino.cucu(true, INF)
				_cucu_t = 0.0
				_cucu_fase = 2
		2:
			# (chi si ferma a guardarlo da lontano non aspetta per sempre)
			_cucu_t += delta
			if d < cucu_apre or _cucu_t > cucu_pazienza:
				bambino.scopri()
				_cucu_t = 0.45 + cucu_guarda
				_cucu_fase = 3
		3:
			# (il tempo parte quando gli occhi si aprono davvero: scopri() aspetta che si sia coperto)
			if bambino.e_rivelato:
				_cucu_t -= delta
			if _cucu_t <= 0.0 or d < 6.0:
				_scappa()
	return true


## Il giocatore è nella zona e quello che si aspetta è finito.
func _pronto(p: Player) -> bool:
	if not _nella_zona(p):
		return false
	# (lei dietro l'oblò dello stesso posto: mai insieme a lei, solo dopo che è stata vista ed è andata via; se lei non
	# c'è stata, perché il giocatore non l'ha vista, il bambino non compare: ritornando lei ricompare per prima)
	if pronto_se.is_valid() and not bool(pronto_se.call()):
		return false
	if aspetta_lei and _lei_fuori():
		return false
	if aspetta and is_instance_valid(aspetta) and aspetta is ObloLei:
		var o := aspetta as ObloLei
		return o.stato == ObloLei.Stato.FINITA or not o.attivo
	return true


func _nella_zona(p: Player) -> bool:
	if zona.size == Vector3.ZERO:
		return true
	return zona.has_point(get_parent().to_local(p.global_position) if get_parent() is Node3D else p.global_position)


## Lei è fuori dall'acqua da qualche parte (il motore AcquaDiLei in uso, non lontana né calma).
static func _lei_fuori() -> bool:
	var a := AcquaDiLei.chi_la_usa()
	return a != null and not (a.fase in [AcquaDiLei.Fase.LONTANA, AcquaDiLei.Fase.CALMA])


## Il giocatore vede il posto dove starà (una qualsiasi parte del corpo): allora non compare ancora.
func _vede_il_posto(p: Player) -> bool:
	bambino.visible = true
	var vede := bambino.visibile_da(p)
	bambino.visible = false
	return vede


func _mostra() -> void:
	stato = Stato.GUARDA
	_t = 0.0
	_visto = 0.0
	_fuga_tra = -1.0
	_cucu_fase = 0
	var cera := _cera()
	if cera and FacciaCera.attiva:
		# un incontro in più: la faccia cambia (non lo vede nessuno) e lui si fida un poco di più
		FacciaCera.incontro()
		cera.metti(FacciaCera.quale)
		distanza_fuga = minf(distanza_fuga, FacciaCera.distanza()) if FacciaCera.lavaggi == 0 else FacciaCera.distanza()
		bambino.distanza_alza_testa = minf(distanza_alza_testa, distanza_fuga) if FacciaCera.lavaggi == 0 else distanza_alza_testa + 3.0
	bambino.global_transform = global_transform
	bambino.visible = true
	bambino.process_mode = Node.PROCESS_MODE_INHERIT
	if guarda_il_disegno:
		bambino.disegna()
	else:
		bambino.osserva()
	comparso.emit()


func _cera() -> FacciaCera:
	return bambino.get_node_or_null(^"Cera") as FacciaCera


## L'hai lavato: si ferma, si tocca dove c'era il sorriso, ti dà le spalle e se ne va camminando per la sua strada.
func _lavato() -> void:
	if stato != Stato.GUARDA or guarda_il_disegno:
		return
	stato = Stato.SCAPPA
	bambino.guarda_qui = Vector3.INF
	bambino.gesto(&"si_tocca_la_faccia", 0.2)
	await get_tree().create_timer(2.3, false).timeout
	if stato != Stato.SCAPPA or not is_instance_valid(bambino) or not is_inside_tree():
		return
	bambino.sparisce_a_fine_percorso = true
	bambino.velocita_camminata = 0.9
	bambino.cammina(_punti)
	scappato.emit()


func _guardato(p: Player) -> bool:
	var occhio := p.get_eye_position()
	var testa := bambino.punto_testa()
	return rad_to_deg(p.get_aim_direction().angle_to(testa - occhio)) < angolo_visto and bambino.visibile_da(p)


func _scappa() -> void:
	stato = Stato.SCAPPA
	bambino.guarda_qui = Vector3.INF
	bambino.scappa_ora()
	scappato.emit()


func _su_scappa() -> void:
	if stato == Stato.GUARDA:
		stato = Stato.SCAPPA
		scappato.emit()


func _su_pastello(dove: Vector3) -> void:
	_pastello_giro = randf_range(0.0, 360.0)
	_metti_pastello(dove)
	pastello_caduto.emit(_pastello_dove)


## Il pastello per terra in [param dove] (lontano da [member pastello_evita]), appoggiato con Posa.
func _metti_pastello(dove: Vector3) -> void:
	if pastello_a_terra == null or not is_inside_tree():
		return
	for i in 8:
		var vicino := false
		for q in pastello_evita:
			var d := Vector2(dove.x - q.x, dove.z - q.z)
			if d.length() < pastello_lontano:
				vicino = true
				var via := d.normalized() if d.length() > 0.001 else Vector2(global_basis.z.x, global_basis.z.z).normalized()
				dove += Vector3(via.x, 0.0, via.y) * (pastello_lontano - d.length() + 0.02)
		if not vicino:
			break
	if pastello == null or not is_instance_valid(pastello):
		pastello = pastello_a_terra.instantiate() as Node3D
		pastello.name = "PastelloCaduto"
		pastello.top_level = true
		add_child(pastello)
	pastello.global_position = dove + Vector3.UP * 0.05
	pastello.global_rotation = Vector3(0.0, deg_to_rad(_pastello_giro), 0.0)
	Posa.appoggia_a_terra(pastello)
	_pastello_dove = pastello.global_position


func _sparito() -> void:
	_fine()


func _fine() -> void:
	stato = Stato.FINITO
	if lanterna:
		# (la lanterna resta accesa davanti al disegno; ripartendo da un checkpoint di dopo, già accesa)
		lanterna.accendi()
		for l in spente_prima:
			if is_instance_valid(l):
				l.visible = true
	if bambino:
		bambino.visible = false
		bambino.process_mode = Node.PROCESS_MODE_DISABLED
	finito.emit()


func save_state() -> Dictionary:
	var d := {"finito": stato == Stato.FINITO}
	if bambino and _cera():
		d["cera"] = FacciaCera.stato()
	if _pastello_dove != Vector3.INF:
		d["pastello"] = [_pastello_dove.x, _pastello_dove.y, _pastello_dove.z, _pastello_giro]
	return d


func load_state(s: Dictionary) -> void:
	var pp: Array = s.get("pastello", [])
	if pp.size() == 4:
		_pastello_giro = float(pp[3])
		_metti_pastello(Vector3(float(pp[0]), float(pp[1]), float(pp[2])))
	elif pastello and is_instance_valid(pastello):
		pastello.queue_free()
		pastello = null
		_pastello_dove = Vector3.INF
	if s.has("cera"):
		FacciaCera.rimetti(s["cera"])
	if bool(s.get("finito", false)):
		_fine()
	else:
		# ripartendo da prima: di nuovo in attesa, nascosto
		stato = Stato.ATTESA
		_fuga_tra = -1.0
		if bambino:
			bambino.guarda_qui = Vector3.INF
			bambino.richiudi()
			bambino.azzera()
			bambino.modalita = Bambino.Modalita.SPARITO
			bambino.visible = false
			bambino.process_mode = Node.PROCESS_MODE_DISABLED
			bambino.global_transform = global_transform
			if _con_lanterna():
				lanterna.spegni(0.0)
				_gia_li()


# ---------------------------------------------------------------- riscaldamento
## Disegna il bambino una volta fuori vista al suo posto (sullo strato che la camera del gioco non disegna), prima un
## pezzo per volta (RiscaldamentoShader.disegna_a_pezzi), poi da [member da_dove] con una camera che vede tutti gli
## strati, così anche le luci della zona lo illuminano come nel gioco (le varianti con le luci accese). Solo gli strati
## dei suoi nodi visibili cambiano, mai la cull mask delle luci.
func _riscalda() -> void:
	if DisplayServer.get_name() == "headless" or bambino == null or not is_inside_tree():
		return
	await CodaSala.stato_tornato(get_tree())
	if not is_inside_tree():
		return
	for i in 600:
		if get_viewport() and get_viewport().get_camera_3d():
			break
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if stato != Stato.ATTESA:
		return
	var principale := get_viewport()
	bambino.visible = true
	await RiscaldamentoShader.disegna_a_pezzi(bambino, principale, 2, Callable(), _giro.bind(principale))
	if cucu and stato == Stato.ATTESA and is_instance_valid(bambino):
		# (anche aperto: l'occhio non deve compilare niente quando lo scopre)
		bambino._mostra(true)
		await RiscaldamentoShader.disegna_a_pezzi(bambino, principale, 2, Callable(), _giro.bind(principale))
		if is_instance_valid(bambino):
			bambino._mostra(false)
	if stato == Stato.ATTESA and is_instance_valid(bambino):
		bambino.visible = _con_lanterna()


func _giro(principale: Viewport) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(320, 180)
	RiscaldamentoShader.copia_viewport(sv, principale)
	sv.world_3d = principale.find_world_3d()
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	var cam_gioco := principale.get_camera_3d()
	if cam_gioco:
		cam.environment = cam_gioco.environment
		cam.attributes = cam_gioco.attributes
	cam.fov = 70.0
	sv.add_child(cam)
	add_child(sv)
	cam.current = true
	var da: Vector3 = get_parent().to_global(da_dove) if get_parent() is Node3D else da_dove
	if da.distance_to(global_position) < 0.5:
		da = global_position + global_basis.z * 6.0 + Vector3.UP * 1.6
	cam.look_at_from_position(da, global_position + Vector3.UP * 0.8, Vector3.UP)
	for i in 4:
		await get_tree().process_frame
		if not is_inside_tree():
			break
	sv.queue_free()
