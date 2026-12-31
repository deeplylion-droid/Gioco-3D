class_name RisalitaGioco
extends Node3D
## Le stanze nuove della strada di risalita (tappa 7, GDD "Allungare il capitolo", nota approvata il 18
## ottobre in docs/proposte/fiume_infermeria/nota_logica.md), messe nello scafo:
## - il capannone del fiume lento (scenes/risalita/fiume.tscn), a sud del raccordo e a ovest della sala
##   pompe, con il pavimento 5,4 m sotto la sala grande;
## - dalla porta di servizio dell'approdo, la zona del personale (un corridoio corto) e l'infermeria
##   (scenes/risalita/infermeria.tscn);
## - dalla porta nord dell'infermeria la scala di servizio, che sale di 5,4 m e arriva nel corridoio C3,
##   davanti al magazzino dei gonfiabili (il punto dove arrivava il corridoio di prima).
## Coordinate della sala principale (questo nodo sta nell'origine). Dal raccordo si arriva al capannone
## con [method _scala_fiume] (scelta β dell'utente, 21 ottobre): dalla porta di servizio nel tratto basso
## del corridoio C2 una scala scende di 3,6 m e un corridoio porta all'ingresso del capannone.
## Per non disegnare il capannone (quasi 3 milioni di triangoli e una sessantina di luci) quando non si
## vede, le stanze sono visibili solo col giocatore dentro la strada nuova o vicino alle sue porte.
## Per la memoria (23 ottobre, le schede da 4 GB) le due stanze non stanno sempre nella sala: si caricano in un
## thread dalla sala pompe in poi ([method _serve]) e si scaricano quando il giocatore è andato oltre il
## magazzino; lo stato dei loro oggetti lo tiene GameState ([method GameState.parcheggia]). I corridoi e le scale
## di qui (pochi box) restano sempre.

const SCENA_FIUME := "res://scenes/risalita/fiume.tscn"
const SCENA_INFERMERIA := "res://scenes/risalita/infermeria.tscn"
## La stanza delle pozze colorate, dietro la porta nord dell'infermeria (GDD, scelte dell'utente del 31 ottobre): si
## carica con il fiume e l'infermeria.
const SCENA_POZZE := "res://scenes/risalita/stanza_pozze.tscn"
## I file che le due stanze caricano con load() mentre si costruiscono (modelli, materiali, texture): il thread li
## carica prima, così la costruzione non ferma il gioco. Lo rifà tests/aggiorna_risorse_risalita.gd;
## test_risalita_tardi controlla che sia completo.
const ELENCO_RISORSE := "res://scenes/risalita/risorse_stanze.json"
## Un materiale senza texture per ogni shader delle stanze che la sala non ha già: tenuti da subito, come quelli della
## torre (SalaTorre.materiali_campione), così quegli shader non si compilano a gioco avviato. Lo rifà lo stesso
## strumento.
const CAMPIONI := "res://scenes/risalita/materiali_campione.tres"
## I collezionabili delle stanze: contano nel totale anche quando le stanze non sono caricate (il visore delle
## Polaroid mostra il totale vero dall'inizio): la pecora nell'infermeria, la P16 all'approdo del fiume.
## test_risalita_tardi controlla il totale.
const COLLEZIONABILI := [[&"polaroid", &"PolaroidPecora"], [&"polaroid", &"p16"]]
## Distanza dalle zone delle stanze sotto cui si disegnano (e devono esserci: se il thread non ha finito, si
## finisce di caricarle lì, con un attimo di fermo).
const VICINO := 4.0
## Margine attorno alle zone dentro cui le stanze devono essere finite (si accelera la costruzione, o si caricano lì
## se il thread non le ha ancora): stretto, così la metà nord della sala pompe, sotto il corridoio del fiume ma
## dentro il margine di [constant VICINO], ne resta fuori (collaudo del 23 ottobre).
const DENTRO := 1.0
## Distanza sotto cui servono anche fuori dal tratto della strada nuova (tornando indietro dal magazzino), e
## sopra cui, se non servono, si scaricano.
const RITORNO := 10.0
const LONTANO := 14.0
## I checkpoint della strada nuova: dalla sala pompe (60) al magazzino escluso (la serranda, 160).
const ORDINE_DA := 60
const ORDINE_A := 160
## Il rosso che passa (risalita_fiume.md, 12): nella scala di servizio e nel corridoio verso il fiume le lampade d'emergenza
## girano. Falso: ferme, com'erano (scelta «luce di adesso» del 30 ottobre).
const ROSSO_CHE_PASSA := true
## Lo show di Jilly (0.8.0): camerini, teatro d'ombre, vasca. Vero: C3 è chiusa dalla grata verde e si passa dalla porta degli
## artisti, fino al vano oltre la grata. Falso: la porta degli artisti resta chiusa e C3 è aperta, com'era.
static var show_attivo := true
const M := preload("res://scripts/risalita/misure_stanze.gd")

## La quota dei pavimenti nuovi (la sala grande è a 0).
const Y := -5.4
## Il capannone: girato di -90 gradi (il suo ovest, con l'approdo, guarda a nord), centro dell'anello.
const CENTRO_FIUME := Vector3(-35.0, Y, 92.0)
## L'infermeria: la porta sud allineata con la porta dell'approdo, 3 m più a nord.
const CENTRO_INFERMERIA := Vector3(-35.0 - M.INFERMERIA_PORTA_SUD, Y, 51.0 - 3.0 - M.INFERMERIA_L)
## La stanza delle pozze: il centro della griglia delle pozze sul pavimento, davanti alla porta nord dell'infermeria;
## l'interno va fino al muro dell'infermeria (vedi stanza_pozze.gd).
const CENTRO_POZZE := Vector3(CENTRO_INFERMERIA.x + M.INFERMERIA_PORTA_NORD, Y, CENTRO_INFERMERIA.z - M.INFERMERIA_L - 0.1 - M.POZZE_MEZZA)
## La porta nel muro ovest del corridoio C3 (z da 37,95 a 38,95, tra i gonfiabili e gli oggetti appesi).
const PORTA_C3 := Vector3(-16.15, 0.0, 38.45)
## La porta di servizio nel muro est del tratto basso di C2 (x da 4,6 a 5,6, pavimento a -1,8; la fa
## tools/blender/ambienti2_raccordo.py) e la faccia esterna di quel muro.
const PORTA_C2 := Vector3(5.1, -1.8, 47.16)
## La fascia della scala verso il fiume (z): oltre il muro est della sala pompe (z 48) e prima del vano
## scala del raccordo (z 51,7); in basso passa sopra il corridoio R1 (soffitto a -6).
const SCALA_FIUME_Z := 48.2
## Il corridoio che sale verso nord fino all'ingresso del capannone, tra il suo muro (x -6,1) e il
## raccordo (x -2,7).
const CORRIDOIO_FIUME_X := -5.9
## La scala di servizio: larga 2 m, corre verso est lungo z = PORTA_C3.z.
const SCALA_LARGA := 2.0
## Gli oblò con lei dietro il vetro (GDD "Jilly dietro gli oblò", richiesta dell'utente del 24 ottobre sera: "Mettilo
## in tutti e tre"): il centro sulla faccia del muro dalla parte del corridoio, a 1,5 m dal pavimento. Dietro ogni muro
## c'è il vuoto dello scafo per la vasca (controllato con tests/collaudo/sonda_spazi.gd) e le vasche sono grandi quanto
## lei, ferma e mentre si stacca (le sue ossa, misurate posa per posa): nel corridoio verso il fiume a est, verso il
## raccordo (libero da z 54,5 e per quasi 10 m); nel corridoio del personale a ovest, fra infermeria e capannone (largo
## solo 2,56 m, profondo quanto si vuole); nel tratto in piano della scala di servizio a nord (libero per 6,7 m, da -6 a
## 14 m d'altezza: lei a testa in giù ha il corpo in alto).
## Il raggio del foro tondo nel muro per gli oblò: fra il bordo del vetro e quello della flangia d'ottone (0,68-0,8 m).
const FORO_OBLO := 0.74
const OBLO_FIUME := Vector3(-3.9, Y + 1.5, 58.0)
const OBLO_PERSONALE := Vector3(-36.0, Y + 1.5, 49.6)
const OBLO_SERVIZIO := Vector3(-21.5, 1.5, 37.45)
const ALZATA := 0.18
const PEDATA := 0.28
## Il bambino col cubo dei bambini visti di sfuggita, nel corridoio del fiume (preload: si carica col thread della zona).
const BAMBINO_CUBO := preload("res://scenes/creature/bambino_cubo.tscn")
## Il foglio DF del bambino con la scatola (build 0.5.0, «La storia»): l'omino sulla ciambella che spruzza lo squalo.
const DISEGNO_DF := preload("res://assets/storia_disegni/disegno_df.jpg")
## L'arredo del corridoio del fiume (tools/blender/corridoio_fiume.py), nelle coordinate della sala.
const ARREDO_CORRIDOIO := preload("res://assets/ambienti_tecnici/corridoio_fiume/corridoio_fiume.gltf")

## Falso: le stanze si caricano subito in _ready e restano sempre, come prima (strumenti e test che le vogliono
## sempre). Lo stesso con Engine.set_meta(&"risalita_subito", true).
@export var a_richiesta := true
## Il deposito dei premi sotto il magazzino (0.8.0): il furto della tessera, lo scivolo, il montacarichi. Falso: il lettore
## torna com'era e il muro del magazzino resta chiuso.
static var deposito_attivo := true
var deposito: DepositoARichiesta
var fiume: Node3D
var infermeria: Node3D
var pozze: Node3D
## Le quinte dello show, dietro la porta degli artisti.
var quinte: ZonaQuinte
## La vasca dello show e il corridoio che riporta in C3 (solo con [member show_attivo]).
var vasca_show: ZonaVasca
## Vero mentre la stanza delle pozze, costruita subito, si disegna fuori vista con lei in posa.
var riscaldo_pozze := false
var _in_caricamento := false
# i file chiesti al thread, e quelli già arrivati (tenuti finché le stanze non sono costruite)
var _richiesti: PackedStringArray = []
var _tenuti: Array[Resource] = []
# il capannone che si sta costruendo a pezzi (fiume resta vuoto finché non è finito)
var _fiume_nuovo: Node3D
## Vero: il giocatore è arrivato prima che le stanze fossero pronte, si costruiscono a pezzi più grandi.
var _accelerata := false
## Le stanze si stanno riaccendendo a pezzi.
var _riaccendendo := false
var _campioni: Array = []
var _corpo: StaticBody3D
var _mat_cemento: StandardMaterial3D
var _mat_lamiere: StandardMaterial3D
var _mat_pericolo: StandardMaterial3D
var _mat_giallo: StandardMaterial3D
## Il nastro e la fascia in cima alla scala di servizio, appena fosforescenti ([method _strisce_cima_scala]).
var _mat_nastro: StandardMaterial3D
var _mat_fascia: StandardMaterial3D
var _mat_pav: Material
var _zone: Array[AABB] = []
## Il fondo nero dietro il vano della porta del capannone, finché le stanze non sono pronte ([method _fondo_vano]).
var fondo_vano: MeshInstance3D


