class_name GestiPozze
extends Node
## Quello che fa lei nella stanza delle pozze oltre a uscire e prenderti (squadra infermeria, 24 dicembre). Sta sotto
## LeiPozze, che le dà i momenti; il motore resta AcquaDiLei. Ogni cosa ha il suo interruttore.
## - SPECCHIO: prima che tu tolga un colore, la sua luce sta nella pozza di fronte alla tua e ti copia, in ritardo.
## - LA PIANOLA: quando nuota, ogni pozza che sfiora suona: turchese mi, viola re, arancione si, bianco sol; il rosa è il do,
##   che non suona: un tonfo vuoto, come i colori che hai tolto. È la coda della sua ninna nanna, mai la stessa strada.
## - MOSCA CIECA: nelle pozze ha la testa sotto, non ti vede: ti sente. La prima uscita trova un paio di sandaletti, li mette
##   punta contro punta, li lascia: non si sono mossi. Poi, quando la mano sbatte vicino a te, tasta a sinistra e a destra per
##   [constant CERCA] s: se non fai rumore torna giù. Il rumore è quello di SensoDiLei (solo l'udito), e la chiama: accorcia la
##   pausa e sceglie la pozza.
## - APPLAUDE: se sbagli, quando l'acqua è tornata, due mani dalla pozza in mezzo battono tre volte.
## - TENDE LA MANO: risolto, dalla pozza accanto alla porta una mano col palmo in su, con un cerotto. Se passi piano si chiude
##   sul niente; se corri sbatte: ti ha sentito, ma non ti prende.

static var specchio := true
static var pianola := true
static var cerca_a_tentoni := true
static var applaude := true
static var tende_mano := true

const LIB := &"infermeria"
## Le note, nell'ordine della ninna nanna. "" = il do muto.
const SPARTITO: Array[String] = [WaterMix.TURCHESE, WaterMix.VIOLA, WaterMix.ARANCIONE, WaterMix.BIANCO_LATTE, WaterMix.ROSA]
const NOTE := {WaterMix.TURCHESE: &"pozza_mi", WaterMix.VIOLA: &"pozza_re", WaterMix.ARANCIONE: &"pozza_si",
		WaterMix.BIANCO_LATTE: &"pozza_sol", WaterMix.ROSA: &"pozza_tonfo"}
## Quanto tasta (s), quanto rumore basta (SensoDiLei, udito) e sotto quanto ti tocca comunque (m).
const CERCA := 3.2
const RUMORE_BASTA := 0.12
const TOCCA := 0.55
## Il grigliato cede appena ti muovi: sopra questa velocità (m/s) per [constant PASSO_PER] s ti ha sentito.
const PASSO_V := 0.35
const PASSO_PER := 0.1
## Appena sbattuta: il tempo di fermarsi (s).
const GRAZIA := 0.4
## Con tanto rumore la pausa si accorcia, mai sotto (s).
const PAUSA_MINIMA := 8.0
## Il ritardo dello specchio (s).
const RITARDO := 0.4
## Dove stanno i sandaletti: la pozza bianca d'angolo a nord-est, il lato della passerella a est; nel marker (x, z).
const POZZA_SANDALI := ^"Pozza_4_0"
const SANDALI := Vector3(0.10, 0.0, 0.46)

var lei: LeiPozze
var enigma: EnigmaPozze
var acqua: AcquaDiLei
## Che cosa sta facendo adesso: &"", &"sandali", &"cerca", &"applauso", &"offre".
var gesto: StringName = &""
## Le note suonate (per i test): i nomi dei colori, &"tonfo" per quelle vuote.
var suonate: Array[StringName] = []

var _nota := 0
var _coda: Array = []          # [pozza, tonfi prima, colore] della strada di adesso
var _t := 0.0
var _t_specchio := 0.0
var _specchio_in: WaterTank
var _sandali: Array[Node3D] = []
var _posa_sandali: Array[Transform3D] = []
var _marker_sandali: Marker3D
var _marker_centro: Marker3D
var _marker_porta: Marker3D
var _tempo_su := 0.0
var _avviso := 0.0
var _palpate := 0
var _in_moto := 0.0
var _chiusa := false
var _cerotto: Node3D
var _da_riposo := 0.0
var _rng := RandomNumberGenerator.new()


