class_name TiCerca
extends Node3D
## «Ti cerca» (jilly-mente, intervento 4): la sala al buio è un nascondino con la luce. Lei ha messo in fila i giocattoli
## grandi dalla serranda alla fossa; gira sotto il pelo della vasca grande, sceglie un lato, affiora fino alle spalle e
## accende il faro nell'occhio (LuceOcchio). Chi sta nell'ombra di un giocattolo non c'è. Sotto ti sente, fuori ti vede.
## La prima volta che ti trova ride e ti porta via il giocattolo con un'onda; la seconda sale dal lato più vicino con
## l'avviso intero, e sul bordo prende; alla terza, o dopo TEMPO_MASSIMO, il faro si spegne: è andata avanti.
## Lo conduce LeiSalaAlBuio, fra il giro e la fossa. Per tornare a prima: TiCerca.gioco = false.

signal affiorata(uscita: Node3D)
signal trovato(volte: int)
signal giocattolo_spinto(quale: int)
signal finita(esito: StringName)

enum Stato { FERMO, SOTTO, FUORI, RIDE, ADDOSSO, FINITO }

## Vero o falso; null (di serie): acceso nel gioco, spento nei test e negli scatti, come il Regista.
static var gioco: Variant = null


static func acceso() -> bool:
	return bool(gioco) if gioco != null else not Game.is_automated()


## Dove stanno, dalla serranda alla fossa: che cosa, (x, z), altezza (m), giro (gradi). Misurati sulle mesh della sala
## (tools/mente/sim_nascondino3.py): l'ombra copre il 13-17 % del pavimento, il tratto scoperto più lungo è 4,3-6,6 m.
const FILA := [
	["paperella", Vector2(-14.4, 15.7), 1.5, 20.0],
	["lettino", Vector2(-16.6, 13.0), 0.95, -25.0],
	["pallone", Vector2(-13.3, 12.2), 1.3, 0.0],
	["orsacchiotto", Vector2(-17.6, 10.2), 1.25, -30.0],
	["lettino", Vector2(-18.2, 7.2), 0.95, -60.0],
	["pallone", Vector2(-18.2, 4.0), 1.3, 65.0],
	["paperella", Vector2(-18.3, 0.9), 1.5, 80.0],
]
const SORGENTI := {"paperella": "ogg_paperella_gigante_*", "lettino": "ogg_lettino_plastica_*",
		"pallone": "ogg_pallone_spiaggia_*", "orsacchiotto": "ogg_orsacchiotto_grande_*"}
## La paperella che galleggia davanti al faro: alta così (m), a tanti metri da dove lei esce.
const GALLA_ALTA := 1.25
const GALLA_DAVANTI := 2.5
const TEMPO_MASSIMO := 90.0
const A_TIRO := 4.5

var acqua: AcquaDiLei
var vasca: WaterTank
var uscite: Array[Node3D] = []
var stato := Stato.FERMO
var volte_trovato := 0
var tradita := false
## Quante volte è affiorata (chi corre dritto alla fossa non ha giocato: lei è già lì che lo aspetta).
var uscita_n := 0
var esito: StringName = &""
var faro: LuceOcchio
## I giocattoli della fila (StaticBody3D) e dove stavano.
var fila: Array[Node3D] = []
var galla: Node3D
## Quello che si è portata via (terza volta), piccolo contro il petto.
var in_braccio: Node3D

var _t := 0.0
var _durata := 0.0
var _totale := 0.0
var _uscita: Node3D
var _prima := true
var _passi: Array = []          # [angolo, sosta]
var _passo := 0
var _angolo := 0.0
var _sosta := 0.0
var _chiude := -1.0
var _rng := RandomNumberGenerator.new()
const _RICORDI := preload("res://scripts/game/stato_lei.gd")


func _ready() -> void:
	_rng.seed = hash("ti_cerca%d" % Regista.seme_partita)


# --- La fila -------------------------------------------------------------------------------------------------------------

