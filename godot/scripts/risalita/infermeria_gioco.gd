extends Node3D
## L'infermeria nel gioco (aspetto B, "per bambini del parco", scelta dell'utente del 19 ottobre),
## dopo l'approdo del fiume lento (GDD, "Allungare il capitolo"; logica approvata il 18 ottobre in
## docs/proposte/fiume_infermeria/nota_logica.md). La stanza è quella della proposta approvata
## (proposte/infermeria_aspetto/infermeria_aspetto.gd), con la logica di enigma-logica:
## 1. il pulsante del parco sotto il negatoscopio, colpito col getto (WaterButton, il lampeggiante
##    giallo lampeggia finché non lo colpisci, poi verde fisso): il negatoscopio smette di sfarfallare;
## 2. la Polaroid del medico sulla scrivania mostra lo schedario col cassetto dall'adesivo rosa; quel
##    cassetto (CassettoSchedario) ha l'adesivo e uno schizzo della melma viola di Jilly, e dentro la radiografia;
## 3. la radiografia sul negatoscopio (E): i puntini rosa nelle ossa dell'agnello, 4, 1 e 7;
## 4. la cassaforte nel muro est (CassaforteRotelle, rotelle testa, corpo, coda): dentro la keycard 1 e
##    la Polaroid della pecora.
## Un checkpoint dopo ogni passo (luce, radiografia presa, radiografia appoggiata).
## Coordinate: la stanza va da -L a L in X e Z, alta H; si entra dalla porta a sud (+Z, dalla zona del
## personale) e si esce dalla porta a nord (-Z) verso la scala di servizio.

const DIR := "res://assets/infermeria/"
const TEX := "res://assets/infermeria/texture/"
const L := MisureStanze.INFERMERIA_L
const H := 3.0
const FASCIA := 1.5
## Il vano della cassaforte nel muro est (centro sul filo del muro) e la sua misura.
const CASSA := Vector3(3.2, 1.3, -1.05)
const VANO := 0.5
## Le porte: [x del centro, larghezza del vano].
const PORTA_SUD := MisureStanze.INFERMERIA_PORTA_SUD
const PORTA_NORD := MisureStanze.INFERMERIA_PORTA_NORD
const LARGO_PORTA := 1.0
## Secondi per aprire la porta nord col pulsantone (il suono della porta del ponte dura 3,4 s).
const DURATA_APERTURA_NORD := 2.6
## Quanto l'anta nord, aprendosi, resta lontana dal giocatore (m).
const MARGINE_ANTA := 0.05
## Lo strato di disegno delle lampade d'emergenza (vedi [method _luci]).
const STRATO_LAMPADA := 1 << 17
## Ordine dei checkpoint dei passi (tra l'approdo e il magazzino).
@export var ordine_checkpoint := 120
## La luce dopo il pulsante. Vero (A, scelta dell'utente del 25 ottobre: resta buia): la luce principale è lo schermo
## acceso (la sua luce sulla scrivania è debole e stretta) più il faretto della cassaforte. Falso (B, scartata): il
## negatoscopio acceso illumina la stanza con la sua luce larga.
@export var buia_dopo_pulsante := true

var mat_piastrelle: Material
var mat_muro: Material
var mat_pavimento: Material
var mat_soffitto: Material

var interruttore: WaterButton
var negatoscopio: Negatoscopio
var cassaforte: CassaforteRotelle
var cassetti: Array[CassettoSchedario] = []
var keycard: Pickup
## I listelli a metà muro (dimensione, centro, materiale): si mettono alla fine, interrotti dove sul muro c'è
## appeso qualcosa (prima passavano dentro la giraffa, il pulsante, la cassetta del pronto soccorso, il cartellone)
var _listelli := []
var radiografia: Pickup

## Vero quando la porta nord è aperta (o si sta aprendo).
var porta_nord_aperta := false
# L'apertura col pulsantone in corso: da 0 a 1 (-1: ferma), le misure e il centro dell'anta, il suo suono.
var _apertura_nord := -1.0
var _misure_anta_nord := Vector3.ZERO
var _centro_anta_nord := Vector3.ZERO
var _suono_nord: AudioStreamPlayer3D

## «La porta in due tempi» (24 dicembre): il pulsante la apre di un palmo, sulla catenella; la keycard la spalanca.
static var due_tempi := true
## «La riga di marea»: la stanza si è riempita d'acqua fino a [constant MAREA] m.
static var marea := true
const MAREA := 1.12
## Il centro della grata nel pavimento (PozzettoInfermeria).
const GRATA := Vector3(0.9, 0.0, 1.35)
const GRADI_CATENELLA := 14.0
## La luce della stanza (0-1): la abbassa SalaAttesa quando manca la corrente.
var corrente := 1.0
var sala_attesa: SalaAttesa
var pozzetto: PozzettoInfermeria
var sedia_medico: Node3D
var fonendoscopio: Node3D
var orsetto: Node3D
var tenda: Node3D
var lenzuolo: Node3D
var orecchio: OrecchioInfermeria
var turno: TurnoInfermeria

var _collisioni: StaticBody3D
## Il cardine dell'anta della porta nord.
var _anta_nord: Node3D
var _vetro_lampeggiante: StandardMaterial3D
var _luce_lampeggiante: OmniLight3D
var _t := 0.0


## Vero: _ready non costruisce niente, lo fa [method costruisci_a_pezzi] un passo per fotogramma (la Risalita
## caricata a gioco avviato: tutta insieme l'infermeria fermava il gioco 275 ms).
var costruzione_a_pezzi := false
var costruita := false
## Quanto si costruisce di fila in un fotogramma (µs): 0, un passo solo. Ripartendo, a schermo nero, di più (RisalitaGioco).
var _pezzo_us := 0
var _t_pezzo := 0


func _ready() -> void:
	if not costruzione_a_pezzi:
		_costruisci()


## Costruisce l'infermeria un passo per fotogramma: il nodo va messo nella scena con [member costruzione_a_pezzi]
## vero, poi si aspetta questa.
func costruisci_a_pezzi() -> void:
	if not costruita:
		_t_pezzo = Time.get_ticks_usec()
		await _costruisci()


## Nella costruzione a pezzi, il passo dopo al fotogramma dopo. Altrimenti niente (tutto nello stesso fotogramma).
func _pausa() -> void:
	if costruzione_a_pezzi and Time.get_ticks_usec() - _t_pezzo >= _pezzo_us:
		# (tolta dalla scena a metà, per esempio cambiando partenza F9: aspetta di rientrarci; se intanto viene liberata,
		# la costruzione finisce lì, senza errori)
		if not is_inside_tree():
			await tree_entered
		await get_tree().process_frame
		# (anche dopo: la partenza può cambiare proprio in quel fotogramma, e il pezzo che segue chiede i posti nel mondo)
		if not is_inside_tree():
			await tree_entered
		_t_pezzo = Time.get_ticks_usec()


func _costruisci() -> void:
	seed(1019)
	mat_piastrelle = _mat("piastrelle_piccole", Color(0.7, 0.92, 0.85), 1.2)
	mat_muro = _mat("intonaco", Color(1.0, 0.8, 0.84), 0.5)
	mat_pavimento = _mat("graniglia_colorata", Color(0.80, 0.80, 0.80) if marea else Color.WHITE, 2.0 if marea else 0.7)
	mat_soffitto = _mat("intonaco", Color(0.7, 0.7, 0.68), 0.4)
	_collisioni = StaticBody3D.new()
	_collisioni.name = "Collisioni"
	add_child(_collisioni)
	_stanza()
	await _pausa()
	_arredi()
	await _pausa()
	_negatoscopio()
	await _pausa()
	_schedari()
	await _pausa()
	_cassaforte()
	await _pausa()
	_luci()
	await _pausa()
	_bambini()
	await _pausa()
	if SalaAttesa.attiva:
		sala_attesa = SalaAttesa.new()
		sala_attesa.name = "SalaAttesa"
		add_child(sala_attesa)
		sala_attesa.costruisci(self)
		pozzetto = PozzettoInfermeria.new()
		pozzetto.name = "Pozzetto"
		pozzetto.position = GRATA
		add_child(pozzetto)
		pozzetto.costruisci(self, _mat("intonaco", Color(0.30, 0.33, 0.33), 1.0), negatoscopio, cassaforte)
		if OrecchioInfermeria.ascolto:
			orecchio = OrecchioInfermeria.new()
			orecchio.name = "Orecchio"
			add_child(orecchio)
			orecchio.costruisci(self, sala_attesa)
		if TurnoInfermeria.attivo:
			turno = TurnoInfermeria.new()
			turno.name = "Turno"
			add_child(turno)
			turno.costruisci(self, sala_attesa)
		await _pausa()
	_metti_listelli()
	if marea:
		_riga_di_marea()
	_spiraglio()
	_checkpoint()
	_marker()
	_nebbia_viola()
	# le cose delle altre squadre (innesti/LEGGIMI.md)
	for passo: Callable in Innesti.passi(self, &"infermeria"):
		await _pausa()
		passo.call()
	costruita = true


## La nebbia viola in tutta la stanza (scelta dell'utente del 29 ottobre): la zona va da muro a muro e dal pavimento
## al soffitto, quindi sale passando le porte; l'alone dalle lampade dell'infermeria.
func _nebbia_viola() -> void:
	var z := ZonaNebbiaViola.new()
	z.name = "NebbiaViola"
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(2 * L, H, 2 * L)
	cs.shape = b
	cs.position = Vector3(0, H * 0.5, 0)
	z.add_child(cs)
	z.quota = global_position.y
	if marea:
		z.aria = 0.35
		z.alone = 0.6
	add_child(z)


# --- materiali e aiuti -----------------------------------------------------------------------------

func _mat(nome: String, tinta: Color, scala: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + nome + "_col.jpg")
	m.albedo_color = tinta
	m.normal_enabled = true
	m.normal_texture = load(TEX + nome + "_nrm.jpg")
	m.roughness_texture = load(TEX + nome + "_rgh.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scala
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _colore(c: Color, metallo := 0.0, ruvido := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallo
	m.roughness = ruvido
	return m


func _box(size: Vector3, pos: Vector3, m: Material, padre: Node3D = self, collisione := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	padre.add_child(mi)
	if collisione:
		_forma(size, padre.transform * pos if padre != self else pos)
	return mi


func _forma(size: Vector3, pos: Vector3, rot_y := 0.0) -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	f.shape = b
	f.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y)), pos)
	_collisioni.add_child(f)


