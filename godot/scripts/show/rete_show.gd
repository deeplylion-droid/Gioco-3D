class_name ReteShow
extends RefCounted
## La vasca dello show: la rete dell'acqua, la regola della sigla e dove sta lei, senza nodi né grafica (la prova
## tests/show/test_rete_show.gd la percorre tutta in un paio di secondi). VascaShow la muove a ogni passo di fisica e la
## traduce in luce, corpo e gommoni.
## La regola in una riga: la canzone la porta dove l'acqua arriva. Finché suona, lei è là; finita, torna a prenderti.
## Coordinate locali della zona: origine al centro dell'isola, y 0 = bordo, +Z verso la tribuna, −Z verso il palco.

signal fase_cambiata(fase: Fase)
## La sigla parte da una cassa ("A", "B", "C") o finisce ("").
signal musica_cambiata(cassa: String)
## Un gommone cambia stato (Canotto).
signal canotto_cambiato(i: int, stato: Canotto)
signal grata_mossa(aperta: bool)
signal colpo_alla_grata(n: int)
## Lei ha preso di mira il giocatore: la zona chiama AcquaDiLei da qui.
signal attacca(punto: Vector3)
signal attacco_annullato
signal preso

enum Fase {
	CULLA,       ## in vasca, col gommone in braccio
	SENTE,       ## la sigla è partita: si ferma, la campana batte due volte
	RIORDINA,    ## rimette il gommone all'ormeggio
	VA,          ## va verso la cassa per la strada d'acqua
	ASCOLTA,     ## sotto la cassa, finché suona
	SBARRE,      ## la grata è chiusa in mezzo: ascolta da lì
	INTERDETTA,  ## la musica è finita: mezzo secondo di silenzio
	CHIUSA,      ## finita la musica, ma è chiusa nel bacino B: batte le sbarre
	TORNA,       ## torna in vasca, veloce
	ATTACCO,     ## l'avviso e la presa (li fa AcquaDiLei)
	SCENA,       ## una scena scritta la porta in giro (vai_a)
}
## ORMEGGIO: legato al suo posto, ci si salta. BRACCIO: ce l'ha lei. DERIVA: slegato in un angolo (il 3 finché lei non se lo
## prende: prima dell'argano oltre l'isola non si va).
enum Canotto { ORMEGGIO, BRACCIO, SCOPPIATO, DERIVA }
## Dove sta il giocatore, per lei.
enum Posto { SALVO, GOMMONE, ACQUA }

const DURATA_SIGLA := 17.5
const SENTE_T := 0.8
const RIORDINA_T := 3.0
const SBARRE_T := 4.0
const INTERDETTA_T := 0.5
const GRATA_REGGE := 12.0
const GRATA_COLPI := 24
const VEL := 4.5
const VEL_CANALE := 3.6
const VEL_RITORNO := 7.0
const VEL_RITORNO_CANALE := 5.5
const AVVISO := 3.5
const PRESA := 3.2
const RESPINTA_PAUSA := 6.0

const ISOLA_R := 2.0
const CANOTTO_R := 1.47
const PELO := -0.40
## Quanto sta dietro al gommone che ha in braccio (dal centro della gomma al suo).
const DIETRO := 2.05
## Gli ormeggi dei quattro gommoni (indice 1-4) e dove li tiene in braccio.
const ORMEGGI: Array[Vector3] = [Vector3.ZERO, Vector3(-1.0, PELO, 9.8), Vector3(1.0, PELO, 5.1),
		Vector3(1.0, PELO, -5.1), Vector3(3.0, PELO, -9.8)]
const BRACCIO: Array[Vector3] = [Vector3.ZERO, Vector3(-6.6, PELO, 4.6), Vector3(6.4, PELO, 3.4),
		Vector3(7.3, PELO, -4.6), Vector3(7.3, PELO, -4.6)]
const CASSE := {"A": Vector3(-16.0, 2.0, 9.8), "B": Vector3(-10.0, 2.0, -2.6), "C": Vector3(6.2, 2.0, -12.3)}
const DISCO := Vector3(-9.0, 1.2, -9.8)