## Mette i giocattoli (una volta, col buio, quando il giocatore non è in sala). [param sala]: dove cercare le mesh.
func metti_la_fila(sala: Node) -> void:
	if not fila.is_empty():
		return
	# (la terza volta che la sala ricomincia, il nascondiglio che preferisci non c'è più: ce l'ha in braccio lei)
	_RICORDI.sale += 1
	var pref := _RICORDI.preferito()
	if _RICORDI.sale >= 3 and _RICORDI.giocattolo_preso == &"" and pref != &"" and int(_RICORDI.nascondigli[pref]) >= 2:
		_RICORDI.giocattolo_preso = StringName(String(pref).left(5).to_lower().replace("fila", "fila_"))
	for i in FILA.size():
		var f: Array = FILA[i]
		if _RICORDI.giocattolo_preso == StringName("fila_%d" % i):
			in_braccio = _giocattolo(sala, f[0], 0.62)
			if in_braccio:
				in_braccio.name = "InBraccio"
				(in_braccio as StaticBody3D).collision_layer = 0
				in_braccio.visible = false
				add_child(in_braccio)
			continue
		var g := _giocattolo(sala, f[0], f[2])
		if g == null:
			continue
		g.name = "Fila%d_%s" % [i, f[0]]
		add_child(g)
		g.global_position = Vector3(f[1].x, 0.0, f[1].y)
		g.rotation_degrees.y = f[3]
		g.set_meta(&"indice", i)
		fila.append(g)
	_scansa_i_piccoli(sala)
	galla = _giocattolo(sala, "paperella", GALLA_ALTA)
	if galla:
		galla.name = "PaperellaAGalla"
		add_child(galla)
		galla.global_position = Vector3(vasca.global_position.x + 1.0, vasca.get_surface_global_y() - 0.2, vasca.global_position.z)


## Un giocattolo grande: la mesh che la sala ha già, scalata, con la sua forma convessa. L'origine è a terra, al centro.
static func _giocattolo(sala: Node, che: String, alto: float) -> StaticBody3D:
	var trovati := sala.find_children(SORGENTI[che], "MeshInstance3D", true, false).filter(
			func(n: Node) -> bool: return (n as MeshInstance3D).mesh != null)
	if trovati.is_empty():
		return null
	var da := trovati[0] as MeshInstance3D
	var m := MeshInstance3D.new()
	m.mesh = da.mesh
	m.material_override = da.material_override
	for k in da.get_surface_override_material_count():
		m.set_surface_override_material(k, da.get_surface_override_material(k))
	var giro := Basis.IDENTITY
	if che == "lettino":
		giro = Basis(Vector3.BACK, PI * 0.5)       # sul fianco
	elif che == "pallone":
		giro = Basis(Vector3(0.6, 0.2, 0.77).normalized(), 0.9)
	# (le misure dai punti della forma, non dalla scatola: girato, un pallone resterebbe sospeso)
	var forma := da.mesh.create_convex_shape(true, true)
	var b := _scatola(forma.points, Transform3D(giro, Vector3.ZERO))
	var base := Basis.from_scale(Vector3.ONE * (alto / b.size.y)) * giro
	var bb := _scatola(forma.points, Transform3D(base, Vector3.ZERO))
	# (a terra con i punti della mesh: la forma semplificata scende fino a 1,5 cm più in basso e i lettini restavano sospesi)
	var vera := _scatola(da.mesh.get_faces(), Transform3D(base, Vector3.ZERO))
	m.transform = Transform3D(base, -Vector3(bb.get_center().x, vera.position.y, bb.get_center().z))
	m.gi_mode = GeometryInstance3D.GI_MODE_STATIC   # (mai dinamica: il motore la ridisegnerebbe nel rimbalzo a ogni fotogramma)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	corpo.set_meta(&"superficie", &"gomma")
	corpo.add_child(m)
	var cs := CollisionShape3D.new()
	var punti := PackedVector3Array()
	for p in forma.points:
		punti.append(m.transform * p)
	forma.points = punti
	cs.shape = forma
	corpo.add_child(cs)
	corpo.set_meta(&"misure", bb.size)
	return corpo


static func _scatola(punti: PackedVector3Array, t: Transform3D) -> AABB:
	var b := AABB(t * punti[0], Vector3.ZERO)
	for p in punti:
		b = b.expand(t * p)
	return b