func _ready() -> void:
	# (le stanze di questa Risalita non ci sono ancora: lo stato di AttesaZone è statico e dopo una ripartenza diceva
	# ancora «pronta» per le stanze della sala di prima, come la sala fa per la torre e il tunnel)
	AttesaZone.non_pronta(&"risalita")
	# gli stessi materiali dei muri del raccordo (tools/blender/ambienti2_raccordo.py): zoccolo e soffitto di
	# cemento, sopra lamiere rivettate; in proiezione dal mondo, così i pezzi si continuano
	_mat_cemento = _materiale("Concrete042C", 2.5)
	_mat_lamiere = _materiale("MetalPlates013", 2.0)
	_mat_pericolo = _materiale("PaintedMetal016", 0.6)
	_mat_giallo = _materiale("PaintedMetal006", 1.0)
	_mat_giallo.albedo_texture = load("res://assets/ambienti_tecnici/texture/vernice_giallo_Color.jpg")
	_mat_pav = load("res://assets/fiume_lento/mat_cemento.tres")
	_materiali_strisce()
	_corpo = StaticBody3D.new()
	_corpo.name = "Corridoi"
	add_child(_corpo)
	for c in COLLEZIONABILI:
		GameState.register_collectible(c[0], c[1])
	if a_richiesta and not Engine.has_meta(&"risalita_subito") and ResourceLoader.exists(CAMPIONI):
		_campioni = (load(CAMPIONI).get_meta(&"materiali", []) as Array).duplicate()
		for m in _campioni:
			(m as Material).get_rid()   # lo shader si crea adesso, non al primo uso
	# (anche quelli del nastro e della fascia fosforescenti: nella sala all'avvio non c'è un materiale come loro)
	_campioni.append(_mat_nastro)
	_campioni.append(_mat_fascia)
	_mat_nastro.get_rid()
	_mat_fascia.get_rid()
	# (un pezzo per fotogramma quando si entra dalla schermata di caricamento, se no tutti adesso: CodaSala)
	for pezzo: Callable in [_zona_personale, _scala_di_servizio, _scala_fiume, _pronta]:
		CodaSala.fai(self, pezzo)


func _pronta() -> void:
	# le zone dove le stanze si vedono: il capannone, l'infermeria con i corridoi, e un margine
	_zone.append(AABB(Vector3(-64.0, Y - 2.0, 50.0), Vector3(58.5, 12.0, 71.0)))
	_zone.append(AABB(Vector3(-41.0, Y - 2.0, 36.5), Vector3(26.0, 11.0, 15.0)))
	# la stanza delle pozze e il piede della scala di servizio, a nord dell'infermeria
	_zone.append(AABB(Vector3(-43.5, Y - 2.0, 30.5), Vector3(17.0, 11.0, 11.5)))
	_zone.append(AABB(Vector3(CORRIDOIO_FIUME_X, Y - 1.0, 46.0), Vector3(13.0, 7.0, 22.0)))
	# subito: senza richiesta, senza giocatore (strumenti), o ripartendo vicino alle stanze (un checkpoint
	# della strada nuova: l'istantanea si applica dopo, alle stanze già al loro posto)
	# (il giocatore qui non c'è ancora: viene dopo nella sala)
	if Engine.has_meta(&"risalita_subito"):
		a_richiesta = false
	if deposito_attivo:
		deposito = DepositoARichiesta.new()
		deposito.name = "Deposito"
		add_child(deposito)
	var subito := not a_richiesta
	if not subito and GameState.is_restoring():
		var pos: Array = (GameState.snapshot.get("player", {}) as Dictionary).get("position", [])
		subito = pos.size() == 3 and _vicino(Vector3(pos[0], pos[1], pos[2])) and not _nel_deposito(Vector3(pos[0], pos[1], pos[2]))
	if subito and CodaSala.attiva:
		CodaSala.in_testa_lunga(self, _stanze_in_coda)
	elif subito:
		_metti_stanze(load(SCENA_FIUME) as PackedScene, load(SCENA_INFERMERIA) as PackedScene, false)


# --- pezzi di corridoio --------------------------------------------------------------------------------

