class_name ContaLei
extends Node3D
## Lei conta (jilly-mente e tecnici, il deposito dei premi). Nascondino coi ripari: affiora fino alle spalle, si copre
## l'occhio con le mani e conta cantando. Finché conta è buio, e dalle dita le esce il rosa a strisce: vai da un riparo
## all'altro. Poi tace e ascolta l'acqua che si muove. Poi scopre l'occhio e cerca col faro (LuceOcchio): chi è in ombra non
## c'è. E impara: guarda per primo il posto dove ti eri nascosto la volta prima. Se ci sei ancora, resta lì davanti,
## piega la testa e fa cucù; la terza volta quel riparo te lo porta via.
## La prima volta che ti scopre fa finta di niente: guarda dall'altra parte, si ricopre, ricomincia. La seconda sale con
## l'avviso intero, e a tiro ti prende.
##
##   var c := ContaLei.crea(acqua, uscita, ripari)   # acqua: AcquaDiLei; uscita: un suo punto; ripari: i nodi dietro cui stare
##   c.comincia()                                    # c.smetti() quando il giocatore è arrivato
##   segnali: nota(i, quante), ascolta, cerca, cucu(riparo), scoperto(volte), riparo_tolto(riparo), finita
## Un riparo è un Node3D: il centro a terra; se ha il meta &"misure" (Vector3) si usa per capire se ci sei dietro. Se è un
## corpo che si può spostare lo sposta lei; altrimenti ascoltate riparo_tolto.

signal nota(i: int, quante: int)
signal ascolta
signal cerca
signal cucu(riparo: Node3D)
signal scoperto(volte: int)
signal riparo_tolto(riparo: Node3D)
signal finita

enum Fase { FERMA, AFFIORA, CONTA, ASCOLTA, CERCA, FINTA, SOTTO, ADDOSSO, FINITA }
## Note e secondi di ogni giro: mai meno dell'ultimo.
const GIRI := [[10, 12.0], [8, 8.0], [6, 5.0]]
const NOTE := ["a", "b", "c", "d", "e", "f", "g", "h", "i", "l"]
const ASCOLTO := 1.3
const CERCA_MAX := 9.0
## Da qui un rumore la fa voltare anche mentre cerca (un argano, non un passo).
const RUMORE_FORTE := 0.7
const _RICORDI := preload("res://scripts/game/stato_lei.gd")

var acqua: AcquaDiLei
var uscita: Node3D
var ripari: Array[Node3D] = []
## Dove guarda quando affiora (INF: verso di te). Il petto non si gira più: solo la luce.
var davanti := Vector3.INF
## Dopo quante volte di fila nello stesso riparo te lo porta via. L'ultimo riparo non lo toglie mai.
var porta_via_dopo := 3
## Note e secondi di ogni giro ([constant GIRI] se la stanza non ne vuole altri).
var giri := GIRI
var fase := Fase.FERMA
var giro := 0
var volte := 0
var faro: LuceOcchio
## Riparo -> quante volte di fila ti ci ha immaginato.
var sospetti := {}

var _t := 0.0
var _nota := 0
var _sentito := Vector3.INF
var _mete: Array = []            # [punto, sosta, riparo o null]
var _meta := 0
var _angolo := 0.0
var _sosta := 0.0
var _cucu_fatto := false
var _ultimo_riparo: Node3D


static func crea(a: AcquaDiLei, u: Node3D, r: Array[Node3D]) -> ContaLei:
	var c := ContaLei.new()
	c.name = "ContaLei"
	c.acqua = a
	c.uscita = u
	c.ripari = r
	a.add_child(c)
	return c


func comincia() -> void:
	if fase in [Fase.FERMA, Fase.FINITA]:
		giro = 0
		_vai(Fase.AFFIORA)


func smetti() -> void:
	if fase in [Fase.FERMA, Fase.FINITA]:
		return
	if faro and is_instance_valid(faro):
		faro.spegni(0.2)
	if is_instance_valid(AcquaDiLei._lei) and AcquaDiLei._lei.vivo:
		AcquaDiLei._lei.vivo.lascia(&"luce")
	acqua.immergi()
	_vai(Fase.FINITA)
	finita.emit()


## Adesso è buio: si può andare.
func conta_adesso() -> bool:
	return fase == Fase.CONTA


## Lei è di tutte le acque: se un'altra zona se la porta via (e la libera), si ricomincia da quando affiora.
func _c_e() -> bool:
	return is_instance_valid(AcquaDiLei._lei) and (is_instance_valid(faro) or fase in [Fase.SOTTO, Fase.ADDOSSO])


func _vai(f: Fase) -> void:
	fase = f
	_t = 0.0