func _quad(size: Vector2, pos: Vector3, rot: Vector3, m: Material, padre: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi


## I listelli lungo i muri, interrotti (2 cm di margine) dove li attraversa qualcosa appeso o appoggiato al muro.
func _metti_listelli() -> void:
	var altri: Array[AABB] = []
	for c in get_children():
		if c is CollisionObject3D or c is Light3D:
			continue
		var b := _box_di(c)
		if b.size != Vector3.ZERO:
			altri.append(b)
	for li in _listelli:
		var size: Vector3 = li[0]
		var centro: Vector3 = li[1]
		var asse := 0 if size.x > size.z else 2   # lungo x (muri nord e sud) o lungo z (ovest ed est)
		var box := AABB(centro - size * 0.5, size)
		var tagli := []
		for b in altri:
			var i := box.grow(-0.002).intersection(b)
			if i.size.x > 0.0 and i.size.y > 0.0 and i.size.z > 0.0:
				tagli.append([b.position[asse] - 0.02, b.end[asse] + 0.02])
		tagli.sort_custom(func(p, q): return p[0] < q[0])
		var da := box.position[asse]
		for t in tagli + [[box.end[asse], box.end[asse]]]:
			var a: float = da
			var fine: float = minf(t[0], box.end[asse])
			if fine - a > 0.03:
				var s := size
				var c := centro
				s[asse] = fine - a
				c[asse] = (a + fine) * 0.5
				_box(s, c, li[2]).name = "Listello"
			da = maxf(da, t[1])


## La collisione (una scatola) di un modello messo con _metti: il box delle sue mesh, nelle coordinate della stanza.
func _forma_di(n: Node3D) -> void:
	var b := _box_di(n)
	_forma(b.size, b.get_center())


## Il box delle mesh di [param n] nelle coordinate della stanza.
func _box_di(n: Node) -> AABB:
	var b := AABB()
	var primo := true
	for mi in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var k: Node = mi
		while k != self and k != null:
			xf = (k as Node3D).transform * xf
			k = k.get_parent()
		var bb: AABB = xf * (mi as MeshInstance3D).get_aabb()
		b = bb if primo else b.merge(bb)
		primo = false
	return b


## Un modello dell'infermeria nell'aspetto B (o quello uguale nei due aspetti).
func _metti(nome: String, pos: Vector3, rot_y := 0.0) -> Node3D:
	var p := DIR + nome + "_B.glb"
	if not ResourceLoader.exists(p):
		p = DIR + nome + "_N.glb"
	if not ResourceLoader.exists(p):
		p = DIR + nome + ".glb"
	var n: Node3D = (load(p) as PackedScene).instantiate()
	n.position = pos
	n.rotation_degrees.y = rot_y
	add_child(n)
	return n


func _tingi(n: Node3D, c: Color) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var s := m.mesh.surface_get_material(i) as StandardMaterial3D
			if s:
				s = s.duplicate()
				s.albedo_color = c
				m.set_surface_override_material(i, s)


func _luce(pos: Vector3, colore: Color, energia: float, raggio: float, ombre := true) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = colore
	o.light_energy = energia
	o.omni_range = raggio
	o.omni_attenuation = 1.2
	o.shadow_enabled = ombre
	o.set_meta(&"risveglio_ignora", true)
	# (la lampada rossa sopra la porta sud arrivava dalla porta al cartello delle pozze nel corridoio del personale: i
	# quadratini devono restare dei colori delle pozze)
	Strati.maschera_luce(o, 0xFFFFF & ~CartelloPozze.STRATO)
	add_child(o)
	return o


# --- la stanza -------------------------------------------------------------------------------------

func _stanza() -> void:
	if SalaAttesa.attiva:
		# (col buco della grata, PozzettoInfermeria: si vede solo; si cammina su tutto)
		var a := L + 0.1
		var h := PozzettoInfermeria.LATO * 0.5 + 0.03
		var x0 := GRATA.x - h
		var x1 := GRATA.x + h
		var z0 := GRATA.z - h
		var z1 := GRATA.z + h
		for r in [[-a, a, -a, z0], [-a, a, z1, a], [-a, x0, z0, z1], [x1, a, z0, z1]]:
			_box(Vector3(r[1] - r[0], 0.1, r[3] - r[2]), Vector3((r[0] + r[1]) * 0.5, -0.05, (r[2] + r[3]) * 0.5), mat_pavimento).name = "Pavimento"
		_forma(Vector3(2 * L + 0.2, 0.1, 2 * L + 0.2), Vector3(0, -0.05, 0))
	else:
		_box(Vector3(2 * L + 0.2, 0.1, 2 * L + 0.2), Vector3(0, -0.05, 0), mat_pavimento, self, true)
	_box(Vector3(2 * L + 0.2, 0.1, 2 * L + 0.2), Vector3(0, H + 0.05, 0), mat_soffitto, self, true)
	var listello := _colore(Color(0.55, 0.75, 0.9), 0.0, 0.4)
	# nord e sud, con il vano della porta; ovest pieno; est col vano della cassaforte
	for lato in [-1.0, 1.0]:
		var z: float = lato * (L + 0.05)
		var xp: float = PORTA_SUD if lato > 0.0 else PORTA_NORD
		var a := xp - LARGO_PORTA * 0.5
		var b := xp + LARGO_PORTA * 0.5
		for seg in [[-L - 0.1, a], [b, L + 0.1]]:
			var w: float = seg[1] - seg[0]
			var cx: float = (seg[0] + seg[1]) * 0.5
			_box(Vector3(w, FASCIA, 0.1), Vector3(cx, FASCIA * 0.5, z), mat_piastrelle)
			_box(Vector3(w, H - FASCIA, 0.1), Vector3(cx, FASCIA + (H - FASCIA) * 0.5, z), mat_muro)
			_listelli.append([Vector3(w, 0.05, 0.04), Vector3(cx, FASCIA, z - lato * 0.07), listello])
			_forma(Vector3(w, H, 0.1), Vector3(cx, H * 0.5, z))
		# sopra la porta
		_box(Vector3(LARGO_PORTA, H - 2.15, 0.1), Vector3(xp, 2.15 + (H - 2.15) * 0.5, z), mat_muro, self, true)
		var cardine := _telaio(Vector3(xp, 0, z - lato * 0.05), 0.0 if lato < 0.0 else 180.0, lato < 0.0)
		if lato < 0.0:
			_anta_nord = cardine
	_box(Vector3(0.1, FASCIA, 2 * L), Vector3(-L - 0.05, FASCIA * 0.5, 0), mat_piastrelle)
	_box(Vector3(0.1, H - FASCIA, 2 * L), Vector3(-L - 0.05, FASCIA + (H - FASCIA) * 0.5, 0), mat_muro)
	_listelli.append([Vector3(0.04, 0.05, 2 * L), Vector3(-L + 0.02, FASCIA, 0), listello])
	_forma(Vector3(0.1, H, 2 * L), Vector3(-L - 0.05, H * 0.5, 0))
	_muro_col_vano(L + 0.05, 0.0, FASCIA, mat_piastrelle)
	_muro_col_vano(L + 0.05, FASCIA, H, mat_muro)
	_muro_col_vano(L + 0.03, FASCIA - 0.025, FASCIA + 0.025, listello, 0.04, true)
	_forma(Vector3(0.1, H, 2 * L), Vector3(L + 0.05 + 0.31, H * 0.5, 0))   # dietro al vano: il fondo è a 30 cm
	for z in [[-L, CASSA.z - VANO * 0.5], [CASSA.z + VANO * 0.5, L]]:
		_forma(Vector3(0.1, H, z[1] - z[0]), Vector3(L + 0.05, H * 0.5, (z[0] + z[1]) * 0.5))
	# la plafoniera a neon spenta (manca la corrente)
	var pf := _box(Vector3(1.25, 0.08, 0.32), Vector3(0.0, H - 0.04, -0.4), _colore(Color(0.8, 0.8, 0.78), 0.2, 0.5))
	pf.name = "Plafoniera"
	_box(Vector3(1.18, 0.01, 0.26), Vector3(0.0, H - 0.085, -0.4), _colore(Color(0.6, 0.62, 0.6), 0.0, 0.3))


func _muro_col_vano(x: float, y0: float, y1: float, m: Material, spessore := 0.1, listello := false) -> void:
	var z0 := CASSA.z - VANO * 0.5
	var z1 := CASSA.z + VANO * 0.5
	var v0 := CASSA.y - VANO * 0.5
	var v1 := CASSA.y + VANO * 0.5
	var pezzi := [[-L, z0, y0, y1], [z1, L, y0, y1]]
	if v0 > y0:
		pezzi.append([z0, z1, y0, minf(v0, y1)])
	if v1 < y1:
		pezzi.append([z0, z1, maxf(v1, y0), y1])
	for p in pezzi:
		var a: float = p[0]
		var b: float = p[1]
		var lo: float = p[2]
		var hi: float = p[3]
		if b - a > 0.001 and hi - lo > 0.001:
			if listello:
				_listelli.append([Vector3(spessore, hi - lo, b - a), Vector3(x, (lo + hi) * 0.5, (a + b) * 0.5), m])
			else:
				_box(Vector3(spessore, hi - lo, b - a), Vector3(x, (lo + hi) * 0.5, (a + b) * 0.5), m)


## Il telaio della porta di servizio e l'anta aperta, appoggiata al muro dentro la stanza. Con [param chiusa] (la porta
## nord) l'anta parte chiusa nel telaio, con la sua collisione che si muove con lei, e si apre col pulsantone
## ([method _apri_porta_nord]). Restituisce il cardine dell'anta.
func _telaio(pos: Vector3, rot: float, chiusa := false) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot
	add_child(n)
	var telaio := _colore(Color(0.3, 0.32, 0.31), 0.6, 0.5)
	var anta := _colore(Color(0.98, 0.95, 0.82), 0.3, 0.55)
	for lato in [-1.0, 1.0]:
		_box(Vector3(0.06, 2.15, 0.14), Vector3(lato * (LARGO_PORTA * 0.5 - 0.03), 1.075, 0.0), telaio, n)
	_box(Vector3(LARGO_PORTA, 0.06, 0.14), Vector3(0, 2.12, 0.0), telaio, n)
	# l'anta spalancata fino al muro (180 gradi) verso dentro, sui cardini a destra: parallela al muro, 7 cm dentro la
	# stanza, con la maniglia fra l'anta e il muro, e la sua collisione (prima ci si passava attraverso). A 100 gradi lo
	# spessore sporgeva 4,9 cm nel vano dal lato dei cardini e il giocatore passava con 4 cm (controllo dei varchi di
	# grafica, 23 ottobre). I cardini stanno sul bordo del vano, all'angolo dello stipite verso la stanza: l'anta aperta
	# resta tutta fuori dal vano (con i cardini 6 cm più dentro, sulla faccia dello stipite, il suo bordo lasciava 9 cm),
	# e il passaggio è il vano intero, 0,5 m per lato dall'asse
	var cardine := Node3D.new()
	cardine.position = Vector3(LARGO_PORTA * 0.5, 0, 0.07)
	cardine.rotation_degrees.y = 180.0
	n.add_child(cardine)
	# la porta nord chiusa: l'anta sta fra gli stipiti (filo interno a 0,44 m dall'asse, 2 mm di gioco per lato) e sotto la
	# traversa (5 mm), coi cardini sul filo interno dello stipite verso la stanza (8 mm fuori dalla sua faccia, così i perni
	# non entrano nello stipite né chiusa né aperta): aperta a 180 gradi resta tutta fuori dal vano, davanti allo stipite e
	# al muro, come la sud
	var largo := 0.88
	var alto := 2.04
	if chiusa:
		largo = LARGO_PORTA - 0.12 - 0.004
		alto = 2.075
		cardine.position = Vector3(largo * 0.5, 0, 0.078)
		cardine.rotation_degrees.y = 0.0
	var centro := Vector3(-largo * 0.5, 0.01 + alto * 0.5, -0.025)
	_box(Vector3(largo, alto, 0.05), centro, anta, cardine)
	_box(Vector3(0.14, 0.03, 0.05), Vector3(-0.78, 1.05, 0.02), _colore(Color(0.7, 0.7, 0.7), 0.9, 0.3), cardine)
	if chiusa:
		_misure_anta_nord = Vector3(largo, alto, 0.05)
		_centro_anta_nord = centro
		# la collisione si muove con l'anta: segue il cardine che ruota (con sync_to_physics il corpo rimetteva a posto la sua
		# posizione quando a muoversi è il padre, e restava chiuso), anche con la stanza ferma (i controlli)
		var corpo := AnimatableBody3D.new()
		corpo.name = "AntaNord"
		corpo.sync_to_physics = false
		corpo.collision_layer = _collisioni.collision_layer
		corpo.collision_mask = 0
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(largo, alto, 0.05)
		f.shape = b
		f.position = centro
		corpo.add_child(f)
		cardine.add_child(corpo)
	else:
		var xf := n.transform * cardine.transform
		_forma(Vector3(largo, alto, 0.05), xf * centro, rot + cardine.rotation_degrees.y)
	# i cardini: due perni sull'asse, nello spigolo dell'anta, accanto allo stipite (non dentro)
	for y in [0.35, 1.75]:
		_box(Vector3(0.025, 0.1, 0.025), Vector3(-0.0126, y, -0.0063), telaio, cardine)
	return cardine


# --- arredi --------------------------------------------------------------------------------------

func _arredi() -> void:
	_metti("scrivania", Vector3(0.3, 0, -L + 0.36), 0.0)
	_forma(Vector3(1.4, 0.81, 0.67), Vector3(0.3, 0.405, -L + 0.36))
	# (con la sala d'attesa è voltata verso i pazienti: ci sta seduta la bambola)
	sedia_medico = _metti("sedia", Vector3(0.15, 0, -2.05), -8.0 if SalaAttesa.attiva else 200.0)
	_forma(Vector3(0.5, 0.9, 0.5), Vector3(0.15, 0.45, -2.05))
	# la Polaroid del medico davanti allo schedario (l'indizio del cassetto)
	var foto := StandardMaterial3D.new()
	foto.albedo_color = Color(0.82, 0.82, 0.82)
	foto.albedo_texture = load(TEX + "polaroid_medico_B.jpg")
	foto.roughness = 0.6
	var pq := _quad(Vector2(0.088, 0.104), Vector3(0.5, 0.812, -2.62), Vector3(-90, -14, 0), foto)
	pq.name = "PolaroidMedico"
	var piano := 0.81
	_metti("lampada_tavolo", Vector3(-0.25, piano, -2.98), 30.0)
	var fg := _metti("fogli", Vector3(-0.05, piano, -2.72), 12.0)
	fg.scale = Vector3(1.0, 0.45, 1.0)
	fonendoscopio = _metti("fonendoscopio", Vector3(0.22, piano, -2.66), 40.0)
	_metti("timbri", Vector3(0.82, piano, -3.0), -10.0)
	_metti("bicchiere", Vector3(0.88, piano, -2.7), 0.0)
	_metti("cerotti", Vector3(0.66, piano, -3.02), 15.0)
	# (contro il muro accanto alla scrivania, con la sua collisione)
	_forma_di(_metti("cestino", Vector3(1.15, 0, -L + 0.125), 0.0))
	_metti("lettino", Vector3(L - 0.45, 0, 1.95), 0.0)
	_forma(Vector3(0.8, 0.65, 1.9), Vector3(L - 0.45, 0.325, 1.95))
	tenda = _metti("tenda_binario", Vector3(2.3, H, 1.55), 90.0)
	# il materasso è piano a 0,686 (da z -0,3 a 0,7 del lettino, dietro sale lo schienale): il lenzuolo ci appoggia
	# verso i piedi e l'orsetto davanti allo schienale (prima stavano 5 cm dentro il materasso)
	var lz := _metti("lenzuolo", Vector3(2.75, 0.686, 1.95 + 0.405), 0.0)
	lz.scale = Vector3(0.8, 0.35, 0.6)
	lenzuolo = lz
	_metti("asciugamani", Vector3(2.7, 0.64, 2.75), 5.0)
	_metti("asta_flebo", Vector3(2.2, 0, 1.05), 0.0)
	_metti("sedia_rotelle", Vector3(0.35, 0, 2.55), 160.0)
	_forma(Vector3(0.7, 0.9, 0.9), Vector3(0.35, 0.45, 2.55), 160.0)
	_metti("bilancia", Vector3(-L + 0.35, 0, 2.55), 90.0)
	_forma(Vector3(0.5, 1.2, 0.5), Vector3(-L + 0.35, 0.6, 2.55))
	_forma_di(_metti("pronto_soccorso", Vector3(-L, 1.45, 0.35), 90.0))
	var ct := _metti("cartelle_terra", Vector3(-2.1, 0, -0.55), 30.0)
	ct.scale = Vector3(1.0, 0.3, 1.0)
	_metti("vetri_rotti", Vector3(2.75, 0.002, 0.15), 0.0)
	_metti("vetri_rotti", Vector3(0.5, 0.002, -1.6), 70.0)
	# il carrello accanto alla testa del lettino (la porta sud resta libera)
	_metti("carrello", Vector3(1.85, 0, 0.45), -90.0)
	_forma(Vector3(0.5, 0.9, 0.7), Vector3(1.85, 0.45, 0.45))
	# l'armadietto a muro e il lavandino sporgono all'altezza della testa e del busto: con la loro collisione
	var arm := _metti("armadietto", Vector3(L, 1.2, 0.35), -90.0)
	var ba := _box_di(arm)
	_forma(Vector3(ba.size.x, ba.end.y, ba.size.z), Vector3(ba.get_center().x, ba.end.y * 0.5, ba.get_center().z))   # fino a terra
	_forma_di(_metti("lavandino", Vector3(-0.6, 0.32, L), 180.0))
	_scarico_lavandino(Vector3(-0.6, 0.415, L - 0.255))


## Quanto sta su, dal piede del modello, il centro della rosetta del rubinetto.
const ROSETTA_RUBINETTO := 0.573


## Dal sifone del lavandino ([param da], il suo asse) al muro, con la rosetta: prima lo scarico finiva per aria, a 32 cm da terra. E dietro la rosetta
## del rubinetto un fondello: il modello la teneva a un centimetro e mezzo dal muro.
func _scarico_lavandino(da: Vector3) -> void:
	var m := _colore(Color(0.46, 0.47, 0.46), 0.85, 0.38)
	for t: Array in [["ScaricoLavandino", 0.019, L - da.z, (da.z + L) * 0.5, da.y], ["RosettaScarico", 0.042, 0.012, L - 0.006, da.y],
			["FondelloRubinetto", 0.043, 0.018, L - 0.009, 0.32 + ROSETTA_RUBINETTO]]:
		var c := CylinderMesh.new()
		c.top_radius = t[1]
		c.bottom_radius = t[1]
		c.height = t[2]
		c.radial_segments = 14
		c.rings = 1
		c.material = m
		var mi := MeshInstance3D.new()
		mi.name = t[0]
		mi.mesh = c
		mi.rotation.x = PI * 0.5
		mi.position = Vector3(da.x, t[4], t[3])
		add_child(mi)


## Il negatoscopio sul muro nord sopra la scrivania (modello Meshy, pannello e lastra della logica) e
## accanto il pulsante del parco che lo accende.
func _negatoscopio() -> void:
	var c := Vector3(0.3, 1.72, -L)
	var lungo := SalaAttesa.attiva
	if lungo:
		_schermo_lungo(c)
	else:
		_metti("negatoscopio", c + Vector3(0, 0.1, 0), 0.0)
	interruttore = WaterButton.new()
	interruttore.name = "Interruttore"
	interruttore.mode = WaterButton.Mode.LATCH
	interruttore.show_model = false
	interruttore.radius = 0.16
	negatoscopio = Negatoscopio.new()
	negatoscopio.name = "Negatoscopio"
	negatoscopio.alimentazione = interruttore
	negatoscopio.mostra_segnaposto = false
	negatoscopio.sfarfalla = false   # versione A: spento finché non colpisci l'interruttore
	negatoscopio.lastra_tex = load(TEX + "radiografia.jpg")
	negatoscopio.puntini_tex = load(TEX + "radiografia_emi.jpg")
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.9, 0.5, 0.1)
	f.shape = b
	negatoscopio.add_child(f)
	negatoscopio.position = c + Vector3(0, 0.07, 0.104)
	if lungo:
		negatoscopio.misura_pannello = Vector2(SCHERMO, 0.46)
		negatoscopio.centro_pannello = Vector2(SCHERMO_X - c.x, 0.0)
		negatoscopio.luce_propria = false
		negatoscopio.lastre_fisse = LASTRE
	add_child(negatoscopio)
	if lungo and Grafica.valore("preset") != "basso":
		# lo schermo intero fa luce: il controluce sulle due file di sedie
		var al := AreaLight3D.new()
		al.name = "LuceNegatoscopio"
		al.area_size = Vector2(SCHERMO, 0.46)
		al.area_range = 7.0
		al.light_color = Color(0.80, 0.90, 1.0)
		al.shadow_enabled = true
		al.light_specular = 0.45
		al.light_volumetric_fog_energy = 1.4
		al.set_meta(&"risveglio_ignora", true)
		al.set_meta(&"grafica_priorita_ombra", 1)
		al.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(-9.0)), Vector3(SCHERMO_X, c.y + 0.07, -L + 0.13))
		add_child(al)
		_luce_negatoscopio = al
		_finisci_negatoscopio(c, lungo)
		return
	# la luce del pannello sulla scrivania: la accende il negatoscopio (segue la sua energia)
	var s := SpotLight3D.new()
	s.name = "LuceNegatoscopio"
	s.position = c + Vector3(0, 0, 0.25)
	add_child(s)
	s.look_at(global_transform * (c + Vector3(0, -0.9, 1.6)), Vector3.UP)
	s.light_color = Color(0.82, 0.9, 1.0)
	s.spot_range = 6.0
	s.spot_angle = 75.0
	s.shadow_enabled = true
	s.set_meta(&"risveglio_ignora", true)
	_luce_negatoscopio = s
	_finisci_negatoscopio(c, lungo)


