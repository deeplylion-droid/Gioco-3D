class_name RapideGioco
extends Node3D
## Le rapide, il tramonto finto (build delle due ore): la zona intera, costruita dal codice in coordinate R. Dalla porta del
## pianerottolo L1 al balcone del pianerottolo T. Documento: docs/visione/reparti/rapide.md; scelte: consegne/rapide.md.
## Il sole scende solo se avanzi tu. Lei sta nell'acqua: fin dove la roccia è scura ci arriva (PiantaRapide.bagnato, lo
## stesso numero dello shader), dove è chiara no. Le scene (traghetto, notte, giro) stanno nei loro file.

signal pronta
## Il giocatore è arrivato a un punto della strada ([constant TAPPE]).
signal tappa(nome: StringName)

## Dove si va avanti: [nome, centro (R), raggio, quota del sole]. In ordine; una tappa vale anche per quelle prima.
const TAPPE := [
	[&"ingresso", Vector3(0.6, 0, 0), 1.6, 5.0], [&"pedana", Vector3(9.6, 0.6, 1.2), 2.6, 4.2], [&"passata_a", Vector3(19.3, -0.1, -1.7), 1.2, 3.2],
	[&"r5", Vector3(21.6, -0.2, -3.6), 1.3, 3.2], [&"bivio", Vector3(31.5, -0.5, -0.1), 1.9, 1.8], [&"meta", Vector3(35.0, 0.0, 9.0), 4.6, 0.95],
	[&"gola", Vector3(35.8, -0.9, 17.4), 1.7, 0.6], [&"gomito", Vector3(31.0, -1.8, 24.2), 1.7, 0.1], [&"fondo", Vector3(21.6, -2.7, 27.0), 1.8, 0.1]]
## Le ripartenze: [ordine, dove si riparte (R), verso dove si guarda, quanto è grande l'area]. Ordini 81-87 (col ×10 del regista).
const RIPARTENZE := [
	[81, Vector3(1.5, 0, 0), Vector3(3, 0, 1), Vector3(1.6, 2.4, 2.0)], [82, Vector3(8.4, 0.6, 2.6), Vector3(20, 0, -1), Vector3(3.0, 2.4, 4.0)],
	[83, Vector3(21.6, -0.2, -3.6), Vector3(31, 0, 0), Vector3(1.8, 2.0, 1.8)], [84, Vector3(31.4, -0.5, -0.1), Vector3(41, 0, 8), Vector3(2.6, 2.0, 2.6)],
	[85, Vector3(35.8, -0.9, 17.2), Vector3(31, -1, 24), Vector3(2.6, 2.4, 2.0)], [86, Vector3(22.4, -2.6, 27.0), Vector3(17, -2, 25), Vector3(1.6, 2.4, 2.4)],
	[87, Vector3(4.0, 3.62, -8.6), Vector3(0.5, 3.6, -7), Vector3(4.0, 2.4, 3.0)]]

## Vero: si costruisce un pezzo a fotogramma (dietro la porta chiusa), senza fermare il gioco.
var a_pezzi := false
var guscio: GuscioRapide
var sole: SoleFinto
## Nome della pozza -> AcquaDiLei (&"laguna_a", &"laguna_b", &"D1", &"D2", &"S1"...).
var specchi := {}
## Nome della pozza -> WaterTank (solo quelle della gola si svuotano).
var vasche := {}
var progresso := -1
## Lei nelle scene (una sola per la zona) e le scene.
var lei: LeiRapide
var lezione: LezioneSale
var _scena_luce := Vector4.ZERO
var _scena_quiete := 0.0
var _in_scena := false
var _luce_ora := Vector4.ZERO
var traghetto: TraghettoRapide
var fenicotteri: FenicotteriRapide
var agnellino: AgnellinoRapide
var gola: GolaRapide
var giro: GiroRapide
var orma: LezioneOrma
var lampi: LampiRapide
var scaglie: ScaglieRapide
var tubo: TuboRapide
var nastro: NastroRapide
## Quanto dura la vacanza prima che lei arrivi, per chi se la prende (s), e quanto sono accese le lucine intanto.
const VACANZA := 40.0
const LUCINE_DI_GIORNO := 0.45
## Le rosse d'emergenza col sole su: un po' meno che nella notte, che la cosa più chiara resti il disco.
const ROSSE_DI_GIORNO := 0.72
## Il faro caduto prova a ripartire: la prima volta quando dalla terrazza ci si volta a guardare (o dopo [constant PRIMA_PROVA] s), poi ogni tanto.
const PRIMA_PROVA := 7.0
const OGNI_PROVA := Vector2(25.0, 40.0)
var _t_vacanza := 0.0
var _viola: CollisionShape3D
var _t_prova := 0.0
var _prove := 0
var _in_acqua := 0.0
var _disturba := false
var _specchio_ora: AcquaDiLei
var _attesa := 4.0