## I giocattoli piccoli che stavano dove adesso ce n'è uno grande: li ha tolti di mezzo lei.
func _scansa_i_piccoli(sala: Node) -> void:
	for n in sala.find_children("ogg_*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.global_position.y > 0.5 or m.global_position.y < -0.1:
			continue
		var b := m.global_transform * m.get_aabb()
		for g in fila:
			var r: Vector3 = g.get_meta(&"misure")
			var q := Vector2(b.get_center().x - g.global_position.x, b.get_center().z - g.global_position.z).length()
			if q < maxf(r.x, r.z) * 0.5 + maxf(b.size.x, b.size.z) * 0.5:
				m.visible = false
				for c in [m] + m.get_parent().find_children(String(m.name) + "*", "CollisionShape3D", true, false) + m.find_children("*", "CollisionShape3D", true, false):
					if c is CollisionShape3D:
						(c as CollisionShape3D).set_deferred(&"disabled", true)


# --- Il gioco ------------------------------------------------------------------------------------------------------------

func comincia() -> void:
	if stato != Stato.FERMO:
		return
	if not acqua.spruzzata_giocando.is_connected(_su_spruzzo):
		acqua.spruzzata_giocando.connect(_su_spruzzo)
	_totale = 0.0
	_vai_sotto()


func in_corso() -> bool:
	return stato in [Stato.SOTTO, Stato.FUORI, Stato.RIDE, Stato.ADDOSSO]


## Finisce adesso (il giocatore è alla fossa, o se n'è andato). Vero se la luce è libera di andare.
func smetti() -> bool:
	if stato == Stato.FUORI or stato == Stato.RIDE:
		if _chiude < 0.0:
			_chiudi()
		return false
	if stato == Stato.ADDOSSO and acqua.fase != AcquaDiLei.Fase.LONTANA:
		return false
	if acqua.fase == AcquaDiLei.Fase.AFFIORA:
		return false
	_finisci()
	return true


func _finisci() -> void:
	if stato == Stato.FINITO:
		return
	stato = Stato.FINITO
	acqua.annuncio = &""
	esito = &"tradita" if tradita else (&"non_trovato" if volte_trovato == 0 and uscita_n >= 2 else &"trovato")
	finita.emit(esito)


func passo(delta: float, p: Player) -> void:
	if in_braccio:
		var su := acqua.fase == AcquaDiLei.Fase.AFFIORA
		in_braccio.visible = su
		if su:
			in_braccio.global_transform = AcquaDiLei._lei.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 1.62))
	# (lei è di tutte le acque: se un'altra zona se la porta via mentre è fuori col faro, il giro ricomincia da sotto)
	if stato == Stato.FUORI and not (is_instance_valid(AcquaDiLei._lei) and is_instance_valid(faro)):
		stato = Stato.SOTTO
		_t = 0.0
	_t += delta
	_totale += delta
	match stato:
		Stato.SOTTO:
			_ascolta()
			var manca := _durata - _t
			acqua.annuncio = &"specchio" if manca <= 0.5 else (&"arriva" if manca <= 1.6 else &"")
			_sposta_galla(delta)
			if _t >= _durata:
				if not acqua.affiora(_uscita, _centro_ricerca(p)):
					_t = _durata - 0.6       # (adesso non può: un bambino in vista)
					return
				stato = Stato.FUORI
				_t = 0.0
				_chiude = -1.0
				_prepara_il_giro(p)
				uscita_n += 1
				affiorata.emit(_uscita)
		Stato.FUORI:
			_spazza(delta, p)
		Stato.RIDE:
			if _t >= 1.5 and _chiude < 0.0:
				_chiudi()
			_dopo_la_palpebra(delta)
		Stato.ADDOSSO:
			if acqua.fase == AcquaDiLei.Fase.LONTANA and _t > 0.5:
				_vai_sotto()