## Il faretto sullo schermo e il pulsante che lo accende.
func _finisci_negatoscopio(c: Vector3, lungo: bool) -> void:
	# il faretto debole a soffitto che lo fa notare da spento (versione A); il cavo va alla scatola sul muro nord
	# (puntato al centro del pannello, col cono che prende anche la cornice e il muro intorno: il vetro spento è scuro)
	_faretto_soffitto("FarettoNegatoscopio", Vector3(0.3, H, -2.0), c + Vector3(0, 0.1, 0.1), Vector3(0.3, H, -L),
			Color(0.8, 0.88, 1.0), 0.45, 21.0)
	if lungo:
		# il riflettore sul medico: si accende col pulsante, insieme allo schermo
		_faretto_soffitto("FarettoMedico", Vector3(0.62, H, -0.72), Vector3(0.15, 0.72, -2.0), Vector3(0.62, H, -L),
				Color(1.0, 0.90, 0.82), 1.5, 11.0)
		_luce_medico = get_node(^"FarettoMedico/Luce") as SpotLight3D
	_riempi = OmniLight3D.new()
	_riempi.name = "Riempimento"
	_riempi.light_color = Color(0.80, 0.90, 1.0)
	_riempi.light_specular = 0.0
	_riempi.light_volumetric_fog_energy = 0.0
	_riempi.omni_range = 5.5
	_riempi.omni_attenuation = 0.7
	_riempi.position = Vector3(-0.7, 2.1, -1.5)
	_riempi.visible = false
	add_child(_riempi)
	_pulsante_parco(Vector3(PULSANTE_LUNGO_X if lungo else 1.35, 1.25, -L))


