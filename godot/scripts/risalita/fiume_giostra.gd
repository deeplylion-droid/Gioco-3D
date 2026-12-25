class_name FiumeGiostra
extends Node3D
## La regia del fiume lento nella build di stupore (docs/visione/reparti/risalita_fiume.md): il filo di lampadine lungo
## tutti i rami e lungo la fila, la lucina che corre dove porta la corrente, la velocità del canale tratto per tratto,
## i pezzi del capannone che si vedono solo quando servono. Lo crea fiume_gioco.gd (LUCI_GIOSTRA) alla fine.

const F := preload("res://scripts/risalita/fiume_gioco.gd")

## La velocità della corrente lungo i tratti (metro, m/s): parte piano, è il primo minuto di meraviglia.
const PROFILO := {
	&"Imbarco": [Vector2(0.0, 1.3), Vector2(10.0, 2.0), Vector2(18.0, 2.4)],
	&"Giusto1": [Vector2(0.0, 2.4)],
	&"Giusto2": [Vector2(0.0, 2.4)],
	&"Uscita": [Vector2(0.0, 2.4), Vector2(9.0, 2.2), Vector2(16.0, 1.6), Vector2(23.0, 1.2), Vector2(27.0, 1.8), Vector2(34.0, 2.4)],
}
## Il filo: quanto stanno distanti i pali e quanto fuori dal bordo dell'acqua.
const CAMPATA := 5.2
const PALO_FUORI := 0.34
## La lucina: velocità, quanto corre avanti, quanto aspetta fra una corsa e l'altra.
const LUCINA_V := 9.0
const LUCINA_AVANTI := 27.0
const LUCINA_PAUSA := Vector2(1.1, 2.2)
## Quanto lontano (gradi sull'anello) si disegna ancora quello che sta lungo il canale.
const SETTORE := 78.0
## Che cosa sparisce oltre [constant LONTANO] metri (vedi _raccogli_settori).
const SPENTI_LONTANO: Array[String] = ["roccia_", "transenna", "palma", "ciambella", "CiambellaRiva", "liane", "capanna", "totem", "tornello"]
const LONTANO := 34.0

var casa: Node3D
var filo: FiloLampadine
var arrivi: FiumeArrivi
## Chi ha in mano la lucina: vuoto = la regia normale; chi la prende (lui, le scene) la rimette a &"" quando ha finito.
var lucina_di := &""

var _a_bordo := false
var _attesa := 1.0
var _attesa_fila := 1.5
var _settori: Array = []          # [nodo, angolo, raggio]
var _t_settori := 0.0
var _tutto_acceso := true


func costruisci(pausa: Callable) -> void:
	filo = FiloLampadine.new()
	filo.name = "Filo"
	add_child(filo)
	_tendi_i_fili()
	await pausa.call()
	_tendi_la_fila()
	filo.chiudi()
	_alto_cosi()
	await pausa.call()
	filo.tic.connect(_tic)
	filo.arrivata.connect(_arrivata)
	var fl: FiumeLento = casa.fiume
	for nome: StringName in PROFILO:
		fl.profilo[nome] = PackedVector2Array(PROFILO[nome])
	fl.salito.connect(func() -> void:
		filo.ferma()
		_attesa = 2.0)
	fl.salito.connect(_verde_a.bind(0.08, 2.5))
	arrivi = FiumeArrivi.new()
	arrivi.name = "Arrivi"
	arrivi.giostra = self
	arrivi.fiume = fl
	arrivi.acqua = casa.acqua
	add_child(arrivi)
	fl.artigli_prima_del_morso = 2
	_raccogli_settori()


## Il verde della ciambella: da lontano ti chiama, da seduto si spegne quasi del tutto (sotto gli occhi abbagliava).
func _verde_a(quanto: float, secondi: float) -> void:
	var c: Node3D = casa.fiume.get_node(^"Ciambella")
	if _verdi.is_empty():
		for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(i) as StandardMaterial3D
				if m and m.emission_enabled:
					_verdi.append([m, m.emission_energy_multiplier])
		var a := c.get_node_or_null(^"AloneFosforescente") as OmniLight3D
		if a:
			_verdi.append([a, a.light_energy])
	if _tween_verde:
		_tween_verde.kill()
	_tween_verde = create_tween().set_parallel()
	for v: Array in _verdi:
		_tween_verde.tween_property(v[0], ^"light_energy" if v[0] is Light3D else ^"emission_energy_multiplier", v[1] * quanto, secondi)


var _verdi: Array = []
var _tween_verde: Tween


# --- il filo ------------------------------------------------------------------------------------------------