func _ready() -> void:
	guscio = GuscioRapide.new()
	guscio.name = "Guscio"
	guscio.zona = self
	add_child(guscio)
	await respiro()
	# (la ZonaNave la mette atmosfera, zone_capitolo.gd) il Regista sa dove si è (notte e giro sono un copione: non mette niente)
	var volume := AABB(Vector3(0.4, -7.0, -11.6), Vector3(46.0, 17.0, 44.5))
	add_child(ZonaRegista.crea(&"rapide", volume.get_center(), volume.size))
	_nebbia(volume)
	for f: Callable in [guscio._materiali, guscio._roccia, guscio._corpo, guscio._tela, guscio._acqua, guscio._pedana, guscio._soffitto, guscio._foglio, _acque]:
		await f.call()
		await respiro()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for f: Callable in [guscio._torce, guscio.lucine, guscio._giungla, guscio._lampade, _specchi]:
		await f.call()
		await respiro()
	sole = SoleFinto.new()
	sole.name = "Sole"
	sole.materiali = guscio.materiali_cielo()
	sole.scattato.connect(func(_q: float) -> void:
		if is_visible_in_tree():
			Audio.suona(&"sole_scatto", sole.luce))
	add_child(sole)
	await respiro()
	lei = LeiRapide.new()
	lei.name = "LeiRapide"
	add_child(lei)
	await respiro()
	lezione = LezioneSale.new()
	lezione.name = "LezioneSale"
	add_child(lezione)
	lezione.prepara(self)
	await respiro()
	orma = LezioneOrma.new()
	orma.name = "LezioneOrma"
	add_child(orma)
	orma.prepara(self)
	await respiro()
	traghetto = TraghettoRapide.new()
	fenicotteri = FenicotteriRapide.new()
	agnellino = AgnellinoRapide.new()
	gola = GolaRapide.new()
	giro = GiroRapide.new()
	lampi = LampiRapide.new()
	scaglie = ScaglieRapide.new()
	tubo = TuboRapide.new()
	nastro = NastroRapide.new()
	for q in [[traghetto, "Traghetto"], [fenicotteri, "Fenicotteri"], [agnellino, "Agnellino"], [gola, "Gola"], [giro, "Giro"], [lampi, "Lampi"], [scaglie, "Scaglie"], [tubo, "Tubo"], [nastro, "NastroUccelli"]]:
		(q[0] as Node).name = q[1]
		add_child(q[0])
		await q[0].call(&"prepara", self)
		await respiro()
	_ripartenze()
	await respiro()
	guscio.accendi_lucine(LUCINE_DI_GIORNO)
	guscio.rosse(ROSSE_DI_GIORNO, 1.0)
	# le orme piccole, bagnate, nella gola d'ingresso: vanno dove vai tu (racconto)
	# (asciugandosi hanno lasciato il sale, come sul terzo scoglio: scure e bagnate, su questa roccia, non si leggevano)
	for d: Decal in Contrassegni.orme(self, Vector3(1.3, 0.0, 0.25), Vector3(2.35, 0.0, 2.2), true):
		d.modulate = LezioneOrma.SALE
		d.size.y = 0.3
	await respiro()
	Lei.mappa(&"rapide", specchi, asciutti(), CervelloLei.Tipo.MANO)
	pronta.emit()


## Fra un pezzo e l'altro: un fotogramma di gioco, se si costruisce dietro la porta chiusa. Con --respiro dice quanto è costato il pezzo.
var _t_pezzo := 0
var _n_pezzo := 0