## Punti della strada d'acqua (la luce sta 0,6 m sotto il pelo; più giù dove passa sotto il proscenio).
const NODI := {
	"scena": Vector3(-2.6, -1.0, 7.0), "so": Vector3(-6.6, -1.0, 8.4), "s": Vector3(0.0, -1.0, 7.4), "se": Vector3(6.4, -1.0, 7.0),
	"o": Vector3(-6.2, -1.0, 0.0), "e": Vector3(6.4, -1.0, 0.0),
	"no": Vector3(-6.2, -1.0, -6.0), "n": Vector3(0.0, -1.0, -8.0), "ne": Vector3(6.4, -1.0, -7.0),
	"bocca_a": Vector3(-7.0, -1.0, 12.4), "canale_1": Vector3(-7.0, -1.0, 14.6), "canale_2": Vector3(-13.0, -1.0, 14.6),
	"A": Vector3(-13.0, -1.0, 10.2),
	"sbarre": Vector3(-8.1, -1.0, -6.0), "dentro_b": Vector3(-10.3, -1.0, -6.0), "B": Vector3(-12.6, -1.0, -5.6),
	"proscenio": Vector3(0.0, -2.6, -12.2), "sotto": Vector3(0.0, -2.6, -14.4), "pozzo": Vector3(1.0, -1.0, -15.9),
	"C": Vector3(7.4, -1.0, -11.0),
}
## Gli archi; il terzo valore dice se è un canale (più lento), il quarto se in mezzo c'è la grata.
const ARCHI := [
	["so", "s"], ["so", "scena"], ["scena", "s"], ["s", "se"], ["so", "o"], ["se", "e"], ["o", "no"], ["e", "ne"], ["no", "n"], ["n", "ne"], ["so", "bocca_a"],
	["bocca_a", "canale_1"], ["canale_1", "canale_2", true], ["canale_2", "A", true],
	["no", "sbarre"], ["sbarre", "dentro_b", true, true], ["dentro_b", "B", true],
	["n", "proscenio"], ["proscenio", "sotto", true], ["sotto", "pozzo", true], ["ne", "C"],
]
## Dove finisce la strada per ogni cassa.
const NEL_CANALE := ["canale_1", "canale_2", "A", "dentro_b", "B", "sotto", "pozzo"]

var fase := Fase.SCENA
var pos := Vector3(-6.6, -1.0, 4.6)
## La direzione di marcia (per il corpo e la scia).
var verso := Vector3.FORWARD
var velocita := 0.0
var cassa := ""
var musica_t := 0.0
var grata_aperta := false
## Piegata dai colpi: resta aperta per sempre.
var grata_piegata := false
var canotti: Array[Canotto] = [Canotto.ORMEGGIO, Canotto.ORMEGGIO, Canotto.ORMEGGIO, Canotto.ORMEGGIO, Canotto.ORMEGGIO]
## Il gommone che si riprende quando torna (0: nessuno).
var suo := 1
var casse_vive := {"A": true, "B": true, "C": true}
var sipario_aperto := false
var spina := false
var preso_ora := false
## In una scena: il gommone che ha in braccio la segue (se no resta dov'è).
var scena_porta := false
## Dove sta il giocatore (lo dice la zona a ogni passo).
var posto := Posto.SALVO
var giocatore := Vector3(0, 0, 14)

var _t := 0.0
var _strada: Array = []        ## [[punto, canale, grata], ...]
var _meta := ""
var _attacco_t := 0.0
var _pausa := 0.0
var _colpi := 0
var _riordina_da := Vector3.ZERO
var _vicina := false