## Le cose per terra vicino a cui non si pianta un palo: [centro 2D, raggio].
func _ingombri() -> Array:
	var out := []
	for c in casa.get_children():
		var n := c as Node3D
		if n == null or n is MeshInstance3D or n is Light3D or n is StaticBody3D or n.scene_file_path == "" or n.position.y > 0.6:
			continue
		var nome := String(n.name)
		if nome.begins_with("roccia") or nome.begins_with("liane"):
			continue
		out.append([Vector2(n.position.x, n.position.z), 0.95 if nome.begins_with("palma") else 0.6])
	for i in 3:
		var q: Vector3 = casa.to_local((casa.fiume.get_node("Paratia%d" % (i + 1)) as ParatiaFiume).posizione_bersaglio)
		out.append([Vector2(q.x, q.z), 0.8])
	if F.NANNA:      # (il muro della Galleria comincia qui: il palo accanto ci finiva dentro)
		out.append([Vector2(F.MURO_APPRODO, 1.7), 0.55])
	return out


func _posto_palo(t: TrattoFiume, s: float, ingombri: Array) -> Array:
	for sposta: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var ss := s + sposta
		var d := casa.global_basis.inverse() * t.direzione(ss)
		var p := casa.to_local(t.punto(ss)) - d.cross(Vector3.UP).normalized() * (F.W * 0.5 + PALO_FUORI)
		p.y = 0.0
		if not casa._sulla_banchina(p, 0.12):
			continue
		# (niente pali davanti ai teatrini: lì il filo passa alto da una quinta all'altra)
		if casa.scene.values().any(func(sc: ScenaGiostra) -> bool: return sc._sul_palco(p)):
			continue
		if ingombri.any(func(i: Array) -> bool: return (i[0] as Vector2).distance_to(Vector2(p.x, p.z)) < i[1]):
			continue
		return [p, ss]
	return []


func _tendi_i_fili() -> void:
	var ing := _ingombri()
	var ultimo := {}       # tratto -> [aggancio, metri] dell'ultimo palo
	for nome: String in ["Imbarco", "Giusto1", "Giusto2", "Uscita", "Sbagliato1", "Sbagliato2", "Sbagliato3"]:
		var t: TrattoFiume = casa.tratti[nome]
		var lungo := t.lunghezza()
		var ancore := []
		var da := 2.6
		var a := lungo - F.CONCA - 0.7
		if nome != "Imbarco":
			var prima: String = {"Giusto1": "Imbarco", "Sbagliato1": "Imbarco", "Giusto2": "Giusto1", "Sbagliato2": "Giusto1",
					"Uscita": "Giusto2", "Sbagliato3": "Giusto2"}[nome]
			ancore.append([ultimo[prima][0], ultimo[prima][1] - (casa.tratti[prima] as TrattoFiume).lunghezza()])
			# il capo della trave del portale, dalla parte di fuori
			var g := {"1": 90.0, "2": 180.0, "3": 270.0}
			var gradi: float = g[nome[-1]] if nome.begins_with("Sba") else {"Giusto1": 90.0, "Giusto2": 180.0, "Uscita": 270.0}[nome]
			var c := F.anello(gradi)
			var d := -c.normalized()
			if not nome.begins_with("Sba"):
				d = Vector3(cos(deg_to_rad(gradi)), 0, sin(deg_to_rad(gradi))) if nome != "Uscita" else c.normalized()
			var e := d.cross(Vector3.UP).normalized()
			ancore.append([c + d * (F.CONCA - 0.41) - e * (F.W * 0.5 + 0.4) + Vector3.UP * 3.5, F.CONCA, 0.3])
			da = F.CONCA + 3.4
		if nome.begins_with("Sba"):
			a = F.R - F.VASCA - F.SCIVOLO_L - 0.6
		elif nome == "Uscita":
			a = lungo - 1.2 if not F.NANNA else 5.2      # nella Galleria niente filo: lì ci sono le stelle
		var n := maxi(1, roundi((a - da) / CAMPATA))
		for i in n + 1:
			var q := _posto_palo(t, lerpf(da, a, float(i) / n), ing)
			if q.is_empty() or (not ancore.is_empty() and q[1] - ancore[-1][1] < 1.5):
				continue
			ancore.append([filo.palo(q[0]), q[1]])
		ultimo[nome] = ancore[-1]
		filo.aggiungi_filo(StringName(nome), ancore)
		if nome == "Imbarco":
			_primo_palo = ancore[0]


var _primo_palo: Array = []
var _fila_da := Vector3.ZERO
var _fila_dir := Vector3.FORWARD


