class_name NinnaNanna
extends Node3D
## «Fai finta di dormire» (docs/visione/reparti/risalita_fiume.md, 4). Metro 24 della Galleria: il carillon si scarica, la
## corrente si ferma, il pelo diventa uno specchio pieno di stelle. Poi il rosa, da sotto. Ti sdrai; se tieni fermo lo sguardo le
## palpebre si abbassano da sole e la vedi fra le ciglia: una mano sulla fronte, la ciambella che dondola come una culla, tre
## colpetti, l'asciugamano fino al mento. Se muovi gli occhi se ne accorge: smette, e ricomincia da capo, un tono più bassa e un
## po' più vicina. Due volte. Alla terza non canta più: si china, e gli occhi te li chiude lei, con la mano. Nero: ti ha rimesso
## a letto, si riparte dall'ingresso della Galleria (niente fauce e niente urlo: decisione 18, la presa che dice l'errore).
## Chi non tocca niente passa: è giusto così. Se spruzzi, sei sveglio.

signal cominciata
signal ricomincia(volta: int)
signal finita
signal presa

enum Fase { ATTESA, SPECCHIO, ARRIVA, MANO, CULLA, COLPETTI, COPERTA, VA_VIA, PRESA, FINITA }

## Quando comincia ogni fase (s dall'arrivo della corrente ferma, o dall'ultima volta che ha ricominciato).
const T_ARRIVA := 1.4
const T_MANO := 4.6
const T_CULLA := 6.0
const T_COLPETTI := 8.2
const T_COPERTA := 9.9
const T_VIA := 11.8
const T_FINE := 13.5
## La veglia: gradi al secondo dello sguardo che non contano, quanto sale per grado, quanto scende da sola, quanto pesa uno
## spruzzo; a che punto ti cerca con la pupilla e a che punto ricomincia.
const GRADI_LIBERI := 8.0
const GRADI_PIENI := 220.0
const SCENDE := 0.12
const SPRUZZO := 0.6
const CERCA := 0.35
const SVEGLIO := 0.7
const VOLTE := 2
## Il tetto (s dalla corrente ferma): qualunque cosa faccia il giocatore, la ciambella riparte. Le ninne nanne in più ci stanno
## dentro; la mano che chiude gli occhi ha i suoi secondi (T_CHIUDE e il nero) e poi, dalla volta dopo, non si ferma più.
const TETTO := 15.0
## La presa: dopo quanto la mano ti chiude gli occhi (s).
const T_CHIUDE := 1.5
const ROSA := Color(1.0, 0.36, 0.66)

@export var attiva := true

var casa: Node3D
var fiume: FiumeLento
var acqua: FiumeAcqua
var galleria: GalleriaNanna
var fase := Fase.ATTESA
var veglia := 0.0
## Quante volte ha ricominciato in questo passaggio.
var volta := 0
var t := 0.0
## Da quanto è ferma la corrente, e se ti ha già ripreso una volta (allora la volta dopo si passa comunque).
var da_ferma := 0.0
var gia_presa := false

var lei: MedusaAffacciata
var _braccio: BraccioDiLei
var _altro: BraccioDiLei
var _luce: OmniLight3D
var _telo: Node3D
var _telo_mesh: MeshInstance3D
var _su := 0.0
var _onda := 0.0
var _emersa := 0.0
var _mano := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _conto_sguardo := false
var _sdraiato := false
var _canto: Node
var _carillon: Node
var _palpebre := 0.0
var _colpetto := 0.0
var _suonati := {}
## Il lembo dell'asciugamano che entra dal bordo basso quando arriva al mento: chi guarda le stelle capisce senza abbassare gli occhi.
var _lembo: MeshInstance3D
const T_LEMBO := 11.1
const LEMBO_RESTA := 1.0


