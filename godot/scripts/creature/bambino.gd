class_name Bambino
extends Node3D
## Un bambino del capitolo 1 (creatura minore): la testa a cubo o l'agnellino.
## Si vede di sfuggita: fa paura con la postura, la lentezza e lo sguardo, mai con scatti.
##
## La scena ha due modelli con lo stesso scheletro e le stesse animazioni (fermo,
## inclina_testa, cammina, corsa, si_gira): "Calmo" (travestito) e "Rivelato". rivela() passa
## dall'uno all'altro senza interrompere l'animazione.
##
## Modalità (si sceglie dall'Inspector e si cambia con i metodi):
##   STATUA   immobile finché il giocatore non lo guarda; allora reagisce (si gira o inclina la
##            testa), emette "visto" e passa a OSSERVA.
##   OSSERVA  respira fermo e segue il giocatore con la testa (l'agnellino rivelato anche con
##            l'occhio, spostando le UV); ogni tanto inclina la testa. Gira piano il corpo.
##   CAMMINA  cammina piano lungo "percorso", poi osserva (o sparisce, se richiesto).
##   SCAPPA   corre lungo "punti_fuga" (l'ultimo dietro un angolo) e sparisce.
##   DISEGNA  (il bambino col cubo, build 0.5.0) in ginocchio che disegna col pastello; quando il giocatore lo guarda o
##            si avvicina alza la testa verso di lui per un secondo ("alza_testa"), si tira su ("si_alza") e scappa.
##            Con [member guarda_il_disegno] invece è in piedi e guarda in su il disegno ("guarda_su", agli acquari): gira
##            la testa verso il giocatore per un secondo e scappa, lasciando cadere il pastello ([signal lascia_il_pastello]).
##   PORGE    (il finale, build 0.5.0) senza "percorso" (scelta R del coordinatore) tiene il foglio basso con due mani
##            fin da subito ("tiene_foglio", guardandolo; segnale [signal tiene_il_foglio]) e lo porge quando la scena
##            chiama [method porgi] ("porge" dal basso, poi "porge_tiene"). Con "percorso" (com'era prima) fa i passi e poi lo
##            porge. Il foglio si attacca a [method punto_foglio]. Non scappa.
## Dalla statua, dall'osservazione e dalla camminata scappa se il giocatore si avvicina troppo
## (non dalla luce della torcia: scelta dell'utente del 21 ottobre, "lascia come ora"). È nel gruppo "bambini". I segnali servono per l'audio.

signal visto      ## il giocatore lo ha guardato (fine della modalità statua)
signal si_gira    ## comincia a girarsi verso il giocatore
signal rivelato   ## il travestimento si apre
signal scappa     ## comincia a scappare (giocatore troppo vicino)
signal sparito    ## è sparito, alla fine della fuga o del percorso
## Correndo, un piede ha toccato terra in [param dove] (i passi dei bambini, 0.3.21: li suona Audio, nello spazio).
signal passo(dove: Vector3)
## Disegnando, alza la testa verso il giocatore (DISEGNA).
signal alza_la_testa
## Comincia a porgere il foglio (PORGE: quando la scena chiama [method porgi], o alla fine dei passi).
signal porge_il_foglio
## Ha il foglio in mano, basso con due mani (PORGE senza percorso, all'inizio della modalità): da qui il foglio si mostra.
signal tiene_il_foglio
## Scappando lascia cadere il pastello (DISEGNA con [member guarda_il_disegno]): [param dove] è il punto del pavimento sotto
## la sua mano, dove chi fa la scena mette il pastello appoggiato.
signal lascia_il_pastello(dove: Vector3)

enum Modalita { STATUA, OSSERVA, CAMMINA, SCAPPA, SPARITO, DISEGNA, PORGE }
## Il cucù: si è coperto gli occhi e ride ([method cucu]); li ha riaperti ([param aperto]: sotto c'era l'occhio solo).
signal ride
signal scoperto(aperto: bool)

enum Reazione { NESSUNA, INCLINA_TESTA, SI_GIRA, CUCU }

const ANIMAZIONI: Array[StringName] = [&"fermo", &"inclina_testa", &"cammina", &"corsa", &"si_gira"]
const CICLICHE: Array[StringName] = [&"fermo", &"inclina_testa", &"cammina", &"corsa", &"fermo_vivo", &"inclina_testa_viva",
		&"disegna", &"porge_tiene", &"guarda_su", &"tiene_foglio", &"porge_tiene_giu",
		&"coperto", &"per_mano", &"batte_le_zampe", &"indica", &"zoccolo_teso", &"accucciato", &"mano_sul_vetro",
		&"tira_catena", &"catena_rotta", &"manovella", &"seduto_dondola", &"seduto", &"seduto_respira", &"corre_stretto"]
## I gesti della visione «bambini e squalo» (bambini_giochi.py) che finiscono in un altro: alla fine di ognuno, che cosa viene
## dopo. Quelli che non ci sono qui tornano al fermo.
const GESTI_POI := {&"si_copre": &"coperto", &"tende_lo_zoccolo": &"zoccolo_teso", &"si_accuccia": &"accucciato", &"ruba": &"corre_stretto"}
const GESTI: Array[StringName] = [&"saluta", &"si_copre", &"si_scopre", &"soffia", &"tende_lo_zoccolo", &"si_tocca_la_faccia", &"si_accuccia",
		&"ruba", &"salta_giu"]
## Le animazioni della build 0.5.0 (bambini_animazioni.py --storia; solo il bambino col cubo): in ginocchio che disegna, alza
## la testa (1 s), si tira su (0,6 s, finisce nella posa da cui parte "parte"); porge il foglio (1,2 s) e lo tiene.
const STORIA: Array[StringName] = [&"disegna", &"alza_testa", &"si_alza", &"porge", &"porge_tiene", &"guarda_su",
		&"tiene_foglio", &"porge_guarda_giu", &"porge_tiene_giu"]
## Le pose da fermo vive (il peso da un piede all'altro, il respiro più ampio: bambini_animazioni.py --vivo), al posto di
## quelle di prima, con [member fermo_vivo].
const VIVE := {&"fermo": &"fermo_vivo", &"inclina_testa": &"inclina_testa_viva"}
## Accelerazione della camminata (m/s²): parte e si ferma con il passo, non di colpo.
const ACCEL_CAMMINATA := 1.2
## Quanto gira al massimo camminando (gradi al secondo): curve, non giri sul posto.
const GIRO_CAMMINATA := 110.0
## Il passo più lento delle animazioni di camminata e corsa (velocità dell'animazione): sotto, il piede a terra si
## tiene fermo e il corpo si muove attorno a lui.
const PASSO_MINIMO := 0.25
## L'osso del piede sta così in alto sul pavimento quando il piede è a terra (m, con un po' di margine): più su è in aria.
const PIEDE_A_TERRA := 0.11
## Correndo, la punta del piede (l'osso) tocca terra sotto tanti metri dal pavimento.
const PUNTA_A_TERRA := 0.06
## Da dove parte la corsa dopo il primo passo ("parte", che finisce in questa posa; secondi della clip): la punta sinistra
## a terra, sotto le anche come nel fermo, e il piede destro alzato (nella clip da 24 fotogrammi, il 6,4 di 17; a terra la
## punta è fra 3 e 6 cm, in aria sopra i 7). Così per il bambino col cubo; l'agnellino ha la sua corsa (vedi
## [member corsa_primo_passo]).
const CORSA_PRIMO_PASSO := 6.4 / 24.0
## Il tempo della corsa dove finisce "parte" per questo bambino: [constant CORSA_PRIMO_PASSO] il bambino col cubo, 7,6 / 24
## l'agnellino (la sua clip: lì la punta sinistra è a terra sotto le anche e il piede destro alzato). Deve essere quello
## usato per fare "parte" (tools/blender/bambini_animazioni.py --primo-passo).
@export var corsa_primo_passo := CORSA_PRIMO_PASSO

@export var modalita := Modalita.STATUA
## Comincia già rivelato (il cubo spaccato, l'agnellino con il muso aperto).
@export var rivelato_all_inizio := false