## Il ramo della fila: dalla porta d'ingresso, dietro le transenne di sinistra, fino alla ciambella verde.
func _tendi_la_fila() -> void:
	_fila_da = Vector3(F.INGRESSO_X, 0, F.Z0 + 1.0)
	_fila_dir = (F.FINE_FILA - _fila_da).normalized()
	var sinistra := -_fila_dir.cross(Vector3.UP).normalized()
	var ing := _ingombri().filter(func(i: Array) -> bool:
		var q := Vector3(i[0].x, 0, i[0].y) - _fila_da
		return absf(q.dot(sinistra) - 0.85) > 0.12 or q.dot(_fila_dir) > _fila_da.distance_to(F.FINE_FILA))
	var lungo := _fila_da.distance_to(F.FINE_FILA)
	var ancore := []
	var n := roundi(lungo / CAMPATA)
	for i in n + 1:
		for sposta: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var s := clampf(lungo * i / n + sposta, 1.2, lungo)
			var p := _fila_da + _fila_dir * s + sinistra * 1.02
			if ing.any(func(q: Array) -> bool: return (q[0] as Vector2).distance_to(Vector2(p.x, p.z)) < (0.3 if q[1] < 0.9 else 0.95)):
				continue
			if ancore.is_empty() or s - ancore[-1][1] > 1.5:
				ancore.append([filo.palo(p), s])
			break
	ancore.append([_primo_palo[0], (ancore[-1][1] as float) + (ancore[-1][0] as Vector3).distance_to(_primo_palo[0])])
	filo.aggiungi_filo(&"Fila", ancore, 0.16)


# --- «alto così» ----------------------------------------------------------------------------------------

## A che metro della fila sta il cartonato, quanto è lontano dall'asse, e di quanto si gira verso chi arriva (gradi). Sta al
## posto di un pezzo di transenna di destra: la mano arriva sulla riga delle transenne.
const ALTO_S := 13.6
const ALTO_FUORI := 1.3
const ALTO_GIRO := 38.0


## Nella fila, contro la transenna di destra: Jilly di cartone col braccio teso, «alto così per salire», e sotto la sua mano
## l'asta con le tacche dei sei. Salgono, poi si fermano tutte lì, un dito sotto la mano, finché il legno è bucato.
func _alto_cosi() -> void:
	var destra := _fila_dir.cross(Vector3.UP).normalized()
	var n := Node3D.new()
	n.name = "AltoCosi"
	# guarda la strada (+Z), con +X indietro lungo la fila: la mano, a sinistra di chi la guarda, sta più avanti
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(ALTO_GIRO)) * Basis(-_fila_dir, Vector3.UP, -destra),
			_fila_da + _fila_dir * ALTO_S + destra * ALTO_FUORI)
	casa.add_child(n)
	# la transenna di quel pezzo non c'è più (la sua collisione resta: di lì non si esce)
	for c in casa.get_children():
		if String(c.name).begins_with("transenna"):
			var q := (c as Node3D).position - _fila_da
			if absf(q.dot(_fila_dir) - ALTO_S) < 1.7 and q.dot(destra) > 0.4:
				(c as Node3D).visible = false
	var tex := load("res://assets/fiume_stupore/cartonato_lei.png") as Texture2D
	var alto := 1.62
	var largo := alto * tex.get_width() / tex.get_height()
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.roughness = 0.75
	var retro := StandardMaterial3D.new()
	retro.albedo_texture = tex
	retro.albedo_color = Color(0.30, 0.22, 0.15)
	retro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	retro.roughness = 0.95
	# due facce a 6 mm, appena inclinata indietro contro la ringhiera
	for k in 2:
		var f := MeshInstance3D.new()
		f.name = "Cartonato%d" % k
		var q := QuadMesh.new()
		q.size = Vector2(largo, alto)
		f.mesh = q
		f.material_override = m if k == 0 else retro
		f.transform = Transform3D(Basis(Vector3.RIGHT, -0.05) * Basis(Vector3.UP, PI * k), Vector3(0, 0, -0.006 * k)) \
				* Transform3D(Basis(), Vector3(0, alto * 0.5, 0))
		if k == 1:
			f.scale.x = -1.0
			retro.cull_mode = BaseMaterial3D.CULL_DISABLED
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(f)
	# l'asta, sotto la mano
	var asta := MeshInstance3D.new()
	asta.name = "Asta"
	var b := BoxMesh.new()
	b.size = Vector3(0.23, 1.7, 0.022)
	asta.mesh = b
	var legno := StandardMaterial3D.new()
	legno.albedo_color = Color(0.25, 0.19, 0.13)
	legno.roughness = 0.9
	asta.material_override = legno
	asta.position = Vector3(-largo * 0.5 + 0.1, 0.85, 0.035)
	n.add_child(asta)
	var tacche := MeshInstance3D.new()
	tacche.name = "Tacche"
	var qt := QuadMesh.new()
	qt.size = Vector2(0.23, 1.7)
	tacche.mesh = qt
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = load("res://assets/fiume_stupore/asta_tacche.jpg")
	mt.roughness = 0.8
	tacche.material_override = mt
	tacche.position = asta.position + Vector3(0, 0, 0.0115)
	n.add_child(tacche)