func respiro() -> void:
	if not a_pezzi:
		return
	if "respiro" in OS.get_cmdline_user_args():
		var ms := (Time.get_ticks_usec() - _t_pezzo) / 1000
		if _n_pezzo > 0 and ms > 12:
			print("INFO pezzo ", _n_pezzo, " ", ms, " ms, figli ", get_child_count(), " guscio ", guscio.get_child_count(), " ultimo ", guscio.get_child(-1).name if guscio.get_child_count() else &"")
		_n_pezzo += 1
	await get_tree().process_frame
	_t_pezzo = Time.get_ticks_usec()


func _ripartenze() -> void:
	add_to_group(&"persist")
	for q in RIPARTENZE:
		var c := Checkpoint.new()
		c.name = "Ripartenza%d" % q[0]
		c.order = q[0]
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[3]
		f.shape = b
		f.position = Vector3.UP * q[3].y * 0.5
		c.add_child(f)
		var m := Marker3D.new()
		m.name = "Ripartenza"
		c.add_child(m)
		c.spawn_point = m
		c.position = q[1]
		add_child(c)
		var v: Vector3 = q[2] - q[1]
		m.position = Vector3.UP * 0.05
		m.basis = Basis.looking_at(Vector3(v.x, 0, v.z).normalized(), Vector3.UP)


func save_state() -> Dictionary:
	return {"progresso": progresso, "sole": sole.quota if sole else 5.0, "notte": sole.notte if sole else 0.0, "lezione": lezione.fatta, "orma": orma.fatta, "lampi": lampi.fatti, "traghetto": traghetto.fase == TraghettoRapide.Fase.FINITO,
			"sesto": fenicotteri.fatto, "gola": gola.stato.duplicate(), "giro": giro.fase == GiroRapide.Fase.FATTO, "agnellino": agnellino.fase == AgnellinoRapide.Fase.ANDATO}


func load_state(d: Dictionary) -> void:
	if sole == null:
		await pronta
	progresso = int(d.get("progresso", -1))
	lezione.fatta = bool(d.get("lezione", false))
	if lezione.fatta and lezione.pallone:
		lezione.pallone.visible = false
	orma.fatta = bool(d.get("orma", false))
	if lezione.fatta:
		guscio.accendi_lucine(0.0)
	lampi.fatti = int(d.get("lampi", 0))
	if bool(d.get("traghetto", false)):
		traghetto.finito()
	fenicotteri.fatto = bool(d.get("sesto", false))
	for k in d.get("gola", {}):
		if d["gola"][k] == &"chiusa" or String(d["gola"][k]) == "chiusa":
			(vasche[StringName(k)] as WaterTank).fill = 0.0
	if bool(d.get("agnellino", false)):
		agnellino.fase = AgnellinoRapide.Fase.ANDATO
		agnellino.bambino.visible = false
	if bool(d.get("giro", false)):
		sole.metti(SoleFinto.SU_DI_NUOVO, 1.0)
		fa_notte()
		guscio.vulcano_da_vicino(false)
		giro.gia_fatto()
	else:
		sole.metti(float(d.get("sole", 5.0)))


# --- L'acqua -------------------------------------------------------------------------------------------------------

func _acque() -> void:
	# la laguna: due volumi da cui si beve e in cui si cammina a fatica
	for q in [["LagunaA", AABB(Vector3(11.7, -4.0, -6.8), Vector3(10.0, 3.05, 10.6))], ["LagunaB", AABB(Vector3(21.7, -5.2, -6.8), Vector3(11.0, 4.05, 9.0))]]:
		var v := WaterVolume.new()
		v.name = q[0]
		v.velocita_guado = 1.9
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[1].size
		f.shape = b
		f.position = q[1].get_center()
		v.add_child(f)
		add_child(v)
	var trasparente := StandardMaterial3D.new()
	trasparente.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trasparente.albedo_color = Color(0, 0, 0, 0)
	var p := PiantaRapide.pozze()
	for k in p:
		var q: Dictionary = p[k]
		var t := WaterTank.new()
		t.name = "Pozza%s" % k
		t.build_walls = false
		t.water_material = trasparente
		var fondo := 0.70 if q["quadrata"] else 2.2
		t.inner_size = Vector3(q["semi"].x * 2.0, fondo + 0.1, q["semi"].y * 2.0)
		t.fill = fondo / (fondo + 0.1)
		t.capacity_liters = 2.0 if q["quadrata"] else 60.0
		t.min_fill = 0.0 if q["quadrata"] else 0.9
		t.wave_amplitude = 0.0
		t.position = q["centro"] - Vector3.UP * fondo
		add_child(t)
		vasche[k] = t