var _luce_negatoscopio: Light3D
var _luce_medico: SpotLight3D
## Il chiarore dello schermo che torna dalla stanza, solo dove non lo fa il rimbalzo vero.
var _riempi: OmniLight3D
var _mat_lumino: StandardMaterial3D

## Lo schermo delle lastre: largo SCHERMO m, col centro a SCHERMO_X (comincia dopo l'anta aperta della porta nord).
const SCHERMO := 2.4
const SCHERMO_X := 0.42
const PULSANTE_LUNGO_X := 2.42
## «Le lastre che non dovrebbero esistere» (tools/blender/radiografie.py), da sinistra: [texture, x dal centro del
## negatoscopio, colonne, righe, compare dopo la keycard]. Il posto a -0,15 è quello della radiografia dell'agnello.
# (la mano da bambino nel guanto grande sta accanto al pugno che compare con la keycard: è lo stesso guanto; racconto.md, 10)
const LASTRE := [
	["orsetto", -0.87, 1, 1, false], ["orsetto_spina", -0.51, 1, 1, false], ["mano", 0.62, 1, 1, false],
	["torace", 0.23, 4, 4, false], ["pugno", 1.02, 1, 1, true],
]


## La cornice d'acciaio dello schermo, le mollette sopra ogni posto e il tubo della corrente fino al pulsante.
func _schermo_lungo(c: Vector3) -> void:
	var acciaio := _colore(Color(0.62, 0.66, 0.66), 0.55, 0.42)
	var scuro := _colore(Color(0.16, 0.17, 0.17), 0.5, 0.5)
	var cy := c.y + 0.07
	var h := 0.46
	var n := Node3D.new()
	n.name = "SchermoLastre"
	n.position = Vector3(SCHERMO_X, cy, -L)
	add_child(n)
	_box(Vector3(SCHERMO + 0.08, h + 0.10, 0.085), Vector3(0, 0.0, 0.0425), scuro, n)
	for y in [-1.0, 1.0]:
		_box(Vector3(SCHERMO + 0.10, 0.045, 0.125), Vector3(0, y * (h * 0.5 + 0.0225), 0.0625), acciaio, n)
	for x in [-1.0, 1.0]:
		_box(Vector3(0.05, h + 0.09, 0.125), Vector3(x * (SCHERMO * 0.5 + 0.025), 0, 0.0625), acciaio, n)
	# le mollette: due per posto, sulla barra di sopra, che scendono 2 cm sulla lastra
	for d in LASTRE + [["", -0.15]]:
		for k in [-0.09, 0.09]:
			_box(Vector3(0.028, 0.045, 0.012), Vector3(c.x + float(d[1]) - SCHERMO_X + k, h * 0.5 - 0.004, 0.120), acciaio, n)
	# il tubo zincato della corrente, dalla cornice al bordo di sopra della cassetta gialla del pulsante (a 1,72 m), a sinistra
	# della gabbia del lampeggiante
	var x0 := SCHERMO_X + SCHERMO * 0.5 + 0.05
	var x1 := PULSANTE_LUNGO_X - 0.22
	_box(Vector3(x1 - x0 + 0.011, 0.022, 0.022), Vector3((x0 + x1 + 0.011) * 0.5, cy, -L + 0.013), acciaio)
	_box(Vector3(0.022, cy - 1.712, 0.022), Vector3(x1, (cy + 1.712) * 0.5, -L + 0.0131), acciaio)


var _tinte_vive: Array[Material] = []


## «La riga di marea»: un velo solo per quota nel mondo, sopra i materiali di muri, pavimento e mobili. Restano fuori le
## cose accese, quelle ritagliate (adesivi, cartellone) e i peluche, che sono arrivati dopo.
func _riga_di_marea() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/infermeria/marea_overlay.gdshader")
	m.set_shader_parameter(&"pavimento", global_position.y)
	m.set_shader_parameter(&"quota", MAREA)
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh is QuadMesh or (sala_attesa and sala_attesa.is_ancestor_of(mi) and mi.get_parent().name != &"Seggiolina"
				and (mi.get_parent().get_parent() == null or mi.get_parent().get_parent().name != &"Seggiolina")):
			continue
		var b := _box_di(mi)
		if b.position.y > MAREA + 0.06 or b.size.length() < 0.35:
			continue
		var buono := true
		for k in mi.mesh.get_surface_count():
			var a := mi.get_active_material(k) as BaseMaterial3D
			if a == null or a.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or a.emission_enabled:
				buono = false
		if buono:
			mi.material_overlay = m
			# Liberando un nodo col velo il motore lo toglie e ripassa i suoi materiali, quando la tinta sua sola è già morta
			# («Parameter "material" is null», sei volte per le seggioline): le tinte le tiene la stanza, che muore dopo.
			for k in mi.get_surface_override_material_count():
				var tinta := mi.get_surface_override_material(k)
				if tinta:
					_tinte_vive.append(tinta)


## Il pulsante della botola preso dal GLB della sala (cassetta, fungo e vetro del lampeggiante), girato
## verso +Z con il retro sul muro; il bersaglio del getto è il WaterButton sul fungo.
func _pulsante_parco(muro: Vector3) -> void:
	var glb := (load("res://assets/ambiente/sala/sala_interattivi.glb") as PackedScene).instantiate()
	var rif := Vector3(2.25, -1.12, 4.72)   # il perno del fungo nel GLB (guarda verso -Z)
	var tieni := Node3D.new()
	tieni.name = "PulsanteParco"
	tieni.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -rif)
	var box := AABB()
	var primo := true
	_vetro_lampeggiante = StandardMaterial3D.new()
	_vetro_lampeggiante.albedo_color = Color(1.0, 0.85, 0.2, 0.8)
	_vetro_lampeggiante.emission_enabled = true
	_vetro_lampeggiante.emission = Color(1.0, 0.75, 0.1)
	for nome in ["sala_pulsante_portello_cassetta", "sala_pulsante_portello", "sala_lampeggiante_portello"]:
		var n := glb.find_child(nome, true, false) as Node3D
		if n == null:
			push_warning("manca " + nome)
			continue
		n.get_parent().remove_child(n)
		# (l'owner del GLB, sul nodo e su tutti i suoi figli, va tolto prima di metterlo qui: se no «will make owner
		# 'sala_interattivi' inconsistent», 240 righe nel log della build)
		for k in [n] + n.find_children("*", "", true, false):
			(k as Node).owner = null
		tieni.add_child(n)
		for mi in [n] + n.find_children("*", "MeshInstance3D", true, false):
			if mi is MeshInstance3D and nome == "sala_pulsante_portello_cassetta":
				var bb: AABB = tieni.transform * (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
				box = bb if primo else box.merge(bb)
				primo = false
			if mi is MeshInstance3D and nome == "sala_lampeggiante_portello":
				(mi as MeshInstance3D).material_override = _vetro_lampeggiante
	glb.free()
	var base := Node3D.new()
	base.name = "Pulsante"
	add_child(base)
	base.add_child(tieni)
	base.position = Vector3(muro.x, muro.y, muro.z - box.position.z)
	interruttore.position = Vector3(muro.x, muro.y, muro.z + box.end.z - box.position.z + 0.02)
	add_child(interruttore)
	_luce_lampeggiante = _luce(base.position + Vector3(0, 0.55, box.end.z + 0.2), Color(1.0, 0.75, 0.1), 0.0, 2.5, false)


## Due schedari da cinque cassetti contro il muro ovest; nel secondo dall'alto di quello a destra
## (guardandoli; il primo, a nord) l'adesivo rosa, come nella Polaroid, con sopra uno schizzo della melma viola di
## Jilly che cola sulla maniglia, sul cassetto sotto e per terra, e dentro la radiografia.
const CASSETTI_Y := [[0.05, 0.33], [0.33, 0.56], [0.56, 0.78], [0.78, 1.04], [1.04, 1.31]]
## Il centro della maniglia di ogni cassetto del modello, dal centro del cassetto (misurato sui vertici del modello).
const MANIGLIE_Y := [-0.0016, 0.0141, -0.0163, 0.001, -0.0062]


func _schedari() -> void:
	var tinta := Color(1.0, 0.8, 0.86)
	radiografia = Pickup.new()
	radiografia.name = "Radiografia"
	radiografia.item_id = &"radiografia"
	radiografia.item_name = "Radiografia"
	var fr := CollisionShape3D.new()
	var br := BoxShape3D.new()
	br.size = Vector3(0.3, 0.12, 0.3)
	fr.shape = br
	radiografia.add_child(fr)
	# la cartella color manila con la lastra
	var mc := _colore(Color(0.85, 0.75, 0.5), 0.0, 0.8)
	_box(Vector3(0.25, 0.01, 0.32), Vector3.ZERO, mc, radiografia)
	for i in 2:
		var x := -L + 0.2
		var z := -1.3 + i * 0.46
		var s := _metti("schedario_vero", Vector3(x, 0, z), 90.0)
		_tingi(s, tinta)
		_forma(Vector3(0.35, 1.35, 0.42), Vector3(x, 0.675, z))
		for k in CASSETTI_Y.size():
			var y0: float = CASSETTI_Y[k][0]
			var y1: float = CASSETTI_Y[k][1]
			var cas := CassettoSchedario.new()
			cas.name = "Cassetto%d%d" % [i + 1, k + 1]
			cas.mostra_segnaposto = false
			cas.misura = Vector3(0.36, y1 - y0 - 0.02, 0.38)   # tirato, il fondo arriva alla faccia dello schedario
			cas.tinta = tinta
			cas.maniglia_y = MANIGLIE_Y[k]
			cas.corsa = 0.38
			cas.fino_a_terra = (y0 + y1) * 0.5
			var giusto := i == 0 and k == 3
			cas.adesivo = giusto
			var f := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(0.38, y1 - y0, 0.06)
			f.shape = b
			cas.add_child(f)
			# il frontale guarda verso +X (dentro la stanza): +Z del cassetto verso +X
			# l'origine sulla faccia vera dei cassetti del modello (15,1-15,3 cm dal centro, misurata coi raggi;
			# prima a 17,7, sul bordo delle maniglie: l'adesivo restava 2,6 cm davanti al cassetto chiuso, e quello tirato,
			# fuori di 38 cm, non entrava più nello schedario)
			cas.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + 0.1535, (y0 + y1) * 0.5, z))
			add_child(cas)
			if giusto:
				cas.contenuto = radiografia
				var ad := _adesivo()
				cas.get_node("Frontale").add_child(ad)
				ad.position = Vector3(-0.08, (y1 - y0) * 0.5 - 0.075, 0.0015)   # sul frontale, 0,5 mm davanti (spesso 2 mm)
				# dentro il cassetto: esce con lui
				cas.get_node("Frontale").add_child(radiografia)
				radiografia.position = Vector3(0, -(y1 - y0) * 0.5 + 0.051, -0.2)   # sul fondo del cassetto, 1 mm sopra (a filo le facce coincidevano)
				cas.call(&"_metti")
			cassetti.append(cas)
	_melma_schedario()