## Sotto: la luce nell'acqua ti dice da che lato uscirà. Se sei a tiro di un'uscita l'avviso è intero (3,5 s).
func _vai_sotto() -> void:
	var p := GameState.player
	if tradita or volte_trovato >= 3 or _totale >= TEMPO_MASSIMO:
		_finisci()
		return
	var scelte := uscite.filter(func(q: Node3D) -> bool: return q != _uscita)
	var q: Node3D = scelte[_rng.randi() % scelte.size()]
	# (va dove ti ha sentito, una volta su due; mai due volte dallo stesso lato)
	if Lei.crede_sia_li != Vector3.ZERO and _rng.randf() < 0.5:
		for u: Node3D in scelte:
			if AcquaDiLei._in_pianta(u.global_position, Lei.crede_sia_li) < AcquaDiLei._in_pianta(q.global_position, Lei.crede_sia_li):
				q = u
	_uscita = q
	_durata = _rng.randf_range(2.4, 3.2)
	for u in uscite:
		if p and AcquaDiLei._in_pianta(u.global_position, p.global_position) < A_TIRO:
			_durata = acqua.avviso
	stato = Stato.SOTTO
	_t = 0.0
	var a := acqua.punto_luce if acqua.in_giro() or acqua.fase == AcquaDiLei.Fase.LONTANA and AcquaDiLei._luce and AcquaDiLei._luce.visible else acqua._sotto(uscite[0])
	var b := acqua._sotto(q)
	a.y = b.y
	if a.distance_to(b) < 0.2:
		a = acqua._sotto(uscite[(uscite.find(q) + 1) % uscite.size()])
	# (un arco largo dentro la vasca, non una linea: si vede girare)
	var c := vasca.global_position
	var m := (a + b) * 0.5
	var fuori := (m - c) * Vector3(1, 0, 1)
	m += (fuori.normalized() if fuori.length() > 0.1 else Vector3.RIGHT) * 0.9
	var lungo := a.distance_to(m) + m.distance_to(b)
	acqua.percorri(PackedVector3Array([a, m, b]), lungo / (_durata * 0.8), null, 0.0)
	# (l'acqua le si scosta davanti)
	var buio := get_parent()
	if buio and buio.has_method(&"prepara_uscita"):
		buio.call(&"prepara_uscita", q, _durata * 0.7)


## Dall'acqua ti sente: dove ha sentito l'ultimo rumore, lì guarderà.
func _ascolta() -> void:
	var s := SensoDiLei.sentito_da(acqua.punto_luce)
	if float(s.valore) >= SensoDiLei.SI_VOLTA:
		Lei.crede_sia_li = s.dove


func _centro_ricerca(p: Player) -> Vector3:
	var q := Lei.crede_sia_li if Lei.crede_sia_li != Vector3.ZERO else p.global_position
	q = q.lerp(p.global_position, 0.5)
	return q


## La paperella grande galleggia fino a mettersi fra lei e il muro: la sua ombra è quella alta sei metri.
func _sposta_galla(delta: float) -> void:
	if galla == null or _uscita == null:
		return
	var verso := (_centro_ricerca(GameState.player) - _uscita.global_position) * Vector3(1, 0, 1)
	var meta := _uscita.global_position + verso.normalized().rotated(Vector3.UP, 0.5) * GALLA_DAVANTI
	var l := vasca.to_local(meta)
	var h := vasca.inner_size * 0.5 - Vector3(0.95, 0, 0.95)
	l = Vector3(clampf(l.x, -h.x, h.x), 0.0, clampf(l.z, -h.z, h.z))
	meta = vasca.to_global(l)
	meta.y = vasca.get_surface_global_y() - 0.2 + 0.03 * sin(_totale * 1.7)
	var pos := galla.global_position
	galla.global_position = pos.lerp(meta, 1.0 - exp(-delta * 1.3))
	galla.rotation.y += delta * 0.25
	galla.rotation.x = 0.04 * sin(_totale * 1.3)
	galla.rotation.z = 0.05 * sin(_totale * 1.1 + 1.0)


# --- Fuori: il faro ------------------------------------------------------------------------------------------------------