## Finché è in vista lei non esce dall'acqua (AcquaDiLei.bambino_in_vista). Falso: non la tiene lontana (l'agnellino, che è
## dalla sua parte; il cubo quando la sua griglia è spenta).
@export var tiene_lontana := true
## La verità sta nelle ombre (visione «bambini e squalo», intervento 2): il corpo che si vede è quello travestito, ma l'ombra
## è quella dell'altro, aperto. Falso: ognuno fa la sua ombra, come prima.
@export var ombra_vera := false:
	set(v):
		ombra_vera = v
		if not _modelli.is_empty():
			_mostra(e_rivelato)

@export_group("Statua")
## Cosa fa quando il giocatore lo guarda. Con SI_GIRA all'inizio dà le spalle al punto verso
## cui è girato il nodo: giralo verso dove arriverà il giocatore.
@export var reazione := Reazione.SI_GIRA
## Per quanto tempo il giocatore deve guardarlo prima che reagisca (secondi).
@export var tempo_per_vederlo := 0.6
@export var distanza_vista := 22.0
## Quanto vicino al centro dello sguardo deve stare (gradi).
@export_range(2.0, 45.0) var angolo_vista := 12.0

@export_group("Osserva")
@export var segue_con_la_testa := true
## Quanto può girare la testa (gradi).
@export_range(10.0, 90.0) var limite_testa := 60.0
## Quanta parte dell'angolo copre la testa (il resto lo fa l'occhio dell'agnellino rivelato:
## la testa si gira a metà e l'occhio ti fissa).
@export_range(0.0, 1.0) var quota_testa := 0.7
## Gira piano anche il corpo verso il giocatore.
@export var gira_il_corpo := true
@export var velocita_rotazione := 22.0
## L'agnellino rivelato segue il giocatore anche con l'occhio (sposta le UV dell'iride).
@export var occhio_segue := true
## Quanto si può spostare l'iride (in UV; 0,1 = un quinto del bulbo).
@export var spostamento_occhio := 0.1
## Ogni quanti secondi inclina la testa mentre osserva (0 = mai).
@export var inclina_ogni := 8.0
## Quanto in fretta la testa va dietro al giocatore (1/s: più basso, più ritardo).
@export var ritardo_testa := 4.0
## Quanto la testa si inclina di lato mentre si gira verso il giocatore (per grado di giro; 0: niente).
@export var inclinazione_testa := 0.0
## Da fermo usa le pose vive (fermo_vivo, inclina_testa_viva), se il modello le ha: solo il bambino col cubo del
## corridoio del fiume (scelta A dell'utente del 1° novembre); gli altri, come quelli della torre, restano immobili.
@export var fermo_vivo := false

@export_group("Disegna")
## Disegnando: alza la testa quando il giocatore lo guarda (come la statua: [member tempo_per_vederlo],
## [member distanza_vista], [member angolo_vista]) o quando arriva più vicino di così (m; 0: solo se lo guarda).
@export var distanza_alza_testa := 6.0
## Quanto resta con la testa alzata a guardare il giocatore prima di tirarsi su e scappare (s).
@export var tempo_testa_alzata := 1.0
## In piedi davanti al disegno a guardarlo in su ("guarda_su"), invece che in ginocchio a disegnare: agli acquari, dove il
## disegno è sul vetro del cilindro giallo, troppo in alto per lui (scelta A del coordinatore). Scappando lascia il pastello.
@export var guarda_il_disegno := false

@export_group("Cammina")
@export var percorso: Array[Node3D] = []
@export var velocita_camminata := 0.5
## Alla fine del percorso sparisce (per esempio dietro un angolo) invece di fermarsi a osservare.
@export var sparisce_a_fine_percorso := false

## Quanto avanzano i piedi a terra nelle animazioni di camminata e corsa (m/s, a velocità 1), misurato sugli
## ossa dei piedi (tests/test_bambini_passi.gd): il corpo avanza alla stessa velocità e i piedi non scivolano.
## L'agnellino ha le gambe più corte del bambino a cubo.
@export var vel_camminata_anim := 0.45
@export var vel_corsa_anim := 2.45
## Correndo: accelerazione (m/s²) e quanto gira al massimo (gradi al secondo). Più svelto dove scappa in una
## corsia stretta col giocatore che gli corre dietro (l'agnellino della scala).
@export var accel_corsa := 4.5
## Partendo di corsa il corpo accelera di continuo, coi passi della corsa alla sua velocità, senza tenere fermo il piede a
## terra: col piede tenuto fermo il corpo andava a meno di mezzo metro al secondo mentre la velocità saliva da sola, e
## lasciato il piede passava di colpo da 0,2 a 2 m/s (lo scatto da fermo alla corsa piena; il bambino col cubo, scelta A
## dell'utente del 1° novembre).
@export var partenza_continua := false
@export var giro_corsa := 260.0
## Per voltarsi del tutto (chi lo guardava è dietro di lui) prima si gira sul posto coi passi della camminata, poi
## parte. Falso: si gira correndo, mentre parte (l'agnellino della scala C2, com'era nella 0.3.15: all'utente piaceva
## di più così, riscontro della 0.3.16).
@export var girata_sul_posto := true

@export_group("Fuga")
## Se il giocatore arriva più vicino di così, scappa (0 = mai).
@export var distanza_fuga := 3.5
## Dove corre; l'ultimo punto va messo dietro un angolo. Se è vuoto corre via dal giocatore.
@export var punti_fuga: Array[Node3D] = []
@export var velocita_corsa := 2.8
## Senza punti di fuga: quanto lontano corre prima di sparire.
@export var distanza_fuga_libera := 7.0
@export var rivela_quando_scappa := false
## Vero: in fuga sparisce solo quando il giocatore non lo vede (fuori dall'inquadratura o dietro un muro), anche
## prima della fine del percorso; se alla fine lo stai ancora guardando resta fermo finché non lo perdi di vista.
## Falso: sparisce alla fine del percorso.
@export var sparisce_fuori_vista := false
## Con [member sparisce_fuori_vista]: per almeno tanti secondi lo si vede correre via.
@export var fuga_minima := 0.4
## Con [member sparisce_fuori_vista]: fuori vista sparisce solo dopo aver passato tanti punti della fuga (quelli prima
## sono dove si vedrebbe che non c'è più, come una galleria dritta e illuminata: riscontro dell'utente sulla 0.3.16,
## "si vede che sparisce perché gli corri dietro"). 0: in qualsiasi punto.
@export var sparisce_dopo := 0
## Con [member sparisce_fuori_vista]: sparisce solo dopo essere rimasto fuori vista di seguito per tanti secondi (un
## margine: sparendo al primo fotogramma non visto, un pezzo di piede sullo spigolo si vedeva ancora un fotogramma prima;
## ricontrollo di grafica-2 sulla 0.3.21). 0: subito.
@export var fuori_vista_minimo := 0.0
var _fuori_vista_t := 0.0
## Quando sparisce si toglie dalla scena (altrimenti resta nascosto e si può riusare).
@export var libera_quando_sparisce := true

var e_rivelato := false
## Il suono dei suoi passi di corsa (Audio, [signal passo]): &"passo_bambino_muta" il bambino col cubo, &"passo_agnellino"
## l'agnellino; vuoto, nessun passo.
@export var suono_passi: StringName = &""
## Per ogni piede (sinistro, destro): se è alzato da terra (oltre [constant PASSO_SU]); quando torna sotto
## [constant PASSO_GIU] è un passo.
var _piede_alzato := [false, false]
## (il bambino col cubo a terra tiene il punto più basso del piede a circa 3 cm dal pavimento, l'agnellino a 0)
const PASSO_SU := 0.07
const PASSO_GIU := 0.045