## L'adesivo rosa (un disco di 7 cm), di carta. Prima brillava al buio con una lucina accanto: all'utente non piaceva
## (riscontro sulla v0.3.11), al suo posto c'è la melma di Jilly ([method _melma_schedario]).
func _adesivo() -> Node3D:
	var n := Node3D.new()
	n.name = "Adesivo"
	var ad := StandardMaterial3D.new()
	ad.albedo_color = Color(1.0, 0.35, 0.78)
	ad.roughness = 0.6
	var d := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.035
	cm.height = 0.002
	d.mesh = cm
	d.material_override = ad
	d.rotation_degrees = Vector3(90, 0, 0)
	n.add_child(d)
	return n


## La melma viola di Jilly sul cassetto giusto (riscontro dell'utente sulla v0.3.11: "toglila e piuttosto metti uno
## schizzo di melma viola di jilly"), la stessa della sua scia (BavaRosa: il materiale e il colore). Lo schizzo ha
## colpito il frontale in alto a destra (l'adesivo, a sinistra, resta pulito come nella Polaroid), e cola: una colatura
## fino in fondo al frontale, una a destra della maniglia e una che passa sulla maniglia, che resta da vedere, e continua
## sotto; qualche goccia sul cassetto sotto e per terra. Tutto 1-2 mm davanti alla faccia vera del modello (misurata coi raggi: il frontale del
## cassetto fra 15,2 e 15,3 cm dal centro dello schedario, il davanti piatto della maniglia a 17,3 cm a x 0,02, fra
## 0,902 e 0,920 m d'altezza); le colature sul frontale vanno col cassetto quando si apre.
func _melma_schedario() -> void:
	# la melma sul cassetto giusto (Cassetto14) non è un pezzo del cassetto: il suo ingombro (quello del tasto E e del
	# controllo di posizionamento) resta l'adesivo, se no prenderebbe dentro la maniglia del modello. Sta nella stanza e
	# segue il frontale quando il cassetto si apre.
	var su := Node3D.new()
	su.name = "MelmaCassetto"
	add_child(su)
	var segui := RemoteTransform3D.new()
	segui.name = "SeguiMelma"
	cassetti[3].get_node("Frontale").add_child(segui)
	segui.remote_path = segui.get_path_to(su)
	var giu := cassetti[2].get_node("Frontale") as Node3D  # Cassetto13, quello sotto
	var f := 0.001       # davanti al frontale (la faccia del modello è 0,5-2 mm dietro l'origine del frontale)
	var m := 0.0207      # davanti alla maniglia, a x 0,02
	var avanti := Vector3(0, 0, 1)
	# lo schizzo: chiazze tonde che si sovrappongono, e qualche spruzzo intorno
	# (fino a 11,8 cm dal centro: il frontale del cassetto tirato arriva a 12)
	for c in [[0.075, 0.076, 0.042], [0.115, 0.064, 0.03], [0.045, 0.095, 0.022], [0.15, 0.096, 0.008], [0.136, 0.106, 0.006],
			[0.028, 0.06, 0.007], [0.16, 0.07, 0.005]]:
		_melma_chiazza(su, "MelmaSchizzo", Vector3(c[0], c[1], f), c[2], avanti)
	# le colature, con la goccia in fondo: una lunga fino in fondo al frontale, una a destra della maniglia, e una che
	# passa sulla maniglia e continua sotto
	_melma(su, "MelmaColatura", [Vector3(0.11, 0.05, f), Vector3(0.111, 0.0, f), Vector3(0.113, -0.05, f), Vector3(0.112, -0.092, f)],
			[0.018, 0.014, 0.012, 0.011], avanti)
	_melma_chiazza(su, "MelmaGocciaColatura", Vector3(0.112, -0.096, f), 0.011, avanti)
	_melma(su, "MelmaColatura2", [Vector3(0.07, 0.045, f), Vector3(0.069, 0.0, f), Vector3(0.07, -0.042, f)], [0.014, 0.01, 0.008], avanti)
	_melma_chiazza(su, "MelmaGocciaColatura2", Vector3(0.07, -0.046, f), 0.008, avanti)
	_melma(su, "MelmaVersoManiglia", [Vector3(0.045, 0.075, f), Vector3(0.03, 0.04, f), Vector3(0.023, 0.015, f)], [0.02, 0.014, 0.011], avanti)
	_melma(su, "MelmaManiglia", [Vector3(0.022, 0.0095, m), Vector3(0.022, 0.002, m), Vector3(0.023, -0.0065, m)], [0.012, 0.011, 0.009], avanti)
	_melma(su, "MelmaSottoManiglia", [Vector3(0.023, -0.012, f), Vector3(0.022, -0.035, f), Vector3(0.023, -0.055, f)], [0.009, 0.008, 0.007], avanti)
	_melma_chiazza(su, "MelmaGocciaManiglia", Vector3(0.023, -0.059, f), 0.008, avanti)
	# gocce sul cassetto sotto (in alto, sotto la colatura lunga, lontano dalla sua maniglia)
	_melma_chiazza(giu, "MelmaGoccia", Vector3(0.112, 0.088, f), 0.012, avanti)
	_melma_chiazza(giu, "MelmaGoccia", Vector3(0.106, 0.058, f), 0.006, avanti)
	# e per terra davanti allo schedario, sotto le colature
	var x := -L + 0.2 + 0.1535
	var z := -1.3
	for c in [[0.06, 0.11, 0.045], [0.15, 0.09, 0.025], [0.24, 0.12, 0.018], [0.04, 0.045, 0.012]]:
		_melma_chiazza(self, "MelmaTerra", Vector3(x + c[0], 0.0015, z - c[1]), c[2], Vector3.UP)


var _mat_melma: ShaderMaterial


## Un nastro di melma lungo [param punti] (nel sistema di [param padre]), largo [param larghe] (una larghezza per punto: 0
## alle punte), steso sulla faccia che guarda verso [param normale]. Il materiale è quello della scia di Jilly
## (BavaRosa): la U lungo il nastro in metri, la V di traverso, coi bordi irregolari.
func _melma(padre: Node3D, nome: String, punti: Array, larghe: Array, normale: Vector3) -> MeshInstance3D:
	if _mat_melma == null:
		var b := BavaRosa.new()
		_mat_melma = b.call(&"_materiale")
		b.free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(normale)
	var lungo := 0.0
	var prec_s := Vector3.ZERO
	var prec_d := Vector3.ZERO
	var prec_u := 0.0
	for i in punti.size():
		var p: Vector3 = punti[i]
		var dir: Vector3 = (punti[mini(i + 1, punti.size() - 1)] as Vector3) - (punti[maxi(i - 1, 0)] as Vector3)
		var lato := normale.cross(dir).normalized()
		var w: float = larghe[i]
		if i > 0:
			lungo += (punti[i - 1] as Vector3).distance_to(p)
		var s := p - lato * w * 0.5
		var d := p + lato * w * 0.5
		if i > 0:
			for v in [[prec_s, prec_u, 0.0], [s, lungo, 0.0], [d, lungo, 1.0], [prec_s, prec_u, 0.0], [d, lungo, 1.0], [prec_d, prec_u, 1.0]]:
				st.set_uv(Vector2(v[1], v[2]))
				st.add_vertex(v[0])
		prec_s = s
		prec_d = d
		prec_u = lungo
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	mi.material_override = _mat_melma
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi


## Una chiazza tonda di melma, larga [param raggio] col bordo irregolare, al centro [param centro] (nel sistema di
## [param padre]), stesa sulla faccia che guarda verso [param normale]. È un ventaglio di triangoli: la V va da 0,5 al
## centro a 1 sul bordo, dove il materiale della scia fa il contorno frastagliato; la U gira lungo il bordo, in metri.
func _melma_chiazza(padre: Node3D, nome: String, centro: Vector3, raggio: float, normale: Vector3) -> MeshInstance3D:
	if _mat_melma == null:
		var b := BavaRosa.new()
		_mat_melma = b.call(&"_materiale")
		b.free()
	var a := (Vector3.RIGHT if absf(normale.x) < 0.9 else Vector3.UP).cross(normale).normalized()
	var b2 := normale.cross(a)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(normale)
	var lati := 18
	var giro := TAU * raggio
	for k in lati:
		var t0 := TAU * k / lati
		var t1 := TAU * (k + 1) / lati
		var u0 := giro * k / lati + centro.x * 7.0 + centro.y * 3.0 + centro.z * 5.0   # un po' diverse fra loro
		var u1 := giro * (k + 1) / lati + centro.x * 7.0 + centro.y * 3.0 + centro.z * 5.0
		for v in [[centro, (u0 + u1) * 0.5, 0.5], [centro + (a * cos(t0) + b2 * sin(t0)) * raggio, u0, 1.0],
				[centro + (a * cos(t1) + b2 * sin(t1)) * raggio, u1, 1.0]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	mi.material_override = _mat_melma
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi


## La cassaforte nel muro est: il vano d'acciaio con la cornice, e la CassaforteRotelle col suo
## sportello vero sui cardini. Dentro la keycard 1 e la Polaroid della pecora.
func _cassaforte() -> void:
	var c := CASSA
	var h := VANO * 0.5
	var scuro := _colore(Color(0.2, 0.21, 0.21), 0.7, 0.5)
	var p := 0.3
	_box(Vector3(0.02, VANO, VANO), Vector3(c.x + p, c.y, c.z), scuro)
	for dy in [-h, h]:
		_box(Vector3(p, 0.02, VANO), Vector3(c.x + p * 0.5, c.y + dy, c.z), scuro)
	for dz in [-h, h]:
		_box(Vector3(p, VANO, 0.02), Vector3(c.x + p * 0.5, c.y, c.z + dz), scuro)
	for dy in [-h - 0.03, h + 0.03]:
		_box(Vector3(0.03, 0.06, VANO + 0.12), Vector3(c.x - 0.015, c.y + dy, c.z), scuro)
	for dz in [-h - 0.03, h + 0.03]:
		_box(Vector3(0.03, VANO, 0.06), Vector3(c.x - 0.015, c.y, c.z + dz), scuro)
	var fondo := c.y - h + 0.011
	keycard = Pickup.new()
	keycard.name = "Keycard"
	keycard.item_id = &"keycard"
	keycard.item_name = "Keycard"
	var fk := CollisionShape3D.new()
	var bk := BoxShape3D.new()
	bk.size = Vector3(0.14, 0.06, 0.12)
	fk.shape = bk
	keycard.add_child(fk)
	_tessera(keycard)
	add_child(keycard)
	keycard.position = Vector3(c.x + 0.12, fondo, c.z + 0.08)
	keycard.rotation_degrees.y = 18.0
	# la Polaroid della pecora che brilla (P11, scelta dell'utente del 21 ottobre): la stessa delle altre,
	# appoggiata sul fondo accanto alla keycard; si raccoglie e va nella collezione
	var polaroid := (load("res://scenes/props/polaroid.tscn") as PackedScene).instantiate() as PolaroidPhoto
	polaroid.name = "PolaroidPecora"
	polaroid.photo = 11
	polaroid.snap_to_surface = false
	add_child(polaroid)
	polaroid.position = Vector3(c.x + 0.2, fondo, c.z - 0.1)
	polaroid.rotation_degrees.y = 75.0
	cassaforte = CassaforteRotelle.new()
	cassaforte.name = "Cassaforte"
	cassaforte.mostra_segnaposto = false
	cassaforte.modello_sportello = load(DIR + "sportello_cassaforte_N.glb")
	cassaforte.cifre_tex = load(TEX + "rotella_cifre.jpg")
	cassaforte.simboli = [load(TEX + "simbolo_testa.png"), load(TEX + "simbolo_corpo.png"), load(TEX + "simbolo_coda.png")]
	# (custodie delle rotelle larghe 11 cm, 2,5 cm fra l'una e l'altra: con lo sportello aperto e girato di 19° gli ingombri
	# non arrivano alla custodia accanto; il gruppo spostato di 4 cm verso i cardini, così la custodia della terza rotella
	# non entra nella manopola dello sportello, che va da 16,3 a 21 cm dal centro)
	cassaforte.passo = 0.135
	cassaforte.spostamento_rotelle = -0.04
	cassaforte.contenuto = [keycard, polaroid]
	# lo sportello guarda verso -X (la stanza), i cardini dal lato -Z del vano
	# lo sportello gira sullo spigolo davanti, coi cardini; dietro appoggia sulla cornice (prima il nodo era sullo
	# spigolo davanti ma lo sportello gli stava davanti: chiuso restava 7,5 cm staccato dalla cornice)
	cassaforte.spessore_sportello = 0.075
	cassaforte.faccia_sportello = -0.075 + 0.037   # la faccia del modello è a 3,7 cm dal retro (il bordo a 7,5): misurata coi raggi
	cassaforte.barriera_fino_a_terra = c.y   # (prima la metteva _process, che nel controllo è fermo)
	cassaforte.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(c.x - 0.03 - 0.075, c.y, c.z - h - 0.03))
	add_child(cassaforte)
	# i cardini: la piastra sulla cornice fino all'asse, e il perno
	for dy in [-0.2, 0.2]:
		_box(Vector3(0.075, 0.08, 0.03), Vector3(c.x - 0.03 - 0.0375, c.y + dy, c.z - h - 0.045), scuro)
		var cd := MeshInstance3D.new()
		cd.name = "Cardine"
		var cm := CylinderMesh.new()
		# (il perno arriva allo spigolo smussato dello sportello, a 2,5 cm dall'asse: prima, sottile, lo sportello aperto
		# non toccava niente)
		cm.top_radius = 0.0235
		cm.bottom_radius = 0.0235
		cm.height = 0.1
		cd.mesh = cm
		cd.material_override = scuro
		cd.position = Vector3(c.x - 0.03 - 0.075, c.y + dy, c.z - h - 0.03)
		add_child(cd)
	# la luce che entra nel vano (si accende con lo sportello aperto)
	var lv := _luce(Vector3(c.x + 0.05, c.y + 0.18, c.z), Color(1.0, 0.6, 0.5), 0.7, 1.0, false)
	lv.name = "LuceVano"
	lv.visible = false
	cassaforte.aperta.connect(func(): lv.visible = true)
	# il faretto molto poco luminoso a soffitto puntato sulla cassaforte (richiesta dell'utente del 24 ottobre); il cavo
	# va alla scatola sul muro est, accanto alla lampada rossa
	_faretto_soffitto("FarettoCassaforte", Vector3(2.3, H, -0.55), c, Vector3(L, H, -0.55), Color(1.0, 0.85, 0.65), 1.1, 15.0)


## Un faretto piccolo a soffitto (FarettoSoffitto): in [param attacco] sul soffitto, puntato su [param bersaglio], col cavo
## fino alla scatola in [param scatola]. Tutto in coordinate della stanza.
func _faretto_soffitto(nome: String, attacco: Vector3, bersaglio: Vector3, scatola: Vector3, colore: Color,
		energia: float, angolo: float) -> void:
	FarettoSoffitto.monta(self, nome, attacco, bersaglio, scatola, colore, energia, angolo)


## La keycard 1: 85,6 x 54 mm, spessa 0,8, stesa con la faccia in su.
func _tessera(padre: Node3D) -> void:
	_box(Vector3(0.084, 0.0008, 0.052), Vector3.ZERO, _colore(Color(0.9, 0.9, 0.88), 0.0, 0.4), padre)
	var f := StandardMaterial3D.new()
	f.albedo_texture = load("res://assets/tessera/texture/tessera_1.png")
	f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	f.roughness = 0.3
	_quad(Vector2(0.0856, 0.054), Vector3(0, 0.0005, 0), Vector3(-90, 0, 0), f, padre)


func _luci() -> void:
	# la lampada d'emergenza rossa sopra la porta d'ingresso e una sul muro est, sopra la cassaforte
	# (i punti sono sulla faccia dei muri: la staffa si appoggia al muro)
	for p in [[Vector3(PORTA_SUD, 2.55, L), Vector3(0, -0.5, -1)], [Vector3(L, 2.5, -1.05), Vector3(-1, -0.7, 0)]]:
		var l := LampadaMuro.monta(self, p[0], p[1])
		# (più deboli dal 24 ottobre: l'utente la vuole più buia, coi faretti sul negatoscopio e sulla cassaforte)
		var luce := _luce(l.position + (p[1] as Vector3).normalized() * 0.3, Color(1.0, 0.16, 0.1), 0.9, 6.0, true)
		# il corpo della lampada non fa ombra con la sua luce (sul soffitto restava la sua ombra nera, collaudo del 25
		# ottobre): la lampada sta nel suo strato, che la sua luce non prende fra chi fa ombra; le altre luci sì
		for g in l.find_children("*", "GeometryInstance3D", true, false):
			Strati.metti(g as GeometryInstance3D, STRATO_LAMPADA)
		luce.shadow_caster_mask = 0xFFFFF & ~STRATO_LAMPADA
	# il cartello d'uscita verde sopra la porta della scala, acceso (luce d'emergenza a batteria)
	var mf := StandardMaterial3D.new()
	mf.albedo_texture = load("res://assets/fiume_lento/texture/uscita_faccia.jpg")
	mf.emission_enabled = true
	mf.emission_texture = mf.albedo_texture
	mf.emission_energy_multiplier = 2.5
	_box(Vector3(0.5, 0.26, 0.08), Vector3(PORTA_NORD, 2.38, -L + 0.04), _colore(Color(0.8, 0.8, 0.76)))
	_quad(Vector2(0.46, 0.23), Vector3(PORTA_NORD, 2.38, -L + 0.082), Vector3.ZERO, mf)
	_luce(Vector3(PORTA_NORD, 2.2, -L + 0.4), Color(0.2, 1.0, 0.4), 0.35, 3.0, false)


## (Il cartello delle pozze colorate stava qui, accanto alla porta nord: dal 4 novembre, scelta B dell'utente, è nel
## corridoio del personale prima dell'infermeria, lontano dalla sua porta, col suo faretto: CartelloPozze, RisalitaGioco.)


## Il contorno di una mezzaluna: il cerchio [param r1] meno il cerchio [param r2] spostato di lato.
static func _mezzaluna(r1: float, r2: float) -> PackedVector2Array:
	var giro := PackedVector2Array()
	var c2 := Vector2(0.034, 0.012)
	var d := c2.length()
	# (le due punte: dove i cerchi si incontrano)
	var a := (d * d + r1 * r1 - r2 * r2) / (2.0 * d)
	var mezzo := acos(clampf(a / r1, -1.0, 1.0))
	var mezzo2 := acos(clampf((a - d) / r2, -1.0, 1.0))
	for i in 33:
		giro.append(Vector2.from_angle(c2.angle() + lerpf(mezzo, TAU - mezzo, i / 32.0)) * r1)
	for i in range(1, 24):
		giro.append(c2 + Vector2.from_angle(c2.angle() + lerpf(TAU - mezzo2, mezzo2, i / 24.0)) * r2)
	return giro


## Un lumino da notte per bambini: la basetta da presa, bianca ingiallita, e davanti la calotta a mezzaluna, l'unica accesa.
## Origine sul muro, +Z verso la stanza.
func _lumino_luna() -> Node3D:
	var n := Node3D.new()
	n.name = "LuminoLuna"
	var plastica := _colore(Color(0.66, 0.62, 0.52), 0.0, 0.45)
	_box(Vector3(0.062, 0.092, 0.007), Vector3(0, -0.012, 0.0035), plastica, n)
	_box(Vector3(0.046, 0.060, 0.022), Vector3(0, -0.012, 0.018), plastica, n)
	# la mezzaluna: un cerchio meno un cerchio, spessa 2 cm, con lo spigolo davanti smussato
	var fuori := _mezzaluna(0.066, 0.052)
	var smusso := _mezzaluna(0.061, 0.0555)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var facce := Geometry2D.triangulate_polygon(smusso)
	for i in range(0, facce.size(), 3):
		for k in [0, 2, 1]:
			var q := smusso[facce[i + k]]
			st.add_vertex(Vector3(q.x, q.y, 0.049))
	for anello in [[fuori, 0.029, fuori, 0.044], [fuori, 0.044, smusso, 0.049]]:
		var p0: PackedVector2Array = anello[0]
		var p1: PackedVector2Array = anello[2]
		for i in p0.size():
			var j := (i + 1) % p0.size()
			var q := [Vector3(p0[i].x, p0[i].y, anello[1]), Vector3(p0[j].x, p0[j].y, anello[1]), Vector3(p1[j].x, p1[j].y, anello[3]), Vector3(p1[i].x, p1[i].y, anello[3])]
			for k in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(q[k])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "Calotta"
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	return n