func _materiale(nome: String, metri: float) -> StandardMaterial3D:
	const T := "res://assets/ambienti_tecnici/texture/"
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(T + nome + "_Color.jpg")
	m.normal_enabled = true
	m.normal_texture = load(T + nome + "_NormalGL.jpg")
	m.roughness_texture = load(T + nome + "_Metalness-" + nome + "_Roughness.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_texture = m.roughness_texture
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metri
	return m


## Un muro come quelli del raccordo: zoccolo di cemento alto 1 m sopra [param base], lamiere sopra. [param buco]:
## [centro nel mondo, mezzo lato] di un buco quadrato (per un oblò, ObloLei.buco()), o vuoto.
func _muro(size: Vector3, pos: Vector3, base: float, buco := []) -> void:
	var y0 := pos.y - size.y * 0.5
	var zc := minf(base + 1.0, y0 + size.y)
	if zc > y0 + 0.01:
		_box_bucato(Vector3(size.x, zc - y0, size.z), Vector3(pos.x, (y0 + zc) * 0.5, pos.z), _mat_cemento, buco)
	var y1 := y0 + size.y
	if y1 > zc + 0.01:
		_box_bucato(Vector3(size.x, y1 - zc, size.z), Vector3(pos.x, (zc + y1) * 0.5, pos.z), _mat_lamiere, buco)


## Un box di muro (sottile in x o in z) col buco quadrato [param buco] ([centro, mezzo lato], vedi [method _muro]):
## fino a quattro box intorno al buco, o il box intero se il buco non lo tocca.
func _box_bucato(size: Vector3, pos: Vector3, m: Material, buco: Array) -> void:
	if buco.is_empty():
		_box(size, pos, m)
		return
	var c: Vector3 = buco[0]
	var r: float = buco[1]
	var asse := 2 if size.x < size.z else 0          # l'asse lungo, orizzontale, del muro
	var lo := pos - size * 0.5
	var hi := pos + size * 0.5
	if buco.size() > 2:
		_box_bucato_tondo(size, pos, m, c, float(buco[2]), asse)
		return
	var b0 := Vector2(c[asse] - r, c.y - r)
	var b1 := Vector2(c[asse] + r, c.y + r)
	if b1.x <= lo[asse] or b0.x >= hi[asse] or b1.y <= lo.y or b0.y >= hi.y:
		_box(size, pos, m)
		return
	b0 = Vector2(maxf(b0.x, lo[asse]), maxf(b0.y, lo.y))
	b1 = Vector2(minf(b1.x, hi[asse]), minf(b1.y, hi.y))
	# [da, a lungo il muro, da, a in altezza]
	for q in [[lo[asse], b0.x, lo.y, hi.y], [b1.x, hi[asse], lo.y, hi.y], [b0.x, b1.x, lo.y, b0.y], [b0.x, b1.x, b1.y, hi.y]]:
		if q[1] - q[0] < 0.005 or q[3] - q[2] < 0.005:
			continue
		var s := size
		var p := pos
		s[asse] = q[1] - q[0]
		p[asse] = (q[0] + q[1]) * 0.5
		s.y = q[3] - q[2]
		p.y = (q[2] + q[3]) * 0.5
		_box(s, p, m)


## Un box di muro col buco tondo di raggio [param rt] centrato in [param c] (per un oblò senza piastra, scelta
## dell'utente del 25 ottobre: il muro arriva fino alla cornice d'ottone). Lo stesso muro (stesso materiale triplanare,
## stessi box): sopra e sotto il buco i box interi, nella fascia del buco strisce alte 4 cm a destra e a sinistra della
## corda (il gradino resta sotto la flangia d'ottone, larga 12 cm).
func _box_bucato_tondo(size: Vector3, pos: Vector3, m: Material, c: Vector3, rt: float, asse: int) -> void:
	var lo := pos - size * 0.5
	var hi := pos + size * 0.5
	if c[asse] + rt <= lo[asse] or c[asse] - rt >= hi[asse] or c.y + rt <= lo.y or c.y - rt >= hi.y:
		_box(size, pos, m)
		return
	# [da, a lungo il muro, da, a in altezza]
	var pezzi := []
	if c.y - rt > lo.y:
		pezzi.append([lo[asse], hi[asse], lo.y, minf(c.y - rt, hi.y)])
	if c.y + rt < hi.y:
		pezzi.append([lo[asse], hi[asse], maxf(c.y + rt, lo.y), hi.y])
	var passo := 0.04
	var y := maxf(c.y - rt, lo.y)
	var y_fine := minf(c.y + rt, hi.y)
	while y < y_fine - 0.001:
		var y2 := minf(y + passo, y_fine)
		# (la corda più larga della striscia: il punto della striscia più vicino al centro)
		var dy := 0.0 if (y <= c.y and y2 >= c.y) else minf(absf(y - c.y), absf(y2 - c.y))
		var mezza := sqrt(maxf(rt * rt - dy * dy, 0.0))
		pezzi.append([lo[asse], minf(c[asse] - mezza, hi[asse]), y, y2])
		pezzi.append([maxf(c[asse] + mezza, lo[asse]), hi[asse], y, y2])
		y = y2
	for q in pezzi:
		if q[1] - q[0] < 0.003 or q[3] - q[2] < 0.003:
			continue
		var s := size
		var p := pos
		s[asse] = q[1] - q[0]
		p[asse] = (q[0] + q[1]) * 0.5
		s.y = q[3] - q[2]
		p.y = (q[2] + q[3]) * 0.5
		_box(s, p, m)


func _box(size: Vector3, pos: Vector3, m: Material, collisione := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	if collisione:
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = size
		f.shape = s
		f.position = pos
		_corpo.add_child(f)
	return mi


## Un tratto di corridoio tra due angoli (pavimento a lo.y): pavimento, soffitto e i muri dei lati
## in [param muri] ("n" a -Z, "s" a +Z, "o" a -X, "e" a +X); vuoto: i due lati lungo l'asse più lungo. [param buchi]:
## per lato, un buco quadrato nel muro (vedi [method _muro]).
func _corridoio(lo: Vector3, hi: Vector3, alto := 2.6, muri := "", buchi := {}) -> void:
	var c := (lo + hi) * 0.5
	var s := hi - lo
	_box(Vector3(s.x, 0.2, s.z), Vector3(c.x, lo.y - 0.1, c.z), _mat_pav)
	if muri == "":
		muri = "ns" if s.x >= s.z else "oe"
	# il soffitto copre i muri fino alla loro faccia di fuori (quelli a nord e a sud sporgono di 20 cm anche ai
	# lati); dove non c'è muro finisce col corridoio (prima sporgeva di 20 cm anche lì, senza niente sotto)
	var ns := "n" in muri or "s" in muri
	var x0 := lo.x - (0.2 if ns or "o" in muri else 0.0)
	var x1 := hi.x + (0.2 if ns or "e" in muri else 0.0)
	var z0 := lo.z - (0.2 if "n" in muri else 0.0)
	var z1 := hi.z + (0.2 if "s" in muri else 0.0)
	_box(Vector3(x1 - x0, 0.2, z1 - z0), Vector3((x0 + x1) * 0.5, lo.y + alto + 0.1, (z0 + z1) * 0.5), _mat_cemento)
	if "n" in muri:
		_muro(Vector3(s.x + 0.4, alto, 0.2), Vector3(c.x, lo.y + alto * 0.5, lo.z - 0.1), lo.y, buchi.get("n", []))
	if "s" in muri:
		_muro(Vector3(s.x + 0.4, alto, 0.2), Vector3(c.x, lo.y + alto * 0.5, hi.z + 0.1), lo.y, buchi.get("s", []))
	if "o" in muri:
		_muro(Vector3(0.2, alto, s.z), Vector3(lo.x - 0.1, lo.y + alto * 0.5, c.z), lo.y, buchi.get("o", []))
	if "e" in muri:
		_muro(Vector3(0.2, alto, s.z), Vector3(hi.x + 0.1, lo.y + alto * 0.5, c.z), lo.y, buchi.get("e", []))


## [param pos]: 5 cm davanti al muro, all'altezza della lampada; la lampada si appoggia al muro con la staffa.
## [param esclusi]: gli strati che la sua luce non prende (il cartello delle pozze accanto: i suoi colori restano veri).
## [param fase]: con ROSSO_CHE_PASSA la lampada gira (RossoChePassa), sfasata di tanto (giri); negativa: luce ferma.
func _lampada_rossa(pos: Vector3, verso: Vector3, esclusi := 0, fase := -1.0) -> Node3D:
	var n := Vector3(verso.x, 0.0, verso.z).normalized()
	var l := LampadaMuro.monta(self, pos - n * 0.05, verso)
	if ROSSO_CHE_PASSA and fase >= 0.0:
		var g := RossoChePassa.new()
		g.fase = fase
		g.transform = Transform3D(Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n), l.position + n * 0.22)
		add_child(g)
		return g
	var o := OmniLight3D.new()
	o.position = l.position + verso.normalized() * 0.3
	o.light_color = Color(1.0, 0.18, 0.12)
	o.light_energy = 1.8
	o.omni_range = 7.0
	o.omni_attenuation = 1.3
	o.set_meta(&"risveglio_ignora", true)
	if esclusi != 0:
		Strati.maschera_luce(o, 0xFFFFF & ~esclusi)
	add_child(o)
	return o


## La zona del personale: il corridoio di 3 m dalla porta di servizio dell'approdo alla porta sud
## dell'infermeria, con una lampada d'emergenza.
func _zona_personale() -> void:
	var x := -35.0
	# dalla faccia di fuori del muro sud dell'infermeria (z 48,1) a quella del muro ovest del capannone (z 50,7,
	# spesso 30 cm): prima il corridoio andava da 48 a 51 ed entrava di 10 e 30 cm nei due muri
	_corridoio(Vector3(x - 1.0, Y, CENTRO_INFERMERIA.z + M.INFERMERIA_L + 0.1), Vector3(x + 1.0, Y, CENTRO_FIUME.z + M.FIUME_X0 - 0.3), 2.6, "",
			{"o": [OBLO_PERSONALE, ObloLei.PIASTRA * 0.5, FORO_OBLO]})
	# la soglia della porta del capannone: il pavimento anche nello spessore del suo muro (30 cm). Prima lì c'era una
	# fessura, e da dentro si vedeva sotto il pavimento, fino nella vasca dell'oblò (D7 del collaudo degli oblò); dalla
	# parte dell'infermeria il pavimento c'è già
	var soglia := CENTRO_FIUME.z + M.FIUME_X0 - 0.3
	_box(Vector3(2.0, 0.2, 0.3), Vector3(x, Y - 0.1, soglia + 0.15), _mat_pav)
	# l'oblò nel muro ovest, fra infermeria e capannone: la vasca è stretta (2,56 m, spostata verso il capannone) e
	# sotto il pavimento dell'infermeria (1,8 m sotto il centro del vetro, 5 cm sotto la soletta, che arriva a y -5,65)
	# si allarga di 1,6 m verso sud, dove ci sono le punte dei tentacoli di lei e il fianco di lei quando si stacca
	# (a 2 m la sua pelle entrava di 6 mm nella parete). Lei sbircia dal bordo destro (a sud, verso l'infermeria): si vede entrando dalla porta
	# del capannone. Il corridoio è largo 2 m: "troppo vicino" è col naso sul vetro. Compare già mentre arrivi dal
	# capannone, col muro in mezzo.
	_oblo("ObloPersonale", OBLO_PERSONALE, Vector3.RIGHT, "sbircia", AABB(Vector3(-37.0, Y - 0.2, 48.1), Vector3(4.0, 3.0, 6.0)),
			{"vasca_larga": 2.56, "vasca_spostata": 0.2, "vasca_fonda": 5.6, "vasca_sotto": 7.0, "vasca_gradino": Vector2(1.6, -1.8),
			"vicino": 0.9, "lato_sbircia": 1.0})
	# le due porte sono nei muri del capannone e dell'infermeria: qui i muri di testa non servono
	# (la sua luce non prende il cartello delle pozze, a 70 cm: i quadratini restano dei colori delle pozze)
	_lampada_rossa(Vector3(x + 0.95, Y + 2.25, 49.5), Vector3(-1, -0.5, 0), CartelloPozze.STRATO)
	# la Polaroid 15 (i bambini che si fanno le maschere, proposta del 25 ottobre notte): per terra nell'angolo nord-est,
	# accanto alla porta del capannone (alle spalle di chi entra), nella zona del personale dove stavano gli attrezzi
	PolaroidPhoto.metti(self, 15, Vector3(x + 0.84, Y + 0.03, CENTRO_FIUME.z + M.FIUME_X0 - 0.48), 65.0)
	_cartello_pozze(x + 1.0, soglia)


## Il cartello delle pozze colorate (CartelloPozze), l'indizio della stanza delle pozze. Scelta B dell'utente del 4
## novembre ("spostiamolo più lontano, così è troppo facile"): qui nel corridoio del personale, sul muro est, all'altezza
## degli occhi e dalla parte del capannone, cioè il più lontano possibile dalla porta dell'infermeria (a 2 m), di fronte
## all'oblò di lei: chi arriva dall'approdo lo ha subito a destra. Fra la lampada rossa e l'angolo, a 18 cm
## dall'angolo; sotto, per terra, la Polaroid 15. Il faretto bianco a soffitto, 1,2 m davanti al muro, ha l'ombra:
## senza, la sua luce passerebbe il muro e accenderebbe quello che c'è dietro, e il corridoio deve restare com'era.
## [param muro_est]: la faccia del muro est (x); [param angolo]: la faccia del muro del capannone (z).
func _cartello_pozze(muro_est: float, angolo: float) -> void:
	var c := CartelloPozze.new()
	c.name = "CartelloPozzeColorate"
	c.soffitto = 2.6 - 1.5
	c.angolo = 11.0
	c.ombra = true
	c.position = Vector3(muro_est, Y + 1.5, angolo - 0.18 - CartelloPozze.MISURA.x * 0.5)
	c.rotation_degrees.y = -90.0
	add_child(c)


## La scala di servizio: dalla porta stagna della stanza delle pozze (nel suo muro nord) un pianerottolo, poi verso est
## due rampe da 15 gradini (18 cm) con un pianerottolo in mezzo, fino alla quota della sala; in cima un tratto in piano
## verso sud e il corridoio dritto, quello di prima con l'oblò, fino alla porta nel muro ovest di C3. Prima della stanza
## delle pozze (31 ottobre) la scala partiva dalla porta nord dell'infermeria e correva 6 m più a sud, lungo il corridoio.
func _scala_di_servizio() -> void:
	var xs := CENTRO_POZZE.x + M.POZZE_PORTA_X                    # la porta stagna
	var zs := CENTRO_POZZE.z - M.POZZE_MEZZA - M.POZZE_MURO             # la faccia di fuori del muro nord della stanza
	# la fascia della scala: 2 m, a nord del muro della stanza (il muro sud delle rampe gli sta addosso)
	var z0 := zs - 0.2 - SCALA_LARGA
	var z1 := zs - 0.2
	# il corridoio in piano di prima, con l'oblò
	var c0 := PORTA_C3.z - SCALA_LARGA * 0.5
	var c1 := PORTA_C3.z + SCALA_LARGA * 0.5
	var x := xs - 1.0
	# il pianerottolo in basso, davanti alla porta stagna: a sud c'è il muro della stanza, a est la prima rampa
	_corridoio(Vector3(x, Y, z0), Vector3(x + 2.0, Y, zs), 2.6, "no")
	x += 2.0
	var y := Y
	for rampa in 2:
		_rampa(Vector3(x, y, z0), 15)
		x += 15 * PEDATA
		y += 15 * ALZATA
		if rampa == 0:
			_corridoio(Vector3(x, y, z0), Vector3(x + 1.5, y, z1), 2.6, "ns")
			x += 1.5
	# in cima il tratto verso sud fino al corridoio di prima: a ovest arriva la rampa (sotto) e poi muro, a est muro fino
	# all'angolo (oltre c'è la vasca dell'oblò, da x -26,9)
	var xe := x + SCALA_LARGA
	_corridoio(Vector3(x, 0.0, z0), Vector3(xe, 0.0, c0), 2.6, "ne")
	_muro(Vector3(0.2, 2.6, c0 - z1), Vector3(x - 0.1, 1.3, (z1 + c0) * 0.5), 0.0)
	# il corridoio in piano fino a C3: chiuso a ovest e a sud; a nord il muro con l'oblò comincia dopo l'angolo
	_corridoio(Vector3(x, 0.0, c0), Vector3(PORTA_C3.x - 0.15, 0.0, c1), 2.6, "o")
	# il muro sud, col vano della porta degli artisti (le quinte dello show, scripts/show_quinte/zona_quinte.gd): dopo l'oblò
	var pa := ZonaQuinte.PORTA.x
	var s1 := PORTA_C3.x + 0.05
	_muro(Vector3(pa - 0.525 - (x - 0.2), 2.6, 0.2), Vector3((pa - 0.525 + x - 0.2) * 0.5, 1.3, c1 + 0.1), 0.0)
	_muro(Vector3(s1 - pa - 0.525, 2.6, 0.2), Vector3((s1 + pa + 0.525) * 0.5, 1.3, c1 + 0.1), 0.0)
	_muro(Vector3(1.05, 0.5, 0.2), Vector3(pa, 2.35, c1 + 0.1), 1.1)      # (base 1,1: solo l'architrave, da 2,1 in su)
	_box(Vector3(1.05, 0.2, 0.2), Vector3(pa, -0.1, c1 + 0.1), _mat_pav)
	_box(Vector3(s1 - x + 0.2, 0.2, 0.2), Vector3((s1 + x - 0.2) * 0.5, 2.7, c1 + 0.1), _mat_cemento)
	ZonaQuinte.attivo = show_attivo
	quinte = ZonaQuinte.new()
	quinte.name = "ZonaQuinte"
	add_child(quinte)
	if show_attivo:
		vasca_show = ZonaVasca.new()
		vasca_show.name = "ZonaVasca"
		add_child(vasca_show)
		var u := vasca_show.uscita
		u.cemento = _mat_cemento
		u.lamiere = _mat_lamiere
		u.pavimento = _mat_pav
		u.pericolo = _mat_pericolo
		u.giallo = _mat_giallo
		u.costruisci()
	var n0 := xe + 0.2
	var n1 := PORTA_C3.x - 0.15 + 0.2
	_muro(Vector3(n1 - n0, 2.6, 0.2), Vector3((n0 + n1) * 0.5, 1.3, c0 - 0.1), 0.0, [OBLO_SERVIZIO, ObloLei.PIASTRA * 0.5, FORO_OBLO])
	# l'oblò nel muro nord del tratto in piano, a sinistra andando verso C3: lei a testa in giù, col corpo in alto
	# (la vasca sale 5,8 m sopra il centro); compare mentre sali le rampe o sei nella stanza delle pozze
	_oblo("ObloServizio", OBLO_SERVIZIO, Vector3.BACK, "capovolta", AABB(Vector3(-39.5, Y - 0.2, z0 - 0.2), Vector3(23.5, 8.4, c1 - z0 + 0.4)),
			{"vasca_larga": 10.2, "vasca_spostata": -0.3, "vasca_fonda": 5.6, "vasca_sotto": 3.6, "vasca_sopra": 5.8})
	# le lampade rosse d'emergenza: in cima alla seconda rampa, sul muro nord del tratto verso sud (dove prima stava in
	# cima alla rampa: senza, salendo c'erano 5 m di buio, collaudo del 1 novembre), in fondo a quel tratto e sul
	# pianerottolo in basso
	# (5 cm più in alto, col fondo a 2,03 m: scelta A dell'utente del 4 novembre, "lampade"; anche quella del
	# pianerottolo, che era rimasta a 2,2: collaudo finale di enigmi)
	_lampada_rossa(Vector3(x + 1.0, 2.25, z0 + 0.05), Vector3(0, -0.5, 1), 0, 0.66)
	_lampada_rossa(Vector3(x + 1.0, 2.25, c1 - 0.05), Vector3(0, -0.5, -1), 0, 0.33)
	_lampada_rossa(Vector3(xs + 0.6, Y + 2.25, z0 + 0.05), Vector3(0, -0.5, 1), 0, 0.0)
	_strisce_cima_scala(x, xe, z0, z1, c0, c1)
	var m := Node3D.new()
	m.name = "Marker"
	add_child(m)
	for d in [["CimaScala", Vector3(x + 1.0, 0.0, PORTA_C3.z)], ["PortaC3", PORTA_C3 + Vector3(-0.6, 0, 0)]]:
		var k := Marker3D.new()
		k.name = d[0]
		k.position = d[1]
		m.add_child(k)


## Dalla porta di servizio di C2 all'ingresso del capannone: un pianerottolo dietro la porta, la scala
## di 20 gradini che scende verso ovest (sopra il corridoio R1), un pianerottolo in fondo e il corridoio
## verso nord fino alla porta del capannone (z da 65,3 a 66,7 nel suo muro est, x -6,1).
func _scala_fiume() -> void:
	var z0 := SCALA_FIUME_Z
	var z1 := z0 + SCALA_LARGA
	var y0 := PORTA_C2.y
	var x_cima := PORTA_C2.x - 1.0              # dove comincia la scala (in cima)
	var x_fondo := x_cima - 20 * PEDATA          # dove finisce, in basso
	var xc := CORRIDOIO_FIUME_X
	# il pianerottolo dietro la porta: dal muro di C2 fino alla scala, chiuso a est e a nord
	_corridoio(Vector3(x_cima, y0, PORTA_C2.z), Vector3(x_cima + 2.0, y0, z1), 2.6, "se")
	_muro(Vector3(0.2, 2.6, z0 - PORTA_C2.z), Vector3(x_cima - 0.1, y0 + 1.3, (PORTA_C2.z + z0) * 0.5), y0)
	# la scala (sale verso est: la si costruisce dal fondo)
	_rampa(Vector3(x_fondo, Y, z0), 20)
	# in fondo: il pianerottolo che gira verso nord, poi il corridoio fino al capannone
	_corridoio(Vector3(xc, Y, z0), Vector3(x_fondo, Y, z1), 2.6, "no")
	var porta0 := 65.3
	var porta1 := 66.7
	var fine := porta1 + 0.6
	_corridoio(Vector3(xc, Y, z1), Vector3(xc + 2.0, Y, fine), 2.6, "es", {"e": [OBLO_FIUME, ObloLei.PIASTRA * 0.5, FORO_OBLO]})
	# l'oblò nel muro est, a destra andando verso il capannone, fra le due lampade rosse: lei schiacciata sul vetro;
	# compare mentre scendi la scala
	var oblo := _oblo("ObloFiume", OBLO_FIUME, Vector3.LEFT, "schiacciata", AABB(Vector3(xc - 0.2, Y - 0.2, z0), Vector3(x_fondo - xc + 0.2, 3.0, fine - z0)),
			{"vasca_larga": 6.6, "vasca_fonda": 5.6, "vasca_sotto": 8.0})
	var rossa_in_fondo := _lampada_rossa(Vector3(xc + 1.95, Y + 2.25, porta0 - 3.0), Vector3(-1, -0.5, 0), 0, 0.0)
	_bambino_corridoio_fiume(xc, x_fondo, z0, z1, porta0, porta1, fine, oblo, rossa_in_fondo)
	_disegno_df(xc, porta0, porta1, fine)
	_muro(Vector3(x_fondo - xc - 2.0, 2.6, 0.2), Vector3((xc + 2.0 + x_fondo) * 0.5, Y + 1.3, z1 + 0.1), Y)
	# la Polaroid 13 (quella notte, il bagliore nel mare accanto alla nave, proposta del 25 ottobre notte): per terra
	# contro il muro, sotto l'oblò da cui si vede il mare
	PolaroidPhoto.metti(self, 13, Vector3(OBLO_FIUME.x - 0.16, Y + 0.03, OBLO_FIUME.z + 0.4), 20.0)
	_arredo_corridoio_fiume(xc)
	# il muro ovest, aperto davanti alla porta del capannone (alta 2,3 m come la sua)
	_muro(Vector3(0.2, 2.6, porta0 - z1), Vector3(xc - 0.1, Y + 1.3, (z1 + porta0) * 0.5), Y)
	_muro(Vector3(0.2, 2.6, fine - porta1), Vector3(xc - 0.1, Y + 1.3, (porta1 + fine) * 0.5), Y)
	_box(Vector3(0.2, 0.3, porta1 - porta0), Vector3(xc - 0.1, Y + 2.45, (porta0 + porta1) * 0.5), _mat_lamiere)
	# tra il nostro muro e quello del capannone (x -6,1): il pavimento sotto la porta
	_box(Vector3(0.5, 0.2, porta1 - porta0), Vector3(xc - 0.25, Y - 0.1, (porta0 + porta1) * 0.5), _mat_pav)
	_fondo_vano(xc, porta0, porta1)
	_lampada_rossa(Vector3(x_cima + 1.95, y0 + 2.25, (z0 + z1) * 0.5), Vector3(-1, -0.5, 0), 0, 0.5)
	_lampada_rossa(Vector3(xc + 1.95, Y + 2.25, z1 + 1.0), Vector3(-1, -0.5, 0), 0, 0.68)
	var m := get_node("Marker") as Node3D
	for d in [["PortaC2", Vector3(PORTA_C2.x, y0, PORTA_C2.z - 0.8)], ["CimaScalaFiume", Vector3(x_cima + 1.0, y0, (z0 + z1) * 0.5)],
			["FondoScalaFiume", Vector3(xc + 1.0, Y, (z0 + z1) * 0.5)], ["PortaFiume", Vector3(xc + 1.0, Y, (porta0 + porta1) * 0.5)]]:
		var k := Marker3D.new()
		k.name = d[0]
		k.position = d[1]
		m.add_child(k)


## Dietro il vano della porta del capannone, finché le stanze non sono pronte (AttesaZone "risalita"), un fondo nero
## opaco: col capannone non ancora costruito dal vano si vedeva il cielo dell'ambiente (df_3, 15 novembre e 17 dicembre;
## nel gioco solo su un PC molto lento: la porta del ponte che si apre comunque dopo 90 s, o tornando indietro mentre
## le stanze si ricostruiscono a pezzi). Come quello del tunnel (SalaInseguimento._fondo_porta): appoggiato 4 mm dietro
## il nostro muro, dal lato del capannone, 5 cm più grande del vano per lato, senza collisioni. Con le stanze pronte
## si spegne ([method _aggiorna_visibilita]); si riaccende se le stanze si tolgono.
func _fondo_vano(xc: float, porta0: float, porta1: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(porta1 - porta0 + 0.1, 2.35)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color.BLACK
	m.disable_fog = true
	q.material = m
	var f := MeshInstance3D.new()
	f.name = "FondoVanoCapannone"
	f.mesh = q
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# il quad guarda verso +Z: girato verso est (verso il corridoio); dal pavimento sotto la porta a 5 cm dietro
	# l'architrave (il vano è alto 2,3 m)
	f.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(xc - 0.204, Y + 2.35 * 0.5, (porta0 + porta1) * 0.5))
	f.visible = not AttesaZone.e_pronta(&"risalita")
	add_child(f)
	fondo_vano = f


## L'arredo del corridoio del fiume (riscontro dell'utente sulla v0.3.16, "c'è un corridoio vuoto prima della zona del
## fiume"; scelta A+C del 30 ottobre, docs/proposte/corridoio_fiume/LEGGIMI.md): il corridoio di servizio, con i tubi
## delle pompe, il quadro, i fusti, il carrello e il cartello contro il muro ovest (tools/blender/corridoio_fiume.py), e
## l'acqua che filtra dalla vasca dell'oblò: macchie umide e muffa intorno all'oblò e sul muro di fronte, e la pozza che
## dalla colatura sotto l'oblò attraversa il corridoio fino alla griglia di scolo (le gocce dal soffitto no: non erano
## nella A+C descritta all'utente). La luce resta quella di prima.
func _arredo_corridoio_fiume(xc: float) -> void:
	var arredo := ARREDO_CORRIDOIO.instantiate() as Node3D
	arredo.name = "ArredoCorridoioFiume"
	add_child(arredo)
	var est := xc + 2.0
	# (le macchie: assets_src/corridoio_fiume/genera_macchie.py; sotto la luce rossa si leggono per luminosità, scure e
	# bagnate col bordo chiaro di calcare: il verde scuro della muffa da solo non si vedeva)
	var colature := load("res://assets/ambienti_tecnici/corridoio_fiume/texture/macchie_colature.png") as Texture2D
	var muffa := load("res://assets/ambienti_tecnici/corridoio_fiume/texture/macchie_muffa.png") as Texture2D
	# sotto l'oblò, dal bordo della flangia al pavimento, a sud della Polaroid 13 (che resta fuori dal decal)
	_decal("ColatureOblo", colature, Vector3(est, Y + 0.7, OBLO_FIUME.z - 0.3), Vector3.LEFT, 0.9, 1.4, Color.WHITE, 1.0)
	# la muffa accanto all'oblò, verso la scala, e sul muro di fronte, sopra la griglia (sotto i tubi)
	_decal("MuffaOblo", muffa, Vector3(est, Y + 1.7, OBLO_FIUME.z - 1.4), Vector3.LEFT, 1.0, 0.75, Color.WHITE, 1.0)
	# (verso la lampada vicino alla porta: a metà corridoio, fra le due lampade, al buio non si vedeva)
	_decal("MuffaMuroOvest", muffa, Vector3(xc, Y + 1.05, 59.6), Vector3.RIGHT, 1.9, 1.4, Color.WHITE, 1.0)
	# la pozza: dalla colatura (piede del muro est, z 57,45) alla griglia di scolo (x -5,6, z 60,3), lunga e stretta;
	# la P13 (x -4,06, z 58,4) resta a 15 cm dal suo bordo
	var da := Vector2(est - 0.2, OBLO_FIUME.z - 0.55)
	var a := Vector2(xc + 0.4, 60.15)
	var verso := (a - da).normalized()
	var p := WaterPuddle.new()
	p.name = "PozzaCorridoioFiume"
	p.size = Vector2(da.distance_to(a), 0.55)
	p.irregularity = 0.18
	p.shape_seed = 5
	# il cemento del pavimento tutto bagnato (lo stesso shader e la stessa texture in coordinate del mondo): col materiale
	# delle pozze degli interni (grigio scuro uniforme) sotto la luce rossa sembrava un buco nero nel pavimento
	var m := _mat_pav.duplicate() as ShaderMaterial
	m.set_shader_parameter(&"base_wetness", 1.0)
	m.set_shader_parameter(&"wetness_variation", 0.0)
	# (non uno specchio pieno: rifletteva il buio della volta e restava nero; cemento fradicio e lucido)
	m.set_shader_parameter(&"puddle_amount", 0.45)
	m.set_shader_parameter(&"wet_darkening", 0.25)
	m.set_shader_parameter(&"puddle_tint", Color(0.85, 0.86, 0.85))
	p.material_override = m
	add_child(p)
	var c := (da + a) * 0.5
	p.position = Vector3(c.x, Y, c.y)
	p.rotation.y = atan2(-verso.y, verso.x)
	# attorno, il cemento bagnato che sfuma verso l'asciutto (ricontrollo di grafica del 30 ottobre: da metà corridoio la
	# pozza era una striscia scura col bordo netto). Il decal prende solo il pavimento del corridoio (lo strato 19, messo
	# qui alla sua mesh): non scurisce la P13 accanto alla pozza
	const STRATO_POZZA := 1 << 18
	for n in get_children():
		var mi := n as MeshInstance3D
		if mi and mi.material_override == _mat_pav:
			var box := mi.transform * mi.get_aabb()
			if box.grow(0.01).has_point(Vector3(c.x, Y - 0.1, c.y)):
				Strati.metti(mi, mi.layers | STRATO_POZZA)
	var alone := Decal.new()
	alone.name = "PozzaCorridoioFiumeAlone"
	alone.texture_albedo = load("res://assets/ambienti_tecnici/corridoio_fiume/texture/pozza_alone.png")
	alone.texture_orm = load("res://assets/ambienti_tecnici/corridoio_fiume/texture/pozza_alone_orm.png")
	alone.size = Vector3(p.size.x + 0.7, 0.3, p.size.y + 0.45)
	alone.cull_mask = STRATO_POZZA
	add_child(alone)
	alone.position = Vector3(c.x, Y, c.y)
	alone.rotation.y = p.rotation.y


func _decal(nome: String, tex: Texture2D, pos: Vector3, normale: Vector3, w: float, h: float, colore: Color, mix: float) -> void:
	var d := Decal.new()
	d.name = nome
	d.texture_albedo = tex
	d.modulate = colore
	d.albedo_mix = mix
	d.size = Vector3(w, 0.3, h)
	d.cull_mask = 1
	add_child(d)
	# il decal proietta lungo il suo -Y: Y = la normale della superficie, X orizzontale sui muri
	var y := normale.normalized()
	var ref := Vector3.UP if absf(y.y) < 0.9 else Vector3(0, 0, -1)
	var x := ref.cross(y).normalized()
	d.transform = Transform3D(Basis(x, y, x.cross(y).normalized()), pos)


## Il bambino visto di sfuggita del corridoio del fiume (proposta approvata dall'utente il 25 ottobre, "i bambini visti
## di sfuggita"): il bambino col cubo in fondo al corridoio, a destra della porta del capannone, girato verso la
## scala. Compare mentre il giocatore è sul pianerottolo in fondo alla scala o nel corridoio (mai sotto i suoi occhi, e
## solo dopo lei all'oblò, mai insieme), ti guarda inclinando la testa, poi corre nella porta aperta del capannone e gira a
## sinistra, dietro la pila nell'angolo fra la porta e il muro dell'approdo: lì non si vede più, e sparisce.
func _bambino_corridoio_fiume(xc: float, x_fondo: float, z0: float, z1: float, porta0: float, porta1: float, fine: float,
		oblo: ObloLei, rossa_in_fondo: Node3D) -> void:
	var b := BambinoSfuggita.new()
	b.name = "BambinoCorridoioFiume"
	# (nessun colpo sonoro quando lo vedi: è un'attesa, il fiume comincia da zero. Scaletta 0.8.0, decisione del coordinatore)
	b.set_meta(&"senza_colpo", true)
	b.scena = BAMBINO_CUBO
	b.position = Vector3(xc + 1.1, Y, fine - 0.6)
	b.rotation.y = PI                          # guarda verso sud, verso la scala
	b.zona = AABB(Vector3(xc, Y - 0.2, z0), Vector3(x_fondo - xc, 3.0, porta0 - 2.5 - z0))
	b.aspetta = oblo
	var pm := (porta0 + porta1) * 0.5
	# l'ultimo punto in fondo alla nicchia dietro la pila dell'angolo (scelta B dell'utente, 0.3.21, pila di ambienti-1 di
	# traverso contro il muro nord del capannone, x da -7,61 a -6,40, z da 62,3 a 63,3; nicchia z da 61,65 a 62,3, fino al
	# muro nord a x -6,40): passa davanti alla pila, gira dietro e va in fondo, dove non si vede da nessun punto della strada
	b.via = PackedVector3Array([Vector3(xc + 0.7, Y, pm), Vector3(xc - 0.9, Y, pm), Vector3(xc - 2.2, Y, porta0 - 0.7),
			Vector3(xc - 2.2, Y, porta0 - 3.3), Vector3(xc - 0.78, Y, porta0 - 3.27)])
	# (sparisce solo arrivato in fondo alla nicchia, anche quando è già fuori vista prima: ricontrollo di grafica-2)
	b.sparisce_dopo = 5
	# (e solo dopo 0,4 s di seguito fuori vista: un margine di 24 fotogrammi, ricontrollo di grafica-2)
	b.fuori_vista_minimo = 0.4
	b.da_dove = Vector3(xc + 1.0, Y + 1.6, z1 + 2.0)
	# animato meglio (scelta A dell'utente del 1° novembre, "A ma animalo meglio"): da fermo è vivo (il peso da un piede
	# all'altro, il respiro: solo lui, nella torre restano immobili), la testa ti segue con un po' di
	# ritardo e si inclina di lato girandosi, prima di scappare guarda un attimo verso la porta, e la corsa parte senza
	# scatti
	b.partenza_continua = true
	b.fermo_vivo = true
	b.ritardo_testa = 2.2
	b.inclinazione_testa = 0.25
	b.preparazione = 0.35
	# la lanterna (visione «bambini e squalo», intervento 2): lui è già lì al buio; quando lei se n'è andata dall'oblò, clic, la
	# lanterna per terra contro il muro est si accende e la sua ombra sul muro di fondo è quella vera. Resta accesa
	# davanti al disegno. La lampada rossa in fondo aspetta la lanterna. Com'era prima: lanterna_dove = Vector3.INF
	b.lanterna_dove = Vector3(xc + 1.62, Y, fine - 1.6)
	b.lanterna_giro = 0.7
	b.spente_prima.assign([rossa_in_fondo])
	add_child(b)


## Il foglio DF del bambino con la scatola (build 0.5.0, «La storia», GDD del 15 novembre; il componente e le regole in
## docs/tecnico/storia_disegni/LEGGIMI.md): nel corridoio del fiume, sul muro in fondo dietro il bambino col cubo, prima
## della porta del capannone. L'omino sulla ciambella che spruzza lo squalo dietro: come si passa il fiume. A3, il centro
## a 1,1 m (attaccato da un bambino), al centro del muro di fondo (x da xc a xc + 2, la faccia a z = fine), dietro dove
## sta il bambino. Per terra sotto il foglio il suo pastello, e le impronte bagnate dei suoi piedi che vengono dalla
## porta del capannone, cioè dal fiume (il pavimento del corridoio è piano). Un oggetto fermo: il posto è scritto qui ed è
## controllato da test_disegni_bambino (a contatto col muro, niente davanti, altezza, pastello e impronte appoggiati).
func _disegno_df(xc: float, porta0: float, porta1: float, fine: float) -> void:
	var d := DisegnoBambino.new()
	d.name = "StoriaDF"
	d.disegno = DISEGNO_DF
	d.formato = DisegnoBambino.Formato.A3
	d.altezza = 1.1
	# l'origine al centro del foglio, sulla faccia del muro; il foglio guarda +Z del nodo, qui verso -Z (verso la scala)
	d.position = Vector3(xc + 1.1, Y + 1.1, fine)
	d.rotation.y = PI
	d.pastello = true
	d.pastello_dove = Vector2(-0.16, 0.11)
	d.pastello_giro = 35.0
	d.impronte = true
	# (nel sistema del foglio: x lungo il muro, con questo giro verso -X del mondo; y fuori dal muro, verso -Z) dalla
	# soglia della porta del capannone (x = xc - 0,2, z al centro della porta), appena dentro il corridoio
	var pm := (porta0 + porta1) * 0.5
	d.impronte_da = Vector2(1.1 - 0.15, fine - pm)
	add_child(d)


## Un oblò con lei dietro il vetro (ObloLei): [param centro] sulla faccia del muro dalla parte del corridoio,
## [param normale] verso il corridoio; lei compare col giocatore nella [param zona]. [param opzioni]: le proprietà da
## cambiare (la vasca, la distanza "troppo vicino", il lato da cui sbircia).
func _oblo(nome: String, centro: Vector3, normale: Vector3, posa: String, zona: AABB, opzioni := {}) -> ObloLei:
	var o := ObloLei.new()
	o.name = nome
	o.posa = posa
	o.zona = zona
	# il muro del corridoio fino alla cornice d'ottone (niente piastra quadrata scura, scelta dell'utente del 25 ottobre):
	# il foro nel muro è tondo (vedi FORO_OBLO), l'oblò mette solo la flangia
	o.muro_col_foro_tondo = true
	for k in opzioni:
		o.set(k, opzioni[k])
	o.transform = Transform3D(Basis.looking_at(-normale, Vector3.UP), centro)
	add_child(o)
	# lei nasce adesso, nascosta e ferma, e si disegna una volta fuori vista appena c'è la camera (la sala si apre a
	# schermo nero): quando compare non si istanzia e non si compila niente (riscontro della v0.3.14)
	o.prepara_lei()
	_prepara_materiali_oblo.call_deferred(o)
	return o


func _prepara_materiali_oblo(o: ObloLei) -> void:
	if is_inside_tree():
		await CodaSala.stato_tornato(get_tree())
	for i in 600:
		if not is_instance_valid(o) or not o.is_inside_tree():
			return
		if get_viewport() and get_viewport().get_camera_3d():
			break
		await get_tree().process_frame
	if is_instance_valid(o) and o.is_inside_tree():
		await o.prepara_materiali_lei(get_viewport())


## La cima della scala di servizio, dopo l'ultima rampa (scelta A dell'utente del 4 novembre, "scala buia": nessuna luce
## nuova): sul pavimento del tratto verso sud e del corridoio fino alla porta di C3 continuano le strisce gialle e nere
## dei gradini, come nastro antiscivolo di traverso ogni STRISCE_PASSO m; sul muro alla destra di chi sale (quello
## ovest del tratto e quello sud del corridoio), all'altezza della mano, una fascia catarifrangente. Tutto incollato:
## il nastro sul pavimento (4 mm), la fascia sul muro (5 mm).
const STRISCE_PASSO := 0.8
const STRISCE_LARGHE := 0.1
const FASCIA_ALTA := 0.05
const FASCIA_Y := 1.0


## Il verde chiaro della ciambella fosforescente del fiume (FiumeLento._ciambella_fosforescente), molto più debole: il
## nastro e la fascia brillano pochissimo di luce propria e non illuminano niente intorno (scelta B dell'utente per la
## 0.3.21, «strisce»: «così la strada si vede nel buio»). Solo qui: nel fiume e nei tubi niente segni fosforescenti.
const FOSFORO := Color(0.5, 1.0, 0.58)
const FOSFORO_NASTRO := 0.4
const FOSFORO_FASCIA := 0.05


## I materiali del nastro e della fascia: il nastro è quello dei bordi dei gradini (_mat_pericolo), duplicato, che si
## illumina solo dove è giallo (l'emissione moltiplica la sua texture, come la ciambella); la fascia, bianca e lucida,
## prende lo stesso filo di luce verde chiaro.
func _materiali_strisce() -> void:
	_mat_nastro = _mat_pericolo.duplicate() as StandardMaterial3D
	_mat_nastro.emission_enabled = true
	_mat_nastro.emission = FOSFORO
	_mat_nastro.emission_texture = _mat_pericolo.albedo_texture
	_mat_nastro.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_mat_nastro.emission_energy_multiplier = FOSFORO_NASTRO
	_mat_fascia = StandardMaterial3D.new()
	_mat_fascia.albedo_color = Color(0.92, 0.92, 0.88)
	_mat_fascia.roughness = 0.12
	_mat_fascia.metallic_specular = 1.0
	_mat_fascia.emission_enabled = true
	_mat_fascia.emission = FOSFORO
	_mat_fascia.emission_energy_multiplier = FOSFORO_FASCIA


func _strisce_cima_scala(x: float, xe: float, z0: float, z1: float, c0: float, c1: float) -> void:
	var nastro := Node3D.new()
	nastro.name = "NastroCimaScala"
	add_child(nastro)
	# nel tratto verso sud (da x a xe), di traverso, dall'arrivo della rampa fin dentro l'angolo col corridoio
	var z := z0 + 0.4
	while z <= c1 - 0.3:
		_striscia(nastro, Vector3(xe - x - 0.4, 0.004, STRISCE_LARGHE), Vector3((x + xe) * 0.5, 0.002, z), _mat_nastro)
		z += STRISCE_PASSO
	# nel corridoio verso la porta di C3 (da xe in poi), di traverso, fino a 60 cm dalla porta
	var xx := xe + 0.4
	while xx <= PORTA_C3.x - 0.6:
		_striscia(nastro, Vector3(STRISCE_LARGHE, 0.004, c1 - c0 - 0.4), Vector3(xx, 0.002, (c0 + c1) * 0.5), _mat_nastro)
		xx += STRISCE_PASSO
	# la fascia catarifrangente: bianca e lucida, sul muro ovest del tratto (dalla rampa all'angolo) e sul muro sud del
	# corridoio (dall'angolo a 30 cm dalla porta)
	var cat := _mat_fascia
	_striscia(nastro, Vector3(0.005, FASCIA_ALTA, c1 - z1), Vector3(x + 0.0025, FASCIA_Y, (z1 + c1) * 0.5), cat)
	# (si interrompe al vano della porta degli artisti: se no le passa davanti)
	var pa := ZonaQuinte.PORTA.x
	for t: Vector2 in [Vector2(x, pa - 0.56), Vector2(pa + 0.56, PORTA_C3.x - 0.3)]:
		_striscia(nastro, Vector3(t.y - t.x, FASCIA_ALTA, 0.005), Vector3((t.x + t.y) * 0.5, FASCIA_Y, c1 - 0.0025), cat)


func _striscia(padre: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (fuori dalla GI: la loro luce propria non deve illuminare il pavimento e il muro intorno)
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	padre.add_child(mi)


## Una rampa di [param n] gradini che sale verso est da [param lo] (angolo basso a ovest-nord):
## gradini visibili e una rampa liscia sotto per la collisione, i muri, il soffitto inclinato.
func _rampa(lo: Vector3, n: int) -> void:
	var lungo := n * PEDATA
	var su := n * ALZATA
	var zc := lo.z + SCALA_LARGA * 0.5
	for i in n:
		_box(Vector3(PEDATA, ALZATA * (i + 1), SCALA_LARGA), Vector3(lo.x + PEDATA * (i + 0.5), lo.y + ALZATA * (i + 1) * 0.5, zc), _mat_pav, false)
		# il bordo del gradino a strisce di pericolo, come le scale del raccordo
		_box(Vector3(0.06, 0.035, SCALA_LARGA), Vector3(lo.x + PEDATA * i + 0.03, lo.y + ALZATA * (i + 1) - 0.0165, zc), _mat_pericolo, false)
	# il corrimano giallo lungo il muro nord, 95 cm sopra i bordi dei gradini, con le staffe al muro
	# (un oggetto solo: il tubo passa nei collari delle staffe, e ogni staffa va dal collare al muro; gli anelli
	# del tubo cadono sui collari, a 1/6, 1/2 e 5/6)
	var ra := Vector3(lo.x, lo.y + ALZATA + 0.95, lo.z + SCALA_LARGA - 0.07)
	var rb := Vector3(lo.x + lungo - PEDATA, lo.y + su + 0.95, ra.z)
	var corrimano := Node3D.new()
	corrimano.name = "Corrimano"
	add_child(corrimano)
	var asse := Basis(Vector3.BACK, atan2(rb.y - ra.y, rb.x - ra.x) - PI * 0.5)
	var tubo := MeshInstance3D.new()
	tubo.name = "Tubo"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.025
	cm.height = ra.distance_to(rb)
	cm.radial_segments = 12
	cm.rings = 5
	tubo.mesh = cm
	tubo.material_override = _mat_giallo
	tubo.transform = Transform3D(asse, (ra + rb) * 0.5)
	corrimano.add_child(tubo)
	var collare := CylinderMesh.new()
	collare.top_radius = 0.028
	collare.bottom_radius = 0.028
	collare.height = 0.03
	collare.radial_segments = 12
	var braccio := BoxMesh.new()
	braccio.size = Vector3(0.03, 0.03, 0.06)
	for k in 3:
		var pk := ra.lerp(rb, (k + 0.5) / 3.0)
		for d in [[collare, Transform3D(asse, pk), "Collare"], [braccio, Transform3D(Basis(), pk + Vector3(0, 0, 0.04)), "Braccio"]]:
			var mi := MeshInstance3D.new()
			mi.name = "%s%d" % [d[2], k + 1]
			mi.mesh = d[0]
			mi.material_override = _mat_giallo
			mi.transform = d[1]
			corrimano.add_child(mi)
	# la rampa liscia (36 gradi circa): ci si sale camminando
	var ang := atan2(su, lungo)
	var l := sqrt(lungo * lungo + su * su)
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(l, 0.1, SCALA_LARGA)
	f.shape = s
	f.transform = Transform3D(Basis(Vector3.BACK, ang), Vector3(lo.x + lungo * 0.5, lo.y + su * 0.5 - 0.05 / cos(ang), zc))
	_corpo.add_child(f)
	# i muri dei lati finiscono 20 cm prima della cima: lì ci sono già i muri del pianerottolo di sopra (che sporgono di
	# 20 cm), con lo zoccolo di cemento alla loro quota. Arrivando fino in cima le facce erano le stesse, una di lamiera
	# e una di cemento, e lampeggiavano (z-fighting; riscontro dell'utente sulla v0.3.11, "subito oltre il nuovo
	# ingresso la texture del cemento si glitcha con il muro"). Sotto quei 20 cm c'è l'ultimo gradino.
	for z in [lo.z - 0.1, lo.z + SCALA_LARGA + 0.1]:
		_muro(Vector3(lungo - 0.2, su + 2.6, 0.2), Vector3(lo.x + (lungo - 0.2) * 0.5, lo.y + (su + 2.6) * 0.5, z), lo.y)
	var soff := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(l, 0.2, SCALA_LARGA + 0.4)
	soff.mesh = b
	soff.material_override = _mat_cemento
	soff.transform = Transform3D(Basis(Vector3.BACK, ang), Vector3(lo.x + lungo * 0.5, lo.y + su * 0.5 + 2.7, zc))
	add_child(soff)


# --- caricamento e visibilità ---------------------------------------------------------------------------

## Le stanze al loro posto, costruite subito. [param dopo]: a gioco avviato (non in _ready): i materiali si
## unificano come quelli della sala (UnificaMateriali) e gli oggetti riprendono il loro stato.
func _metti_stanze(scena_fiume: PackedScene, scena_infermeria: PackedScene, dopo: bool) -> void:
	if fiume or scena_fiume == null or scena_infermeria == null:
		return
	var f := scena_fiume.instantiate() as Node3D
	f.name = "Fiume"
	f.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), CENTRO_FIUME)
	# davanti ai corridoi, come quando si costruivano per prime in _ready
	add_child(f)
	move_child(f, 1)
	_metti_infermeria(scena_infermeria, f, dopo)      # (senza in_coda non aspetta niente: finisce qui)