# --- la lucina ----------------------------------------------------------------------------------------------

## I pezzi di filo da [param da] a [param a] metri davanti alla ciambella, dove porta adesso la corrente.
func strada_davanti(da: float, a: float) -> Array:
	var fl: FiumeLento = casa.fiume
	var out := []
	var t := fl.tratto
	var s0 := fl.s + da
	var s1 := fl.s + a
	for i in 4:
		if t == null:
			break
		var f: FiloLampadine.Filo = filo.fili.get(StringName(t.name))
		if f == null:
			break
		var fine: float = f.s[-1]
		out.append([StringName(t.name), clampf(s0, f.s[0], fine), minf(s1, fine)])
		if s1 <= fine or t.uscita or t.seguente() == null or t.ramo_sbagliato:
			break
		var l := t.lunghezza()
		t = t.seguente()
		# (il filo del ramo dopo comincia dall'ultimo palo di questo, coi metri negativi)
		s0 = -100.0
		s1 -= l
	return out


## La lucina corre avanti dalla ciambella; ritorna la strada fatta.
func corri_avanti(quanto := LUCINA_AVANTI, sfuma := 5.0) -> void:
	filo.corri(strada_davanti(1.0, quanto), LUCINA_V, sfuma)


## La lucina arriva da davanti e ti passa sopra: qualcosa è alle tue spalle. Girati.
func corri_indietro(quanto := 22.0) -> void:
	var p := strada_davanti(-6.0, quanto)
	p.reverse()
	filo.corri(p.map(func(q: Array) -> Array: return [q[0], q[2], q[1]]), LUCINA_V * 0.8, 1.5)


func _arrivata() -> void:
	_attesa = randf_range(LUCINA_PAUSA.x, LUCINA_PAUSA.y)
	_attesa_fila = 2.2


func _tic(dove: Vector3) -> void:
	Audio.suona_limitato("lucina", 0.05, &"lucina_tic", dove, -8.0, randf_range(0.94, 1.06))


func _process(delta: float) -> void:
	if casa == null or filo == null or not casa.costruita:
		return
	var fl: FiumeLento = casa.fiume
	if fl.a_bordo():
		_a_bordo = true
		_tieni_la_lancia(delta, fl)
		if casa.galleria:
			_galleria(fl)
		_t_settori -= delta
		if _t_settori <= 0.0:
			_t_settori = 0.15
			_aggiorna_settori()
		if lucina_di == &"" and not filo.in_corsa and fl.corrente_accesa():
			_attesa -= delta
			if _attesa <= 0.0:
				corri_avanti()
		return
	if not _tutto_acceso:
		_accendi_tutto()
	if _a_bordo:
		_a_bordo = false
		casa.acqua.calma_in = 2.0
		casa.acqua.calma_voluta = 0.0
		_lancia_messa = -1
		var c := Corpo.di(GameState.player) if is_instance_valid(GameState.player) else null
		if c:
			c.lancia(Corpo.Lancia.AUTO)
		_verde_a(1.0, 1.0)
	if lucina_di != &"" or filo.in_corsa or fl.arrivato or GameState.player == null or not is_instance_valid(GameState.player):
		return
	# a piedi nella piazza: dalla tua altezza della fila fino al verde
	var q := casa.to_local(GameState.player.global_position)
	if absf(q.y) > 1.5 or not (F.in_piazza(q) or q.distance_to(_fila_da) < 3.0):
		return
	_attesa_fila -= delta
	if _attesa_fila <= 0.0:
		var f: FiloLampadine.Filo = filo.fili[&"Fila"]
		var s := (q - _fila_da).dot(_fila_dir)
		filo.corri([[&"Fila", clampf(s + 1.0, f.s[0], f.s[-1] - 3.0), f.s[-1]]], LUCINA_V, 1.0)


## Seduti la lancia sta bassa, in una mano sola (se no copre gli stivali e l'acqua), e torna in mira appena spruzzi, mentre
## lui attacca e davanti ai dischi.
var _in_mira := 0.0
var _lancia_messa := -1