func prepara() -> void:
	_telo = (load("res://assets/fiume_stupore/asciugamano.glb") as PackedScene).instantiate() as Node3D
	_telo.name = "Asciugamano"
	_telo_mesh = _telo.find_children("*", "MeshInstance3D", true, false)[0]
	var m := (_telo_mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	_telo_mesh.mesh = _steso(_telo_mesh.mesh as ArrayMesh)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Color(0.35, 0.38, 1.0)
	m.emission_energy_multiplier = 0.0
	_telo_mesh.material_override = m
	_telo_mat = m
	# (sta sulla ciambella da prima che ci si salga: acceso col tasto compariva davanti agli occhi)
	fiume.get_node(^"Ciambella").add_child(_telo)
	fiume.fermate.append({"id": &"ninna", "tratto": &"Uscita", "s": GalleriaNanna.FERMATA_S, "durata": TETTO + 5.0, "giri": 99})   # (paracadute: la corrente riparte anche se la scena si inceppa)
	fiume.fermata.connect(_su_fermata)
	fiume.salito.connect(_forma.bind(0.0, 0.0))
	fiume.uscito.connect(func() -> void: create_tween().tween_method(_forma.bind(0.0), _su, 0.0, 0.5))      # (sceso tu, scivola giù al suo posto)


var _telo_mat: StandardMaterial3D


## L'asciugamano a riposo, steso sulla ciambella. Il modello lo dà piatto: i due angoli sporgevano di undici centimetri sull'acqua, rigidi come una
## tavola. Qui segue la gomma, giù dal bordo di fuori e un poco dentro il buco, con le pieghe più basse. Rimboccato («su») e ondeggiante restano
## quelli del modello.
static func _steso(m: ArrayMesh) -> ArrayMesh:
	if m.blend_shape_mode != Mesh.BLEND_SHAPE_MODE_NORMALIZED or m.get_surface_count() != 1:
		return m
	var dati := m.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var tangenti: Variant = dati[Mesh.ARRAY_TANGENT]
	var spostati := PackedVector3Array()
	spostati.resize(punti.size())
	var in_fuori := _profilo_gomma(1.0)
	var in_dentro := _profilo_gomma(-1.0)
	for i in punti.size():
		var v := punti[i]
		var fuori := Vector3(v.x, 0.0, v.z)
		var r := fuori.length()
		fuori /= r
		var k := absf(r - GOMMA_CIMA) / PASSO_GOMMA
		var tab := in_fuori if r >= GOMMA_CIMA else in_dentro
		var q := tab[mini(int(k), 88)].lerp(tab[mini(int(k) + 1, 89)], k - int(k))
		var gomma := (fuori * q.z + Vector3.UP * q.w).normalized()      # (la normale della gomma lì sotto)
		var lungo := gomma.cross(fuori.cross(Vector3.UP)).normalized()
		var piega := lerpf(0.42, 0.22, smoothstep(0.46, 0.66, r))
		punti[i] = fuori * q.x + Vector3.UP * q.y + gomma * maxf(v.y - TELO_PIANO, 0.0) * piega
		spostati[i] = punti[i] - v
		# la normale di una piega più bassa, girata con la gomma
		var n := normali[i]
		n = Vector3(n.x * piega, n.y, n.z * piega).normalized()
		normali[i] = _gira(n, fuori, gomma, lungo)
		if tangenti is PackedFloat32Array:
			var tg := _gira(Vector3(tangenti[i * 4], tangenti[i * 4 + 1], tangenti[i * 4 + 2]), fuori, gomma, lungo)
			tangenti[i * 4] = tg.x
			tangenti[i * 4 + 1] = tg.y
			tangenti[i * 4 + 2] = tg.z
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_NORMAL] = normali
	dati[Mesh.ARRAY_TANGENT] = tangenti
	var forme := m.surface_get_blend_shape_arrays(0)
	var nuova := ArrayMesh.new()
	nuova.blend_shape_mode = m.blend_shape_mode
	for k in m.get_blend_shape_count():
		nuova.add_blend_shape(m.get_blend_shape_name(k))
		# l'onda è uno scarto dal riposo: si sposta con lui, se no a coperta rimboccata tirava gli angoli
		if m.get_blend_shape_name(k) == &"onda":
			var o: PackedVector3Array = forme[k][Mesh.ARRAY_VERTEX]
			for i in o.size():
				o[i] += spostati[i]
			forme[k][Mesh.ARRAY_VERTEX] = o
	nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati, forme)
	return nuova