## Lo stesso di [method _metti_stanze], ripartendo a schermo nero: ogni stanza si costruisce a pezzi, e la sala che entra (CodaSala)
## l'aspetta prima di andare avanti. Tutte insieme erano 2 s fermi.
func _stanze_in_coda() -> void:
	var f := (load(SCENA_FIUME) as PackedScene).instantiate() as Node3D
	f.name = "Fiume"
	f.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), CENTRO_FIUME)
	f.set(&"costruzione_a_pezzi", true)
	add_child(f)
	move_child(f, 1)
	await _costruisci_in_coda(f)
	await _metti_infermeria(load(SCENA_INFERMERIA) as PackedScene, f, false, true)


func _costruisci_in_coda(n: Node3D) -> void:
	n.set(&"_pezzo_us", int(CodaSala.MS_RIPARTENZA * 1000.0))
	await n.call(&"costruisci_a_pezzi")


func _metti_infermeria(scena_infermeria: PackedScene, f: Node3D, dopo: bool, in_coda := false) -> void:
	infermeria = scena_infermeria.instantiate() as Node3D
	infermeria.set(&"costruzione_a_pezzi", in_coda)
	infermeria.name = "Infermeria"
	infermeria.position = CENTRO_INFERMERIA
	add_child(infermeria)
	move_child(infermeria, f.get_index() + 1)
	if in_coda:
		await _costruisci_in_coda(infermeria)
	pozze = (_scena_tenuta(SCENA_POZZE)).instantiate() as Node3D
	pozze.name = "StanzaPozze"
	pozze.position = CENTRO_POZZE
	pozze.set(&"costruzione_a_pezzi", in_coda)
	add_child(pozze)
	move_child(pozze, infermeria.get_index() + 1)
	if in_coda:
		await _costruisci_in_coda(pozze)
	fiume = f
	_tenuti.clear()
	AttesaZone.pronta(&"risalita")
	_aggiorna_fondo_vano()
	_riscalda_lei_delle_pozze.call_deferred(pozze)
	_riscalda_squalo_del_fiume.call_deferred(f)
	if dopo:
		for n in [fiume, infermeria, pozze]:
			UnificaMateriali.unifica(n)
		for n in [fiume, infermeria, pozze]:
			GameState.ripristina.call_deferred(n)
		_aggiorna_visibilita()