## Un passo del tempo.
func passo(dt: float) -> void:
	_t += dt
	_pausa = maxf(_pausa - dt, 0.0)
	velocita = 0.0
	if cassa != "":
		musica_t -= dt
		if musica_t <= 0.0:
			_ferma_musica()
	match fase:
		Fase.CULLA:
			if posto != Posto.SALVO and _pausa <= 0.0:
				_attacca()
			elif suo > 0 and canotti[suo] == Canotto.BRACCIO:
				# col gommone in braccio scivola piano al suo posto, lontano da ogni salto
				_metti(_fuori_dall_isola(pos.move_toward(_accanto(BRACCIO[suo]), 2.0 * dt)), dt)
		Fase.SENTE:
			if _t >= SENTE_T:
				# quello che ha in braccio lo rimette a posto solo se alla canzone ci può arrivare: con la grata chiusa in mezzo
				# se lo porta dietro
				if _in_braccio() > 0 and not _ferma_alle_sbarre():
					_riordina()
				else:
					_cambia(Fase.VA)
					_parti(cassa)
		Fase.RIORDINA:
			var i := _in_braccio()
			if i > 0:
				# lo porta fino all'ormeggio: lei gli sta accanto, dalla parte opposta al giocatore che aspetta
				var a := _accanto(ORMEGGI[i])
				_vicina = _avanza_verso(dt, a, maxf(_pianta(_riordina_da, a) * 1.4 / (RIORDINA_T - 0.5), 1.5), 0.15)
			if _t >= RIORDINA_T and (_vicina or _t >= RIORDINA_T * 2.0):
				if i > 0:
					_canotto(i, Canotto.ORMEGGIO)
				if cassa != "":
					_cambia(Fase.VA)
					_parti(cassa)
				else:
					_cambia(Fase.TORNA)
					_verso_casa()
		Fase.VA:
			if _avanza(dt, VEL, VEL_CANALE):
				_cambia(Fase.SBARRE if _meta == "sbarre" else Fase.ASCOLTA)
				# alla cassa C, sul bordo del palco, si prende l'ultimo gommone per ballare: di lì non si passa più
				if _meta == "C" and canotti[4] == Canotto.ORMEGGIO and _pianta(giocatore, ORMEGGI[4]) > CANOTTO_R + 0.3:
					# (e se lo tiene: da adesso è quello il suo; il giro resta sempre chiuso da un gommone)
					suo = 4
					_canotto(4, Canotto.BRACCIO)
		Fase.ASCOLTA:
			pass
		Fase.SBARRE:
			if grata_aperta and cassa == "B":
				if _in_braccio() > 0:
					_riordina()
				else:
					_cambia(Fase.VA)
					_parti("B")
			elif _t >= SBARRE_T:
				_cambia(Fase.TORNA)
				_verso_casa()
		Fase.INTERDETTA:
			if _t >= INTERDETTA_T:
				if _chiusa_dentro():
					_colpi = 0
					_cambia(Fase.CHIUSA)
				else:
					_cambia(Fase.TORNA)
					_verso_casa()
		Fase.CHIUSA:
			var n := mini(int(_t / GRATA_REGGE * GRATA_COLPI), GRATA_COLPI)
			if n > _colpi:
				_colpi = n
				colpo_alla_grata.emit(n)
			if grata_aperta or _t >= GRATA_REGGE:
				if not grata_aperta:
					grata_piegata = true
					grata_aperta = true
					grata_mossa.emit(true)
				_cambia(Fase.TORNA)
				_verso_casa()
		Fase.TORNA:
			# chi è allo scoperto lo punta appena è in vasca, senza passare da casa
			if posto != Posto.SALVO and in_vasca() and _pausa <= 0.0:
				if _avanza_verso(dt, _punto_attacco(), VEL_RITORNO):
					_attacca()
			elif _strada.is_empty() and _chiusa_dentro():
				_colpi = 0
				_cambia(Fase.CHIUSA)
			elif _strada.is_empty():
				_verso_casa()
				if _strada.is_empty():
					_a_casa()
			elif _avanza(dt, VEL_RITORNO, VEL_RITORNO_CANALE):
				_a_casa()
		Fase.ATTACCO:
			_attacco_t += dt
			if _attacco_t >= AVVISO + PRESA:
				if posto != Posto.SALVO:
					_prendi()
				else:
					fine_attacco(false)
		Fase.SCENA:
			if not _strada.is_empty():
				_avanza(dt, _vel_scena, _vel_scena)


# --- Quello che fa il giocatore --------------------------------------------------------------------------------------

## Il getto preme il pulsante di una cassa. Vero se la sigla parte.
func suona(quale: String) -> bool:
	if spina or not casse_vive.get(quale, false) or fase == Fase.SCENA or cassa != "":
		return false
	cassa = quale
	musica_t = DURATA_SIGLA
	musica_cambiata.emit(cassa)
	match fase:
		Fase.ATTACCO:
			# già fuori dall'acqua non sente più niente: solo durante l'avviso
			if _attacco_t < AVVISO:
				attacco_annullato.emit()
				_cambia(Fase.SENTE)
		Fase.CHIUSA:
			_cambia(Fase.SENTE)
		Fase.INTERDETTA, Fase.TORNA, Fase.CULLA, Fase.SBARRE:
			_cambia(Fase.SENTE)
	return true