func _prepara_il_giro(p: Player) -> void:
	if faro == null or not is_instance_valid(faro) or faro.get_parent() != AcquaDiLei._lei:
		faro = LuceOcchio.new()
		AcquaDiLei._lei.add_child(faro)
		faro.trovato.connect(_su_trovato)
	var lei := AcquaDiLei._lei
	lei.bambola = 1.0
	lei.pausa.inclinata = 1.0 if Lei.gioca() else 0.0
	lei.volto.pupilla(1.7, 0.4)
	var o := _uscita.global_position
	var a_te := _verso(o, p.global_position)
	# i due nascondigli dove indugia: vicino a dove ti ha sentito, e quello che ti piace di più
	var nascondigli := fila.duplicate()
	nascondigli.sort_custom(func(x: Node3D, y: Node3D) -> bool:
		return x.global_position.distance_to(Lei.crede_sia_li) < y.global_position.distance_to(Lei.crede_sia_li))
	var soste: Array[float] = []
	for g: Node3D in nascondigli.slice(0, 2):
		soste.append(_verso(o, g.global_position))
	var pref := _RICORDI.preferito()
	for g: Node3D in fila:
		if StringName(g.name) == pref and not soste.is_empty():
			soste[0] = _verso(o, g.global_position)
	var senso := 1.0 if _rng.randf() < 0.5 else -1.0
	var largo := deg_to_rad(62.0)
	var da := a_te - senso * largo
	var a := a_te + senso * largo
	_passi.clear()
	if _prima:
		# la prima volta la luce si ferma un metro prima di te: la regola te la insegna il pavimento
		var d := AcquaDiLei._in_pianta(o, p.global_position)
		a = a_te - senso * (deg_to_rad(LuceOcchio.LARGO) + atan(1.0 / maxf(d, 1.0)))
		da = a - senso * largo * 1.3
		_passi = [[a, 1.4], [da, 0.2]]
	else:
		for s in soste:
			var ds := wrapf(s - a_te, -PI, PI)
			if absf(ds) < largo:
				_passi.append([a_te + ds, 0.8])
		_passi.sort_custom(func(x: Array, y: Array) -> bool: return senso * (x[0] - y[0]) < 0.0)
		_passi.append([a, 0.2])
	_passo = 0
	_angolo = da
	_sosta = 0.0
	faro.riconosce = false
	faro.lanterna_scoperta = SensoDiLei.segno(&"luce") > 0.2
	faro.mira = _mira(o)


## L'angolo in pianta da [param da] a [param a].
static func _verso(da: Vector3, a: Vector3) -> float:
	return atan2(a.x - da.x, a.z - da.z)


func _mira(o: Vector3) -> Vector3:
	# (basso, sul pavimento a nove metri: il sole al tramonto)
	return Vector3(o.x + sin(_angolo) * 9.0, 0.25, o.z + cos(_angolo) * 9.0)


func _spazza(delta: float, p: Player) -> void:
	var o := AcquaDiLei._lei.global_position
	if not faro.acceso and _chiude < 0.0 and _t >= (1.3 if acqua._affiora_gesto else 0.75):
		faro.accendi(_mira(o), 0.5)
		AcquaDiLei._lei.segui_con_la_testa(0.8, 0.5)
	if _t >= (1.9 if acqua._affiora_gesto else 1.3) and _chiude < 0.0:
		faro.riconosce = not _prima
		if _passo < _passi.size():
			var meta: float = _passi[_passo][0]
			var d := wrapf(meta - _angolo, -PI, PI)
			if absf(d) < 0.01:
				_sosta += delta
				if _sosta >= float(_passi[_passo][1]):
					_sosta = 0.0
					_passo += 1
			else:
				# (piano, e frena arrivando)
				var v := deg_to_rad(30.0) * clampf(absf(d) / 0.25, 0.15, 1.0)
				_angolo += signf(d) * minf(absf(d), v * delta)
		elif not faro.visto:
			_chiudi()
		faro.mira = _mira(o)
	if _t > 10.0 and _chiude < 0.0 and not faro.visto:
		_chiudi()
	_segna_nascondiglio(p)
	_dopo_la_palpebra(delta)


## La palpebra scende, la luce si spegne con lei, e torna sotto.
func _chiudi() -> void:
	_chiude = 0.0
	AcquaDiLei._lei.volto.palpebra(1.0, 0.28)