## Le stanze costruite subito (ripartendo vicino alle pozze, da F9 o da Continua, o arrivati prima che il thread
## finisse): lei fuori dall'acqua con la sua luce, e a metà la presa, disegnata una volta fuori vista INSIEME alla
## stanza, così anche ripartendo la sua prima uscita non compila niente (0.4.0; disegnata da sola restavano 6
## pipeline nel fotogramma in cui esce). Solo lei e la sua luce vanno sullo strato fuori vista (la camera del gioco
## non le vede); la camera fuori vista vede anche gli strati della stanza, che resta dov'è e come si vede: niente
## sparisce, anche se la ripartenza sta già schiarendo. [member riscaldo_pozze] è vero intanto (per i test).
## [param n] senza tipo (come RiscaldamentoShader._rimetti): con un parametro tipizzato una chiamata con la stanza già
## liberata fallisce prima del controllo ("previously freed"; collaudo della 0.6.0, 18 dicembre).
func _riscalda_lei_delle_pozze(n: Variant) -> void:
	if is_inside_tree():
		await CodaSala.stato_tornato(get_tree())
	if Engine.is_editor_hint() or not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
		return
	riscaldo_pozze = true
	await riscalda_stanza_pozze(n as Node3D, get_viewport())
	# (intanto la stanza può essere stata tolta: il giocatore lontano, _togli_stanze)
	if is_instance_valid(self):
		riscaldo_pozze = false
		_rifai_se_interrotta(n)