## Il getto colpisce il disco a strisce: la grata si muove.
func colpisci_disco() -> bool:
	if grata_piegata:
		return false
	grata_aperta = not grata_aperta
	grata_mossa.emit(grata_aperta)
	# se la grata si apre mentre lei va a sbatterci (o ci sta ascoltando) la strada riparte da qui
	if grata_aperta and fase == Fase.VA and _meta == "sbarre":
		if _in_braccio() > 0:
			_riordina()
		else:
			_parti("B")
	elif not grata_aperta and fase == Fase.VA and _meta == "B" and not _oltre_la_grata():
		_parti("B")
	elif not grata_aperta and fase == Fase.VA and _oltre_la_grata():
		# (chiamata da un'altra cassa mentre usciva: resta dentro ad ascoltare)
		_strada.clear()
		_meta = "dentro"
		_cambia(Fase.ASCOLTA)
	elif not grata_aperta and fase == Fase.TORNA and _oltre_la_grata():
		_strada.clear()
		_cambia(Fase.CHIUSA)
		_colpi = 0
	return true


## L'argano dell'isola: il sipario si apre e comincia la scena della canzone rubata (la muove la zona con vai_a e la chiude
## con fine_argano).
func gira_argano() -> bool:
	if sipario_aperto or fase == Fase.SCENA:
		return false
	sipario_aperto = true
	cassa = ""
	musica_t = 0.0
	casse_vive["A"] = false
	var i := _in_braccio()
	if i > 0:
		_canotto(i, Canotto.ORMEGGIO)
	_cambia(Fase.SCENA)
	return true


## Fine della scena dell'argano: il gommone 2 non c'è più, lei va a prendersi il 3.
func fine_argano() -> void:
	scena_porta = false
	_canotto(2, Canotto.SCOPPIATO)
	_canotto(4, Canotto.ORMEGGIO)
	suo = 3
	# va a prendersi il 3 per la sua strada (non compare mai dove non è arrivata)
	_cambia(Fase.TORNA)
	_verso_casa()


## Il giocatore tocca l'ultimo gommone col sipario aperto: tutto si spegne, una volta sola.
func tocca_ultimo() -> bool:
	if spina or not sipario_aperto:
		return false
	spina = true
	if cassa != "":
		_ferma_musica()
	return true


## Chi dall'ultimo gommone torna indietro sull'isola ritrova la luce e le casse: niente vicoli ciechi.
func riaccendi() -> void:
	spina = false


## La zona comincia una scena scritta: lei la segue con [method vai_a].
func comincia_scena() -> void:
	if fase == Fase.ATTACCO:
		attacco_annullato.emit()
	_strada.clear()
	_cambia(Fase.SCENA)


## Fine di una scena: lei torna a cullare il suo gommone (o a girare, se non ne ha più).
func fine_scena() -> void:
	scena_porta = false
	_strada.clear()
	_cambia(Fase.TORNA)
	_verso_casa()


## Nella scena: la strada d'acqua fino a un nodo di [constant NODI] (mai attraverso un muro o la grata chiusa).
func vai_a(nodo: String, vel := VEL) -> bool:
	_vel_scena = vel
	return _parti(nodo)


func arrivata() -> bool:
	return _strada.is_empty()


## AcquaDiLei ha finito (respinta, o non ha preso nessuno).
func fine_attacco(respinta: bool) -> void:
	if fase != Fase.ATTACCO:
		return
	_pausa = RESPINTA_PAUSA if respinta else 1.0
	if cassa != "":
		_cambia(Fase.SENTE)
	else:
		_cambia(Fase.TORNA)
		_verso_casa()


## La strada d'acqua aperta più corta da dove sta lei a [param nodo]: [[punto, canale], ...]. Con la grata chiusa in mezzo
## finisce alle sbarre. Vuota se non c'è.
func strada(nodo: String) -> Array:
	var s := _cerca(nodo)
	if s.is_empty() and nodo == "B":
		s = _cerca("sbarre")
	return s