func _bambini() -> void:
	if SalaAttesa.attiva:
		# (al suo posto c'è il pulsante: la giraffa va sul muro sud, accanto alla bilancia, con le tacche degli otto bambini)
		_metti("giraffa_metro", Vector3(-2.05, 0.05, L), 180.0)
		var mt := _figura("tacche.png")
		_quad(Vector2(0.60, 2.0), Vector3(-1.53, 1.70, L - 0.003), Vector3(0, 180, 0), mt).name = "Tacche"
		# la tavola della vista, di fronte ai pazienti che non hanno più i loro occhi: accanto allo schermo
		# (piatta sul muro ovest: lo spessore è lungo x; di traverso usciva di 22 cm nella stanza)
		_box(Vector3(0.012, 0.64, 0.44), Vector3(-L + 0.006, 1.80, -0.42), _colore(Color(0.86, 0.85, 0.79), 0.0, 0.8)).name = "TavolaVista"
		_quad(Vector2(0.42, 0.62), Vector3(-L + 0.0135, 1.80, -0.42), Vector3(0, 90, 0), _figura("vista.png")).name = "FigureVista"
		var gi := (load(SalaAttesa.DIR + "giostrina.glb") as PackedScene).instantiate() as Node3D
		gi.name = "Giostrina"
		gi.position = Vector3(L - 0.45, H, 1.75)
		add_child(gi)
	else:
		_metti("giraffa_metro", Vector3(2.45, 0.05, -L), 0.0)
	var mp := StandardMaterial3D.new()
	# il cartellone rovinato a pastelli a cera (24 ottobre, assets_src/ambienti_interni/poster/rovina.py): dove è
	# strappato o bruciato si vede il pannello rosa sotto
	mp.albedo_texture = load("res://assets/ambienti_interni/texture/cartellone_medusa_infermeria.png")
	mp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mp.roughness = 0.7
	_box(Vector3(0.02, 1.04, 0.79), Vector3(-L + 0.01, 1.85, 1.45), _colore(Color(0.95, 0.75, 0.85)))
	_quad(Vector2(0.75, 1.0), Vector3(-L + 0.022, 1.85, 1.45), Vector3(0, 90, 0), mp)
	# (a 3 mm dal muro: a 12 mm sembravano staccati; quello sopra l'anta della porta nord, aperta contro il muro fino a
	# 2,05 m, va da 2,25 m: si vede tutto anche da sotto l'anta)
	var posti := [[Vector3(-L + 0.003, 2.35, -0.3), 90.0, 0.62], [Vector3(-0.9, 2.25, L - 0.003), 180.0, 0.6],
			[Vector3(L - 0.003, 2.3, 1.75), -90.0, 0.7], [Vector3(1.0, 2.45, -L + 0.003), 0.0, 0.55],
			[Vector3(-1.2, 2.55, -L + 0.003), 0.0, 0.6], [Vector3(L - 0.003, 0.9, 0.55), -90.0, 0.5],
			[Vector3(-L + 0.003, 0.75, 0.6), 90.0, 0.45]]
	if SalaAttesa.attiva:
		# (un terzo più piccoli; quelli sotto la riga di marea se li è portati via l'acqua, e dove c'è la tavola della
		# vista e dove ci sono le tacche il muro è libero)
		posti = posti.filter(func(d): return (d[0] as Vector3).y > MAREA + 0.3)
		posti[0][0] = Vector3(-L + 0.003, 2.45, -1.9)
		posti[1][0] = Vector3(-0.55, 2.35, L - 0.003)
		for d in posti:
			d[2] = float(d[2]) * 0.67
	for i in posti.size():
		var t := load(TEX + "adesivo_%d.png" % (i % 5)) as Texture2D
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.roughness = 0.5
		var h: float = posti[i][2]
		var w := h * float(t.get_width()) / float(t.get_height())
		_quad(Vector2(w, h), posti[i][0], Vector3(0, posti[i][1], 0), m)
	orsetto = _metti("orsetto", Vector3(2.75, 0.686, 1.95 - 0.08), 180.0)
	_metti("trenino", Vector3(-0.9, 0, 1.55 if SalaAttesa.attiva else 1.3), 35.0)
	_metti("cavallo_dondolo", Vector3(-2.45, 0, 0.95), 60.0)
	_forma(Vector3(0.4, 0.8, 1.0), Vector3(-2.45, 0.4, 0.95), 60.0)
	var luna := _lumino_luna()
	var ml := StandardMaterial3D.new()
	ml.albedo_color = Color(1.0, 0.9, 0.7)
	ml.emission_enabled = true
	ml.emission = Color(1.0, 0.8, 0.6)
	ml.emission_energy_multiplier = 3.0
	ml.cull_mode = BaseMaterial3D.CULL_DISABLED
	(luna.get_node(^"Calotta") as MeshInstance3D).material_override = ml
	_mat_lumino = ml
	add_child(luna)
	if SalaAttesa.attiva:
		# (il lumino è accanto alle tacche degli otto bambini, sopra la riga di marea: per questo è ancora acceso)
		luna.position = Vector3(-1.14, 1.34, L)
		luna.rotation_degrees.y = 180.0
		# (larga e piana: arriva fino al lettino, che adesso è dall'altra parte della stanza. Nella 0.6.1 il lumino gli stava accanto;
		# senza, l'orsacchiotto spariva nel nero)
		var lume := _luce(Vector3(-1.22, 1.40, L - 0.60), Color(1.0, 0.75, 0.62), 1.5, 8.0, false)
		lume.omni_attenuation = 0.7
		lume.name = "LuceLumino"
	else:
		luna.position = Vector3(L, 0.45, 0.95)
		luna.rotation_degrees.y = -90.0
		_luce(Vector3(L - 0.3, 0.6, 0.95), Color(1.0, 0.75, 0.7), 0.6, 4.5, false)


## Un disegno a pastello su un muro (senza pannello).
func _figura(file: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + file)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.75
	return m


# --- checkpoint dopo ogni passo -----------------------------------------------------------------------

var _cp: Array[Checkpoint] = []


func _checkpoint() -> void:
	var n := Node3D.new()
	n.name = "Checkpoint"
	add_child(n)
	# si riparte in mezzo alla stanza, verso la scrivania
	var spawn := Marker3D.new()
	spawn.name = "Ripartenza"
	spawn.position = Vector3(1.0 if SalaAttesa.attiva else 0.6, 0, 0.6)
	spawn.rotation_degrees.y = 20.0
	n.add_child(spawn)
	for i in 3:
		var cp := Checkpoint.new()
		cp.name = ["DopoLuce", "DopoRadiografia", "DopoNegatoscopio"][i]
		cp.order = ordine_checkpoint + i * Checkpoint.PASSO
		cp.spawn_point = spawn
		cp.monitoring = false
		n.add_child(cp)
		_cp.append(cp)
	interruttore.powered_changed.connect(func(on: bool): if on: _raggiunto(0))
	# la porta nord: si apre da sola quando colpisci il pulsantone; acceso senza colpo (l'istantanea di un checkpoint, il
	# Continua, le partenze F9) è già aperta. Al colpo powered_changed arriva prima di pressed: l'apertura senza
	# animazione aspetta la fine del fotogramma, e a quel punto l'anta si sta già aprendo.
	# In due tempi ([member due_tempi]): il pulsantone la apre di un palmo, la keycard la spalanca.
	interruttore.pressed.connect(func(): if interruttore.powered: _apri_porta_nord(true, _gradi_adesso()))
	interruttore.powered_changed.connect(func(on: bool): if on: _porta_senza_colpo.call_deferred())
	if interruttore.powered:
		_apri_porta_nord(false, _gradi_adesso())
	# (ripartendo con la keycard o la radiografia già prese quei nodi si sono già tolti, prima di arrivare qui)
	if is_instance_valid(keycard):
		keycard.interacted.connect(_su_keycard)
	if is_instance_valid(radiografia):
		radiografia.interacted.connect(func(_by): _raggiunto(1))
	negatoscopio.radiografia_appoggiata.connect(func(): _raggiunto(2))


## (senza nessuno che la prende, dalle prove, la porta è subito aperta)
func _su_keycard(by: Node) -> void:
	negatoscopio.mostra_ultima()
	if sala_attesa:
		sala_attesa.armato = true
	if interruttore.powered:
		_apri_porta_nord(by != null)


func _porta_senza_colpo() -> void:
	if is_inside_tree():
		_apri_porta_nord(false, _gradi_adesso())


## Vero se la keycard non è più nella cassaforte (presa adesso o in un salvataggio).
func keycard_presa() -> bool:
	var g := GameState.player
	return (g and is_instance_valid(g) and g.has_item(&"keycard")) or not is_instance_valid(keycard) or keycard.is_queued_for_deletion() or not keycard.is_inside_tree()


## Fin dove si apre la porta nord adesso.
func _gradi_adesso() -> float:
	return 180.0 if not due_tempi or keycard_presa() else GRADI_CATENELLA


## La porta nord (l'uscita verso la scala di servizio) è chiusa finché non colpisci il pulsantone (richiesta dell'utente del
## 25 ottobre): con [param animata] (il colpo) si apre da sola fino al muro, col suono della porta del ponte della sala
## pompe ([method _physics_process]); senza, è subito aperta.
func _apri_porta_nord(animata: bool, gradi := 180.0) -> void:
	if _anta_nord == null or gradi <= _arrivo_nord:
		return
	_partenza_nord = _anta_nord.rotation_degrees.y
	_arrivo_nord = gradi
	if _catenella:
		_catenella.visible = gradi < 90.0
	_lama.visible = gradi < 90.0
	if _suono_nord:
		_suono_nord.queue_free()
		_suono_nord = null
	porta_nord_aperta = gradi > 90.0
	# (senza animazione l'anta salterebbe a 180 gradi passando attraverso chi sta dove gira, e la fisica lo sbalzerebbe
	# oltre la porta, dal 31 ottobre nelle pozze: col giocatore sulla sua strada si apre a passi come col colpo, e si
	# ferma davanti a lui; [method _giocatore_sulla_strada])
	if not animata and not _giocatore_sulla_strada():
		_apertura_nord = -1.0
		_anta_nord.rotation_degrees.y = gradi
		return
	_apertura_nord = 0.0


var _partenza_nord := 0.0
var _arrivo_nord := 0.0
var _catenella: Node3D
var _lama: SpotLight3D