## Se la posa di lei nelle pozze è stata chiusa prima del tempo (un altro specchio l'ha chiamata:
## AcquaDiLei.posa_interrotta), il riscaldamento è rimasto a metà: si rifà quando lei è di nuovo libera, se la stanza
## c'è ancora (al più per un minuto; mascotte, 17 dicembre). [param n] senza tipo: si chiama dopo un await e con
## call_deferred, quando la stanza può essere già liberata (collaudo della 0.6.0, 18 dicembre).
func _rifai_se_interrotta(n: Variant) -> void:
	var lp := _lei_delle_pozze(n as Node) if is_instance_valid(n) else null
	if lp == null or not lp.posa_interrotta:
		return
	for i in 3600:
		await get_tree().process_frame
		if not is_instance_valid(self) or not is_instance_valid(n) or not n.is_inside_tree() or not is_instance_valid(lp):
			return
		if AcquaDiLei.chi_la_usa() == null and lp.fase == AcquaDiLei.Fase.LONTANA:
			_riscalda_lei_delle_pozze(n)
			return


## Vedi [method _riscalda_lei_delle_pozze]; anche per le sonde.
static func riscalda_stanza_pozze(n: Node3D, vp: Viewport, fotogrammi := 4) -> void:
	var lp := _lei_delle_pozze(n)
	if lp == null or not lp.is_inside_tree() or vp == null:
		return
	lp.posa_per_il_riscaldamento(true)
	var stato := RiscaldamentoShader._fuori_vista(lp)
	var en := n.find_child("EnigmaPozze", true, false) as Node3D
	var centro := en.global_position if en else n.global_position
	var sv := RiscaldamentoShader._camera(lp, vp, AABB(centro - Vector3(4.5, 1.5, 4.5), Vector3(9.0, 3.0, 9.0)))
	# (lo strato fuori vista e tutti quelli del gioco: lei con la stanza intorno, com'è quando esce)
	sv.get_camera_3d().cull_mask = 0xFFFFF
	var albero := n.get_tree()
	for i in fotogrammi + 1:
		if i == fotogrammi / 2 and is_instance_valid(lp):
			lp.posa_per_il_riscaldamento(true, "pozza_presa")
		await albero.process_frame
		if not is_instance_valid(lp) or not lp.is_inside_tree():
			break
	if is_instance_valid(sv):
		sv.queue_free()
	RiscaldamentoShader._rimetti(lp, stato)
	if is_instance_valid(lp):
		lp.posa_per_il_riscaldamento(false)