func prepara(l: LeiPozze) -> void:
	lei = l
	enigma = l.get_parent() as EnigmaPozze
	acqua = l.acqua
	_tempo_su = acqua.tempo_su
	_avviso = acqua.avviso
	_rng.randomize()
	acqua.fase_cambiata.connect(_su_fase)
	enigma.ripristinato.connect(_su_ripristinato)
	_metti_sandali()


## Le animazioni dell'infermeria nella libreria di lei (la prima volta che servono).
func _anima(nome: String, fondi := 0.0, indietro := false) -> float:
	var ap := acqua._ap()
	if ap == null:
		return 1.0
	if not ap.has_animation_library(LIB):
		ap.add_animation_library(LIB, load(SottoLePozze.LIBRERIA) as AnimationLibrary)
	var n := StringName(String(LIB) + "/" + nome)
	acqua._lei.animazione = n
	if indietro:
		ap.play_backwards(n, fondi)
	else:
		ap.play(n, fondi)
	return ap.get_animation(n).length


## Come [method _anima], ma alla fine di questo passo: entrando in SU il motore mette la sua posa ferma subito dopo il
## segnale, e coprirebbe il gesto. Ritorna subito la durata.
func _anima_dopo(nome: String, fondi := 0.0) -> float:
	_anima.call_deferred(nome, fondi)
	var a := (load(SottoLePozze.LIBRERIA) as AnimationLibrary).get_animation(nome)
	return a.length if a else 1.0


# --- Lo specchio ----------------------------------------------------------------------------------------------------

## A ogni passo della fisica mentre nessun colore è stato tolto (LeiPozze in DORME).
func specchia(delta: float) -> void:
	if not specchio or acqua == null or GameState.luci != GameState.Luci.BLACKOUT:
		return
	var g := lei._giocatore()
	if g == null or not lei._in_stanza(g) or GameState.is_dying or enigma.stato != EnigmaPozze.Stato.APERTO:
		smetti_specchio()
		return
	var q := lei._locale(g.global_position)
	var c := clampi(roundi(-q.x / enigma.passo), -2, 2)
	var r := clampi(roundi(-q.z / enigma.passo), -2, 2)
	var vuole := enigma.pozze()[(r + 2) * EnigmaPozze.N + c + 2]
	if _specchio_in == null:
		var p := lei._sotto(vuole)
		if acqua.percorri(PackedVector3Array([p, p + Vector3(0.002, 0, 0)]), 1.0, null, 0.0):
			_specchio_in = vuole
			lei.luce_in = vuole
		return
	if vuole == _specchio_in or not acqua.in_giro():
		_t_specchio = 0.0
		return
	_t_specchio += delta
	if _t_specchio < RITARDO or lei._in_giro:
		return
	# (una pozza per volta, come te un passo per volta)
	var strada := lei._strada(_specchio_in, vuole)
	if strada.is_empty():
		return
	var prossima: WaterTank = strada[0]
	if acqua.percorri(PackedVector3Array([acqua.punto_luce, lei._sotto(prossima)]), 2.6, null, 0.0):
		_specchio_in = prossima
		lei.luce_in = prossima
		_t_specchio = RITARDO * 0.5


func smetti_specchio() -> void:
	if _specchio_in:
		_specchio_in = null
		if acqua.in_giro():
			acqua.lascia()


# --- La pianola -----------------------------------------------------------------------------------------------------

## Un tratto della strada di lei che suona la ninna nanna: [param quante] pozze piene, ognuna accanto a quella prima, coi
## colori nell'ordine dello spartito. I colori tolti restano nella melodia come tonfi.
func giro(da: WaterTank, quante: int) -> Array:
	var out: Array = [da]
	_coda.clear()
	var t := da
	while out.size() < quante + 1:
		var tonfi := 0
		var vuole := SPARTITO[_nota % SPARTITO.size()]
		while not _c_e(vuole) and tonfi < SPARTITO.size():
			tonfi += 1
			_nota += 1
			vuole = SPARTITO[_nota % SPARTITO.size()]
		if tonfi >= SPARTITO.size():
			break
		var scelta: WaterTank = null
		var vicine := lei._vicine(t).filter(func(u): return lei._piena(u) and String(u.fill_pigment) == vuole)
		if not vicine.is_empty():
			scelta = vicine[_rng.randi() % vicine.size()]
			out.append(scelta)
		else:
			# (in un angolo può non esserci: ci arriva passando sotto le altre, zitta)
			var meglio: Array = []
			for u in enigma.pozze_del_colore(vuole):
				if u != t and lei._piena(u):
					var s := lei._strada(t, u)
					if meglio.is_empty() or s.size() < meglio.size():
						meglio = s
			if meglio.is_empty():
				break
			out.append_array(meglio)
			scelta = meglio.back()
		_coda.append([scelta, tonfi, vuole])
		_nota += 1
		t = scelta
	return out