var _modelli: Array[Node3D] = []
## Per ogni modello: lo scheletro e le ossa dei piedi e delle punte (il piede a terra e il punto più basso).
var _piedi: Array = []
## Il piede tenuto fermo a terra mentre si volta sul posto o parte piano (osso e punto nel mondo; -1: nessuno).
var _perno_osso := -1
var _perno_pos := Vector3.ZERO
var _perno_y := 0.0
## Si sta voltando sul posto (coi passi della camminata).
var _svolta := false
var _player_anim: Array[AnimationPlayer] = []
var _sguardi: Array[LookAtModifier3D] = []
var _inclinazioni: Array[InclinaTesta] = []
## Se c'è, la testa guarda lì invece che il giocatore (in OSSERVA): l'occhiata verso dove scapperà, prima di partire.
var guarda_qui := Vector3.INF
var _fisso := Vector3.INF
var _occhio_mat: StandardMaterial3D
var _occhio_testa: Array = []          # [Skeleton3D, indice osso Head] del modello rivelato
var _bersaglio: Marker3D
var _visto_da := 0.0
var _reazione_in_corso := false
var _prossima_inclinazione := 0.0
var _punti: Array[Vector3] = []
var _n_punti_fuga := 0
var _in_fuga := 0.0
var _fermo_a_fine_fuga := false
var _influenza := 0.0
var _vel := 0.0           # velocità del corpo adesso (m/s), verso dove guarda
var _partendo := false    # il primo passo della fuga ("parte"), prima della corsa
## DISEGNA: 0 disegna, 1 testa alzata (da quanto: _t_fase), 2 si tira su
var _fase := 0
var _t_fase := 0.0
## PORGE: sta ancora facendo i passi
var _porge_passi := false
## PORGE: lo sta porgendo (o lo tiene già davanti al petto)
var _porto := false
## PORGE: ha già riabbassato la testa sul disegno (guarda_il_foglio)
var _guarda_giu := false
## Il cucù in corso: 0 no, 1 si copre, 2 coperto, 3 si scopre; per quanto ancora resta coperto (INF: decide chi lo chiama).
var _cucu := 0
var _cucu_t := 0.0
var _cucu_aperto := false
var _matite: Array[Node3D] = []
var _fogli: Array[Node3D] = []


func _ready() -> void:
	add_to_group(&"bambini")
	for n in ["Calmo", "Rivelato"]:
		var m := get_node_or_null(n) as Node3D
		if m:
			_prepara_modello(m)
	_bersaglio = Marker3D.new()
	_bersaglio.name = "BersaglioSguardo"
	_bersaglio.top_level = true
	add_child(_bersaglio)
	_bersaglio.global_position = global_position + global_basis.z * 3.0 + Vector3.UP * 1.5
	for s in _sguardi:
		s.target_node = s.get_path_to(_bersaglio)
	_mostra(rivelato_all_inizio)
	_prossima_inclinazione = inclina_ogni * randf_range(0.6, 1.2)
	match modalita:
		Modalita.STATUA:
			statua()
		Modalita.OSSERVA:
			osserva()
		Modalita.CAMMINA:
			cammina(percorso)
		Modalita.SCAPPA:
			scappa_ora()
		Modalita.SPARITO:
			visible = false
		Modalita.DISEGNA:
			disegna()
		Modalita.PORGE:
			porge(percorso)


func _prepara_modello(m: Node3D) -> void:
	_modelli.append(m)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for a in CICLICHE:
			if ap.has_animation(a):
				ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		if _player_anim.is_empty():   # un solo segnale di fine (i modelli vanno insieme)
			ap.animation_finished.connect(_fine_animazione)
		_player_anim.append(ap)
	var scheletri := m.find_children("*", "Skeleton3D", true, false)
	if scheletri.is_empty():
		return
	var sk := scheletri[0] as Skeleton3D
	var ossa := []
	for nome in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
		ossa.append(sk.find_bone(nome))
	if ossa[0] >= 0 and ossa[1] >= 0:
		_piedi.append([m, sk, ossa])
	# la matita (attaccata alla mano destra nel GLB) e il punto dove sta il foglio che porge (l'osso 'foglio', orientato
	# come il bambino: il foglio guarda avanti, il lato lungo in su)
	for c in m.find_children("pastello*", "", true, false) + m.find_children("matita*", "", true, false):
		if c is Node3D:
			_matite.append(c as Node3D)
			(c as Node3D).visible = false
	var of := sk.find_bone("foglio")
	if of >= 0:
		var att := BoneAttachment3D.new()
		att.name = "AttaccoFoglio"
		att.bone_name = "foglio"
		sk.add_child(att)
		var f := Marker3D.new()
		f.name = "Foglio"
		att.add_child(f)
		# (la scala dello scheletro, 0,01 nei GLB di Meshy, si toglie: il foglio ha la scala del bambino)
		var rest := sk.get_bone_global_rest(of).basis
		f.basis = rest.inverse() * sk.global_basis.inverse() * global_basis
		_fogli.append(f)
	var testa := sk.find_bone("Head")
	if testa < 0:
		return
	# La testa che guarda il giocatore: assi dell'osso ricavati dalla posa di riposo.
	var sguardo := LookAtModifier3D.new()
	sguardo.name = "SguardoTesta"
	sguardo.bone_name = "Head"
	var inv := (sk.global_basis * sk.get_bone_global_rest(testa).basis).orthonormalized().inverse()
	sguardo.forward_axis = _asse_osso(inv * global_basis.z.normalized()) as SkeletonModifier3D.BoneAxis
	var su := inv * global_basis.y.normalized()
	var ax := su.abs().max_axis_index()
	sguardo.primary_rotation_axis = ax as Vector3.Axis
	sguardo.use_secondary_rotation = true
	sguardo.use_angle_limitation = true
	sguardo.symmetry_limitation = true
	sguardo.primary_limit_angle = deg_to_rad(limite_testa * 2.0)
	sguardo.secondary_limit_angle = deg_to_rad(50.0)
	sguardo.primary_damp_threshold = 0.6
	sguardo.secondary_damp_threshold = 0.6
	sguardo.duration = 0.9
	sguardo.transition_type = Tween.TRANS_SINE
	sguardo.ease_type = Tween.EASE_IN_OUT
	sguardo.influence = 0.0
	sk.add_child(sguardo)
	_sguardi.append(sguardo)
	if inclinazione_testa > 0.0:
		# (dopo lo sguardo: inclina la testa che si è girata)
		var inc := InclinaTesta.new()
		inc.name = "InclinaTesta"
		inc.osso = testa
		inc.avanti_osso = inv * global_basis.z.normalized()
		inc.su_corpo = (sk.global_basis.inverse() * global_basis.y).normalized()
		inc.avanti_corpo = (sk.global_basis.inverse() * global_basis.z).normalized()
		inc.quanto = inclinazione_testa
		inc.influence = 0.0
		sk.add_child(inc)
		_inclinazioni.append(inc)
	# L'occhio dell'agnellino (guscio a parte, attaccato all'osso della testa).
	var occhio := m.find_child("occhio_bulbo*", true, false) as MeshInstance3D
	if occhio == null:
		for c in m.find_children("*", "MeshInstance3D", true, false):
			if String(c.name).begins_with("occhio_bulbo"):
				occhio = c
				break
	if occhio and occhio.get_active_material(0) is StandardMaterial3D:
		_occhio_mat = (occhio.get_active_material(0) as StandardMaterial3D).duplicate()
		occhio.set_surface_override_material(0, _occhio_mat)
		# assi del modello (destra, su, avanti) nello spazio dello scheletro: fissi
		var a := sk.global_basis.inverse() * global_basis
		_occhio_testa = [sk, testa, a.orthonormalized()]


func _asse_osso(v: Vector3) -> int:
	var i := v.abs().max_axis_index()
	return i * 2 + (0 if v[i] >= 0.0 else 1)


# ---------------------------------------------------------------- comandi
## Immobile; reagisce quando il giocatore lo guarda.
func statua() -> void:
	modalita = Modalita.STATUA
	_visto_da = 0.0
	_reazione_in_corso = false
	var posa := &"si_gira" if reazione == Reazione.SI_GIRA else &"fermo"
	_anima(posa, 0.0)
	for ap in _player_anim:
		ap.seek(0.0, true)
		ap.pause()


## Fa un gesto (GESTI o uno ciclico di CICLICHE) mentre osserva; finito, passa a quello dopo o torna al fermo. Falso se il
## modello non ce l'ha.
func gesto(nome: StringName, fusione := 0.25) -> bool:
	if _player_anim.is_empty() or not _player_anim[0].has_animation(nome):
		return false
	_reazione_in_corso = true
	_anima(nome, fusione)
	return true


## Smette il gesto e torna fermo.
func fine_gesto(fusione := 0.4) -> void:
	_cucu = 0
	_reazione_in_corso = false
	_anima(&"fermo", fusione)


## Cucù (solo l'agnellino): si copre gli occhi con le zampe, ride, e dopo [param tieni] secondi (INF: quando si chiama
## [method scopri]) li riapre. Con [param aperto] sotto c'è un occhio solo: lo scambio avviene a muso coperto.
func cucu(aperto := false, tieni := 1.1) -> void:
	if _cucu != 0 or not gesto(&"si_copre", 0.15):
		return
	_cucu = 1
	_cucu_aperto = aperto
	_cucu_t = tieni