## Vero se il punto [param p] sta nell'acqua della rete e non oltre la grata chiusa rispetto alla vasca.
static func in_acqua(p: Vector3) -> bool:
	if p.y > PELO - 0.05 or p.y < -5.95:
		return false
	var v := Vector2(p.x, p.z)
	if absf(p.x) <= 9.0 and absf(p.z) <= 13.0:
		return v.length() >= ISOLA_R
	for r in [Rect2(-15.2, 13.0, 10.4, 3.2), Rect2(-15.2, 8.0, 4.6, 5.1), Rect2(-10.6, -7.3, 1.7, 2.6), Rect2(-15.2, -8.4, 4.7, 4.8),
			Rect2(-3.0, -15.1, 6.0, 2.2), Rect2(-3.0, -17.6, 6.0, 2.6)]:
		if (r as Rect2).has_point(v):
			return true
	return false


func in_vasca() -> bool:
	return absf(pos.x) <= 9.0 and absf(pos.z) <= 13.0


# --- Checkpoint --------------------------------------------------------------------------------------------------------

func stato() -> Dictionary:
	return {"fase": fase, "pos": pos, "cassa": cassa, "musica_t": musica_t, "aperta": grata_aperta, "piegata": grata_piegata,
			"canotti": canotti.duplicate(), "suo": suo, "casse": casse_vive.duplicate(), "sipario": sipario_aperto, "spina": spina,
			"t": _t, "strada": _strada.duplicate(true), "meta": _meta, "attacco": _attacco_t, "pausa": _pausa, "colpi": _colpi,
			"posto": posto, "giocatore": giocatore, "vel_scena": _vel_scena, "riordina": _riordina_da}


func riprendi(d: Dictionary) -> void:
	pos = d["pos"]
	cassa = d["cassa"]
	musica_t = d["musica_t"]
	grata_aperta = d["aperta"]
	grata_piegata = d["piegata"]
	canotti.assign(d["canotti"])
	suo = d["suo"]
	casse_vive = (d["casse"] as Dictionary).duplicate()
	sipario_aperto = d["sipario"]
	spina = d["spina"]
	_strada = (d["strada"] as Array).duplicate(true)
	_meta = d["meta"]
	_attacco_t = d["attacco"]
	_pausa = d["pausa"]
	_colpi = d["colpi"]
	posto = d["posto"]
	giocatore = d["giocatore"]
	_vel_scena = d["vel_scena"]
	_riordina_da = d["riordina"]
	fase = d["fase"]
	_t = d["t"]
	preso_ora = false


## Una ripartenza pulita dal checkpoint (tribuna, bordo, isola, palco): lei a casa, niente musica.
func riparti(da: StringName) -> void:
	cassa = ""
	musica_t = 0.0
	grata_aperta = false
	grata_piegata = false
	spina = false
	preso_ora = false
	_strada.clear()
	scena_porta = false
	posto = Posto.SALVO
	var dopo := da == &"isola" or da == &"palco"
	sipario_aperto = dopo
	casse_vive = {"A": not dopo, "B": true, "C": true}
	canotti.assign([0, 0, Canotto.SCOPPIATO if dopo else 0, Canotto.ORMEGGIO if dopo else Canotto.DERIVA, 0])
	suo = 3 if dopo else 1
	_pausa = 1.0
	if da == &"palco":
		spina = true
		suo = 0
		pos = NODI["pozzo"]
		_cambia(Fase.SCENA)
		return
	canotti[suo] = Canotto.BRACCIO
	pos = _accanto(BRACCIO[suo])
	_cambia(Fase.CULLA)


# --- Interni -------------------------------------------------------------------------------------------------------------

var _vel_scena := VEL


func _cambia(f: Fase) -> void:
	fase = f
	_t = 0.0
	if f == Fase.ATTACCO:
		_attacco_t = 0.0
	fase_cambiata.emit(f)


func _canotto(i: int, s: Canotto) -> void:
	if canotti[i] != s:
		canotti[i] = s
		canotto_cambiato.emit(i, s)


func _in_braccio() -> int:
	for i in range(1, 5):
		if canotti[i] == Canotto.BRACCIO:
			return i
	return 0