func _physics_process(delta: float) -> void:
	var p := GameState.player
	if fase in [Fase.FERMA, Fase.FINITA] or p == null or not is_instance_valid(p) or GameState.is_dying:
		return
	if fase != Fase.AFFIORA and not _c_e():
		_vai(Fase.AFFIORA)
		return
	_t += delta
	match fase:
		Fase.AFFIORA:
			if acqua.fase == AcquaDiLei.Fase.LONTANA:
				acqua.affiora(uscita, davanti if davanti.is_finite() else p.global_position)
			elif acqua.fase == AcquaDiLei.Fase.AFFIORA and _t >= 2.2:
				_comincia_a_contare()
		Fase.CONTA:
			var g: Array = giri[mini(giro, giri.size() - 1)]
			var ogni: float = g[1] / g[0]
			if _nota < int(g[0]) and _t >= _nota * ogni:
				_canta(_nota, int(g[0]))
				_nota += 1
			if _t >= g[1]:
				_vai(Fase.ASCOLTA)
				_sentito = Vector3.INF
				ascolta.emit()
		Fase.ASCOLTA:
			# (tace, e ascolta l'acqua che si muove)
			var s := SensoDiLei.sentito_da(uscita.global_position, Callable(), true)
			if float(s.valore) >= SensoDiLei.SI_VOLTA:
				_sentito = s.dove
			if _t >= ASCOLTO:
				_comincia_a_cercare(p)
		Fase.CERCA:
			_cerca(delta, p)
		Fase.FINTA:
			# fa finta di niente: guarda dall'altra parte, si ricopre, ricomincia lo stesso giro
			_angolo += delta * 1.1
			faro.mira = _mira()
			if _t > 1.6:
				_comincia_a_contare()
		Fase.SOTTO:
			if acqua.fase == AcquaDiLei.Fase.LONTANA:
				_vai(Fase.ADDOSSO)
				if not acqua.chiama(uscita):
					_vai(Fase.AFFIORA)
		Fase.ADDOSSO:
			if _t > 0.5 and acqua.fase == AcquaDiLei.Fase.LONTANA:
				_vai(Fase.AFFIORA)


# --- Conta ---------------------------------------------------------------------------------------------------------------

func _comincia_a_contare() -> void:
	var lei := AcquaDiLei._lei
	lei.bambola = 0.0
	lei.gesto(&"si_copre", &"coperta", 0.2)
	# (le mani si accendono da dentro: nel buio si deve capire che è lei, e che non guarda)
	if lei.vivo:
		lei.vivo.mette(&"luce", 1.0, 0.8)
	if faro and is_instance_valid(faro):
		faro.riconosce = false
		faro.velo = 0.35
	else:
		_metti_il_faro()
		faro.riconosce = false
		faro.velo = 0.35
		faro.accendi(uscita.global_position + lei.global_basis.z * 8.0, 0.6)
	_nota = 0
	_vai(Fase.CONTA)


func _metti_il_faro() -> void:
	faro = LuceOcchio.new()
	AcquaDiLei._lei.add_child(faro)
	faro.trovato.connect(_su_trovato)


func _canta(i: int, quante: int) -> void:
	# (l'ultima è quella che le hai insegnato tu nello show: se no resta mezzo tono sopra)
	var n: String = NOTE[NOTE.size() - quante + i]
	if i == quante - 1:
		n = "l_giusta" if Regista.visto(&"ultima_nota") else "l"
	Audio.suona(StringName("lei_conta_" + n), uscita.global_position + Vector3.UP * 0.5)
	Audio.suona(&"gomma_tocca", uscita.global_position, -8.0, 0.7)
	nota.emit(i, quante)


# --- Cerca ---------------------------------------------------------------------------------------------------------------

## Il riparo dietro cui sta [param q] visto da lei, o null.
func riparo_di(q: Vector3) -> Node3D:
	var meglio: Node3D = null
	var dm := 2.2
	for r in ripari:
		if not is_instance_valid(r):
			continue
		var m: Vector3 = r.get_meta(&"misure", Vector3.ONE)
		var d := AcquaDiLei._in_pianta(r.global_position, q) - maxf(m.x, m.z) * 0.5
		if d < dm:
			dm = d
			meglio = r
	return meglio


func _comincia_a_cercare(p: Player) -> void:
	var lei := AcquaDiLei._lei
	lei.gesto(&"cucu", &"affacciata", 0.15)
	if lei.vivo:
		lei.vivo.lascia(&"luce")
	lei.bambola = 1.0
	_mete.clear()
	# 1. il rumore; 2. dove ti eri nascosto la volta prima; 3. gli altri, dai più usati, mai più di quattro
	if _sentito.is_finite():
		_mete.append([_sentito, 0.9, null])
	var in_ordine := ripari.filter(func(r: Node3D) -> bool: return is_instance_valid(r) and r != _ultimo_riparo)
	in_ordine.sort_custom(func(x: Node3D, y: Node3D) -> bool:
		return int(_RICORDI.nascondigli.get(StringName(x.name), 0)) > int(_RICORDI.nascondigli.get(StringName(y.name), 0)))
	if _ultimo_riparo and is_instance_valid(_ultimo_riparo):
		_mete.append([_ultimo_riparo.global_position, 1.0, _ultimo_riparo])
	for r: Node3D in in_ordine.slice(0, 2 if giro == 0 else 3):
		_mete.append([r.global_position, 0.6, r])
	_meta = 0
	_sosta = 0.0
	_cucu_fatto = false
	_angolo = atan2(lei.global_basis.z.x, lei.global_basis.z.z)
	_vai(Fase.CERCA)
	cerca.emit()
	# (dove ti sei nascosto adesso lo impara: sarà il primo posto della prossima volta)
	var qui := riparo_di(p.global_position)
	if qui:
		sospetti[qui] = int(sospetti.get(qui, 0)) + 1 if qui == _ultimo_riparo else 1
		_RICORDI.nascosto_in(StringName(qui.name))
	_adesso = qui