## Un suono dalla sua testa, nello spazio (Audio, se c'è).
func suona(nome: StringName, volume := 0.0) -> void:
	var a := get_node_or_null(^"/root/Audio")
	if a:
		a.call(&"suona", nome, punto_testa(), volume)


func scopri() -> void:
	if _cucu != 2:
		_cucu_t = 0.0     # (si sta ancora coprendo: appena coperto)
		return
	_cucu = 3
	if _cucu_aperto:
		rivela()
	_anima(&"si_scopre", 0.0)
	scoperto.emit(_cucu_aperto)


## Fermo a respirare, segue il giocatore con lo sguardo.
func osserva() -> void:
	modalita = Modalita.OSSERVA
	_anima(&"fermo")


## Cammina piano lungo i punti dati (nodi della scena).
func cammina(punti: Array[Node3D]) -> void:
	modalita = Modalita.CAMMINA
	_punti.clear()
	for n in punti:
		if n:
			_punti.append(n.global_position)
	if _punti.is_empty():
		osserva()
		return
	_anima(&"cammina")
	_vel = 0.0
	_perno_osso = -1
	_svolta = false
	_passo_animazione(vel_camminata_anim)


## In ginocchio che disegna (con la matita in mano); quando lo vedi alza la testa, si tira su e scappa.
func disegna() -> void:
	modalita = Modalita.DISEGNA
	_fase = 0
	_t_fase = 0.0
	_visto_da = 0.0
	_reazione_in_corso = false
	_mostra_matita(true)
	_anima(&"guarda_su" if guarda_il_disegno else &"disegna", 0.0)


## Alza subito la testa (DISEGNA): un secondo a guardarti, poi si tira su e scappa.
func alza_testa_ora() -> void:
	if modalita != Modalita.DISEGNA or _fase != 0:
		return
	_fase = 1
	_t_fase = 0.0
	_bersaglio.global_position = punto_testa() + global_basis.z * 2.0
	if not guarda_il_disegno:
		_anima(&"alza_testa", 0.15)
	alza_la_testa.emit()


## Il finale. Senza [param punti] (scelta R): tiene subito il foglio basso con due mani, guardandolo ("tiene_foglio", ciclo
## di 8 s), ed emette [signal tiene_il_foglio]; lo porge quando si chiama [method porgi]. Con [param punti] (di solito
## due: un metro scarso) fa i passi e poi lo porge da solo. Non scappa.
func porge(punti: Array[Node3D]) -> void:
	modalita = Modalita.PORGE
	_mostra_matita(false)
	_punti.clear()
	for n in punti:
		if n:
			_punti.append(n.global_position)
	_porge_passi = not _punti.is_empty()
	_porto = false
	_guarda_giu = false
	_vel = 0.0
	_perno_osso = -1
	_svolta = false
	if _porge_passi:
		_anima(&"cammina")
		_passo_animazione(vel_camminata_anim)
	else:
		for ap in _player_anim:
			ap.speed_scale = 1.0
		_anima(&"tiene_foglio", 0.0)
		tiene_il_foglio.emit()


## PORGE: alza il foglio che tiene basso e lo porge (1,2 s, sfumato in 0,35 s), poi lo tiene lì ("porge_tiene"). Non fa
## niente fuori da PORGE, durante i passi o se lo sta già porgendo.
func porgi() -> void:
	if modalita != Modalita.PORGE or _porge_passi or _porto:
		return
	_porgi()


## Dove sta il foglio che porge: il centro del foglio, con la faccia del disegno verso dove guarda il bambino (+Z) e il
## lato lungo in su (+Y). È un nodo che segue le mani: il disegno va messo come suo figlio. Null se il modello non ha
## l'osso 'foglio'.
func punto_foglio() -> Node3D:
	return _fogli[0] if not _fogli.is_empty() else null


## PORGE, dopo [method porgi]: riabbassa la testa a guardare il disegno insieme al giocatore ("porge_guarda_giu",
## 1,6 s, la durata della discesa della camera; poi "porge_tiene_giu"). Mani, braccia e foglio non si muovono. Se lo
## sta ancora porgendo, abbassa la testa appena finito il gesto. Fuori posto (non in PORGE, prima di porgi(), o già
## fatto) non fa niente.
func guarda_il_foglio() -> void:
	if modalita != Modalita.PORGE or not _porto or _guarda_giu:
		return
	_guarda_giu = true
	for ap in _player_anim:
		if ap.current_animation == &"porge_tiene":
			_anima(&"porge_guarda_giu", 0.3)
			return


func _porgi() -> void:
	_porge_passi = false
	_porto = true
	for ap in _player_anim:
		ap.speed_scale = 1.0
	_anima(&"porge", 0.35)
	porge_il_foglio.emit()


func _lascia_il_pastello() -> void:
	var dove := global_position
	for m in _matite:
		if m.is_visible_in_tree():
			dove = Vector3(m.global_position.x, global_position.y, m.global_position.z)
			break
	_mostra_matita(false)
	lascia_il_pastello.emit(dove)


func _mostra_matita(si: bool) -> void:
	for m in _matite:
		m.visible = si


## Scappa subito (lungo punti_fuga, oppure via dal giocatore) e poi sparisce.
func scappa_ora() -> void:
	if modalita == Modalita.SCAPPA or modalita == Modalita.SPARITO:
		return
	modalita = Modalita.SCAPPA
	_reazione_in_corso = false
	_cucu = 0
	_partendo = false
	_in_fuga = 0.0
	_fermo_a_fine_fuga = false
	_perno_osso = -1
	_svolta = false
	if rivela_quando_scappa and not e_rivelato:
		rivela()
	_punti.clear()
	for n in punti_fuga:
		if n:
			_punti.append(n.global_position)
	if _punti.is_empty():
		var via := global_basis.z
		if is_instance_valid(GameState.player):
			via = global_position - GameState.player.global_position
		via.y = 0.0
		if via.length() < 0.01:
			via = global_basis.z
		_punti.append(global_position + via.normalized() * distanza_fuga_libera)
	_n_punti_fuga = _punti.size()
	# (con la partenza continua la corsa prende subito il posto della posa di prima: in una fusione lunga il piede a
	# terra della posa di prima veniva trascinato in avanti dal corpo che accelera)
	_partendo = partenza_continua and not _player_anim.is_empty() and _player_anim[0].has_animation(&"parte")
	if _partendo:
		# il primo passo (bambini_animazioni.py, "parte"): dal fermo il piede destro si alza e va avanti, la punta
		# sinistra resta a terra, tenuta ferma; poi la corsa da lì (_segui_punti)
		_anima(&"parte", 0.12)
	else:
		_anima(&"corsa", 0.3)
	if _partendo:
		for x in _piedi:
			if _mostrato(x[0]) and (x[2] as Array)[2] >= 0:
				var sk := x[1] as Skeleton3D
				_perno_osso = (x[2] as Array)[2]
				_perno_pos = sk.global_transform * sk.get_bone_global_pose(_perno_osso).origin
				_perno_y = _perno_pos.y
	_passo_animazione(vel_corsa_anim)
	scappa.emit()


## Apre il travestimento (stessa animazione, stesso istante).
func rivela() -> void:
	if e_rivelato:
		return
	_mostra(true)
	rivelato.emit()


## Torna travestito (per riusare il nodo).
func richiudi() -> void:
	_mostra(false)