func _tieni_la_lancia(delta: float, fl: FiumeLento) -> void:
	if casa.ninna and casa.ninna.in_corso():
		_lancia_messa = -1
		return
	var pack := fl.giocatore.water_pack
	_in_mira = maxf(0.0, _in_mira - delta)
	if pack and pack.is_spraying or arrivi.in_corso in [FiumeArrivi.Arrivo.MANO, FiumeArrivi.Arrivo.DIETRO]:
		_in_mira = 1.6
	var vuole := Corpo.Lancia.AUTO if _in_mira > 0.0 else Corpo.Lancia.UNA_MANO
	if vuole != _lancia_messa:
		_lancia_messa = vuole
		var c := Corpo.di(fl.giocatore)
		if c:
			c.lancia(vuole)


## Entrando nella Galleria: clac, la luce nera, le stelle a onda, e il carillon che si scarica. Uscendo resta accesa.
const CALMA_GALLERIA := 0.82
var _carillon := false


func _galleria(fl: FiumeLento) -> void:
	var dentro := StringName(fl.tratto.name) == &"Uscita" and fl.s > 8.2
	if dentro and not _carillon:
		_carillon = true
		casa.galleria.si_accende()
		# (qui dentro il pelo è già quasi fermo: il cielo si specchia per tutta la strada)
		casa.acqua.calma_in = 5.0
		casa.acqua.calma_voluta = CALMA_GALLERIA
		Audio.suona(&"carillon_ninna", casa.to_global(Vector3(GalleriaNanna.ISOLA, 0.6, 14.0)), 2.0)
	elif not dentro and _carillon and StringName(fl.tratto.name) != &"Uscita":
		_carillon = false
		casa.galleria.spegni()
		casa.acqua.calma_in = 2.0
		casa.acqua.calma_voluta = 0.0


# --- i settori ----------------------------------------------------------------------------------------------

## Sui binari si sa sempre dove si è: quello che sta sull'anello dall'altra parte del capannone non si disegna.
func _raccogli_settori() -> void:
	for c in casa.get_children():
		var n := c as Node3D
		if n == null or n is StaticBody3D or n == self or n == casa.fiume or not n.visible:
			continue
		var p := n.position
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var b := n.transform * (n as MeshInstance3D).get_aabb()
			if maxf(b.size.x, b.size.z) > 9.0:
				continue
			p = b.get_center()
		elif n is MultiMeshInstance3D:
			continue
		var r := Vector2(p.x, p.z).length()
		if r > 16.0 and p.x > F.MURO_APPRODO:
			_settori.append([n, fposmod(rad_to_deg(atan2(p.x, -p.z)), 360.0), r])
	# oltre i 32 m le luci del capannone sono già sfumate (fiume_gioco.gd, _luce): roccia e arredi lì sono nero su nero, e di
	# traverso all'anello erano un milione di triangoli. Insegne, paratie, lampade e scene non si toccano.
	for c in casa.get_children():
		# (le lampade a gabbia restano, ma da lontano col modello leggero: 15 mila triangoli per 30 cm)
		if c.scene_file_path.get_file() in ["lampada_gabbia.glb", "lampada_emergenza.glb"]:
			for g: GeometryInstance3D in c.find_children("*", "GeometryInstance3D", true, false):
				g.lod_bias = 0.3
		var nome := String(c.name)
		if not SPENTI_LONTANO.any(func(k: String) -> bool: return nome.begins_with(k)):
			continue
		for g: GeometryInstance3D in c.find_children("*", "GeometryInstance3D", true, false):
			g.visibility_range_end = LONTANO
			g.visibility_range_end_margin = 2.0


func _aggiorna_settori() -> void:
	var fl: FiumeLento = casa.fiume
	var q := casa.to_local(fl.ciambella())
	var r := Vector2(q.x, q.z).length()
	if r < 13.0:
		if not _tutto_acceso:
			_accendi_tutto()
		return
	var g := fposmod(rad_to_deg(atan2(q.x, -q.z)), 360.0)
	var largo := SETTORE if r > F.R - 1.5 else 100.0
	if F.NANNA and q.x < F.MURO_APPRODO and q.z > 6.0:      # (dentro la Galleria l'anello si vede solo dai due portali)
		g = 270.0
		largo = 38.0
	_tutto_acceso = false
	for e: Array in _settori:
		if is_instance_valid(e[0]):
			(e[0] as Node3D).visible = absf(angle_difference(deg_to_rad(e[1]), deg_to_rad(g))) < deg_to_rad(largo)


func _accendi_tutto() -> void:
	_tutto_acceso = true
	for e: Array in _settori:
		if is_instance_valid(e[0]):
			(e[0] as Node3D).visible = true