func _c_e(colore: String) -> bool:
	return not (colore in enigma.tolti or colore in enigma.svuotando or colore in enigma.riempiendo)


## Le note mentre la luce passa: escono da dove sta lei.
func _suona() -> void:
	if _coda.is_empty() or acqua.fase != AcquaDiLei.Fase.LONTANA or not acqua.in_giro():
		return
	var q: Array = _coda[0]
	var t := q[0] as WaterTank
	if LeiPozze._in_pianta_tra(acqua.punto_luce, t.global_position) > 0.34:
		return
	_coda.pop_front()
	for i in int(q[1]):
		_nota_suona(&"pozza_tonfo", t.global_position, &"tonfo")
	_nota_suona(NOTE[q[2]], t.global_position, StringName(q[2]))


func _nota_suona(nome: StringName, dove: Vector3, chi: StringName) -> void:
	suonate.append(chi)
	if suonate.size() > 64:
		suonate.pop_front()
	Audio.suona(nome, dove + Vector3.UP * 0.5, -3.0)


# --- Mosca cieca ----------------------------------------------------------------------------------------------------

func _metti_sandali() -> void:
	if not cerca_a_tentoni:
		return
	var t := enigma.get_node_or_null(POZZA_SANDALI) as WaterTank
	if t == null:
		return
	for m: Marker3D in lei.uscite_di(t):
		# (il lato est: la passerella lunga, lontano dalla porta)
		if enigma.global_basis.inverse() * m.global_basis.z == Vector3.RIGHT or (enigma.global_basis.inverse() * m.global_basis.z).x > 0.9:
			_marker_sandali = m
	if _marker_sandali == null:
		return
	var n := (load("res://assets/infermeria/sala_attesa/sandaletti.glb") as PackedScene).instantiate() as Node3D
	n.name = "Sandaletti"
	enigma.add_child(n)
	n.global_transform = _marker_sandali.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.92), SANDALI)
	for nome in ["Sinistro", "Destro"]:
		var s := n.find_child(nome, true, false) as Node3D
		if s:
			_sandali.append(s)
			_posa_sandali.append(s.transform)


## La prossima uscita dimostrativa è quella dei sandaletti (se il giocatore non le è vicino e la pozza bianca è piena).
func pozza_sandali() -> WaterTank:
	if not cerca_a_tentoni or _marker_sandali == null or _sandali.size() < 2:
		return null
	var t := enigma.get_node(POZZA_SANDALI) as WaterTank
	var g := lei._giocatore()
	if g == null or not lei._piena(t) or lei._distanza_da(g.global_position, _marker_sandali) < 2.6:
		return null
	return t


func marker_per(t: WaterTank) -> Marker3D:
	return _marker_sandali if t == enigma.get_node_or_null(POZZA_SANDALI) and acqua.prossima_dimostrativa() and _marker_sandali else null


## Il punto dell'ultimo rumore, se è nella stanza: lei va lì, non dove sei. (INF se non ce n'è.)
func ultimo_rumore() -> Vector3:
	return _rumore if cerca_a_tentoni and _eta_rumore < 6.0 else Vector3.INF


var _rumore := Vector3.INF
var _eta_rumore := INF


func _ascolta(delta: float) -> void:
	_eta_rumore += delta
	if not cerca_a_tentoni or lei.fase != LeiPozze.Fase.GIRA:
		return
	var u := SensoDiLei.udito()
	_da_riposo += delta
	if u < 0.25:
		return
	var s := SensoDiLei.sentito_da(acqua.punto_luce if acqua.in_giro() else enigma.global_position, func(_p: Vector3) -> float: return 0.0, true)
	var q := lei._locale(s.dove)
	if absf(q.x) < 4.3 and absf(q.z) < 4.3 and absf(q.y) < 3.7:
		_rumore = s.dove
		_eta_rumore = 0.0
		# ogni rumore accorcia la pausa, mai sotto PAUSA_MINIMA
		if _da_riposo > PAUSA_MINIMA and lei._t < 0.0:
			lei._t += delta * 4.0 * u