## La catenella che ferma la porta nord a un palmo, e la lama di luce colorata delle pozze che passa dallo spiraglio.
func _spiraglio() -> void:
	var largo := _misure_anta_nord.x
	_catenella = Node3D.new()
	_catenella.name = "Catenella"
	add_child(_catenella)
	# dallo stipite (lato della maniglia) al bordo dell'anta aperta di GRADI_CATENELLA
	var perno := _anta_nord.get_parent() as Node3D
	var a := perno.transform * Vector3(-LARGO_PORTA * 0.5 + 0.05, 1.32, 0.075)
	var b := perno.transform * (Transform3D(Basis(Vector3.UP, deg_to_rad(GRADI_CATENELLA)), _anta_nord.position) * Vector3(-largo + 0.05, 1.32, 0.0))
	var acciaio := _colore(Color(0.72, 0.72, 0.70), 0.9, 0.3)
	var n := 13
	for i in n:
		var u := (i + 0.5) / n
		var p := a.lerp(b, u) + Vector3(0, -0.022 * sin(PI * u), 0)
		var mi := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.0052
		t.outer_radius = 0.0085
		t.rings = 10
		t.ring_segments = 5
		mi.mesh = t
		mi.material_override = acciaio
		mi.transform = Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP) * Basis(Vector3.FORWARD, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3(0.8, 1.0, 1.35)), p)
		_catenella.add_child(mi)
	for q in [a, b]:
		_box(Vector3(0.03, 0.05, 0.02), q, acciaio, _catenella)
	_catenella.visible = false
	_lama = SpotLight3D.new()
	_lama.name = "LamaPozze"
	_lama.position = Vector3(PORTA_NORD - 0.55, 1.1, -L - 1.5)
	add_child(_lama)
	_lama.look_at(to_global(Vector3(PORTA_NORD - 0.15, 0.25, -L + 0.4)), Vector3.UP)
	_lama.light_color = Color(0.45, 0.75, 1.0)
	_lama.light_energy = 6.0
	_lama.spot_range = 6.0
	_lama.spot_angle = 30.0
	_lama.shadow_enabled = true
	_lama.light_volumetric_fog_energy = 2.0
	_lama.set_meta(&"risveglio_ignora", true)
	_lama.visible = false


## Vero se l'anta nord, girando da dov'è fino a 180 gradi, toccherebbe il giocatore (ogni 3 gradi: l'anta con il suo
## margine copre i 5 cm in mezzo fino a 1 m dal cardine).
func _giocatore_sulla_strada() -> bool:
	var a := _anta_nord.rotation_degrees.y
	while a < _arrivo_nord:
		if _anta_tocca_giocatore(a):
			return true
		a += 3.0
	return _anta_tocca_giocatore(_arrivo_nord)


## L'apertura col pulsantone, un passo per fotogramma della fisica: l'anta va avanti solo se nella posizione nuova non
## tocca il giocatore (con 5 cm di margine). Se il giocatore è dove gira l'anta, l'anta si ferma prima di toccarlo e il suo
## suono si mette in pausa; appena lui si sposta riparte da lì, e alla fine è sempre aperta contro il muro. (Collaudo di
## ambienti-1 del 25 ottobre: girata da un tween, l'anta spingeva il giocatore fermo nel suo arco di 0,56-1,72 m e lo
## attraversava, con la camera dentro l'anta.)
func _physics_process(delta: float) -> void:
	if _apertura_nord < 0.0 or _anta_nord == null:
		return
	var k := minf(_apertura_nord + delta / (DURATA_APERTURA_NORD if _arrivo_nord > 90.0 else 0.8), 1.0)
	var angolo := lerpf(_partenza_nord, _arrivo_nord, 0.5 - 0.5 * cos(PI * k))
	if _anta_tocca_giocatore(angolo):
		_suono_porta_nord(false)
		return
	_apertura_nord = k
	_anta_nord.rotation_degrees.y = angolo
	_suono_porta_nord(true)
	if k >= 1.0:
		_apertura_nord = -1.0
		if _arrivo_nord < 90.0 and _suono_nord:
			# (la catenella la ferma: un colpo secco, e il cigolio finisce lì)
			_suono_nord.stop()
			Audio.suona(&"cassaforte_clic_b", _catenella.to_global(_catenella.get_child(0).position), 2.0, 0.7)


## Vero se l'anta nord girata di [param angolo] gradi (allargata di [constant MARGINE_ANTA]) tocca il giocatore.
func _anta_tocca_giocatore(angolo: float) -> bool:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not p.is_inside_tree() or not is_inside_tree():
		return false
	var cardine := (_anta_nord.get_parent() as Node3D).global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(angolo)), _anta_nord.position)
	var forma := BoxShape3D.new()
	forma.size = _misure_anta_nord + Vector3(2.0, 0.0, 2.0) * MARGINE_ANTA
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = cardine * Transform3D(Basis.IDENTITY, _centro_anta_nord)
	q.collision_mask = p.collision_layer
	q.collide_with_areas = false
	for r in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if r.get("collider") == p:
			return true
	return false


## Il suono dell'anta nord segue l'anta: parte quando comincia a muoversi, in pausa quando si ferma, riprende da dove era.
## Un suono suo (lo stesso della porta del ponte, con la sua taratura in Audio): quelli di Audio, in pausa, verrebbero
## presi per un altro suono.
func _suono_porta_nord(muove: bool) -> void:
	if _suono_nord == null:
		if not muove:
			return
		var audio := get_node_or_null(^"/root/Audio")
		if audio == null:
			return
		_suono_nord = AudioStreamPlayer3D.new()
		_suono_nord.name = "SuonoPortaNord"
		_suono_nord.stream = audio.call(&"stream_di", &"porta_ponte_apre")
		var t: Array = audio.call(&"taratura", &"porta_ponte_apre")
		_suono_nord.bus = t[0]
		_suono_nord.volume_db = float(t[1])
		_suono_nord.unit_size = float(t[2])
		_suono_nord.max_distance = float(t[3])
		_anta_nord.get_parent().add_child(_suono_nord)
		_suono_nord.position = Vector3(0.0, 1.0, 0.1)
		_suono_nord.play()
		var conteggio: Dictionary = audio.get(&"conteggio")
		conteggio[&"porta_ponte_apre"] = int(conteggio.get(&"porta_ponte_apre", 0)) + 1
		return
	_suono_nord.stream_paused = not muove


func _raggiunto(i: int) -> void:
	GameState.reach_checkpoint.call_deferred(_cp[i])


func _marker() -> void:
	var m := Node3D.new()
	m.name = "Marker"
	add_child(m)
	for d in [["PortaSud", Vector3(PORTA_SUD, 0, L + 0.1)], ["PortaNord", Vector3(PORTA_NORD, 0, -L - 0.1)]]:
		var k := Marker3D.new()
		k.name = d[0]
		k.position = d[1]
		m.add_child(k)


func _process(delta: float) -> void:
	_t += delta
	# (la keycard già presa in un salvataggio può sparire dopo che il pulsante si è riacceso)
	if due_tempi and _arrivo_nord == GRADI_CATENELLA and _apertura_nord < 0.0 and keycard_presa():
		negatoscopio.mostra_ultima()
		_apri_porta_nord(false)
	# il lampeggiante: lampi gialli finché non lo colpisci, poi verde fisso
	var on := interruttore.powered
	var k := 1.0 if on else (1.0 if fmod(_t, 1.6) < 0.25 else 0.0)
	_vetro_lampeggiante.albedo_color = (Color(0.3, 1.0, 0.45, 0.8) if on else Color(1.0, 0.85, 0.2, 0.8))
	_vetro_lampeggiante.emission = Color(0.15, 1.0, 0.3) if on else Color(1.0, 0.75, 0.1)
	_vetro_lampeggiante.emission_energy_multiplier = 3.0 * k
	_luce_lampeggiante.light_color = _vetro_lampeggiante.emission
	_luce_lampeggiante.light_energy = 0.6 * k
	# la luce del negatoscopio segue il pannello (spenta senza corrente: versione A)
	var spot := _luce_negatoscopio as SpotLight3D
	if spot:
		_luce_negatoscopio.light_energy = (0.9 if buia_dopo_pulsante else 3.0) if negatoscopio.e_acceso() else 0.0
		spot.spot_angle = 42.0 if buia_dopo_pulsante else 75.0
	else:
		_luce_negatoscopio.light_energy = ENERGIA_SCHERMO if negatoscopio.e_acceso() else 0.0
	# lo schermo che si accende prova due volte, come un neon vecchio
	if negatoscopio.e_acceso():
		_t_acceso += delta
	else:
		_t_acceso = 0.0
	var su := negatoscopio.salute(_t_acceso)
	_luce_negatoscopio.light_energy *= su
	_luce_negatoscopio.visible = _luce_negatoscopio.light_energy > 0.01
	# (senza rimbalzo della luce, preset basso, i pazienti e il muro ovest restavano quasi neri)
	_riempi.visible = SalaAttesa.attiva and _luce_negatoscopio.visible and int(Grafica.valore("gi")) == 0
	_riempi.light_energy = 0.55 * su * corrente
	if _luce_medico:
		_luce_medico.light_energy = 1.5 * su if negatoscopio.e_acceso() else 0.0
		_luce_medico.visible = _luce_medico.light_energy > 0.01
	if _lama.visible:
		# (il tremito dell'acqua, e i colori che passano)
		_lama.light_energy = 6.0 * (0.8 + 0.2 * sin(_t * 1.7) * sin(_t * 2.9 + 1.0))
		_lama.light_color = Color.from_hsv(0.60 + 0.14 * sin(_t * 0.23), 0.62, 1.0)
	_applica_corrente()


const ENERGIA_SCHERMO := 3.4
var _t_acceso := 0.0
var _luci_stanza: Array[Light3D] = []
var _energie_stanza := PackedFloat32Array()


## La corrente che manca (SalaAttesa.colpo): tutte le luci della stanza per [member corrente], schermo compreso.
func _applica_corrente() -> void:
	negatoscopio.corrente = corrente
	_mat_lumino.emission_energy_multiplier = 3.0 * corrente
	if corrente >= 1.0:
		if not _luci_stanza.is_empty():
			for i in _luci_stanza.size():
				if is_instance_valid(_luci_stanza[i]):
					_luci_stanza[i].light_energy = _energie_stanza[i]
			_luci_stanza.clear()
			_energie_stanza.clear()
		return
	if _luci_stanza.is_empty():
		for l: Light3D in find_children("*", "Light3D", true, false):
			if l != _luce_negatoscopio and l != _riempi and l != _luce_lampeggiante and l != _lama and l != _luce_medico \
					and not (pozzetto and pozzetto.is_ancestor_of(l)):
				_luci_stanza.append(l)
				_energie_stanza.append(l.light_energy)
	for i in _luci_stanza.size():
		if is_instance_valid(_luci_stanza[i]):
			_luci_stanza[i].light_energy = _energie_stanza[i] * corrente
	_luce_negatoscopio.light_energy *= corrente
	_luce_lampeggiante.light_energy *= corrente
	if _luce_medico:
		_luce_medico.light_energy *= corrente
	_lama.light_energy *= corrente