## Le stanze costruite subito: lo squalo del fiume a bocca aperta con la scia disegnato fuori vista col fiume intorno,
## come lei nelle pozze (solo lui sullo strato fuori vista; il fiume resta com'è), così il suo primo attacco non
## compila niente anche ripartendo vicino (build 0.5.0).
## ([param n] senza tipo, come per lei delle pozze: è chiamata con call_deferred)
func _riscalda_squalo_del_fiume(n: Variant) -> void:
	if is_inside_tree():
		await CodaSala.stato_tornato(get_tree())
	if Engine.is_editor_hint() or not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
		return
	var sq := _squalo_del_fiume(n as Node)
	if sq == null or not sq.is_inside_tree() or int(sq.get(&"stato")) != 0:
		return
	var dove := _punto_squalo(n as Node)
	sq.posa_per_il_riscaldamento(true, dove)
	var stato := RiscaldamentoShader._fuori_vista(sq)
	var sv := RiscaldamentoShader._camera(sq, get_viewport(), AABB(dove - Vector3(4.0, 2.0, 4.0), Vector3(8.0, 4.0, 8.0)))
	sv.get_camera_3d().cull_mask = 0xFFFFF
	for i in 5:
		await get_tree().process_frame
		if not is_instance_valid(sq) or not sq.is_inside_tree():
			break
	if is_instance_valid(sv):
		sv.queue_free()
	RiscaldamentoShader._rimetti(sq, stato)
	if is_instance_valid(sq):
		sq.posa_per_il_riscaldamento(false)


## Lo squalo del fiume (SqualoFiume di FiumeLento) nella stanza [param n], o null.
## (senza i tipi delle stanze, qui e sotto: nominarli li farebbe compilare con la sala)
static func _squalo_del_fiume(n: Node) -> Node3D:
	var fl := n.find_child("FiumeLento", true, false) if n else null
	return fl.get(&"squalo") as Node3D if fl and is_instance_valid(fl.get(&"squalo")) else null


## Dove si mette lo squalo per il riscaldamento: a metà del primo tratto dopo il primo bivio, sul pelo.
static func _punto_squalo(n: Node) -> Vector3:
	var fl := n.find_child("FiumeLento", true, false) if n else null
	var t := fl.get_node_or_null(^"Giusto1") if fl else null
	if t == null:
		return n.global_position if n is Node3D else Vector3.ZERO
	return (t.call(&"punto", float(t.call(&"lunghezza")) * 0.5) as Vector3) + Vector3(0.0, float(fl.get(&"pelo_sopra_la_ciambella")), 0.0)


## Il motore di lei sotto le pozze (AcquaDiLei di LeiPozze) nella stanza [param n], o null.
static func _lei_delle_pozze(n: Node) -> AcquaDiLei:
	var en := n.find_child("EnigmaPozze", true, false) if n else null
	var lei: Node = en.get(&"lei") if en else null
	return lei.get(&"acqua") as AcquaDiLei if lei else null


## La scena della stanza delle pozze: quella arrivata dal thread (tenuta), o caricata adesso.
func _scena_tenuta(percorso: String) -> PackedScene:
	for r in _tenuti:
		if r is PackedScene and (r as PackedScene).resource_path == percorso:
			return r as PackedScene
	return load(percorso) as PackedScene


## Le stanze a gioco avviato, coi file già caricati dal thread: il capannone si costruisce a pezzi (nascosto e
## fermo), qualche millisecondo per fotogramma, poi l'infermeria (poca roba) e si mostrano.
func _costruisci_stanze(scena_fiume: PackedScene, scena_infermeria: PackedScene) -> void:
	if fiume or _fiume_nuovo:
		return
	var f := scena_fiume.instantiate() as Node3D
	f.name = "Fiume"
	f.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), CENTRO_FIUME)
	f.set(&"costruzione_a_pezzi", true)
	if _accelerata:
		f.call(&"accelera")
	f.visible = false
	f.process_mode = Node.PROCESS_MODE_DISABLED
	_fiume_nuovo = f
	GameState.in_costruzione(f)
	add_child(f)
	move_child(f, 1)
	await f.call(&"costruisci_a_pezzi")
	# (una ripartenza ha ricaricato la sala mentre si costruiva, o le stanze non servono più e si sono tolte)
	if not is_instance_valid(f) or f != _fiume_nuovo or not f.is_inside_tree():
		return
	# l'infermeria e i materiali delle due stanze ognuno in un fotogramma (tutto insieme erano 80 ms)
	await get_tree().process_frame
	if not is_instance_valid(f) or f != _fiume_nuovo or not f.is_inside_tree():
		return
	var inf := scena_infermeria.instantiate() as Node3D
	inf.name = "Infermeria"
	inf.position = CENTRO_INFERMERIA
	inf.visible = false
	inf.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.in_costruzione(inf)
	inf.set(&"costruzione_a_pezzi", true)
	add_child(inf)
	move_child(inf, f.get_index() + 1)
	# (anche l'infermeria un passo per fotogramma: tutta insieme erano 275 ms)
	await inf.call(&"costruisci_a_pezzi")
	if not is_instance_valid(f) or f != _fiume_nuovo or not f.is_inside_tree():
		if is_instance_valid(inf):
			inf.queue_free()
		return
	# poi la stanza delle pozze, anche lei a pezzi
	var poz := _scena_tenuta(SCENA_POZZE).instantiate() as Node3D
	poz.name = "StanzaPozze"
	poz.position = CENTRO_POZZE
	poz.visible = false
	poz.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.in_costruzione(poz)
	poz.set(&"costruzione_a_pezzi", true)
	add_child(poz)
	move_child(poz, inf.get_index() + 1)
	await poz.call(&"costruisci_a_pezzi")
	var nuove: Array[Node3D] = [inf, poz]
	if not is_instance_valid(f) or f != _fiume_nuovo or not f.is_inside_tree():
		_libera(nuove)
		return
	for n in [f, inf, poz]:
		await get_tree().process_frame
		if not is_instance_valid(f) or f != _fiume_nuovo or not f.is_inside_tree():
			_libera(nuove)
			return
		UnificaMateriali.unifica(n)
	# disegnate una volta fuori vista: le pipeline dei loro materiali si compilano adesso, non al primo sguardo
	for n in [f, inf, poz]:
		# (nella stanza delle pozze anche lei, fuori dall'acqua con la sua luce, e a metà la presa: la sua prima uscita
		# non compila niente, 0.4.0; AcquaDiLei.posa_per_il_riscaldamento)
		var lei_pozze := _lei_delle_pozze(n) if n == poz else null
		if lei_pozze:
			lei_pozze.posa_per_il_riscaldamento(true)
		# (nel fiume lo squalo a bocca aperta con la scia, build 0.5.0: il suo primo attacco non compila niente)
		var squalo_f := _squalo_del_fiume(n) if n == f else null
		if squalo_f:
			squalo_f.posa_per_il_riscaldamento(true, _punto_squalo(n))
		await RiscaldamentoShader.disegna_fuori_vista(n, get_viewport(), 4,
				(func(): lei_pozze.posa_per_il_riscaldamento(true, "pozza_presa")) if lei_pozze else Callable())
		if lei_pozze and is_instance_valid(lei_pozze):
			lei_pozze.posa_per_il_riscaldamento(false)
			if lei_pozze.posa_interrotta:
				_rifai_se_interrotta.call_deferred(n)
		if squalo_f and is_instance_valid(squalo_f):
			squalo_f.posa_per_il_riscaldamento(false)
		if not is_instance_valid(f) or f != _fiume_nuovo or not f.is_inside_tree():
			_libera(nuove)
			return
	_fiume_nuovo = null
	fiume = f
	infermeria = inf
	pozze = poz
	_tenuti.clear()
	_accelerata = false
	_riaccendendo = true
	for n in [f, inf, poz]:
		# (riaccese a pezzi: tutte insieme fermavano il gioco)
		await AccensioneAPezzi.accendi(n)
		if not is_instance_valid(n) or not n.is_inside_tree():
			_riaccendendo = false
			return
		GameState.ripristina.call_deferred(n)
	_riaccendendo = false
	# costruite, disegnate fuori vista e riaccese: la porta del ponte si può aprire
	AttesaZone.pronta(&"risalita")
	_aggiorna_fondo_vano()
	_aggiorna_visibilita()