## È uscita dove sta il giocatore: tasta. Ritorna vero se lo ha trovato.
func _tasta() -> bool:
	var g := lei._giocatore()
	if g == null or not lei.letale or GameState.is_dying or acqua._dimostrativa:
		return false
	var d := lei._distanza_da(g.global_position, acqua._punto)
	if d > acqua.portata_mano:
		return false
	if _t > 0.15 and d < TOCCA:
		return true
	if _t > GRAZIA and Vector2(g.velocity.x, g.velocity.z).length() > PASSO_V:
		_in_moto += get_physics_process_delta_time()
	else:
		_in_moto = 0.0
	if _in_moto >= PASSO_PER:
		return true
	return _t > GRAZIA and SensoDiLei.udito() > RUMORE_BASTA \
			and lei._distanza_da(SensoDiLei.dove(), acqua._punto) <= acqua.portata_mano + 0.3


# --- I momenti ------------------------------------------------------------------------------------------------------

func _su_fase(f: AcquaDiLei.Fase) -> void:
	_t = 0.0
	match f:
		AcquaDiLei.Fase.ARRIVA:
			_coda.clear()
			acqua.tempo_su = _tempo_su
			if gesto in [&"", &"cerca", &"sandali"]:
				gesto = &""
				if cerca_a_tentoni:
					gesto = &"sandali" if acqua._dimostrativa and acqua._punto == _marker_sandali else &"cerca"
				# (mentre tasta la presa la decide il rumore, non il tempo)
				acqua.letale = lei.letale and gesto != &"cerca"
		AcquaDiLei.Fase.ESCE:
			if gesto == &"applauso":
				acqua._durata = _anima("pozza_applaude")
				Audio.suona(&"applauso_bagnato", acqua._punto.global_position, 2.0)
			elif gesto == &"offre":
				acqua._durata = _anima("pozza_offre_chiude", 0.0, true)
				_metti_cerotto()
		AcquaDiLei.Fase.SU:
			match gesto:
				&"sandali":
					acqua.tempo_su = _anima_dopo("pozza_sandali") + 0.05
				&"cerca":
					acqua.tempo_su = CERCA + 0.05
					_palpate = 0
					_in_moto = 0.0
					_anima_dopo("pozza_tasta")
				&"offre":
					_chiusa = false
					acqua.tempo_su = 1.0e6
					_anima_dopo("pozza_offre", 0.1)
				&"applauso":
					_via()
		AcquaDiLei.Fase.CALMA, AcquaDiLei.Fase.LONTANA:
			if gesto != &"" and f == AcquaDiLei.Fase.CALMA:
				acqua.tempo_su = _tempo_su
				acqua.avviso = _avviso
				acqua.letale = lei.letale
				gesto = &""
			_da_riposo = 0.0


## Il gesto è finito sott'acqua: lei sparisce lì (senza la discesa di sempre, che riparte dalla mano sul grigliato).
func _via() -> void:
	acqua._lei.visible = false
	acqua._luce.visible = false
	acqua._luce.light_energy = 0.0
	if _cerotto:
		_cerotto.queue_free()
		_cerotto = null
	acqua._respinta = false
	acqua.tornata_sotto.emit()
	acqua._cambia(AcquaDiLei.Fase.CALMA)


func _physics_process(delta: float) -> void:
	if acqua == null or not is_instance_valid(acqua):
		return
	_t += delta
	if pianola:
		_suona()
	_ascolta(delta)
	if acqua.fase != AcquaDiLei.Fase.SU:
		return
	match gesto:
		&"cerca":
			for k in [0.55, 1.02, 1.75, 2.20]:
				if _t >= float(k) and _palpate <= [0.55, 1.02, 1.75, 2.20].find(k):
					_palpate += 1
					Audio.suona(&"lei_tasta", acqua._punto.global_position, -1.0)
			if _tasta():
				acqua._prendi()
		&"sandali":
			_muovi_sandali()
		&"offre":
			_offre()