## La gomma della ciambella vista di taglio, misurata sul modello più tre o quattro millimetri: raggio e altezza della cima, quanto scende in fuori e
## verso il buco. TELO_PIANO è la quota della stoffa piatta nel modello dell'asciugamano.
const GOMMA_CIMA := 0.425
const GOMMA_ALTA := 0.338
const GOMMA_FUORI := 0.183
const GOMMA_DENTRO := 0.14
const GOMMA_GIU := 0.143
const TELO_PIANO := 0.326


## Il profilo della gomma, un passo ogni PASSO_GOMMA metri dalla cima: (raggio, altezza, e la normale: in fuori, in su). In [param verso] (+1 in fuori,
## -1 nel buco). Oltre il punto più largo la stoffa pende dritta.
const PASSO_GOMMA := 0.004


static func _profilo_gomma(verso: float) -> PackedVector4Array:
	var a := GOMMA_FUORI if verso > 0.0 else GOMMA_DENTRO
	var out := PackedVector4Array()
	var f := 0.0
	var pende := 0.0
	for k in 90:
		var n := Vector2(sin(f) / a, cos(f) / GOMMA_GIU).normalized()
		out.append(Vector4(GOMMA_CIMA + verso * a * sin(f), GOMMA_ALTA - GOMMA_GIU + GOMMA_GIU * cos(f) - pende, verso * n.x, n.y))
		if f < PI * 0.5:
			f = minf(f + PASSO_GOMMA / sqrt(pow(a * cos(f), 2.0) + pow(GOMMA_GIU * sin(f), 2.0)), PI * 0.5)
		else:
			pende += PASSO_GOMMA
	return out


## Una direzione del modello piatto (in su la stoffa, in fuori dal centro) portata sulla gomma.
static func _gira(d: Vector3, fuori: Vector3, gomma: Vector3, lungo: Vector3) -> Vector3:
	var di_lato := fuori.cross(Vector3.UP)
	return lungo * d.dot(fuori) + gomma * d.y + di_lato * d.dot(di_lato)


## Lei e la sua luce: create una volta, nascoste, mentre il giocatore è lontano (all'imbocco del ramo d'uscita).
func _crea_lei() -> void:
	if lei and is_instance_valid(lei):
		return
	lei = MedusaAffacciata.new()
	lei.name = "LeiDellaNanna"
	lei.model = LeiOblo.MODELLO
	lei.bell_material = LeiOblo.CAMPANA
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazione = &"affacciata"
	lei.gocce = false
	lei.visible = false
	add_child(lei)
	var sk := lei.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_braccio = BraccioDiLei.new()
	_braccio.name = "BraccioDestro"
	sk.add_child(_braccio)
	_altro = BraccioDiLei.new()
	_altro.name = "BraccioSinistro"
	_altro.lato = "L"
	sk.add_child(_altro)
	_luce = OmniLight3D.new()
	_luce.name = "LuceNannaRosa"
	_luce.light_color = ROSA
	_luce.light_energy = 0.0
	_luce.omni_range = 7.5
	_luce.omni_attenuation = 1.0
	_luce.light_volumetric_fog_energy = 2.0
	_luce.visible = false
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)


func in_corso() -> bool:
	return fase != Fase.ATTESA and fase != Fase.FINITA


func _process(_delta: float) -> void:
	if attiva and lei == null and fiume and fiume.a_bordo() and StringName(fiume.tratto.name) == &"Uscita":
		_crea_lei()