func _ferma_musica() -> void:
	cassa = ""
	musica_t = 0.0
	musica_cambiata.emit("")
	if fase in [Fase.SENTE, Fase.RIORDINA, Fase.VA, Fase.ASCOLTA, Fase.SBARRE]:
		_strada.clear()
		if fase == Fase.RIORDINA:
			# finisce quello che stava facendo, poi torna
			return
		_cambia(Fase.INTERDETTA)


func _prendi() -> void:
	if not preso_ora:
		preso_ora = true
		preso.emit()


func _attacca() -> void:
	_strada.clear()
	_cambia(Fase.ATTACCO)
	attacca.emit(_punto_attacco())


## Il punto dell'acqua da cui prende il giocatore: accanto al suo gommone, dalla parte di lei; il lato lontano è salvo.
func _punto_attacco() -> Vector3:
	var g := giocatore
	if posto == Posto.GOMMONE:
		for i in range(1, 5):
			if canotti[i] == Canotto.ORMEGGIO and _pianta(ORMEGGI[i], giocatore) < CANOTTO_R + 0.3:
				g = ORMEGGI[i]
	var via := pos - g
	via.y = 0.0
	via = via.normalized() if via.length() > 0.1 else Vector3.RIGHT
	var q := g + via * (CANOTTO_R + 0.75)
	# mai dentro l'isola né oltre il bordo
	q.x = clampf(q.x, -8.0, 8.0)
	q.z = clampf(q.z, -12.0, 12.0)
	var r := Vector2(q.x, q.z)
	if r.length() < ISOLA_R + 0.9:
		r = (r.normalized() if r.length() > 0.01 else Vector2.RIGHT) * (ISOLA_R + 0.9)
	return Vector3(r.x, -1.0, r.y)


func _verso_casa() -> void:
	_strada = strada(_casa())
	_meta = _casa()


func _casa() -> String:
	return "o" if suo == 1 else ("e" if suo in [2, 3, 4] else "n")


func _a_casa() -> void:
	_strada.clear()
	# (il gommone su cui sta il giocatore non si tocca: di lui si occupa l'attacco)
	if suo > 0 and canotti[suo] in [Canotto.ORMEGGIO, Canotto.DERIVA] and _pianta(ORMEGGI[suo], giocatore) > CANOTTO_R + 0.5:
		_canotto(suo, Canotto.BRACCIO)
	_cambia(Fase.CULLA)


func _ferma_alle_sbarre() -> bool:
	return cassa == "B" and not grata_aperta and not _oltre_la_grata()


func _riordina() -> void:
	_strada.clear()
	_riordina_da = pos
	_vicina = false
	_cambia(Fase.RIORDINA)


func _fuori_dall_isola(q: Vector3) -> Vector3:
	var r := Vector2(q.x, q.z)
	if r.length() < ISOLA_R + 0.7:
		r = (r.normalized() if r.length() > 0.01 else Vector2.RIGHT) * (ISOLA_R + 0.7)
	return Vector3(r.x, q.y, r.y)


## Lei dietro al gommone che tiene (dalla parte del palco), con la gomma fra sé e chi guarda dalla tribuna.
func _accanto(c: Vector3) -> Vector3:
	return Vector3(clampf(c.x, -8.0, 8.0), -1.0, clampf(c.z - DIETRO, -12.2, 12.2))


func _chiusa_dentro() -> bool:
	return not grata_aperta and _oltre_la_grata()


func _oltre_la_grata() -> bool:
	return pos.x < -9.0 and pos.z < 0.0


func _parti(nodo: String) -> bool:
	_strada = strada(nodo)
	_meta = nodo
	if nodo == "B" and not _strada.is_empty() and (_strada[-1][0] as Vector3).is_equal_approx(NODI["sbarre"]):
		_meta = "sbarre"
	elif nodo == "B" and _strada.is_empty() and _pianta(pos, NODI["sbarre"]) < 0.1 and not grata_aperta:
		_meta = "sbarre"
	elif _strada.is_empty() and _oltre_la_grata() and not grata_aperta:
		_meta = "dentro"      # chiusa nel bacino: ascolta da lì
	return not _strada.is_empty()