# ---------------------------------------------------------------- ogni frame
func _process(delta: float) -> void:
	# l'animazione va avanti qui, prima di muovere il corpo: il piede tenuto fermo a terra si misura sulla posa di
	# questo fotogramma (con un fotogramma di ritardo scivolava)
	# (correndo coi piedi fermi il tempo della corsa lo decide _segui_punti: _corsa_a_tempo)
	if not _corsa_a_tempo():
		for ap in _player_anim:
			ap.advance(delta)
	_passi()
	if _cucu == 2:
		_cucu_t -= delta
		if _cucu_t <= 0.0:
			scopri()
	# (il giocatore può essere già liberato, se è stato sostituito con un bambino acceso: morte e ripartenza, gli strumenti)
	var p: Player = GameState.player if is_instance_valid(GameState.player) else null
	_aggiorna_sguardo(delta, p)
	if p == null:
		return
	match modalita:
		Modalita.STATUA:
			if _reazione_in_corso:
				return
			if _guardato_da(p):
				_visto_da += delta
				if _visto_da >= tempo_per_vederlo:
					_reagisci()
			else:
				_visto_da = 0.0
		Modalita.OSSERVA:
			if _deve_scappare(p):
				scappa_ora()
				return
			if gira_il_corpo and not _reazione_in_corso:
				_gira_verso(p.global_position, deg_to_rad(velocita_rotazione) * delta)
			# (non mentre guarda dove scapperà: l'inclinazione partita lì era ancora a metà della sua fusione nel primo passo,
			# e il primo passo non finiva nella posa della corsa)
			if inclina_ogni > 0.0 and not _reazione_in_corso and guarda_qui == Vector3.INF:
				_prossima_inclinazione -= delta
				if _prossima_inclinazione <= 0.0:
					_prossima_inclinazione = inclina_ogni * randf_range(0.7, 1.3)
					_reazione_in_corso = true
					_anima(&"inclina_testa", 0.6)
		Modalita.CAMMINA:
			if _deve_scappare(p):
				scappa_ora()
				return
			if _segui_punti(delta, velocita_camminata, GIRO_CAMMINATA, ACCEL_CAMMINATA, vel_camminata_anim, true):
				if sparisce_a_fine_percorso:
					_sparisci()
				else:
					for ap in _player_anim:
						ap.speed_scale = 1.0
					osserva()
		Modalita.DISEGNA:
			_t_fase += delta
			match _fase:
				0:
					var vicino := distanza_alza_testa > 0.0 and global_position.distance_to(p.global_position) < distanza_alza_testa
					if _guardato_da(p):
						_visto_da += delta
					else:
						_visto_da = 0.0
					if vicino or _visto_da >= tempo_per_vederlo:
						alza_testa_ora()
				1:
					if _t_fase >= tempo_testa_alzata and guarda_il_disegno:
						# (in piedi: scappa subito, e il pastello gli cade)
						_lascia_il_pastello()
						scappa_ora()
					elif _t_fase >= tempo_testa_alzata:
						_fase = 2
						_t_fase = 0.0
						_anima(&"si_alza", 0.1)
				2:
					var ap0: AnimationPlayer = _player_anim[0] if not _player_anim.is_empty() else null
					if ap0 == null or ap0.current_animation != &"si_alza" \
							or ap0.current_animation_position >= ap0.current_animation_length - 1e-3:
						# (si_alza finisce nella posa da cui parte "parte": la fuga riparte da lì)
						scappa_ora()
		Modalita.PORGE:
			if _porge_passi and _segui_punti(delta, velocita_camminata, GIRO_CAMMINATA, ACCEL_CAMMINATA, vel_camminata_anim, true):
				_porgi()
		Modalita.SCAPPA:
			_in_fuga += delta
			var arrivato := _segui_punti(delta, velocita_corsa, giro_corsa, accel_corsa, vel_corsa_anim, false)
			if not sparisce_fuori_vista:
				if arrivato:
					_sparisci()
			elif (arrivato or _in_fuga >= fuga_minima) and _n_punti_fuga - _punti.size() >= sparisce_dopo \
					and _fuori_vista_da(p, delta) >= fuori_vista_minimo:
				_sparisci()
			elif arrivato and not _fermo_a_fine_fuga:
				_fermo_a_fine_fuga = true
				for ap in _player_anim:
					ap.speed_scale = 1.0
				_anima(&"fermo", 0.2)


func _reagisci() -> void:
	visto.emit()
	match reazione:
		Reazione.SI_GIRA:
			_reazione_in_corso = true
			si_gira.emit()
			for ap in _player_anim:
				ap.play(&"si_gira")
		Reazione.CUCU:
			cucu()
		Reazione.INCLINA_TESTA:
			_reazione_in_corso = true
			_anima(&"inclina_testa", 0.5)
	modalita = Modalita.OSSERVA


func _fine_animazione(nome: StringName) -> void:
	if nome == &"porge" and modalita == Modalita.PORGE:
		if _guarda_giu:
			_anima(&"porge_guarda_giu", 0.0)
		else:
			_anima(&"porge_tiene", 0.0)
		return
	if nome == &"porge_guarda_giu" and modalita == Modalita.PORGE:
		_anima(&"porge_tiene_giu", 0.0)
		return
	if nome in GESTI:
		if nome == &"si_copre" and _cucu == 1:
			_cucu = 2
			ride.emit()
			suona(&"risatina")
		if GESTI_POI.has(nome):
			_anima(GESTI_POI[nome], 0.0)
		elif modalita == Modalita.OSSERVA:
			fine_gesto(0.3)
		return
	if nome == &"si_gira" or nome == &"inclina_testa" or nome == &"inclina_testa_viva":
		_reazione_in_corso = false
		if modalita == Modalita.OSSERVA:
			_anima(&"fermo", 0.5)


func _deve_scappare(p: Player) -> bool:
	return distanza_fuga > 0.0 and global_position.distance_to(p.global_position) < distanza_fuga


## Il giocatore guarda verso di lui (vicino al centro dello sguardo), senza muri in mezzo.
func _guardato_da(p: Player) -> bool:
	var occhio := p.get_eye_position()
	var testa := punto_testa()
	var verso := testa - occhio
	if verso.length() > distanza_vista:
		return false
	if rad_to_deg(p.get_aim_direction().angle_to(verso)) > angolo_vista:
		return false
	return _vista_libera(occhio, testa, p)


## Il giocatore lo può vedere: qualche punto del corpo (dai piedi alla testa) è nell'inquadratura e senza
## muri in mezzo.
## Torna come appena messo, prima di ogni fuga (BambinoSfuggita.load_state ripartendo da prima, con la sua stanza
## scaricata e ricaricata): niente primo passo a metà, nessun piede tenuto fermo, ferma, fermo a riposo.
func azzera() -> void:
	_partendo = false
	_cucu = 0
	_svolta = false
	_perno_osso = -1
	_vel = 0.0
	_punti.clear()
	_n_punti_fuga = 0
	_in_fuga = 0.0
	_fermo_a_fine_fuga = false
	_fuori_vista_t = 0.0
	_piede_alzato = [false, false]
	_reazione_in_corso = false
	_visto_da = 0.0
	for ap in _player_anim:
		ap.speed_scale = 1.0
	_anima(&"fermo", 0.0)


## Da quanti secondi di seguito non è visto (con [member fuori_vista_minimo]; si azzera appena è visto).
func _fuori_vista_da(p: Player, delta: float) -> float:
	if visibile_da(p):
		_fuori_vista_t = 0.0
		return -1.0
	_fuori_vista_t += delta
	return _fuori_vista_t if fuori_vista_minimo > 0.0 else 0.0


func visibile_da(p: Player) -> bool:
	var cam := get_viewport().get_camera_3d()
	var occhio := p.get_eye_position()
	var punti: Array[Vector3] = []
	# tutte le ossa del modello che si vede (dove sta davvero il corpo, anche di fianco: la griglia piatta qui sotto,
	# col bambino girato di lato, finiva dietro uno spigolo mentre mezzo corpo era fuori; collaudo del 29 ottobre)...
	for x in _piedi:
		if not _mostrato(x[0]):
			continue
		var sk := x[1] as Skeleton3D
		for o in sk.get_bone_count():
			punti.append(sk.global_transform * sk.get_bone_global_pose(o).origin)
	# ...e una griglia di punti sul corpo (per i modelli senza ossa)
	for i in 9:
		for j in 5:
			punti.append(global_position + global_basis.y * (0.05 + i * 0.15) + global_basis.x * (j * 0.15 - 0.3))
	for punto in punti:   # basta uno in vista
		if cam and not cam.is_position_in_frustum(punto):
			continue
		if _vista_libera(occhio, punto, p):
			return true
	return false