## I sandaletti seguono la mano: il primo gira fra 1,5 e 1,9 s, il secondo fra 2,3 e 2,75: punta contro punta.
func _muovi_sandali() -> void:
	for i in 2:
		var k := smoothstep(1.5 + 0.8 * i, 1.9 + 0.85 * i, _t)
		var a := Transform3D(Basis(Vector3.UP, (-1.0 if i == 0 else 1.0) * deg_to_rad(80.0) * k), Vector3.ZERO)
		var p := _posa_sandali[i]
		_sandali[i].transform = Transform3D(p.basis * a.basis, p.origin + Vector3(0, 0.012 * sin(PI * k), 0))


# --- Applaude -------------------------------------------------------------------------------------------------------

func _su_ripristinato() -> void:
	if not applaude or acqua.fase != AcquaDiLei.Fase.LONTANA or not lei._puntabile(lei._giocatore()):
		return
	if _marker_centro == null:
		_marker_centro = Marker3D.new()
		_marker_centro.name = "Centro"
		acqua.add_child(_marker_centro)
	var g := lei._giocatore()
	var q := lei._locale(g.global_position)
	q.y = 0.0
	var verso := q.normalized() if q.length() > 0.1 else Vector3.BACK
	# (le mani escono 42 cm dietro il marker: in mezzo alla pozza centrale, rosa, voltate verso di te)
	_marker_centro.global_transform = enigma.global_transform * Transform3D(Basis.looking_at(-verso, Vector3.UP), verso * 0.42)
	acqua.lascia()
	acqua.avviso = 2.0
	gesto = &"applauso"
	acqua.letale = false
	if not acqua.chiama(_marker_centro):
		_annulla()


func _annulla() -> void:
	gesto = &""
	acqua.avviso = _avviso
	acqua.letale = lei.letale


# --- Tende la mano --------------------------------------------------------------------------------------------------

## Risolto (LeiPozze): la mano accanto alla porta stagna. Ritorna falso se adesso non può (allora lei se ne va e basta).
func offri() -> bool:
	if not tende_mano or not acqua.abilitata:
		return false
	var t := enigma.get_node_or_null(^"Pozza_1_0") as WaterTank
	if t == null or not lei._piena(t):
		return false
	_marker_porta = lei.uscite_di(t)[0]
	acqua.lascia()
	acqua.avviso = 2.2
	gesto = &"offre"
	acqua.letale = false
	if not acqua.chiama(_marker_porta):
		_annulla()
		return false
	return true


func _offre() -> void:
	var g := lei._giocatore()
	if g == null:
		return
	var d := lei._distanza_da(g.global_position, _marker_porta)
	var via := lei._locale(g.global_position).z < -enigma.passo * 2.5 - 1.25
	if _chiusa:
		if _t >= _fine_offre:
			_via()
		return
	var corre := Vector2(g.velocity.x, g.velocity.z).length() > 4.2
	if (d < 0.95 and Vector2(g.velocity.x, g.velocity.z).length() > 0.3) or via or _t > 45.0:
		_chiusa = true
		if corre:
			_fine_offre = _t + _anima("pozza_offre_scatto", 0.05)
			Audio.suona(&"atterraggio_acqua", _marker_porta.global_position, 0.0, 1.4)
			SensoDiLei.rumore(_marker_porta.global_position, 0.7, &"porta", 1.0)
		else:
			_fine_offre = _t + _anima("pozza_offre_chiude", 0.12)
		if _cerotto and corre:
			_cerotto.queue_free()
			_cerotto = null


var _fine_offre := 0.0


## Il cerotto nel palmo, attaccato all'osso della mano.
func _metti_cerotto() -> void:
	var sk := acqua._scheletro()
	if sk == null or sk.find_bone("mano.R") < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.name = "CerottoNelPalmo"
	sk.add_child(ba)
	ba.bone_name = "mano.R"
	var c := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.011
	cm.height = 0.075
	c.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.78, 0.52, 0.38)
	m.roughness = 0.8
	c.material_override = m
	c.transform = Transform3D(Basis(Vector3.BACK, 0.5).scaled(Vector3(1.0, 1.0, 0.14)), Vector3(0.0, 0.120, -0.0385))   # (la pelle del palmo è a z -0,0355)
	ba.add_child(c)
	_cerotto = ba