func _su_fermata(id: StringName, inizio: bool) -> void:
	if id != &"ninna" or not inizio:
		return
	if not attiva or fase == Fase.FINITA or gia_presa:
		fiume.riparti_dalla_fermata.call_deferred()
		return
	_crea_lei()
	volta = 0
	veglia = 0.0
	_suonati.clear()
	_vai(Fase.SPECCHIO)
	t = 0.0
	da_ferma = 0.0
	acqua.calma_in = 2.0
	acqua.calma_voluta = 1.0
	if casa.giostra:
		casa.giostra.lucina_di = &"nanna"
		casa.giostra.filo.ferma()
	_yaw = fiume.giocatore.yaw
	_pitch = fiume.giocatore.pitch
	var hud := fiume.giocatore.get_node_or_null(^"HUD") as Hud
	if hud:
		hud.mostra_comando("%s: sdraiati", [&"crouch"], 6.0)
	cominciata.emit()


func _vai(f: Fase) -> void:
	fase = f


## Un suono una volta sola per giro di ninna nanna.
func _una_volta(chiave: String, nome: StringName, dove: Vector3, db := 0.0, tono := 1.0) -> Node:
	if _suonati.has(chiave):
		return null
	_suonati[chiave] = true
	return Audio.suona(nome, dove, db, tono)


# --- dove sta tutto, rispetto alla ciambella ferma (davanti = verso dove andava la corrente) --------------------------

func _base() -> Transform3D:
	var c := fiume.ciambella()
	var d := fiume.tratto.direzione(fiume.s)
	return Transform3D(Basis.looking_at(d, Vector3.UP), c)


## Dove emerge: alla tua destra, fra la ciambella e l'isola; a ogni ninna nanna un po' più vicina.
func _posto_lei() -> Transform3D:
	var b := _base()
	# (le spalle nella posa «affacciata» stanno 1,37 m davanti all'origine del modello: il punto è quello delle spalle)
	# (davanti a destra: guardando le stelle ce l'hai nel terzo destro dell'occhio)
	var p := b * Vector3(1.0 - 0.07 * volta, 0.0, -0.78 + 0.05 * volta)
	var verso := (b * Vector3(-0.05, 0.0, 0.12)) - p
	verso.y = 0.0
	var o := Basis.looking_at(verso.normalized(), Vector3.UP, true)
	return Transform3D(o, p - o.z * SPALLE)


func _physics_process(delta: float) -> void:
	if not in_corso() or fiume.giocatore == null:
		return
	var p := fiume.giocatore
	t += delta
	da_ferma += delta
	if fase != Fase.PRESA and da_ferma >= TETTO:
		_finisci()
		return
	_guarda_lo_sguardo(p, delta)
	# la corrente, per due secondi, va all'indietro
	if fase == Fase.SPECCHIO and volta == 0 and t < 2.0:
		fiume.s -= 0.10 * delta * sin(PI * t / 2.0)
	if not _sdraiato and (Input.is_action_just_pressed(&"crouch") or t > 2.2):
		_sdraiati(p)
	if fase != Fase.PRESA:
		var nuova := Fase.SPECCHIO
		for q: Array in [[T_ARRIVA, Fase.ARRIVA], [T_MANO, Fase.MANO], [T_CULLA, Fase.CULLA], [T_COLPETTI, Fase.COLPETTI],
				[T_COPERTA, Fase.COPERTA], [T_VIA, Fase.VA_VIA]]:
			if t >= q[0]:
				nuova = q[1]
		_vai(nuova)
		if t >= T_FINE:
			_finisci()
			return
	_metti_la_luce(delta)
	_metti_lei(delta, p)
	_metti_il_telo(delta)
	_metti_il_lembo(p)
	_metti_le_palpebre(delta)
	_suoni()