func _vista_libera(da: Vector3, a: Vector3, p: Player) -> bool:
	var q := PhysicsRayQueryParameters3D.create(da, a)
	q.exclude = [p.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.position.distance_to(a) < 0.35


## Punto della testa (per lo sguardo del giocatore).
func punto_testa() -> Vector3:
	return global_position + global_basis.y * 1.0


## Fissa subito [param punto] con tutta la testa, senza ritardo e in qualunque modalità (i quattro della torre nel lampo, il
## girotondo del finale). Vector3.INF: torna a guardare come prima.
func fissa(punto: Vector3) -> void:
	_fisso = punto
	for s in _sguardi:
		s.duration = 0.0 if punto != Vector3.INF else 0.9
	if punto != Vector3.INF:
		_aggiorna_sguardo(0.0, null)


func _aggiorna_sguardo(delta: float, p: Player) -> void:
	if _fisso != Vector3.INF:
		_bersaglio.global_position = _fisso
		_influenza = 1.0
		for s in _sguardi:
			s.influence = 1.0
		_aggiorna_occhio(p)
		return
	var vuole := p != null and segue_con_la_testa and modalita == Modalita.OSSERVA and not _reazione_in_corso
	# disegnando, la testa alzata va verso il giocatore (tutta: è l'unico momento in cui ti guarda)
	var alzata := p != null and modalita == Modalita.DISEGNA and _fase == 1
	if alzata:
		_bersaglio.global_position = _bersaglio.global_position.lerp(p.get_eye_position(), 1.0 - exp(-8.0 * delta))
		_influenza = move_toward(_influenza, 1.0, delta / 0.5)
		for s in _sguardi:
			s.influence = _influenza
		for m in _inclinazioni:
			m.influence = _influenza
		return
	if guarda_qui != Vector3.INF and modalita == Modalita.OSSERVA:
		# (un'occhiata veloce verso dove scapperà)
		vuole = true
		_bersaglio.global_position = _bersaglio.global_position.lerp(guarda_qui, 1.0 - exp(-7.0 * delta))
	elif vuole:
		var target := p.get_eye_position()
		# (la testa ti segue con un po' di ritardo: non è un mirino)
		_bersaglio.global_position = _bersaglio.global_position.lerp(target, 1.0 - exp(-ritardo_testa * delta))
	_influenza = move_toward(_influenza, quota_testa if vuole else 0.0, delta / 0.8)
	for s in _sguardi:
		s.influence = _influenza
	for m in _inclinazioni:
		m.influence = _influenza
	_aggiorna_occhio(p)


## L'iride dell'agnellino rivelato guarda il giocatore: sposta le UV del guscio dell'occhio.
func _aggiorna_occhio(p: Player) -> void:
	if _occhio_mat == null or _occhio_testa.is_empty():
		return
	var off := Vector2.ZERO
	if p != null and occhio_segue and e_rivelato and modalita != Modalita.SPARITO:
		var sk := _occhio_testa[0] as Skeleton3D
		var osso: int = _occhio_testa[1]
		var assi_sk: Basis = _occhio_testa[2]
		# quanto la testa è girata rispetto al riposo, applicato agli assi del modello
		var dev := sk.get_bone_global_pose(osso).basis.orthonormalized() * sk.get_bone_global_rest(osso).basis.orthonormalized().inverse()
		var assi := (sk.global_basis * dev * assi_sk).orthonormalized()
		var centro := sk.global_transform * sk.get_bone_global_pose(osso).origin
		var dir := (p.get_eye_position() - centro).normalized()
		var x := dir.dot(assi.x)
		var y := dir.dot(assi.y)
		var z := dir.dot(assi.z)
		var yaw := clampf(atan2(x, maxf(z, 0.05)) / deg_to_rad(45.0), -1.0, 1.0)
		var pitch := clampf(atan2(y, maxf(z, 0.05)) / deg_to_rad(45.0), -1.0, 1.0)
		off = Vector2(-yaw, pitch) * spostamento_occhio
	var cur := Vector2(_occhio_mat.uv1_offset.x, _occhio_mat.uv1_offset.y)
	cur = cur.lerp(off, 0.08)
	_occhio_mat.uv1_offset = Vector3(cur.x, cur.y, 0.0)


func _gira_verso(punto: Vector3, passo: float) -> void:
	var verso := punto - global_position
	verso.y = 0.0
	if verso.length() < 0.05:
		return
	var voluto := atan2(verso.x, verso.z)
	rotation.y = rotate_toward(rotation.y, voluto, passo)


## Avanza verso il prossimo punto come si cammina davvero: accelera e rallenta ([param accel]), gira in curva al
## massimo di [param giro] gradi al secondo (più piano quando deve girare molto), e va sempre dove guarda; l'animazione
## va alla stessa velocità del corpo ([param vel_anim]: quanto avanzano i piedi a terra), così i piedi non
## scivolano. Con [param ferma] rallenta fino a fermarsi sull'ultimo punto. True quando è arrivato all'ultimo.
func _segui_punti(delta: float, vel_max: float, giro: float, accel: float, vel_anim: float, ferma: bool) -> bool:
	# (un punto in mezzo vale raggiunto da un po' prima, meno se dopo c'è una curva stretta: non taglia lo spigolo)
	while not _punti.is_empty() and global_position.distance_to(_punti[0]) < (0.12 if _punti.size() == 1 else (0.25 if _curva_stretta() else 0.45)):
		_punti.pop_front()
	if _punti.is_empty():
		_vel = 0.0
		return true
	var prossimo := _punti[0]
	var verso := prossimo - global_position
	verso.y = 0.0
	var errore := absf(angle_difference(rotation.y, atan2(verso.x, verso.z)))
	# voltandosi sul posto gira solo mentre il piede libero è sollevato: rasoterra la svolta lo trascinerebbe
	# (nel primo passo, finché tutti e due i piedi toccano terra, non gira: girando intorno al suo centro li trascinerebbe;
	# poi gira intorno alla punta tenuta ferma)
	var gira := 1.0
	if _partendo:
		# (e comincia a girare piano: di colpo il corpo, che gira intorno alla punta, partiva a 0,65 m/s)
		var ap0 := _player_anim[0]
		gira = clampf((ap0.current_animation_position - ap0.current_animation_length * 0.35) / 0.15, 0.0, 1.0) \
				if ap0.current_animation == &"parte" else 1.0
		# (la girata di scatto, senza voltarsi sul posto: l'agnellino della scala, che deve girarsi in meno di 0,4 s;
		# aspetta che il piede destro si sia staccato, se no striscerebbe nella girata, e poi gira un po' più svelto,
		# intorno alla punta tenuta ferma)
		if not girata_sul_posto and ap0.current_animation == &"parte":
			gira = 0.0 if ap0.current_animation_position < ap0.current_animation_length * 0.35 else 1.6
	_gira_verso(prossimo, deg_to_rad(giro) * delta * gira * (_piede_libero_alzato() if _svolta else 1.0))
	# girandosi molto rallenta (non va di lato); se deve voltarsi (oltre 75 gradi, per esempio per scappare da chi
	# guardava) prima si volta quasi sul posto, a passi lenti, e poi parte: non fa la curva larga dentro un muro.
	# Vicino all'ultimo punto si ferma col passo
	var voluta := vel_max * clampf(cos(errore), 0.2, 1.0) if errore < deg_to_rad(75.0) else 0.0
	if not girata_sul_posto:
		voluta = vel_max
	# non più veloce di quanto serve per arrivare al punto girando (sennò gli gira intorno o lo manca)...
	var d := verso.length()
	var w := deg_to_rad(giro)
	if errore > deg_to_rad(3.0):
		voluta = minf(voluta, w * d / (2.0 * sin(errore)))
	# ...e prima di una curva stretta rallenta, per farla col passo (raggio 0,35 m)
	if _curva_stretta():
		voluta = minf(voluta, sqrt(pow(w * 0.35, 2.0) + 2.0 * accel * d))
	if ferma and _punti.size() == 1:
		voluta = minf(voluta, sqrt(2.0 * accel * d))
	_vel = move_toward(_vel, voluta, accel * delta)
	# voltandosi sul posto fa i passi della camminata (a tempo con la svolta), poi riprende la sua andatura
	var sul_posto := girata_sul_posto and errore > deg_to_rad(75.0) and _vel < vel_anim * PASSO_MINIMO
	if sul_posto != _svolta:
		_svolta = sul_posto
		var andatura := &"corsa" if modalita == Modalita.SCAPPA else &"cammina"
		_anima(&"cammina" if _svolta else andatura, 0.15)
	if _svolta:
		for ap in _player_anim:
			ap.speed_scale = clampf(giro / 150.0, 1.2, 2.5)
		_blocca_piede()
		return false
	# camminando o andando piano (partendo, finendo di voltarsi) il piede a terra resta fermo nel mondo e il corpo gira
	# e avanza attorno a lui, come un passo vero (sennò il piede piantato striscia); già lanciato, piegato in avanti
	# (l'agnellino che entra nel buco) o con tutti e due i piedi in aria va alla sua velocità, che è quella dei piedi
	# (girandosi correndo, finché la girata non è quasi finita: niente perno, si va dritti verso il punto)
	var girando := not girata_sul_posto and errore > deg_to_rad(30.0)
	if partenza_continua and modalita == Modalita.SCAPPA:
		# correndo, la punta del piede a terra resta ferma nel mondo e il corpo avanza di quanto lei arretra (i piedi non
		# pattinano mai); il ritmo dei passi va con la velocità voluta, che cresce piano; con tutti e due i piedi in aria
		# il corpo va alla velocità degli ultimi passi
		if _partendo:
			# il primo passo, al suo tempo: il piede destro si alza (il corpo fermo: tutti e due i piedi sono ancora a
			# terra), poi il corpo va con la punta sinistra tenuta ferma
			for ap in _player_anim:
				ap.speed_scale = 1.0
			var ap0 := _player_anim[0]
			var da := global_position
			# (la punta sinistra tenuta dall'inizio: quando comincia a girare, gira intorno a lei)
			_blocca_punta()
			# (la corsa riprenderà da questa velocità)
			_vel = Vector2(global_position.x - da.x, global_position.z - da.z).length() / maxf(delta, 1e-4)
			if ap0.current_animation == &"parte" and ap0.current_animation_position < ap0.current_animation_length - 1e-3:
				return false
			# finito il primo passo: la corsa da lì, già in questo fotogramma (un fotogramma fermo era uno scatto)
			_partendo = false
			_anima(&"corsa", 0.0)
			_seek_tutti(corsa_primo_passo)
		# la corsa al tempo giusto: con la punta a terra, il tempo dell'animazione per cui lei arretra proprio di quanto
		# il corpo deve avanzare (nella clip di Meshy, senza lo spostamento delle anche, arretra fra 1 e 2,8 m/s nello
		# stesso passo: il corpo che andava con lei faceva scatti); in aria, il tempo alla velocità voluta
		var dir := global_basis.z
		dir.y = 0.0
		dir = dir.normalized()
		# girandosi di scatto correndo (l'agnellino della scala) si va dritti verso il punto, come prima; piegato in
		# avanti (l'agnellino che si tuffa nel buco) i piedi si staccano da terra: in tutti e due i casi niente punta ferma
		var libero := girando or absf(rotation.x) > 0.2
		if girando:
			dir = Vector3(verso.x, 0.0, verso.z).normalized()
		if libero:
			_perno_osso = -1
		if not _tempo_della_corsa(delta):
			# (la punta appena posata va ancora avanti rispetto al corpo: non la tiene ancora, la prende al fotogramma dopo)
			_perno_osso = -1
		var punta := 0 if libero else _blocca_punta()
		if punta != 1:
			# in aria, o nel fotogramma in cui la punta ferma passa all'altro piede: alla velocità voluta
			if punta == 0:
				_perno_osso = -1
			var passo_aria := minf(_vel * delta, verso.length()) if _punti.size() == 1 else _vel * delta
			global_position += dir * passo_aria
			if punta == 2:
				# (la punta appena presa si tiene dove sarà dopo questo passo: se no al fotogramma dopo il corpo tornava indietro)
				_perno_pos += dir * passo_aria
		return false
	if not girando and (_vel < vel_anim * 0.8 or modalita == Modalita.CAMMINA) and absf(rotation.x) < 0.01 \
			and _blocca_piede():
		_passo_animazione(vel_anim)
		return false
	_perno_osso = -1
	var avanti := global_basis.z if not girando else verso
	avanti.y = 0.0
	var passo := minf(_vel * delta, verso.length()) if _punti.size() == 1 else _vel * delta
	global_position += avanti.normalized() * passo
	_passo_animazione(vel_anim)
	return false


## Tiene fermo nel mondo il piede a terra (il più basso del modello che si vede): se è lo stesso del fotogramma prima,
## sposta il corpo (in orizzontale) di quanto il piede si è mosso, per la rotazione o per l'animazione. Falso se il
## modello non ha i piedi o se nessun piede tocca terra.
func _blocca_piede() -> bool:
	var basso := _piede_basso()
	if basso.is_empty() or (basso[1] as Vector3).y - global_position.y > PIEDE_A_TERRA:
		_perno_osso = -1
		return false
	if basso[0] == _perno_osso:
		var d: Vector3 = _perno_pos - basso[1]
		d.y = 0.0
		global_position += d
	else:
		_perno_osso = basso[0]
		_perno_pos = basso[1]
		_perno_y = (basso[1] as Vector3).y
	return true


## Nel primo passo ("parte"), il piede destro si è già alzato (dopo un terzo della clip).
func _primo_passo_alzato() -> bool:
	var ap0 := _player_anim[0] if not _player_anim.is_empty() else null
	return ap0 != null and ap0.current_animation == &"parte" and ap0.current_animation_position > ap0.current_animation_length * 0.35


## Correndo coi piedi fermi (partenza_continua): il tempo della corsa lo decide [method _tempo_della_corsa].
func _corsa_a_tempo() -> bool:
	return partenza_continua and modalita == Modalita.SCAPPA and not _partendo and not _svolta \
			and not _player_anim.is_empty() and _player_anim[0].current_animation == &"corsa"


## Porta avanti il tempo della corsa di questo fotogramma. Con la punta tenuta ferma a terra, il tempo per cui la punta
## (nello spazio del modello) arretra di [member _vel] x [param delta]: cercato a metà (la posa si rifà col seek), così il
## corpo, che va con la punta, va proprio alla velocità voluta e la punta non scivola; senza, alla velocità voluta.
## Falso se la punta a terra non arretra abbastanza nemmeno andando tre volte più svelti (appena posata).
func _tempo_della_corsa(delta: float) -> bool:
	var ap0 := _player_anim[0]
	var durata := ap0.current_animation_length
	var t0 := ap0.current_animation_position
	var normale := _vel / maxf(vel_corsa_anim, 0.01)
	var t1 := t0 + delta * normale
	var ok := true
	var sk: Skeleton3D = null
	for x in _piedi:
		if _mostrato(x[0]):
			sk = x[1] as Skeleton3D
	if _perno_osso >= 0 and sk and _vel > 0.0:
		var avanti := (sk.global_basis.inverse() * global_basis.z).normalized()
		var scala := sk.global_basis.get_scale().x
		var p0 := sk.get_bone_global_pose(_perno_osso).origin
		var voluto := _vel * delta / maxf(scala, 1e-6)
		var lo := 0.0
		var hi := delta * 3.0
		_seek_tutti(fmod(t0 + hi, durata))
		if (p0 - sk.get_bone_global_pose(_perno_osso).origin).dot(avanti) >= voluto:
			for i in 10:
				var m := (lo + hi) * 0.5
				_seek_tutti(fmod(t0 + m, durata))
				if (p0 - sk.get_bone_global_pose(_perno_osso).origin).dot(avanti) < voluto:
					lo = m
				else:
					hi = m
			t1 = t0 + hi
		else:
			ok = false
	_seek_tutti(fmod(t1, durata))
	for ap in _player_anim:
		ap.speed_scale = (t1 - t0) / maxf(delta, 1e-6)
	return ok


## Mette subito lo scheletro nella posa dell'animazione di adesso (anche se il nodo non va avanti: fermo al buio).
func posa_adesso() -> void:
	for ap in _player_anim:
		ap.advance(0.0)


func _seek_tutti(t: float) -> void:
	for ap in _player_anim:
		ap.seek(t, true)


## Correndo: tiene ferma nel mondo la punta del piede che è a terra (la più bassa delle due, sotto [constant PUNTA_A_TERRA]
## dal pavimento), come [method _blocca_piede] col piede. Falso con tutti e due i piedi in aria.
func _blocca_punta() -> int:
	for x in _piedi:
		if not _mostrato(x[0]):
			continue
		var sk := x[1] as Skeleton3D
		var ossa: Array = x[2]
		if ossa[2] < 0 or ossa[3] < 0:
			return 1 if _blocca_piede() else 0
		var a := sk.global_transform * sk.get_bone_global_pose(ossa[2]).origin
		var b := sk.global_transform * sk.get_bone_global_pose(ossa[3]).origin
		# (resta quella di prima finché tocca terra e l'altra non è più bassa di oltre un centimetro: cambiando a ogni
		# fotogramma non ne terrebbe ferma nessuna)
		var i := 0 if a.y < b.y else 1
		if _perno_osso == ossa[2] and a.y - global_position.y < PUNTA_A_TERRA and a.y < b.y + 0.012:
			i = 0
		elif _perno_osso == ossa[3] and b.y - global_position.y < PUNTA_A_TERRA and b.y < a.y + 0.012:
			i = 1
		var q := a if i == 0 else b
		if q.y - global_position.y > PUNTA_A_TERRA:
			_perno_osso = -1
			return 0
		var osso: int = ossa[2 + i]
		if osso == _perno_osso:
			var d := _perno_pos - q
			d.y = 0.0
			global_position += d
			return 1
		_perno_osso = osso
		_perno_pos = q
		_perno_y = q.y
		return 2
	return 0


## Correndo, quando un piede (il più basso fra tallone e punta) torna a terra dopo essersi alzato: [signal passo].
func _passi() -> void:
	if suono_passi == &"" or modalita != Modalita.SCAPPA or not is_visible_in_tree():
		_piede_alzato = [false, false]
		return
	for x in _piedi:
		if not _mostrato(x[0]):
			continue
		var sk := x[1] as Skeleton3D
		var ossa: Array = x[2]
		for i in 2:
			var q := sk.global_transform * sk.get_bone_global_pose(ossa[i]).origin
			if ossa[2 + i] >= 0:
				var punta := sk.global_transform * sk.get_bone_global_pose(ossa[2 + i]).origin
				if punta.y < q.y:
					q = punta
			var h := q.y - global_position.y
			if h > PASSO_SU:
				_piede_alzato[i] = true
			elif h < PASSO_GIU and _piede_alzato[i]:
				_piede_alzato[i] = false
				passo.emit(q)
		return


## Quanto girare voltandosi sul posto, secondo quanto è sollevato il piede che non fa da perno: 1 da un paio di
## centimetri in su (tallone e punta), rasoterra poco (0,25: la svolta non si ferma, ma lo trascina appena).
func _piede_libero_alzato() -> float:
	for x in _piedi:
		if not _mostrato(x[0]) or _perno_osso < 0:
			continue
		var sk := x[1] as Skeleton3D
		var ossa: Array = x[2]
		var i := 0 if _perno_osso == ossa[0] else 1
		var y := func(o: int) -> float: return (sk.global_transform * sk.get_bone_global_pose(o).origin).y
		var libero: float = y.call(ossa[1 - i]) - y.call(ossa[i])
		# (anche la punta: alzando il tallone resta a terra ancora un po')
		if ossa[2] >= 0 and ossa[3] >= 0:
			libero = minf(libero, y.call(ossa[3 - i]) - y.call(ossa[2 + i]))
		return clampf((libero - 0.006) / 0.014, 0.25, 1.0)
	return 1.0


## [osso, punto nel mondo] del piede a terra del modello che si vede (vuoto se non ci sono le ossa).
func _piede_basso() -> Array:
	for x in _piedi:
		if not _mostrato(x[0]):
			continue
		var sk := x[1] as Skeleton3D
		var ossa: Array = x[2]
		var a := sk.global_transform * sk.get_bone_global_pose(ossa[0]).origin
		var b := sk.global_transform * sk.get_bone_global_pose(ossa[1]).origin
		# (il piede che fa da perno resta lui finché l'altro non è più basso di un millimetro: da fermo sono tutti e due a terra
		# e cambiare a ogni fotogramma vorrebbe dire non tenerne fermo nessuno)
		# (e lo lascia appena comincia ad alzarsi, se l'altro è più basso: quello è il piede che appoggia)
		var alzato := _perno_osso >= 0 and (a if _perno_osso == ossa[0] else b).y > _perno_y + 0.004
		var i := 0 if a.y < b.y else 1
		if _perno_osso == ossa[0] and a.y < b.y + (0.0 if alzato else 0.001):
			i = 0
		elif _perno_osso == ossa[1] and b.y < a.y + (0.0 if alzato else 0.001):
			i = 1
		return [ossa[i], a if i == 0 else b]
	return []


## L'altezza del punto più basso dei piedi e delle punte (nel mondo) del modello che si vede; INF se non ci sono le ossa.
func piedi_piu_in_basso() -> float:
	return punto_piu_in_basso().y


## Il punto più basso dei piedi e delle punte (nel mondo) del modello che si vede; y INF se non ci sono le ossa.
func punto_piu_in_basso() -> Vector3:
	var q := Vector3(0, INF, 0)
	for x in _piedi:
		if not _mostrato(x[0]):
			continue
		var sk := x[1] as Skeleton3D
		for o: int in x[2]:
			if o >= 0:
				var w := sk.global_transform * sk.get_bone_global_pose(o).origin
				if w.y < q.y:
					q = w
	return q


## Dopo il prossimo punto la strada gira di più di 45 gradi.
func _curva_stretta() -> bool:
	if _punti.size() < 2:
		return false
	var a := (_punti[0] - global_position) * Vector3(1, 0, 1)
	var b := (_punti[1] - _punti[0]) * Vector3(1, 0, 1)
	return a.length() > 0.01 and b.length() > 0.01 and a.angle_to(b) > deg_to_rad(45.0)


## L'animazione di camminata o corsa alla velocità del corpo (i piedi non scivolano); da fermo un passo minimo.
func _passo_animazione(vel_anim: float) -> void:
	# (partendo di corsa senza tenere fermo il piede, i passi vanno alla velocità del corpo anche piano piano: col passo
	# minimo i piedi scivolavano nei primi fotogrammi)
	var continua := partenza_continua and modalita == Modalita.SCAPPA and not _svolta
	var minimo := 0.06 if continua else PASSO_MINIMO
	var scala := clampf(_vel / maxf(vel_anim, 0.01), minimo, 1.6)
	for ap in _player_anim:
		ap.speed_scale = scala


func _sparisci() -> void:
	modalita = Modalita.SPARITO
	visible = false
	for ap in _player_anim:
		ap.stop()
	sparito.emit()
	if libera_quando_sparisce:
		queue_free()


## [param m] è il modello che il giocatore vede (con [member ombra_vera] anche l'altro è acceso, ma fa solo ombra).
func _mostrato(m: Node3D) -> bool:
	return m.visible and (_modelli.size() < 2 or (m == _modelli[1]) == e_rivelato)


## Un lampo di verità: per [param s] secondi si vede com'è davvero (il modello aperto), poi torna travestito.
func lampo_di_verita(s: float) -> void:
	if e_rivelato or _modelli.size() < 2:
		return
	_mostra(true)
	await get_tree().create_timer(s, false).timeout
	if is_instance_valid(self) and is_inside_tree():
		_mostra(false)


func _mostra(aperto: bool) -> void:
	e_rivelato = aperto and _modelli.size() > 1
	var da: AnimationPlayer = _player_anim[0] if not _player_anim.is_empty() else null
	for i in _modelli.size():
		var suo := (i == 1) == e_rivelato
		# (con l'ombra vera il travestito si vede e non fa ombra, l'aperto fa solo ombra: hanno lo stesso scheletro e vanno insieme)
		var solo_ombra := ombra_vera and i == 1 and not e_rivelato
		_modelli[i].visible = suo or solo_ombra
		var ombra := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if solo_ombra:
			ombra = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif ombra_vera and i == 0 and _modelli.size() > 1:
			ombra = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for mi: GeometryInstance3D in _modelli[i].find_children("*", "GeometryInstance3D", true, false):
			mi.cast_shadow = ombra
	var firma := get_node_or_null(^"Firma") as FirmaLuce
	if firma:
		firma.ombra_lunga(1.1 if ombra_vera and not e_rivelato else 0.0)
	# il modello che si vede riparte dallo stesso istante dell'altro
	if da and _player_anim.size() > 1 and da.current_animation != &"":
		var t := da.current_animation_position
		for ap in _player_anim:
			if ap != da and ap.current_animation != da.current_animation:
				ap.play(da.current_animation)
			if ap != da:
				ap.seek(t, true)


func _anima(nome: StringName, fusione := 0.4) -> void:
	for ap in _player_anim:
		var n := nome
		if fermo_vivo and VIVE.has(nome) and ap.has_animation(VIVE[nome]):
			n = VIVE[nome]
		if not ap.has_animation(n):
			continue
		ap.speed_scale = 1.0
		ap.play(n, fusione)