func _specchi() -> void:
	# la laguna: un punto su ogni gradino degli scogli, con la mano rivolta alla cima
	var l: Dictionary = PiantaRapide.dati()["laguna"]
	_specchio(&"laguna_a", float(l["a"]), _uscite_scogli(["R1", "R2", "R3", "R4", "R5"], float(l["a"])), [])
	_specchio(&"laguna_b", float(l["b"]), _uscite_scogli(["F0"], float(l["b"])), [])
	var p := PiantaRapide.pozze()
	for k in p:
		var q: Dictionary = p[k]
		var punti: Array[Transform3D] = []
		var n := 1 if q["quadrata"] else 9
		for i in n:
			var a := TAU * i / n
			var d := Vector3(cos(a), 0, sin(a))
			if q["quadrata"]:
				# verso la strada: il punto della gola più vicino
				d = _verso_la_strada(q["centro"])
			var bordo: Vector3 = q["centro"] + Vector3(d.x * (q["semi"].x + 0.06), 0, d.z * (q["semi"].y + 0.06))
			bordo.y = maxf(guscio.a_terra(bordo.x + d.x * 0.12, bordo.z + d.z * 0.12, bordo.y + 1.2), q["centro"].y)
			punti.append(Transform3D(Basis.looking_at(-d, Vector3.UP), bordo))
		_specchio(k, q["centro"].y, punti, [vasche[k]])


func _verso_la_strada(c: Vector3) -> Vector3:
	var s := PiantaRapide.strada("GOLA")
	var meglio := Vector3.RIGHT
	var dm := INF
	for i in s.size() - 1:
		var q := Geometry3D.get_closest_point_to_segment(c, s[i], s[i + 1])
		var v := Vector3(q.x - c.x, 0, q.z - c.z)
		if v.length() > 0.05 and v.length() < dm:
			dm = v.length()
			meglio = v
	return (Vector3(signf(meglio.x), 0, 0) if absf(meglio.x) > absf(meglio.z) else Vector3(0, 0, signf(meglio.z)))