func _dopo_la_palpebra(delta: float) -> void:
	if _chiude < 0.0:
		return
	var prima := _chiude
	_chiude += delta
	faro.palpebra = clampf(_chiude / 0.28, 0.0, 1.0)
	if prima < 0.35 and _chiude >= 0.35:
		faro.spegni(0.05)
		acqua.immergi(0.9)
	if _chiude > 0.5 and acqua.fase == AcquaDiLei.Fase.LONTANA:
		faro.palpebra = 0.0
		_chiude = -1.0
		_prima = false
		_vai_sotto()


# --- Ti ha trovato --------------------------------------------------------------------------------------------------------

func _su_trovato() -> void:
	if stato != Stato.FUORI:
		return
	volte_trovato += 1
	AcquaDiLei._lei.volto.pupilla(0.6, 0.35)
	AcquaDiLei._lei.pausa.adesso()
	trovato.emit(volte_trovato)
	var p := GameState.player
	if volte_trovato == 1:
		# tre note in su, una manata sull'acqua, e l'onda si porta via il tuo nascondiglio
		stato = Stato.RIDE
		_t = 0.0
		Audio.suona(&"lei_tre_note", faro.global_position)
		var segni := AcquaDiLei._lei.gesto(&"manata", &"affacciata")
		get_tree().create_timer(float(segni.get("colpo", 0.7)), false).timeout.connect(_manata)
	elif volte_trovato == 2:
		# sale dal lato più vicino: l'avviso è intero, e se sei sul bordo ti prende
		stato = Stato.ADDOSSO
		_t = 0.0
		Audio.suona(&"lei_nota_cala", faro.global_position)
		_chiude = -1.0
		faro.spegni(0.3)
		acqua.immergi(0.6)
		acqua.tornata_sotto.connect(func() -> void:
			_prima = false
			var q := uscite[0]
			for u in (uscite if is_instance_valid(p) else ([] as Array[Node3D])):
				if AcquaDiLei._in_pianta(u.global_position, p.global_position) < AcquaDiLei._in_pianta(q.global_position, p.global_position):
					q = u
			_uscita = q
			# (la fase cambia subito dopo il segnale)
			acqua.chiama.call_deferred(q), CONNECT_ONE_SHOT)
	else:
		stato = Stato.RIDE
		_t = 1.0


func _manata() -> void:
	if stato != Stato.RIDE:
		return
	var p := GameState.player
	var o := AcquaDiLei._lei.global_position
	var d := ((p.global_position - o) * Vector3(1, 0, 1)).normalized()
	var bordo := o + d * 2.0
	bordo.y = vasca.get_surface_global_y()
	Audio.suona(&"lei_manata", bordo)
	Audio.suona(&"tuffo", bordo, -4.0, 1.2)
	for a in get_tree().get_nodes_in_group(&"acqua_vasche") + _acque():
		if a.has_method(&"splash"):
			a.call(&"splash", bordo, 1.0)
			break
	var g := _riparo_di(p) if is_instance_valid(p) else null
	if g:
		_spingi(g, d, p)


func _acque() -> Array:
	var r := vasca.get_parent()
	return r.find_children("Acqua%s" % vasca.name, "", true, false) if r else []


## Il giocattolo dietro cui stai (o il più vicino entro 3 m), o null.
func _riparo_di(p: Player) -> Node3D:
	var meglio: Node3D = null
	var dm := 3.0
	for g in fila:
		var d := AcquaDiLei._in_pianta(g.global_position, p.global_position)
		if d < dm:
			dm = d
			meglio = g
	return meglio