func _sdraiati(p: Player) -> void:
	_sdraiato = true
	LanciaRiposta.metti(p, &"nanna")      # (se spruzzi torna su da sola, e sei sveglio)
	if casa.giostra:
		casa.giostra._verde_a(0.02, 1.5)
	fiume.sdraia(0.45, 0.22, 1.7)
	Audio.suona(&"vinile_stride", fiume.ciambella(), -6.0, 0.9)
	# gli occhi salgono da soli verso le stelle, se non li stai già tenendo in su
	var su := deg_to_rad(34.0)
	if p.pitch < su:
		_conto_sguardo = false
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			if fiume.giocatore:
				fiume.giocatore.set_look(fiume.giocatore.yaw, k), p.pitch, su, 1.7).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void: _conto_sguardo = true)
	else:
		_conto_sguardo = true


## La veglia: sale coi gradi al secondo dello sguardo (e con gli spruzzi), scende da sola.
func _guarda_lo_sguardo(p: Player, delta: float) -> void:
	var gradi := rad_to_deg(Vector2(angle_difference(_yaw, p.yaw), p.pitch - _pitch).length()) / maxf(delta, 0.0001)
	_yaw = p.yaw
	_pitch = p.pitch
	if fase == Fase.PRESA or fase == Fase.VA_VIA or not _conto_sguardo or t < T_ARRIVA + 0.8:
		veglia = maxf(0.0, veglia - SCENDE * delta)
		return
	veglia += maxf(0.0, gradi - GRADI_LIBERI) / GRADI_PIENI * delta * 1.6
	if p.water_pack and p.water_pack.is_spraying and p.water_pack.flow > 0.05:
		veglia += SPRUZZO * delta / 0.25
	veglia = clampf(veglia - SCENDE * delta, 0.0, 1.0)
	if veglia >= SVEGLIO:
		_se_ne_accorge()


## Non attacca: smette, e ricomincia la ninna nanna da capo, con pazienza. Alla terza no.
func _se_ne_accorge() -> void:
	veglia = 0.2
	if _canto and is_instance_valid(_canto):
		Audio.dissolvi(_canto, 0.12)
	if volta >= VOLTE:
		_prendi()
		return
	volta += 1
	# (la mano si ferma a mezz'aria, un respiro di silenzio, poi da capo)
	t = T_ARRIVA + 1.6
	_suonati.erase("canto")
	_suonati.erase("colpetti")
	_suonati.erase("mano")
	_suonati.erase("telo")
	ricomincia.emit(volta)


func _prendi() -> void:
	_vai(Fase.PRESA)
	t = 0.0
	gia_presa = true
	presa.emit()
	var velo := Dissolvenza.di(get_tree())
	# un secondo di silenzio con la mano ferma; poi scende
	await get_tree().create_timer(T_CHIUDE - 0.35, false).timeout
	if not is_inside_tree():
		return
	Audio.suona(&"lei_mano_vinile", fiume.ciambella(), -8.0, 0.8)
	Vibrazione.vibra(0.25, 0.1, 0.9, "nanna")
	await get_tree().create_timer(0.85, false).timeout
	if not is_inside_tree():
		return
	await velo.scurisci(0.35)
	Audio.suona(&"tre_colpetti", fiume.ciambella(), 0.0, 0.92)
	GameState.morti_totali += 1
	GameState.salva_contatori()
	# ti rimette a posto: di nuovo sulla ciambella, all'ingresso della Galleria, senza ricaricare niente
	_via_tutto()
	fase = Fase.ATTESA
	fiume.ricomincia_da(&"Uscita", 8.0)
	await get_tree().create_timer(2.2, false).timeout
	if is_inside_tree():
		velo.schiarisci(1.2)


func _finisci() -> void:
	fase = Fase.FINITA
	_via_tutto(true)
	fiume.rialza(2.0)
	fiume.riparti_dalla_fermata()
	finita.emit()