func _libera(nodi: Array[Node3D]) -> void:
	for n in nodi:
		if is_instance_valid(n):
			n.queue_free()


## Vero mentre le stanze si costruiscono, si disegnano fuori vista o si riaccendono a pezzi: prima di liberare la sala
## (ripartenza, ritorno al titolo) si aspetta che finiscano (Game.aspetta_caricamenti, SalaPrincipale.lavori_in_corso).
func lavori_in_corso() -> bool:
	return is_instance_valid(_fiume_nuovo) or _riaccendendo or (is_instance_valid(quinte) and quinte.lavori_in_corso()) \
			or (is_instance_valid(vasca_show) and vasca_show.lavori_in_corso())


## Le stanze via, con lo stato dei loro oggetti messo da parte in GameState.
func _togli_stanze() -> void:
	if is_instance_valid(_fiume_nuovo):
		remove_child(_fiume_nuovo)
		_fiume_nuovo.queue_free()
	_fiume_nuovo = null
	_tenuti.clear()
	if fiume == null:
		return
	for n in [fiume, infermeria, pozze]:
		if is_instance_valid(n):
			GameState.parcheggia(n)
			remove_child(n)
			n.queue_free()
	fiume = null
	infermeria = null
	pozze = null
	AttesaZone.non_pronta(&"risalita")
	_aggiorna_fondo_vano()


## Distanza del punto dalle zone delle stanze (0 dentro).
func _distanza(p: Vector3) -> float:
	var d := INF
	for z in _zone:
		d = minf(d, p.clamp(z.position, z.end).distance_to(p))
	return d


## Il punto è dentro le zone delle stanze (con [constant DENTRO] di margine): lì devono esserci.
func _dentro(p: Vector3) -> bool:
	for z in _zone:
		if z.grow(DENTRO).has_point(p):
			return true
	return false


## Il punto è dove le stanze si disegnano (dentro le zone, con [constant VICINO] di margine).
func _vicino(p: Vector3) -> bool:
	for z in _zone:
		if z.grow(VICINO).has_point(p):
			return true
	return false


## Le stanze servono: col giocatore vicino, o dalla sala pompe al magazzino (gli ultimi checkpoint), o tornando
## indietro dopo.
func _serve(p: Vector3) -> bool:
	if _nel_deposito(p):
		return false
	# (tornati su con la tessera: solo se si torna indietro davvero)
	if deposito and deposito.tessera.stato == TesseraRubata.Stato.RIPRESA and fiume == null:
		return _vicino(p)
	var ordine := int(GameState.snapshot.get("order", -1))
	# (le rapide vengono prima: finché non si è al loro bivio il fiume aspetta, InnestoRapide)
	if Engine.get_meta(&"rapide_prima_del_fiume", false):
		return false
	return _vicino(p) or (ordine >= ORDINE_DA and (ordine < ORDINE_A or _distanza(p) < RITORNO))


## Il giocatore è nel deposito, che sta fra le zone delle stanze ma non le vede: le stanze si possono togliere.
func _nel_deposito(p: Vector3) -> bool:
	return deposito != null and DepositoARichiesta.dentro(p)


func _process(_delta: float) -> void:
	var p: Node3D = GameState.player if GameState.player and is_instance_valid(GameState.player) else null
	if p == null or not a_richiesta:
		# senza giocatore (strumenti, scene di prova, e la ripartenza: GameState.respawn toglie il giocatore e aspetta a
		# fotogrammi i caricamenti nel thread) o senza richiesta: le stanze ci sono sempre. Se il thread le sta ancora
		# caricando, _carica_subito non fa niente e si riprova al fotogramma dopo
		_carica_subito()
	elif not Game.uscendo:
		var pos := p.global_position
		var serve := _serve(pos)
		if fiume == null and serve:
			if _dentro(pos):
				_urgente()
			elif not _in_caricamento and _fiume_nuovo == null:
				_richiedi_tutto()
		elif fiume and not serve and (_distanza(pos) > LONTANO or _nel_deposito(pos)):
			_togli_stanze()
		if _in_caricamento:
			_controlla_thread()
	_aggiorna_visibilita()


## Chiede al thread le due scene e i file che usano mentre si costruiscono.
func _richiedi_tutto() -> void:
	_richiesti = [SCENA_FIUME, SCENA_INFERMERIA, SCENA_POZZE]
	var elenco = JSON.parse_string(FileAccess.get_file_as_string(ELENCO_RISORSE)) if FileAccess.file_exists(ELENCO_RISORSE) else []
	for percorso in (elenco if elenco is Array else []):
		if String(percorso).begins_with("res://") and ResourceLoader.exists(percorso):
			_richiesti.append(percorso)
	for zona: StringName in [&"fiume", &"infermeria", &"pozze"]:
		for percorso in Innesti.elenco(zona):
			# (quattro sono già nell'elenco delle risorse: chiesti due volte, la seconda risultavano non caricati)
			if percorso not in _richiesti:
				_richiesti.append(percorso)
	_tenuti.clear()
	_in_caricamento = true
	for percorso in _richiesti:
		# (già chiesto da questa sala prima di una ripartenza: non si richiede)
		var stato := Game.stato_thread(percorso)
		if stato != ResourceLoader.THREAD_LOAD_IN_PROGRESS and stato != ResourceLoader.THREAD_LOAD_LOADED:
			Game.carica_in_thread(percorso)


## Il caricamento nel thread: quando è finito tutto, le stanze si costruiscono (se servono ancora); quello che il
## thread non ha caricato lo carica la costruzione stessa.
func _controlla_thread() -> void:
	for percorso in _richiesti:
		if Game.stato_thread(percorso) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	_in_caricamento = false
	var scene: Array[PackedScene] = []
	for percorso in _richiesti:
		var r: Resource = null
		if Game.stato_thread(percorso) == ResourceLoader.THREAD_LOAD_LOADED:
			r = ResourceLoader.load_threaded_get(percorso)
		if r == null:
			push_warning("Risalita: %s non caricato nel thread" % percorso)
		elif percorso == SCENA_FIUME or percorso == SCENA_INFERMERIA:
			scene.append(r as PackedScene)
		else:
			# (anche la scena della stanza delle pozze: la prende _scena_tenuta)
			_tenuti.append(r)
	_richiesti.clear()
	var p: Node3D = GameState.player if GameState.player and is_instance_valid(GameState.player) else null
	if p and not _serve(p.global_position):
		_tenuti.clear()
		return
	if scene.size() == 2 and scene[0] and scene[1]:
		_costruisci_stanze(scene[0], scene[1])
	else:
		_carica_subito()


## Il giocatore è già dove le stanze si vedono e non sono pronte: niente blocchi (prima qui si aspettava il thread
## e si costruiva tutto in un fotogramma: 17 s nella misura del 25 ottobre). Il thread finisce da solo, la
## costruzione resta a pezzi ma più grandi; cosa si vede intanto lo decide AttesaZone.
func _urgente() -> void:
	if fiume:
		return
	AttesaZone.attendi(&"risalita")
	_accelerata = true
	if _fiume_nuovo:
		_fiume_nuovo.call(&"accelera")
	elif not _in_caricamento:
		_richiedi_tutto()


## Le stanze servono adesso (strumenti, prove, la ripartenza dietro lo schermo nero, o il thread fallito): si caricano
## qui e si costruiscono subito. Vero se le stanze ci sono (o si stanno costruendo). Se il thread le sta ancora
## caricando non si aspetta fermi (falso: chi la chiama riprova al fotogramma dopo): il thread principale non chiama mai
## load_threaded_get prima che il caricamento sia finito. Un caricamento nel thread può aver bisogno del thread
## principale, e il gioco si fermava per sempre (prova di rottura del 17 dicembre, 1 volta su 33;
## docs/tecnico/thread/LEGGIMI.md).
func _carica_subito() -> bool:
	if fiume:
		return true
	if _fiume_nuovo:
		# si stanno costruendo a pezzi: il resto a pezzi più grandi
		_fiume_nuovo.call(&"accelera")
		return true
	if _in_caricamento and _thread_in_corso():
		return false
	var f: PackedScene
	var i: PackedScene
	if _in_caricamento:
		_in_caricamento = false
		for percorso in _richiesti:
			# (nessuno è più in corso: ognuno è caricato, o fallito e lo carica load() qui sotto)
			var r: Resource = null
			if Game.stato_thread(percorso) == ResourceLoader.THREAD_LOAD_LOADED:
				r = ResourceLoader.load_threaded_get(percorso)
			if percorso == SCENA_FIUME:
				f = r as PackedScene
			elif percorso == SCENA_INFERMERIA:
				i = r as PackedScene
			elif r:
				_tenuti.append(r)
		_richiesti.clear()
	if f == null:
		f = load(SCENA_FIUME) as PackedScene
	if i == null:
		i = load(SCENA_INFERMERIA) as PackedScene
	_metti_stanze(f, i, true)
	return true


## Vero se una delle richieste al thread è ancora in corso.
func _thread_in_corso() -> bool:
	for percorso in _richiesti:
		if Game.stato_thread(percorso) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return true
	return false


## Per gli strumenti e i test che vogliono le stanze subito, dovunque sia il giocatore. Se il thread le sta ancora
## caricando, aspetta a fotogrammi che finisca (con await: il gioco intanto gira), poi le costruisce.
func carica_subito() -> void:
	while not _carica_subito():
		await get_tree().process_frame
		if not is_inside_tree():
			return


## Il fondo nero nel vano della porta del capannone c'è finché le stanze non sono pronte: si aggiorna dove la Risalita
## le dice pronte o no (anche col suo _process fermo, come nel controllo di posizionamento) e a ogni fotogramma.
func _aggiorna_fondo_vano() -> void:
	if fondo_vano:
		var chiuso := not AttesaZone.e_pronta(&"risalita")
		if fondo_vano.visible != chiuso:
			fondo_vano.visible = chiuso


func _aggiorna_visibilita() -> void:
	var p: Node3D = GameState.player if GameState.player and is_instance_valid(GameState.player) else null
	_aggiorna_fondo_vano()
	var dentro := p == null or _vicino(p.global_position)
	if fiume and fiume.visible != dentro:
		fiume.visible = dentro
		infermeria.visible = dentro
		if is_instance_valid(pozze):
			pozze.visible = dentro