## Sul fianco di ogni scoglio, sei punti attorno: dove c'è roccia sotto la riga del sale (la cerca un raggio).
func _uscite_scogli(nomi: Array, pelo: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for s in ["CUBO", "ALTA"]:
		for q in PiantaRapide.dati()[s]:
			if q["n"] not in nomi:
				continue
			for i in 7:
				var a := TAU * i / 7.0
				var d := Vector3(cos(a), 0, sin(a))
				for r: float in [0.05, 0.2, 0.35, 0.5]:
					var c := Vector3(q["p"][0], 0, q["p"][1]) + d * (float(q["r"]) + r)
					var y := guscio.a_terra(c.x, c.z, 1.4)
					if y > pelo - 0.35 and y < pelo + 0.42:
						out.append(Transform3D(Basis.looking_at(d, Vector3.UP), Vector3(c.x, maxf(y, pelo + 0.02), c.z)))
						break
	return out


func _specchio(nome: StringName, pelo: float, punti: Array[Transform3D], acque: Array) -> void:
	var a := AcquaDiLei.new()
	a.name = "Lei_%s" % nome
	a.modo = AcquaDiLei.Modo.MANO
	a.portata_mano = float(PiantaRapide.dati()["PRESA"])
	a.zona_raggio = 7.0
	a.zona_dislivello = 4.0
	a.chiave_zona = StringName("rapide_%s" % nome)
	add_child(a)
	a.pelo = global_position.y + pelo
	var lista: Array[Node3D] = []
	for i in punti.size():
		var m := Marker3D.new()
		m.name = "Uscita%d" % i
		a.add_child(m)
		m.transform = punti[i]
		lista.append(m)
	a.punti_uscita = lista
	var vs: Array[Node3D] = []
	vs.assign(acque)
	a.acque = vs
	specchi[nome] = a


# --- Ogni passo -----------------------------------------------------------------------------------------------------

## Dove salire sul gommone del giro (mondo).
func gommone_giallo() -> Vector3:
	return giro.gommone.global_position + Vector3.UP * 0.4


## I piedi del giocatore in coordinate R (o INF).
func piedi() -> Vector3:
	var p := GameState.player
	return to_local(p.global_position) if p and is_instance_valid(p) else Vector3.INF


func _physics_process(delta: float) -> void:
	if sole == null:
		return
	var p := piedi()
	if p == Vector3.INF or not AABB(Vector3(-1, -7, -11), Vector3(48, 17, 46)).has_point(p):
		_disturbo(false)
		return
	_avanza(p)
	if giro.fase == GiroRapide.Fase.NIENTE and (gola.chiuse() == 4 or (progresso >= TAPPE.size() - 1 and Vector2(p.x - 17.4, p.z - 25.2).length() < 3.4)):
		giro.comincia()
	if giro.fase != GiroRapide.Fase.NIENTE:
		_disturbo(giro.fase != GiroRapide.Fase.FATTO)
		if giro.fase == GiroRapide.Fase.FATTO:
			_prova_del_sole(delta)
		return
	# prima la vacanza: finché si sta all'ingresso e sulla pedana, per quaranta secondi non c'è nessuno. Uccelli, lucine, il sole. Poi la
	# regola prima del rischio: la mano sullo scoglio, vista da qui. Chi scende prima sugli scogli la vede subito.
	var vacanza := not lezione.fatta and lezione.t < 0.0
	if vacanza:
		_t_vacanza += delta
		if p.x > 11.8 and p.x < 13.4 or _t_vacanza > VACANZA and p.x > 9.0:
			lezione.parte()
			vacanza = false
			create_tween().tween_method(guscio.accendi_lucine, LUCINE_DI_GIORNO, 0.0, 2.0)
	if lezione.t >= 0.0 or _in_scena or vacanza:
		_attesa = maxf(_attesa, 5.0)
	else:
		_mente(p, delta)
	_disturbo(lezione.t >= 0.0 or _in_scena or vacanza)
	_scrivi_lei()


## I punti della strada dove la sua mano non arriva (mondo): i ripari per la sua mente.
func asciutti() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for nome: String in ["CUBO", "ALTA", "BASSA", "GOLA"]:
		for q: Vector3 in PiantaRapide.strada(nome):
			if not PiantaRapide.bagnato(q, PiantaRapide.pozze()):
				out.append(to_global(q))
	return out


## Finché una scena delle rapide usa lei, la sua mente non la manda da nessuna parte.
func _disturbo(si: bool) -> void:
	if si != _disturba:
		_disturba = si
		Lei.occupato(&"rapide", si)


func _avanza(p: Vector3) -> void:
	for i in range(TAPPE.size() - 1, progresso, -1):
		var t: Array = TAPPE[i]
		if Vector2(p.x - t[1].x, p.z - t[1].z).length() < t[2] and absf(p.y - t[1].y) < 1.6:
			progresso = i
			sole.scendi_a(t[3])
			tappa.emit(t[0])
			return


## La mappa per il cervello di lei (Lei, jilly_mente): finché non c'è, qui il minimo. Il rumore (SensoDiLei) e l'acqua la
## chiamano allo specchio più vicino; prende solo chi sta sulla roccia scura.
func _mente(p: Vector3, delta: float) -> void:
	var g := GameState.player
	var scuro := PiantaRapide.bagnato(p, _pozze_piene()) and p.x > 11.4
	var dentro := g.is_in_water(0.1)
	_in_acqua = _in_acqua + delta if dentro else 0.0
	for k in specchi:
		(specchi[k] as AcquaDiLei).letale = scuro
	if GameState.is_dying:
		return
	# (sull'asciutto viene solo se ti ha sentito, e lo decide la sua mente; sulla roccia bagnata la regola è del posto)
	var pensa: bool = Lei.guida.get(&"rapide", false) == true
	_attesa -= delta * (2.5 if dentro else 1.0 if scuro else 0.0 if pensa else 0.25)
	if SensoDiLei.udito() >= SensoDiLei.VIENE and scuro and not pensa:
		_attesa -= delta * 3.0
	if _attesa <= 0.0:
		var a := specchio_vicino(p)
		if a and a.chiama():
			_attesa = randf_range(9.0, 14.0)
		else:
			_attesa = 1.0


func _pozze_piene() -> Dictionary:
	var out := {}
	var p := PiantaRapide.pozze()
	for k in p:
		if not p[k]["quadrata"] or (vasche[k] as WaterTank).fill > 0.2:
			out[k] = p[k]
	return out


## Lo specchio da cui può arrivare a chi sta in [param p] (o null: qui non ci arriva).
func specchio_vicino(p: Vector3, entro := 3.0) -> AcquaDiLei:
	var meglio: AcquaDiLei = null
	var dm := entro
	for k in specchi:
		var a: AcquaDiLei = specchi[k]
		if vasche.has(k) and PiantaRapide.pozze()[k]["quadrata"] and (vasche[k] as WaterTank).fill <= 0.2:
			continue
		for m in a.punti_uscita:
			var d := Vector2(m.position.x - p.x, m.position.z - p.z).length()
			if d < dm:
				dm = d
				meglio = a
	return meglio


## Una scena muove la luce di lei da sé: dove (R), quanto, quanto si ferma l'acqua (le fiammelle tornano intere). Quanto 0: basta.
func luce_di_scena(dove: Vector3, quanto: float, quiete: float) -> void:
	_scena_luce = Vector4(dove.x, dove.y, dove.z, quanto)
	_scena_quiete = quiete
	_scrivi_lei()


## Vero se nessun'altra scena usa lei (e lo specchio in corso si può lasciare). Chi lo chiede e riceve vero la prende.
func libera_scena() -> bool:
	if lezione.t >= 0.0 or _in_scena:
		return false
	var a := AcquaDiLei.chi_la_usa()
	if a and a.fase >= AcquaDiLei.Fase.ESCE and a.fase != AcquaDiLei.Fase.CALMA:
		return false
	if a:
		a.lascia()
	_in_scena = true
	return true


func chiudi_scena() -> void:
	_in_scena = false
	lei.mostra(false)
	luce_di_scena(Vector3.ZERO, 0.0, 0.0)


## Dove sta la sua luce adesso (R) e quanta (w).
func luce_adesso() -> Vector4:
	return _luce_ora


## La luce di lei negli shader dell'acqua e della roccia.
func _scrivi_lei() -> void:
	var a := AcquaDiLei.chi_la_usa()
	# (chiunque la mandi, la zona o la sua mente: se va a una pozza della gola la si sente passare nel tubo)
	if a != _specchio_ora:
		_specchio_ora = a
		if a and a in specchi.values():
			tubo.corre(StringName(String(a.name).trim_prefix("Lei_")))
	var dove := Vector3(0, -90, 0)
	var k := 0.0
	var quiete := 0.0
	if a and a in specchi.values() and AcquaDiLei._luce and AcquaDiLei._luce.visible:
		dove = to_local(AcquaDiLei._luce.global_position)
		k = AcquaDiLei._luce.light_energy / AcquaDiLei.LUCE_SOTTO
		quiete = 1.0 if a.fase in [AcquaDiLei.Fase.SPEGNE, AcquaDiLei.Fase.SILENZIO] else 0.0
	if _scena_luce.w > 0.0:
		dove = Vector3(_scena_luce.x, _scena_luce.y, _scena_luce.z)
		k = _scena_luce.w
		quiete = _scena_quiete
	_luce_ora = Vector4(dove.x, dove.y, dove.z, k)
	for m in [guscio.m_acqua, guscio.m_roccia]:
		m.set_shader_parameter(&"lei", dove)
		m.set_shader_parameter(&"lei_luce", k)
	guscio.m_acqua.set_shader_parameter(&"mosso", quiete)


## Un rumore vicino a una pozza della spiaggia (lo zoccolo dell'agnellino): la sua luce va lì.
func chiama_a(p: Vector3) -> void:
	if _in_scena or AcquaDiLei.chi_la_usa() != null:
		return
	var a := specchio_vicino(p, 4.0)
	if a:
		a.chiama()


## Caduto il sole: da qui la nebbia viola sale dall'acqua, come nella sala. L'ambiente è quello di sempre: il nero lo fanno le lampade spente.
func fa_notte() -> void:
	if _viola:
		_viola.set_deferred(&"disabled", false)
	guscio.vulcano_da_vicino(true)


func _nebbia(volume: AABB) -> void:
	var z := ZonaNebbiaViola.new()
	z.name = "NebbiaViola"
	z.quota = global_position.y - 2.6
	z.aria = 0.6
	z.alone = 0.45
	_viola = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = volume.size
	_viola.shape = b
	_viola.position = volume.get_center()
	_viola.disabled = true
	z.add_child(_viola)
	add_child(z)


## Dalla terrazza in poi: ogni tanto il faro caduto prova a ripartire. Un secondo di rosso, e si vede chi c'è: nel disco chi lo tira su, i
## fenicotteri voltati di qua, e lei in piedi nella laguna, ogni volta un po' più vicina. Poi di nuovo nero.
func _prova_del_sole(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t_prova += delta
	if _prove == 0:
		if sole.quota < SoleFinto.SU_DI_NUOVO - 0.3 or not (lampi.guarda_il_sole() and _t_prova > 2.0 or _t_prova > PRIMA_PROVA):
			return
	elif _t_prova < 0.0:
		return
	_t_prova = -randf_range(OGNI_PROVA.x, OGNI_PROVA.y)
	_prove += 1
	sole.prova(randf_range(1.0, 1.5))
	_lei_si_vede(_prove)


## Dove sta lei a ogni colpo di luce (R, sul pelo della laguna): sempre voltata verso la terrazza, e ogni volta più vicina. Dopo l'ultimo non
## c'è più: resta solo il rosa sotto l'acqua, proprio qui sotto.
const LEI_GUARDA := [Vector3(26.4, -1.15, -3.0), Vector3(20.4, -0.95, -3.4), Vector3(15.4, -0.95, -2.6)]


## Lei in piedi nell'acqua fino al petto, per il tempo del colpo di luce: la si vede solo in quel rosso. Poi il rosa va al posto dopo.
func _lei_si_vede(quale: int) -> void:
	if quale > LEI_GUARDA.size():
		return
	var dove: Vector3 = LEI_GUARDA[quale - 1]
	var o := global_position
	var verso := Vector3(4.2, 0, -9.2) - Vector3(dove.x, 0, dove.z)
	lei.solo_mano(false)
	for l: StringName in [&"R", &"L"]:
		lei.braccia.peso[l] = 0.0
	lei.anima(&"fluttua")
	lei.modello.segui_con_la_testa(1.0, 0.0)
	lei.mostra(true)
	lei.petto_in(o + dove + Vector3.UP * 0.05, Basis.looking_at(-verso.normalized(), Vector3.UP))
	lei.luce.light_color = ColoriLuce.LEI
	lei.luce.global_position = o + dove + Vector3.UP * 0.86
	lei.luce.light_energy = 0.35
	luce_di_scena(dove + Vector3.DOWN * 0.4, 0.7, 0.4)
	var poi: Vector3 = LEI_GUARDA[mini(quale, LEI_GUARDA.size() - 1)]
	get_tree().create_timer(2.8 if bool(Grafica.valore("riduci_lampi")) else 1.6, false).timeout.connect(func() -> void:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		lei.mostra(false)
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			luce_di_scena(dove.lerp(poi, k) + Vector3.DOWN * (0.4 + 0.5 * sin(k * PI)), 0.7, 0.0), 0.0, 1.0, 9.0).set_trans(Tween.TRANS_SINE))


## L'ultimo tratto del giro: le torce vive e le lucine si riaccendono per un momento. Poi si spegne tutto di nuovo.
func festa(accesa: bool) -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		for f in guscio.fiamme:
			f.set_instance_shader_parameter(&"aria", k)
		guscio.fuoco(k)
		guscio.accendi_lucine(k), 0.0 if accesa else 1.0, 1.0 if accesa else 0.0, 0.5 if accesa else 2.0)


## In cima: le rapide sono piene, rosa da sotto; e dietro la tela, uno scatto alla volta, qualcuno tira su il sole, spento.
func dopo_il_giro() -> void:
	guscio.vulcano_da_vicino(false)
	sole.torna_su(ceili((SoleFinto.SU_DI_NUOVO - sole.quota) / 0.75), 1.6)
	# lei è tornata nella laguna: il rosa da sotto, e i cinque fenicotteri del colore giusto
	luce_di_scena(LEI_GUARDA[0] + Vector3.DOWN * 0.4, 0.7, 0.0)
	fenicotteri.tutti_rosa = true


func _exit_tree() -> void:
	Regista.copione(&"rapide_notte", false)
	_disturbo(false)