var _adesso: Node3D


func _mira() -> Vector3:
	var o := uscita.global_position
	return Vector3(o.x + sin(_angolo) * 8.0, uscita.global_position.y + 0.3, o.z + cos(_angolo) * 8.0)


func _cerca(delta: float, p: Player) -> void:
	# (le mani si aprono a 1,45 s: da lì la luce è intera, e vale)
	faro.velo = move_toward(faro.velo, 1.0 if _t > 1.3 else 0.35, delta * 4.0)
	faro.riconosce = _t > 1.9
	faro.lanterna_scoperta = SensoDiLei.segno(&"luce") > 0.2
	faro.mira = _mira()
	if _t < 1.3 or faro.visto:
		return
	# (un rumore mentre cerca: si volta subito lì)
	var s := SensoDiLei.sentito_da(uscita.global_position, Callable(), true)
	if float(s.valore) >= RUMORE_FORTE and (_meta >= _mete.size() or AcquaDiLei._in_pianta(_mete[_meta][0], s.dove) > 1.0):
		_mete.insert(_meta, [s.dove, 0.9, null])
		_sosta = 0.0
	if _meta >= _mete.size() or _t > CERCA_MAX + (2.5 if _cucu_fatto else 0.0):
		_giro_finito()
		return
	var m: Array = _mete[_meta]
	var o := uscita.global_position
	var voluto := atan2((m[0] as Vector3).x - o.x, (m[0] as Vector3).z - o.z)
	var d := wrapf(voluto - _angolo, -PI, PI)
	if absf(d) > 0.02:
		_angolo += signf(d) * minf(absf(d), deg_to_rad(48.0) * clampf(absf(d) / 0.3, 0.15, 1.0) * delta)
		return
	_sosta += delta
	var r: Node3D = m[2]
	# ci sei ancora, dietro quello di prima: lo sa. Piega la testa e fa cucù
	if r != null and r == _ultimo_riparo and r == riparo_di(p.global_position) and not _cucu_fatto and _sosta > 0.5:
		_cucu_fatto = true
		m[1] = 3.0
		AcquaDiLei._lei.pausa.inclinata = 1.0
		AcquaDiLei._lei.pausa.adesso()
		if int(sospetti.get(r, 0)) >= porta_via_dopo and ripari.size() > 1:
			_porta_via(r, p)
		else:
			Audio.suona(&"lei_cucu", faro.global_position)
			cucu.emit(r)
	if _sosta >= float(m[1]):
		_sosta = 0.0
		_meta += 1


func _giro_finito() -> void:
	_ultimo_riparo = _adesso
	giro += 1
	_comincia_a_contare()


func _su_trovato() -> void:
	if fase != Fase.CERCA:
		return
	volte += 1
	_RICORDI.sfidata()
	scoperto.emit(volte)
	if volte == 1:
		_vai(Fase.FINTA)
		faro.riconosce = false
		faro._lascia()
		AcquaDiLei._lei.pausa.inclinata = 0.0
		AcquaDiLei._lei.pausa.adesso()
	else:
		Audio.suona(&"lei_tre_note", faro.global_position)
		faro.spegni(0.3)
		faro = null
		acqua.immergi()
		_vai(Fase.SOTTO)


## Il riparo te lo porta via: un'onda, due metri più in là. Se non si può spostare lo dice a chi ha fatto la stanza.
func _porta_via(r: Node3D, p: Player) -> void:
	sospetti.erase(r)
	var o := uscita.global_position
	var lei := AcquaDiLei._lei
	var segni := lei.gesto(&"manata", &"affacciata")
	get_tree().create_timer(float(segni.get("colpo", 0.46)), false).timeout.connect(func() -> void:
		if not is_instance_valid(r) or not is_instance_valid(p) or not is_inside_tree():
			return
		Audio.suona(&"lei_manata", o)
		riparo_tolto.emit(r)
		if r is CollisionObject3D and not r.has_meta(&"fisso"):
			var via := ((r.global_position - o) * Vector3(1, 0, 1)).normalized()
			var lato := via.cross(Vector3.UP)
			if lato.dot(p.global_position - r.global_position) > 0.0:
				lato = -lato
			var tw := r.create_tween()
			tw.tween_property(r, ^"global_position", r.global_position + lato * 2.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC))


func _exit_tree() -> void:
	if faro and is_instance_valid(faro):
		faro.queue_free()