## Tutto com'era prima di lei; con [param col_telo] l'asciugamano ti resta addosso.
func _via_tutto(col_telo := false) -> void:
	LanciaRiposta.togli(fiume.giocatore, &"nanna")
	if casa.giostra and fiume.a_bordo():
		casa.giostra._verde_a(0.08, 2.0)
	acqua.calma_voluta = FiumeGiostra.CALMA_GALLERIA if fiume.a_bordo() else 0.0
	acqua.corpo(FiumeAcqua.Massa.TERZO, Vector3.ZERO, 0.0, 0.0)
	_sdraiato = false
	_conto_sguardo = false
	_emersa = 0.0
	_mano = 0.0
	if lei:
		lei.visible = false
	if _luce:
		_luce.visible = false
		_luce.light_energy = 0.0
		AcquaDiLei.fai_brillare(_luce, false, fiume.ciambella().y)
	Lente.palpebre(0.0, 0.8)
	_palpebre = 0.0
	fiume.pesa(&"lei", Vector3.ZERO, 0.0)
	if _lembo and is_instance_valid(_lembo):
		_lembo.queue_free()
	_lembo = null
	if not col_telo:
		_forma(0.0, 0.0)
	if casa.giostra and casa.giostra.lucina_di == &"nanna":
		casa.giostra.lucina_di = &""


## Se si esce a metà (al titolo dalla pausa) gli occhi si riaprono: se no restavano socchiusi anche nella partita dopo.
func _exit_tree() -> void:
	Lente.palpebre(0.0, 0.0)


# --- quello che si vede --------------------------------------------------------------------------------------------

## La sua luce: arriva da lontano, sotto le stelle riflesse, e si ferma sotto di lei.
func _metti_la_luce(delta: float) -> void:
	_luce.visible = true
	var b := _base()
	var k := smoothstep(T_ARRIVA - 0.8, T_MANO - 1.2, t) if fase != Fase.VA_VIA else 1.0 - smoothstep(T_VIA + 0.6, T_FINE, t)
	if volta > 0 and fase != Fase.VA_VIA:
		k = 1.0
	var lontano := b * Vector3(0.35, -0.42, -15.0)
	var qui := _posto_lei() * Vector3(0.30, lerpf(-0.45, 0.98, _emersa), 1.98)
	_luce.global_position = lontano.lerp(qui, ease(k, -1.8))
	var voluta := lerpf(0.5, 1.3, k) * lerpf(1.0, 0.36, _emersa) * (1.0 + 0.10 * sin(t * 2.1))
	if fase == Fase.PRESA:
		voluta *= 0.8
	elif t < T_ARRIVA - 0.8 and volta == 0:
		voluta = 0.0
	_luce.light_energy = move_toward(_luce.light_energy, voluta, delta * 1.2)
	AcquaDiLei.fai_brillare(_luce, _emersa < 0.4, b.origin.y)
	acqua.corpo(FiumeAcqua.Massa.TERZO, _luce.global_position, 0.5, 0.03 * k * (1.0 - _emersa) + 0.015 * _emersa, b.basis.z * -1.0)