## Due metri più in là, di lato: mai addosso a te, mai contro il muro, mai nell'acqua.
func _spingi(g: Node3D, d: Vector3, p: Player) -> void:
	var lato := d.cross(Vector3.UP).normalized()
	var a_te := ((p.global_position - g.global_position) * Vector3(1, 0, 1)).normalized()
	if lato.dot(a_te) > 0.0:
		lato = -lato
	for m in [lato, (lato + d * 0.5).normalized(), -lato]:
		var mossa: Vector3 = m * 2.0
		if _libero(g, mossa) and (g.global_position + mossa).distance_to(p.global_position) > 1.3:
			var tw := g.create_tween().set_parallel()
			tw.tween_property(g, ^"global_position", g.global_position + mossa, 1.1).set_delay(0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			tw.tween_property(g, ^"rotation:y", g.rotation.y + 0.7 * signf(m.x + 0.01), 1.3).set_delay(0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			Audio.suona(&"gomma_striscia", g.global_position)
			giocattolo_spinto.emit(int(g.get_meta(&"indice")))
			return


func _libero(g: Node3D, mossa: Vector3) -> bool:
	var cs := g.get_children().filter(func(c: Node) -> bool: return c is CollisionShape3D)[0] as CollisionShape3D
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cs.shape
	q.exclude = [(g as CollisionObject3D).get_rid()]
	q.collision_mask = Layers.WORLD | Layers.PROPS | Layers.PLAYER
	for k in [0.5, 1.0]:
		q.transform = Transform3D(g.global_basis, g.global_position + mossa * k + Vector3.UP * 0.12)
		if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return false
	# (e sotto ci deve essere il pavimento, non la vasca)
	var r := PhysicsRayQueryParameters3D.create(g.global_position + mossa + Vector3.UP, g.global_position + mossa + Vector3.DOWN * 0.3, Layers.WORLD, [(g as CollisionObject3D).get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(r).is_empty()


## Si ricorda dove ti nascondi.
func _segna_nascondiglio(p: Player) -> void:
	if _t > 3.0 and _t - get_physics_process_delta_time() <= 3.0 and not faro.visto:
		var g := _riparo_di(p)
		if g:
			_RICORDI.nascosto_in(StringName(g.name))


# --- L'hai spruzzata mentre giocava ----------------------------------------------------------------------------------------

func _su_spruzzo() -> void:
	if not stato in [Stato.FUORI, Stato.RIDE]:
		return
	tradita = true
	Lei._smessa = true
	_RICORDI.spruzzata(Lei._orologio)
	AcquaDiLei._lei.pausa.inclinata = 0.0
	AcquaDiLei._lei.pausa.immobile = 1.1
	AcquaDiLei._lei.volto.fermo = true
	stato = Stato.RIDE
	_t = -1.6         # (resta immobile, l'acqua le cola dall'occhio)
	faro.riconosce = false
	faro.mira = faro.global_position + LuceOcchio._avanti(faro) * 9.0
	get_tree().create_timer(2.2, false).timeout.connect(_butta_giu_la_fila)


## Una manata, e tutta la fila cade: uno dopo l'altro, dal più vicino.
func _butta_giu_la_fila() -> void:
	Audio.suona(&"lei_manata", faro.global_position if is_instance_valid(faro) else null)
	var o := vasca.global_position
	var per := fila.duplicate()
	per.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.global_position.distance_to(o) < y.global_position.distance_to(o))
	var k := 0
	for g: Node3D in per:
		var via := ((g.global_position - o) * Vector3(1, 0, 1)).normalized()
		var asse := Vector3.UP.cross(via).normalized()
		var mis: Vector3 = g.get_meta(&"misure")
		var p := GameState.player
		# (mai addosso a te)
		if is_instance_valid(p) and (g.global_position + via * mis.y).distance_to(p.global_position) < mis.y + 0.4:
			continue
		var base := g.global_basis
		var tw := g.create_tween()
		tw.tween_interval(0.12 * k)
		tw.tween_method(func(a: float) -> void: _inclina(g, base, asse, a, via, mis), 0.0, 1.0, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void: Audio.suona(&"gomma_cade", g.global_position))
		k += 1


## Si rovescia girando sul bordo della base: resta appoggiato a terra a ogni angolo.
func _inclina(g: Node3D, base: Basis, asse: Vector3, a: float, _via: Vector3, _mis: Vector3) -> void:
	if not g.has_meta(&"terra"):
		g.set_meta(&"terra", g.global_position)
	g.global_basis = Basis(asse, a * PI * 0.5) * base
	var cs := g.get_children().filter(func(c: Node) -> bool: return c is CollisionShape3D)[0] as CollisionShape3D
	var giu := INF
	for q in (cs.shape as ConvexPolygonShape3D).points:
		giu = minf(giu, (g.global_basis * q).y)
	var t: Vector3 = g.get_meta(&"terra")
	g.global_position = Vector3(t.x, t.y - giu, t.z)