## Dijkstra dal punto dove sta lei: entra nella rete dal nodo che vede (il segmento resta in acqua), il più conveniente.
func _cerca(nodo: String) -> Array:
	var costo := {}
	var da := {}
	for n in NODI:
		if _vede(pos, NODI[n]):
			costo[n] = pos.distance_to(NODI[n])
			da[n] = ""
	var chiusi := {}
	while true:
		var cur := ""
		for n in costo:
			if not chiusi.has(n) and (cur == "" or costo[n] < costo[cur]):
				cur = n
		if cur == "":
			return []
		if cur == nodo:
			break
		chiusi[cur] = true
		for a in ARCHI:
			if a.size() > 3 and a[3] and not grata_aperta:
				continue
			var altro := ""
			if a[0] == cur:
				altro = a[1]
			elif a[1] == cur:
				altro = a[0]
			if altro == "" or chiusi.has(altro):
				continue
			var c: float = costo[cur] + (NODI[cur] as Vector3).distance_to(NODI[altro])
			if c < costo.get(altro, INF):
				costo[altro] = c
				da[altro] = cur
	var out := []
	var n := nodo
	while n != "":
		var prima: String = da[n]
		out.push_front([NODI[n], n in NEL_CANALE and (prima in NEL_CANALE or prima != "")])
		n = prima
	return out


## Il segmento fra due punti resta nell'acqua e non passa la grata chiusa.
func _vede(a: Vector3, b: Vector3) -> bool:
	var n := maxi(int(a.distance_to(b) / 0.25), 1)
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		if not in_acqua(q):
			return false
	# (dentro la vasca basta non toccare l'isola; fra vasca, bacini e pozzo si passa solo dagli archi)
	return _dove(a) == _dove(b)


## In che acqua sta un punto: 0 la vasca, 1 il canale e il bacino di A, 2 il bacino di B, 3 il pozzo del palco.
static func _dove(p: Vector3) -> int:
	if absf(p.x) <= 9.0 and absf(p.z) <= 13.0:
		return 0
	if p.z < -13.0:
		return 3
	return 2 if p.z < 0.0 else 1


func _avanza(dt: float, v: float, v_canale: float) -> bool:
	var resta := dt
	while resta > 1e-6 and not _strada.is_empty():
		var p: Vector3 = _strada[0][0]
		var vel := v_canale if _strada[0][1] else v
		var d := pos.distance_to(p)
		velocita = vel
		if d > 0.01:
			verso = pos.direction_to(p)
		if d <= vel * resta:
			pos = p
			resta -= d / vel
			_strada.pop_front()
		else:
			pos = pos.move_toward(p, vel * resta)
			resta = 0.0
	return _strada.is_empty()


## Dritta a un punto della vasca girando intorno all'isola. Vero quando ci arriva (entro 1 m).
func _avanza_verso(dt: float, q: Vector3, vel: float, entro := 1.0) -> bool:
	_strada.clear()
	var dir := q - pos
	if dir.length() < entro:
		return true
	var avanti := pos + dir.normalized() * minf(vel * dt, dir.length())
	var r := Vector2(avanti.x, avanti.z)
	if r.length() < ISOLA_R + 0.7:
		# scivola lungo l'isola
		var tang := Vector2(-r.y, r.x).normalized()
		if tang.dot(Vector2(dir.x, dir.z)) < 0.0:
			tang = -tang
		r = (Vector2(pos.x, pos.z) + tang * vel * dt).normalized() * (ISOLA_R + 0.7)
		avanti = Vector3(r.x, avanti.y, r.y)
	_metti(avanti, dt)
	return false


func _metti(q: Vector3, dt: float) -> void:
	var d := q - pos
	if d.length() > 0.001:
		verso = d.normalized()
		velocita = d.length() / maxf(dt, 0.0001)
	pos = q


## Dove sta adesso il gommone [param i] (quello in braccio segue lei).
func posto_canotto(i: int) -> Vector3:
	if canotti[i] == Canotto.DERIVA:
		return BRACCIO[i]
	if canotti[i] != Canotto.BRACCIO:
		return ORMEGGI[i]
	if fase == Fase.SCENA and not scena_porta:
		return BRACCIO[i]       # nelle scene galleggia dove lei l'ha lasciato
	return Vector3(clampf(pos.x, -7.45, 7.45), PELO, clampf(pos.z + DIETRO, -11.45, 11.45))


static func _pianta(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