func _metti_lei(delta: float, p: Player) -> void:
	var fuori := fase in [Fase.MANO, Fase.CULLA, Fase.COLPETTI, Fase.COPERTA, Fase.PRESA]
	if t > T_MANO - 1.3 and fase == Fase.ARRIVA:
		fuori = true
	_emersa = move_toward(_emersa, 1.0 if fuori else 0.0, delta / (1.3 if fase != Fase.PRESA else 0.3))
	lei.visible = _emersa > 0.001
	var posto := _posto_lei()
	var e := smoothstep(0.0, 1.0, _emersa)
	# (l'altezza: nella posa «affacciata» l'origine sta al livello del bordo a cui si aggrappa)
	posto.origin.y += lerpf(-ALTA - 1.25, -ALTA, e)
	var chiude := smoothstep(T_CHIUDE - 0.4, T_CHIUDE + 0.55, t) if fase == Fase.PRESA else 0.0
	if fase == Fase.PRESA:
		# si china su di te, piano
		var su := p.get_eye_position()
		posto.origin = posto.origin.lerp(Vector3(su.x, posto.origin.y - 0.06, su.z) - posto.basis.z * (SPALLE + 0.55), smoothstep(0.0, 2.2, t) * 0.4)
	lei.global_transform = posto
	# la mano: esce gocciolando, passa sulla fronte da destra a sinistra, resta; poi i colpetti; poi tira su l'asciugamano
	var b := _base()
	var occhi := p.get_eye_position()
	var voglio := 1.0 if fuori and _emersa > 0.55 else 0.0
	_mano = move_toward(_mano, voglio, delta / 0.9)
	var m := smoothstep(0.0, 1.0, _mano)
	var avanti := -b.basis.z
	var destra := b.basis.x
	var fronte := occhi + avanti * 0.21 + Vector3.UP * 0.16
	var sulla_fronte := fronte + destra * (0.26 - 0.15 * smoothstep(T_MANO + 0.4, T_CULLA + 0.6, t)
			+ 0.035 * sin((t - T_CULLA) * TAU * 0.35))
	var sul_petto := b * Vector3(0.20, 0.50 + 0.07 * _colpetto, -0.30)
	var al_telo := b * Vector3(0.16, lerpf(0.52, 0.47, _su), lerpf(-0.62, 0.02, _su))
	var kp := smoothstep(T_COLPETTI - 0.7, T_COLPETTI, t)
	var kt := smoothstep(T_COPERTA - 0.5, T_COPERTA, t)
	if fase == Fase.PRESA:
		kp = 0.0
		kt = 0.0
	_braccio.polso = sulla_fronte.lerp(sul_petto, kp).lerp(al_telo, kt).lerp(occhi + avanti * 0.075 + destra * 0.10 + Vector3.UP * 0.02, chiude)
	_braccio.dita = (-destra + avanti * 0.15 + Vector3.DOWN * 0.05).lerp(-destra * 0.8 + avanti * 0.4 + Vector3.DOWN * 0.25, maxf(kp, kt)).normalized()
	_braccio.dorso = (Vector3.UP * 0.75 + avanti * 0.65).lerp(Vector3.UP, maxf(kp, kt)).lerp(avanti + Vector3.UP * 0.35, chiude).normalized()
	# (il gomito basso e in fuori: l'occhio di lei resta scoperto)
	_braccio.gomito = (destra * 0.5 + avanti * 0.5 - Vector3.UP * 0.7).normalized()
	_braccio.chiuse = lerpf(0.12, 0.75, kt)
	_braccio.forza = m
	# l'altra mano sul bordo, vicino ai tuoi piedi
	_altro.polso = b * Vector3(0.36, 0.37, -0.62)
	_altro.dita = (-destra * 0.8 + Vector3.DOWN * 0.5).normalized()
	_altro.dorso = (Vector3.UP + destra * 0.5).normalized()
	_altro.gomito = (destra + Vector3.UP * 0.3).normalized()
	_altro.chiuse = 0.35
	_altro.forza = smoothstep(0.35, 0.9, _emersa)
	# la culla
	if fase in [Fase.CULLA, Fase.COLPETTI, Fase.COPERTA]:
		fiume.pesa(&"lei", destra, 1.2 + 4.0 * sin((t - T_CULLA) * TAU * 0.35))
	elif fase != Fase.PRESA:
		fiume.pesa(&"lei", destra, 2.2 * _emersa)
	# la pupilla: finché dormi guarda il cuscino di stelle, se ti muovi ti cerca
	lei.sguardo_in_ritardo = veglia < CERCA


## Nella posa «affacciata» le spalle stanno 1,37 m davanti all'origine e l'occhio a 1,62 m d'altezza: qui l'occhio sta a 68 cm
## dal pelo, l'acqua le arriva alle spalle, e tu la guardi da sotto.
const SPALLE := 1.37
const ALTA := 0.94


func _metti_il_telo(delta: float) -> void:
	if fase == Fase.COPERTA:
		_su = move_toward(_su, 1.0, delta / 1.5)
	_onda = sin(PI * _su)
	_forma(smoothstep(0.0, 1.0, _su), _onda * 0.6)
	_telo_mat.emission_energy_multiplier = 0.30


func _forma(su: float, onda: float) -> void:
	_su = su if su == 0.0 else _su
	var i := _telo_mesh.find_blend_shape_by_name("su")
	var j := _telo_mesh.find_blend_shape_by_name("onda")
	if i >= 0:
		_telo_mesh.set_blend_shape_value(i, su)
	if j >= 0:
		_telo_mesh.set_blend_shape_value(j, onda)


## Sale in 0,35 s, resta [constant LEMBO_RESTA] s e scende con la mano che se ne va.
func _metti_il_lembo(p: Player) -> void:
	var k := smoothstep(T_LEMBO, T_LEMBO + 0.35, t) * (1.0 - smoothstep(T_LEMBO + 0.35 + LEMBO_RESTA, T_LEMBO + 0.95 + LEMBO_RESTA, t))
	if fase == Fase.PRESA:
		k = 0.0
	if _lembo == null:
		if k <= 0.0:
			return
		_lembo = MeshInstance3D.new()
		_lembo.name = "LemboAsciugamano"
		_lembo.mesh = QuadMesh.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fiume/lembo_asciugamano.gdshader")
		m.set_shader_parameter(&"spugna", _telo_mat.albedo_texture)
		_lembo.material_override = m
		_lembo.set_meta(&"risveglio_ignora", true)
		p.camera.add_child(_lembo)
	_lembo.visible = k > 0.001
	if not _lembo.visible:
		return
	# (due dita dentro il bordo basso, qualunque sia il campo visivo)
	var basso := tan(deg_to_rad(p.camera.fov * 0.5)) * 0.2
	(_lembo.mesh as QuadMesh).size = Vector2(1.0, 0.2)
	_lembo.position = Vector3(0.0, -basso - 0.1 + lerpf(-0.02, 0.062, k) + 0.003 * sin(t * 2.1), -0.2)
	(_lembo.material_override as ShaderMaterial).set_shader_parameter(&"forza", minf(k * 1.5, 1.0))


## Fermo, le palpebre scendono da sole; se ti muovi si riaprono. Mai chiuse del tutto: la vedi fra le ciglia.
func _metti_le_palpebre(delta: float) -> void:
	var vuole := 0.0
	if _sdraiato and fase != Fase.PRESA and fase != Fase.VA_VIA:
		vuole = 0.20 + 0.26 * smoothstep(T_ARRIVA, T_CULLA, t)
		vuole *= 1.0 - smoothstep(0.05, 0.4, veglia)
	_palpebre = move_toward(_palpebre, vuole, delta * (0.22 if vuole > _palpebre else 1.6))
	if fase == Fase.PRESA:
		_palpebre = maxf(_palpebre, smoothstep(T_CHIUDE, T_CHIUDE + 0.5, t))
	Lente.palpebre(_palpebre, 0.0)


func _suoni() -> void:
	var dove := _luce.global_position
	if t > T_ARRIVA + 0.6 and fase != Fase.PRESA and fase != Fase.VA_VIA:
		var n := _una_volta("canto", [&"lei_ninna_a", &"lei_ninna_b", &"lei_ninna_c"][volta], dove, 0.0)
		if n:
			_canto = n
	if fase == Fase.MANO:
		_una_volta("mano", &"lei_mano_vinile", dove, -2.0)
	if fase == Fase.COLPETTI:
		_una_volta("colpetti", &"tre_colpetti", fiume.ciambella(), 0.0)
		var c := fmod(t - T_COLPETTI, 0.55) / 0.55
		_colpetto = absf(cos(c * PI)) if t - T_COLPETTI < 1.65 else 1.0
	if fase == Fase.COPERTA:
		_una_volta("telo", &"asciugamano", fiume.ciambella(), 0.0)
